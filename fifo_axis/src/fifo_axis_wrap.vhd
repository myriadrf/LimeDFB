-- ----------------------------------------------------------------------------
-- FILE:          fifo_axis_wrap.vhd
-- DESCRIPTION:   Wrapper for AXIS FIFO
-- DATE:          09:45 2023-05-15
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library xpm;
use xpm.vcomponents.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity fifo_axis_wrap is
   generic (
      g_CLOCKING_MODE       : string  := "independent_clock"; -- "common_clock" or "independent_clock"
      g_PACKET_FIFO         : string  := "false";             -- Packet FIFO mode
      g_FIFO_DEPTH          : integer := 256;
      g_TDATA_WIDTH         : integer := 32;
      g_RD_DATA_COUNT_WIDTH : integer := 1;
      g_WR_DATA_COUNT_WIDTH : integer := 1
   );
   port (
      S_AXIS_ARESETN       : in    std_logic;
      S_AXIS_ACLK          : in    std_logic;
      S_AXIS_TVALID        : in    std_logic;
      S_AXIS_TREADY        : out   std_logic;
      S_AXIS_TDATA         : in    std_logic_vector(g_TDATA_WIDTH - 1 downto 0);
      S_AXIS_TKEEP         : in    std_logic_vector(g_TDATA_WIDTH / 8 - 1 downto 0) := (others => '1');
      S_AXIS_TLAST         : in    std_logic;
      M_AXIS_ACLK          : in    std_logic;
      M_AXIS_TVALID        : out   std_logic;
      M_AXIS_TREADY        : in    std_logic;
      M_AXIS_TDATA         : out   std_logic_vector(g_TDATA_WIDTH - 1 downto 0);
      M_AXIS_TKEEP         : out   std_logic_vector(g_TDATA_WIDTH / 8 - 1 downto 0);
      M_AXIS_TLAST         : out   std_logic;
      ALMOST_EMPTY_AXIS    : out   std_logic;
      ALMOST_FULL_AXIS     : out   std_logic;
      RD_DATA_COUNT_AXIS   : out   std_logic_vector(g_RD_DATA_COUNT_WIDTH - 1 downto 0);
      WR_DATA_COUNT_AXIS   : out   std_logic_vector(g_WR_DATA_COUNT_WIDTH - 1 downto 0)
   );
end entity fifo_axis_wrap;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of fifo_axis_wrap is

-- declare signals,  components here

