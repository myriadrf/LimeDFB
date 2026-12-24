-- ----------------------------------------------------------------------------
-- FILE:   FPGA_LED_ctrl.vhd
-- DESCRIPTION:  FPGA_LED control module
-- DATE:  March 17, 2017
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- LIBRARY altera;
-- USE altera.altera_primitives_components.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity fpga_led_ctrl is
   port (
      -- input ports
      LED_R_IN       : in    std_logic;
      LED_G_IN       : in    std_logic;
      LED_CTRL       : in    std_logic_vector(2 downto 0);
      -- output ports
      LED_R          : out   std_logic;
      LED_G          : out   std_logic
   );
end entity fpga_led_ctrl;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of fpga_led_ctrl is

   signal led_r_sig : std_logic;
   signal led_g_sig : std_logic;

begin

   -- ----------------------------------------------------------------------------
   -- Signal MUX
   -- ----------------------------------------------------------------------------

   led_r_sig <= LED_R_IN when LED_CTRL(0) = '0' else
                not LED_CTRL(1);
   led_g_sig <= LED_G_IN when LED_CTRL(0) = '0' else
                not LED_CTRL(2);

   -- ----------------------------------------------------------------------------
   -- Open drain output buffers
   -- ----------------------------------------------------------------------------
   -- led_r_opndrn_buff: opndrn PORT MAP (
   --  a_in   => led_r_sig,
   --  a_out => led_r
   -- );

   -- led_g_opndrn_buff: opndrn PORT MAP (
   --  a_in   => led_g_sig,
   --  a_out => led_g
   -- );

   LED_R <= led_r_sig;
   LED_G <= led_g_sig;

end architecture arch;
