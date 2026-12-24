-- ----------------------------------------------------------------------------
-- FILE:          counter64_tb.vhd
-- DESCRIPTION:   Test bench for counter64 module
-- DATE:          12:13 2025-08-14
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.std_logic_textio.all;
use ieee.math_real.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity counter64_tb is
end entity counter64_tb;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture tb_behave of counter64_tb is

   constant c_CLK0_PERIOD    : time := 10 ns;
   constant c_CLK1_PERIOD    : time := 10 ns;
   constant c_CLK2_PERIOD    : time := 10 ns;

   constant c_DATA_WIDTH     : integer := 8;

   -- signals
   signal clk0               : std_logic;
   signal clk1               : std_logic;
   signal clk2               : std_logic;
   signal reset_n            : std_logic;

   signal inc_val            : std_logic_vector(c_DATA_WIDTH / 2 - 1 downto 0);

begin

   clock0 : process is
   begin

      clk0 <= '0';
      wait for c_CLK0_PERIOD / 2;
      clk0 <= '1';
      wait for c_CLK0_PERIOD / 2;

   end process clock0;

   clock1 : process is
   begin

      clk1 <= '0';
      wait for c_CLK1_PERIOD / 2;
      clk1 <= '1';
      wait for c_CLK1_PERIOD / 2;

   end process clock1;

   clock2 : process is
   begin

      clk2 <= '0';
      wait for c_CLK2_PERIOD / 2;
      clk2 <= '1';
      wait for c_CLK2_PERIOD / 2;

   end process clock2;

   res : process is
   begin

      reset_n <= '0';
      wait for 20 ns;
      reset_n <= '1';
      wait;

   end process res;

   inc_val <= std_logic_vector(to_unsigned(1, inc_val'length));

   inst_counter64 : entity work.counter64
      generic map (
         g_WIDTH      => C_DATA_WIDTH,
         g_ADD_OUTREG => false
      )
      port map (
         CLK     => clk0,
         RST     => not reset_n,
         INC_EN  => '1',
         INC_VAL => inc_val,
         LD      => '0',
         LD_VAL  => (others => '0'),
         COUNT_O => open
      );

end architecture tb_behave;
