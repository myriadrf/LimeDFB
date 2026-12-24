from litex.soc.interconnect.axi import AXIStreamInterface
from litex.soc.interconnect import stream
from litex.soc.interconnect.stream import SyncFIFO, Endpoint
from migen import *
from litex.gen import *
from litex.soc.interconnect.csr import *
import math

from gateware.LimeDFB.general.vhdl_instance import VHDLInstance


#helper functions
def fifo_words_to_nbits(n_words: int, add_msb: bool) -> int:
    # math.log2 returns a float, ceil rounds it up to the next integer
    bits = math.ceil(math.log2(n_words))

    if add_msb:
        return bits + 1
    return bits

# FX3 ----------------------------------------------------------------------------------------------
# This module assumes that sys clk is actually FX3_PCLK. If that is not the case, please use a ClockDomainsRenamer and
# other appropriate CDC measures.

class FX3(LiteXModule):
    def __init__(self, platform, pads,
                 EP01_size    = 4096,  # Stream PC->FPGA, FIFO size in bytes (FX3_EP01_0, and FX3_EP01_1 unless EP01_1_size is set).
                                       # 4096 = one packet: the next GPIF read starts only when the FIFO is empty.
                                       # 8192 = two packets: the next 4 KB GPIF read starts as soon as 4 KB are free.
                 EP01_1_size  = None,  # Stream PC->FPGA FIFO size in bytes for FX3_EP01_1 (WFM load path), default EP01_size
                 EP01_0_rwidth= 32,   # Stream PC->FPGA, FIFO rd width, FIFO number - 0
                 EP01_1_rwidth= 32,    # Stream PC->FPGA, FIFO rd width, FIFO number - 1
                 EP81_size    = 16384, # Stream FPGA->PC, FIFO size in bytes
                 EP81_wwidth  = 32,    # Stream FPGA->PC, FIFO wr width
                 EP0F_size    = 1024,  # Control PC->FPGA, FIFO size in bytes
                 EP0F_rwidth  = 32,    # Control PC->FPGA, rd width
                 EP8F_size    = 1024,  # Control FPGA->PC, FIFO size in bytes
                 EP8F_wwidth  = 32,    # Control FPGA->PC, wr width
                 ctrl_poll_skip = 0,   # slaveFIFO5b: 0 = poll all threads each round; N = skip idle EP8F, poll EP0F every N-th round
                 data_out_idle_skip = 0, # slaveFIFO5b: N = poll an idle EP01 (64 empty visits) only every N-th round
                 cd_source_1_rd = "sys"): # Read clock domain for source 1 FIFO
        self.pads = pads
        self.platform = platform

        # Some data widths are locked, remove/modify these asserts with care, only if absolutely necessary
        assert EP0F_rwidth == 32, "EP0F_rwidth values other than 32 bits are not supported yet"
        assert EP8F_wwidth == 32, "EP8F_wwidth values other than 32 bits are not supported yet"
        assert EP01_1_rwidth == 32, "EP01_1_rwidth values other than 32 bits are not supported yet"

        EP01_1_size = EP01_size if EP01_1_size is None else EP01_1_size
        # EP01_1_size = 0: no WFM load path (FIFO, payload extractor and muxing not instantiated;
        # data_source_1 stays an idle endpoint). Used by builds without DDR/WFM player.
        with_source_1 = EP01_1_size > 0
        self.with_source_1 = with_source_1
        assert EP01_1_size <= EP01_size, "EP01_1_size must not exceed EP01_size (socket 0 watermark is derived from EP01_size)"

        #internal variables
        self.ep01_0_rdusedw_width  = ep01_0_rdusedw_width = fifo_words_to_nbits(EP01_size//4, add_msb=True)
        self.ep81_wrusedw_width    = ep81_wrusedw_width   = fifo_words_to_nbits(EP81_size//4, add_msb=True)
        self.ep0f_rdusedw_width    = ep0f_rdusedw_width   = fifo_words_to_nbits(EP0F_size//4, add_msb=True)
        self.ep8f_wrusedw_width    = ep8f_wrusedw_width   = fifo_words_to_nbits(EP8F_size//4, add_msb=True)

        self.usb_speed             = Signal(reset=1) # 0 - USB2, 1 - USB3
        self.busy_out              = Signal()
        self.data_source_sel       = Signal()
        self.data_source0_clr      = Signal()
        self.data_source1_clr      = Signal()
        self.data_source0_clr_reg  = Signal()
        self.data_source1_clr_reg  = Signal()
        self.data_sink_clr         = Signal()
        self.ctrl_sink_clr         = Signal()
        self._socket0_fifo_reset_n = Signal()

        self.data_sink = AXIStreamInterface(EP81_wwidth)
        self.data_source = AXIStreamInterface(EP01_0_rwidth)
        self.data_source_1 = AXIStreamInterface(EP01_1_rwidth, clock_domain=cd_source_1_rd)
        self.data_source_1_level = Signal(ep01_0_rdusedw_width)

        # Control Interface
        self._fifo_wdata = CSRStorage(32, description="FIFO Write Register.")
        self._fifo_rdata = CSRStatus(32, description="FIFO Read Register.")
        self._fifo_status = CSRStatus(description="FIFO Status Register.", fields=[
            CSRField("is_rdempty", size=1, offset=0, description="Read FIFO is empty."),
            CSRField("is_wrfull", size=1, offset=1, description="Write FIFO is full."),
        ])
        self._fifo_control = CSRStorage(description="FIFO Control Register.", fields=[
            CSRField("reset", size=1, offset=0, description="Reset Control (Active High)."),
        ])

        #internal signals
        self._faddr     = Signal(5)
        self._GPIF_busy = Signal()
        self._socket0_fifo_data  = Signal(32)
        self._socket0_fifo_usedw = Signal(ep01_0_rdusedw_width)
        self._socket0_fifo_wr    = Signal()
        self._payload_extract_sink_data    = Signal(32)
        self._payload_extract_sink_valid   = Signal()
        self._payload_extract_source_data  = Signal(32)
        self._payload_extract_source_valid = Signal()



        # FIFO's
        # # Host -> FPGA data FIFOs
        self.source_data_fifo_0 = ResetInserter()(SyncFIFO(
            layout=[("data", 32)],
            depth=EP01_size//4,
            buffered=True))
        if not with_source_1:
            pass
        elif cd_source_1_rd == "sys":
            self.source_data_fifo_1 = ResetInserter()(SyncFIFO(
                layout=[("data", 32)],
                depth=EP01_1_size//4,
                buffered=True))
        else:
            from gateware.LimeDFB.lime_fifo.src.lime_fifo import LimeStreamAsyncFIFO
            self.source_data_fifo_1 = ClockDomainsRenamer({"write": "sys", "read": cd_source_1_rd})(
                LimeStreamAsyncFIFO(
                    layout=[("data", 32)],
                    depth=EP01_1_size//4,
                    buffered=True))
        # # FPGA -> Host data FIFO
        self.sink_data_fifo = ResetInserter()(SyncFIFO(
            layout=[("data", 32)],
            depth=EP81_size//4,
            buffered=True))
        # # Host -> FPGA control FIFO
        self.source_ctrl_fifo = ResetInserter()(SyncFIFO(
            layout=[("data", 32)],
            depth=EP0F_size//4,
            buffered=True))
        # # FPGA -> Host control FIFO
        self.sink_ctrl_fifo = ResetInserter()(SyncFIFO(
            layout=[("data", 32)],
            depth=EP8F_size//4,
            buffered=True))

        # Host -> FPGA data fifo muxing
        if not with_source_1:
            self.comb += [
                self.source_data_fifo_0.sink.data.eq(self._socket0_fifo_data),
                self.source_data_fifo_0.sink.valid.eq(self._socket0_fifo_wr),
                self._socket0_fifo_usedw.eq(self.source_data_fifo_0.level),
            ]
        source_1_level_w = (self.source_data_fifo_1.level_w if cd_source_1_rd != "sys" else self.source_data_fifo_1.level) if with_source_1 else 0
        source_1_level_r = (self.source_data_fifo_1.level_r if cd_source_1_rd != "sys" else self.source_data_fifo_1.level) if with_source_1 else 0
        if with_source_1:
            self.comb += [
                self.source_data_fifo_0.sink.data.eq(self._socket0_fifo_data),
                self._payload_extract_sink_data.eq(self._socket0_fifo_data),
                self.source_data_fifo_1.sink.data.eq(self._payload_extract_source_data),
                self.source_data_fifo_1.sink.valid.eq(self._payload_extract_source_valid),
                If(self.data_source_sel == 0,[
                    self.source_data_fifo_0.sink.valid.eq(self._socket0_fifo_wr),
                    self._payload_extract_sink_valid.eq(0),
                    self._socket0_fifo_usedw.eq(self.source_data_fifo_0.level),
                ]).Else([
                    self.source_data_fifo_0.sink.valid.eq(0),
                    self._payload_extract_sink_valid.eq(self._socket0_fifo_wr),
                    # The socket 0 write watermark is derived from the EP01_0 FIFO depth; offset the
                    # EP01_1 level so that a smaller EP01_1 FIFO is never written past its capacity.
                    self._socket0_fifo_usedw.eq(source_1_level_w + (EP01_size - EP01_1_size)//4),
                ])
            ]

        # register clear signals
        self.sync += [
            self.data_source0_clr_reg.eq(self.data_source0_clr),
            self.data_source1_clr_reg.eq(self.data_source1_clr),
        ]
        # generate a common reset for data source
        self.comb += [
            If((self.data_source0_clr == 1) & (self.data_source0_clr_reg == 0),[
                self._socket0_fifo_reset_n.eq(0)
            ]).Elif((self.data_source1_clr == 1) & (self.data_source1_clr_reg == 0),[
                self._socket0_fifo_reset_n.eq(0)
            ]).Else([
                self._socket0_fifo_reset_n.eq(1)
            ])
        ]

        # Connect fifos to sinks/sources
        # Source 0
        if EP01_0_rwidth != 32:
            self.source_0_conv = ResetInserter()(stream.Converter(32, EP01_0_rwidth))
            self.comb += self.source_0_conv.reset.eq(self.data_source0_clr)
            self.comb += self.source_data_fifo_0.source.connect(self.source_0_conv.sink, omit=["keep", "id", "dest", "user"])
            self.comb += self.source_0_conv.source.connect(self.data_source, omit=["keep", "id", "dest", "user"])
        else:
            self.comb += self.source_data_fifo_0.source.connect(self.data_source, omit=["keep", "id", "dest", "user"])

        # Source 1
        if not with_source_1:
            pass
        elif EP01_1_rwidth != 32:
            self.source_1_conv = ResetInserter()(stream.Converter(32, EP01_1_rwidth))
            self.comb += self.source_1_conv.reset.eq(self.data_source1_clr)
            self.comb += self.source_data_fifo_1.source.connect(self.source_1_conv.sink, omit=["keep", "id", "dest", "user"])
            self.comb += self.source_1_conv.source.connect(self.data_source_1, omit=["keep", "id", "dest", "user"])
        else:
            self.comb += self.source_data_fifo_1.source.connect(self.data_source_1, omit=["keep", "id", "dest", "user"])
            # Registered: the async FIFO read level is a gray-decode + subtract, and the WFM
            # write-command FSM compares it against burst thresholds in the lms_tx domain
            # (setup failures at 122.88 MHz in the 3.12 build). The WFM FSM only samples
            # the level after an idle cycle, so one cycle of latency is harmless.
            sync_source_1_rd  = getattr(self.sync, cd_source_1_rd)
            sync_source_1_rd += self.data_source_1_level.eq(source_1_level_r)

        # Sink
        if EP81_wwidth != 32:
            self.sink_conv = ResetInserter()(stream.Converter(EP81_wwidth, 32))
            self.comb += self.sink_conv.reset.eq(self.data_sink_clr)
            self.comb += self.data_sink.connect(self.sink_conv.sink, omit=["keep", "id", "dest", "user"])
            self.comb += self.sink_conv.source.connect(self.sink_data_fifo.sink, omit=["keep", "id", "dest", "user"])
        else:
            self.comb += self.data_sink.connect(self.sink_data_fifo.sink, omit=["keep", "id", "dest", "user"])

        # FIFO clear signals
        self.comb += [
            self.source_data_fifo_0.reset.eq(self.data_source0_clr),
            *([self.source_data_fifo_1.reset.eq(self.data_source1_clr)] if with_source_1 else []),
            self.sink_data_fifo.reset.eq(self.data_sink_clr),
            self.sink_ctrl_fifo.reset.eq(self.ctrl_sink_clr | self._fifo_control.fields.reset),
            self.source_ctrl_fifo.reset.eq(ResetSignal("sys")),
        ]

        # Control Interface logic
        self.comb += [
            # Host -> FPGA (CPU Reads)
            self.source_ctrl_fifo.source.ready.eq(self._fifo_rdata.we),
            self._fifo_rdata.status.eq(self.source_ctrl_fifo.source.data),
            self._fifo_status.fields.is_rdempty.eq(~self.source_ctrl_fifo.source.valid),

            # FPGA -> Host (CPU Writes)
            self.sink_ctrl_fifo.sink.data.eq(self._fifo_wdata.storage),
            self.sink_ctrl_fifo.sink.valid.eq(self._fifo_wdata.re),
            self._fifo_status.fields.is_wrfull.eq(~self.sink_ctrl_fifo.sink.ready),
        ]

        # Slave FIFO 5b Instance -------------------------------------------------------------------
        self.slaveFIFO5b = VHDLInstance(platform, "slavefifo5b",
            files = ["gateware/LimeDFB/FX3/src/slaveFIFO5b.vhd"],

            # Parameters
            p_g_NUM_OF_SOCKETS       = 4,
            p_g_DATA_WIDTH           = 32,
            p_g_DATA_DMA_SIZE        = 4096,
            p_g_CONTROL_DMA_SIZE     = 4096,
            p_g_DATA_PCT_SIZE        = 4096,
            p_g_CONTROL_PCT_SIZE     = 64,
            p_g_SOCKET0_WRUSEDW_SIZE = ep01_0_rdusedw_width, # data source
            p_g_SOCKET0_RDUSEDW_SIZE = ep01_0_rdusedw_width,
            p_g_SOCKET1_WRUSEDW_SIZE = ep0f_rdusedw_width, # control cource
            p_g_SOCKET1_RDUSEDW_SIZE = ep0f_rdusedw_width,
            p_g_SOCKET2_WRUSEDW_SIZE = ep81_wrusedw_width, # data sink
            p_g_SOCKET2_RDUSEDW_SIZE = ep81_wrusedw_width,
            p_g_SOCKET3_WRUSEDW_SIZE = ep8f_wrusedw_width, # control sink
            p_g_SOCKET3_RDUSEDW_SIZE = ep8f_wrusedw_width,
            p_g_SOCKET0_MAX_WRWORDS_INT = self.source_data_fifo_0.depth,
            p_g_SOCKET1_MAX_WRWORDS_INT = self.source_ctrl_fifo.depth,
            p_g_SOCKET2_MAX_WRWORDS_INT = self.sink_data_fifo.depth,
            p_g_SOCKET3_MAX_WRWORDS_INT = self.sink_ctrl_fifo.depth,
            p_g_CTRL_POLL_SKIP          = ctrl_poll_skip,
            p_g_DATA_OUT_IDLE_SKIP      = data_out_idle_skip,

            # Ports
            i_RESET_N              = ~ResetSignal("sys"),
            i_CLK                  = ClockSignal("sys"),
            o_CLK_OUT              = Open(),
            i_USB_SPEED            = Constant(1),
            o_SLCS                 = pads.ctl0,
            io_FDATA               = pads.dq,
            o_FADDR                = self._faddr,
            o_SLRD                 = pads.ctl3,
            o_SLOE                 = pads.ctl2,
            o_SLWR                 = pads.ctl1,
            i_FLAGA                = pads.ctl4,
            i_FLAGB                = pads.ctl5,
            i_FLAGC                = Constant(0),
            i_FLAGD                = Constant(0),
            o_PKTEND               = pads.ctl7,
            o_EPSWITCH             = Open(),

            # Socket 0 (PC -> FPGA Data)
            i_SOCKET0_FIFO_RESET_N = self._socket0_fifo_reset_n,
            o_SOCKET0_FIFO_DATA    = self._socket0_fifo_data,
            i_SOCKET0_FIFO_Q       = Constant(0,32),
            i_SOCKET0_FIFO_WRUSEDW = self._socket0_fifo_usedw,
            i_SOCKET0_FIFO_RDUSEDW = Constant(0),
            o_SOCKET0_FIFO_WR      = self._socket0_fifo_wr,
            o_SOCKET0_FIFO_RD      = Open(),

            # Socket 1 (PC -> FPGA Control)
            i_SOCKET1_FIFO_RESET_N = ~ResetSignal("sys"),
            o_SOCKET1_FIFO_DATA    = self.source_ctrl_fifo.sink.data,
            i_SOCKET1_FIFO_Q       = Constant(0,32),
            i_SOCKET1_FIFO_WRUSEDW = self.source_ctrl_fifo.level,
            i_SOCKET1_FIFO_RDUSEDW = Constant(0),
            o_SOCKET1_FIFO_WR      = self.source_ctrl_fifo.sink.valid,
            o_SOCKET1_FIFO_RD      = Open(),

            # Socket 2 (FPGA -> PC Data)
            o_SOCKET2_FIFO_DATA    = Open(),
            i_SOCKET2_FIFO_Q       = self.sink_data_fifo.source.data,
            i_SOCKET2_FIFO_WRUSEDW = Constant(0),
            i_SOCKET2_FIFO_RDUSEDW = self.sink_data_fifo.level,
            o_SOCKET2_FIFO_WR      = Open(),
            o_SOCKET2_FIFO_RD      = self.sink_data_fifo.source.ready,

            # Socket 3 (FPGA -> PC Control)
            o_SOCKET3_FIFO_DATA    = Open(),
            i_SOCKET3_FIFO_Q       = self.sink_ctrl_fifo.source.data,
            i_SOCKET3_FIFO_WRUSEDW = Constant(0),
            i_SOCKET3_FIFO_RDUSEDW = self.sink_ctrl_fifo.level,
            o_SOCKET3_FIFO_WR      = Open(),
            o_SOCKET3_FIFO_RD      = self.sink_ctrl_fifo.source.ready,

            o_GPIF_BUSY            = self._GPIF_busy,
        )

        self.comb += [
            pads.ctl12.eq(self._faddr[0]),
            pads.ctl11.eq(self._faddr[1]),
            self.busy_out.eq(self._GPIF_busy | pads.ctl8)
        ]

        if with_source_1:
            # Packet Payload Extract Instance ----------------------------------------------------------
            self.pct_payload_extrct = VHDLInstance(platform, "pct_payload_extrct",
                files = ["gateware/LimeDFB/FX3/src/pct_payload_extrct.vhd"],

                # Parameters
                p_g_DATA_W      = 32,
                p_g_HEADER_SIZE = 16,
                p_g_PCT_SIZE    = 4096,

                # Ports
                i_CLK               = ClockSignal("sys"),
                i_RESET_N           = ~ResetSignal("sys"),
                i_PCT_DATA          = self._payload_extract_sink_data,
                i_PCT_WR            = self._payload_extract_sink_valid,
                o_PCT_PAYLOAD_DATA  = self._payload_extract_source_data,
                o_PCT_PAYLOAD_VALID = self._payload_extract_source_valid,
                o_PCT_PAYLOAD_DEST  = Open(),
            )
