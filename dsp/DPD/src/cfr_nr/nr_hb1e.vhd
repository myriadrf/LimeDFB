-- ----------------------------------------------------------------------------
-- FILE:   hb1e.vhd
-- DESCRIPTION:  Even part of HB1 filter.
-- DATE:  July 26, 2001
-- AUTHOR(s):  Microelectronic Centre Design Team
--    MUMEC
--    Bounds Green Road
--    N11 2NQ London
-- REVISIONS:  July 27:  Datapath width changed to 26.
-- ----------------------------------------------------------------------------

-- ****************** Filter Design Results *******************
-- Filter type:            HALF BAND
-- Number of taps:         39
-- Bands:                  0-0.198, and 0.302-0.5
-- Desired amplitude:      1 for band 1 and 0 for band 2.
-- Coefficients precision: 18
-- CSD precision:          6
-------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity nr_hb1e is
   port (
      X     : in    std_logic_vector(24 downto 0); -- Input signal
      CLK   : in    std_logic;                     -- Clock and reset
      EN    : in    std_logic;
      RESET : in    std_logic;
      Y     : out   std_logic_vector(24 downto 0)  -- Output signal
   );
end entity nr_hb1e;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture hb1e_arch of nr_hb1e is

   -- Common sub-expression signals
   signal xp     : std_logic_vector(25 downto 0);
   signal xo     : std_logic_vector(25 downto 0);
   signal xm     : std_logic_vector(25 downto 0);

   -- Outputs from CSD multipliers
   signal xh0    : std_logic_vector(25 downto 0);
   signal xh2    : std_logic_vector(25 downto 0);
   signal xh4    : std_logic_vector(25 downto 0);
   signal xh6    : std_logic_vector(25 downto 0);
   signal xh8    : std_logic_vector(25 downto 0);
   signal xh10   : std_logic_vector(25 downto 0);
   signal xh12   : std_logic_vector(25 downto 0);
   signal xh14   : std_logic_vector(25 downto 0);
   signal xh16   : std_logic_vector(25 downto 0);
   signal xh18   : std_logic_vector(25 downto 0);

   -- Outputs from the tap adders
   signal s0     : std_logic_vector(25 downto 0);
   signal s2     : std_logic_vector(25 downto 0);
   signal s4     : std_logic_vector(25 downto 0);
   signal s6     : std_logic_vector(25 downto 0);
   signal s8     : std_logic_vector(25 downto 0);
   signal s10    : std_logic_vector(25 downto 0);
   signal s12    : std_logic_vector(25 downto 0);
   signal s14    : std_logic_vector(25 downto 0);
   signal s16    : std_logic_vector(25 downto 0);
   signal s18    : std_logic_vector(25 downto 0);
   signal s20    : std_logic_vector(25 downto 0);
   signal s22    : std_logic_vector(25 downto 0);
   signal s24    : std_logic_vector(25 downto 0);
   signal s26    : std_logic_vector(25 downto 0);
   signal s28    : std_logic_vector(25 downto 0);     --
   signal s30    : std_logic_vector(25 downto 0);
   signal s32    : std_logic_vector(25 downto 0);
   signal s34    : std_logic_vector(25 downto 0);
   signal s36    : std_logic_vector(25 downto 0);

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
   signal b14    : std_logic_vector(25 downto 0);
   signal b15    : std_logic_vector(25 downto 0);
   signal b16    : std_logic_vector(25 downto 0);
   signal b17    : std_logic_vector(25 downto 0);
   signal b18    : std_logic_vector(25 downto 0);
   signal b19    : std_logic_vector(25 downto 0);
   signal b20    : std_logic_vector(25 downto 0);
   signal b21    : std_logic_vector(25 downto 0);
   signal b22    : std_logic_vector(25 downto 0);
   signal b23    : std_logic_vector(25 downto 0);
   signal b24    : std_logic_vector(25 downto 0);
   signal b25    : std_logic_vector(25 downto 0);
   signal b26    : std_logic_vector(25 downto 0);
   signal b27    : std_logic_vector(25 downto 0);
   signal b28    : std_logic_vector(25 downto 0);
   signal b29    : std_logic_vector(25 downto 0);
   signal b30    : std_logic_vector(25 downto 0);
   signal b31    : std_logic_vector(25 downto 0);
   signal b32    : std_logic_vector(25 downto 0);
   signal b33    : std_logic_vector(25 downto 0);
   signal b34    : std_logic_vector(25 downto 0);
   signal b35    : std_logic_vector(25 downto 0);
   signal b36    : std_logic_vector(25 downto 0);
   signal b37    : std_logic_vector(25 downto 0);
   -- Logic signals
   signal zeroes : std_logic_vector(25 downto 0);
   signal zero   : std_logic;
   signal one    : std_logic;

   component csec is
      port (
         X     : in    std_logic_vector(24 downto 0);
         CLK   : in    std_logic;                     -- Clock and reset
         EN    : in    std_logic;                     -- Enable
         RESET : in    std_logic;
         XP    : out   std_logic_vector(25 downto 0); -- x*(1+1/4)
         XO    : out   std_logic_vector(25 downto 0); -- just delayed x
         XM    : out   std_logic_vector(25 downto 0)  -- x*(1-1/4)
      );
   end component csec;

   component tt is
      port (
         X     : in    std_logic_vector(25 downto 0); -- Input signal
         CLK   : in    std_logic;                     -- Clock and reset
         EN    : in    std_logic;                     -- Enable
         RESET : in    std_logic;
         Y     : out   std_logic_vector(24 downto 0)  -- Output signal
      );
   end component tt;

   component ta26 is
      port (
         A     : in    std_logic_vector(25 downto 0); -- Inputs
         B     : in    std_logic_vector(25 downto 0);
         SIGN  : in    std_logic;                     -- Sign bit for 'a'
         CLK   : in    std_logic;                     -- Clock and reset
         EN    : in    std_logic;                     -- Enable
         RESET : in    std_logic;
         S     : buffer std_logic_vector(25 downto 0) -- Output signal
      );
   end component ta26;

   component csdm26x4 is
      port (
         X0    : in    std_logic_vector(25 downto 0); -- Inputs
         X1    : in    std_logic_vector(25 downto 0);
         X2    : in    std_logic_vector(25 downto 0);
         X3    : in    std_logic_vector(25 downto 0);
         D1    : in    std_logic;                     -- Sign bits for x1, ... x3
         D2    : in    std_logic;
         D3    : in    std_logic;
         CLK   : in    std_logic;                     -- Clock signal
         EN    : in    std_logic;                     -- Enable
         RESET : in    std_logic;                     -- Reset signal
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
   delay : process (CLK) is  -- , reset
   begin

      --        IF reset = '0' THEN
      --            b0 <= (OTHERS => '0');
      --            b1 <= (OTHERS => '0');
      --            b2 <= (OTHERS => '0');
      --            b3 <= (OTHERS => '0');
      --            b4 <= (OTHERS => '0');
      --            b5 <= (OTHERS => '0');
      --            b6 <= (OTHERS => '0');
      --            b7 <= (OTHERS => '0');
      --            b8 <= (OTHERS => '0');
      --            b9 <= (OTHERS => '0');
      --            b10 <= (OTHERS => '0');
      --            b11 <= (OTHERS => '0');
      --            b12 <= (OTHERS => '0');
      --            b13 <= (OTHERS => '0');
      --            b14 <= (OTHERS => '0');
      --            b15 <= (OTHERS => '0');
      --            b16 <= (OTHERS => '0');
      --            b17 <= (OTHERS => '0');
      --            b18 <= (OTHERS => '0');
      --            b19 <= (OTHERS => '0');
      --            b20 <= (OTHERS => '0');
      --            b21 <= (OTHERS => '0');
      --            b22 <= (OTHERS => '0');
      --            b23 <= (OTHERS => '0');
      --            b24 <= (OTHERS => '0');
      --            b25 <= (OTHERS => '0');
      --            b26 <= (OTHERS => '0');
      --            b27 <= (OTHERS => '0');
      --            b28 <= (OTHERS => '0');
      --            b29 <= (OTHERS => '0');
      --            b30 <= (OTHERS => '0');
      --            b31 <= (OTHERS => '0');
      --            b32 <= (OTHERS => '0');
      --            b33 <= (OTHERS => '0');
      --            b34 <= (OTHERS => '0');
      --            b35 <= (OTHERS => '0');
      --            b36 <= (OTHERS => '0');
      --            b37 <= (OTHERS => '0');
      --        ELS
      if CLK'event and CLK = '1' then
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
            b13 <= s14;
            b14 <= b15;
            b15 <= s16;
            b16 <= b17;
            b17 <= s18;
            b18 <= b19;
            b19 <= s20;
            b20 <= b21;
            b21 <= s22;
            b22 <= b23;
            b23 <= s24;
            b24 <= b25;
            b25 <= s26;
            b26 <= b27;
            b27 <= s28;
            b28 <= b29; --
            b29 <= s30;
            b30 <= b31;
            b31 <= s32;
            b32 <= b33;
            b33 <= s34;
            b34 <= b35;
            b35 <= s36;
            b36 <= b37;
            b37 <= xh0;
         -- b29 <= xh0;
         end if;
      end if;

   end process delay;

   -- CSD multiplier h(0)=-0.000335693 = xm( -1/2^11 ) + xo( +1/2^15 )
   inst_h0 : csdm26x4
      port map (
         X0 => zeroes,

         X1(25)          => xm(25), -- - xm >> 10 ----------------------------
         X1(24)          => xm(25),
         X1(23)          => xm(25),
         X1(22)          => xm(25),
         X1(21)          => xm(25),
         X1(20)          => xm(25),
         X1(19)          => xm(25),
         X1(18)          => xm(25),
         X1(17)          => xm(25),
         X1(16)          => xm(25),
         X1(15 downto 0) => xm(25 downto 10),

         X2(25)          => xo(25), -- + xo >> 14 ----------------------------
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
         X2(12)          => xo(25),
         X2(11 downto 0) => xo(25 downto 14),

         X3 => zeroes,

         D1    => one,
         D2    => zero,
         D3    => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         SOUT  => xh0
      );

   -- CSD multiplier h(2)= 0.00113678 = xp( +1/2^13 ) + xo( +1/2^10) + xo( +1/2^17)
   inst_h2 : csdm26x4
      port map (
         X0(25)          => xp(25), -- + xp >> 12 ----------------------------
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
         X0(14)          => xp(25),
         X0(13 downto 0) => xp(25 downto 12),

         X1(25)          => xo(25), -- + xo >> 9 ----------------------------
         X1(24)          => xo(25),
         X1(23)          => xo(25),
         X1(22)          => xo(25),
         X1(21)          => xo(25),
         X1(20)          => xo(25),
         X1(19)          => xo(25),
         X1(18)          => xo(25),
         X1(17)          => xo(25),
         X1(16 downto 0) => xo(25 downto 9),

         X2(25)         => xo(25), -- + xo >> 16 ----------------------------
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

         X3 => zeroes,

         D1    => zero,
         D2    => zero,
         D3    => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         SOUT  => xh2
      );

   -- CSD multiplier h(4)= -0.00277328 = xp( +1/2^13 ) + xm( -1/2^8 ) + xo( +1/2^18 )
   inst_h4 : csdm26x4
      port map (
         X0(25)          => xp(25), -- + xp >> 12 ----------------------------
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
         X0(14)          => xp(25),
         X0(13 downto 0) => xp(25 downto 12),

         X1(25)          => xm(25), -- - xm >> 7 ----------------------------
         X1(24)          => xm(25),
         X1(23)          => xm(25),
         X1(22)          => xm(25),
         X1(21)          => xm(25),
         X1(20)          => xm(25),
         X1(19)          => xm(25),
         X1(18 downto 0) => xm(25 downto 7),

         X2(25)         => xo(25), -- + xo >> 17 ----------------------------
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
         X2(9)          => xo(25),
         X2(8 downto 0) => xo(25 downto 17),

         X3 => zeroes,

         D1    => one,
         D2    => zero,
         D3    => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         SOUT  => xh4
      );

   -- CSD multiplier h(6) = 0.00571442 = xp( -1/2^13 ) + xm( +1/2^7 ) + xo( +1/2^17 )
   inst_h6 : csdm26x4
      port map (
         X0(25)         => xo(25), -- + xo >> 16 ----------------------------
         X0(24)         => xo(25),
         X0(23)         => xo(25),
         X0(22)         => xo(25),
         X0(21)         => xo(25),
         X0(20)         => xo(25),
         X0(19)         => xo(25),
         X0(18)         => xo(25),
         X0(17)         => xo(25),
         X0(16)         => xo(25),
         X0(15)         => xo(25),
         X0(14)         => xo(25),
         X0(13)         => xo(25),
         X0(12)         => xo(25),
         X0(11)         => xo(25),
         X0(10)         => xo(25),
         X0(9 downto 0) => xo(25 downto 16),

         X1(25)          => xm(25), -- + xm >> 6 ----------------------------
         X1(24)          => xm(25),
         X1(23)          => xm(25),
         X1(22)          => xm(25),
         X1(21)          => xm(25),
         X1(20)          => xm(25),
         X1(19 downto 0) => xm(25 downto 6),

         X2(25)          => xp(25), -- - xp >> 12 ----------------------------
         X2(24)          => xp(25),
         X2(23)          => xp(25),
         X2(22)          => xp(25),
         X2(21)          => xp(25),
         X2(20)          => xp(25),
         X2(19)          => xp(25),
         X2(18)          => xp(25),
         X2(17)          => xp(25),
         X2(16)          => xp(25),
         X2(15)          => xp(25),
         X2(14)          => xp(25),
         X2(13 downto 0) => xp(25 downto 12),

         X3 => zeroes,

         D1    => zero,
         D2    => one,
         D3    => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         SOUT  => xh6
      );

   -- CSD multiplier h(8)=-0.0106049 = xm( -1/2^6 ) + xo( +1/2^10) + xo( +1/2^13) + xo( +1/2^16)
   inst_h8 : csdm26x4
      port map (
         X0(25)          => xo(25), -- + xo >> 9 ----------------------------
         X0(24)          => xo(25),
         X0(23)          => xo(25),
         X0(22)          => xo(25),
         X0(21)          => xo(25),
         X0(20)          => xo(25),
         X0(19)          => xo(25),
         X0(18)          => xo(25),
         X0(17)          => xo(25),
         X0(16 downto 0) => xo(25 downto 9),

         X1(25)          => xo(25), -- + xo >> 12 ---------------------------
         X1(24)          => xo(25),
         X1(23)          => xo(25),
         X1(22)          => xo(25),
         X1(21)          => xo(25),
         X1(20)          => xo(25),
         X1(19)          => xo(25),
         X1(18)          => xo(25),
         X1(17)          => xo(25),
         X1(16)          => xo(25),
         X1(15)          => xo(25),
         X1(14)          => xo(25),
         X1(13 downto 0) => xo(25 downto 12),

         X2(25)          => xo(25), -- + xo >> 15 ----------------------------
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
         X2(12)          => xo(25),
         X2(11)          => xo(25),
         X2(10 downto 0) => xo(25 downto 15),

         X3(25)          => xm(25), -- - xm >> 5 ----------------------------
         X3(24)          => xm(25),
         X3(23)          => xm(25),
         X3(22)          => xm(25),
         X3(21)          => xm(25),
         X3(20 downto 0) => xm(25 downto 5),

         D1    => zero,
         D2    => zero,
         D3    => one,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         SOUT  => xh8
      );

   -- CSD multiplier h(10) = 0.0183945 = xp( +1/2^6) + xp( -1/2^13 ) + xo( -1/2^10) +xo( -1/2^17 )
   inst_h10 : csdm26x4
      port map (
         X0(25)          => xp(25), -- + xp >> 5 ----------------------------
         X0(24)          => xp(25),
         X0(23)          => xp(25),
         X0(22)          => xp(25),
         X0(21)          => xp(25),
         X0(20 downto 0) => xp(25 downto 5),

         X1(25)          => xp(25), -- - xp >> 12 ---------------------------
         X1(24)          => xp(25),
         X1(23)          => xp(25),
         X1(22)          => xp(25),
         X1(21)          => xp(25),
         X1(20)          => xp(25),
         X1(19)          => xp(25),
         X1(18)          => xp(25),
         X1(17)          => xp(25),
         X1(16)          => xp(25),
         X1(15)          => xp(25),
         X1(14)          => xp(25),
         X1(13 downto 0) => xp(25 downto 12),

         X2(25)          => xo(25), -- - xo >> 9 ----------------------------
         X2(24)          => xo(25),
         X2(23)          => xo(25),
         X2(22)          => xo(25),
         X2(21)          => xo(25),
         X2(20)          => xo(25),
         X2(19)          => xo(25),
         X2(18)          => xo(25),
         X2(17)          => xo(25),
         X2(16 downto 0) => xo(25 downto 9),

         X3(25)         => xo(25), -- - xo >> 16 ----------------------------
         X3(24)         => xo(25),
         X3(23)         => xo(25),
         X3(22)         => xo(25),
         X3(21)         => xo(25),
         X3(20)         => xo(25),
         X3(19)         => xo(25),
         X3(18)         => xo(25),
         X3(17)         => xo(25),
         X3(16)         => xo(25),
         X3(15)         => xo(25),
         X3(14)         => xo(25),
         X3(13)         => xo(25),
         X3(12)         => xo(25),
         X3(11)         => xo(25),
         X3(10)         => xo(25),
         X3(9 downto 0) => xo(25 downto 16),

         D1    => one,
         D2    => one,
         D3    => one,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         SOUT  => xh10
      );

   -- CSD multiplier h(12)=-0.0308647 = xp( +1/2^16 ) + xm( +1/2^11 ) + xo( -1/2^5 )
   inst_h12 : csdm26x4
      port map (
         X0(25)          => xp(25), -- + xp >> 15----------------------------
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
         X0(14)          => xp(25),
         X0(13)          => xp(25),
         X0(12)          => xp(25),
         X0(11)          => xp(25),
         X0(10 downto 0) => xp(25 downto 15),

         X1(25)          => xo(25), -- - xo >> 4 ---------------------------
         X1(24)          => xo(25),
         X1(23)          => xo(25),
         X1(22)          => xo(25),
         X1(21 downto 0) => xo(25 downto 4),

         X2(25)          => xm(25), -- + xm >> 10 ----------------------------
         X2(24)          => xm(25),
         X2(23)          => xm(25),
         X2(22)          => xm(25),
         X2(21)          => xm(25),
         X2(20)          => xm(25),
         X2(19)          => xm(25),
         X2(18)          => xm(25),
         X2(17)          => xm(25),
         X2(16)          => xm(25),
         X2(15 downto 0) => xm(25 downto 10),

         X3 => zeroes,

         D1    => one,
         D2    => zero,
         D3    => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         SOUT  => xh12
      );

   -- CSD multiplier h(14) =  0.0523987 = xp( -1/2^7 ) + xm( -1/2^11 ) + xo( +1/2^4) + xo(+1/2^15 )
   inst_h14 : csdm26x4
      port map (
         X0(25)          => xo(25), -- + xo >> 3 ----------------------------
         X0(24)          => xo(25),
         X0(23)          => xo(25),
         X0(22 downto 0) => xo(25 downto 3),

         X1(25)          => xp(25), -- - xp >> 6 ---------------------------
         X1(24)          => xp(25),
         X1(23)          => xp(25),
         X1(22)          => xp(25),
         X1(21)          => xp(25),
         X1(20)          => xp(25),
         X1(19 downto 0) => xp(25 downto 6),

         X2(25)          => xm(25), -- - xm >> 10 ----------------------------
         X2(24)          => xm(25),
         X2(23)          => xm(25),
         X2(22)          => xm(25),
         X2(21)          => xm(25),
         X2(20)          => xm(25),
         X2(19)          => xm(25),
         X2(18)          => xm(25),
         X2(17)          => xm(25),
         X2(16)          => xm(25),
         X2(15 downto 0) => xm(25 downto 10),

         X3(25)          => xo(25), -- + xo >> 14 ----------------------------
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
         D2    => one,
         D3    => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         SOUT  => xh14
      );

   -- CSD multiplier h(16) =-0.098999 = xp( +1/2^11 ) + xm( -1/2^3) +xm( -1/2^7 )
   inst_h16 : csdm26x4
      port map (
         X0 => zeroes, --   ----------------------------

         X1(25)          => xm(25), -- - xm >> 6 ---------------------------
         X1(24)          => xm(25),
         X1(23)          => xm(25),
         X1(22)          => xm(25),
         X1(21)          => xm(25),
         X1(20)          => xm(25),
         X1(19 downto 0) => xm(25 downto 6),

         X2(25)          => xp(25), -- + xp >> 10 ----------------------------
         X2(24)          => xp(25),
         X2(23)          => xp(25),
         X2(22)          => xp(25),
         X2(21)          => xp(25),
         X2(20)          => xp(25),
         X2(19)          => xp(25),
         X2(18)          => xp(25),
         X2(17)          => xp(25),
         X2(16)          => xp(25),
         X2(15 downto 0) => xp(25 downto 10),

         X3(25)          => xm(25), -- - xm >> 2 ----------------------------
         X3(24)          => xm(25),
         X3(23 downto 0) => xm(25 downto 2),

         D1    => one,
         D2    => zero,
         D3    => one,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         SOUT  => xh16
      );

   -- CSD multiplier h(18)= 0.315872 = xp( +1/2^2 ) + xm( -1/2^14 ) + xo( +1/2^8) + xo( -1/2^11 )
   inst_h18 : csdm26x4
      port map (
         X0(25)          => xp(25), --   + xp >> 1 -----------------------
         X0(24 downto 0) => xp(25 downto 1),

         X1(25)          => xm(25), -- - xm >> 13 ---------------------------
         X1(24)          => xm(25),
         X1(23)          => xm(25),
         X1(22)          => xm(25),
         X1(21)          => xm(25),
         X1(20)          => xm(25),
         X1(19)          => xm(25),
         X1(18)          => xm(25),
         X1(17)          => xm(25),
         X1(16)          => xm(25),
         X1(15)          => xm(25),
         X1(14)          => xm(25),
         X1(13)          => xm(25),
         X1(12 downto 0) => xm(25 downto 13),

         X2(25)          => xo(25), -- - xo >> 10 ----------------------------
         X2(24)          => xo(25),
         X2(23)          => xo(25),
         X2(22)          => xo(25),
         X2(21)          => xo(25),
         X2(20)          => xo(25),
         X2(19)          => xo(25),
         X2(18)          => xo(25),
         X2(17)          => xo(25),
         X2(16)          => xo(25),
         X2(15 downto 0) => xo(25 downto 10),

         X3(25)          => xo(25), -- + xo >> 7 ----------------------------
         X3(24)          => xo(25),
         X3(23)          => xo(25),
         X3(22)          => xo(25),
         X3(21)          => xo(25),
         X3(20)          => xo(25),
         X3(19)          => xo(25),
         X3(18 downto 0) => xo(25 downto 7),

         D1    => one,
         D2    => one,
         D3    => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         SOUT  => xh18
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
         A     => xh8,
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
         A     => xh10,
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
         A     => xh12,
         B     => b12,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s12
      );

   -- Tap adder 14
   inst_tadder14 : ta26
      port map (
         A     => xh14,
         B     => b14,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s14
      );

   -- Tap adder 16
   inst_tadder16 : ta26
      port map (
         A     => xh16,
         B     => b16,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s16
      );

   -- Tap adder 18
   inst_tadder18 : ta26
      port map (
         A     => xh18,
         B     => b18,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s18
      );

   -- Tap adder 20
   inst_tadder20 : ta26
      port map (
         A     => xh18,
         B     => b20,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s20
      );

   -- Tap adder 22
   inst_tadder22 : ta26
      port map (
         A     => xh16,
         B     => b22,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s22
      );

   -- Tap adder 24
   inst_tadder24 : ta26
      port map (
         A     => xh14,
         B     => b24,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s24
      );

   -- Tap adder 26
   inst_tadder26 : ta26
      port map (
         A     => xh12,
         B     => b26,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s26
      );

   -- Tap adder 28
   inst_tadder28 : ta26
      port map (
         A     => xh10,
         B     => b28,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s28
      );

   -- Tap adder 30
   inst_tadder30 : ta26
      port map (
         A     => xh8,
         B     => b30,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s30
      );

   -- Tap adder 32
   inst_tadder32 : ta26
      port map (
         A     => xh6,
         B     => b32,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s32
      );

   -- Tap adder 34
   inst_tadder34 : ta26
      port map (
         A     => xh4,
         B     => b34,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s34
      );

   -- Tap adder 36
   inst_tadder36 : ta26
      port map (
         A     => xh2,
         B     => b36,
         SIGN  => zero,
         CLK   => CLK,
         EN    => EN,
         RESET => RESET,
         S     => s36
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

end architecture hb1e_arch;
