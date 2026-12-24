-- ----------------------------------------------------------------------------
-- FILE:   clock_test.vhd
-- DESCRIPTION:  clock test module
-- DATE:  Sep 5, 2016
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity clock_test is
   port (
      -- input ports
      FX3_CLK             : in    std_logic;
      RESET_N             : in    std_logic;
      TEST_EN             : in    std_logic_vector(3 downto 0);
      TEST_FRC_ERR        : in    std_logic_vector(3 downto 0);
      TEST_CMPLT          : out   std_logic_vector(3 downto 0);
      TEST_REZ            : out   std_logic_vector(3 downto 0);

      SI5351C_CLK_0       : in    std_logic;
      SI5351C_CLK_1       : in    std_logic;
      SI5351C_CLK_2       : in    std_logic;
      SI5351C_CLK_3       : in    std_logic;
      SI5351C_CLK_5       : in    std_logic;
      SI5351C_CLK_6       : in    std_logic;
      SI5351C_CLK_7       : in    std_logic;
      LMK_CLK             : in    std_logic;
      ADF_MUXOUT          : in    std_logic;

      FX3_CLK_CNT         : out   std_logic_vector(15 downto 0);
      SI5351C_CLK_0_CNT   : out   std_logic_vector(15 downto 0);
      SI5351C_CLK_1_CNT   : out   std_logic_vector(15 downto 0);
      SI5351C_CLK_2_CNT   : out   std_logic_vector(15 downto 0);
      SI5351C_CLK_3_CNT   : out   std_logic_vector(15 downto 0);
      SI5351C_CLK_5_CNT   : out   std_logic_vector(15 downto 0);
      SI5351C_CLK_6_CNT   : out   std_logic_vector(15 downto 0);
      SI5351C_CLK_7_CNT   : out   std_logic_vector(15 downto 0);
      LMK_CLK_CNT         : out   std_logic_vector(23 downto 0);
      ADF_MUXOUT_CNT      : out   std_logic_vector(15 downto 0)

   -- output ports
   );
end entity clock_test;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of clock_test is

   -- declare signals,  components here

   component clk_no_ref_test is
      port (
         -- input ports
         CLK             : in    std_logic;
         RESET_N         : in    std_logic;
         TEST_EN         : in    std_logic;
         TEST_CNT        : out   std_logic_vector(15 downto 0);
         TEST_COMPLETE   : out   std_logic;
         TEST_PASS_FAIL  : out   std_logic
      );
   end component clk_no_ref_test;

   component clk_with_ref_test is
      port (
         -- input ports
         REFCLK          : in    std_logic;
         RESET_N         : in    std_logic;
         CLK0            : in    std_logic;
         CLK1            : in    std_logic;
         CLK2            : in    std_logic;
         CLK3            : in    std_logic;
         CLK4            : in    std_logic;
         CLK5            : in    std_logic;
         CLK6            : in    std_logic;
         TEST_EN         : in    std_logic;
         TEST_CNT0       : out   std_logic_vector(15 downto 0);
         TEST_CNT1       : out   std_logic_vector(15 downto 0);
         TEST_CNT2       : out   std_logic_vector(15 downto 0);
         TEST_CNT3       : out   std_logic_vector(15 downto 0);
         TEST_CNT4       : out   std_logic_vector(15 downto 0);
         TEST_CNT5       : out   std_logic_vector(15 downto 0);
         TEST_CNT6       : out   std_logic_vector(15 downto 0);
         TEST_COMPLETE   : out   std_logic;
         TEST_PASS_FAIL  : out   std_logic
      );
   end component clk_with_ref_test;

   component singl_clk_with_ref_test is
      generic (
         g_CLOCK_TARGET : integer
      );
      port (
         -- input ports
         REFCLK          : in    std_logic;
         RESET_N         : in    std_logic;
         CLK0            : in    std_logic;

         TEST_EN         : in    std_logic;
         TEST_CNT0       : out   std_logic_vector(23 downto 0);
         TEST_COMPLETE   : out   std_logic;
         TEST_PASS_FAIL  : out   std_logic
      );
   end component singl_clk_with_ref_test;

   component transition_count is
      port (
         -- input ports
         CLK             : in    std_logic;
         RESET_N         : in    std_logic;
         TRANS_WIRE      : in    std_logic;

         TEST_EN         : in    std_logic;
         TEST_CNT        : out   std_logic_vector(15 downto 0);
         TEST_COMPLETE   : out   std_logic;
         TEST_PASS_FAIL  : out   std_logic
      );
   end component transition_count;

begin

   inst_fx3_clk_test : clk_no_ref_test
      port map (
         CLK            => FX3_CLK,
         RESET_N        => RESET_N,
         TEST_EN        => TEST_EN(0),
         TEST_CNT       => FX3_CLK_CNT,
         TEST_COMPLETE  => TEST_CMPLT(0),
         TEST_PASS_FAIL => TEST_REZ(0)
      );

   inst_si5351c_test : clk_with_ref_test
      port map (
         -- input ports
         REFCLK         => FX3_CLK,
         RESET_N        => RESET_N,
         CLK0           => SI5351C_CLK_0,
         CLK1           => SI5351C_CLK_1,
         CLK2           => SI5351C_CLK_2,
         CLK3           => SI5351C_CLK_3,
         CLK4           => SI5351C_CLK_5,
         CLK5           => SI5351C_CLK_6,
         CLK6           => SI5351C_CLK_7,
         TEST_EN        => TEST_EN(1),
         TEST_CNT0      => SI5351C_CLK_0_CNT,
         TEST_CNT1      => SI5351C_CLK_1_CNT,
         TEST_CNT2      => SI5351C_CLK_2_CNT,
         TEST_CNT3      => SI5351C_CLK_3_CNT,
         TEST_CNT4      => SI5351C_CLK_5_CNT,
         TEST_CNT5      => SI5351C_CLK_6_CNT,
         TEST_CNT6      => SI5351C_CLK_7_CNT,
         TEST_COMPLETE  => TEST_CMPLT(1),
         TEST_PASS_FAIL => TEST_REZ(1)

      );

   inst_lml_clk_test : singl_clk_with_ref_test
      generic map (
         g_CLOCK_TARGET => 16777210
      )
      port map (
         -- input ports
         REFCLK         => FX3_CLK,
         RESET_N        => RESET_N,
         CLK0           => LMK_CLK,
         TEST_EN        => TEST_EN(2),
         TEST_CNT0      => LMK_CLK_CNT,
         TEST_COMPLETE  => TEST_CMPLT(2),
         TEST_PASS_FAIL => TEST_REZ(2)
      );

   inst_adf_muxout_test : transition_count
      port map (
         -- input ports
         CLK        => FX3_CLK,
         RESET_N    => RESET_N,
         TRANS_WIRE => ADF_MUXOUT,

         TEST_EN        => TEST_EN(3),
         TEST_CNT       => ADF_MUXOUT_CNT,
         TEST_COMPLETE  => TEST_CMPLT(3),
         TEST_PASS_FAIL => open

      );

   test_rez(3) <= ADF_MUXOUT;

end architecture arch;





