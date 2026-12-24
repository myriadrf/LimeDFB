-- ----------------------------------------------------------------------------
-- FILE:          FPGA_LED2_ctrl.vhd
-- DESCRIPTION:   displays adf and dac status.
-- DATE:          4:56 PM Monday, May 7, 2018
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES: If dac is used no led, if adf - adf locked green not locked red
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity fpga_led2_ctrl is
   port (
      -- input ports
      CLK            : in    std_logic;
      RESET_N        : in    std_logic;
      ADF_MUXOUT     : in    std_logic;
      DAC_SS         : in    std_logic;
      ADF_SS         : in    std_logic;
      LED_CTRL       : in    std_logic_vector(2 downto 0);
      -- output ports
      LED_G          : out   std_logic;
      LED_R          : out   std_logic
   );
end entity fpga_led2_ctrl;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of fpga_led2_ctrl is

   -- declare signals,  components here
   signal last_val   : std_logic_vector (1 downto 0);
   signal led_g_def  : std_logic;
   signal led_r_def  : std_logic;

   signal led_g_ovr  : std_logic;
   signal led_r_ovr  : std_logic;

begin

   last_val_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         last_val <= "10";
      elsif (CLK'event and CLK = '1') then
         if DAC_SS = '0' then
            last_val <= "00";
         elsif ADF_SS = '0' then
            last_val <= "10";
         else
            last_val <= last_val;
         end if;
      end if;

   end process last_val_proc;

   led_g_ovr <= '1' when LED_CTRL(2) = '1' and LED_CTRL(1) = '0' else
                '0';
   led_r_ovr <= '1' when LED_CTRL(1) = '1' and LED_CTRL(2) = '0' else
                '0';

   led_g_def <= '0' when last_val = "00" else
                '1' when last_val = "10" and ADF_MUXOUT = '1' else
                '0';

   led_r_def <= '0' when last_val = "00" else
                '1' when last_val = "10" and ADF_MUXOUT = '0' else
                '0';

   LED_G <= led_g_def when LED_CTRL(0) = '0' else
            led_g_ovr;
   LED_R <= led_r_def when LED_CTRL(0) = '0' else
            led_r_ovr;

end architecture arch;

