-- ----------------------------------------------------------------------------
-- FILE        :  pps_detector.vhd
-- DESCRIPTION :  Detects if pps is active during specified timeout period
-- DATE        :  Aug 20, 2001
-- AUTHOR(s)   :  Lime Microsystems
-- REVISIONS   :
-- ----------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;

entity pps_detector is
   generic (
      g_CLK_FREQ_HZ : integer := 6_000_000;  -- Nominal system clock frequency
      g_TOLERANCE   : integer := 3_000_000   -- Allow ±50% tolerance (adjust as needed)
   );
   port (
      CLK        : in    std_logic; -- System clock
      RESET      : in    std_logic; -- Reset signal
      PPS        : in    std_logic; -- 1PPS input signal
      PPS_ACTIVE : out   std_logic  -- Indicates if PPS is active
   );
end entity pps_detector;

architecture behavioral of pps_detector is

   constant c_TIMEOUT_MAX : integer := g_CLK_FREQ_HZ + g_TOLERANCE; -- Upper bound

   signal pps_detected    : std_logic := '0';
   signal pps_reg         : std_logic;
   signal timeout_cnt     : unsigned(31 downto 0);

begin

   -- Register incoming pps signal
   pps_reg_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         pps_reg <= PPS;
      end if;

   end process pps_reg_proc;

   -- Reset timeout counter on every risign edge of pps or when it reaches timeout
   timeout_cnt_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if (PPS = '1' and pps_reg = '0') or timeout_cnt = c_TIMEOUT_MAX then
            timeout_cnt <= (others => '0');
         else
            timeout_cnt <= timeout_cnt + 1;
         end if;
      end if;

   end process timeout_cnt_proc;

   -- pps is detected on rising edge of pps and gets reset only if counter reaches timeout
   pps_detected_proc : process (CLK, RESET) is
   begin

      if RESET = '1' then
         pps_detected <= '0';
      elsif rising_edge(CLK) then
         if PPS = '1' and pps_reg = '0' then
            pps_detected <= '1';
         elsif timeout_cnt = c_TIMEOUT_MAX then
            pps_detected <= '0';
         else
            pps_detected <= pps_detected;
         end if;
      end if;

   end process pps_detected_proc;

   PPS_ACTIVE <= pps_detected;

end architecture behavioral;
