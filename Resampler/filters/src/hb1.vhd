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

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity hb1 is
   port (
      XI1    : in    std_logic_vector(17 downto 0); -- I input signal
      XQ1    : in    std_logic_vector(17 downto 0); -- Q input signal
      N      : in    std_logic_vector(7 downto 0);  -- Clock division ratio is n+1
      SLEEP  : in    std_logic;
      DELAY  : in    std_logic;                     -- Sleep mode control
      CLK    : in    std_logic;                     -- Clock and reset
      RESET  : in    std_logic;
      BYPASS : in    std_logic;
      XEN    : out   std_logic;                     -- HBI input enable
      OEN    : out   std_logic;                     -- Exposed internal en signal
      YI1    : out   std_logic_vector(17 downto 0); -- I output signal
      YQ1    : out   std_logic_vector(17 downto 0)  -- Q output signal
   );
end entity hb1;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture hb1_arch of hb1 is

   signal xi      : std_logic_vector(24 downto 0);    -- I input signal
   signal xq      : std_logic_vector(24 downto 0);    -- Q input signal

   signal yi      : std_logic_vector(24 downto 0);    -- I output signal
   signal yq      : std_logic_vector(24 downto 0);    -- Q output signal
   signal x       : std_logic_vector(24 downto 0);    -- Multiplexed xi and xq
   signal xe      : std_logic_vector(24 downto 0);    -- Even input
   signal xo      : std_logic_vector(24 downto 0);    -- Odd input
   signal ye      : std_logic_vector(24 downto 0);    -- Even output
   signal yo      : std_logic_vector(24 downto 0);    -- Odd output
   signal yia     : std_logic_vector(24 downto 0);    -- Advanced yi

   -- Enable and MUX select signal
   signal en, sel : std_logic;

   signal yqprim  : std_logic_vector(17 downto 0);
   signal yqsec   : std_logic_vector(17 downto 0);
   signal yqter   : std_logic_vector(17 downto 0);
   signal yqquad  : std_logic_vector(17 downto 0);
   signal yi2     : std_logic_vector(17 downto 0);
   signal yq2     : std_logic_vector(17 downto 0);
   -- constant delay: std_logic:='1';

   component hb1e is
      port (
         X     : in    std_logic_vector(24 downto 0); -- Input signal
         CLK   : in    std_logic;                     -- Clock and reset
         EN    : in    std_logic;
         RESET : in    std_logic;
         Y     : out   std_logic_vector(24 downto 0)  -- Output signal
      );
   end component hb1e;

   component clkdiv is
      port (
         N     : in    std_logic_vector(7 downto 0);  -- Clock division ratio is n+1
         SLEEP : in    std_logic;                     -- Sleep signal
         CLK   : in    std_logic;                     -- Clock and reset
         RESET : in    std_logic;
         EN    : out   std_logic                      -- Output enable signal
      );
   end component clkdiv;

   component hb1o is
      port (
         X     : in    std_logic_vector(24 downto 0); -- Input signal
         CLK   : in    std_logic;                     -- Clock and reset
         EN    : in    std_logic;
         RESET : in    std_logic;
         Y     : out   std_logic_vector(24 downto 0)  -- Output signal
      );
   end component hb1o;

begin

   xi <= XI1(17 downto 0) & "0000000";
   xq <= XQ1(17 downto 0) & "0000000";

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
         sel <= '1';
      elsif CLK'event and CLK = '1' then
         if en = '1' then
            sel <= NOT sel;
         end if;
      end if;

   end process dff;

   XEN <= sel and en;

   -- Multiplex xi and xq
   x <= xi when sel = '1' else
        xq;

   -- Latch La
   la : process (CLK, RESET) is
   begin

      if RESET = '0' then
         xe <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if en = '1' then
            xe <= x;
         end if;
      end if;

   end process la;

   -- Latch Lb
   lb : process (CLK, RESET) is
   begin

      if RESET = '0' then
         xo <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if en = '1' then
            xo <= xe;
         end if;
      end if;

   end process lb;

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

   -- Multiplex ye and yo to construct yia and yq
   yia <= ye when sel = '1' else
          yo;
   yq  <= ye when sel = '0' else
          yo;

   -- Delay yia one clock cycle to align it with ya

   le : process (CLK, RESET) is
   begin

      if RESET = '0' then
         yi <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if en = '1' then
            yi <= yia;
         end if;
      end if;

   end process le;

   --- Borko
   delayl : process (CLK) is
   begin

      if CLK'event and CLK = '1' then
         yqprim <= yq(24 downto 7);
         yqsec  <= yqprim;
         yqter  <= yqsec;
         yqquad <= yqter;
      end if;

   end process delayl;

   -- Delay  both
   latch : process (CLK, RESET) is
   begin

      if RESET = '0' then
         yi2 <= (others => '0');
         yq2 <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if en = '1' then
            yi2 <= yi(24 downto 7);
            if DELAY = '0' then
               yq2 <= yq(24 downto 7);
            else
               yq2 <= yqquad;
            end if;
         end if;
      end if;

   end process latch;

   YI1 <= yi2 when BYPASS = '0' else
          XI1;
   YQ1 <= yq2 when BYPASS = '0' else
          XQ1;
   OEN <= en;

end architecture hb1_arch;
