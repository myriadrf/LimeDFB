from gateware.common import *
from gateware.LimeDFB.general.vhdl_instance import VHDLInstance


class BRAMWrite(LiteXModule):
    def __init__(self, platform,
                 data_width=128,
                 addr_width=15,
                 clk_domain="sys"):

        # Control interface
        self.reset_n     = Signal(reset=1)
        self.start_write = Signal()
        self.full        = Signal()

        # Input data ports
        self.xpi = Signal(16)
        self.xpq = Signal(16)
        self.ypi = Signal(16)
        self.ypq = Signal(16)
        self.xi  = Signal(16)
        self.xq  = Signal(16)

        # Memory control ports
        self.web   = Signal()
        self.enb   = Signal()
        self.addrb = Signal(addr_width)
        self.doutb = Signal(data_width)

        self.bram_write_inst = VHDLInstance(platform, "bram_write",
            files = ["gateware/LimeDFB/dsp/DPD/src/txchain/bram_write.vhd"],

            # Generics
            p_g_DATA_WIDTH=data_width,
            p_g_ADDR_WIDTH=addr_width,

            # Clocks / resets / control
            i_CLK=ClockSignal(clk_domain),
            i_RESET_N=self.reset_n,
            i_START_WRITE=self.start_write,
            o_FULL=self.full,

            # Input samples
            i_XPI=self.xpi,
            i_XPQ=self.xpq,
            i_YPI=self.ypi,
            i_YPQ=self.ypq,
            i_XI=self.xi,
            i_XQ=self.xq,

            # Memory control outputs
            o_WEB=self.web,
            o_ENB=self.enb,
            o_ADDRB=self.addrb,
            o_DOUTB=self.doutb,
        )
