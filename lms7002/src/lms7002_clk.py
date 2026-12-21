#
# This file is part of LimeSDR_GW.
#
# Copyright (c) 2024-2025 Lime Microsystems.
#
# SPDX-License-Identifier: Apache-2.0
import warnings

from gateware.common import add_vhd2v_converter
from litex.soc.interconnect.csr import CSRField, CSRStatus, CSRStorage
from migen import *

from litex.gen import *

from litex.build.io import DDROutput
from migen.genlib.cdc import MultiReg, BusSynchronizer

from gateware.LimeDFB.lms7002.src.lms7002_ddin import LATTICE_DELAYF_DEL_VALUE


# LMS7002 CLK --------------------------------------------------------------------------------------

def LMS7002CLK(platform, vendor, family, pads=None, unified_csr=False, **kwargs):
    if vendor == "lattice":
        return LMS7002CLK_Lattice(platform, pads, unified_csr=unified_csr, **kwargs)
    elif vendor == "altera":
        return LMS7002CLK_Altera(platform, family, pads, unified_csr=unified_csr, **kwargs)
    elif vendor == "xilinx":
        return LMS7002CLK_Xilinx(platform, pads, unified_csr=unified_csr, **kwargs)
    else:
        raise ValueError(f"Unsupported vendor: {vendor}")

class LMS7002CLKBase(LiteXModule):
    def __init__(self, platform, pads=None, **kwargs):
        self.platform = platform
        # Configuration
        self.sel            = Signal() # 0 - fclk1 control, 1 - fclk2 control
        self.cflag          = Signal()
        self.direction      = Signal()
        self.loadn          = Signal(reset=1)
        self.move           = Signal()

        self.rx_clk         = Signal()
        self.tx_clk         = Signal()

        self.smpl_cmp_en    = Signal()
        self.smpl_cmp_done  = Signal()
        self.smpl_cmp_error = Signal()
        self.smpl_cmp_cnt   = Signal(16)

        # Altera only
        self.clk_ena        = Signal(4)
        self.drct_clk_en    = Signal(4)
        self.pll_locked     = Signal()



class DelayfTapTracker(LiteXModule):
    """Tap of a DELAYF chain moved by delayf_ctrl (lms_rx domain) and the result of its last
    automatic search, for the LMS64C PLLCFG_EXT phase readback. The DELAYF has no tap readback:
    LOADN reloads DEL_VALUE and each MOVE pulse moves one tap, up (DIRECTION 0, saturating at
    127) or down (DIRECTION 1, saturating at 0). Readback words, in the pll_phase_track layout:
      status  : (0) tap valid (always 1), (1) the current tap was set by an automatic search,
                (3:2) result (0 = success, 1 = search failed), (4) window valid, (15:8) update
                count, incremented on every event that sets or clears (4:1)
      tap     : current tap, 0..127
      win_min : first passing tap of the window found by that search, 0 when not valid
      win_max : last passing tap of that window, 0 when not valid
    Flags are set when a search of this chain (start rising in automatic mode while sel_match)
    reports done, and cleared when start is released before done (as after a host timeout).
    win_min / win_max inputs: delay_ctrl_fsm window, in taps.
    """
    def __init__(self, del_value, loadn, move, direction, start, mode, sel_match, done, error, win_min, win_max):
        self.status  = Signal(16)
        self.tap     = Signal(7)
        self.win_min = Signal(7)
        self.win_max = Signal(7)

        # # #

        tap         = Signal(7, reset=del_value)
        move_d      = Signal()
        start_d     = Signal()
        done_d      = Signal()
        cfg_active  = Signal()
        flag_auto   = Signal()
        flag_failed = Signal()
        flag_window = Signal()
        update_cnt  = Signal(8)
        wmin        = Signal(7)
        wmax        = Signal(7)

        self.sync.lms_rx += [
            move_d.eq(move),
            start_d.eq(start),
            done_d.eq(done),
            If(~loadn,
                tap.eq(del_value),
            ).Elif(move & ~move_d,
                If(direction,
                    If(tap != 0,
                        tap.eq(tap - 1),
                    ),
                ).Elif(tap != 127,
                    tap.eq(tap + 1),
                ),
            ),
            # delay_ctrl_fsm only acts on a start in automatic mode.
            If(start & ~start_d & mode & sel_match,
                cfg_active.eq(1),
            ),
            If(cfg_active,
                If(done & ~done_d,
                    # done / error rise in the same cycle as the window outputs update.
                    cfg_active.eq(0),
                    flag_auto.eq(1),
                    flag_failed.eq(error),
                    flag_window.eq(~error),
                    If(~error,
                        wmin.eq(win_min),
                        wmax.eq(win_max),
                    ),
                    update_cnt.eq(update_cnt + 1),
                ).Elif(~start,
                    # Released before done: the tap may have moved, the flags no longer apply.
                    cfg_active.eq(0),
                    flag_auto.eq(0),
                    flag_failed.eq(0),
                    flag_window.eq(0),
                    update_cnt.eq(update_cnt + 1),
                ),
            ),
        ]
        self.comb += [
            self.status.eq(Cat(Constant(1, 1), flag_auto, flag_failed, Constant(0, 1),
                flag_window, Constant(0, 3), update_cnt)),
            self.tap.eq(tap),
            If(flag_window,
                self.win_min.eq(wmin),
                self.win_max.eq(wmax),
            ),
        ]


