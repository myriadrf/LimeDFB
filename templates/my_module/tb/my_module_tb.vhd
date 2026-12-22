-- ----------------------------------------------------------------------------
-- FILE:          my_module_tb.vhd
-- DESCRIPTION:   Self-checking testbench template for my_module
-- DATE:          2026-12-22
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- Template structure for every LimeDFB testbench:
--   1. Generics for everything a test run may vary (widths, seed, length).
--      tests.toml runs the same testbench with different generic values.
--   2. Clock and reset generation.
--   3. DUT instance.
--   4. Stimulus process driving inputs (random, seeded => reproducible).
--   5. Checker process comparing DUT outputs against a reference model.
--   6. Main process that sequences the test and calls tb_finish.
-- Checks come from limedfb_tb_pkg (tools/sim/vhdl). Do not end the
-- simulation any other way: the runner only accepts tb_finish's PASSED marker.
--
-- Run: ./sim/run.sh            (all tests of this module)
--      ./sim/run.sh --wave     (also dump waveforms to build/sim/...)
-- ----------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.limedfb_tb_pkg.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------
entity my_module_tb is
   generic (
      g_DATA_WIDTH : positive := 12;
      g_SEED       : positive := 1;
      g_N_SAMPLES  : positive := 1000
   );
end entity my_module_tb;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------
architecture tb_behave of my_module_tb is

   constant c_CLK_PERIOD : time := 10 ns;

   signal clk          : std_logic := '0';
   signal reset_n      : std_logic := '0';
   signal d            : std_logic_vector(g_DATA_WIDTH - 1 downto 0) := (others => '0');
   signal q            : std_logic_vector(g_DATA_WIDTH - 1 downto 0);

   signal stim_done    : boolean := false;

begin

   -- -------------------------------------------------------------------------
   -- Clock and reset
   -- -------------------------------------------------------------------------
   clk <= not clk after c_CLK_PERIOD / 2;

   -- -------------------------------------------------------------------------
   -- Design under test
   -- -------------------------------------------------------------------------
   dut : entity work.my_module
      generic map (
         g_DATA_WIDTH => g_DATA_WIDTH
      )
      port map (
         clk     => clk,
         reset_n => reset_n,
         d       => d,
         q       => q
      );

   -- -------------------------------------------------------------------------
   -- Main: reset checks, release reset, wait for stimulus, finish
   -- -------------------------------------------------------------------------
   main_proc : process is
   begin
      tb_info("my_module_tb: g_DATA_WIDTH=" & integer'image(g_DATA_WIDTH)
              & " g_SEED=" & integer'image(g_SEED));

      -- Output must be cleared while reset is active.
      reset_n <= '0';
      wait_clk(clk, 3);
      check_equal(q, (q'range => '0'), "q during reset");

      reset_n <= '1';
      wait until stim_done;
      wait_clk(clk, 2);

      tb_finish;
   end process main_proc;

   -- -------------------------------------------------------------------------
   -- Stimulus: one new random word every clock after reset
   -- -------------------------------------------------------------------------
   stim_proc : process is
      variable seed1 : positive := g_SEED;
      variable seed2 : positive := g_SEED + 1;
      variable rnd   : real;
      variable word  : std_logic_vector(g_DATA_WIDTH - 1 downto 0);
   begin
      wait until reset_n = '1';
      for i in 1 to g_N_SAMPLES loop
         for b in word'range loop
            uniform(seed1, seed2, rnd);
            word(b) := '1' when rnd >= 0.5 else '0';
         end loop;
         d <= word;
         wait until rising_edge(clk);
      end loop;
      stim_done <= true;
      wait;
   end process stim_proc;

   -- -------------------------------------------------------------------------
   -- Checker: reference model is a single register stage (q = d delayed 1)
   -- -------------------------------------------------------------------------
   check_proc : process (clk) is
      variable d_prev  : std_logic_vector(g_DATA_WIDTH - 1 downto 0) := (others => '0');
      variable started : boolean := false;
   begin
      if rising_edge(clk) then
         if reset_n = '1' then
            if started then
               check_equal(q, d_prev, "q after 1 cycle");
            end if;
            started := true;
         end if;
         d_prev := d;
      end if;
   end process check_proc;

end architecture tb_behave;
