-- ----------------------------------------------------------------------------
-- FILE:          str_to_bcd.vhd
-- DESCRIPTION:   Converts data coded as string to BCD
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

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity str_to_bcd is
   generic (
      g_CHAR_N      : integer := 2
   );
   port (
      CLK         : in    std_logic;
      RESET_N     : in    std_logic;

      CHAR_VEC    : in    std_logic_vector(g_CHAR_N * 8 - 1 downto 0);
      BCD_VECT    : out   std_logic_vector(g_CHAR_N * 4 - 1 downto 0)
   );
end entity str_to_bcd;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of str_to_bcd is

   -- declare signals,  components here

   -- ----------------------------------------------------------------------------
   -- Converts decimal number string to BCD number function
   -- ----------------------------------------------------------------------------

   function fstr_to_bcd (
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

         when others =>
            return x"0";

      end case;

   end function fstr_to_bcd;

begin

   -- ----------------------------------------------------------------------------
   -- Output register
   -- ----------------------------------------------------------------------------
   bcd_vect_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         BCD_VECT <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         for i in 0 to g_CHAR_N - 1 loop
            BCD_VECT(i * 4 + 4 - 1 downto i * 4) <= fstr_to_bcd(CHAR_VEC(i * 8 + 8 - 1 downto i * 8));
         end loop;
      end if;

   end process bcd_vect_proc;

end architecture arch;


