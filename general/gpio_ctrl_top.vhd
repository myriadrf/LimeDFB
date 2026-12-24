-- ----------------------------------------------------------------------------
-- FILE:          gpio_ctrl_top.vhd
-- DESCRIPTION:   GPIO with controled direction
-- DATE:          5:23 PM Monday, May 7, 2018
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

entity gpio_ctrl_top is
   generic (
      g_BUS_WIDTH   : integer := 8
   );
   port (
      GPIO        : inout std_logic_vector(g_BUS_WIDTH - 1 downto 0);
      GPIO_IN     : out   std_logic_vector(g_BUS_WIDTH - 1 downto 0);
      MUX_SEL     : in    std_logic_vector(g_BUS_WIDTH - 1 downto 0);   -- mux select
      DIR_0       : in    std_logic_vector(g_BUS_WIDTH - 1 downto 0);   -- 0 - input, 1 - output.
      DIR_1       : in    std_logic_vector(g_BUS_WIDTH - 1 downto 0);   -- 0 - input, 1 - output.
      OUT_VAL_0   : in    std_logic_vector(g_BUS_WIDTH - 1 downto 0);
      OUT_VAL_1   : in    std_logic_vector(g_BUS_WIDTH - 1 downto 0)
   );
end entity gpio_ctrl_top;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of gpio_ctrl_top is

-- declare signals,  components here

begin

   -- Generate components for all bus bits

   gpio_ctrl_gen : for i in 0 to g_BUS_WIDTH - 1 generate

      inst_gpio_ctrl_bitx : entity work.gpio_ctrl
         port map (
            GPIO      => GPIO(i),
            GPIO_IN   => GPIO_IN(i),
            MUX_SEL   => MUX_SEL(i),
            DIR_0     => DIR_0(i),
            DIR_1     => DIR_1(i),
            OUT_VAL_0 => OUT_VAL_0(i),
            OUT_VAL_1 => OUT_VAL_1(i)
         );

   end generate gpio_ctrl_gen;

end architecture arch;





