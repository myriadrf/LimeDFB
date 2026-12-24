#
# This file is part of LimeSDR_GW.
#
# Copyright (c) 2024-2025 Lime Microsystems.
#
# SPDX-License-Identifier: Apache-2.0

from migen import *

from litex.gen import *

from litex.soc.interconnect.csr import *

# CycloneIV PLL Top ------------------------------------------------------------------------------------

class CycloneIVPLLTop(LiteXModule):
    # Automatic phase search bias per PLL, in phase steps: the search ends at the passing
    # window centre + bias, in the search direction. 0 = centre (default, legacy behaviour).
    # Board targets may set these before building.
    tx_ps_bias = 0
    rx_ps_bias = 0

    def __init__(self, platform, pads,
        ):

        self.platform    = platform
        #
        # self.c0_global   = Signal()
        # self.c2_global   = Signal()
        self.rx_clk      = Signal()
        self.tx_clk      = Signal()
        # self.pll_locked  = Signal()

        # fpgacfg
        self.clk_ena     = Signal(4)
        self.drct_clk_en = Signal(4)

        # smpl cmp
        self.smpl_cmp_en_rx = Signal()
        self.smpl_cmp_en_tx = Signal()
        self.smpl_cmp_en    = Signal()
        self.comb += self.smpl_cmp_en.eq(self.smpl_cmp_en_rx | self.smpl_cmp_en_tx)

        self.smpl_cmp_done  = Signal()
        self.smpl_cmp_error = Signal()
        self.smpl_cmp_cnt   = Signal(16)
        # last auto phase search result per PLL (pll_ps_fsm ps_dbg layout)
        self.txpll_ps_dbg   = Signal(32)
        self.rxpll_ps_dbg   = Signal(32)

        # # #

        self.phcfg_error      = Signal()
        self.phcfg_done       = Signal()
        self.pllcfg_busy      = Signal()
        self.pllcfg_done      = Signal()
        self.pll_lock         = Signal(16)
        self.phcfg_tst        = Signal()
        self.phcfg_mode       = Signal()
        self.phcfg_updn       = Signal()
        self.cnt_ind          = Signal(5)
        self.pll_ind          = Signal(5)
        self.pllrst_start     = Signal()
        self.phcfg_start      = Signal()
        self.pllcfg_start     = Signal()
        self.cnt_phase        = Signal(16)
        self.chp_curr         = Signal(3)
        self.pllcfg_vcodiv    = Signal()
        self.pllcfg_lf_res    = Signal(5)
        self.pllcfg_lf_cap    = Signal(2)
        self.m_odddiv         = Signal()
        self.m_byp            = Signal()
        self.n_odddiv         = Signal()
        self.n_byp            = Signal()
        self.c0_byp           = Signal()
        self.c0_odddiv        = Signal()
        self.c1_byp           = Signal()
        self.c1_odddiv        = Signal()
        self.c2_byp           = Signal()
        self.c2_odddiv        = Signal()
        self.c3_byp           = Signal()
        self.c3_odddiv        = Signal()
        self.c4_byp           = Signal()
        self.c4_odddiv        = Signal()
        self.n_cnt            = Signal(16)
        self.m_cnt            = Signal(16)
        self.c0_cnt           = Signal(16)
        self.c1_cnt           = Signal(16)
        self.c2_cnt           = Signal(16)
        self.c3_cnt           = Signal(16)
        self.c4_cnt           = Signal(16)
        self.auto_phcfg_smpls = Signal(16)
        self.auto_phcfg_step  = Signal(16)


        # pll_top instance.
        # -----------------
        self.specials += Instance("pll_top",
        # Remaining parameters match the defaults.
          p_g_TXPLL_PS_BIAS      = CycloneIVPLLTop.tx_ps_bias,
          p_g_RXPLL_PS_BIAS      = CycloneIVPLLTop.rx_ps_bias,
          i_TXPLL_INCLK          = pads.MCLK1,
          i_TXPLL_RECONFIG_CLK   = ClockSignal("sys"),
          i_TXPLL_LOGIC_RESET_N  = ~ResetSignal("sys"),
          i_TXPLL_CLK_ENA        = self.clk_ena[0:2],
          i_TXPLL_DRCT_CLK_EN    = self.drct_clk_en[0:2],
          o_TXPLL_C0             = pads.FCLK1,
          o_TXPLL_C1             = self.tx_clk,
          o_TXPLL_LOCKED         = Open(),# Already exposed via o_pll_lock[0], avoid duplicating
          #
          o_TXPLL_SMPL_CMP_EN    = self.smpl_cmp_en_tx,
          i_TXPLL_SMPL_CMP_DONE  = self.smpl_cmp_done,
          i_TXPLL_SMPL_CMP_ERROR = self.smpl_cmp_error,
          o_TXPLL_SMPL_CMP_CNT   = Open(),# Actually same signal internally as o_rxpll_smpl_cmp_cnt, avoid duplicating
          # RX pll ports
          i_RXPLL_INCLK          = pads.MCLK2,
          i_RXPLL_RECONFIG_CLK   = ClockSignal("sys"),
          i_RXPLL_LOGIC_RESET_N  = ~ResetSignal("sys"),
          i_RXPLL_CLK_ENA        = self.clk_ena[2:4],
          i_RXPLL_DRCT_CLK_EN    = self.drct_clk_en[2:4],
          o_RXPLL_C0             = pads.FCLK2,
          o_RXPLL_C1             = self.rx_clk,
          o_RXPLL_LOCKED         = Open(),# Already exposed via o_pll_lock[1], avoid duplicating
          #
          o_RXPLL_SMPL_CMP_EN    = self.smpl_cmp_en_rx,
          i_RXPLL_SMPL_CMP_DONE  = self.smpl_cmp_done,
          i_RXPLL_SMPL_CMP_ERROR = self.smpl_cmp_error,
          o_RXPLL_SMPL_CMP_CNT   = self.smpl_cmp_cnt,
          o_TXPLL_PS_DBG         = self.txpll_ps_dbg,
          o_RXPLL_PS_DBG         = self.rxpll_ps_dbg,
          # from to_pllcfg
          o_PLLCFG_BUSY          = self.pllcfg_busy,
          o_PLLCFG_DONE          = self.pllcfg_done,
          o_PHCFG_DONE           = self.phcfg_done,
          o_PHCFG_ERROR          = self.phcfg_error,
          o_PLL_LOCK             = self.pll_lock,
          # from from_pllcfg
          i_PHCFG_START          = self.phcfg_start,
          i_PLLCFG_START         = self.pllcfg_start,
          i_PLLRST_START         = self.pllrst_start,
          i_PHCFG_UPDN           = self.phcfg_updn,
          i_CNT_IND              = self.cnt_ind,
          i_PLL_IND              = self.pll_ind,
          i_PHCFG_MODE           = self.phcfg_mode,
          i_PHCFG_TST            = self.phcfg_tst,

          i_CNT_PHASE            = self.cnt_phase,
          i_CHP_CURR             = self.chp_curr,
          i_PLLCFG_VCODIV        = self.pllcfg_vcodiv,
          i_PLLCFG_LF_RES        = self.pllcfg_lf_res,
          i_PLLCFG_LF_CAP        = self.pllcfg_lf_cap,

          i_M_ODDDIV             = self.m_odddiv,
          i_M_BYP                = self.m_byp,
          i_N_ODDDIV             = self.n_odddiv,
          i_N_BYP                = self.n_byp,

          i_C0_ODDDIV            = self.c0_odddiv,
          i_C0_BYP               = self.c0_byp,
          i_C1_ODDDIV            = self.c1_odddiv,
          i_C1_BYP               = self.c1_byp,
          i_C2_ODDDIV            = self.c2_odddiv,
          i_C2_BYP               = self.c2_byp,
          i_C3_ODDDIV            = self.c3_odddiv,
          i_C3_BYP               = self.c3_byp,
          i_C4_ODDDIV            = self.c4_odddiv,
          i_C4_BYP               = self.c4_byp,
          i_N_CNT                = self.n_cnt,
          i_M_CNT                = self.m_cnt,
          i_C0_CNT               = self.c0_cnt,
          i_C1_CNT               = self.c1_cnt,
          i_C2_CNT               = self.c2_cnt,
          i_C3_CNT               = self.c3_cnt,
          i_C4_CNT               = self.c4_cnt,
          i_AUTO_PHCFG_SMPLS     = self.auto_phcfg_smpls,
          i_AUTO_PHCFG_STEP      = self.auto_phcfg_step

        )

        self.add_sources(platform)

    def add_sources(self, platform):
        pll_top_files = [
            "gateware/LimeDFB/CycloneIV/CycloneIV_PLL_TOP/src/pll_ctrl.vhd",
            "gateware/LimeDFB/CycloneIV/CycloneIV_PLL_TOP/src/pll_top.vhd",
            "gateware/LimeDFB/CycloneIV/CycloneIV_PLL_TOP/src/tx_pll_top.vhd",
            "gateware/LimeDFB/CycloneIV/CycloneIV_PLL_TOP/src/rx_pll_top.vhd",
            "gateware/LimeDFB/CycloneIV/CycloneIV_PLL_TOP/src/config_ctrl.vhd",
            "gateware/LimeDFB/CycloneIV/CycloneIV_PLL_TOP/src/pll_reconfig_status.vhd",
            "gateware/LimeDFB/CycloneIV/CycloneIV_PLL_TOP/src/pll_reconfig_module.vhd",
            "gateware/LimeDFB/CycloneIV/CycloneIV_PLL_TOP/src/pll_ps_fsm.vhd",
            "gateware/LimeDFB/CycloneIV/CycloneIV_PLL_TOP/src/pll_ps_top.vhd",
            "gateware/LimeDFB/CycloneIV/CycloneIV_PLL_TOP/src/pll_ps.vhd",
            "gateware/LimeDFB/CycloneIV/CycloneIV_PLL_TOP/ip/pll_reconfig_module/pll_reconfig_module.vhd"
        ]

        for file in pll_top_files:
            platform.add_source(file)

        pll_top_ips = [
            "gateware/LimeDFB/CycloneIV/CycloneIV_PLL_TOP/ip/pll_reconfig_module/pll_reconfig_module.qip",
            "gateware/LimeDFB/CycloneIV/CycloneIV_PLL_TOP/ip/clkctrl/clkctrl.qsys",
        ]

        for file in pll_top_ips:
            platform.add_ip(file)
