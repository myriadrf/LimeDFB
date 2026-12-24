-- ----------------------------------------------------------------------------
-- FILE:          nmea_str_to_bcd.vhd
-- DESCRIPTION:   Converts NMEA data coded as string to BCD
-- DATE:          1:57 PM Friday, March 2, 2018
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.nmea_parser_pkg.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity nmea_str_to_bcd is
   port (
      CLK              : in    std_logic;
      RESET_N          : in    std_logic;

      -- Parsed NMEA sentences (ASCII format)
      -- GSA - GNSS DOP and Active Satellites
      GAGSA_VALID_STR  : in    std_logic;
      GBGSA_VALID_STR  : in    std_logic;
      GLGSA_VALID_STR  : in    std_logic;
      GNGSA_VALID_STR  : in    std_logic;
      GPGSA_VALID_STR  : in    std_logic;
      -- d2, Mode: 1 = Fix not available, 2 = 2D, 3 = 3D, Max char = 1
      GAGSA_FIX_STR    : in    std_logic_vector(7 downto 0);
      GBGSA_FIX_STR    : in    std_logic_vector(7 downto 0);
      GLGSA_FIX_STR    : in    std_logic_vector(7 downto 0);
      GNGSA_FIX_STR    : in    std_logic_vector(7 downto 0);
      GPGSA_FIX_STR    : in    std_logic_vector(7 downto 0);
      -- RMC – Recommended Minimum Specific GNSS Data
      GNRMC_VALID_STR  : in    std_logic;                    -- GNRMC message valid
      -- d1, UTC of position , Max char = 10
      GNRMC_UTC_STR    : in    std_logic_vector(79 downto 0);
      -- d2, Status A = Data valid, V = Navigation receiver warning
      GNRMC_STATUS_STR : in    std_logic_vector(7 downto 0);
      -- d3-d4, Latitude - N/S, Max char = 11
      GNRMC_LAT_STR    : in    std_logic_vector(87 downto 0);
      -- d5-d6, Longitude - E/W, Max char = 12
      GNRMC_LONG_STR   : in    std_logic_vector(95 downto 0);
      -- d7, Speed over ground, knots, Max char = 7
      GNRMC_SPEED_STR  : in    std_logic_vector(55 downto 0);
      -- d8, Course Over Ground, degrees True, Max char = 6
      GNRMC_COURSE_STR : in    std_logic_vector(47 downto 0);
      -- d9, Date: ddmmyy, Max char = 6
      GNRMC_DATE_STR   : in    std_logic_vector(47 downto 0);

      -- Parsed NMEA sentences (BCD format)
      -- GSA - GNSS DOP and Active Satellites
      GAGSA_VALID_BCD  : out   std_logic;
      GBGSA_VALID_BCD  : out   std_logic;
      GLGSA_VALID_BCD  : out   std_logic;
      GNGSA_VALID_BCD  : out   std_logic;
      GPGSA_VALID_BCD  : out   std_logic;                    -- GPGSA message valid
      -- d2, Mode: 1 = Fix not available, 2 = 2D, 3 = 3D, Max char = 1
      GAGSA_FIX_BCD    : out   std_logic_vector(3 downto 0);
      GBGSA_FIX_BCD    : out   std_logic_vector(3 downto 0);
      GLGSA_FIX_BCD    : out   std_logic_vector(3 downto 0);
      GNGSA_FIX_BCD    : out   std_logic_vector(3 downto 0);
      GPGSA_FIX_BCD    : out   std_logic_vector(3 downto 0);
      -- RMC – Recommended Minimum Specific GNSS Data
      GNRMC_VALID_BCD  : out   std_logic;                    -- GNRMC message valid
      -- d1, UTC of position , Max char = 10
      GNRMC_UTC_BCD    : out   std_logic_vector(35 downto 0);
      -- d2, Status A = Data valid, V = Navigation receiver warning
      GNRMC_STATUS     : out   std_logic;
      -- d3-d4, Latitude - N/S, Max char = 11
      GNRMC_LAT_BCD    : out   std_logic_vector(31 downto 0);
      GNRMC_LAT_N_S    : out   std_logic;
      -- d5-d6, Longitude - E/W, Max char = 12
      GNRMC_LONG_BCD   : out   std_logic_vector(35 downto 0);
      GNRMC_LONG_E_W   : out   std_logic;
      -- d7, Speed over ground, knots, Max char = 7
      GNRMC_SPEED_BCD  : out   std_logic_vector(23 downto 0);
      -- d8, Course Over Ground, degrees True, Max char = 6
      GNRMC_COURSE_BCD : out   std_logic_vector(19 downto 0);
      -- d9, Date: ddmmyy, Max char = 6
      GNRMC_DATE_BCD   : out   std_logic_vector(23 downto 0)
   );
