-- ----------------------------------------------------------------------------
-- FILE:  clkdiv.vhd
-- DESCRIPTION:  Programmable clock divider. Division can be in the range 1-256.
-- DATE:  Sep 05, 2001
-- AUTHOR(s):  Microelectronic Centre Design Team
--    MUMEC
--    Bounds Green Road
--    N11 2NQ London
-- REVISIONS:  March 01, 2001:  Clich in 'en' signal eliminated.
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity clkdiv is
   port (
      N     : in    std_logic_vector(7 downto 0);  -- Clock division ratio is n+1
      SLEEP : in    std_logic;                     -- Sleep signal
      CLK   : in    std_logic;                     -- Clock and reset
      RESET : in    std_logic;
      EN    : out   std_logic                      -- Output enable signal
   );
end entity clkdiv;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture clkdiv_arch of clkdiv is

   -- Internal signals
   signal a, s : std_logic_vector(7 downto 0);
   signal ovfl : std_logic;

   -- Constant signals
   signal one  : std_logic_vector(7 downto 0);
   signal zero : std_logic;

   -- Component declaration
   -- use work.components.bcla8;
   -- for all:bcla8 use entity work.bcla8(bcla8_arch);

   component bcla8 is
      port (
         A    : in    std_logic_vector (7 downto 0);
         B    : in    std_logic_vector (7 downto 0);
         CIN  : in    std_logic;
         COUT : buffer std_logic;
         S    : buffer std_logic_vector (7 downto 0)
      );
   end component bcla8;

begin

   -- Set constant signals
   one  <= "00000001";
   zero <= '0';

   -- 8 bit adder
   inst_adder : bcla8
      port map (
         A    => a,
         B    => one,
         CIN  => zero,
         COUT => open,
         S    => s
      );

   -- Latch
   latch : process (CLK, RESET) is
   begin

      if RESET = '0' then
         a <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if ovfl = '1' and SLEEP = '0' then
            a <= (others => '0');
         elsif ovfl = '0' and SLEEP = '0' then
            a <= s;
         end if;
      end if;

   end process latch;

   -- Comparator
   ovfl <= '1' when a = N else
           '0';

   -- Construct output enable signal
   enl : process (CLK, RESET) is
   begin

      if RESET = '0' then
         EN <= '0';
      elsif CLK'event and CLK = '1' then
         EN <= (not SLEEP) and ovfl;
      end if;

   end process enl;

end architecture clkdiv_arch;
