-- ----------------------------------------------------------------------------
-- FILE:          FPGA_LED1_cntrl.vhd
-- DESCRIPTION:   FPGA_LED1 control module
-- DATE:          4:36 PM Monday, May 7, 2018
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

entity fpga_led1_cntrl is
   port (
      -- input ports
      PLL1_LOCKED    : in    std_logic;
      PLL2_LOCKED    : in    std_logic;
      ALIVE          : in    std_logic;
      LED_CTRL       : in    std_logic_vector(2 downto 0);
      -- output ports
      LED_G          : out   std_logic;
      LED_R          : out   std_logic
   );
end entity fpga_led1_cntrl;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of fpga_led1_cntrl is

   signal all_pll_locked   : std_logic;
   signal led_g_ovr        : std_logic;
   signal led_r_ovr        : std_logic;
   signal led_r_def        : std_logic;

begin

   led_g_ovr <= '1' when LED_CTRL(2) = '1' and LED_CTRL(1) = '0' else
                '0';
   led_r_ovr <= '1' when LED_CTRL(1) = '1' and LED_CTRL(2) = '0' else
                '0';

   all_pll_locked <= PLL1_LOCKED and PLL2_LOCKED;
   led_r_def      <= not ALIVE when all_pll_locked = '0' else
                     '0';

   LED_G <= ALIVE when LED_CTRL(0) = '0' else
            led_g_ovr;
   LED_R <= led_r_def when LED_CTRL(0) = '0' else
            led_r_ovr;

end architecture arch;

