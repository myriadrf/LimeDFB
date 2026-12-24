-- ----------------------------------------------------------------------------
-- FILE:          pll_top.vhd
-- DESCRIPTION:   Top wrapper file for PLLs
-- DATE:          10:50 AM Wednesday, May 9, 2018
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------
-- altera vhdl_input_version vhdl_2008

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity pll_top is
   generic (
      g_N_PLL                         : integer   := 2;
      -- TX pll parameters
      g_TXPLL_BANDWIDTH_TYPE          : string    := "AUTO";
      g_TXPLL_CLK0_DIVIDE_BY          : natural   := 1;
      g_TXPLL_CLK0_DUTY_CYCLE         : natural   := 50;
      g_TXPLL_CLK0_MULTIPLY_BY        : natural   := 1;
      g_TXPLL_CLK0_PHASE_SHIFT        : string    := "0";
      g_TXPLL_CLK1_DIVIDE_BY          : natural   := 1;
      g_TXPLL_CLK1_DUTY_CYCLE         : natural   := 50;
      g_TXPLL_CLK1_MULTIPLY_BY        : natural   := 1;
      g_TXPLL_CLK1_PHASE_SHIFT        : string    := "0";
      g_TXPLL_COMPENSATE_CLOCK        : string    := "CLK1";
      g_TXPLL_INCLK0_INPUT_FREQUENCY  : natural   := 6250;
      g_TXPLL_INTENDED_DEVICE_FAMILY  : string    := "Cyclone IV E";
      g_TXPLL_OPERATION_MODE          : string    := "SOURCE_SYNCHRONOUS";
      g_TXPLL_SCAN_CHAIN_MIF_FILE     : string    := "ip/txpll/pll.mif";
      g_TXPLL_DRCT_C0_NDLY            : integer   := 1;
      g_TXPLL_DRCT_C1_NDLY            : integer   := 2;
      g_TXPLL_PS_BIAS                 : natural   := 0;  -- auto phase search bias, steps
      -- RX pll parameters
      g_RXPLL_BANDWIDTH_TYPE          : string    := "AUTO";
      g_RXPLL_CLK0_DIVIDE_BY          : natural   := 1;
      g_RXPLL_CLK0_DUTY_CYCLE         : natural   := 50;
      g_RXPLL_CLK0_MULTIPLY_BY        : natural   := 1;
      g_RXPLL_CLK0_PHASE_SHIFT        : string    := "0";
      g_RXPLL_CLK1_DIVIDE_BY          : natural   := 1;
      g_RXPLL_CLK1_DUTY_CYCLE         : natural   := 50;
      g_RXPLL_CLK1_MULTIPLY_BY        : natural   := 1;
      g_RXPLL_CLK1_PHASE_SHIFT        : string    := "0";
      g_RXPLL_COMPENSATE_CLOCK        : string    := "CLK1";
      g_RXPLL_INCLK0_INPUT_FREQUENCY  : natural   := 6250;
      g_RXPLL_INTENDED_DEVICE_FAMILY  : string    := "Cyclone IV E";
      g_RXPLL_OPERATION_MODE          : string    := "SOURCE_SYNCHRONOUS";
      g_RXPLL_SCAN_CHAIN_MIF_FILE     : string    := "ip/pll/pll.mif";
      g_RXPLL_DRCT_C0_NDLY            : integer   := 1;
      g_RXPLL_DRCT_C1_NDLY            : integer   := 2;
      g_RXPLL_PS_BIAS                 : natural   := 0   -- auto phase search bias, steps
   );
   port (
      -- TX PLL ports
      TXPLL_INCLK          : in    std_logic;
      TXPLL_RECONFIG_CLK   : in    std_logic;
      TXPLL_LOGIC_RESET_N  : in    std_logic;
      TXPLL_CLK_ENA        : in    std_logic_vector(1 downto 0);
      TXPLL_DRCT_CLK_EN    : in    std_logic_vector(1 downto 0);
      TXPLL_C0             : out   std_logic;
      TXPLL_C1             : out   std_logic;
      TXPLL_LOCKED         : out   std_logic;
      --
      TXPLL_SMPL_CMP_EN    : out   std_logic;
      TXPLL_SMPL_CMP_DONE  : in    std_logic;
      TXPLL_SMPL_CMP_ERROR : in    std_logic;
      TXPLL_SMPL_CMP_CNT   : out   std_logic_vector(15 downto 0);
      TXPLL_PS_DBG         : out   std_logic_vector(31 downto 0);
      -- RX pll ports
      RXPLL_INCLK          : in    std_logic;
      RXPLL_RECONFIG_CLK   : in    std_logic;
      RXPLL_LOGIC_RESET_N  : in    std_logic;
      RXPLL_CLK_ENA        : in    std_logic_vector(1 downto 0);
      RXPLL_DRCT_CLK_EN    : in    std_logic_vector(1 downto 0);
      RXPLL_C0             : out   std_logic;
      RXPLL_C1             : out   std_logic;
      RXPLL_LOCKED         : out   std_logic;
      --
      RXPLL_SMPL_CMP_EN    : out   std_logic;
      RXPLL_SMPL_CMP_DONE  : in    std_logic;
      RXPLL_SMPL_CMP_ERROR : in    std_logic;
      RXPLL_SMPL_CMP_CNT   : out   std_logic_vector(15 downto 0);
      RXPLL_PS_DBG         : out   std_logic_vector(31 downto 0);
      -- pllcfg ports
      -- to pllcfg
      -- Status Inputs
      PLLCFG_BUSY          : out   std_logic;
      PLLCFG_DONE          : out   std_logic;
      PHCFG_DONE           : out   std_logic;
      PHCFG_ERROR          : out   std_logic;
      -- PLL Lock flags
      PLL_LOCK             : out   std_logic_vector(15 downto 0);
      --  from pllcfg
      -- PLL Configuratioin Related
      PHCFG_START          : in    std_logic;                     --
      PLLCFG_START         : in    std_logic;                     --
      PLLRST_START         : in    std_logic;                     --
      PHCFG_UPDN           : in    std_logic;                     --
      CNT_IND              : in    std_logic_vector(4 downto 0);  --
      PLL_IND              : in    std_logic_vector(4 downto 0);  --
      PHCFG_MODE           : in    std_logic;
      PHCFG_TST            : in    std_logic;

      CNT_PHASE            : in    std_logic_vector(15 downto 0); --
      CHP_CURR             : in    std_logic_vector(2 downto 0);  --
      PLLCFG_VCODIV        : in    std_logic;                     --
      PLLCFG_LF_RES        : in    std_logic_vector(4 downto 0);  -- (for Cyclone IV)
      PLLCFG_LF_CAP        : in    std_logic_vector(1 downto 0);  -- (for cyclone IV)

      M_ODDDIV             : in    std_logic;                     --
      M_BYP                : in    std_logic;                     --
      N_ODDDIV             : in    std_logic;                     --
      N_BYP                : in    std_logic;                     --

      C0_ODDDIV            : in    std_logic;                     --
      C0_BYP               : in    std_logic;                     --
      C1_ODDDIV            : in    std_logic;                     --
      C1_BYP               : in    std_logic;                     --
      C2_ODDDIV            : in    std_logic;                     --
      C2_BYP               : in    std_logic;                     --
      C3_ODDDIV            : in    std_logic;                     --
      C3_BYP               : in    std_logic;                     --
      C4_ODDDIV            : in    std_logic;                     --
      C4_BYP               : in    std_logic;                     --
      N_CNT                : in    std_logic_vector(15 downto 0); --
      M_CNT                : in    std_logic_vector(15 downto 0); --
      C0_CNT               : in    std_logic_vector(15 downto 0); --
      C1_CNT               : in    std_logic_vector(15 downto 0); --
      C2_CNT               : in    std_logic_vector(15 downto 0); --
      C3_CNT               : in    std_logic_vector(15 downto 0); --
      C4_CNT               : in    std_logic_vector(15 downto 0); --
      AUTO_PHCFG_SMPLS     : in    std_logic_vector(15 downto 0);
      AUTO_PHCFG_STEP      : in    std_logic_vector(15 downto 0)
   );