class LMS7002CLK_Lattice(LMS7002CLKBase):
    def __init__(self, platform, pads=None,
                 unified_csr=False, **kwargs):
        super().__init__(platform, pads, **kwargs)

        from gateware.lms7002_clk import ClkCfgRegs
        # Clocking control registers
        self.CLK_CTRL = ClkCfgRegs(use_status_regs=True, unified_csr=unified_csr)

        inst1_q = Signal()
        inst2_q = Signal()

        inst3_loadn      = Signal()
        inst3_move       = Signal()
        inst3_direction  = Signal()
        inst3_cflag      = Signal()

        inst4_loadn      = Signal()
        inst4_move       = Signal()
        inst4_direction  = Signal()
        inst4_cflag      = Signal()

        self.delay_ctrl_sel   = Signal(2)
        self.delay_ctrl_done  = Signal()
        self.delay_ctrl_error = Signal()
        self.delay_ctrl_win_min = Signal(8)
        self.delay_ctrl_win_max = Signal(8)
        self.inst1_delayf_loadn  = Signal()
        self.inst1_delayf_move   = Signal()
        self.inst1_delayf_direction = Signal()
        self.delay_ctrl_def      = Signal(8)

        # Default (LOADN) taps: FCLK1 DELAYF here, RX data input DELAYFs in lms7002_ddin. The delay
        # control starts every automatic search with a delay reset and steps down from them to tap 0.
        fclk1_del_value = 40

        phcfg_start_sync = Signal()
        phcfg_updn_sync  = Signal()
        phcfg_mode_sync  = Signal()
        cnt_ind_sync     = Signal(len(self.CLK_CTRL.CNT_IND.storage))

        self.delay_ctrl_top = Instance("delay_ctrl_top",
            # Clk/Reset.
            i_clk              = ClockSignal("lms_rx"),
            i_reset_n          = ~ResetSignal("lms_rx"),

            #
            i_delay_en         = phcfg_start_sync,
            i_delay_sel        = self.delay_ctrl_sel,
            i_delay_dir        = phcfg_updn_sync,
            i_delay_mode       = phcfg_mode_sync,
            i_delay_def        = self.delay_ctrl_def,
            o_delay_done       = self.delay_ctrl_done,
            o_delay_error      = self.delay_ctrl_error,
            o_win_min          = self.delay_ctrl_win_min,
            o_win_max          = self.delay_ctrl_win_max,

            # signals from sample compare module (required for automatic phase searching)
            o_smpl_cmp_en      = self.smpl_cmp_en,
            i_smpl_cmp_done    = self.smpl_cmp_done,
            i_smpl_cmp_error   = self.smpl_cmp_error,
            o_smpl_cmp_cnt     = Open(), # Port actually unused inside vhdl module

            o_delayf_loadn     = self.inst1_delayf_loadn,
            o_delayf_move      = self.inst1_delayf_move,
            o_delayf_direction = self.inst1_delayf_direction,
        )

        # Host sets CNT_IND = clockIndex + 2: TX (clockIndex=1) -> 0b0011 -> FCLK1 (0),
        # RX (clockIndex=3) -> 0b0101 -> RX DIQ2 (3).
        self.comb += [
            If(cnt_ind_sync == 0b0011,
                self.delay_ctrl_sel.eq(0),
                self.delay_ctrl_def.eq(fclk1_del_value),
            ).Else(
                self.delay_ctrl_sel.eq(3),
                self.delay_ctrl_def.eq(LATTICE_DELAYF_DEL_VALUE),
            ),
            self.CLK_CTRL.PLLCFG_DONE.status.eq(1),
            self.CLK_CTRL.PLLCFG_BUSY.status.eq(0),
        ]

        self.sync.lms_rx += [
            If(self.delay_ctrl_sel == 0b00,
                self.loadn.eq    (self.inst1_delayf_loadn),
                self.move.eq     (self.inst1_delayf_move),
                self.direction.eq(self.inst1_delayf_direction),
            ).Else(
                self.loadn.eq    (1),
                self.move.eq     (0),
                self.direction.eq(0),
            ),
        ]

        self.specials += [
            # 3-stage sync on PHCFG_START so CNT_IND/UPDN/MODE settle in lms_rx first.
            MultiReg(self.CLK_CTRL.PHCFG_START.storage, phcfg_start_sync, odomain="lms_rx", n=3),
            MultiReg(self.CLK_CTRL.PHCFG_UPDN.storage,  phcfg_updn_sync,  odomain="lms_rx"),
            MultiReg(self.CLK_CTRL.PHCFG_MODE.storage,  phcfg_mode_sync,  odomain="lms_rx"),
            MultiReg(self.CLK_CTRL.CNT_IND.storage,     cnt_ind_sync,     odomain="lms_rx"),
            MultiReg(self.CLK_CTRL.Auto_PHcfg_smpls.storage, self.smpl_cmp_cnt, odomain="lms_rx"),
            MultiReg(self.delay_ctrl_done, self.CLK_CTRL.PHCFG_DONE.status, odomain="sys"),
            MultiReg(self.delay_ctrl_error, self.CLK_CTRL.PHCFG_ERR.status, odomain="sys"),
        ]

        # Control logic.
        # --------------
        self.comb += [
            If(self.sel,
                inst3_loadn.eq(1),
                inst3_move.eq( 0),
                inst4_loadn.eq(self.loadn),
                inst4_move.eq( self.move),
                self.cflag.eq( inst4_cflag),
            ).Else(
                inst3_loadn.eq(self.loadn),
                inst3_move.eq( self.move),
                inst4_loadn.eq(1),
                inst4_move.eq( 0),
                self.cflag.eq( inst3_cflag),
            ),
            inst3_direction.eq(self.direction),
            inst4_direction.eq(self.direction),
        ]

        c0_global         = Signal()
        c2_global         = Signal()

        self.specials += [
            # Forwarded clock fclk1.
            # ----------------------
            DDROutput(
                clk = c0_global,
                i1  = 0,
                i2  = 1,
                o   = inst1_q
            ),

            # Forwarded clock fclk2.
            # ----------------------
            DDROutput(
                clk = c2_global,
                i1  = 0,
                i2  = 1,
                o   = inst2_q
            )
        ]
        self.comb += [
            self.tx_clk.eq(pads.MCLK1),
            self.rx_clk.eq(pads.MCLK2),
            c0_global.eq(pads.MCLK1),
            c2_global.eq(pads.MCLK2),
        ]

        self.specials += [
            Instance("DELAYF",
                p_DEL_VALUE = fclk1_del_value,
                p_DEL_MODE  = "USER_DEFINED",
                i_A         = inst1_q,
                i_LOADN     = inst3_loadn,
                i_MOVE      = inst3_move,
                i_DIRECTION = inst3_direction,
                o_Z         = pads.FCLK1,
                o_CFLAG     = inst3_cflag,
            ),
            Instance("DELAYF",
                p_DEL_VALUE = 1,
                p_DEL_MODE  = "USER_DEFINED",
                i_A         = inst2_q,
                i_LOADN     = inst4_loadn,
                i_MOVE      = inst4_move,
                i_DIRECTION = inst4_direction,
                o_Z         = pads.FCLK2,
                o_CFLAG     = inst4_cflag,
            ),
        ]

        # Delay tap readback (LMS64C PLLCFG_EXT 0x0240..0x024C, phase readback layout) ----------
        # TX (CNT_IND C1, delay_ctrl_sel 0): FCLK1 DELAYF. RX (any other CNT_IND, delay_ctrl_sel 3):
        # the RX data input DELAYFs of lms7002_ddin, moved together (lms7002_top routes the same
        # LOADN/MOVE/DIRECTION to them). FCLK2 is not moved.
        rx_sel   = Signal()
        rx_loadn = Signal()
        rx_move  = Signal()
        self.comb += [
            rx_sel.eq(self.delay_ctrl_sel == 0b11),
            rx_loadn.eq(~rx_sel | self.inst1_delayf_loadn),
            rx_move.eq(rx_sel & self.inst1_delayf_move),
        ]
        trackers = {
            "tx": DelayfTapTracker(fclk1_del_value, inst3_loadn, inst3_move, inst3_direction,
                start=phcfg_start_sync, mode=phcfg_mode_sync, sel_match=(self.delay_ctrl_sel == 0b00),
                done=self.delay_ctrl_done, error=self.delay_ctrl_error,
                win_min=self.delay_ctrl_win_min, win_max=self.delay_ctrl_win_max),
            "rx": DelayfTapTracker(LATTICE_DELAYF_DEL_VALUE, rx_loadn, rx_move, self.inst1_delayf_direction,
                start=phcfg_start_sync, mode=phcfg_mode_sync, sel_match=rx_sel,
                done=self.delay_ctrl_done, error=self.delay_ctrl_error,
                win_min=self.delay_ctrl_win_min, win_max=self.delay_ctrl_win_max),
        }
        self.tap_tracker_tx = trackers["tx"]
        self.tap_tracker_rx = trackers["rx"]

        tap_descs = {
            "tx": f"FCLK1 DELAYF tap, 0..127 ({fclk1_del_value} after a delay reset)",
            "rx": f"RX data input (DIQ2, ENABLE_IQSEL2) DELAYF tap, 0..127 ({LATTICE_DELAYF_DEL_VALUE} after a delay reset)",
        }
        self.delay_tap = LiteXModule()
        for path in ("tx", "rx"):
            trk = trackers[path]
            # The words change only while a search runs: one coherent snapshot into sys. The
            # lms_rx clock runs once the LMS7002M drives MCLK2 (after its configuration): until
            # the first snapshot arrives, every word reads 0 in sys.
            words = Cat(trk.status, trk.tap, trk.win_min, trk.win_max)
            sync  = BusSynchronizer(len(words), "lms_rx", "sys")
            setattr(self, f"delay_tap_sync_{path}", sync)
            self.comb += sync.i.eq(words)
            status, tap, win_min, win_max = sync.o[0:16], sync.o[16:23], sync.o[23:30], sync.o[30:37]

            fields = [
                CSRField("tap_valid",    offset=0, size=1, description="1: the tap is known. 0 (and every word 0) until the LMS7002M RX clock runs, after its configuration."),
                CSRField("auto_mode",    offset=1, size=1, description="1 when the current tap was set by an automatic search."),
                CSRField("result",       offset=2, size=2, description="Result of that search (0 = success, 1 = search failed)."),
                CSRField("window_valid", offset=4, size=1, description="1 when win_min and win_max hold the window found by that search."),
                CSRField("update_count", offset=8, size=8, description="Incremented on every event that sets or clears bits 4:1."),
            ]
            csrs = [
                ("status",  CSRStatus(16, fields=fields, name=f"{path}_status", description=f"{path.upper()} delay tap readback status: "
                    "[0] tap valid, [1] automatic search, [3:2] result (0 = success, 1 = search failed), [4] window valid, [15:8] update count.")),
                ("tap",     CSRStatus(16, name=f"{path}_tap",     description=f"{path.upper()} {tap_descs[path]}.")),
                ("win_min", CSRStatus(16, name=f"{path}_win_min", description=f"{path.upper()} first passing tap of the last automatic search window, 0 when not valid.")),
                ("win_max", CSRStatus(16, name=f"{path}_win_max", description=f"{path.upper()} last passing tap of the last automatic search window, 0 when not valid.")),
            ]
            for name, csr in csrs:
                setattr(self.delay_tap, f"{path}_{name}", csr)
            # A CSRStatus with fields drives its status from them: drive the fields.
            self.comb += [getattr(csrs[0][1].fields, f.name).eq(status[f.offset:f.offset + f.size]) for f in fields]
            self.comb += [
                csrs[1][1].status.eq(tap),
                csrs[2][1].status.eq(win_min),
                csrs[3][1].status.eq(win_max),
            ]

        # Delay Ctrl.
        if hasattr(self, "delay_ctrl_top"):
            delay_ctrl_top_files = [
                "gateware/LimeDFB/delayf_ctrl/delay_ctrl_fsm.vhd",
                "gateware/LimeDFB/delayf_ctrl/delay_ctrl_top.vhd",
                "gateware/LimeDFB/delayf_ctrl/delayf_ctrl.vhd",
            ]

            self.delay_ctrl_top_conv = add_vhd2v_converter(self.platform,
                instance = self.delay_ctrl_top,
                files    = delay_ctrl_top_files,
            )
            # Removed Instance to avoid multiple definition
            self._fragment.specials.remove(self.delay_ctrl_top)

