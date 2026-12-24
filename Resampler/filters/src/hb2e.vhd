-- ----------------------------------------------------------------------------
-- FILE:   hb2e.vhd
-- DESCRIPTION:  Even part of HB2 filter.
-- DATE:  July 25, 2001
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

entity hb2e is
   port (
      X     : in    std_logic_vector(24 downto 0);   -- Input signal
      CLK   : in    std_logic;                       -- Clock and reset
      EN    : in    std_logic;
      RESET : in    std_logic;
      Y     : out   std_logic_vector(24 downto 0)    -- Output signal
   );
end entity hb2e;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture hb2e_arch of hb2e is

   -- Common sub-expression signals
   signal xp     : std_logic_vector(25 downto 0);
   signal xo     : std_logic_vector(25 downto 0);
   signal xm     : std_logic_vector(25 downto 0);

   -- Outputs from CSD multipliers
   signal xh0    : std_logic_vector(25 downto 0);
   signal xh2    : std_logic_vector(25 downto 0);
   signal xh4    : std_logic_vector(25 downto 0);
   signal xh6    : std_logic_vector(25 downto 0);

   -- Outputs from the tap adders
   signal s0     : std_logic_vector(25 downto 0);
   signal s2     : std_logic_vector(25 downto 0);
   signal s4     : std_logic_vector(25 downto 0);
   signal s6     : std_logic_vector(25 downto 0);
   signal s8     : std_logic_vector(25 downto 0);
   signal s10    : std_logic_vector(25 downto 0);
   signal s12    : std_logic_vector(25 downto 0);

   -- Outputs from the delay elements
   signal b0     : std_logic_vector(25 downto 0);
   signal b1     : std_logic_vector(25 downto 0);
   signal b2     : std_logic_vector(25 downto 0);
   signal b3     : std_logic_vector(25 downto 0);
   signal b4     : std_logic_vector(25 downto 0);
   signal b5     : std_logic_vector(25 downto 0);
   signal b6     : std_logic_vector(25 downto 0);
   signal b7     : std_logic_vector(25 downto 0);
   signal b8     : std_logic_vector(25 downto 0);
   signal b9     : std_logic_vector(25 downto 0);
   signal b10    : std_logic_vector(25 downto 0);
   signal b11    : std_logic_vector(25 downto 0);
   signal b12    : std_logic_vector(25 downto 0);
   signal b13    : std_logic_vector(25 downto 0);

   -- Logic signals
   signal zeroes : std_logic_vector(25 downto 0);
   signal zero   : std_logic;
   signal one    : std_logic;

   -- Component declarations
   -- use work.components.csec;
   -- use work.components.csdm26x4;
   -- use work.components.ta26;
   -- use work.components.tt;
   -- for all:csec use entity work.csec(csec_arch);
   -- for all:csdm26x4 use entity work.csdm26x4(csdm26x4_arch);
   -- for all:ta26 use entity work.ta26(ta26_arch);
   -- for all:tt use entity work.tt(tt_arch);

   component csec is
      port (
         X     : in    std_logic_vector(24 downto 0);
         CLK   : in    std_logic;                       -- Clock and reset
         EN    : in    std_logic;                       -- Enable
         RESET : in    std_logic;
         XP    : out   std_logic_vector(25 downto 0);   -- x*(1+1/4)
         XO    : out   std_logic_vector(25 downto 0);   -- just delayed x
         XM    : out   std_logic_vector(25 downto 0)    -- x*(1-1/4)
      );
   end component csec;

   component tt is
      port (
         X     : in    std_logic_vector(25 downto 0);   -- Input signal
         CLK   : in    std_logic;                       -- Clock and reset
         EN    : in    std_logic;                       -- Enable
         RESET : in    std_logic;
         Y     : out   std_logic_vector(24 downto 0)    -- Output signal
      );
   end component tt;

   component ta26 is
      port (
         A     : in    std_logic_vector(25 downto 0);   -- Inputs
         B     : in    std_logic_vector(25 downto 0);
         SIGN  : in    std_logic;                       -- Sign bit for 'a'
         CLK   : in    std_logic;                       -- Clock and reset
         EN    : in    std_logic;                       -- Enable
         RESET : in    std_logic;
         S     : buffer std_logic_vector(25 downto 0)   -- Output signal
      );
   end component ta26;

   component csdm26x4 is
      port (
         X0    : in    std_logic_vector(25 downto 0);   -- Inputs
         X1    : in    std_logic_vector(25 downto 0);
         X2    : in    std_logic_vector(25 downto 0);
         X3    : in    std_logic_vector(25 downto 0);
         D1    : in    std_logic;                       -- Sign bits for x1, ... x3
         D2    : in    std_logic;
         D3    : in    std_logic;
         CLK   : in    std_logic;                       -- Clock signal
         EN    : in    std_logic;                       -- Enable
         RESET : in    std_logic;                       -- Reset signal
         SOUT  : out   std_logic_vector(25 downto 0)
      );
   end component csdm26x4;

