from litex.soc.interconnect.csr import CSRStorage
from litex.soc.interconnect.csr import CSRStatus
from litex.gen import *

class clk_no_ref_test(LiteXModule):
	def __init__(self, platform, test_clock_domain):
		self.test_en = CSRStorage(size=1, reset=0,
								  description= "1 - enable test, 0 - disable test")
		self.test_cnt = CSRStatus(size=16,
								  description= "Number of cycles counted during test")
		self.test_complete = CSRStatus(size=1,
									   description= "1 - test complete, 0 - test not complete")

		platform.add_source("./gateware/LimeDFB/self_test/clk_no_ref_test.vhd")

		self.RESET_N = Signal()

		# Create params
		self.param_ios = dict()

		# Assign generics
		self.param_ios.update()

		# Assign ports
		self.param_ios.update(
			i_CLK = ClockSignal(test_clock_domain),
			i_RESET_N = self.RESET_N,
			i_TEST_EN = self.test_en.storage,
			o_TEST_CNT = self.test_cnt.status,
			o_TEST_COMPLETE = self.test_complete.status,
			o_TEST_PASS_FAIL = Open()
		)

		self.specials += Instance("clk_no_ref_test", **self.param_ios)
