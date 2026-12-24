-- ----------------------------------------------------------------------------
-- FILE:          FX3_LED_ctrl.vhd
-- DESCRIPTION:   FX3 led status module
-- DATE:          5:03 PM Monday, May 7, 2018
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

entity fx3_led_ctrl is
   port (
      -- input ports
      CTRL_LED_G     : in    std_logic;
      CTRL_LED_R     : in    std_logic;
      HW_VER         : in    std_logic_vector(3 downto 0);
      LED_CTRL       : in    std_logic_vector(2 downto 0);
      -- output ports
      LED_G          : out   std_logic;
      LED_R          : out   std_logic
   );
end entity fx3_led_ctrl;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of fx3_led_ctrl is

   -- declare signals,  components here
   signal led_g_def  : std_logic;
   signal led_r_def  : std_logic;

   signal led_g_ovr  : std_logic;
   signal led_r_ovr  : std_logic;

begin

   led_g_ovr <= '1' when LED_CTRL(2) = '1' and LED_CTRL(1) = '0' else
                '0';
   led_r_ovr <= '1' when LED_CTRL(1) = '1' and LED_CTRL(2) = '0' else
                '0';

   led_g_def <= CTRL_LED_G when LED_CTRL(0) = '0' else
                led_g_ovr;
   led_r_def <= CTRL_LED_R when LED_CTRL(0) = '0' else
                led_r_ovr;

   LED_G <= led_g_def when unsigned(HW_VER) >= 3 and unsigned(HW_VER) < 15 else
            '0';
   LED_R <= led_r_def when unsigned(HW_VER) >= 3 and unsigned(HW_VER) < 15 else
            '0';

end architecture arch;