class LMS7002CLK_Altera(LMS7002CLKBase):
    def __init__(self, platform, family, pads=None,
        unified_csr=False,
        **kwargs):
        super().__init__(platform, pads, **kwargs)

        from gateware.lms7002_clk import ClkCfgRegs
        # Clocking control registers
        self.CLK_CTRL = ClkCfgRegs(use_status_regs=True, unified_csr=unified_csr)

        self.comb += [
            self.drct_clk_en.eq(Cat(
                self.CLK_CTRL.DRCT_TXCLK_EN.storage,
                self.CLK_CTRL.DRCT_TXCLK_EN.storage,
                self.CLK_CTRL.DRCT_RXCLK_EN.storage,
                self.CLK_CTRL.DRCT_RXCLK_EN.storage
            ))
        ]

        if family == "max10":

            from gateware.max10_pll_top.max10_pll_top import MAX10PLLTop

            self.max10_pll = MAX10PLLTop(platform, pads,
                drct_c0_ndly = 1,
                drct_c1_ndly = 8,
                drct_c2_ndly = 1,
                drct_c3_ndly = 8,
            )
            # Control registers

            self.comb += [
                self.CLK_CTRL.PHCFG_ERR.status.eq   (self.max10_pll.phcfg_error),
                self.CLK_CTRL.PHCFG_DONE.status.eq  (self.max10_pll.phcfg_done),
                self.CLK_CTRL.PLLCFG_BUSY.status.eq (self.max10_pll.pllcfg_busy),
                self.CLK_CTRL.PLLCFG_DONE.status.eq (self.max10_pll.pllcfg_done),
                self.CLK_CTRL.PLL_LOCK.status.eq    (self.max10_pll.pll_lock),
                self.max10_pll.phcfg_tst.eq         (Constant(0)), # unused
                self.max10_pll.phcfg_mode.eq        (self.CLK_CTRL.PHCFG_MODE.storage),
                self.max10_pll.phcfg_updn.eq        (self.CLK_CTRL.PHCFG_UPDN.storage),
                self.max10_pll.cnt_ind.eq           (self.CLK_CTRL.CNT_IND.storage),
                self.max10_pll.pll_ind.eq           (self.CLK_CTRL.PLL_IND.storage),
                self.max10_pll.pllrst_start.eq      (self.CLK_CTRL.PLLRST_START.storage),
                self.max10_pll.phcfg_start.eq       (self.CLK_CTRL.PHCFG_START.storage),
                self.max10_pll.pllcfg_start.eq      (self.CLK_CTRL.PLLCFG_START.storage),
                self.max10_pll.cnt_phase.eq         (self.CLK_CTRL.CNT_PHASE.storage),
                self.max10_pll.chp_curr.eq          (Constant(1)), # unused
                self.max10_pll.pllcfg_vcodiv.eq     (self.CLK_CTRL.PLLCFG_VCODIV.storage),
                self.max10_pll.pllcfg_lf_res.eq     (Constant(0x1C)), # unused
                self.max10_pll.pllcfg_lf_cap.eq     (Constant(0)), # unused
                self.max10_pll.m_odddiv.eq          (self.CLK_CTRL.M_ODD_DIV.storage),
                self.max10_pll.m_byp.eq             (self.CLK_CTRL.M_Div_BYP.storage),
                self.max10_pll.n_odddiv.eq          (self.CLK_CTRL.N_ODD_DIV.storage),
                self.max10_pll.n_byp.eq             (self.CLK_CTRL.N_Div_BYP.storage),
                self.max10_pll.c0_byp.eq            (self.CLK_CTRL.C0_Div_BYP.storage),
                self.max10_pll.c0_odddiv.eq         (self.CLK_CTRL.C0_ODDDIV.storage),
                self.max10_pll.c1_byp.eq            (self.CLK_CTRL.C1_Div_BYP.storage),
                self.max10_pll.c1_odddiv.eq         (self.CLK_CTRL.C1_ODDDIV.storage),
                self.max10_pll.c2_byp.eq            (self.CLK_CTRL.C2_Div_BYP.storage),
                self.max10_pll.c2_odddiv.eq         (self.CLK_CTRL.C2_ODDDIV.storage),
                self.max10_pll.c3_byp.eq            (self.CLK_CTRL.C3_Div_BYP.storage),
                self.max10_pll.c3_odddiv.eq         (self.CLK_CTRL.C3_ODDDIV.storage),
                self.max10_pll.c4_byp.eq            (self.CLK_CTRL.C4_Div_BYP.storage),
                self.max10_pll.c4_odddiv.eq         (self.CLK_CTRL.C4_ODDDIV.storage),
                self.max10_pll.n_cnt.eq             (self.CLK_CTRL.N_CNT.storage),
                self.max10_pll.m_cnt.eq             (self.CLK_CTRL.M_CNT.storage),
                self.max10_pll.c0_cnt.eq            (self.CLK_CTRL.C0_Div_CNT.storage),
                self.max10_pll.c1_cnt.eq            (self.CLK_CTRL.C1_Div_CNT.storage),
                self.max10_pll.c2_cnt.eq            (self.CLK_CTRL.C2_Div_CNT.storage),
                self.max10_pll.c3_cnt.eq            (self.CLK_CTRL.C3_Div_CNT.storage),
                self.max10_pll.c4_cnt.eq            (self.CLK_CTRL.C4_Div_CNT.storage),
                self.max10_pll.auto_phcfg_smpls.eq  (self.CLK_CTRL.Auto_PHcfg_smpls.storage),
                self.max10_pll.auto_phcfg_step.eq   (self.CLK_CTRL.Auto_PHcfg_step.storage), # unused
            ]

            self.comb += [
                self.max10_pll.clk_ena.eq(       self.clk_ena),
                self.max10_pll.drct_clk_en.eq(   self.drct_clk_en),
                self.pll_locked.eq(              self.max10_pll.pll_locked),
                self.max10_pll.smpl_cmp_done.eq( self.smpl_cmp_done),
                self.max10_pll.smpl_cmp_error.eq(self.smpl_cmp_error),
                self.smpl_cmp_cnt.eq(            self.max10_pll.smpl_cmp_cnt),
                self.tx_clk.eq(                  self.max10_pll.tx_clk),
                self.rx_clk.eq(                  self.max10_pll.rx_clk),
                pads.FCLK1.eq(self.max10_pll.c0_global),
                pads.FCLK2.eq(self.max10_pll.c2_global),
            ]

            # Phase readback: one PLL, pll_phase_track on C1 (TX) and C3 (RX), in the scan
            # clock, which is sys.
            self.add_pll_phase_csrs(
                tx_rb = self.max10_pll.txpll_ps_rb, tx_label = "TX", tx_cnt = "C1",
                rx_rb = self.max10_pll.rxpll_ps_rb, rx_label = "RX", rx_cnt = "C3",
            )
        elif family == "cycloneIV":
            from gateware.LimeDFB.CycloneIV.CycloneIV_PLL_TOP.src.cycloneIV_pll_top import CycloneIVPLLTop

            self.cycloneiv_pll = CycloneIVPLLTop(platform, pads)
            # Config ports
            self.comb += [
                self.CLK_CTRL.PHCFG_ERR.status.eq       (self.cycloneiv_pll.phcfg_error),
                self.CLK_CTRL.PHCFG_DONE.status.eq      (self.cycloneiv_pll.phcfg_done),
                self.CLK_CTRL.PLLCFG_BUSY.status.eq     (self.cycloneiv_pll.pllcfg_busy),
                self.CLK_CTRL.PLLCFG_DONE.status.eq     (self.cycloneiv_pll.pllcfg_done),
                self.CLK_CTRL.PLL_LOCK.status.eq        (self.cycloneiv_pll.pll_lock),
                self.cycloneiv_pll.phcfg_tst.eq         (Constant(0)), # unused
                self.cycloneiv_pll.phcfg_mode.eq        (self.CLK_CTRL.PHCFG_MODE.storage),
                self.cycloneiv_pll.phcfg_updn.eq        (self.CLK_CTRL.PHCFG_UPDN.storage),
                self.cycloneiv_pll.cnt_ind.eq           (self.CLK_CTRL.CNT_IND.storage),
                self.cycloneiv_pll.pll_ind.eq           (self.CLK_CTRL.PLL_IND.storage),
                self.cycloneiv_pll.pllrst_start.eq      (self.CLK_CTRL.PLLRST_START.storage),
                self.cycloneiv_pll.phcfg_start.eq       (self.CLK_CTRL.PHCFG_START.storage),
                self.cycloneiv_pll.pllcfg_start.eq      (self.CLK_CTRL.PLLCFG_START.storage),
                self.cycloneiv_pll.cnt_phase.eq         (self.CLK_CTRL.CNT_PHASE.storage),
                self.cycloneiv_pll.chp_curr.eq          (Constant(1)), # unused
                self.cycloneiv_pll.pllcfg_vcodiv.eq     (self.CLK_CTRL.PLLCFG_VCODIV.storage),
                self.cycloneiv_pll.pllcfg_lf_res.eq     (Constant(0x1C)), # unused
                self.cycloneiv_pll.pllcfg_lf_cap.eq     (Constant(0)), # unused
                self.cycloneiv_pll.m_odddiv.eq          (self.CLK_CTRL.M_ODD_DIV.storage),
                self.cycloneiv_pll.m_byp.eq             (self.CLK_CTRL.M_Div_BYP.storage),
                self.cycloneiv_pll.n_odddiv.eq          (self.CLK_CTRL.N_ODD_DIV.storage),
                self.cycloneiv_pll.n_byp.eq             (self.CLK_CTRL.N_Div_BYP.storage),
                self.cycloneiv_pll.c0_byp.eq            (self.CLK_CTRL.C0_Div_BYP.storage),
                self.cycloneiv_pll.c0_odddiv.eq         (self.CLK_CTRL.C0_ODDDIV.storage),
                self.cycloneiv_pll.c1_byp.eq            (self.CLK_CTRL.C1_Div_BYP.storage),
                self.cycloneiv_pll.c1_odddiv.eq         (self.CLK_CTRL.C1_ODDDIV.storage),
                self.cycloneiv_pll.c2_byp.eq            (self.CLK_CTRL.C2_Div_BYP.storage),
                self.cycloneiv_pll.c2_odddiv.eq         (self.CLK_CTRL.C2_ODDDIV.storage),
                self.cycloneiv_pll.c3_byp.eq            (self.CLK_CTRL.C3_Div_BYP.storage),
                self.cycloneiv_pll.c3_odddiv.eq         (self.CLK_CTRL.C3_ODDDIV.storage),
                self.cycloneiv_pll.c4_byp.eq            (self.CLK_CTRL.C4_Div_BYP.storage),
                self.cycloneiv_pll.c4_odddiv.eq         (self.CLK_CTRL.C4_ODDDIV.storage),
                self.cycloneiv_pll.n_cnt.eq             (self.CLK_CTRL.N_CNT.storage),
                self.cycloneiv_pll.m_cnt.eq             (self.CLK_CTRL.M_CNT.storage),
                self.cycloneiv_pll.c0_cnt.eq            (self.CLK_CTRL.C0_Div_CNT.storage),
                self.cycloneiv_pll.c1_cnt.eq            (self.CLK_CTRL.C1_Div_CNT.storage),
                self.cycloneiv_pll.c2_cnt.eq            (self.CLK_CTRL.C2_Div_CNT.storage),
                self.cycloneiv_pll.c3_cnt.eq            (self.CLK_CTRL.C3_Div_CNT.storage),
                self.cycloneiv_pll.c4_cnt.eq            (self.CLK_CTRL.C4_Div_CNT.storage),
                self.cycloneiv_pll.auto_phcfg_smpls.eq  (self.CLK_CTRL.Auto_PHcfg_smpls.storage),
                self.cycloneiv_pll.auto_phcfg_step.eq   (self.CLK_CTRL.Auto_PHcfg_step.storage),
            ]
            # Other ports
            self.comb += [
                # smpl_cmp signals
                self.cycloneiv_pll.smpl_cmp_done.eq(self.smpl_cmp_done),
                self.cycloneiv_pll.smpl_cmp_error.eq(self.smpl_cmp_error),
                self.smpl_cmp_cnt.eq(self.cycloneiv_pll.smpl_cmp_cnt),
                # others
                self.cycloneiv_pll.clk_ena.eq(self.clk_ena),
                self.cycloneiv_pll.drct_clk_en.eq(self.drct_clk_en),
                self.pll_locked.eq(self.cycloneiv_pll.pll_lock),
                # Clocks
                self.tx_clk.eq(self.cycloneiv_pll.tx_clk),
                self.rx_clk.eq(self.cycloneiv_pll.rx_clk),
            #     pads assigned within cycloneiv_pll
            ]

            # Phase readback: pll_phase_track on C1 of each PLL, in the scan clock, which is sys.
            self.add_pll_phase_csrs(
                tx_rb = self.cycloneiv_pll.txpll_ps_rb, tx_label = "TX PLL", tx_cnt = "C1",
                rx_rb = self.cycloneiv_pll.rxpll_ps_rb, rx_label = "RX PLL", rx_cnt = "C1",
            )

        else:
            raise ValueError(
                "LMS7002CLK_Altera: Unsupported family selected. "
            )

        # smpl_cmp_en comes from the PLL phase-search FSM (scan clock domain) and drives the
        # sample comparator's asynchronous reset and start in lms_rx. Unsynchronised, a reset
        # release close to an lms_rx edge can let cmp_start_reg and the comparator FSM leave
        # reset in different cycles: the start edge is missed, cmp_done never rises and the
        # search FSM watchdog aborts the search with the PLL at an arbitrary phase (LimeSDR-USB:
        # RX search error -> RX capture half a cycle off -> no RX data, a few % of Configure()
        # calls, placement-dependent). Synchronise it into lms_rx, as the Xilinx path does.
        pll_smpl_cmp_en = self.max10_pll.smpl_cmp_en if family == "max10" else self.cycloneiv_pll.smpl_cmp_en
        self.specials += MultiReg(pll_smpl_cmp_en, self.smpl_cmp_en, odomain="lms_rx")

    def add_pll_phase_csrs(self, tx_rb, tx_label, tx_cnt, rx_rb, rx_label, rx_cnt):
        # Phase readback (LMS64C PLLCFG_EXT 0x0240..0x024C): pll_phase_track counts the phase
        # steps sent to the interface clock counter of the PLL (tx_cnt / rx_cnt). Five read-only
        # 16-bit words per interface, in LMS64C register order; the firmware maps the addresses
        # onto these CSRs. The *_rb words are in the PLL scan clock, which must be sys: they
        # are read directly.
        def pll_phase_status_fields(cnt):
            # New fields for each CSR: a CSRField is a signal, so a shared list would share them.
            return [
                CSRField("phase_valid",  offset=0, size=1, description="1 when phase and period are valid (a reconfiguration has been seen)."),
                CSRField("auto_mode",    offset=1, size=1, description=f"1 when the current {cnt} phase was set by an automatic search."),
                CSRField("result",       offset=2, size=2, description=f"Result of the phase configuration that set the current {cnt} phase (0 = success, 1 = search failed)."),
                CSRField("window_valid", offset=4, size=1, description="1 when win_min and win_max hold the window found by that search."),
                CSRField("update_count", offset=8, size=8, description="Incremented on every event that sets or clears bits 4:1."),
            ]
        pll_phase_words = [
            ("status",  "[0] phase valid, [1] automatic search, [3:2] result (0 = success, 1 = search failed), [4] window valid, [15:8] update count"),
            ("phase",   "{cnt} phase in PLL phase steps (1/8 VCO period), 0 .. period - 1"),
            ("period",  "Phase steps per {cnt} period (8 x {cnt} division), 0 = unknown"),
            ("win_min", "Search window first passing step, 0 .. period - 1"),
            ("win_max", "Search window last passing step (exceeds period - 1 when the window wraps)"),
        ]
        self.pll_phase = LiteXModule()
        for pll, ps_rb, label, cnt in (("tx", tx_rb, tx_label, tx_cnt), ("rx", rx_rb, rx_label, rx_cnt)):
            for i, (name, desc) in enumerate(pll_phase_words):
                word   = ps_rb[64 - 16 * i:80 - 16 * i]
                fields = pll_phase_status_fields(cnt) if name == "status" else []
                csr    = CSRStatus(16, fields=fields, name=f"{pll}_{name}", description=f"{label} {desc.format(cnt=cnt)}.")
                setattr(self.pll_phase, f"{pll}_{name}", csr)
                if fields:
                    # A CSRStatus with fields drives its status from them: drive the fields.
                    self.comb += [getattr(csr.fields, f.name).eq(word[f.offset:f.offset + f.size]) for f in fields]
                else:
                    self.comb += csr.status.eq(word)

