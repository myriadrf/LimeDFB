-- ----------------------------------------------------------------------------
-- FILE:   hb1.vhd
-- DESCRIPTION:  HB1 implemented as interleaved polyphase filter
--    with programmable clock rate.
-- DATE:  July 26, 2001
-- AUTHOR(s):  Microelectronic Centre Design Team
--    MUMEC
--    Bounds Green Road
--    N11 2NQ London
-- TO DO:  Change enable signal generation circuitry by clkdev module.
-- REVISIONS:  Sep 12, 2001:  Clock division circuitry substituted by
--        clkdiv module.
-- ----------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_signed.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity hb1d is
   port (
      XI1   : in    std_logic_vector(17 downto 0);   -- I input signal
      XQ1   : in    std_logic_vector(17 downto 0);   -- Q input signal
      N     : in    std_logic_vector(7 downto 0);    -- Clock division ratio is n+1
      SLEEP : in    std_logic;                       -- Sleep mode control
      CLK   : in    std_logic;                       -- Clock and reset
      RESET : in    std_logic;
      YEN   : out   std_logic;                       -- HBI output enable
      YI1   : out   std_logic_vector(17 downto 0);   -- I output signal
      YQ1   : out   std_logic_vector(17 downto 0)    -- Q output signal
   );
end entity hb1d;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture hb1d_arch of hb1d is

   signal lei     : std_logic_vector(24 downto 0);
   signal loi     : std_logic_vector(24 downto 0);
   signal li      : std_logic_vector(24 downto 0);             -- Input stage latches, I
   signal leq     : std_logic_vector(24 downto 0);
   signal loq     : std_logic_vector(24 downto 0);
   signal lq      : std_logic_vector(24 downto 0);             -- Input stage latches, Q
   signal la      : std_logic_vector(24 downto 0);
   signal lb      : std_logic_vector(24 downto 0);
   signal lc      : std_logic_vector(24 downto 0);
   signal ld      : std_logic_vector(24 downto 0);             -- Output stage latches, Q
   signal xe, xo  : std_logic_vector(24 downto 0);             -- Multiplexed data
   signal ye      : std_logic_vector(24 downto 0);             -- Even output
   signal yo      : std_logic_vector(24 downto 0);             -- Odd output

   signal yrez    : std_logic_vector(25 downto 0);
   signal y       : std_logic_vector(24 downto 0);

   -- Enable and MUX select signal
   signal en, sel : std_logic;

   -- Component declarations
   -- use work.components.hb1e;
   -- use work.components.hb1o;
   -- use work.components.clkdiv;
   -- use work.components.add26;
   -- for all:hb1e use entity work.hb1e(hb1e_arch);
   -- for all:hb1o use entity work.hb1o(hb1o_arch);
   -- for all:clkdiv use entity work.clkdiv(clkdiv_arch);
   -- for all:add26 use entity work.add26(add26_arch);

   component add26 is
      port (
         A     : in    std_logic_vector(25 downto 0);          -- Inputs
         B     : in    std_logic_vector(25 downto 0);
         CIN   : in    std_logic;
         CLK   : in    std_logic;                              -- Clock and reset
         EN    : in    std_logic;                              -- Enable
         RESET : in    std_logic;
         S     : out   std_logic_vector(25 downto 0);          -- Output signal
         COUT  : out   std_logic
      );
   end component add26;

   component hb1e is
      port (
         X     : in    std_logic_vector(24 downto 0);          -- Input signal
         CLK   : in    std_logic;                              -- Clock and reset
         EN    : in    std_logic;
         RESET : in    std_logic;
         Y     : out   std_logic_vector(24 downto 0)           -- Output signal
      );
   end component hb1e;

   component clkdiv is
      port (
         N     : in    std_logic_vector(7 downto 0);           -- Clock division ratio is n+1
         SLEEP : in    std_logic;                              -- Sleep signal
         CLK   : in    std_logic;                              -- Clock and reset
         RESET : in    std_logic;
         EN    : out   std_logic                               -- Output enable signal
      );
   end component clkdiv;

   component hb1o is
      port (
         X     : in    std_logic_vector(24 downto 0);          -- Input signal
         CLK   : in    std_logic;                              -- Clock and reset
         EN    : in    std_logic;
         RESET : in    std_logic;
         Y     : out   std_logic_vector(24 downto 0)           -- Output signal
      );
   end component hb1o;

   signal xi      : std_logic_vector(24 downto 0);             -- I input signal
   signal xq      : std_logic_vector(24 downto 0);             -- Q input signal

   signal yi      : std_logic_vector(24 downto 0);             -- I output signal
   signal yq      : std_logic_vector(24 downto 0);             -- Q output signal

begin

   xi <= XI1(17 downto 0) & "0000000";
   xq <= XQ1(17 downto 0) & "0000000";

   YI1 <= yi(24 downto 7);
   YQ1 <= yq(24 downto 7);

   -- Clock division
   inst_clkd : clkdiv
      port map (
         N     => N,
         CLK   => CLK,
         RESET => RESET,
         SLEEP => SLEEP,
         EN    => en
      );

   -- MUX select signal
   dff : process (CLK, RESET) is
   begin

      if RESET = '0' then
         -- sel <= '0';
         sel <= '1';
      elsif CLK'event and CLK = '1' then
         if en = '1' then
            sel <= not sel;
         end if;
      end if;

   end process dff;

   YEN <= sel;

   -- Arrange input I
   lai : process (CLK, RESET) is
   begin

      if RESET = '0' then
         lei <= (others => '0');
         loi <= (others => '0');
         li  <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if en = '1' then
            li <= xi;
            if sel = '1' then
               lei <= xi;
               loi <= li;
            end if;
         end if;
      end if;

   end process lai;

   -- Even filter input
   xe <= lei when sel = '1' else
         leq;

   -- Arrange input Q
   laq : process (CLK, RESET) is
   begin

      if RESET = '0' then
         leq <= (others => '0');
         loq <= (others => '0');
         lq  <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if en = '1' then
            lq <= xq;
            if sel = '1' then
               leq <= xq;
               loq <= lq;
            end if;
         end if;
      end if;

   end process laq;

   -- Odd filter input
   xo <= loi when sel = '1' else
         loq;

   -- Even HB1 filter
   inst_even : hb1e
      port map (
         X     => xe,
         CLK   => CLK,
         EN    => en,
         RESET => RESET,
         Y     => ye
      );

   -- Odd HB1 filter
   inst_odd : hb1o
      port map (
         X     => xo,
         CLK   => CLK,
         EN    => en,
         RESET => RESET,
         Y     => yo
      );

   -- Adder
   -- yrez <= std_logic_vector(signed(ye(24)&ye) + signed(yo(24)&yo));
   -- y <= yrez(25 downto 1);

   -- Adder
   inst_add : add26
      port map (
         A(25)          => ye(24),
         A(24 downto 0) => ye,
         B(25)          => yo(24),
         B(24 downto 0) => yo,
         CIN            => '0',
         CLK            => CLK,
         EN             => en,
         RESET          => RESET,
         S              => yrez,
         COUT           => open
      );

   y <= yrez(25 downto 1);

   -- Arrange Output
   lao : process (CLK, RESET) is
   begin

      if RESET = '0' then
         la <= (others => '0');
         lb <= (others => '0');
         lc <= (others => '0');
         ld <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if en = '1' then
            la <= y;
            if sel = '1' then
               lb <= la;
               ld <= lc;
               lc <= y;
            end if;
         end if;
      end if;

   end process lao;

   yi <= lb;
   -- yq <= Lc;
   yq <= ld;

end architecture hb1d_arch;