end entity pll_top;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of pll_top is

   -- declare signals,  components here
   -- inst0
   signal inst0_pll_locked       : std_logic;
   signal inst0_smpl_cmp_en      : std_logic;
   signal inst0_busy             : std_logic;
   signal inst0_dynps_done       : std_logic;
   signal inst0_dynps_status     : std_logic;
   signal inst0_rcnfig_status    : std_logic;

   -- inst1
   signal inst1_pll_locked       : std_logic;
   signal inst1_smpl_cmp_en      : std_logic;
   signal inst1_busy             : std_logic;
   signal inst1_dynps_done       : std_logic;
   signal inst1_dynps_status     : std_logic;
   signal inst1_rcnfig_status    : std_logic;

   -- inst2
   signal inst2_pllcfg_busy      : std_logic_vector(g_N_PLL - 1 downto 0);
   signal inst2_pllcfg_done      : std_logic_vector(g_N_PLL - 1 downto 0);
   signal inst2_pll_lock         : std_logic_vector(g_N_PLL - 1 downto 0);
   signal inst2_phcfg_start      : std_logic_vector(g_N_PLL - 1 downto 0);
   signal inst2_pllcfg_start     : std_logic_vector(g_N_PLL - 1 downto 0);
   signal inst2_pllrst_start     : std_logic_vector(g_N_PLL - 1 downto 0);
   signal inst2_auto_phcfg_done  : std_logic_vector(g_N_PLL - 1 downto 0);
   signal inst2_auto_phcfg_err   : std_logic_vector(g_N_PLL - 1 downto 0);
   signal inst2_phcfg_mode       : std_logic;
   signal inst2_phcfg_tst        : std_logic;
   signal inst2_phcfg_updn       : std_logic;
   signal inst2_cnt_ind          : std_logic_vector(4 downto 0);
   signal inst2_cnt_phase        : std_logic_vector(15 downto 0);
   signal inst2_pllcfg_data      : std_logic_vector(143 downto 0);
   signal inst2_auto_phcfg_smpls : std_logic_vector(15 downto 0);
   signal inst2_auto_phcfg_step  : std_logic_vector(15 downto 0);

