-- ----------------------------------------------------------------------------
-- FILE:          gt_rx_decoder.vhd
-- DESCRIPTION:   Decodes received packets into control and data streams
-- DATE:          14:55 2023-05-11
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

entity gt_rx_decoder is
   generic (
      g_PKT_HEADER_WIDTH      : integer := 128;
      g_I_AXIS_DWIDTH         : integer := 128;
      g_S_AXIS_DWIDTH         : integer := 32;
      g_S_AXIS_BUFFER_WORDS   : integer := 2048;   -- If 0 - buffer is not added
      g_M_AXIS_0_DWIDTH       : integer := 512;    -- Only 512 valid value
      g_M_AXIS_0_BUFFER_WORDS : integer := 16;
      g_M_AXIS_1_DWIDTH       : integer := 128;
      g_M_AXIS_1_BUFFER_WORDS : integer := 512
   );
   port (
      CLK               : in    std_logic;
      RESET_N           : in    std_logic;
      -- AXI stream master 0
      M_AXIS_0_ACLK     : in    std_logic;
      M_AXIS_0_TVALID   : out   std_logic;
      M_AXIS_0_TREADY   : in    std_logic;
      M_AXIS_0_TDATA    : out   std_logic_vector(g_M_AXIS_0_DWIDTH - 1 downto 0);
      M_AXIS_0_TLAST    : out   std_logic;
      M_AXIS_0_WRUSEDW  : out   std_logic_vector(log2ceil(g_M_AXIS_0_BUFFER_WORDS) downto 0);
      -- AXI stream master 1
      M_AXIS_1_ACLK     : in    std_logic;
      M_AXIS_1_TVALID   : out   std_logic;
      M_AXIS_1_TREADY   : in    std_logic;
      M_AXIS_1_TDATA    : out   std_logic_vector(g_M_AXIS_1_DWIDTH - 1 downto 0);
      M_AXIS_1_TLAST    : out   std_logic;
      M_AXIS_1_WRUSEDW  : out   std_logic_vector(log2ceil(g_M_AXIS_1_BUFFER_WORDS) downto 0);
      -- AXI stream slave
      S_AXIS_ACLK       : in    std_logic;
      S_AXIS_ARESETN    : in    std_logic;
      S_AXIS_TVALID     : in    std_logic;
      S_AXIS_TREADY     : out   std_logic;
      S_AXIS_TDATA      : in    std_logic_vector(g_S_AXIS_DWIDTH - 1 downto 0);
      S_AXIS_TLAST      : in    std_logic;
      S_AXIS_WRUSEDW    : out   std_logic_vector(log2ceil(g_S_AXIS_BUFFER_WORDS) downto 0)
   );
end entity gt_rx_decoder;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of gt_rx_decoder is

   -- declare signals,  components here

   signal axis_32b_tvalid             : std_logic;
   signal axis_32b_tready             : std_logic;
   signal axis_32b_tdata              : std_logic_vector(g_S_AXIS_DWIDTH - 1 downto 0);
   signal axis_32b_tlast              : std_logic;

   signal axis_128b_tvalid            : std_logic;
   signal axis_128b_tready            : std_logic;
   signal axis_128b_tdata             : std_logic_vector(g_I_AXIS_DWIDTH - 1 downto 0);
   signal axis_128b_tlast             : std_logic;

   signal axis_0_128b_unpkd_tvalid    : std_logic;
   signal axis_0_128b_unpkd_tready    : std_logic;
   signal axis_0_128b_unpkd_tdata     : std_logic_vector(g_I_AXIS_DWIDTH - 1 downto 0);
   signal axis_0_128b_unpkd_tlast     : std_logic;

   signal axis_1_128b_unpkd_tvalid    : std_logic;
   signal axis_1_128b_unpkd_tready    : std_logic;
   signal axis_1_128b_unpkd_tdata     : std_logic_vector(g_I_AXIS_DWIDTH - 1 downto 0);
   signal axis_1_128b_unpkd_tlast     : std_logic;

   signal axis_0_512b_unpkd_tvalid    : std_logic;
   signal axis_0_512b_unpkd_tready    : std_logic;
   signal axis_0_512b_unpkd_tdata     : std_logic_vector(g_M_AXIS_0_DWIDTH - 1 downto 0);
   signal axis_0_512b_unpkd_tlast     : std_logic;

