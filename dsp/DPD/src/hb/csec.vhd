-- ----------------------------------------------------------------------------
-- FILE:  csec.vhd
-- DESCRIPTION:  Common sub-expressions calculation block.
-- DATE:  July 24, 2001
-- AUTHOR(s):  Microelectronic Centre Design Team
--    MUMEC
--    Bounds Green Road
--    N11 2NQ London
-- REVISIONS:  July 27:  Datapath width changed to 26.
--        Input inverted and latched not to produce
--        short gleches at the filter start up.
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ------------------------------------ ---------------------------------------

entity csec is
   port (
      X     : in    std_logic_vector(24 downto 0);
      CLK   : in    std_logic;                       -- Clock and reset
      EN    : in    std_logic;                       -- Enable
      RESET : in    std_logic;
      XP    : out   std_logic_vector(25 downto 0);   -- x*(1+1/4)
      XO    : out   std_logic_vector(25 downto 0);   -- just delayed x
      XM    : out   std_logic_vector(25 downto 0)    -- x*(1-1/4)
   );
end entity csec;

-- ----------------------------------------------------------------------------
-- Architecture of csec
-- ----------------------------------------------------------------------------

architecture csec_arch of csec is

   -- Delayed versions of the input signal
   signal xl          : std_logic_vector(24 downto 0);
   signal xll,  xlll  : std_logic_vector(25 downto 0);

   -- Inverted and delayed input
   signal xi,   xil   : std_logic_vector(24 downto 0);
   signal xill, xilll : std_logic_vector(25 downto 0);

   -- Carry in signals
   signal c1m         : std_logic;
   signal c1ml        : std_logic;
   signal c2m         : std_logic;
   signal c2ml        : std_logic;
   signal c3m         : std_logic;
   signal c3ml        : std_logic;
   signal c1p         : std_logic;
   signal c1pl        : std_logic;
   signal c2p         : std_logic;
   signal c2pl        : std_logic;
   signal c3p         : std_logic;
   signal c3pl        : std_logic;

   -- Signals to align the results in time
   signal sm          : std_logic_vector(25 downto 0);
   signal sml         : std_logic_vector(23 downto 0);
   signal smll        : std_logic_vector(15 downto 0);
   signal smlll       : std_logic_vector(7 downto 0);

   signal sp          : std_logic_vector(25 downto 0);
   signal spl         : std_logic_vector(23 downto 0);
   signal spll        : std_logic_vector(15 downto 0);
   signal splll       : std_logic_vector(7 downto 0);

   -- Logic constants
   signal one,  zero  : std_logic;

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

   -- Set logic constants
   one  <= '1';
   zero <= '0';

   -- Delay input signal
   latchx : process (CLK, RESET) is
   begin

      if RESET = '0' then
         xl   <= (others => '0');
         xll  <= (others => '0');
         xlll <= (others => '0');
         XO   <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if EN = '1' then
            xl               <= X;
            xll(24 downto 0) <= xl;
            xll(25)          <= xl(24);
            xlll             <= xll;
            XO               <= xlll;
         end if;
      end if;

   end process latchx;

   -- Invert input and delay it
   xi <= not X;

   latchxi : process (CLK, RESET) is
   begin

      if RESET = '0' then
         xil   <= (others => '0');
         xill  <= (others => '0');
         xilll <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if EN = '1' then
            xil               <= xi;
            xill(24 downto 0) <= xil;
            xill(25)          <= xil(24);
            xilll             <= xill;
         end if;
      end if;

   end process latchxi;

   -- Delay carry in signals
   latchc : process (CLK, RESET) is
   begin

      if RESET = '0' then
         c1ml <= '0';
         c2ml <= '0';
         c3ml <= '0';
         c1pl <= '0';
         c2pl <= '0';
         c3pl <= '0';
      elsif CLK'event and CLK = '1' then
         if EN = '1' then
            c1ml <= c1m;
            c2ml <= c2m;
            c3ml <= c3m;
            c1pl <= c1p;
            c2pl <= c2p;
            c3pl <= c3p;
         end if;
      end if;

   end process latchc;

   -- BCLA adders to calculate xm
   inst_adderlm : bcla8
      port map (
         A    => X(7 downto 0),
         B    => xi(9 downto 2),
         CIN  => one,
         COUT => c1m,
         S    => sm(7 downto 0)
      );

   inst_addermm : bcla8
      port map (
         A    => xl(15 downto 8),
         B    => xil(17 downto 10),
         CIN  => c1ml,
         COUT => c2m,
         S    => sm(15 downto 8)
      );

   inst_adderhm : bcla8
      port map (
         A    => xll(23 downto 16),
         B    => xill(25 downto 18),
         CIN  => c2ml,
         COUT => c3m,
         S    => sm(23 downto 16)
      );

   inst_adderem : bcla2
      port map (
         A    => xlll(25 downto 24),
         B(1) => xilll(25),
         B(0) => xilll(25),
         CIN  => c3ml,
         COUT => open,
         S    => sm(25 downto 24)
      );

   -- BCLA adders to calculate xp
   inst_adderlp : bcla8
      port map (
         A    => X(7 downto 0),
         B    => X(9 downto 2),
         CIN  => zero,
         COUT => c1p,
         S    => sp(7 downto 0)
      );

   inst_addermp : bcla8
      port map (
         A    => xl(15 downto 8),
         B    => xl(17 downto 10),
         CIN  => c1pl,
         COUT => c2p,
         S    => sp(15 downto 8)
      );

   inst_adderhp : bcla8
      port map (
         A    => xll(23 downto 16),
         B    => xll(25 downto 18),
         CIN  => c2pl,
         COUT => c3p,
         S    => sp(23 downto 16)
      );

   inst_adderep : bcla2
      port map (
         A    => xlll(25 downto 24),
         B(1) => xlll(25),
         B(0) => xlll(25),
         CIN  => c3pl,
         COUT => open,
         S    => sp(25 downto 24)
      );

   -- Align in time xm output
   latchm : process (CLK, RESET) is
   begin

      if RESET = '0' then
         XM    <= (others => '0');
         sml   <= (others => '0');
         smll  <= (others => '0');
         smlll <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if EN = '1' then
            XM(25 downto 24) <= sm(25 downto 24);
            XM(23 downto 16) <= sml(23 downto 16);
            XM(15 downto 8)  <= smll(15 downto 8);
            XM(7 downto 0)   <= smlll(7 downto 0);

            sml   <= sm(23 downto 0);
            smll  <= sml(15 downto 0);
            smlll <= smll(7 downto 0);
         end if;
      end if;

   end process latchm;

   -- Align in time xp output
   latchp : process (CLK, RESET) is
   begin

      if RESET = '0' then
         XP    <= (others => '0');
         spl   <= (others => '0');
         spll  <= (others => '0');
         splll <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if EN = '1' then
            XP(25 downto 24) <= sp(25 downto 24);
            XP(23 downto 16) <= spl(23 downto 16);
            XP(15 downto 8)  <= spll(15 downto 8);
            XP(7 downto 0)   <= splll(7 downto 0);

            spl   <= sp(23 downto 0);
            spll  <= spl(15 downto 0);
            splll <= spll(7 downto 0);
         end if;
      end if;

   end process latchp;

end architecture csec_arch;
