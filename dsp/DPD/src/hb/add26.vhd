-- ----------------------------------------------------------------------------
-- FILE:   add26.vhd
-- DESCRIPTION:  26 bit pipelined adder.
-- DATE:  Aug 24, 2001
-- AUTHOR(s):  Microelectronic Centre Design Team
--    MUMEC
--    Bounds Green Road
--    N11 2NQ London
-- REVISIONS:
-- ----------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity add26 is
   port (
      A     : in    std_logic_vector(25 downto 0); -- Inputs
      B     : in    std_logic_vector(25 downto 0);
      CIN   : in    std_logic;
      CLK   : in    std_logic;                     -- Clock and reset
      EN    : in    std_logic;                     -- Enable
      RESET : in    std_logic;
      S     : out   std_logic_vector(25 downto 0); -- Output signal
      COUT  : out   std_logic
   );
end entity add26;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture add26_arch of add26 is

   -- Internal signals
   signal a4aa    : std_logic_vector(1 downto 0);
   signal a4a     : std_logic_vector(1 downto 0);
   signal a4      : std_logic_vector(1 downto 0);
   signal b4aa    : std_logic_vector(1 downto 0);
   signal b4a     : std_logic_vector(1 downto 0);
   signal b4      : std_logic_vector(1 downto 0);
   signal s4      : std_logic_vector(1 downto 0);
   signal c4      : std_logic;

   signal a3a     : std_logic_vector(7 downto 0);
   signal a3      : std_logic_vector(7 downto 0);
   signal b3a     : std_logic_vector(7 downto 0);
   signal b3      : std_logic_vector(7 downto 0);
   signal s3      : std_logic_vector(7 downto 0);
   signal s3d     : std_logic_vector(7 downto 0);
   signal c3, c3l : std_logic;

   signal a2      : std_logic_vector(7 downto 0);
   signal b2      : std_logic_vector(7 downto 0);
   signal s2      : std_logic_vector(7 downto 0);
   signal s2d     : std_logic_vector(7 downto 0);
   signal s2dd    : std_logic_vector(7 downto 0);
   signal c2, c2l : std_logic;

   signal s1      : std_logic_vector(7 downto 0);
   signal s1d     : std_logic_vector(7 downto 0);
   signal s1dd    : std_logic_vector(7 downto 0);
   signal s1ddd   : std_logic_vector(7 downto 0);
   signal c1, c1l : std_logic;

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

   -- Latch a
   latcha : process (CLK, RESET) is
   begin

      if RESET = '0' then
         a4aa <= (others => '0');
         b4aa <= (others => '0');
         a3a  <= (others => '0');
         b3a  <= (others => '0');
         a2   <= (others => '0');
         b2   <= (others => '0');
         c1l  <= '0';
         s1d  <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if EN = '1' then
            a4aa <= A(25 downto 24);
            b4aa <= B(25 downto 24);
            a3a  <= A(23 downto 16);
            b3a  <= B(23 downto 16);
            a2   <= A(15 downto 8);
            b2   <= B(15 downto 8);
            c1l  <= c1;
            s1d  <= s1;
         end if;
      end if;

   end process latcha;

   -- Latch b
   latchb : process (CLK, RESET) is
   begin

      if RESET = '0' then
         a4a  <= (others => '0');
         b4a  <= (others => '0');
         a3   <= (others => '0');
         b3   <= (others => '0');
         c2l  <= '0';
         s2d  <= (others => '0');
         s1dd <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if EN = '1' then
            a4a  <= a4aa;
            b4a  <= b4aa;
            a3   <= a3a;
            b3   <= b3a;
            c2l  <= c2;
            s2d  <= s2;
            s1dd <= s1d;
         end if;
      end if;

   end process latchb;

   -- Latch c
   latchc : process (CLK, RESET) is
   begin

      if RESET = '0' then
         a4    <= (others => '0');
         b4    <= (others => '0');
         c3l   <= '0';
         s3d   <= (others => '0');
         s2dd  <= (others => '0');
         s1ddd <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if EN = '1' then
            a4    <= a4a;
            b4    <= b4a;
            c3l   <= c3;
            s3d   <= s3;
            s2dd  <= s2d;
            s1ddd <= s1dd;
         end if;
      end if;

   end process latchc;

   -- Latch d
   latchd : process (CLK, RESET) is
   begin

      if RESET = '0' then
         S    <= (others => '0');
         COUT <= '0';
      elsif CLK'event and CLK = '1' then
         if EN = '1' then
            S(25 downto 24) <= s4;
            S(23 downto 16) <= s3d;
            S(15 downto 8)  <= s2dd;
            S(7 downto 0)   <= s1ddd;
            COUT            <= c4;
         end if;
      end if;

   end process latchd;

   -- Low significant bits adder
   inst_addera : bcla8
      port map (
         A    => A(7 downto 0),
         B    => B(7 downto 0),
         CIN  => CIN,
         COUT => c1,
         S    => s1
      );

   -- Medium significant bits adder
   inst_adderb : bcla8
      port map (
         A    => a2,
         B    => b2,
         CIN  => c1l,
         COUT => c2,
         S    => s2
      );

   -- High significant bits adder
   inst_adderc : bcla8
      port map (
         A    => a3,
         B    => b3,
         CIN  => c2l,
         COUT => c3,
         S    => s3
      );

   -- Additional 2 bit adder
   inst_adderd : bcla2
      port map (
         A    => a4,
         B    => b4,
         CIN  => c3l,
         COUT => c4,
         S    => s4
      );

end architecture add26_arch;
