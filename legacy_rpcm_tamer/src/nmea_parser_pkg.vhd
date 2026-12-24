-- ----------------------------------------------------------------------------
-- FILE:          nmea_parser_pkg.vhd
-- DESCRIPTION:   parser constants and functions for nmea_parser
-- DATE:          11:07 AM Tuesday, February 27, 2018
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
-- Package declaration
-- ----------------------------------------------------------------------------
package nmea_parser_pkg is

   -- Converts string to std_logic_vector

   function str_to_slv (
      s: string
   )
      return std_logic_vector;

   -- Converts std_logic_vector in string representation

   function hex_to_slv (
      h: std_logic_vector
   )
      return std_logic_vector;

   -- Function to convert 8 ASCII hex characters to a 32-bit std_logic_vector

   function ascii_hex_to_std_logic_vector (
      ascii_hex : in std_logic_vector(8 * 8 - 1 downto 0)
   )
      return std_logic_vector;

   function str_to_decimal_slv (
      input_str : std_logic_vector
   )
      return std_logic_vector;

   -- Constants
   constant c_DOLLAR   : std_logic_vector(7 downto 0);  -- Sentence start delimiter
   constant c_COMMA    : std_logic_vector(7 downto 0);  -- Comma, data field separator
   constant c_ASTERISK : std_logic_vector(7 downto 0);  -- Asterisk, Checksum separator
   constant c_GP       : std_logic_vector(15 downto 0); -- Talker ID = GPS
   constant c_GN       : std_logic_vector(15 downto 0); -- Talker ID = Multi-GNSS

   constant c_GSA : std_logic_vector(23 downto 0); -- Sentence ID = GNSS DOP and Active Satellites

   constant c_GAGSA : std_logic_vector(39 downto 0);
   constant c_GBGSA : std_logic_vector(39 downto 0);
   constant c_GLGSA : std_logic_vector(39 downto 0);
   constant c_GNGSA : std_logic_vector(39 downto 0);
   constant c_GPGSA : std_logic_vector(39 downto 0);
   constant c_GNGGA : std_logic_vector(39 downto 0);
   constant c_GNRMC : std_logic_vector(39 downto 0);

   constant c_TALKER_ID_LEN   : integer := 2;
   constant c_SENTENCE_ID_LEN : integer := 3;
   constant c_CHECKSUM_LEN    : integer := 2;

   -- sentence data field numbers starts from 1
   constant c_GSA_FIX_D : integer := 2;
   constant c_GGA_UTC_D : integer := 1;
   -- RMC Recommended Minimum Specific GNSS Data field numbers
   constant c_RMC_UTC_D      : integer := 1;
   constant c_RMC_STAT_D     : integer := 2;
   constant c_RMC_LAT_D0     : integer := 3;
   constant c_RMC_LAT_D1     : integer := 4;
   constant c_RMC_LONG_D0    : integer := 5;
   constant c_RMC_LONG_D1    : integer := 6;
   constant c_RMC_SPEED_D    : integer := 7;
   constant c_RMC_COURSE_D   : integer := 8;
   constant c_RMC_DATE_D     : integer := 9;
   constant c_RMC_MAG_VAR_D0 : integer := 10;
   constant c_RMC_MAG_VAR_D1 : integer := 11;
   constant c_RMC_MAG_VAR_D2 : integer := 12;

   constant c_RMC_UTC_MAX_CHAR     : integer := 10;
   constant c_RMC_STAT_MAX_CHAR    : integer := 1;
   constant c_RMC_LAT_MAX_CHAR     : integer := 11;
   constant c_RMC_LONG_MAX_CHAR    : integer := 12;
   constant c_RMC_SPEED_MAX_CHAR   : integer := 7;
   constant c_RMC_COURSE_MAX_CHAR  : integer := 6;
   constant c_RMC_DATE_MAX_CHAR    : integer := 6;
   constant c_RMC_MAG_VAR_MAX_CHAR : integer := 2;

   constant c_IIENA_EN_D0 : integer := 1;

   constant c_IIRST_CNTRST_D0 : integer := 1;

   constant c_IIIRQ_EN_D0  : integer := 1;
   constant c_IIIRQ_RST_D1 : integer := 2;

   constant c_IICFG_1S_TARGET_D0   : integer := 1;
   constant c_IICFG_1S_TOL_D1      : integer := 2;
   constant c_IICFG_10S_TARGET_D2  : integer := 3;
   constant c_IICFG_10S_TOL_D3     : integer := 4;
   constant c_IICFG_100S_TARGET_D4 : integer := 5;
   constant c_IICFG_100S_TOL_D5    : integer := 6;

   constant c_IICFG_1S_TARGET_MAX_CHAR   : integer := 8;
   constant c_IICFG_1S_TOL_MAX_CHAR      : integer := 4;
   constant c_IICFG_10S_TARGET_MAX_CHAR  : integer := 8;
   constant c_IICFG_10S_TOL_MAX_CHAR     : integer := 4;
   constant c_IICFG_100S_TARGET_MAX_CHAR : integer := 8;
   constant c_IICFG_100S_TOL_MAX_CHAR    : integer := 4;

   -- types

   type t_TALKER_ID is array (0 to 1) of std_logic_vector(7 downto 0);

   type t_SENTENCE_ID is array (0 to 2) of std_logic_vector(7 downto 0);

end package nmea_parser_pkg;

-- ----------------------------------------------------------------------------
-- Package body
-- ----------------------------------------------------------------------------

