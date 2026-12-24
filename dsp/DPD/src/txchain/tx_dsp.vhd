
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.std_logic_arith.all;
-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity tx_dsp is
   generic (
      g_TXCHAINCFG_START_ADDR : integer := 0;
      g_CFR0CFG_START_ADDR    : integer := 64;
      g_CFR1CFG_START_ADDR    : integer := 128;
      g_FIR0CFG_START_ADDR    : integer := 192;
      g_FIR1CFG_START_ADDR    : integer := 256
   );
   port (
      CLK1              : in    std_logic; -- 245.76 MHz
      -- clk2       : in  std_logic; -- 491.52 MHz
      EN                : in    std_logic;

      RESET_N           : in    std_logic; -- active 0

      -- block inputs, outputs
      XI                : in    std_logic_vector(15 downto 0);
      XQ                : in    std_logic_vector(15 downto 0);
      YI                : out   std_logic_vector(15 downto 0);
      YQ                : out   std_logic_vector(15 downto 0);

      -- SPI interface
      SDIN              : in    std_logic; -- Data in
      SCLK              : in    std_logic; -- Data clock
      SEN               : in    std_logic; -- Enable signal (active low)
      SDOUT             : out   std_logic; -- Data out

      -- control interface to BRAM
      -- mem_web    : out std_logic; -- Write enable
      -- mem_enb    : out std_logic; -- Memory enable
      -- mem_addrb  : out std_logic_vector(14 downto 0);
      -- mem_doutb  : out std_logic_vector(127 downto 0)--;

      -- monitoring path capture
      -- moni, monq : in  std_logic_vector(15 downto 0);
      SEL_BUFFER_SOURCE : out   std_logic_vector(1 downto 0);
      SEL_MONI_SOURCE   : out   std_logic_vector(1 downto 0);

      ADPD_CTRL_REG     : out   std_logic_vector(15 downto 0);
      ADPD_DATA_REG     : out   std_logic_vector(15 downto 0);
      MEM_START_WRITE   : out   std_logic;
      MEM_FULL          : in    std_logic
   );
