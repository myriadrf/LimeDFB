-- ----------------------------------------------------------------------------
-- FILE:          gt_channel_top.vhd
-- DESCRIPTION:   Top wrapper file for GT transceiver channel with AURORA 8b10b
-- DATE:          10:16 2023-05-17
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library work;
use work.pkg_functions.log2ceil;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity gt_channel_top is
   generic (
      -- Control channel
      g_AXIS_CTRL_DWIDTH         : integer := 512;
      g_S_AXIS_CTRL_BUFFER_WORDS : integer := 16;
      g_M_AXIS_CTRL_BUFFER_WORDS : integer := 16;
      -- Data chanel
      g_AXIS_DMA_DWIDTH          : integer := 128;
      g_S_AXIS_DMA_BUFFER_WORDS  : integer := 512;
      g_M_AXIS_DMA_BUFFER_WORDS  : integer := 512;
      -- Aurora
      g_GT_LANES                 : integer := 1;
      g_GT_RXTX_DWIDTH           : integer := 32;
      g_GT_RX_BUFFER_WORDS       : integer := 2048;
      g_GT_TX_BUFFER_WORDS       : integer := 2048
   );
   port (
      CLK                 : in    std_logic;
      CLK_125             : in    std_logic;
      RESET_N             : in    std_logic;
      -- Control RX
      S_AXIS_CTRL_CLK     : in    std_logic;
      S_AXIS_CTRL_ARESETN : in    std_logic;
      S_AXIS_CTRL_TVALID  : in    std_logic;
      S_AXIS_CTRL_TREADY  : out   std_logic;
      S_AXIS_CTRL_TDATA   : in    std_logic_vector(g_AXIS_CTRL_DWIDTH - 1 downto 0);
      S_AXIS_CTRL_TLAST   : in    std_logic;
      -- Control TX
      M_AXIS_CTRL_CLK     : in    std_logic;
      M_AXIS_CTRL_TVALID  : out   std_logic;
      M_AXIS_CTRL_TREADY  : in    std_logic;
      M_AXIS_CTRL_TDATA   : out   std_logic_vector(g_AXIS_CTRL_DWIDTH - 1 downto 0);
      M_AXIS_CTRL_TLAST   : out   std_logic;
      -- DMA RX
      S_AXIS_DMA_CLK      : in    std_logic;
      S_AXIS_DMA_ARESETN  : in    std_logic;
      S_AXIS_DMA_TVALID   : in    std_logic;
      S_AXIS_DMA_TREADY   : out   std_logic;
      S_AXIS_DMA_TDATA    : in    std_logic_vector(g_AXIS_DMA_DWIDTH - 1 downto 0);
      S_AXIS_DMA_TLAST    : in    std_logic;
      -- DMA TX
      M_AXIS_DMA_CLK      : in    std_logic;
      M_AXIS_DMA_TVALID   : out   std_logic;
      M_AXIS_DMA_TREADY   : in    std_logic;
      M_AXIS_DMA_TDATA    : out   std_logic_vector(g_AXIS_DMA_DWIDTH - 1 downto 0);
      M_AXIS_DMA_TLAST    : out   std_logic;
      -- GT transceivers
      GT_REFCLK           : in    std_logic;
      GT_RXP              : in    std_logic;
      GT_RXN              : in    std_logic;
      GT_TXP              : out   std_logic;
      GT_TXN              : out   std_logic
   );
end entity gt_channel_top;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of gt_channel_top is

   -- declare signals,  components here
   signal aurora_axis_tx_tvalid  : std_logic;
   signal aurora_axis_tx_tready  : std_logic;
   signal aurora_axis_tx_tdata   : std_logic_vector(g_GT_RXTX_DWIDTH - 1 downto 0);
   signal aurora_axis_tx_tlast   : std_logic;

   signal aurora_axis_rx_tvalid  : std_logic;
   signal aurora_axis_rx_tready  : std_logic;
   signal aurora_axis_rx_tdata   : std_logic_vector(g_GT_RXTX_DWIDTH - 1 downto 0);
   signal aurora_axis_rx_tlast   : std_logic;

   signal aurora_user_clk_out    : std_logic;
   signal aurora_gt_reset        : std_logic;
   signal aurora_reset           : std_logic;
   signal aurora_lane_up         : std_logic;

   signal m_axis_ctrl_wrusedw    : std_logic_vector(log2ceil(g_M_AXIS_CTRL_BUFFER_WORDS) downto 0);
   signal m_axis_dma_wrusedw     : std_logic_vector(log2ceil(g_M_AXIS_DMA_BUFFER_WORDS) downto 0);
   signal aurora_axis_wrusedw    : std_logic_vector(log2ceil(g_GT_RX_BUFFER_WORDS) downto 0);

