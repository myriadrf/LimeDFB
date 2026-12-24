-- ----------------------------------------------------------------------------
-- FILE:          gt_tx_encoder.vhd
-- DESCRIPTION:   Modules muxes control and data packets into one AXIS stream
-- DATE:          09:58 2023-05-11
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity gt_tx_encoder is
   generic (
      g_PKT_HEADER_WIDTH      : integer := 128;
      g_I_AXIS_DWIDTH         : integer := 128;
      g_S_AXIS_0_DWIDTH       : integer := 512;
      g_S_AXIS_0_BUFFER_WORDS : integer := 16;
      g_S_AXIS_1_DWIDTH       : integer := 128;
      g_S_AXIS_1_BUFFER_WORDS : integer := 512;
      g_M_AXIS_DWIDTH         : integer := 32;
      g_M_AXIS_BUFFER_WORDS   : integer := 1024
   );
   port (
      -- AXI stream slave
      S_AXIS_0_ACLK            : in    std_logic;
      S_AXIS_0_ARESETN         : in    std_logic;
      S_AXIS_0_TVALID          : in    std_logic;
      S_AXIS_0_TREADY          : out   std_logic;
      S_AXIS_0_TDATA           : in    std_logic_vector(g_S_AXIS_0_DWIDTH - 1 downto 0);
      S_AXIS_0_TLAST           : in    std_logic;
      -- AXI stream slave
      S_AXIS_1_ACLK            : in    std_logic;
      S_AXIS_1_ARESETN         : in    std_logic;
      S_AXIS_1_TVALID          : in    std_logic;
      S_AXIS_1_TREADY          : out   std_logic;
      S_AXIS_1_TDATA           : in    std_logic_vector(g_S_AXIS_1_DWIDTH - 1 downto 0);
      S_AXIS_1_TLAST           : in    std_logic;
      -- Control signals
      S_AXIS_0_ARB_REQ_SUPRESS : in    std_logic;
      S_AXIS_1_ARB_REQ_SUPRESS : in    std_logic;
      -- AXI stream master
      M_AXIS_ACLK              : in    std_logic;
      M_AXIS_ARESETN           : in    std_logic;
      M_AXIS_TVALID            : out   std_logic;
      M_AXIS_TREADY            : in    std_logic;
      M_AXIS_TDATA             : out   std_logic_vector(g_M_AXIS_DWIDTH - 1 downto 0);
      M_AXIS_TLAST             : out   std_logic
   );
end entity gt_tx_encoder;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of gt_tx_encoder is

   -- declare signals,  components here
   signal axis_0_fifo_tdata      : std_logic_vector(g_S_AXIS_0_DWIDTH - 1 downto 0);
   signal axis_0_fifo_tlast      : std_logic;
   signal axis_0_fifo_tready     : std_logic;
   signal axis_0_fifo_tvalid     : std_logic;

   signal axis_1_fifo_tdata      : std_logic_vector(g_S_AXIS_1_DWIDTH - 1 downto 0);
   signal axis_1_fifo_tlast      : std_logic;
   signal axis_1_fifo_tready     : std_logic;
   signal axis_1_fifo_tvalid     : std_logic;

   signal ctrl_pkt_axis_tdata    : std_logic_vector(g_I_AXIS_DWIDTH - 1 downto 0);
   signal ctrl_pkt_axis_tlast    : std_logic;
   signal ctrl_pkt_axis_tready   : std_logic;
   signal ctrl_pkt_axis_tvalid   : std_logic;

   signal data_pkt_axis_tdata    : std_logic_vector(g_I_AXIS_DWIDTH - 1 downto 0);
   signal data_pkt_axis_tlast    : std_logic;
   signal data_pkt_axis_tready   : std_logic;
   signal data_pkt_axis_tvalid   : std_logic;

   signal pkt_axis_tdata         : std_logic_vector(g_I_AXIS_DWIDTH - 1 downto 0);
   signal pkt_axis_tlast         : std_logic;
   signal pkt_axis_tready        : std_logic;
   signal pkt_axis_tvalid        : std_logic;

   signal pkt_axis_32b_tdata     : std_logic_vector(g_M_AXIS_DWIDTH - 1 downto 0);
   signal pkt_axis_32b_tlast     : std_logic;
   signal pkt_axis_32b_tready    : std_logic;
   signal pkt_axis_32b_tvalid    : std_logic;

