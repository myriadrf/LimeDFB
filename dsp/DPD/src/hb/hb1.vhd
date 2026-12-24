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
      -- bilo je  (24 downto 0)
      XI1          : in    std_logic_vector(17 downto 0); -- I input signal
      XQ1          : in    std_logic_vector(17 downto 0); -- Q input signal
      N            : in    std_logic_vector(7 downto 0);  -- Clock division ratio is n+1
      SLEEP        : in    std_logic;
      DELAY        : in    std_logic;                     -- Sleep mode control
      CLK          : in    std_logic;                     -- Clock and reset
      RESET        : in    std_logic;
      XEN          : out   std_logic;                     -- HBI input enable
      YI1          : out   std_logic_vector(17 downto 0); -- I output signal
      YQ1          : out   std_logic_vector(17 downto 0)  -- Q output signal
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

   -- Component declarations
   -- use work.components.hb1e;
   -- use work.components.hb1o;
   -- use work.components.clkdiv;
   -- for all:hb1e use entity work.hb1e(hb1e_arch);
   -- for all:hb1o use entity work.hb1o(hb1o_arch);
   -- for all:clkdiv use entity work.clkdiv(clkdiv_arch);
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

   signal yq_0    : std_logic_vector(17 downto 0);
   signal yq_1    : std_logic_vector(17 downto 0);
   signal yq_2    : std_logic_vector(17 downto 0);
   signal yq_3    : std_logic_vector(17 downto 0);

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
         -- sel <= '0';
         sel <= '1';
      elsif CLK'event and CLK = '1' then
         if en = '1' then
            sel <= not sel;
         end if;
      end if;

   end process dff;

   XEN <= sel and en; -- dodao sam  and en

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

   --  --- Borko
   --  delayl: process (clk)
   --  begin
   --    if clk'event and clk = '1' then
   --      if en = '1' then
   --      yq_0 <= yq(24 downto 7);
   --      yq_1 <= yq_0;
   --      yq_2 <= yq_1;
   --      yq_3 <= yq_2;
   --     END IF;
   --    end if;
   --  end process;

   -- Delay  both
   latch : process (CLK, RESET) is
   begin

      if RESET = '0' then
         YI1 <= (others => '0');
         YQ1 <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if en = '1' then
            YI1 <= yi(24 downto 7);
            YQ1 <= yq(24 downto 7); -- yq_3; -- delay (always this)
         end if;
      end if;

   end process latch;

end architecture hb1_arch;


