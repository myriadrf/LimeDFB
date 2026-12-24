-- ----------------------------------------------------------------------------
-- FILE:   nr_gfirhf.vhd
-- DESCRIPTION:  Filtering engine of the phase equaliser.
-- DATE:
-- AUTHOR(s):
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use work.nr_mem_package.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity nr_gfirhf is
   port (
      -- Clock related inputs
      SLEEP       : in    std_logic; -- Sleep signal
      CLK         : in    std_logic; -- Clock
      RESET       : in    std_logic; -- Reset
      RESET_MEM_N : in    std_logic;

      BYPASS      : in    std_logic;
      ODD         : in    std_logic;
      HALF        : in    std_logic;

      -- Data input signals
      XI          : in    std_logic_vector(15 downto 0);
      XQ          : in    std_logic_vector(15 downto 0);

      -- Coefficient memory interface
      MADDRESSF0  : in    std_logic_vector(8 downto 0);
      MADDRESSF1  : in    std_logic_vector(8 downto 0);

      MIMO_EN     : in    std_logic;
      SDIN        : in    std_logic; -- Data in
      SCLK        : in    std_logic; -- Data clock
      SEN         : in    std_logic; -- Enable signal (active low)
      SDOUT       : out   std_logic; -- Data out
      OEN         : out   std_logic;

      YI          : out   std_logic_vector(17 downto 0);
      YQ          : out   std_logic_vector(17 downto 0);
      XEN         : out   std_logic
   );
end entity nr_gfirhf;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture nr_gfirhf_arch of nr_gfirhf is

   component nr_fehf is
      port (
         -- x : IN STD_LOGIC_VECTOR(24 DOWNTO 0); -- Input signal
         X     : in    std_logic_vector(17 downto 0); -- Input signal
         H     : in    t_marray16x16;
         CLK   : in    std_logic;
         RESET : in    std_logic;
         SLEEP : in    std_logic;
         ODD   : in    std_logic;
         HALF  : in    std_logic;
         -- y : OUT STD_LOGIC_VECTOR(24 DOWNTO 0) -- Filter output
         Y     : out   std_logic_vector(17 downto 0)  -- Filter output
      );
   end component nr_fehf;

   component nr_fircms is
      port (
         MADDRESS : in    std_logic_vector(8 downto 0);
         MIMO_EN  : in    std_logic;
         SDIN     : in    std_logic;                  -- Data in
         SCLK     : in    std_logic;                  -- Data clock
         SEN      : in    std_logic;                  -- Enable signal (active low)
         SDOUT    : out   std_logic;                  -- Data out
         HRESET   : in    std_logic;                  -- Hard reset signal, resets everything
         OEN      : out   std_logic;
         DI       : out   t_marray16x16
      );
   end component nr_fircms;

   signal ce0h, ce1h : t_marray16x16;                 -- Coefficients
   signal xii        : std_logic_vector(17 downto 0);
   signal xqi        : std_logic_vector(17 downto 0);
   signal yii        : std_logic_vector(17 downto 0);
   signal yim        : std_logic_vector(17 downto 0);
   signal yqi        : std_logic_vector(17 downto 0);
   signal yqm        : std_logic_vector(17 downto 0);
   signal sdout0     : std_logic;
   signal oen0       : std_logic;
   signal sdout1     : std_logic;
   signal oen1       : std_logic;

begin

   XEN <= '1';
   xii <= XI & "00"; -- 18 bit
   xqi <= XQ & "00";

   -- Configuration engines
   inst_ce0 : nr_fircms
      port map (
         MADDRESS => MADDRESSF0,
         MIMO_EN  => MIMO_EN,
         SDIN     => SDIN,
         SCLK     => SCLK,
         SEN      => SEN,
         SDOUT    => sdout0,
         HRESET   => RESET_MEM_N,
         OEN      => oen0,
         DI       => ce0h
      );

   inst_ce1 : nr_fircms
      port map (
         MADDRESS => MADDRESSF1,
         MIMO_EN  => MIMO_EN,
         SDIN     => SDIN,
         SCLK     => SCLK,
         SEN      => SEN,
         SDOUT    => sdout1,
         HRESET   => RESET_MEM_N,
         OEN      => oen1,
         DI       => ce1h
      );

   SDOUT <= (sdout0 and oen0) or (sdout1 and oen1);
   OEN   <= oen0 or oen1;

   inst_fei0 : nr_fehf
      port map (
         X     => xii,
         H     => ce0h,
         CLK   => CLK,
         RESET => RESET,
         SLEEP => SLEEP,
         ODD   => ODD,
         HALF  => '0',
         Y     => yii
      );

   inst_feq0 : nr_fehf
      port map (
         X     => xqi,
         H     => ce1h,
         CLK   => CLK,
         RESET => RESET,
         SLEEP => SLEEP,
         ODD   => ODD,
         HALF  => HALF,
         Y     => yqi
      );

   -- Bypass MUX'es and registers
   yim <= xii when BYPASS = '1' else
          yii;
   yqm <= xqi when BYPASS = '1' else
          yqi;

   dl : process (CLK, RESET) is
   begin

      if RESET = '0' then
         YI <= (others => '0');
         YQ <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if SLEEP = '0' then
            YI <= yim;
            YQ <= yqm;
         end if;
      end if;

   end process dl;

end architecture nr_gfirhf_arch;
