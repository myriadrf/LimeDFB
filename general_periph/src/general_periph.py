#
# This file is part of LimeSDR_GW.
#
# Copyright (c) 2024-2025 Lime Microsystems.
#
# SPDX-License-Identifier: Apache-2.0

from migen import *

from litex.gen import *

from litex.soc.interconnect.csr import *

from gateware.LimeDFB.general.vhdl_instance import VHDLInstance

# General Periph Top -------------------------------------------------------------------------------

class GeneralPeriphTop(LiteXModule):
    def __init__(self, platform,
        revision_pads = None,
        gpio_pads     = None, gpio_len=8,
        egpio_pads    = None, egpio_len=2,
        add_csr       = True,
        ):

        self.platform              = platform

        # to_periphcfg
        self.board_gpio_rd         = Signal(16)
        self.periph_input_rd_0     = Signal(16)
        self.periph_input_rd_1     = Signal(16)
        # from_periphcfg
        self.board_gpio_ovrd       = Signal(16)
        self.board_gpio_dir        = Signal(16)
        self.board_gpio_val        = Signal(16)
        self.periph_output_ovrd_0  = Signal(16)
        self.periph_output_val_0   = Signal(16)
        self.periph_output_ovrd_1  = Signal(16)
        self.periph_output_val_1   = Signal(16)

        self.led1_r_in             = Signal()
        self.led1_ctrl             = Signal(3)
        self.led2_ctrl             = Signal(3)
        self.fx3_led_ctrl          = Signal(3)
        self.tx_txant_en           = Signal()

        self.ep03_active           = Signal()
        self.ep83_active           = Signal()

        # # #

        N_GPIO = gpio_len + egpio_len

        # Signals.
        # --------
        # TODO: Rethink this. Currently some signals are assigned in top
        #       Maybe move all of them to top?
        self.gpio_out_val = Signal(N_GPIO)

        self.comb += [
            # self.gpio_out_val[9].eq(0),
            # self.gpio_out_val[8].eq(self.egpio_val[0]),
            self.gpio_out_val[7].eq(~self.ep03_active),
            self.gpio_out_val[6].eq(1),
            self.gpio_out_val[5].eq(1),
            self.gpio_out_val[4].eq(~self.ep83_active),
            self.gpio_out_val[1:4].eq(0),
            self.gpio_out_val[0].eq(self.tx_txant_en),
        ]

        self.gpio_in_val = Signal(N_GPIO)
        self.comb += [
            # self.egpio_val[1].eq(self.gpio_in_val[9]),
        ]

        self.gpio_dir = gpio_dir = Signal(N_GPIO)
        self.comb += [
            gpio_dir[9].eq(0),
            gpio_dir[0:9].eq(Replicate(1,9)),
        ]

        # General_periph_top wrapper (required due to record).
        # ----------------------------------------------------
        self.general_periph = VHDLInstance(platform, "general_periph_top_wrapper",
            files = [
                "gateware/LimeDFB/general/alive.vhd",
                "gateware/LimeDFB/general/FPGA_LED_cntrl.vhd",
                "gateware/LimeDFB/general/FPGA_LED2_ctrl.vhd",
                "gateware/LimeDFB/general/FX3_LED_ctrl.vhd",
                "gateware/LimeDFB/general/gpio_ctrl_top.vhd",
                "gateware/LimeDFB/general/gpio_ctrl.vhd",
                "gateware/LimeDFB/general/general_pkg.vhd",
                "gateware/LimeDFB/general_periph/src/general_periph_top.vhd",
                "gateware/LimeDFB/general_periph/src/general_periph_top_wrapper.vhd",
                "gateware/LimeDFB/general_periph/src/periphcfg_pkg.vhd",
            ],

            # Parameters
            p_g_N_GPIO             = N_GPIO,

            # General ports
            i_CLK                  = ClockSignal("sys"), # Free running clock
            i_RESET_N              = ~ResetSignal("sys"),

            # to_periphcfg
            o_BOARD_GPIO_RD        = self.board_gpio_rd,
            o_PERIPH_INPUT_RD_0    = self.periph_input_rd_0,
            o_PERIPH_INPUT_RD_1    = self.periph_input_rd_1,
            # from_periphcfg
            i_BOARD_GPIO_OVRD      = self.board_gpio_ovrd,
            i_BOARD_GPIO_DIR       = self.board_gpio_dir,
            i_BOARD_GPIO_VAL       = self.board_gpio_val,
            i_PERIPH_OUTPUT_OVRD_0 = self.periph_output_ovrd_0,
            i_PERIPH_OUTPUT_VAL_0  = self.periph_output_val_0,
            i_PERIPH_OUTPUT_OVRD_1 = self.periph_output_ovrd_1,
            i_PERIPH_OUTPUT_VAL_1  = self.periph_output_val_1,

            # Dual colour LEDs
            # LED1 (Clock and PLL lock status)
            i_LED1_R_IN             = self.led1_r_in,
            i_LED1_CTRL             = self.led1_ctrl,
            o_LED1_G                = platform.request("FPGA_LED1_G"),
            o_LED1_R                = platform.request("FPGA_LED1_R"),

            # LED2 (TCXO control status)
            i_LED2_CLK             = Constant(0, 1),
            i_LED2_ADF_MUXOUT      = Constant(0, 1),
            i_LED2_DAC_SS          = Constant(0, 1),
            i_LED2_ADF_SS          = Constant(0, 1),
            i_LED2_CTRL            = self.led2_ctrl,
            o_LED2_G               = Open(),
            o_LED2_R               = Open(),

            # LED3 (FX3 and NIOS CPU busy)
            i_LED3_G_IN            = Constant(0, 1),
            i_LED3_R_IN            = Constant(0, 1),
            i_LED3_CTRL            = self.fx3_led_ctrl,
            i_LED3_HW_VER          = revision_pads.HW_VER,
            o_LED3_G               = Open(),
            o_LED3_R               = Open(),

            # GPIO
            i_GPIO_DIR             = gpio_dir,
            i_GPIO_OUT_VAL         = self.gpio_out_val,
            o_GPIO_RD_VAL          = self.gpio_in_val,
            io_GPIO                = gpio_pads,
            io_EGPIO               = egpio_pads if egpio_pads is not None else Open(egpio_len),

            # Fan control
            i_FAN_SENS_IN          = platform.request("LM75_OS"),
            o_FAN_CTRL_OUT         = platform.request("FAN_CTRL"),
        )

        if add_csr:
            self.add_csr(platform)

    def add_csr(self, platform):
        self._board_gpio_OVRD      = CSRStorage(16)            # 0
        self._board_gpio_RD        = CSRStatus(16)             # 2
        self._board_gpio_DIR       = CSRStorage(16)            # 4
        self._board_gpio_VAL       = CSRStorage(16)            # 6
        self._periph_input_RD_0    = CSRStatus(16)             # 8
        self._periph_input_RD_1    = CSRStatus(16)             # 9
        self._periph_output_OVRD_0 = CSRStorage(16)            # 12
        self._periph_output_VAL_0  = CSRStorage(16)            # 13
        self._periph_output_OVRD_1 = CSRStorage(16)            # 14
        self._periph_output_VAL_1  = CSRStorage(16)            # 15

        # from fpgacfg
        self.fpga_led_ctrl         = CSRStorage(fields=[       # fpgacfg.26
            CSRField("LED1_CTRL", size=3, offset=0),
            CSRField("LED2_CTRL", size=3, offset=4),
        ])
        self._FX3_LED_CTRL         = CSRStorage(3)             # fpgacfg.28

        self.comb += [
            self._board_gpio_RD.status.eq(    self.board_gpio_rd),
            self._periph_input_RD_0.status.eq(self.periph_input_rd_0),
            self._periph_input_RD_1.status.eq(self.periph_input_rd_1),

            self.board_gpio_ovrd.eq(          self._board_gpio_OVRD.storage),
            self.board_gpio_dir.eq(           self._board_gpio_DIR.storage),
            self.board_gpio_val.eq(           self._board_gpio_VAL.storage),
            self.periph_output_ovrd_0.eq(     self._periph_output_OVRD_0.storage),
            self.periph_output_val_0.eq(      self._periph_output_VAL_0.storage),
            self.periph_output_ovrd_1.eq(     self._periph_output_OVRD_1.storage),
            self.periph_output_val_1.eq(      self._periph_output_VAL_1.storage),

            self.led1_ctrl.eq(                self.fpga_led_ctrl.fields.LED1_CTRL),
            self.led2_ctrl.eq(                self.fpga_led_ctrl.fields.LED2_CTRL),
            self.fx3_led_ctrl.eq(             self._FX3_LED_CTRL.storage),
        ]
