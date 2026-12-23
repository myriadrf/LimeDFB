-- ----------------------------------------------------------------------------
-- FILE:          iq_stream_combiner_tb.vhd
-- DESCRIPTION:   Self-checking testbench for IQ_STREAM_COMBINER
-- DATE:          2026-12-23
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- IQ_STREAM_COMBINER packs 32-bit IQ halves into 64-bit words:
--   S_AXIS_TKEEP = x"FF": the 64-bit word is passed through,
--   S_AXIS_TKEEP = x"0F" / x"F0": the low / high 32 bits are collected,
--   two of them form one output word (first half in bits 31:0).
-- Behaviour this testbench relies on (documented module limitations):
--   * S_AXIS_TREADY is '1' after reset; input data is taken only while
--     M_AXIS_TREADY = '1', so the sink must always be ready
--     (M_AXIS_TREADY is held at '1' here).
--   * An output word is presented together with the next input transfer
--     (M_AXIS_TVALID requires S_AXIS_TVALID), so the last word of a burst
--     stays inside the module until more input arrives.
-- The TKEEP mode is constant for a test run.
-- ----------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.limedfb_tb_pkg.all;

entity iq_stream_combiner_tb is
   generic (
      g_MODE    : natural range 0 to 2 := 0;   -- 0: TKEEP FF, 1: TKEEP 0F, 2: TKEEP F0
      g_GAPS    : boolean  := false;
      g_N_WORDS : positive := 10000;
      g_SEED    : positive := 1
   );
end entity iq_stream_combiner_tb;

architecture tb_behave of iq_stream_combiner_tb is

   constant c_CLK_PERIOD : time := 10 ns;

   signal clk           : std_logic := '0';
   signal reset_n       : std_logic := '0';
   signal s_axis_tvalid : std_logic := '0';
   signal s_axis_tready : std_logic;
   signal s_axis_tdata  : std_logic_vector(63 downto 0) := (others => '0');
   signal s_axis_tkeep  : std_logic_vector(7 downto 0)  := (others => '0');
   signal m_axis_tvalid : std_logic;
   signal m_axis_tdata  : std_logic_vector(63 downto 0);
   signal m_axis_tkeep  : std_logic_vector(7 downto 0);

   signal stim_done     : boolean := false;
   signal check_done    : boolean := false;

   -- 32-bit half number n (unique per test run).
   function half (n : natural) return std_logic_vector is
   begin
      return std_logic_vector(to_unsigned(16#1000_0000# + n, 32));
   end function;

begin

   clk <= not clk after c_CLK_PERIOD / 2;

   dut : entity work.iq_stream_combiner
      port map (
         CLK           => clk,
         RESET_N       => reset_n,
         S_AXIS_TVALID => s_axis_tvalid,
         S_AXIS_TREADY => s_axis_tready,
         S_AXIS_TDATA  => s_axis_tdata,
         S_AXIS_TKEEP  => s_axis_tkeep,
         M_AXIS_TVALID => m_axis_tvalid,
         M_AXIS_TREADY => '1',
         M_AXIS_TDATA  => m_axis_tdata,
         M_AXIS_TKEEP  => m_axis_tkeep
      );

   main_proc : process is
   begin
      tb_info("iq_stream_combiner_tb: MODE=" & integer'image(g_MODE)
              & " GAPS=" & boolean'image(g_GAPS) & " SEED=" & integer'image(g_SEED));
      reset_n <= '0';
      wait_clk(clk, 3);
      wait for 1 ns;
      check_equal(s_axis_tready, '0', "S_AXIS_TREADY during reset");
      check_equal(m_axis_tvalid, '0', "M_AXIS_TVALID during reset");
      reset_n <= '1';
      wait until check_done;
      tb_finish;
   end process main_proc;

   -- Input: word n = half(2n+1) & half(2n). In half modes only the kept
   -- half carries data; the other half is filled with garbage.
   stim_proc : process is
      variable s1, s2 : positive := g_SEED;
      variable rnd    : real;
      variable n      : natural := 0;
   begin
      s2 := g_SEED + 1;
      wait until rising_edge(clk) and s_axis_tready = '1';
      while n < g_N_WORDS loop
         uniform(s1, s2, rnd);
         if g_GAPS and rnd < 0.2 then
            s_axis_tvalid <= '0';
         else
            s_axis_tvalid <= '1';
            case g_MODE is
               when 0 =>
                  s_axis_tkeep <= x"FF";
                  s_axis_tdata <= half(2 * n + 1) & half(2 * n);
               when 1 =>
                  s_axis_tkeep <= x"0F";
                  s_axis_tdata <= x"DEADBEEF" & half(n);
               when others =>
                  s_axis_tkeep <= x"F0";
                  s_axis_tdata <= half(n) & x"DEADBEEF";
            end case;
            n := n + 1;
         end if;
         wait until rising_edge(clk);
      end loop;
      s_axis_tvalid <= '0';
      stim_done <= true;
      wait;
   end process stim_proc;

   -- Output word k must be half(2k+1) & half(2k) in every mode.
   check_proc : process is
      variable k        : natural := 0;
      variable expected : natural;
   begin
      wait until reset_n = '1';
      loop
         wait until rising_edge(clk);
         exit when stim_done;
         if m_axis_tvalid = '1' then
            check_equal(m_axis_tdata, half(2 * k + 1) & half(2 * k), "output word " & integer'image(k));
            check_equal(m_axis_tkeep, x"FF", "M_AXIS_TKEEP");
            k := k + 1;
         end if;
      end loop;
      -- The last word (FF) or pair (half modes) is held until more input arrives.
      expected := g_N_WORDS - 1 when g_MODE = 0 else g_N_WORDS / 2 - 1;
      check_equal(k, expected, "output words received");
      check_done <= true;
      wait;
   end process check_proc;

end architecture tb_behave;
