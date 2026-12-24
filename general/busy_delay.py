#
# This file is part of LimeSDR_GW.
#
# Copyright (c) 2024-2025 Lime Microsystems.
#
# SPDX-License-Identifier: Apache-2.0

from migen import *

from litex.gen import *

from gateware.LimeDFB.general.vhdl_instance import VHDLInstance

# Busy Delay ---------------------------------------------------------------------------------------

class BusyDelay(LiteXModule):
    def __init__(self, platform, cd="sys",
        clock_period       = 10,
        delay_time         = 100,
        ):

        self.platform = platform

        self.busy_in  = Signal()
        self.busy_out = Signal()

        # # #

        # busy_delay instance.
        # -------------------------

        self.busy_delay = VHDLInstance(platform, "busy_delay",
            files = ["gateware/LimeDFB/general/busy_delay.vhd"],

            # Parameters
            p_g_CLOCK_PERIOD = clock_period,
            p_g_DELAY_TIME   = delay_time,

            # Clk/Reset
            i_CLK          = ClockSignal(cd),
            i_RESET_N      = ~ResetSignal(cd),

            # busy IN/OUT
            i_BUSY_IN      = self.busy_in,
            o_BUSY_OUT     = self.busy_out,
        )
