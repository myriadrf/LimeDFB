-- ----------------------------------------------------------------------------
-- FILE:          gt_reset_tb.vhd
-- DESCRIPTION:
-- DATE:          Feb 13, 2014
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity gt_reset_tb is
end entity gt_reset_tb;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture tb_behave of gt_reset_tb is

   constant c_CLK0_PERIOD    : time := 8 ns;
   constant c_CLK1_PERIOD    : time := 6.4 ns;
   -- signals
   signal clk0, clk1         : std_logic;
   signal reset_n            : std_logic;

   signal dut0_reset         : std_logic;
   signal dut0_soft_reset_n  : std_logic;

begin

   clock0 : process is
   begin

      clk0 <= '0';
      wait for c_CLK0_PERIOD / 2;
      clk0 <= '1';
      wait for c_CLK0_PERIOD / 2;

   end process clock0;

   clock : process is
   begin

      clk1 <= '0';
      wait for c_CLK1_PERIOD / 2;
      clk1 <= '1';
      wait for c_CLK1_PERIOD / 2;

   end process clock;

   res : process is
   begin

      reset_n <= '0';
      wait for 20 ns;
      reset_n <= '1';
      wait;

   end process res;

   dut0_soft_reset_n_proc : process is
   begin

      dut0_soft_reset_n <= '1';
      wait until dut0_reset = '0';
      wait until rising_edge(clk0);
      for i in 0 to 7 loop
         wait until rising_edge(clk0);
      end loop;
      dut0_soft_reset_n <= '0';
      wait until rising_edge(clk0);

   end process dut0_soft_reset_n_proc;

   -- design under test

   dut0 : entity work.gt_reset
      port map (
         INIT_CLK     => clk0,
         USER_CLK     => clk1,
         HARD_RESET_N => reset_n,
         SOFT_RESET_N => dut0_soft_reset_n,
         -- GT reset out
         GT_RESET => open,
         RESET    => dut0_reset

      );

end architecture tb_behave;