end entity tx_dsp;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture tx_dsparch of tx_dsp is

   component bram_write is
      generic (
         g_DATA_WIDTH : natural := 128; -- Data bus width
         g_ADDR_WIDTH : natural := 15   -- Address bus width (for 1024 locations)
      );
      port (
         CLK         : in    std_logic; -- 491.52 MHz
         RESET_N     : in    std_logic;
         START_WRITE : in    std_logic; -- start active high
         FULL        : out   std_logic;

         -- data ports
         XPI         : in    std_logic_vector(15 downto 0);
         XPQ         : in    std_logic_vector(15 downto 0);
         YPI         : in    std_logic_vector(15 downto 0);
         YPQ         : in    std_logic_vector(15 downto 0);
         XI          : in    std_logic_vector(15 downto 0);
         XQ          : in    std_logic_vector(15 downto 0);

         -- memory control ports
         WEB         : out   std_logic; -- Write enable
         ENB         : out   std_logic; -- Memory enable
         ADDRB       : out   std_logic_vector(g_ADDR_WIDTH - 1 downto 0);
         DOUTB       : out   std_logic_vector(g_DATA_WIDTH - 1 downto 0)
      );
   end component bram_write;

   component nr_cfr is
      generic (
         g_ND : natural := 40
      );
      port (
         EN          : in    std_logic;               -- Sample pipeline clock enable
         SLEEP       : in    std_logic;               -- Sleep signal
         CLK         : in    std_logic;               -- Clock
         RESET       : in    std_logic;               -- Reset
         RESET_MEM_N : in    std_logic;
         BYPASS      : in    std_logic;               --  Bypass
         ODD         : in    std_logic;
         XI          : in    std_logic_vector(15 downto 0);
         XQ          : in    std_logic_vector(15 downto 0);
         THRESHOLD   : in    std_logic_vector(15 downto 0);
         MADDRESSF0  : in    std_logic_vector(8 downto 0);
         MADDRESSF1  : in    std_logic_vector(8 downto 0);
         MIMO_EN     : in    std_logic;
         SDIN        : in    std_logic;               -- Data in
         SCLK        : in    std_logic;               -- Data clock
         SEN         : in    std_logic;               -- Enable signal (active low)
         SDOUT       : out   std_logic;               -- Data out
         OEN         : out   std_logic;
         YI          : out   std_logic_vector(15 downto 0);
         YQ          : out   std_logic_vector(15 downto 0);
         XEN         : out   std_logic
      );
   end component nr_cfr;

   component iqim_gain_corr is
      port (
         CLK                      : in    std_logic;
         RESET_N                  : in    std_logic;
         EN                       : in    std_logic;
         BYPASS                   : in    std_logic;
         YPI                      : in    std_logic_vector(15 downto 0);
         YPQ                      : in    std_logic_vector(15 downto 0);
         GAIN_CH                  : in    std_logic_vector(15 downto 0);
         YPI_O                    : out   std_logic_vector(15 downto 0);
         YPQ_O                    : out   std_logic_vector(15 downto 0)
      );
   end component iqim_gain_corr;

   component nr_gfirhf is
      port (
         SLEEP       : in    std_logic;               -- Sleep signal
         CLK         : in    std_logic;               -- Clock
         RESET       : in    std_logic;               -- Reset
         RESET_MEM_N : in    std_logic;
         BYPASS      : in    std_logic;
         ODD         : in    std_logic;
         HALF        : in    std_logic;
         XI          : in    std_logic_vector(15 downto 0);
         XQ          : in    std_logic_vector(15 downto 0);
         MADDRESSF0  : in    std_logic_vector(8 downto 0);
         MADDRESSF1  : in    std_logic_vector(8 downto 0);
         MIMO_EN     : in    std_logic;
         SDIN        : in    std_logic;               -- Data in
         SCLK        : in    std_logic;               -- Data clock
         SEN         : in    std_logic;               -- Enable signal (active low)
         SDOUT       : out   std_logic;               -- Data out
         OEN         : out   std_logic;
         YI          : out   std_logic_vector(17 downto 0);
         YQ          : out   std_logic_vector(17 downto 0);
         XEN         : out   std_logic
      );
   end component nr_gfirhf;

   component hb1 is                                   -- OBICAN
      port (
         XI1   : in    std_logic_vector(17 downto 0); -- I input signal
         XQ1   : in    std_logic_vector(17 downto 0); -- Q input signal
         N     : in    std_logic_vector(7 downto 0);  -- Clock division ratio is n+1
         SLEEP : in    std_logic;
         DELAY : in    std_logic;                     -- Sleep mode control
         CLK   : in    std_logic;                     -- Clock and reset
         RESET : in    std_logic;
         XEN   : out   std_logic;                     -- HBI input enable
         YI1   : out   std_logic_vector(17 downto 0); -- I output signal
         YQ1   : out   std_logic_vector(17 downto 0)  -- Q output signal
      );
   end component hb1;

   component qadpd is                                 -- OVO PREPRAVITI
      generic (
         g_N     : natural := 4;                      -- memory depth
         g_M     : natural := 3;                      -- nonlinearity
         g_MUL_N : natural := 18                      -- multiplier precision
      );
      port (
         CLK         : in    std_logic;
         SCLK        : in    std_logic;
         RESET_N     : in    std_logic;
         RESET_MEM_N : in    std_logic;
         XPI         : in    std_logic_vector(13 downto 0);
         XPQ         : in    std_logic_vector(13 downto 0);
         YPI         : out   std_logic_vector(17 downto 0);
         YPQ         : out   std_logic_vector(17 downto 0);
         SPI_CTRL    : in    std_logic_vector(15 downto 0);
         SPI_DATA    : in    std_logic_vector(15 downto 0)
      );
   end component qadpd;

   component txchaincfg is
      port (
         MADDRESS          : in    std_logic_vector(9 downto 0); -- 10 bit
         MIMO_EN           : in    std_logic;                    -- ???
         SDIN              : in    std_logic;
         SCLK              : in    std_logic;
         SEN               : in    std_logic;
         SDOUT             : out   std_logic;
         LRESET            : in    std_logic;
         MRESET            : in    std_logic;
         OEN               : out   std_logic;
         STATEO            : out   std_logic_vector(5 downto 0); -- ???
         MEM_RESET_N       : out   std_logic;
         CFR_SLEEP         : out   std_logic;
         CFR_BYPASS        : out   std_logic;
         CFR_ODD           : out   std_logic;
         CFR_THRESHOLD     : out   std_logic_vector(15 downto 0);
         GAIN_CORR_BYPASS  : out   std_logic;
         GAIN_CORR_GAIN    : out   std_logic_vector(15 downto 0);
         FIR_SLEEP         : out   std_logic;
         FIR_BYPASS        : out   std_logic;
         FIR_ODD           : out   std_logic;
         ADPD_CTRL_REG     : out   std_logic_vector(15 downto 0);
         ADPD_DATA_REG     : out   std_logic_vector(15 downto 0);
         MEM_START_WRITE   : out   std_logic;                    -- start active high
         MEM_FULL          : in    std_logic;
         SEL_BUFFER_SOURCE : out   std_logic_vector(1 downto 0);
         HB1_DELAY         : out   std_logic;
         SEL_MONI_SOURCE   : out   std_logic_vector(1 downto 0)
      );
   end component txchaincfg;

   signal mem_reset_n      : std_logic;
   -- nr_cfr
   signal xi1, xq1         : std_logic_vector(15 downto 0);
   signal yi1, yq1         : std_logic_vector(15 downto 0);

   -- define this
   signal cfr_sleep        : std_logic;
   signal cfr_bypass       : std_logic;
   signal cfr_odd          : std_logic;
   signal cfr_threshold    : std_logic_vector(15 downto 0);

   signal cfr_sdout        : std_logic;                          -- sdout
   signal cfr_xen          : std_logic;

   -- gain_corr
   signal xi2, xq2         : std_logic_vector(15 downto 0);
   signal yi2, yq2         : std_logic_vector(15 downto 0);
   -- define this
   signal gain_corr_bypass : std_logic;
   signal gain_corr_gain   : std_logic_vector(15 downto 0);

   -- fir
   signal xi3, xq3         : std_logic_vector(15 downto 0);
   signal yi3, yq3         : std_logic_vector(17 downto 0);      -- 18 bits
   -- define this
   signal fir_sleep        : std_logic;
   signal fir_bypass       : std_logic;
   signal fir_odd          : std_logic;

   signal fir_sdout        : std_logic;                          -- sdout

   -- hb
   signal xi4, xq4         : std_logic_vector(17 downto 0);
   signal yi4, yq4         : std_logic_vector(17 downto 0);      -- 18 bits
   signal hb1_xen          : std_logic;

   -- dpd
   signal xi5, xq5         : std_logic_vector(13 downto 0);
   signal yi5, yq5         : std_logic_vector(17 downto 0);      -- 18 bits

   -- dpd data capture
   signal xpi, xpq         : std_logic_vector(15 downto 0);
   signal ypi, ypq         : std_logic_vector(15 downto 0);

   -- signal adpd_ctrl_reg : STD_LOGIC_VECTOR(15 downto 0);
   -- signal adpd_data_reg : STD_LOGIC_VECTOR(15 downto 0);

   signal cfg_sdout        : std_logic;
   -- signal mem_start_write : std_logic;
   -- signal mem_full        : std_logic;

   -- signal sel_buffer_source : std_logic_vector(1 downto 0);
   signal hb1_delay        : std_logic;

   signal cfr_sample_sleep : std_logic;
   signal fir_sample_sleep : std_logic;

