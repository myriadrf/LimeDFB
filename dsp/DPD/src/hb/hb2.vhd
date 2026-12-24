-- ----------------------------------------------------------------------------
-- FILE:   hb2.vhd
-- DESCRIPTION:  HB2 implemented as interleaved polyphase filter
--    with programmable clock rate.
-- DATE:  July 25, 2001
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

entity hb2 is
   port (
      XI1   : in    std_logic_vector(17 downto 0); -- I input signal
      XQ1   : in    std_logic_vector(17 downto 0); -- Q input signal
      N     : in    std_logic_vector(7 downto 0);  -- Clock division ratio is 2^n
      SLEEP : in    std_logic;                     -- Sleep mode control
      CLK   : in    std_logic;                     -- Clock and reset
      RESET : in    std_logic;
      XEN   : out   std_logic;
      YI1   : out   std_logic_vector(17 downto 0); -- I output signal
      YQ1   : out   std_logic_vector(17 downto 0)  -- Q output signal
   );
end entity hb2;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture hb2_arch of hb2 is

   signal x       : std_logic_vector(24 downto 0);    -- Multiplexed xi and xq
   signal xe      : std_logic_vector(24 downto 0);    -- Even input
   signal xo      : std_logic_vector(24 downto 0);    -- Odd input
   signal ye      : std_logic_vector(24 downto 0);    -- Even output
   signal yo      : std_logic_vector(24 downto 0);    -- Odd output
   signal yia     : std_logic_vector(24 downto 0);    -- Advanced yi

   -- Enable and MUX select signal
   signal en, sel : std_logic;

   -- Component declarations
   -- use work.components.hb2e;
   -- use work.components.hb2o;
   -- for all: hb2e use entity work.hb2e(hb2e_arch);
   --  for all: hb2o use entity work.hb2o(hb2o_arch);
   --    use work.components.clkdiv;
   --    for all: clkdiv use entity work.clkdiv(clkdiv_arch);
   component hb2e is
      port (
         X     : in    std_logic_vector(24 downto 0); -- Input signal
         CLK   : in    std_logic;                     -- Clock and reset
         EN    : in    std_logic;
         RESET : in    std_logic;
         Y     : out   std_logic_vector(24 downto 0)  -- Output signal
      );
   end component hb2e;

   component clkdiv is
      port (
         N     : in    std_logic_vector(7 downto 0);  -- Clock division ratio is n+1
         SLEEP : in    std_logic;                     -- Sleep signal
         CLK   : in    std_logic;                     -- Clock and reset
         RESET : in    std_logic;
         EN    : out   std_logic                      -- Output enable signal
      );
   end component clkdiv;

   component hb2o is
      port (
         X     : in    std_logic_vector(24 downto 0); -- Input signal
         CLK   : in    std_logic;                     -- Clock and reset
         EN    : in    std_logic;
         RESET : in    std_logic;
         Y     : out   std_logic_vector(24 downto 0)  -- Output signal
      );
   end component hb2o;

   signal xi      : std_logic_vector(24 downto 0);    -- I input signal
   signal xq      : std_logic_vector(24 downto 0);    -- Q input signal

   signal yi      : std_logic_vector(24 downto 0);    -- I output signal
   signal yq      : std_logic_vector(24 downto 0);    -- Q output signal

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

   XEN <= sel;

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

   -- Even HB2 filter
   inst_even : hb2e
      port map (
         X     => xe,
         CLK   => CLK,
         EN    => en,
         RESET => RESET,
         Y     => ye
      );

   -- Odd HB2 filter
   inst_odd : hb2o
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

end architecture hb2_arch;