begin

   -- xpm_fifo_axis: AXI Stream FIFO
   -- Xilinx Parameterized Macro, version 2022.2

   -- vsg_off port_map_002 (vendor IP, keep its port names)
   inst_xpm_fifo_axis : xpm_fifo_axis
      generic map (
         CASCADE_HEIGHT      => 0,                     -- DECIMAL
         CDC_SYNC_STAGES     => 2,                     -- DECIMAL
         CLOCKING_MODE       => g_CLOCKING_MODE,       -- String
         ECC_MODE            => "no_ecc",              -- String
         FIFO_DEPTH          => g_FIFO_DEPTH,          -- DECIMAL
         FIFO_MEMORY_TYPE    => "auto",                -- String
         PACKET_FIFO         => g_PACKET_FIFO,         -- String
         PROG_EMPTY_THRESH   => 10,                    -- DECIMAL
         PROG_FULL_THRESH    => 10,                    -- DECIMAL
         RD_DATA_COUNT_WIDTH => g_RD_DATA_COUNT_WIDTH, -- DECIMAL
         RELATED_CLOCKS      => 0,                     -- DECIMAL
         SIM_ASSERT_CHK      => 0,                     -- DECIMAL; 0=disable simulation messages, 1=enable simulation messages
         TDATA_WIDTH         => g_TDATA_WIDTH,         -- DECIMAL
         TDEST_WIDTH         => 1,                     -- DECIMAL
         TID_WIDTH           => 1,                     -- DECIMAL
         TUSER_WIDTH         => 1,                     -- DECIMAL
         USE_ADV_FEATURES    => "1C0C",                -- String
         WR_DATA_COUNT_WIDTH => g_WR_DATA_COUNT_WIDTH  -- DECIMAL
      )
      port map (
         almost_empty_axis => ALMOST_EMPTY_AXIS, -- 1-bit output: Almost Empty : When asserted, this signal
         -- indicates that only one more read can be performed before
         -- the FIFO goes to empty.

         almost_full_axis => ALMOST_FULL_AXIS, -- 1-bit output: Almost Full: When asserted, this signal
         -- indicates that only one more write can be performed before
         -- the FIFO is full.

         dbiterr_axis => open, -- 1-bit output: Double Bit Error- Indicates that the ECC
         -- decoder detected a double-bit error and data in the FIFO
         -- core is corrupted.

         m_axis_tdata => M_AXIS_TDATA, -- TDATA_WIDTH-bit output: TDATA: The primary payload that is
         -- used to provide the data that is passing across the
         -- interface. The width of the data payload is an integer
         -- number of bytes.

         m_axis_tdest => open, -- TDEST_WIDTH-bit output: TDEST: Provides routing information
         -- for the data stream.

         m_axis_tid => open, -- TID_WIDTH-bit output: TID: The data stream identifier that
         -- indicates different streams of data.

         m_axis_tkeep => M_AXIS_TKEEP, -- TDATA_WIDTH/8-bit output: TKEEP: The byte qualifier that
         -- indicates whether the content of the associated byte of
         -- TDATA is processed as part of the data stream. Associated
         -- bytes that have the TKEEP byte qualifier deasserted are null
         -- bytes and can be removed from the data stream. For a 64-bit
         -- DATA, bit 0 corresponds to the least significant byte on
         -- DATA, and bit 7 corresponds to the most significant byte.
         -- For example: KEEP[0] = 1b, DATA[7:0] is not a NULL byte
         -- KEEP[7] = 0b, DATA[63:56] is a NULL byte

         m_axis_tlast => M_AXIS_TLAST, -- 1-bit output: TLAST: Indicates the boundary of a packet.
         m_axis_tstrb => open,         -- TDATA_WIDTH/8-bit output: TSTRB: The byte qualifier that
         -- indicates whether the content of the associated byte of
         -- TDATA is processed as a data byte or a position byte. For a
         -- 64-bit DATA, bit 0 corresponds to the least significant byte
         -- on DATA, and bit 0 corresponds to the least significant byte
         -- on DATA, and bit 7 corresponds to the most significant byte.
         -- For example: STROBE[0] = 1b, DATA[7:0] is valid STROBE[7] =
         -- 0b, DATA[63:56] is not valid

         m_axis_tuser => open, -- TUSER_WIDTH-bit output: TUSER: The user-defined sideband
         -- information that can be transmitted alongside the data
         -- stream.

         m_axis_tvalid => M_AXIS_TVALID, -- 1-bit output: TVALID: Indicates that the master is driving a
         -- valid transfer. A transfer takes place when both TVALID and
         -- TREADY are asserted

         prog_empty_axis => open, -- 1-bit output: Programmable Empty- This signal is asserted
         -- when the number of words in the FIFO is less than or equal
         -- to the programmable empty threshold value. It is de-asserted
         -- when the number of words in the FIFO exceeds the
         -- programmable empty threshold value.

         prog_full_axis => open, -- 1-bit output: Programmable Full: This signal is asserted
         -- when the number of words in the FIFO is greater than or
         -- equal to the programmable full threshold value. It is
         -- de-asserted when the number of words in the FIFO is less
         -- than the programmable full threshold value.

         rd_data_count_axis => RD_DATA_COUNT_AXIS, -- RD_DATA_COUNT_WIDTH-bit output: Read Data Count- This bus
         -- indicates the number of words available for reading in the
         -- FIFO.

         s_axis_tready => S_AXIS_TREADY, -- 1-bit output: TREADY: Indicates that the slave can accept a
         -- transfer in the current cycle.

         sbiterr_axis => open, -- 1-bit output: Single Bit Error- Indicates that the ECC
         -- decoder detected and fixed a single-bit error.

         wr_data_count_axis => WR_DATA_COUNT_AXIS, -- WR_DATA_COUNT_WIDTH-bit output: Write Data Count: This bus
         -- indicates the number of words written into the FIFO.

         injectdbiterr_axis => '0', -- 1-bit input: Double Bit Error Injection- Injects a double
         -- bit error if the ECC feature is used.

         injectsbiterr_axis => '0', -- 1-bit input: Single Bit Error Injection- Injects a single
         -- bit error if the ECC feature is used.

         m_aclk => M_AXIS_ACLK, -- 1-bit input: Master Interface Clock: All signals on master
         -- interface are sampled on the rising edge of this clock.

         m_axis_tready => M_AXIS_TREADY, -- 1-bit input: TREADY: Indicates that the slave can accept a
         -- transfer in the current cycle.

         s_aclk => S_AXIS_ACLK, -- 1-bit input: Slave Interface Clock: All signals on slave
         -- interface are sampled on the rising edge of this clock.

         s_aresetn    => S_AXIS_ARESETN, -- 1-bit input: Active low asynchronous reset.
         s_axis_tdata => S_AXIS_TDATA,   -- TDATA_WIDTH-bit input: TDATA: The primary payload that is
         -- used to provide the data that is passing across the
         -- interface. The width of the data payload is an integer
         -- number of bytes.

         s_axis_tdest => "0", -- TDEST_WIDTH-bit input: TDEST: Provides routing information
         -- for the data stream.

         s_axis_tid => "0", -- TID_WIDTH-bit input: TID: The data stream identifier that
         -- indicates different streams of data.

         s_axis_tkeep => S_AXIS_TKEEP, -- TDATA_WIDTH/8-bit input: TKEEP: The byte qualifier that
         -- indicates whether the content of the associated byte of
         -- TDATA is processed as part of the data stream. Associated
         -- bytes that have the TKEEP byte qualifier deasserted are null
         -- bytes and can be removed from the data stream. For a 64-bit
         -- DATA, bit 0 corresponds to the least significant byte on
         -- DATA, and bit 7 corresponds to the most significant byte.
         -- For example: KEEP[0] = 1b, DATA[7:0] is not a NULL byte
         -- KEEP[7] = 0b, DATA[63:56] is a NULL byte

         s_axis_tlast => S_AXIS_TLAST,    -- 1-bit input: TLAST: Indicates the boundary of a packet.
         s_axis_tstrb => (others => '1'), -- TDATA_WIDTH/8-bit input: TSTRB: The byte qualifier that
         -- indicates whether the content of the associated byte of
         -- TDATA is processed as a data byte or a position byte. For a
         -- 64-bit DATA, bit 0 corresponds to the least significant byte
         -- on DATA, and bit 0 corresponds to the least significant byte
         -- on DATA, and bit 7 corresponds to the most significant byte.
         -- For example: STROBE[0] = 1b, DATA[7:0] is valid STROBE[7] =
         -- 0b, DATA[63:56] is not valid

         s_axis_tuser => "0", -- TUSER_WIDTH-bit input: TUSER: The user-defined sideband
         -- information that can be transmitted alongside the data
         -- stream.

         s_axis_tvalid => S_AXIS_TVALID -- 1-bit input: TVALID: Indicates that the master is driving a
      -- valid transfer. A transfer takes place when both TVALID and
      -- TREADY are asserted

      );

-- vsg_on port_map_002
-- End of xpm_fifo_axis_inst instantiation

end architecture arch;