begin

   -- ----------------------------------------------------------------------------
   -- Control packets
   -- Optional FIFO buffer for s0_axis
   -- ----------------------------------------------------------------------------

   add_s0_axis_buffer : if g_S_AXIS_0_BUFFER_WORDS > 0 generate

      inst1_axis_0_fifo : entity work.fifo_axis_wrap
         generic map (
            g_CLOCKING_MODE => "independent_clock",
            g_FIFO_DEPTH    => g_S_AXIS_0_BUFFER_WORDS,
            g_TDATA_WIDTH   => g_S_AXIS_0_DWIDTH
         )
         port map (
            S_AXIS_ARESETN => S_AXIS_0_ARESETN,
            S_AXIS_ACLK    => S_AXIS_0_ACLK,
            S_AXIS_TVALID  => S_AXIS_0_TVALID,
            S_AXIS_TREADY  => S_AXIS_0_TREADY,
            S_AXIS_TDATA   => S_AXIS_0_TDATA,
            S_AXIS_TLAST   => S_AXIS_0_TLAST,
            M_AXIS_ACLK    => M_AXIS_ACLK,
            M_AXIS_TVALID  => axis_0_fifo_tvalid,
            M_AXIS_TREADY  => axis_0_fifo_tready,
            M_AXIS_TDATA   => axis_0_fifo_tdata,
            M_AXIS_TLAST   => axis_0_fifo_tlast
         );

   end generate add_s0_axis_buffer;

   -- Bypass FIFO if g_S_AXIS_0_BUFFER_WORDS=0

   without_s0_axis_buffer : if g_S_AXIS_0_BUFFER_WORDS = 0 generate
      axis_0_fifo_tvalid <= S_AXIS_0_TVALID;
      S_AXIS_0_TREADY    <= axis_0_fifo_tready;
      axis_0_fifo_tdata  <= S_AXIS_0_TDATA;
      axis_0_fifo_tlast  <= S_AXIS_0_TLAST;
   end generate without_s0_axis_buffer;

   inst2 : entity work.ctrl_pkt
      generic map (
         g_CTRL_DWIDTH => g_S_AXIS_0_DWIDTH,
         g_AXIS_DWIDTH => g_I_AXIS_DWIDTH
      )
      port map (
         CLK           => M_AXIS_ACLK,
         RESET_N       => M_AXIS_ARESETN,
         CTRL_DATA     => axis_0_fifo_tdata,
         CTRL_VALID    => axis_0_fifo_tvalid,
         CTRL_READY    => axis_0_fifo_tready,
         M_AXIS_TDATA  => ctrl_pkt_axis_tdata,
         M_AXIS_TLAST  => ctrl_pkt_axis_tlast,
         M_AXIS_TREADY => ctrl_pkt_axis_tready,
         M_AXIS_TVALID => ctrl_pkt_axis_tvalid
      );

   -- ----------------------------------------------------------------------------
   -- Data packets
   -- Optional FIFO buffer for s1_axis
   -- ----------------------------------------------------------------------------

   add_s1_axis_buffer : if g_S_AXIS_1_BUFFER_WORDS > 0 generate

      inst3_axis_1_fifo : entity work.fifo_axis_wrap
         generic map (
            g_CLOCKING_MODE => "independent_clock",
            g_FIFO_DEPTH    => g_S_AXIS_1_BUFFER_WORDS,
            g_TDATA_WIDTH   => g_S_AXIS_1_DWIDTH
         )
         port map (
            S_AXIS_ARESETN => S_AXIS_1_ARESETN,
            S_AXIS_ACLK    => S_AXIS_1_ACLK,
            S_AXIS_TVALID  => S_AXIS_1_TVALID,
            S_AXIS_TREADY  => S_AXIS_1_TREADY,
            S_AXIS_TDATA   => S_AXIS_1_TDATA,
            S_AXIS_TLAST   => S_AXIS_1_TLAST,
            M_AXIS_ACLK    => M_AXIS_ACLK,
            M_AXIS_TVALID  => axis_1_fifo_tvalid,
            M_AXIS_TREADY  => axis_1_fifo_tready,
            M_AXIS_TDATA   => axis_1_fifo_tdata,
            M_AXIS_TLAST   => axis_1_fifo_tlast
         );

   end generate add_s1_axis_buffer;

   -- Bypass FIFO if g_S_AXIS_1_BUFFER_WORDS=0

   without_s1_axis_buffer : if g_S_AXIS_1_BUFFER_WORDS = 0 generate
      axis_1_fifo_tvalid <= S_AXIS_1_TVALID;
      S_AXIS_0_TREADY    <= axis_1_fifo_tready;
      axis_1_fifo_tdata  <= S_AXIS_1_TDATA;
      axis_1_fifo_tlast  <= S_AXIS_1_TLAST;
   end generate without_s1_axis_buffer;

   inst4 : entity work.data_pkt
      generic map (
         g_PKT_HEADER_WIDTH => g_PKT_HEADER_WIDTH,
         g_DATA_DWIDTH      => g_S_AXIS_1_DWIDTH,
         g_AXIS_DWIDTH      => g_I_AXIS_DWIDTH
      )
      port map (
         CLK           => M_AXIS_ACLK,
         RESET_N       => M_AXIS_ARESETN,
         S_AXIS_TDATA  => axis_1_fifo_tdata,
         S_AXIS_TLAST  => axis_1_fifo_tlast,
         S_AXIS_TREADY => axis_1_fifo_tready,
         S_AXIS_TVALID => axis_1_fifo_tvalid,
         M_AXIS_TDATA  => data_pkt_axis_tdata,
         M_AXIS_TLAST  => data_pkt_axis_tlast,
         M_AXIS_TREADY => data_pkt_axis_tready,
         M_AXIS_TVALID => data_pkt_axis_tvalid
      );

   -- ----------------------------------------------------------------------------
   -- Combine control and data packets into one AXIS stream
   -- ----------------------------------------------------------------------------
   -- vsg_off port_map_002 (vendor IP, keep its port names)
   inst5_axis_interconn : entity work.axis_interconnect_0
      port map (
         ACLK    => M_AXIS_ACLK,
         ARESETN => M_AXIS_ARESETN,

         S00_AXIS_ACLK    => M_AXIS_ACLK,
         S00_AXIS_ARESETN => M_AXIS_ARESETN,
         S00_AXIS_TVALID  => ctrl_pkt_axis_tvalid,
         S00_AXIS_TREADY  => ctrl_pkt_axis_tready,
         S00_AXIS_TDATA   => ctrl_pkt_axis_tdata,
         S00_AXIS_TLAST   => ctrl_pkt_axis_tlast,

         S01_AXIS_ACLK    => M_AXIS_ACLK,
         S01_AXIS_ARESETN => M_AXIS_ARESETN,
         S01_AXIS_TVALID  => data_pkt_axis_tvalid,
         S01_AXIS_TREADY  => data_pkt_axis_tready,
         S01_AXIS_TDATA   => data_pkt_axis_tdata,
         S01_AXIS_TLAST   => data_pkt_axis_tlast,

         M00_AXIS_ACLK    => M_AXIS_ACLK,
         M00_AXIS_ARESETN => M_AXIS_ARESETN,
         M00_AXIS_TVALID  => pkt_axis_tvalid,
         M00_AXIS_TREADY  => pkt_axis_tready,
         M00_AXIS_TDATA   => pkt_axis_tdata,
         M00_AXIS_TLAST   => pkt_axis_tlast,

         S00_ARB_REQ_SUPPRESS => S_AXIS_0_ARB_REQ_SUPRESS,
         S01_ARB_REQ_SUPPRESS => S_AXIS_1_ARB_REQ_SUPRESS
      );

   -- vsg_on port_map_002

   -- ----------------------------------------------------------------------------
   -- Converting AXIS data width
   -- ----------------------------------------------------------------------------
   -- vsg_off port_map_002 (vendor IP, keep its port names)
   inst6_axis_dwidth : entity work.axis_dwidth_128_to_32
      port map (
         aclk          => M_AXIS_ACLK,
         aresetn       => M_AXIS_ARESETN,
         s_axis_tvalid => pkt_axis_tvalid,
         s_axis_tready => pkt_axis_tready,
         s_axis_tdata  => pkt_axis_tdata,
         s_axis_tlast  => pkt_axis_tlast,
         m_axis_tvalid => pkt_axis_32b_tvalid,
         m_axis_tready => pkt_axis_32b_tready,
         m_axis_tdata  => pkt_axis_32b_tdata,
         m_axis_tlast  => pkt_axis_32b_tlast
      );

   -- vsg_on port_map_002

   -- ----------------------------------------------------------------------------
   -- Packet Buffering
   -- Optional FIFO buffer for m_axis
   -- ----------------------------------------------------------------------------

   add_m_axis_buffer : if g_M_AXIS_BUFFER_WORDS > 0 generate

      inst1_m_axis_fifo : entity work.fifo_axis_wrap
         generic map (
            g_CLOCKING_MODE => "independent_clock",
            g_FIFO_DEPTH    => g_M_AXIS_BUFFER_WORDS,
            g_TDATA_WIDTH   => g_M_AXIS_DWIDTH
         )
         port map (
            S_AXIS_ARESETN => M_AXIS_ARESETN,
            S_AXIS_ACLK    => M_AXIS_ACLK,
            S_AXIS_TVALID  => pkt_axis_32b_tvalid,
            S_AXIS_TREADY  => pkt_axis_32b_tready,
            S_AXIS_TDATA   => pkt_axis_32b_tdata,
            S_AXIS_TLAST   => pkt_axis_32b_tlast,
            M_AXIS_ACLK    => M_AXIS_ACLK,
            M_AXIS_TVALID  => M_AXIS_TVALID,
            M_AXIS_TREADY  => M_AXIS_TREADY,
            M_AXIS_TDATA   => M_AXIS_TDATA,
            M_AXIS_TLAST   => M_AXIS_TLAST
         );

   end generate add_m_axis_buffer;

   -- Bypass FIFO if g_M_AXIS_BUFFER_WORDS=0

   bypass_m_axis_buffer : if g_M_AXIS_BUFFER_WORDS = 0 generate
      M_AXIS_TVALID       <= pkt_axis_32b_tvalid;
      pkt_axis_32b_tready <= M_AXIS_TREADY;
      M_AXIS_TDATA        <= pkt_axis_32b_tdata;
      M_AXIS_TLAST        <= pkt_axis_32b_tlast;
   end generate bypass_m_axis_buffer;

end architecture arch;