end entity nmea_str_to_bcd;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of nmea_str_to_bcd is

   -- declare signals,  components here
   signal gnrmc_utc_vect    : std_logic_vector(71 downto 0);  -- 9 char
   signal gnrmc_lat_vect    : std_logic_vector(63 downto 0);  -- 8 char
   signal gnrmc_long_vect   : std_logic_vector(71 downto 0);  -- 9 char
   signal gnrmc_speed_vect  : std_logic_vector(47 downto 0);  -- 6 char
   signal gnrmc_course_vect : std_logic_vector(39 downto 0);  -- 5 char
   signal gnrmc_date_vect   : std_logic_vector(47 downto 0);  -- 6 char

   signal str_vect          : std_logic_vector(383 downto 0); -- 43 char + 5
   signal bcd_vect          : std_logic_vector(191 downto 0);

begin

   -- Strings which do not represent numbers are removed
   gnrmc_utc_vect    <= GNRMC_UTC_STR(79 downto 32) & GNRMC_UTC_STR(23 downto 0);
   gnrmc_lat_vect    <= GNRMC_LAT_STR(79 downto 48) & GNRMC_LAT_STR(39 downto 8);
   gnrmc_long_vect   <= GNRMC_LONG_STR(87 downto 48) & GNRMC_LONG_STR(39 downto 8);
   gnrmc_speed_vect  <= GNRMC_SPEED_STR(55 downto 24) & GNRMC_SPEED_STR(15 downto 0);
   gnrmc_course_vect <= GNRMC_COURSE_STR(47 downto 24) & GNRMC_COURSE_STR(15 downto 0);
   gnrmc_date_vect   <= GNRMC_DATE_STR;

   str_vect <= gnrmc_date_vect & gnrmc_course_vect & gnrmc_speed_vect &
               gnrmc_long_vect & gnrmc_lat_vect & gnrmc_utc_vect & GPGSA_FIX_STR &
               GNGSA_FIX_STR & GLGSA_FIX_STR & GBGSA_FIX_STR & GAGSA_FIX_STR;

   -- string to bcd conversion
   inst_str_to_bcd : entity work.str_to_bcd
      generic map (
         g_CHAR_N => 48
      )
      port map (
         CLK      => CLK,
         RESET_N  => RESET_N,
         CHAR_VEC => str_vect,
         BCD_VECT => bcd_vect
      );

   gnrmc_status_str_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         GNRMC_STATUS <= '0';
      elsif (CLK'event and CLK = '1') then
         if GNRMC_STATUS_STR = x"41" then
            GNRMC_STATUS <= '1'; -- Data valid
         else
            GNRMC_STATUS <= '0'; -- Navigation receiver warning
         end if;
      end if;

   end process gnrmc_status_str_proc;

   gnrmc_lat_n_s_str_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         GNRMC_LAT_N_S <= '0';
      elsif (CLK'event and CLK = '1') then
         if GNRMC_LAT_STR(7 downto 0) = x"4E" then
            GNRMC_LAT_N_S <= '0'; -- N
         else
            GNRMC_LAT_N_S <= '1'; -- S
         end if;
      end if;

   end process gnrmc_lat_n_s_str_proc;

   gnrmc_long_e_w_str_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         GNRMC_LONG_E_W <= '0';
      elsif (CLK'event and CLK = '1') then
         if GNRMC_LONG_STR(7 downto 0) = x"45" then
            GNRMC_LONG_E_W <= '0'; -- E
         else
            GNRMC_LONG_E_W <= '1'; -- W
         end if;
      end if;

   end process gnrmc_long_e_w_str_proc;

   -- conversion takes one clock cycle, so valid signal is delayed on clock cycle
   gagsa_valid_bcd_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         GAGSA_VALID_BCD <= '0';
         GBGSA_VALID_BCD <= '0';
         GLGSA_VALID_BCD <= '0';
         GNGSA_VALID_BCD <= '0';
         GPGSA_VALID_BCD <= '0';
         GNRMC_VALID_BCD <= '0';
      elsif (CLK'event and CLK = '1') then
         GAGSA_VALID_BCD <= GAGSA_VALID_STR;
         GBGSA_VALID_BCD <= GBGSA_VALID_STR;
         GLGSA_VALID_BCD <= GLGSA_VALID_STR;
         GNGSA_VALID_BCD <= GNGSA_VALID_STR;
         GPGSA_VALID_BCD <= GPGSA_VALID_STR;
         GNRMC_VALID_BCD <= GNRMC_VALID_STR;
      end if;

   end process gagsa_valid_bcd_proc;

   -- ----------------------------------------------------------------------------
   -- Output ports
   -- ----------------------------------------------------------------------------
   GAGSA_FIX_BCD    <= bcd_vect(3 downto 0);
   GBGSA_FIX_BCD    <= bcd_vect(7 downto 4);
   GLGSA_FIX_BCD    <= bcd_vect(11 downto 8);
   GNGSA_FIX_BCD    <= bcd_vect(15 downto 12);
   GPGSA_FIX_BCD    <= bcd_vect(19 downto 16);
   GNRMC_UTC_BCD    <= bcd_vect(55 downto 20);
   GNRMC_LAT_BCD    <= bcd_vect(87 downto 56);
   GNRMC_LONG_BCD   <= bcd_vect(123 downto 88);
   GNRMC_SPEED_BCD  <= bcd_vect(147 downto 124);
   GNRMC_COURSE_BCD <= bcd_vect(167 downto 148);
   GNRMC_DATE_BCD   <= bcd_vect(191 downto 168);

end architecture arch;


