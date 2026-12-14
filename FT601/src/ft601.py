#
# This file is part of LimeSDR_GW.
#
# Copyright (c) 2024-2025 Lime Microsystems.
#
# SPDX-License-Identifier: Apache-2.0

import os
from shutil import which, copyfile
import subprocess

from migen               import *
from migen.genlib        import fifo
from migen.genlib.cdc    import MultiReg
from migen.fhdl.specials import Tristate

from litex.build import tools

from litex.build.vhd2v_converter import VHD2VConverter

from litex.gen import *

from litex.soc.interconnect.axi.axi_stream import AXIStreamInterface
from litex.soc.interconnect                import stream
from litex.soc.interconnect.csr            import *

from gateware.common import add_vhd2v_converter

from gateware.LimeDFB.general.busy_delay import BusyDelay

# Utils --------------------------------------------------------------------------------------------

def FIFORD_SIZE(wr_width, rd_width, wr_size):
    if wr_width > rd_width:
        return int(wr_size+(wr_width/rd_width)/2)
    elif wr_width < rd_width:
        return int(wr_size-(rd_width/wr_width)/2)
    else:
        return wr_size;

# FT601 --------------------------------------------------------------------------------------------

class FT601(LiteXModule):
    def __init__(self, platform, pads=None, use_ghdl=False,
        FT_data_width      = 32,
        FT_be_width        = 4,
        EP02_rdusedw_width = 11,
        EP02_rwidth        = 8,
        EP82_wrusedw_width = 11,
        EP82_wwidth        = 8,
        EP82_wsize         = 64,   # packet size in bytes, has to be multiple of 4 bytes
        EP03_rdusedw_width = 11,
        EP03_rwidth        = 32,
        EP83_wrusedw_width = 12,
        EP83_wwidth        = 64,
        EP83_wsize         = 2048, # packet size in bytes, has to be multiple of 4 bytes
        EP03_fifo_depth    = 1024, # Stream PC->FPGA FIFO depth (FT_data_width words).
        EP03_max_burst     = 1024, # Max words one FT601 read can deliver (host stream pipe size / 4).
        EP83_fifo_depth    = 1024, # Stream FPGA->PC FIFO depth (EP83_wwidth words).
        m_clk_domain       = "lms_tx",
        s_clk_domain       = "lms_rx",
        ft_reset_n         = None, # FT601 RESET_N source. None: ~ResetSignal("ft601") (legacy).
        ):

        assert pads is not None

        self.platform       = platform

        self.sink           = AXIStreamInterface(EP83_wwidth, clock_domain=s_clk_domain)
        self.source         = AXIStreamInterface(EP03_rwidth, clock_domain=m_clk_domain)

        self.stream_fifo_fpga_pc_reset_n = Signal()
        self.stream_fifo_pc_fpga_reset_n = Signal()

        self.wr_active       = Signal()
        self.rd_active       = Signal()

        # Write FIFO.
        self._fifo_wdata = CSRStorage(EP82_wwidth, description="FIFO Write Register.")

        # Read FIFO.
        self._fifo_rdata = CSRStatus(EP02_rwidth, description="FIFO Read Register.")

        # Read/Write FIFO Status.
        self._fifo_status  = CSRStatus(description="FIFO Status Register.", fields=[
            CSRField("is_rdempty", size=1, offset=0, description="Read FIFO is empty."),
            CSRField("is_wrfull",  size=1, offset=1, description="Write FIFO is full."),
            CSRField("ep03_overflow", size=1, offset=2, description="Stream PC->FPGA (EP03) FIFO overflowed since the stream was enabled (sticky; data was lost)."),
        ])

        # FIFO Control.
        self._fifo_control = CSRStorage(description="FIFO Control Register.", fields=[
            CSRField("reset", size=1, offset=0, description="Reset Control (Active High).", values=[
                ("``0b0``", "Normal Mode."),
                ("``0b1``", "Reset Mode."),
            ]),
        ])

        # # #

        # Signals.
        # --------

        # FT601
        data_o            = Signal(FT_data_width)
        data_i            = Signal(FT_data_width)
        data_oe           = Signal(3)
        be_o              = Signal(FT_be_width)
        be_i              = Signal(FT_be_width)
        be_oe             = Signal()

        # EP82 fifo signals
        EP82_fifo_rdreq   = Signal()

        # EP03 fifo signals
        #EP03_empty        = Signal()
        #EP03_wr           = Signal()
        #EP03_wdata        = Signal(FT_data_width)
        EP03_rdy          = Signal()
        #EP03_wr_cnt       = Signal(16)
        #EP03_fifo_wusedw  = Signal(11)

        # EP83 fifo signals
        EP83_FIFO_data_reg = Signal(32)
        self.EP83_FIFO_data_reg = EP83_FIFO_data_reg
        EP83_fifo_rdusedw = Signal(FIFORD_SIZE(EP83_wwidth, FT_data_width, EP83_wrusedw_width))
        self.EP83_fifo_rdusedw = EP83_fifo_rdusedw

        ep03_rst_n_ft601 = Signal()
        self.specials += MultiReg(self.stream_fifo_pc_fpga_reset_n, ep03_rst_n_ft601, odomain="ft601")
        if m_clk_domain == "ft601":
            ep03_rst_n_m = ep03_rst_n_ft601
        else:
            ep03_rst_n_m = Signal()
            self.specials += MultiReg(self.stream_fifo_pc_fpga_reset_n, ep03_rst_n_m, odomain=m_clk_domain)

        ep83_rst_n_ft601 = Signal()
        self.specials += MultiReg(self.stream_fifo_fpga_pc_reset_n, ep83_rst_n_ft601, odomain="ft601")
        if s_clk_domain == "ft601":
            ep83_rst_n_s = ep83_rst_n_ft601
        else:
            ep83_rst_n_s = Signal()
            self.specials += MultiReg(self.stream_fifo_fpga_pc_reset_n, ep83_rst_n_s, odomain=s_clk_domain)

        # arbiter signals
        arb_en            = Signal()
        arb_rd_wr         = Signal()
        arb_nth_ch        = Signal(4)

        # fsm signals
        fsm_rdy           = Signal()
        fsm_rd_data_valid = Signal()
        fsm_rd_data       = Signal(FT_data_width)
        fsm_wr_data_req   = Signal()
        fsm_wr_data       = Signal(FT_data_width)

        # FTDI endpoint fifos.
        # --------------------

        # Control PC->FPGA FIFO.
        EP02_fifo      = fifo.AsyncFIFO(EP02_rwidth, depth=256)
        self.EP02_fifo = ClockDomainsRenamer({"write":"ft601", "read":"sys"})(EP02_fifo)

        # Control FPGA->PC FIFO.
        EP82_async_fifo      = fifo.AsyncFIFO(EP82_wwidth, depth=2)
        self.EP82_async_fifo = ClockDomainsRenamer({"write":"sys", "read":"ft601"})(EP82_async_fifo)
        self.EP82_fifo       = ResetInserter()(ClockDomainsRenamer("ft601")(fifo.SyncFIFO(EP82_wwidth, depth=256)))

        # Stream PC->FPGA
        self.EP03_fifo_status = BusyDelay(platform, "ft601",
            clock_period = 10,  #  input clock period in ns
            delay_time   = 100, #  delay time in ms
        )

        self.EP03_sink   = stream.Endpoint([("data", FT_data_width)])
        self.EP03_fifo   = ResetInserter()(ClockDomainsRenamer("ft601")(stream.SyncFIFO([("data", FT_data_width)], EP03_fifo_depth, True)))
        self.EP03_conv   = ResetInserter()(ClockDomainsRenamer("ft601")(stream.Converter(FT_data_width, EP03_rwidth)))
        self.EP03_cdc    = stream.ClockDomainCrossing([("data", EP03_rwidth)],
            cd_from         = "ft601",
            cd_to           = m_clk_domain,
            with_common_rst = True,
        )
        self.EP03_pipeline  = stream.Pipeline(
            self.EP03_sink,
            self.EP03_fifo,
            self.EP03_conv,
            self.EP03_cdc,
        )

        self.comb += [
            self.source.data.eq(          self.EP03_cdc.source.data),
            self.source.valid.eq(         self.EP03_cdc.source.valid),
            self.EP03_cdc.source.ready.eq(self.source.ready),
            If(~ep03_rst_n_m,
               self.source.valid.eq(         0),
               self.EP03_cdc.source.ready.eq(1),
            ),
        ]

        self.comb += [
            # Reset.
            self.EP03_conv.reset.eq(~ep03_rst_n_ft601),
            self.EP03_fifo.reset.eq(~ep03_rst_n_ft601),

            self.EP03_sink.valid.eq(self.EP03_fifo_status.busy_in),
            #EP03_fifo_wusedw.eq(    self.EP03_fifo.level),
        ]

        # Stream FPGA->PC.
        # ----------------
        self.EP83_fifo_status = BusyDelay(platform, "ft601",
            clock_period = 10,  #  input clock period in ns
            delay_time   = 100, #  delay time in ms
        )

        self.EP83_sink = stream.Endpoint([("data", EP83_wwidth)])
        self.EP83_cdc  = stream.ClockDomainCrossing([("data", EP83_wwidth)],
            cd_from         = s_clk_domain,
            cd_to           = "ft601",
            with_common_rst = True,
            depth           = 16,
        )
        self.EP83_fifo = ResetInserter()(ClockDomainsRenamer("ft601")(stream.SyncFIFO([("data", EP83_wwidth)], EP83_fifo_depth, True)))
        self.EP83_conv = ResetInserter()(ClockDomainsRenamer("ft601")(stream.Converter(EP83_wwidth, FT_data_width)))
        self.EP83_pipeline  = stream.Pipeline(
            self.EP83_fifo,
            self.EP83_conv,
        )
        self.comb += self.sink.connect(self.EP83_sink, omit=["keep", "id", "dest", "user"])

        # FTDI arbiter
        # ------------
        self.ft601_arbiter = Instance("FT601_arb",
            # Parameters
            p_FT_data_width     = FT_data_width,
            p_EP82_fifo_rwidth  = FIFORD_SIZE(EP82_wwidth, FT_data_width, EP82_wrusedw_width),
            p_EP82_wsize        = EP82_wsize,
            p_EP83_fifo_rwidth  = FIFORD_SIZE(EP83_wwidth, FT_data_width, EP83_wrusedw_width),
            p_EP83_wsize        = EP83_wsize,

            # Clk/Rst.
            i_clk               = ClockSignal("ft601"),
            i_reset_n           = ~ResetSignal("ft601"),
            i_enable            = Constant(1, 1),

            # Control EP PC->FPGA.
            o_EP02_fifo_data    = self.EP02_fifo.din,
            o_EP02_fifo_wr      = self.EP02_fifo.we,
            i_EP02_fifo_wrempty = ~self.EP02_fifo.readable,

            # Control EP FPGA->PC.
            i_EP82_fifo_data    = self.EP82_fifo.dout,
            o_EP82_fifo_rd      = EP82_fifo_rdreq,
            i_EP82_fifo_rdusedw = self.EP82_fifo.level,

            # Stream EP PC->FPGA.
            o_EP03_fifo_data    = self.EP03_sink.data,
            o_EP03_fifo_wr      = self.EP03_fifo_status.busy_in,
            i_EP03_fifo_wrempty = EP03_rdy,

            # Stream EP FPGA->PC.
            i_EP83_fifo_data    = EP83_FIFO_data_reg,
            o_EP83_fifo_rd      = self.EP83_fifo_status.busy_in,
            i_EP83_fifo_rdusedw = EP83_fifo_rdusedw,

            o_fsm_epgo          = arb_en,
            o_fsm_rdwr          = arb_rd_wr,
            o_fsm_ch            = arb_nth_ch,
            i_fsm_rdy           = fsm_rdy,
            i_fsm_rddata_valid  = fsm_rd_data_valid,
            i_fsm_rddata        = fsm_rd_data,
            i_fsm_wrdata_req    = fsm_wr_data_req,
            o_fsm_wrdata        = fsm_wr_data,
            i_ep_status         = data_i[8:16],
        )

        # FTDI fsm
        # --------
        self.ft601 = Instance("FT601",
            # Parameters
            p_FT_data_width = FT_data_width,
            p_FT_be_width   = FT_be_width,
            p_EP82_wsize    = EP82_wsize,
            p_EP83_wsize    = EP83_wsize,

            # Clk/Rst.
            i_clk           = ClockSignal("ft601"),
            i_reset_n       = ~ResetSignal("ft601"),

            i_trnsf_en      = arb_en,
            o_ready         = fsm_rdy,
            i_rd_wr         = arb_rd_wr,
            i_ch_n          = arb_nth_ch,

            # FSM.
            o_RD_data_valid = fsm_rd_data_valid,
            o_RD_data       = fsm_rd_data,
            o_WR_data_req   = fsm_wr_data_req,
            i_WR_data       = fsm_wr_data,

            # Physical device.
            o_wr_n          = pads.WRn,
            i_rxf_n         = pads.RXFn,
            o_data_o        = data_o,
            i_data_i        = data_i,
            o_data_oe       = data_oe,
            o_be_o          = be_o,
            i_be_i          = be_i,
            o_be_oe         = be_oe,
            i_txe_n         = pads.TXEn,
        )

        self.specials += Tristate(pads.BE, o=be_o, oe=be_oe, i=be_i)
        for i in range(8):
            self.specials += [
                Tristate(pads.D[i], o=data_o[i], oe=data_oe[0], i=data_i[i]),
                Tristate(pads.D[8+i], o=data_o[8+i], oe=data_oe[1], i=data_i[8+i]), # data + FIFO status
            ]
        if FT_data_width == 32:
            for i in range(16):
                self.specials += Tristate(pads.D[16+i], o=data_o[16+i], oe=data_oe[2], i=data_i[16+i])

        # Logic.
        # ------
        self.comb += [
            # EP02 EP.
            # --------
            self.EP02_fifo.re.eq(                  self._fifo_rdata.we),
            self._fifo_rdata.status.eq(            self.EP02_fifo.dout),
            self._fifo_status.fields.is_rdempty.eq(~self.EP02_fifo.readable),

            # EP82 EP.
            # --------
            # Reset
            self.EP82_fifo.reset.eq(              self._fifo_control.fields.reset),
            # Control -> AsyncFIFO
            self.EP82_async_fifo.din.eq(          self._fifo_wdata.storage),
            self.EP82_async_fifo.we.eq(           self._fifo_wdata.re),
            self._fifo_status.fields.is_wrfull.eq(~self.EP82_async_fifo.writable),

            # AsyncFIFO -> SyncFIFO
            self.EP82_fifo.din.eq(         self.EP82_async_fifo.dout),
            self.EP82_fifo.we.eq(          self.EP82_async_fifo.readable),
            self.EP82_async_fifo.re.eq(    self.EP82_fifo.writable),

            # EP83 Fifo.
            # ----------
            # Reset
            self.EP83_fifo.reset.eq(~ep83_rst_n_ft601),
            self.EP83_conv.reset.eq(~ep83_rst_n_ft601),
            # Fifo Interface -> stream.Endpoint
            EP83_fifo_rdusedw.eq(Mux(ep83_rst_n_ft601, Cat(0, self.EP83_fifo.level), 0)),
            # force flush when stream disable
            self.EP83_sink.connect(self.EP83_cdc.sink),
            self.EP83_cdc.source.connect(self.EP83_fifo.sink),
            If(~ep83_rst_n_s,
                self.EP83_sink.ready.eq(     0),
                self.EP83_cdc.sink.valid.eq( 0),
            ),
            If(~ep83_rst_n_ft601,
                self.EP83_cdc.source.ready.eq(1),
                self.EP83_fifo.sink.valid.eq( 0),
            ),

            self.wr_active.eq(self.EP83_fifo_status.busy_out),
            self.rd_active.eq(self.EP03_fifo_status.busy_out),
        ]
        if hasattr(pads, "RESETn"):
            # The ft601 clock domain runs on FT_CLK, which the FT601 outputs. Driving RESET_N from
            # that domain's reset can deadlock: while the FT601 is held in reset it may not output
            # FT_CLK, so the reset synchroniser never releases (seen on the Mini V2 after a JTAG SRAM
            # load). Boards can pass ft_reset_n from a free-running clock domain instead.
            if ft_reset_n is None:
                ft_reset_n = ~ResetSignal("ft601")
            self.comb += pads.RESETn.eq(ft_reset_n)
        if hasattr(pads, "WAKEUPn"):
            self.comb += pads.WAKEUPn.eq(Constant(1, 1))

        self.sync.ft601 += [
            # FIXME: policy with lattice (and maybe altera) is to pop data before reading
            # (SyncFIFOBuffered not working too).
            # EP82 Fifo.
            # ----------
            self.EP82_fifo.re.eq(EP82_fifo_rdreq),

            # EP83 Fifo.
            # ----------
            #self.EP83_conv.source.ready.eq(self.EP83_fifo_status.busy_in),
            If(~ep83_rst_n_ft601,
                EP83_FIFO_data_reg.eq(0),
            ).Elif((self.EP83_conv.source.valid == 0b1) & (self.EP83_conv.source.ready == 0b1),
                EP83_FIFO_data_reg.eq(self.EP83_conv.source.data),
            ),
        ]

        # EP03 read gating. The FIFO has no flow control towards the FT601 (EP03_sink.ready is
        # ignored), so a read may only start when one full FT601 burst fits.
        # - Legacy (depth == max burst): wait until the FIFO and the output are completely empty,
        #   so the next USB read cannot overlap the drain of the previous one.
        # - Free-space gating (depth > max burst): start the next read as soon as a full burst
        #   fits; the drain into the TX path overlaps the USB read. The margin covers the
        #   registered level/rdy pipeline and the in-flight FT601 read data latency.
        assert EP03_fifo_depth >= EP03_max_burst
        if EP03_fifo_depth > EP03_max_burst:
            EP03_rdy_margin = 16
            assert EP03_fifo_depth >= EP03_max_burst + EP03_rdy_margin
            self.sync.ft601 += EP03_rdy.eq(
                self.EP03_fifo.level <= (EP03_fifo_depth - EP03_max_burst - EP03_rdy_margin))
        else:
            self.sync.ft601 += [
                If((~self.source.valid == 0b0) | (self.EP03_fifo.level > 0),
                    EP03_rdy.eq(0),
                ).Else(
                    EP03_rdy.eq(1),
                )
            ]

        # EP03 overflow detector: the FT601 read burst is not flow controlled, so a write into a
        # full FIFO loses data. Sticky until the stream is restarted.
        ep03_overflow = Signal()
        self.sync.ft601 += [
            If(~ep03_rst_n_ft601,
                ep03_overflow.eq(0),
            ).Elif(self.EP03_sink.valid & ~self.EP03_sink.ready,
                ep03_overflow.eq(1),
            )
        ]
        self.specials += MultiReg(ep03_overflow, self._fifo_status.fields.ep03_overflow)

        self.comb += self.EP83_conv.source.ready.eq(self.EP83_fifo_status.busy_in)

        self.ft601_arbiter_conv = add_vhd2v_converter(self.platform,
            instance = self.ft601_arbiter,
            files    = ["gateware/LimeDFB/FT601/src/FT601_arb.vhd"],
        )
        self._fragment.specials.remove(self.ft601_arbiter)

        self.ft601_conv = add_vhd2v_converter(self.platform,
            instance = self.ft601,
            files    = ["gateware/LimeDFB/FT601/src/FT601.vhd"],
        )
        self._fragment.specials.remove(self.ft601)