class LMS7002CLK_Xilinx(LMS7002CLKBase):
    def __init__(self, platform, pads=None,
                 unified_csr=False, **kwargs):
        super().__init__(platform, pads, **kwargs)
        from gateware.lms7002_clk import XilinxLmsMMCM
        from gateware.lms7002_clk import ClkMux
        from gateware.lms7002_clk import ClkDlyFxd
        from gateware.lms7002_clk import ClkCfgRegs
        # Clocking control registers
        self.CLK_CTRL = ClkCfgRegs(use_status_regs=False, unified_csr=unified_csr)

        self.cmp_start = CSRStorage(1, reset=0,
            description="Start sample compare: 0: idle, 1 transition: start configuration"
        )
        self.cmp_done = CSRStatus(1,
            description="Sample compare done: 0: Not done, 1: Done"
        )
        self.cmp_error = CSRStatus(1,
            description="Sample compare error: 0: No error, 1: Error"
        )

        self.specials += [
            MultiReg(self.CLK_CTRL.Auto_PHcfg_smpls.storage, self.smpl_cmp_cnt,    odomain="lms_rx"),
            MultiReg(self.cmp_start.storage,  self.smpl_cmp_en,     odomain="lms_rx"),
            MultiReg(self.smpl_cmp_done,      self.cmp_done.status, odomain="sys"),
            MultiReg(self.smpl_cmp_error,     self.cmp_error.status,odomain="sys"),
        ]


        # TX clk
        # Xilinx MMCM is used to support configurable interface frequencies >5NHz
        # Muxed and delayed clock version is used for interface frequencies <5MHz

        # Global TX CLock
        self.cd_txclk_global = ClockDomain()
        self.comb += self.cd_txclk_global.clk.eq(pads.MCLK1)

        # TX PLL.
        self.cd_txpll_clk_c0 = ClockDomain()
        self.cd_txpll_clk_c1 = ClockDomain()

        self.PLL0_TX = XilinxLmsMMCM(platform, speedgrade=-2, max_freq=122.88e6,
            mclk      = self.cd_txclk_global.clk,
            fclk      = self.cd_txpll_clk_c0.clk,
            logic_cd  = self.cd_txpll_clk_c1)

        #TX CLK C0 mux
        self.cd_txclk_c0_muxed = ClockDomain()
        self.txclk_mux         = ClkMux(
            i0  = self.cd_txpll_clk_c0.clk,
            i1  = self.cd_txclk_global.clk,
            o   = self.cd_txclk_c0_muxed.clk,
            sel = self.CLK_CTRL.DRCT_TXCLK_EN.storage)

        #TX CLK C1 delay
        self.cd_txclk_c1_dly = ClockDomain()
        self.txclk_c1_dlly   = ClkDlyFxd(i=self.cd_txclk_global.clk, o=self.cd_txclk_c1_dly.clk)

        #TX CLK C1 mux
        self.cd_txclk  = ClockDomain()
        self.txclk_mux_c1 = ClkMux(
            i0  = self.cd_txpll_clk_c1.clk,
            i1  = self.cd_txclk_c1_dly.clk,
            o   = self.cd_txclk.clk,
            sel = self.CLK_CTRL.DRCT_TXCLK_EN.storage)

        # Create clock groups (false paths) between sys clk and all clocks from TX interface tree
        platform.add_false_path_constraints(
            LiteXContext.top.crg.cd_sys.clk,
            self.cd_txclk_global.clk,
            self.cd_txpll_clk_c0.clk,
            self.cd_txpll_clk_c1.clk,
            self.cd_txclk_c0_muxed.clk,
            self.cd_txclk_c1_dly.clk,
            self.cd_txclk.clk,
        )

        self.comb += [
            self.tx_clk.eq(self.cd_txclk.clk),
            pads.FCLK1.eq(self.cd_txclk_c0_muxed.clk),
        ]

        # RX clk
        # Xilinx MMCM is used to support configurable interface frequencies >5NHz
        # Muxed and delayed clock version is used for interface frequencies <5MHz

        # Global RX CLock
        self.cd_rxclk_global = ClockDomain()
        self.comb += self.cd_rxclk_global.clk.eq(pads.MCLK2)

        # RX PLL.
        self.cd_rxpll_clk_c0 = ClockDomain()
        self.cd_rxpll_clk_c1 = ClockDomain()
        self.PLL1_RX         = XilinxLmsMMCM(platform, speedgrade=-2, max_freq=122.88e6,
            mclk     = self.cd_rxclk_global.clk,
            fclk     = self.cd_rxpll_clk_c0.clk,
            logic_cd = self.cd_rxpll_clk_c1)

        #RX CLK C0 mux
        self.cd_rxclk_c0_muxed = ClockDomain()
        self.rxclk_mux         = ClkMux(
            i0  = self.cd_rxpll_clk_c0.clk,
            i1  = self.cd_rxclk_global.clk,
            o   = self.cd_rxclk_c0_muxed.clk,
            sel = self.CLK_CTRL.DRCT_RXCLK_EN.storage)

        #RX CLK C1 delay
        self.cd_rxclk_c1_dly = ClockDomain()
        self.rxclk_c1_dlly   = ClkDlyFxd(i=self.cd_rxclk_global.clk, o=self.cd_rxclk_c1_dly.clk)

        #RX CLK C1 mux
        self.cd_rxclk  = ClockDomain()
        self.rxclk_mux_c1 = ClkMux(
            i0  = self.cd_rxpll_clk_c1.clk,
            i1  = self.cd_rxclk_c1_dly.clk,
            o   = self.cd_rxclk.clk,
            sel = self.CLK_CTRL.DRCT_RXCLK_EN.storage,
        )

        # Create clock groups (false paths) between sys clk and all clocks from RX interface tree
        platform.add_false_path_constraints(
            LiteXContext.top.crg.cd_sys.clk,
            self.cd_rxclk_global.clk,
            self.cd_rxpll_clk_c0.clk,
            self.cd_rxpll_clk_c1.clk,
            self.cd_rxclk_c0_muxed.clk,
            self.cd_rxclk_c1_dly.clk,
            self.cd_rxclk.clk,
        )

        self.comb += [
            self.rx_clk.eq(self.cd_rxclk.clk),
            pads.FCLK2.eq(self.cd_rxclk_c0_muxed.clk),
        ]