begin

   -- ----------------------------------------------------------------------------
   -- Receive AURORA packets and decode them to CTRL and DATA
   -- AURORA (TX) -> (RX) gt_rx_decoder (CTRL TX / DMA TX)
   -- ----------------------------------------------------------------------------
   inst1_gt_rx_decoder : entity work.gt_rx_decoder
      generic map (
         g_PKT_HEADER_WIDTH      => 128,
         g_I_AXIS_DWIDTH         => 128,
         g_S_AXIS_DWIDTH         => g_GT_RXTX_DWIDTH,
         g_S_AXIS_BUFFER_WORDS   => g_GT_TX_BUFFER_WORDS,
         g_M_AXIS_0_DWIDTH       => g_AXIS_CTRL_DWIDTH,
         g_M_AXIS_0_BUFFER_WORDS => g_M_AXIS_CTRL_BUFFER_WORDS,
         g_M_AXIS_1_DWIDTH       => g_AXIS_DMA_DWIDTH,
         g_M_AXIS_1_BUFFER_WORDS => g_M_AXIS_DMA_BUFFER_WORDS
      )
      port map (
         CLK     => CLK,
         RESET_N => RESET_N,
         -- general data bus
         M_AXIS_0_ACLK    => M_AXIS_CTRL_CLK,
         M_AXIS_0_TVALID  => M_AXIS_CTRL_TVALID,
         M_AXIS_0_TREADY  => M_AXIS_CTRL_TREADY,
         M_AXIS_0_TDATA   => M_AXIS_CTRL_TDATA,
         M_AXIS_0_TLAST   => M_AXIS_CTRL_TLAST,
         M_AXIS_0_WRUSEDW => m_axis_ctrl_wrusedw,
         -- AXI stream slave
         M_AXIS_1_ACLK    => M_AXIS_DMA_CLK,
         M_AXIS_1_TVALID  => M_AXIS_DMA_TVALID,
         M_AXIS_1_TREADY  => M_AXIS_DMA_TREADY,
         M_AXIS_1_TDATA   => M_AXIS_DMA_TDATA,
         M_AXIS_1_TLAST   => M_AXIS_DMA_TLAST,
         M_AXIS_1_WRUSEDW => m_axis_dma_wrusedw,
         -- AXI stream master
         S_AXIS_ACLK    => aurora_user_clk_out,
         S_AXIS_ARESETN => aurora_lane_up,
         S_AXIS_TVALID  => aurora_axis_rx_tvalid,
         S_AXIS_TREADY  => aurora_axis_rx_tready,
         S_AXIS_TDATA   => aurora_axis_rx_tdata,
         S_AXIS_TLAST   => aurora_axis_rx_tlast,
         S_AXIS_WRUSEDW => aurora_axis_wrusedw
      );

   -- ----------------------------------------------------------------------------
   -- Receive CTRL and DATA and pack them to AURORA packets
   -- (CTRL RX / DMA RX) gt_rx_decoder (TX) -> (RX) AURORA
   -- ----------------------------------------------------------------------------
   inst2_gt_tx_encoder : entity work.gt_tx_encoder
      generic map (
         g_PKT_HEADER_WIDTH      => 128,
         g_I_AXIS_DWIDTH         => 128,
         g_S_AXIS_0_DWIDTH       => g_AXIS_CTRL_DWIDTH,
         g_S_AXIS_0_BUFFER_WORDS => g_S_AXIS_CTRL_BUFFER_WORDS,
         g_S_AXIS_1_DWIDTH       => g_AXIS_DMA_DWIDTH,
         g_S_AXIS_1_BUFFER_WORDS => g_S_AXIS_DMA_BUFFER_WORDS,
         g_M_AXIS_DWIDTH         => g_GT_RXTX_DWIDTH,
         g_M_AXIS_BUFFER_WORDS   => g_GT_RX_BUFFER_WORDS
      )
      port map (
         -- AXI stream slave
         S_AXIS_0_ACLK    => S_AXIS_CTRL_CLK,
         S_AXIS_0_ARESETN => S_AXIS_CTRL_ARESETN,
         S_AXIS_0_TVALID  => S_AXIS_CTRL_TVALID,
         S_AXIS_0_TREADY  => S_AXIS_CTRL_TREADY,
         S_AXIS_0_TDATA   => S_AXIS_CTRL_TDATA,
         S_AXIS_0_TLAST   => S_AXIS_CTRL_TLAST,
         -- AXI stream slave
         S_AXIS_1_ACLK    => S_AXIS_DMA_CLK,
         S_AXIS_1_ARESETN => S_AXIS_DMA_ARESETN,
         S_AXIS_1_TVALID  => S_AXIS_DMA_TVALID,
         S_AXIS_1_TREADY  => S_AXIS_DMA_TREADY,
         S_AXIS_1_TDATA   => S_AXIS_DMA_TDATA,
         S_AXIS_1_TLAST   => S_AXIS_DMA_TLAST,
         -- Control (synchronours to m_axis_aclk)
         S_AXIS_0_ARB_REQ_SUPRESS => '0',
         S_AXIS_1_ARB_REQ_SUPRESS => '0',
         -- AXI stream master
         M_AXIS_ACLK    => aurora_user_clk_out,
         M_AXIS_ARESETN => aurora_lane_up,
         M_AXIS_TVALID  => aurora_axis_tx_tvalid,
         M_AXIS_TREADY  => aurora_axis_tx_tready,
         M_AXIS_TDATA   => aurora_axis_tx_tdata,
         M_AXIS_TLAST   => aurora_axis_tx_tlast
      );

   -- ----------------------------------------------------------------------------
   -- Aurora core
   -- ----------------------------------------------------------------------------
   inst3_gt_reset : entity work.gt_reset
      port map (
         INIT_CLK     => CLK_125,
         USER_CLK     => aurora_user_clk_out,
         HARD_RESET_N => RESET_N,
         SOFT_RESET_N => RESET_N,
         -- GT reset out
         GT_RESET => aurora_gt_reset,
         RESET    => aurora_reset
      );

   -- vsg_off port_map_002 (vendor IP, keep its port names)
   inst4_aurora : entity work.aurora_8b10b_0
      port map (
         s_axi_tx_tdata      => aurora_axis_tx_tdata,
         s_axi_tx_tkeep      => (others => '1'), -- not used
         s_axi_tx_tlast      => aurora_axis_tx_tlast,
         s_axi_tx_tvalid     => aurora_axis_tx_tvalid,
         s_axi_tx_tready     => aurora_axis_tx_tready,
         s_axi_nfc_tx_tvalid => '0',             -- IN STD_LOGIC;
         s_axi_nfc_tx_tdata  => (others => '0'), -- IN STD_LOGIC_VECTOR(0 TO 3);
         s_axi_nfc_tx_tready => open,            -- OUT STD_LOGIC;
         s_axi_ufc_tx_tvalid => '0',             -- IN STD_LOGIC;
         s_axi_ufc_tx_tdata  => (others => '0'), -- IN STD_LOGIC_VECTOR(0 TO 2);
         s_axi_ufc_tx_tready => open,            -- OUT STD_LOGIC;
         m_axi_rx_tdata      => aurora_axis_rx_tdata,
         m_axi_rx_tkeep      => open,
         m_axi_rx_tlast      => aurora_axis_rx_tlast,
         m_axi_rx_tvalid     => aurora_axis_rx_tvalid,
         m_axi_ufc_rx_tdata  => open,            -- OUT STD_LOGIC_VECTOR(0 TO 31);
         m_axi_ufc_rx_tkeep  => open,            -- OUT STD_LOGIC_VECTOR(0 TO 3);
         m_axi_ufc_rx_tlast  => open,            -- OUT STD_LOGIC;
         m_axi_ufc_rx_tvalid => open,            -- OUT STD_LOGIC;
         hard_err            => open,
         soft_err            => open,
         frame_err           => open,
         channel_up          => open,
         lane_up             => aurora_lane_up,
         txp                 => GT_TXP,
         txn                 => GT_TXN,
         reset               => aurora_reset,
         gt_reset            => aurora_gt_reset,
         loopback            => "000",           -- 001: Near-End PCS Loopback, 010: Near-End PMA Loopback, 100: Far-End PMA Loopback, 110: Far-End PCS Loopback,
         rxp                 => GT_RXP,
         rxn                 => GT_RXN,
         gt0_drpaddr         => (others => '0'),
         gt0_drpen           => '0',
         gt0_drpdi           => (others => '0'),
         gt0_drprdy          => open,
         gt0_drpdo           => open,
         gt0_drpwe           => '0',
         power_down          => '0',
         tx_lock             => open,
         tx_resetdone_out    => open,
         rx_resetdone_out    => open,
         link_reset_out      => open,
         init_clk_in         => CLK_125,
         user_clk_out        => aurora_user_clk_out,
         pll_not_locked_out  => open,
         sys_reset_out       => open,
         gt_refclk1          => GT_REFCLK,
         sync_clk_out        => open,
         gt_reset_out        => open,
         gt_powergood        => open
      );

-- vsg_on port_map_002

end architecture arch;