begin

   -- ----------------------------------------------------------------------------
   -- TX PLL instance
   -- ----------------------------------------------------------------------------
   inst0_tx_pll_top : entity work.tx_pll_top
      generic map (
         g_BANDWIDTH_TYPE         => g_TXPLL_BANDWIDTH_TYPE,
         g_CLK0_DIVIDE_BY         => g_TXPLL_CLK0_DIVIDE_BY,
         g_CLK0_DUTY_CYCLE        => g_TXPLL_CLK0_DUTY_CYCLE,
         g_CLK0_MULTIPLY_BY       => g_TXPLL_CLK0_MULTIPLY_BY,
         g_CLK0_PHASE_SHIFT       => g_TXPLL_CLK0_PHASE_SHIFT,
         g_CLK1_DIVIDE_BY         => g_TXPLL_CLK1_DIVIDE_BY,
         g_CLK1_DUTY_CYCLE        => g_TXPLL_CLK1_DUTY_CYCLE,
         g_CLK1_MULTIPLY_BY       => g_TXPLL_CLK1_MULTIPLY_BY,
         g_CLK1_PHASE_SHIFT       => g_TXPLL_CLK1_PHASE_SHIFT,
         g_COMPENSATE_CLOCK       => g_TXPLL_COMPENSATE_CLOCK,
         g_INCLK0_INPUT_FREQUENCY => g_TXPLL_INCLK0_INPUT_FREQUENCY,
         g_INTENDED_DEVICE_FAMILY => g_TXPLL_INTENDED_DEVICE_FAMILY,
         g_OPERATION_MODE         => g_TXPLL_OPERATION_MODE,
         g_SCAN_CHAIN_MIF_FILE    => g_TXPLL_SCAN_CHAIN_MIF_FILE,
         g_DRCT_C0_NDLY           => g_TXPLL_DRCT_C0_NDLY,
         g_DRCT_C1_NDLY           => g_TXPLL_DRCT_C1_NDLY,
         g_PS_BIAS                => g_TXPLL_PS_BIAS
      )
      port map (
         -- PLL input
         PLL_INCLK         => TXPLL_INCLK,
         PLL_ARESET        => inst2_pllrst_start(0),
         PLL_LOGIC_RESET_N => TXPLL_LOGIC_RESET_N,
         INV_C0            => '0',
         C0                => TXPLL_C0, -- muxed clock output
         C1                => TXPLL_C1, -- muxed clock output
         PLL_LOCKED        => inst0_pll_locked,
         -- Bypass control
         CLK_ENA     => TXPLL_CLK_ENA,     -- clock output enable
         DRCT_CLK_EN => TXPLL_DRCT_CLK_EN, -- 1 - Direct clk, 0 - PLL clocks
         -- Reconfiguration ports
         RCNFG_CLK     => TXPLL_RECONFIG_CLK,
         RCNFIG_ARESET => inst2_pllrst_start(0),
         RCNFIG_EN     => inst2_pllcfg_start(0),
         RCNFIG_DATA   => inst2_pllcfg_data,
         RCNFIG_STATUS => inst0_rcnfig_status,
         -- Dynamic phase shift ports
         DYNPS_ARESET_N => not inst2_pllrst_start(0),
         DYNPS_MODE     => inst2_phcfg_mode, -- 0 - manual, 1 - auto
         DYNPS_EN       => inst2_phcfg_start(0),
         DYNPS_TST      => inst2_phcfg_tst,
         DYNPS_DIR      => inst2_phcfg_updn,
         DYNPS_CNT_SEL  => inst2_cnt_ind(2 downto 0),
         -- max phase steps in auto mode, phase steps to shift in manual mode
         DYNPS_PHASE     => inst2_cnt_phase(9 downto 0),
         DYNPS_STEP_SIZE => inst2_auto_phcfg_step(9 downto 0),
         DYNPS_BUSY      => open,
         DYNPS_DONE      => inst0_dynps_done,
         DYNPS_STATUS    => inst0_dynps_status,
         -- signals from sample compare module (required for automatic phase searching)
         SMPL_CMP_EN    => inst0_smpl_cmp_en,
         SMPL_CMP_DONE  => TXPLL_SMPL_CMP_DONE,
         SMPL_CMP_ERROR => TXPLL_SMPL_CMP_ERROR,
         DYNPS_DBG      => TXPLL_PS_DBG,
         -- Overall configuration PLL status
         BUSY => inst0_busy
      );

   -- ----------------------------------------------------------------------------
   -- RX PLL instance
   -- ----------------------------------------------------------------------------
   inst0_rx_pll_top : entity work.rx_pll_top
      generic map (
         g_BANDWIDTH_TYPE         => g_RXPLL_BANDWIDTH_TYPE,
         g_CLK0_DIVIDE_BY         => g_RXPLL_CLK0_DIVIDE_BY,
         g_CLK0_DUTY_CYCLE        => g_RXPLL_CLK0_DUTY_CYCLE,
         g_CLK0_MULTIPLY_BY       => g_RXPLL_CLK0_MULTIPLY_BY,
         g_CLK0_PHASE_SHIFT       => g_RXPLL_CLK0_PHASE_SHIFT,
         g_CLK1_DIVIDE_BY         => g_RXPLL_CLK1_DIVIDE_BY,
         g_CLK1_DUTY_CYCLE        => g_RXPLL_CLK1_DUTY_CYCLE,
         g_CLK1_MULTIPLY_BY       => g_RXPLL_CLK1_MULTIPLY_BY,
         g_CLK1_PHASE_SHIFT       => g_RXPLL_CLK1_PHASE_SHIFT,
         g_COMPENSATE_CLOCK       => g_RXPLL_COMPENSATE_CLOCK,
         g_INCLK0_INPUT_FREQUENCY => g_RXPLL_INCLK0_INPUT_FREQUENCY,
         g_INTENDED_DEVICE_FAMILY => g_RXPLL_INTENDED_DEVICE_FAMILY,
         g_OPERATION_MODE         => g_RXPLL_OPERATION_MODE,
         g_SCAN_CHAIN_MIF_FILE    => g_RXPLL_SCAN_CHAIN_MIF_FILE,
         g_DRCT_C0_NDLY           => g_RXPLL_DRCT_C0_NDLY,
         g_DRCT_C1_NDLY           => g_RXPLL_DRCT_C1_NDLY,
         g_PS_BIAS                => g_RXPLL_PS_BIAS
      )
      port map (
         -- PLL input
         PLL_INCLK         => RXPLL_INCLK,
         PLL_ARESET        => inst2_pllrst_start(1),
         PLL_LOGIC_RESET_N => RXPLL_LOGIC_RESET_N,
         INV_C0            => '0',
         C0                => RXPLL_C0, -- muxed clock output
         C1                => RXPLL_C1, -- muxed clock output
         PLL_LOCKED        => inst1_pll_locked,
         -- Bypass control
         CLK_ENA     => RXPLL_CLK_ENA,     -- clock output enable
         DRCT_CLK_EN => RXPLL_DRCT_CLK_EN, -- 1 - Direct clk, 0 - PLL clocks
         -- Reconfiguration ports
         RCNFG_CLK     => RXPLL_RECONFIG_CLK,
         RCNFIG_ARESET => inst2_pllrst_start(1),
         RCNFIG_EN     => inst2_pllcfg_start(1),
         RCNFIG_DATA   => inst2_pllcfg_data,
         RCNFIG_STATUS => inst1_rcnfig_status,
         -- Dynamic phase shift ports
         DYNPS_ARESET_N => not inst2_pllrst_start(1),
         DYNPS_MODE     => inst2_phcfg_mode, -- 0 - manual, 1 - auto
         DYNPS_EN       => inst2_phcfg_start(1),
         DYNPS_TST      => inst2_phcfg_tst,
         DYNPS_DIR      => inst2_phcfg_updn,
         DYNPS_CNT_SEL  => inst2_cnt_ind(2 downto 0),
         -- max phase steps in auto mode, phase steps to shift in manual mode
         DYNPS_PHASE     => inst2_cnt_phase(9 downto 0),
         DYNPS_STEP_SIZE => inst2_auto_phcfg_step(9 downto 0),
         DYNPS_BUSY      => open,
         DYNPS_DONE      => inst1_dynps_done,
         DYNPS_STATUS    => inst1_dynps_status,
         -- signals from sample compare module (required for automatic phase searching)
         SMPL_CMP_EN    => inst1_smpl_cmp_en,
         SMPL_CMP_DONE  => RXPLL_SMPL_CMP_DONE,
         SMPL_CMP_ERROR => RXPLL_SMPL_CMP_ERROR,
         DYNPS_DBG      => RXPLL_PS_DBG,
         -- Overall configuration PLL status
         BUSY => inst1_busy
      );

   -- ----------------------------------------------------------------------------
   -- pllcfg_top instance
   -- ----------------------------------------------------------------------------
   inst2_pllcfg_busy(0) <= inst0_busy;
   inst2_pllcfg_busy(1) <= inst1_busy;

   gen_busy : if g_N_PLL > 2 generate
      inst2_pllcfg_busy(g_N_PLL - 1 downto 2) <= (others => '0');
   end generate gen_busy;

   inst2_pllcfg_done(0) <= not inst0_busy;
   inst2_pllcfg_done(1) <= not inst1_busy;

   gen_done : if g_N_PLL > 2 generate
      inst2_pllcfg_done(g_N_PLL - 1 downto 2) <= (others => '1');
   end generate gen_done;

   inst2_pll_lock        <= inst1_pll_locked & inst0_pll_locked;
   inst2_auto_phcfg_done <= inst1_dynps_done & inst0_dynps_done;
   inst2_auto_phcfg_err  <= inst1_dynps_status & inst0_dynps_status;

   inst2_pll_ctrl : entity work.pll_ctrl
      generic map (
         g_N_PLL => g_N_PLL
      )
      port map (
         -- Status Inputs
         PLLCFG_BUSY => inst2_pllcfg_busy,
         PLLCFG_DONE => inst2_pllcfg_done,
         -- PLL Lock flags
         PLL_LOCK => inst2_pll_lock,
         -- PLL Configuration Related
         PHCFG_MODE       => inst2_phcfg_mode,
         PHCFG_TST        => inst2_phcfg_tst,
         PHCFG_START      => inst2_phcfg_start,  --
         PLLCFG_START     => inst2_pllcfg_start, --
         PLLRST_START     => inst2_pllrst_start, --
         PHCFG_UPDN       => inst2_phcfg_updn,
         CNT_IND          => inst2_cnt_ind,      --
         CNT_PHASE        => inst2_cnt_phase,    --
         PLLCFG_DATA      => inst2_pllcfg_data,
         AUTO_PHCFG_DONE  => inst2_auto_phcfg_done,
         AUTO_PHCFG_ERR   => inst2_auto_phcfg_err,
         AUTO_PHCFG_SMPLS => inst2_auto_phcfg_smpls,
         AUTO_PHCFG_STEP  => inst2_auto_phcfg_step,
         -- to pllcfg
         OUT_PLLCFG_BUSY => PLLCFG_BUSY,
         OUT_PLLCFG_DONE => PLLCFG_DONE,
         OUT_PHCFG_DONE  => PHCFG_DONE,
         OUT_PHCFG_ERROR => PHCFG_ERROR,
         -- PLL Lock flags
         OUT_PLL_LOCK => PLL_LOCK,
         --  from pllcfg
         -- PLL Configuration
         IN_PHCFG_START      => PHCFG_START,
         IN_PLLCFG_START     => PLLCFG_START,
         IN_PLLRST_START     => PLLRST_START,
         IN_PHCFG_UPDN       => PHCFG_UPDN,
         IN_CNT_IND          => CNT_IND,
         IN_PLL_IND          => PLL_IND,
         IN_PHCFG_MODE       => PHCFG_MODE,
         IN_PHCFG_TST        => PHCFG_TST,
         IN_CNT_PHASE        => CNT_PHASE,
         IN_CHP_CURR         => CHP_CURR,
         IN_PLLCFG_VCODIV    => PLLCFG_VCODIV,
         IN_PLLCFG_LF_RES    => PLLCFG_LF_RES,
         IN_PLLCFG_LF_CAP    => PLLCFG_LF_CAP,
         IN_M_ODDDIV         => M_ODDDIV,
         IN_M_BYP            => M_BYP,
         IN_N_ODDDIV         => N_ODDDIV,
         IN_N_BYP            => N_BYP,
         IN_C0_ODDDIV        => C0_ODDDIV,
         IN_C0_BYP           => C0_BYP,
         IN_C1_ODDDIV        => C1_ODDDIV,
         IN_C1_BYP           => C1_BYP,
         IN_C2_ODDDIV        => C2_ODDDIV,
         IN_C2_BYP           => C2_BYP,
         IN_C3_ODDDIV        => C3_ODDDIV,
         IN_C3_BYP           => C3_BYP,
         IN_C4_ODDDIV        => C4_ODDDIV,
         IN_C4_BYP           => C4_BYP,
         IN_N_CNT            => N_CNT,
         IN_M_CNT            => M_CNT,
         IN_C0_CNT           => C0_CNT,
         IN_C1_CNT           => C1_CNT,
         IN_C2_CNT           => C2_CNT,
         IN_C3_CNT           => C3_CNT,
         IN_C4_CNT           => C4_CNT,
         IN_AUTO_PHCFG_SMPLS => AUTO_PHCFG_SMPLS,
         IN_AUTO_PHCFG_STEP  => AUTO_PHCFG_STEP

      );

   -- ----------------------------------------------------------------------------
   -- Output ports
   -- ----------------------------------------------------------------------------
   TXPLL_LOCKED       <= inst0_pll_locked;
   TXPLL_SMPL_CMP_EN  <= inst0_smpl_cmp_en;
   TXPLL_SMPL_CMP_CNT <= inst2_auto_phcfg_smpls;

   RXPLL_LOCKED       <= inst1_pll_locked;
   RXPLL_SMPL_CMP_EN  <= inst1_smpl_cmp_en;
   RXPLL_SMPL_CMP_CNT <= inst2_auto_phcfg_smpls;

end architecture arch;


