-- ----------------------------------------------------------------------------
-- FILE:          counter64_tb.vhd
-- DESCRIPTION:   Self-checking testbench for counter64
-- DATE:          2026-12-23
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- Reference model: count = (count + inc_val) mod 2**g_WIDTH on inc_en,
-- count = ld_val on ld, 0 on rst (priority rst > ld > inc_en).
-- Without g_ADD_OUTREG, count_o shows the count right after the clock edge.
-- With g_ADD_OUTREG, count_o is a register loaded only when inc_en = '1',
-- with the count before that increment (one increment behind the counter).
--
-- Stimulus mixes random increments (including 0 and the maximum value),
-- increments that make the low half carry, loads (including values next to
-- the wrap point) and synchronous resets.
-- ----------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.limedfb_tb_pkg.all;

entity counter64_tb is
   generic (
      g_WIDTH      : positive := 64;
      g_ADD_OUTREG : boolean  := false;
      g_N_CYCLES   : positive := 20000;
      g_SEED       : positive := 1
   );
end entity counter64_tb;

architecture tb_behave of counter64_tb is

   constant c_CLK_PERIOD : time := 10 ns;
   constant c_HALF       : positive := g_WIDTH / 2;

   signal clk       : std_logic := '0';
   signal rst       : std_logic := '1';
   signal inc_en    : std_logic := '0';
   signal inc_val   : std_logic_vector(c_HALF - 1 downto 0) := (others => '0');
   signal ld        : std_logic := '0';
   signal ld_val    : std_logic_vector(g_WIDTH - 1 downto 0) := (others => '0');
   signal count_o   : std_logic_vector(g_WIDTH - 1 downto 0);

   signal stim_done : boolean := false;

   -- Random vector of any width, built from 16-bit chunks.
   procedure random_slv (variable s1, s2 : inout positive; result : out std_logic_vector) is
      variable rnd : real;
      variable v   : std_logic_vector(result'length + 15 downto 0) := (others => '0');
   begin
      for i in 0 to (result'length + 15) / 16 - 1 loop
         uniform(s1, s2, rnd);
         v(16 * i + 15 downto 16 * i) := std_logic_vector(to_unsigned(integer(floor(rnd * 65536.0)), 16));
      end loop;
      result := v(result'length - 1 downto 0);
   end procedure;

begin

   clk <= not clk after c_CLK_PERIOD / 2;

   dut : entity work.counter64
      generic map (
         g_WIDTH      => g_WIDTH,
         g_ADD_OUTREG => g_ADD_OUTREG
      )
      port map (
         clk     => clk,
         rst     => rst,
         inc_en  => inc_en,
         inc_val => inc_val,
         ld      => ld,
         ld_val  => ld_val,
         count_o => count_o
      );

   main_proc : process is
   begin
      tb_info("counter64_tb: g_WIDTH=" & integer'image(g_WIDTH)
              & " g_ADD_OUTREG=" & boolean'image(g_ADD_OUTREG)
              & " g_SEED=" & integer'image(g_SEED));
      wait_clk(clk, 3);
      wait for 1 ns;
      check_equal(count_o, (count_o'range => '0'), "count_o after reset");
      wait until stim_done;
      wait_clk(clk, 2);
      tb_finish;
   end process main_proc;

   -- -------------------------------------------------------------------------
   -- Stimulus: new inputs right after each rising edge
   -- -------------------------------------------------------------------------
   stim_proc : process is
      variable seed1 : positive := g_SEED;
      variable seed2 : positive := g_SEED + 1;
      variable rnd   : real;
      variable v_inc : std_logic_vector(c_HALF - 1 downto 0);
      variable v_ld  : std_logic_vector(g_WIDTH - 1 downto 0);
   begin
      wait until rising_edge(clk) and rst = '1';
      wait_clk(clk, 3);
      rst <= '0';
      for i in 1 to g_N_CYCLES loop
         -- Increment value: zero, maximum, small or fully random.
         uniform(seed1, seed2, rnd);
         if rnd < 0.05 then
            v_inc := (others => '0');
         elsif rnd < 0.20 then
            v_inc := (others => '1');
         elsif rnd < 0.50 then
            v_inc := std_logic_vector(to_unsigned(1, c_HALF));
         else
            random_slv(seed1, seed2, v_inc);
         end if;
         inc_val <= v_inc;

         uniform(seed1, seed2, rnd);
         inc_en <= '1' when rnd < 0.8 else '0';

         -- Load: random value or a value just below the low-half / full wrap.
         uniform(seed1, seed2, rnd);
         if rnd < 0.02 then
            ld <= '1';
            random_slv(seed1, seed2, v_ld);
            uniform(seed1, seed2, rnd);
            if rnd < 0.33 then
               v_ld(c_HALF - 1 downto 0) := (others => '1');
               v_ld(3 downto 0) := x"C";            -- low half wraps in a few increments
            elsif rnd < 0.66 then
               v_ld := (others => '1');
               v_ld(3 downto 0) := x"C";            -- full counter wraps in a few increments
            end if;
            ld_val <= v_ld;
         else
            ld <= '0';
         end if;

         uniform(seed1, seed2, rnd);
         rst <= '1' when rnd < 0.003 else '0';

         wait until rising_edge(clk);
      end loop;
      inc_en <= '0';
      ld     <= '0';
      rst    <= '0';
      stim_done <= true;
      wait;
   end process stim_proc;

   -- -------------------------------------------------------------------------
   -- Checker: reference model updated at the same edges as the DUT
   -- -------------------------------------------------------------------------
   check_proc : process is
      variable count  : unsigned(g_WIDTH - 1 downto 0) := (others => '0');
      variable outreg : unsigned(g_WIDTH - 1 downto 0) := (others => '0');
      variable expect : unsigned(g_WIDTH - 1 downto 0);
      variable n      : natural := 0;
   begin
      loop
         wait until rising_edge(clk);
         -- Inputs are sampled before the stimulus process updates them.
         if rst = '1' then
            count  := (others => '0');
            outreg := (others => '0');
         else
            if g_ADD_OUTREG and inc_en = '1' then
               outreg := count;
            end if;
            if ld = '1' then
               count := unsigned(ld_val);
            elsif inc_en = '1' then
               count := count + resize(unsigned(inc_val), g_WIDTH);
            end if;
         end if;
         expect := outreg when g_ADD_OUTREG else count;
         wait for 1 ns;
         check_equal(unsigned(count_o), expect, "count_o at check " & integer'image(n));
         n := n + 1;
         exit when stim_done;
      end loop;
      wait;
   end process check_proc;

end architecture tb_behave;