package body nmea_parser_pkg is

   -- ----------------------------------------------------------------------------
   -- Convert string to std_logic_vector
   -- ----------------------------------------------------------------------------

   function str_to_slv (
      s: string
   ) return std_logic_vector is
      constant c_SS   : string(1 to s'length) := s;
      variable answer : std_logic_vector(1 to 8 * s'length);
      variable p      : integer;
      variable c      : integer;
   begin
      for i in c_SS'range loop
         p                  := 8 * i;
         c                  := character'pos(c_SS(i));
         answer(p - 7 to p) := std_logic_vector(to_unsigned(c, 8));
      end loop;
      return answer;
   end function str_to_slv;

   function hex_to_slv (
      h : std_logic_vector
   ) return std_logic_vector is
      constant c_HH : std_logic_vector(7 downto 0) := h;
   begin

      case c_HH is

         when x"30" =>
            return x"0";

         when x"31" =>
            return x"1";

         when x"32" =>
            return x"2";

         when x"33" =>
            return x"3";

         when x"34" =>
            return x"4";

         when x"35" =>
            return x"5";

         when x"36" =>
            return x"6";

         when x"37" =>
            return x"7";

         when x"38" =>
            return x"8";

         when x"39" =>
            return x"9";

         when x"41" | x"61" =>
            return x"A";

         when x"42" | x"62" =>
            return x"B";

         when x"43" | x"63" =>
            return x"C";

         when x"44" | x"64" =>
            return x"D";

         when x"45" | x"65" =>
            return x"E";

         when x"46" | x"66" =>
            return x"F";

         when others =>
            return x"0";

      end case;

   end function hex_to_slv;

   -- Function to convert 8 ASCII hex characters to a 32-bit std_logic_vector

   function ascii_hex_to_std_logic_vector (
      ascii_hex : in std_logic_vector(8 * 8 - 1 downto 0)
   ) return std_logic_vector is
      variable result : std_logic_vector(31 downto 0);
   begin
      result(31 downto 28) := hex_to_slv(ascii_hex(63 downto 56));  -- Most significant ASCII character
      result(27 downto 24) := hex_to_slv(ascii_hex(55 downto 48));
      result(23 downto 20) := hex_to_slv(ascii_hex(47 downto 40));
      result(19 downto 16) := hex_to_slv(ascii_hex(39 downto 32));
      result(15 downto 12) := hex_to_slv(ascii_hex(31 downto 24));
      result(11 downto 8)  := hex_to_slv(ascii_hex(23 downto 16));
      result(7 downto 4)   := hex_to_slv(ascii_hex(15 downto 8));
      result(3 downto 0)   := hex_to_slv(ascii_hex(7 downto 0));    -- Least significant ASCII character
      return result;
   end function ascii_hex_to_std_logic_vector;

   -- Function to convert a std_logic_vector containing ASCII characters representing a decimal number
   -- into a 32-bit std_logic_vector representing the binary value of the decimal number

   function str_to_decimal_slv (
      input_str : std_logic_vector
   ) return std_logic_vector is
      variable result       : unsigned(31 downto 0) := (others => '0');  -- 32-bit result initialized to 0
      variable temp_digit   : integer;
      constant c_ASCII_ZERO : integer               := character'pos('0');  -- ASCII value of '0'
      variable dec_value    : unsigned(31 downto 0) := (others => '0');  -- Variable to accumulate the decimal value
      variable len          : integer               := input_str'length / 8;  -- Length of input string in characters
   begin
      -- Iterate over the input string in chunks of 8 bits (1 byte) representing ASCII characters
      for i in 0 to len - 1 loop
         -- Convert the ASCII character at position i into its decimal digit (starting from most significant character)
         temp_digit := to_integer(unsigned(input_str((len - 1 - i) * 8 + 7 downto (len - 1 - i) * 8)));  -- Extract 8-bit ASCII value

         -- Subtract ASCII '0' to get the actual integer value of the digit
         temp_digit := temp_digit - c_ASCII_ZERO;

         -- Check if the character was indeed a valid digit (0-9)
         if temp_digit >= 0 and temp_digit <= 9 then
            -- Multiply the current result by 10 (decimal shift) and add the new digit
            dec_value := resize(dec_value * 10, 32) + to_unsigned(temp_digit, 32);
         end if;

      end loop;

      -- Return the result as a std_logic_vector
      result := dec_value;
      return std_logic_vector(result);
   end function str_to_decimal_slv;

   -- ----------------------------------------------------------------------------
   -- Deferred constants
   -- ----------------------------------------------------------------------------
   constant c_DOLLAR   : std_logic_vector(7 downto 0) := str_to_slv("$");
   constant c_COMMA    : std_logic_vector(7 downto 0) := str_to_slv(",");
   constant c_ASTERISK : std_logic_vector(7 downto 0) := str_to_slv("*");

   constant c_GP : std_logic_vector(15 downto 0) := str_to_slv("GP");
   constant c_GN : std_logic_vector(15 downto 0) := str_to_slv("GN");

   constant c_GSA : std_logic_vector(23 downto 0) := str_to_slv("GSA");

   constant c_GAGSA : std_logic_vector(39 downto 0) := str_to_slv("GAGSA");
   constant c_GBGSA : std_logic_vector(39 downto 0) := str_to_slv("GBGSA");
   constant c_GLGSA : std_logic_vector(39 downto 0) := str_to_slv("GLGSA");
   constant c_GNGSA : std_logic_vector(39 downto 0) := str_to_slv("GNGSA");
   constant c_GPGSA : std_logic_vector(39 downto 0) := str_to_slv("GPGSA");
   constant c_GNGGA : std_logic_vector(39 downto 0) := str_to_slv("GNGGA");
   constant c_GNRMC : std_logic_vector(39 downto 0) := str_to_slv("GNRMC");

end package body nmea_parser_pkg;