begin

   SDOUT            <= cfg_sdout or cfr_sdout or fir_sdout;
   mem_reset_n      <= RESET_N;
   cfr_sample_sleep <= cfr_sleep or not EN;
   fir_sample_sleep <= fir_sleep or not EN;

   inst_txchaincfg : txchaincfg
      port map (
         MADDRESS          => conv_std_logic_vector(g_TXCHAINCFG_START_ADDR / 32, 10),
         MIMO_EN           => '1',
         SDIN              => SDIN,
         SCLK              => SCLK,
         SEN               => SEN,
         SDOUT             => cfg_sdout, -- SDOUT
         LRESET            => RESET_N,
         MRESET            => RESET_N,
         OEN               => open,
         STATEO            => open,
         MEM_RESET_N       => open,      -- mem_reset_n,
         CFR_SLEEP         => cfr_sleep,
         CFR_BYPASS        => cfr_bypass,
         CFR_ODD           => cfr_odd,
         CFR_THRESHOLD     => cfr_threshold,
         GAIN_CORR_BYPASS  => gain_corr_bypass,
         GAIN_CORR_GAIN    => gain_corr_gain,
         FIR_SLEEP         => fir_sleep,
         FIR_BYPASS        => fir_bypass,
         FIR_ODD           => fir_odd,
         ADPD_CTRL_REG     => ADPD_CTRL_REG,
         ADPD_DATA_REG     => ADPD_DATA_REG,
         MEM_START_WRITE   => MEM_START_WRITE,
         MEM_FULL          => MEM_FULL,
         SEL_BUFFER_SOURCE => SEL_BUFFER_SOURCE,
         HB1_DELAY         => hb1_delay,
         SEL_MONI_SOURCE   => SEL_MONI_SOURCE
      );

   xi1 <= XI;
   xq1 <= XQ;

   inst_nr_cfr : nr_cfr -- 245.76 MSPS
      generic map (
         g_ND => 40
      )
      port map (
         -- Clock related inputs
         EN          => EN,
         SLEEP       => cfr_sample_sleep,
         CLK         => CLK1,      -- 245.76MHz
         RESET       => RESET_N,
         RESET_MEM_N => mem_reset_n,
         BYPASS      => cfr_bypass,
         ODD         => cfr_odd,
         XI          => xi1,       -- 16 bits
         XQ          => xq1,       -- 16 bits
         THRESHOLD   => cfr_threshold,
         MADDRESSF0  => conv_std_logic_vector(g_CFR0CFG_START_ADDR / 64, 9),
         MADDRESSF1  => conv_std_logic_vector(g_CFR1CFG_START_ADDR / 64, 9),
         MIMO_EN     => '1',
         SDIN        => SDIN,
         SCLK        => SCLK,
         SEN         => SEN,
         SDOUT       => cfr_sdout, -- Data out
         OEN         => open,
         YI          => yi1,       -- 16 bits
         YQ          => yq1,       -- 16 bits
         XEN         => cfr_xen
      );

   xi2 <= yi1;
   xq2 <= yq1;

   inst_gain_corr : iqim_gain_corr
      port map (
         CLK     => CLK1, -- 245.76 MHz
         RESET_N => RESET_N,
         EN      => EN,
         BYPASS  => gain_corr_bypass,
         YPI     => xi2,
         YPQ     => xq2,
         GAIN_CH => gain_corr_gain,
         YPI_O   => yi2,  -- 16 bits
         YPQ_O   => yq2   -- 16 bits
      );

   xi3 <= yi2;
   xq3 <= yq2;

   inst_nr_gfirhf : nr_gfirhf
      port map (
         SLEEP       => fir_sample_sleep,
         CLK         => CLK1, -- 245.76 MHz
         RESET       => RESET_N,
         RESET_MEM_N => mem_reset_n,
         BYPASS      => fir_bypass,
         ODD         => fir_odd,
         HALF        => '0',
         XI          => xi3,  -- 16 bits
         XQ          => xq3,  -- 16 bits
         MADDRESSF0  => conv_std_logic_vector(g_FIR0CFG_START_ADDR / 64, 9),
         MADDRESSF1  => conv_std_logic_vector(g_FIR1CFG_START_ADDR / 64, 9),
         MIMO_EN     => '1',
         SDIN        => SDIN,
         SCLK        => SCLK,
         SEN         => SEN,
         SDOUT       => fir_sdout,
         OEN         => open,
         YI          => yi3,  -- 18 bits
         YQ          => yq3,  -- 18 bits
         XEN         => open
      );

   -- xi4 <= yi3;
   -- xq4 <= yq3;
   -- xi4, xq4, 245.76MHz

   -- interpolation
   -- hb1_i: hb1
   --  port map (
   --    xi1   => xi4,  -- 18 bits
   --    xq1   => xq4,  -- 18 bits
   --    n     => x"00",
   --    sleep => '0',
   --    delay =>  hb1_delay,
   --    clk   => clk2, -- 491.52 MHz
   --    reset => reset_n,
   --    xen   => hb1_xen,
   --    yi1   => yi4,  -- 18 bits
   --    yq1   => yq4); -- 18 bits
   --
   -- yi4, yq4, 491.52 MHz
   -- xi5 <= yi4(17 downto 4);
   -- xq5 <= yq4(17 downto 4);

   -- process (clk2) is
   -- begin
   --  if clk2'event and clk2 = '1' then
   --    case sel_buffer_source is
   --      when "00" => -- 0: CFR
   --        xpi <= xi1;
   --        xpq <= xq1;
   --        ypi <= yi1;
   --        ypq <= yq1;
   --      when "01" => -- 1: FIR
   --        xpi <= xi3;
   --        xpq <= xq3;
   --        ypi <= yi3(17 downto 2);
   --        ypq <= yq3(17 downto 2);
   --      when "10" => -- 2: interpolator
   --        xpi <= xi4(17 downto 2);
   --        xpq <= xq4(17 downto 2);
   --        ypi <= yi4(17 downto 2);
   --        ypq <= yq4(17 downto 2);
   --      when others => -- 3: DPD
   --        xpi <= yi4(17 downto 2);
   --        xpq <= yq4(17 downto 2);
   --        ypi <= yi5(17 downto 2);
   --        ypq <= yq5(17 downto 2);
   --    end case;
   --
   --
   --  end if;
   -- end process;

   -- qadpd_i: QADPD
   --  generic map (
   --    n     => 4, -- memory depth
   --    m     => 2, -- nonlinearity
   --
   --    mul_n => 18) -- precision
   --  port map (
   --    clk         => clk2, -- 491.52 MHz
   --    sclk        => sclk,
   --    reset_n     => reset_n,
   --    reset_mem_n => mem_reset_n,
   --    xpi         => xi5,  -- 14 bits
   --    xpq         => xq5,  -- 14 bits
   --    ypi         => yi5,  -- 18 bits
   --    ypq         => yq5,  -- 18 bits
   --    spi_ctrl    => adpd_ctrl_reg,
   --    spi_data    => adpd_data_reg
   --  );

   -- yi <= yi5(17 downto 2);
   -- yq <= yq5(17 downto 2);

   YI <= yi3(17 downto 2);
   YQ <= yq3(17 downto 2);

-- bram_ctrl: bram_write
--  generic map (
--    DATA_WIDTH => 128, -- Data bus width
--    ADDR_WIDTH => 15 -- Address bus width (for 1024 locations)
--  )
--  port map (
--    clk         => clk2,            -- 491.52 MHz
--    reset_n     => reset_n,
--    start_write => mem_start_write, -- start active high
--    full        => mem_full,        --active high
--    -- data ports
--    xpi         => xpi,
--    xpq         => xpq,
--    ypi         => ypi,
--    ypq         => ypq,
--    xi          => moni,
--    xq          => monq,
--    -- memory control ports
--    web         => mem_web,
--    enb         => mem_enb,
--    addrb       => mem_addrb,
--    doutb       => mem_doutb
--  );

end architecture tx_dsparch;
