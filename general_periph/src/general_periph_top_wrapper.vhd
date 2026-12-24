-- ----------------------------------------------------------------------------
-- FILE:          general_periph_top.vhd
-- DESCRIPTION:   Top wrapper file for general periphery components
-- DATE:          3:39 PM Monday, May 7, 2018
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.periphcfg_pkg.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity general_periph_top_wrapper is
   generic (
      g_DEV_FAMILY  : string  := "MAX 10";
      g_N_GPIO      : integer := 8
   );
   port (
      -- General ports
      CLK                  : in    std_logic;                    -- Free running clock
      RESET_N              : in    std_logic;                    -- Asynchronous, active low reset

      -- to_periphcfg
      BOARD_GPIO_RD        : out   std_logic_vector(15 downto 0);
      PERIPH_INPUT_RD_0    : out   std_logic_vector(15 downto 0);
      PERIPH_INPUT_RD_1    : out   std_logic_vector(15 downto 0);
      -- from_periphcfg
      BOARD_GPIO_OVRD      : in    std_logic_vector(15 downto 0);
      BOARD_GPIO_DIR       : in    std_logic_vector(15 downto 0);
      BOARD_GPIO_VAL       : in    std_logic_vector(15 downto 0);
      PERIPH_OUTPUT_OVRD_0 : in    std_logic_vector(15 downto 0);
      PERIPH_OUTPUT_VAL_0  : in    std_logic_vector(15 downto 0);
      PERIPH_OUTPUT_OVRD_1 : in    std_logic_vector(15 downto 0);
      PERIPH_OUTPUT_VAL_1  : in    std_logic_vector(15 downto 0);

      -- Dual colour LEDs
      -- LED1 (Clock and PLL lock status)
      LED1_R_IN            : in    std_logic;
      LED1_CTRL            : in    std_logic_vector(2 downto 0);
      LED1_G               : out   std_logic;
      LED1_R               : out   std_logic;

      -- LED2 (TCXO control status)
      LED2_CLK             : in    std_logic;
      LED2_ADF_MUXOUT      : in    std_logic;
      LED2_DAC_SS          : in    std_logic;
      LED2_ADF_SS          : in    std_logic;
      LED2_CTRL            : in    std_logic_vector(2 downto 0);
      LED2_G               : out   std_logic;
      LED2_R               : out   std_logic;

      -- LED3 (FX3 and NIOS CPU busy)
      LED3_G_IN            : in    std_logic;
      LED3_R_IN            : in    std_logic;
      LED3_CTRL            : in    std_logic_vector(2 downto 0);
      LED3_HW_VER          : in    std_logic_vector(3 downto 0);
      LED3_G               : out   std_logic;
      LED3_R               : out   std_logic;

      -- GPIO
      GPIO_DIR             : in    std_logic_vector(g_N_GPIO - 1 downto 0);
      GPIO_OUT_VAL         : in    std_logic_vector(g_N_GPIO - 1 downto 0);
      GPIO_RD_VAL          : out   std_logic_vector(g_N_GPIO - 1 downto 0);
      GPIO                 : inout std_logic_vector(7 downto 0); -- to FPGA pins
      EGPIO                : inout std_logic_vector(1 downto 0); -- to FPGA pins

      -- Fan control
      FAN_SENS_IN          : in    std_logic;
      FAN_CTRL_OUT         : out   std_logic
   );
end entity general_periph_top_wrapper;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of general_periph_top_wrapper is

   signal to_periphcfg   : t_to_periphcfg;
   signal from_periphcfg : t_from_periphcfg;

begin

   -- to_periphcfg
   BOARD_GPIO_RD     <= to_periphcfg.BOARD_GPIO_RD;
   PERIPH_INPUT_RD_0 <= to_periphcfg.PERIPH_INPUT_RD_0;
   PERIPH_INPUT_RD_1 <= to_periphcfg.PERIPH_INPUT_RD_1;
   -- from_periphcfg
   from_periphcfg.BOARD_GPIO_OVRD      <= BOARD_GPIO_OVRD;
   from_periphcfg.BOARD_GPIO_DIR       <= BOARD_GPIO_DIR;
   from_periphcfg.BOARD_GPIO_VAL       <= BOARD_GPIO_VAL;
   from_periphcfg.PERIPH_OUTPUT_OVRD_0 <= PERIPH_OUTPUT_OVRD_0;
   from_periphcfg.PERIPH_OUTPUT_VAL_0  <= PERIPH_OUTPUT_VAL_0;
   from_periphcfg.PERIPH_OUTPUT_OVRD_1 <= PERIPH_OUTPUT_OVRD_1;
   from_periphcfg.PERIPH_OUTPUT_VAL_1  <= PERIPH_OUTPUT_VAL_1;

   inst : entity work.general_periph_top
      generic map (
         g_DEV_FAMILY => g_DEV_FAMILY,
         g_N_GPIO     => g_N_GPIO
      )
      port map (
         -- General ports
         CLK     => CLK,
         RESET_N => RESET_N,

         TO_PERIPHCFG   => to_periphcfg,
         FROM_PERIPHCFG => from_periphcfg,

         -- Dual colour LEDs
         -- LED1 (Clock and PLL lock status)
         LED1_R_IN => LED1_R_IN,
         LED1_CTRL => LED1_CTRL,
         LED1_G    => LED1_G,
         LED1_R    => LED1_R,

         -- LED2 (TCXO control status)
         LED2_CLK        => LED2_CLK,
         LED2_ADF_MUXOUT => LED2_ADF_MUXOUT,
         LED2_DAC_SS     => LED2_DAC_SS,
         LED2_ADF_SS     => LED2_ADF_SS,
         LED2_CTRL       => LED2_CTRL,
         LED2_G          => LED2_G,
         LED2_R          => LED2_R,

         -- LED3 (FX3 and NIOS CPU busy)
         LED3_G_IN   => LED3_G_IN,
         LED3_R_IN   => LED3_R_IN,
         LED3_CTRL   => LED3_CTRL,
         LED3_HW_VER => LED3_HW_VER,
         LED3_G      => LED3_G,
         LED3_R      => LED3_R,

         -- GPIO
         GPIO_DIR         => GPIO_DIR,
         GPIO_OUT_VAL     => GPIO_OUT_VAL,
         GPIO_RD_VAL      => GPIO_RD_VAL,
         GPIO(7 downto 0) => GPIO,
         GPIO(9 downto 8) => EGPIO,

         -- Fan control
         FAN_SENS_IN  => FAN_SENS_IN,
         FAN_CTRL_OUT => FAN_CTRL_OUT
      );

end architecture arch;
