-- ----------------------------------------------------------------------------
-- FILE:   ta26.vhd
-- DESCRIPTION:  26 bit tap adder.
-- DATE:  Jul 24, 2001
-- AUTHOR(s):  Microelectronic Centre Design Team
--    MUMEC
--    Bounds Green Road
--    N11 2NQ London
-- REVISIONS:  July 27:  Datapath width changed to 26.
-- ----------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ------------------------------------ ---------------------------------------

entity ta26 is
   port (
      A     : in    std_logic_vector(25 downto 0); -- Inputs
      B     : in    std_logic_vector(25 downto 0);
      SIGN  : in    std_logic;                     -- Sign bit for 'a'
      CLK   : in    std_logic;                     -- Clock and reset
      EN    : in    std_logic;                     -- Enable
      RESET : in    std_logic;
      S     : buffer std_logic_vector(25 downto 0) -- Output signal
   );
end entity ta26;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture ta26_arch of ta26 is

   -- Carry signals
   signal c1      : std_logic;
   signal c1l     : std_logic;
   signal c2      : std_logic;
   signal c2l     : std_logic;
   signal c3      : std_logic;
   signal c3l     : std_logic;

   -- Delayed versions of sign bit
   signal signl   : std_logic;
   signal signll  : std_logic;
   signal signlll : std_logic;

   -- Inverted version of 'a' input signal
   signal a1      : std_logic_vector(7 downto 0);
   signal a2      : std_logic_vector(7 downto 0);
   signal a3      : std_logic_vector(7 downto 0);
   signal a4      : std_logic_vector(1 downto 0);

   -- Component declarations
   -- use work.components.bcla2;
   -- use work.components.bcla8;
   -- for all:bcla2 use entity work.bcla2(bcla2_arch);
   -- for all:bcla8 use entity work.bcla8(bcla8_arch);

   component bcla2 is
      port (
         A    : in    std_logic_vector (1 downto 0);
         B    : in    std_logic_vector (1 downto 0);
         CIN  : in    std_logic;

         S    :    buffer std_logic_vector (1 downto 0);
         COUT : buffer std_logic
      );
   end component bcla2;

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

   -- LATCHES
   latches : process (CLK, RESET) is
   begin

      if RESET = '0' then
         c1l     <= '0';
         c2l     <= '0';
         c3l     <= '0';
         signl   <= '0';
         signll  <= '0';
         signlll <= '0';
      elsif CLK'event and CLK = '1' then
         if EN = '1' then
            c1l     <= c1;
            c2l     <= c2;
            c3l     <= c3;
            signl   <= SIGN;
            signll  <= signl;
            signlll <= signll;
         end if;
      end if;

   end process latches;

   -- Invert 'a' input if sign = 1
   a1 <= A(7 downto 0) when SIGN = '0' else
         not A(7 downto 0);
   a2 <= A(15 downto 8) when signl = '0' else
         not A(15 downto 8);
   a3 <= A(23 downto 16) when signll = '0' else
         not A(23 downto 16);
   a4 <= A(25 downto 24) when signlll = '0' else
         not A(25 downto 24);

   -- Low significant bits adder
   inst_addera : bcla8
      port map (
         A    => a1,
         B    => B(7 downto 0),
         CIN  => SIGN,
         COUT => c1,
         S    => S(7 downto 0)
      );

   -- Medium significant bits adder
   inst_adderb : bcla8
      port map (
         A    => a2,
         B    => B(15 downto 8),
         CIN  => c1l,
         COUT => c2,
         S    => S(15 downto 8)
      );

   -- High significant bits adder
   inst_adderc : bcla8
      port map (
         A    => a3,
         B    => B(23 downto 16),
         CIN  => c2l,
         COUT => c3,
         S    => S(23 downto 16)
      );

   -- Additional 2 bit adder
   inst_adderd : bcla2
      port map (
         A    => a4,
         B    => B(25 downto 24),
         CIN  => c3l,
         COUT => open,
         S    => S(25 downto 24)
      );

end architecture ta26_arch;
