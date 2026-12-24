-- ----------------------------------------------------------------------------
-- FILE:          gnss_led.vhd
-- DESCRIPTION:   describe file
-- DATE:          Jan 27, 2016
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

entity gnss_led is
   port (
      CLK                  : in    std_logic;
      RESET_N              : in    std_logic;

      --
      VCTCXO_TUNE_EN       : in    std_logic;
      VCTCXO_TUNE_ACCURACY : in    std_logic_vector(3 downto 0);

      -- gnss module ports
      GNSS_FIX             : in    std_logic;
      GNSS_TPULSE          : in    std_logic;
      GNSS_LED_R           : out   std_logic;
      GNSS_LED_G           : out   std_logic
   );
end entity gnss_led;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of gnss_led is

   -- declare signals,  components here
   signal gnss_tpulse_sync       : std_logic;
   signal gnss_tpulse_sync_reg   : std_logic;
   signal tpulse_int             : std_logic; -- time pulse synced to clk domain
   signal led_blink              : std_logic;
   signal led_r_reg              : std_logic;
   signal led_g_reg              : std_logic;

begin

   -- Synchronization registers for asynchronous input ports
   inst_sync_reg0 : entity work.sync_reg
      port map (
         CLK      => CLK,
         RESET_N  => RESET_N,
         ASYNC_IN => GNSS_TPULSE,
         SYNC_OUT => gnss_tpulse_sync
      );

   -- ----------------------------------------------------------------------------
   -- tpulse in clk domain
   -- ----------------------------------------------------------------------------
   gnss_tpulse_sync_reg_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         gnss_tpulse_sync_reg <= '0';
      elsif (CLK'event and CLK = '1') then
         gnss_tpulse_sync_reg <= gnss_tpulse_sync;

         -- one cycle pulse trigered on gnss_tpulse rising edge
         if gnss_tpulse_sync = '1' and gnss_tpulse_sync_reg = '0'  then
            tpulse_int <= '1';
         else
            tpulse_int <= '0';
         end if;
      end if;

   end process gnss_tpulse_sync_reg_proc;

   -- ----------------------------------------------------------------------------
   -- led blinker
   -- ----------------------------------------------------------------------------
   led_blink_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         led_blink <= '0';
      elsif (CLK'event and CLK = '1') then
         if tpulse_int = '1' then
            led_blink <= not led_blink;
         else
            led_blink <= led_blink;
         end if;
      end if;

   end process led_blink_proc;

   led_r_reg_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         led_r_reg <= '0';
         led_g_reg <= '0';
      elsif (CLK'event and CLK = '1') then
         if VCTCXO_TUNE_EN = '1' then
            if GNSS_FIX = '1' then
               if unsigned(VCTCXO_TUNE_ACCURACY) = 0 or unsigned(VCTCXO_TUNE_ACCURACY) = 1 then
                  -- blinking red
                  led_r_reg <= led_blink;
                  led_g_reg <= '0';
               elsif unsigned(VCTCXO_TUNE_ACCURACY) = 2 then
                  -- blinking green/red
                  led_r_reg <= led_blink;
                  led_g_reg <= not led_blink;
               else
                  -- blinking green
                  led_r_reg <= '0';
                  led_g_reg <= led_blink;
               end if;
            else
               -- solid red
               led_r_reg <= '1';
               led_g_reg <= '0';
            end if;
         else
            -- no lights
            led_r_reg <= '0';
            led_g_reg <= '0';
         end if;
      end if;

   end process led_r_reg_proc;

   -- ----------------------------------------------------------------------------
   -- output ports
   -- ----------------------------------------------------------------------------
   GNSS_LED_R <= led_r_reg;
   GNSS_LED_G <= led_g_reg;

end architecture arch;