begin

   -- Set logic signals
   zeroes <= "00000000000000000000000000";
   zero   <= '0';
   one    <= '1';

   -- Common sub-expressions calculation
   inst_csecb : csec
      port map (
         X     => X,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         XP    => xp,
         XO    => xo,
         XM    => xm
      );

   -- Delay line
   delay : process (CLK, RESET) is
   begin

      if RESET = '0' then
         b0  <= (others => '0');
         b1  <= (others => '0');
         b2  <= (others => '0');
         b3  <= (others => '0');
         b4  <= (others => '0');
         b5  <= (others => '0');
         b6  <= (others => '0');
         b7  <= (others => '0');
         b8  <= (others => '0');
         b9  <= (others => '0');
         b10 <= (others => '0');
         b11 <= (others => '0');
         b12 <= (others => '0');
         b13 <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if EN = '1' then
            b0  <= b1;
            b1  <= s2;
            b2  <= b3;
            b3  <= s4;
            b4  <= b5;
            b5  <= s6;
            b6  <= b7;
            b7  <= s8;
            b8  <= b9;
            b9  <= s10;
            b10 <= b11;
            b11 <= s12;
            b12 <= b13;
            b13 <= xh0;
         end if;
      end if;

   end process delay;

   -- CSD multiplier h(0)
   inst_h0 : csdm26x4
      port map (
         X0(25)          => xp(25), -- xp >> 11 ----------------------------
         X0(24)          => xp(25),
         X0(23)          => xp(25),
         X0(22)          => xp(25),
         X0(21)          => xp(25),
         X0(20)          => xp(25),
         X0(19)          => xp(25),
         X0(18)          => xp(25),
         X0(17)          => xp(25),
         X0(16)          => xp(25),
         X0(15)          => xp(25),
         X0(14 downto 0) => xp(25 downto 11),

         X1(25)          => xo(25), -- xo >> 8 ----------------------------
         X1(24)          => xo(25),
         X1(23)          => xo(25),
         X1(22)          => xo(25),
         X1(21)          => xo(25),
         X1(20)          => xo(25),
         X1(19)          => xo(25),
         X1(18)          => xo(25),
         X1(17 downto 0) => xo(25 downto 8),

         X2(25)         => xo(25), -- xo >> 16 ----------------------------
         X2(24)         => xo(25),
         X2(23)         => xo(25),
         X2(22)         => xo(25),
         X2(21)         => xo(25),
         X2(20)         => xo(25),
         X2(19)         => xo(25),
         X2(18)         => xo(25),
         X2(17)         => xo(25),
         X2(16)         => xo(25),
         X2(15)         => xo(25),
         X2(14)         => xo(25),
         X2(13)         => xo(25),
         X2(12)         => xo(25),
         X2(11)         => xo(25),
         X2(10)         => xo(25),
         X2(9 downto 0) => xo(25 downto 16),
         X3             => zeroes,
         D1             => one,
         D2             => zero,
         D3             => zero,
         CLK            => CLK,
         EN             => EN,
         RESET          => RESET,
         SOUT           => xh0
      );

   -- CSD multiplier h(2)
   inst_h2 : csdm26x4
      port map (
         X0(25)          => xo(25), -- xo >> 5 ----------------------------
         X0(24)          => xo(25),
         X0(23)          => xo(25),
         X0(22)          => xo(25),
         X0(21)          => xo(25),
         X0(20 downto 0) => xo(25 downto 5),

         X1(25)          => xo(25), -- xo >> 8 ----------------------------
         X1(24)          => xo(25),
         X1(23)          => xo(25),
         X1(22)          => xo(25),
         X1(21)          => xo(25),
         X1(20)          => xo(25),
         X1(19)          => xo(25),
         X1(18)          => xo(25),
         X1(17 downto 0) => xo(25 downto 8),

         X2(25)          => xo(25), -- xo >> 11 ----------------------------
         X2(24)          => xo(25),
         X2(23)          => xo(25),
         X2(22)          => xo(25),
         X2(21)          => xo(25),
         X2(20)          => xo(25),
         X2(19)          => xo(25),
         X2(18)          => xo(25),
         X2(17)          => xo(25),
         X2(16)          => xo(25),
         X2(15)          => xo(25),
         X2(14 downto 0) => xo(25 downto 11),

         X3(25)          => xo(25), -- xo >> 14 ----------------------------
         X3(24)          => xo(25),
         X3(23)          => xo(25),
         X3(22)          => xo(25),
         X3(21)          => xo(25),
         X3(20)          => xo(25),
         X3(19)          => xo(25),
         X3(18)          => xo(25),
         X3(17)          => xo(25),
         X3(16)          => xo(25),
         X3(15)          => xo(25),
         X3(14)          => xo(25),
         X3(13)          => xo(25),
         X3(12)          => xo(25),
         X3(11 downto 0) => xo(25 downto 14),

         D1    => one,
         D2    => zero,
         D3    => one,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         SOUT  => xh2
      );

   -- CSD multiplier h(4)
   inst_h4 : csdm26x4
      port map (
         X0(25)          => xm(25), -- xm >> 14 ----------------------------
         X0(24)          => xm(25),
         X0(23)          => xm(25),
         X0(22)          => xm(25),
         X0(21)          => xm(25),
         X0(20)          => xm(25),
         X0(19)          => xm(25),
         X0(18)          => xm(25),
         X0(17)          => xm(25),
         X0(16)          => xm(25),
         X0(15)          => xm(25),
         X0(14)          => xm(25),
         X0(13)          => xm(25),
         X0(12)          => xm(25),
         X0(11 downto 0) => xm(25 downto 14),

         X1(25)          => xp(25), -- xp >> 10 ----------------------------
         X1(24)          => xp(25),
         X1(23)          => xp(25),
         X1(22)          => xp(25),
         X1(21)          => xp(25),
         X1(20)          => xp(25),
         X1(19)          => xp(25),
         X1(18)          => xp(25),
         X1(17)          => xp(25),
         X1(16)          => xp(25),
         X1(15 downto 0) => xp(25 downto 10),

         X2(25)          => xo(25), -- xo >> 3 ----------------------------
         X2(24)          => xo(25),
         X2(23)          => xo(25),
         X2(22 downto 0) => xo(25 downto 3),

         X3    => zeroes,
         D1    => one,
         D2    => one,
         D3    => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         SOUT  => xh4
      );

   -- CSD multiplier h(6)
   inst_h6 : csdm26x4
      port map (
         X0(25)          => xp(25), -- xp >> 1 ----------------------------
         X0(24 downto 0) => xp(25 downto 1),

         X1(25)          => xm(25), -- xm >> 5 ----------------------------
         X1(24)          => xm(25),
         X1(23)          => xm(25),
         X1(22)          => xm(25),
         X1(21)          => xm(25),
         X1(20 downto 0) => xm(25 downto 5),

         X2(25)          => xo(25), -- xo >> 13 ----------------------------
         X2(24)          => xo(25),
         X2(23)          => xo(25),
         X2(22)          => xo(25),
         X2(21)          => xo(25),
         X2(20)          => xo(25),
         X2(19)          => xo(25),
         X2(18)          => xo(25),
         X2(17)          => xo(25),
         X2(16)          => xo(25),
         X2(15)          => xo(25),
         X2(14)          => xo(25),
         X2(13)          => xo(25),
         X2(12 downto 0) => xo(25 downto 13),

         X3    => zeroes,
         D1    => one,
         D2    => zero,
         D3    => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         SOUT  => xh6
      );

   -- Tap adder 0
   inst_tadder0 : ta26
      port map (
         A     => xh0,
         B     => b0,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s0
      );

   -- Tap adder 2
   inst_tadder2 : ta26
      port map (
         A     => xh2,
         B     => b2,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s2
      );

   -- Tap adder 4
   inst_tadder4 : ta26
      port map (
         A     => xh4,
         B     => b4,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s4
      );

   -- Tap adder 6
   inst_tadder6 : ta26
      port map (
         A     => xh6,
         B     => b6,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s6
      );

   -- Tap adder 8
   inst_tadder8 : ta26
      port map (
         A     => xh6,
         B     => b8,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s8
      );

   -- Tap adder 10
   inst_tadder10 : ta26
      port map (
         A     => xh4,
         B     => b10,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s10
      );

   -- Tap adder 12
   inst_tadder12 : ta26
      port map (
         A     => xh2,
         B     => b12,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s12
      );

   -- Tap termination cell
   inst_terminator : tt
      port map (
         X     => s0,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         Y     => Y
      );

end architecture hb2e_arch;