begin

   -- ----------------------------------------------------------------------------
   -- Optional FIFO buffer for s_axis
   -- ----------------------------------------------------------------------------

   add_s_axis_buffer : if g_S_AXIS_BUFFER_WORDS > 0 generate

      inst1_s_axis_fifo : entity work.fifo_axis_wrap
         generic map (
            g_CLOCKING_MODE       => "independent_clock",
            g_FIFO_DEPTH          => g_S_AXIS_BUFFER_WORDS,
            g_TDATA_WIDTH         => g_S_AXIS_DWIDTH,
            g_WR_DATA_COUNT_WIDTH => log2ceil(g_S_AXIS_BUFFER_WORDS) + 1
         )
         port map (
            S_AXIS_ARESETN     => S_AXIS_ARESETN,
            S_AXIS_ACLK        => S_AXIS_ACLK,
            S_AXIS_TVALID      => S_AXIS_TVALID,
            S_AXIS_TREADY      => S_AXIS_TREADY,
            S_AXIS_TDATA       => S_AXIS_TDATA,
            S_AXIS_TLAST       => S_AXIS_TLAST,
            M_AXIS_ACLK        => S_AXIS_ACLK,
            M_AXIS_TVALID      => axis_32b_tvalid,
            M_AXIS_TREADY      => axis_32b_tready,
            M_AXIS_TDATA       => axis_32b_tdata,
            M_AXIS_TLAST       => axis_32b_tlast,
            WR_DATA_COUNT_AXIS => S_AXIS_WRUSEDW
         );

   end generate add_s_axis_buffer;

   without_s_axis_buffer : if g_S_AXIS_BUFFER_WORDS = 0 generate
      axis_32b_tvalid <= S_AXIS_TVALID;
      S_AXIS_TREADY   <= axis_32b_tready;
      axis_32b_tdata  <= S_AXIS_TDATA;
      axis_32b_tlast  <= S_AXIS_TLAST;
      S_AXIS_WRUSEDW  <= (others => '0');
   end generate without_s_axis_buffer;

   -- ----------------------------------------------------------------------------
   -- Converting AXIS data width
   -- ----------------------------------------------------------------------------
   -- vsg_off port_map_002 (vendor IP, keep its port names)
   inst1_axis_dwidth : entity work.axis_dwidth_32_to_128
      port map (
         aclk          => S_AXIS_ACLK,
         aresetn       => S_AXIS_ARESETN,
         s_axis_tvalid => axis_32b_tvalid,
         s_axis_tready => axis_32b_tready,
         s_axis_tdata  => axis_32b_tdata,
         s_axis_tlast  => axis_32b_tlast,
         m_axis_tvalid => axis_128b_tvalid,
         m_axis_tready => axis_128b_tready,
         m_axis_tdata  => axis_128b_tdata,
         m_axis_tkeep  => open,
         m_axis_tlast  => axis_128b_tlast
      );

   -- vsg_on port_map_002

   -- ----------------------------------------------------------------------------
   -- Decoding packets.
   -- Note that at this point it is not expected to encounter any backpresure.
   -- Flow control should be handled at transceiver level
   -- ----------------------------------------------------------------------------
   inst3_rx_decoder : entity work.rx_decoder
      generic map (
         g_PKT_HEADER_WIDTH => g_PKT_HEADER_WIDTH,
         g_S_AXIS_DWIDTH    => g_I_AXIS_DWIDTH,
         g_M_AXIS_DWIDTH    => g_I_AXIS_DWIDTH
      )
      port map (
         CLK     => S_AXIS_ACLK,
         RESET_N => S_AXIS_ARESETN,
         -- general data bus
         M_AXIS_0_TVALID => axis_0_128b_unpkd_tvalid,
         M_AXIS_0_TREADY => axis_0_128b_unpkd_tready,
         M_AXIS_0_TDATA  => axis_0_128b_unpkd_tdata,
         M_AXIS_0_TLAST  => axis_0_128b_unpkd_tlast,
         -- AXI stream slave
         M_AXIS_1_TVALID => axis_1_128b_unpkd_tvalid,
         M_AXIS_1_TREADY => axis_1_128b_unpkd_tready,
         M_AXIS_1_TDATA  => axis_1_128b_unpkd_tdata,
         M_AXIS_1_TLAST  => axis_1_128b_unpkd_tlast,
         -- AXI stream master
         S_AXIS_TVALID => axis_128b_tvalid,
         S_AXIS_TREADY => axis_128b_tready,
         S_AXIS_TDATA  => axis_128b_tdata,
         S_AXIS_TLAST  => axis_128b_tlast
      );

   -- ----------------------------------------------------------------------------
   -- Unpacked data width conversion and buffering for axis0
   -- ----------------------------------------------------------------------------
   -- vsg_off port_map_002 (vendor IP, keep its port names)
   inst4_axis_dwidth : entity work.axis_dwidth_128_to_512
      port map (
         aclk          => S_AXIS_ACLK,
         aresetn       => S_AXIS_ARESETN,
         s_axis_tvalid => axis_0_128b_unpkd_tvalid,
         s_axis_tready => axis_0_128b_unpkd_tready,
         s_axis_tdata  => axis_0_128b_unpkd_tdata,
         s_axis_tlast  => axis_0_128b_unpkd_tlast,
         m_axis_tvalid => axis_0_512b_unpkd_tvalid,
         m_axis_tready => axis_0_512b_unpkd_tready,
         m_axis_tdata  => axis_0_512b_unpkd_tdata,
         m_axis_tkeep  => open,
         m_axis_tlast  => axis_0_512b_unpkd_tlast
      );

   -- vsg_on port_map_002

   add_m_axis_0_buffer : if g_M_AXIS_0_BUFFER_WORDS > 0 generate

      inst5_m0_axis_fifo : entity work.fifo_axis_wrap
         generic map (
            g_CLOCKING_MODE       => "independent_clock",
            g_FIFO_DEPTH          => g_M_AXIS_0_BUFFER_WORDS,
            g_TDATA_WIDTH         => g_M_AXIS_0_DWIDTH,
            g_WR_DATA_COUNT_WIDTH => log2ceil(g_M_AXIS_0_BUFFER_WORDS) + 1
         )
         port map (
            S_AXIS_ARESETN     => S_AXIS_ARESETN,
            S_AXIS_ACLK        => S_AXIS_ACLK,
            S_AXIS_TVALID      => axis_0_512b_unpkd_tvalid,
            S_AXIS_TREADY      => axis_0_512b_unpkd_tready,
            S_AXIS_TDATA       => axis_0_512b_unpkd_tdata,
            S_AXIS_TLAST       => axis_0_512b_unpkd_tlast,
            M_AXIS_ACLK        => M_AXIS_0_ACLK,
            M_AXIS_TVALID      => M_AXIS_0_TVALID,
            M_AXIS_TREADY      => M_AXIS_0_TREADY,
            M_AXIS_TDATA       => M_AXIS_0_TDATA,
            M_AXIS_TLAST       => M_AXIS_0_TLAST,
            WR_DATA_COUNT_AXIS => M_AXIS_0_WRUSEDW
         );

   end generate add_m_axis_0_buffer;

   without_m_axis_0_buffer : if g_M_AXIS_0_BUFFER_WORDS = 0 generate
      M_AXIS_0_TVALID          <= axis_0_512b_unpkd_tvalid;
      axis_0_512b_unpkd_tready <= M_AXIS_0_TREADY;
      M_AXIS_0_TDATA           <= axis_0_512b_unpkd_tdata;
      M_AXIS_0_TLAST           <= axis_0_512b_unpkd_tlast;
      M_AXIS_0_WRUSEDW         <= (others => '0');
   end generate without_m_axis_0_buffer;

   -- ----------------------------------------------------------------------------
   -- Unpacked data Buffering for axis1
   -- ----------------------------------------------------------------------------

   add_m_axis_1_buffer : if g_M_AXIS_1_BUFFER_WORDS > 0 generate

      inst6_m1_axis_fifo : entity work.fifo_axis_wrap
         generic map (
            g_CLOCKING_MODE       => "independent_clock",
            g_FIFO_DEPTH          => g_M_AXIS_1_BUFFER_WORDS,
            g_TDATA_WIDTH         => g_M_AXIS_1_DWIDTH,
            g_WR_DATA_COUNT_WIDTH => log2ceil(g_M_AXIS_1_BUFFER_WORDS) + 1
         )
         port map (
            S_AXIS_ARESETN     => S_AXIS_ARESETN,
            S_AXIS_ACLK        => S_AXIS_ACLK,
            S_AXIS_TVALID      => axis_1_128b_unpkd_tvalid,
            S_AXIS_TREADY      => axis_1_128b_unpkd_tready,
            S_AXIS_TDATA       => axis_1_128b_unpkd_tdata,
            S_AXIS_TLAST       => axis_1_128b_unpkd_tlast,
            M_AXIS_ACLK        => M_AXIS_1_ACLK,
            M_AXIS_TVALID      => M_AXIS_1_TVALID,
            M_AXIS_TREADY      => M_AXIS_1_TREADY,
            M_AXIS_TDATA       => M_AXIS_1_TDATA,
            M_AXIS_TLAST       => M_AXIS_1_TLAST,
            WR_DATA_COUNT_AXIS => M_AXIS_1_WRUSEDW
         );

   end generate add_m_axis_1_buffer;

   without_m_axis_1_buffer : if g_M_AXIS_1_BUFFER_WORDS = 0 generate
      M_AXIS_1_TVALID          <= axis_1_128b_unpkd_tvalid;
      axis_1_128b_unpkd_tready <= M_AXIS_1_TREADY;
      M_AXIS_1_TDATA           <= axis_1_128b_unpkd_tdata;
      M_AXIS_1_TLAST           <= axis_1_128b_unpkd_tlast;
      M_AXIS_1_WRUSEDW         <= (others => '0');
   end generate without_m_axis_1_buffer;

end architecture arch;


