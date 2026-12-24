-- ----------------------------------------------------------------------------
-- FILE:          alive.vhd
-- DESCRIPTION:   Frequency divider implementation using counter.
-- DATE:          4:19 PM Monday, September 22, 2014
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
-- Entity
-- ----------------------------------------------------------------------------

entity alive is
   port (
      CLK      : in    std_logic;
      RESET_N  : in    std_logic;
      BEAT     : out   std_logic
   );
end entity alive;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture alive_arch of alive is

   signal cnt : unsigned (24 downto 0);

begin

   cntp : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         cnt <= cnt + 1;
      end if;

   end process cntp;

   BEAT <= cnt(24);

end architecture alive_arch;

