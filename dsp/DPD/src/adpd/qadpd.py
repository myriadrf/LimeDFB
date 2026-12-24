
from gateware.common import *
from gateware.LimeDFB.general.vhdl_instance import VHDLInstance

class QADPD(LiteXModule):
    def __init__(self, platform,
                 n=4, m=3, mul_n=18,
                 clk_domain="sys"):
        # QADPD data interface
        self.xpi = Signal(14)
        self.xpq = Signal(14)

        self.ypi = Signal(18)
        self.ypq = Signal(18)

        # SPI/control interface
        self.sclk = Signal()
        self.spi_ctrl = Signal(16)
        self.spi_data = Signal(16)

        # Active-low resets
        self.reset_n = Signal(reset=1)
        self.reset_mem_n = Signal(reset=1)

        self.qadpd_inst = VHDLInstance(platform, "qadpd",
            files = [
                "gateware/LimeDFB/dsp/DPD/src/adpd/QADPD.vhd",
                "gateware/LimeDFB/dsp/DPD/src/adpd/adder.vhd",
            ],

            # Generics
            p_g_N=n,
            p_g_M=m,
            p_g_MUL_N=mul_n,

            # Clocks / resets
            i_CLK=ClockSignal(clk_domain),
            i_SCLK=self.sclk,
            i_RESET_N=self.reset_n,
            i_RESET_MEM_N=self.reset_mem_n,

            # Input samples
            i_XPI=self.xpi,
            i_XPQ=self.xpq,

            # Output samples
            o_YPI=self.ypi,
            o_YPQ=self.ypq,

            # SPI/config inputs
            i_SPI_CTRL=self.spi_ctrl,
            i_SPI_DATA=self.spi_data,
        )
