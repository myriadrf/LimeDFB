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

entity general_periph_top is
   generic (
      g_DEV_FAMILY  : string  := "CYCLONE IV E";
      g_N_GPIO      : integer := 8
   );
   port (
      -- General ports
      CLK                  : in    std_logic;                               -- Free running clock
      RESET_N              : in    std_logic;                               -- Asynchronous, active low reset

      TO_PERIPHCFG         : out   t_to_periphcfg;
      FROM_PERIPHCFG       : in    t_from_periphcfg;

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
      GPIO                 : inout std_logic_vector(g_N_GPIO - 1 downto 0); -- to FPGA pins

      -- Fan control
      FAN_SENS_IN          : in    std_logic;
      FAN_CTRL_OUT         : out   std_logic
   );
end entity general_periph_top;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of general_periph_top is

   -- declare signals,  components here
   -- inst0
   signal inst0_beat                   : std_logic;

   -- inst1
   signal inst1_board_gpio_ovrd        : std_logic_vector(15 downto 0);
   signal inst1_board_gpio_rd          : std_logic_vector(15 downto 0);
   signal inst1_board_gpio_dir         : std_logic_vector(15 downto 0);
   signal inst1_board_gpio_val         : std_logic_vector(15 downto 0);
   signal inst1_periph_input_rd_0      : std_logic_vector(15 downto 0);
   signal inst1_periph_input_rd_1      : std_logic_vector(15 downto 0);
   signal inst1_periph_output_ovrd_0   : std_logic_vector(15 downto 0);
   signal inst1_periph_output_val_0    : std_logic_vector(15 downto 0);
   signal inst1_periph_output_ovrd_1   : std_logic_vector(15 downto 0);
   signal inst1_periph_output_val_1    : std_logic_vector(15 downto 0);

   -- inst5
   signal inst5_gpio_in                : std_logic_vector(g_N_GPIO - 1 downto 0);
   signal inst5_mux_sel                : std_logic_vector(g_N_GPIO - 1 downto 0);
   signal inst5_dir_0                  : std_logic_vector(g_N_GPIO - 1 downto 0);
   signal inst5_dir_1                  : std_logic_vector(g_N_GPIO - 1 downto 0);
   signal inst5_out_val_0              : std_logic_vector(g_N_GPIO - 1 downto 0);
   signal inst5_out_val_1              : std_logic_vector(g_N_GPIO - 1 downto 0);

begin

   -- ----------------------------------------------------------------------------
   -- Alive instance
   -- Simple counter to toggle output
   -- ----------------------------------------------------------------------------
   inst0_alive : entity work.alive
      port map (
         CLK     => CLK,
         RESET_N => RESET_N,
         BEAT    => inst0_beat
      );

   inst1_board_gpio_rd_proc : process (inst5_gpio_in) is
   begin

      inst1_board_gpio_rd                        <= (others => '0');
      inst1_board_gpio_rd(g_N_GPIO - 1 downto 0) <= inst5_gpio_in;

   end process inst1_board_gpio_rd_proc;

   inst1_periph_input_rd_0 <= (others => '0');
   inst1_periph_input_rd_1 <= (others => '0');

   -- ----------------------------------------------------------------------------
   -- FPGA_LED1_cntrl instance
   -- Blinking indicates presence of TCXO clock.
   -- Colour indicates status of FPGA PLLs that are used for LMS digital interface clocking:
   -- Green - both PLLs are locked; Red/Green - at least one -- PLL is not locked.
   -- ----------------------------------------------------------------------------
   inst2_fpga_led1_cntrl : entity work.fpga_led_ctrl
      port map (
         -- input ports
         LED_R_IN => LED1_R_IN,
         LED_G_IN => inst0_beat,
         LED_CTRL => LED1_CTRL,
         -- output ports
         LED_R => LED1_R,
         LED_G => LED1_G
      );

   -- ----------------------------------------------------------------------------
   -- FPGA_LED2_ctrl instance
   -- No light - TCXO is controlled from DAC
   -- Red - TCXO is controlled from phase detector and is not locked to external reference clock,
   -- Green - TCXO is controlled from phase detector and is -- locked to external reference clock
   -- ----------------------------------------------------------------------------
   inst3_fpga_led2_ctrl : entity work.fpga_led2_ctrl
      port map (
         CLK        => LED2_CLK,
         RESET_N    => RESET_N,
         ADF_MUXOUT => LED2_ADF_MUXOUT,
         DAC_SS     => LED2_DAC_SS,
         ADF_SS     => LED2_ADF_SS,
         LED_CTRL   => LED2_CTRL,
         LED_G      => LED2_G,
         LED_R      => LED2_R
      );

   -- ----------------------------------------------------------------------------
   -- FX3_LED_ctrl instance
   -- USB3.0 (FX3) controller, slave FIFO (GPIF) interface module and NIOS CPU activity indication:
   -- Green - idle, Red - busy.
   -- ----------------------------------------------------------------------------
   inst4_fx3_led_ctrl : entity work.fx3_led_ctrl
      port map (
         CTRL_LED_G => LED3_G_IN,
         CTRL_LED_R => LED3_R_IN,
         HW_VER     => LED3_HW_VER,
         LED_CTRL   => LED3_CTRL,
         LED_G      => LED3_G,
         LED_R      => LED3_R
      );

   -- ----------------------------------------------------------------------------
   -- gpio_ctrl_top instance
   -- ----------------------------------------------------------------------------
   inst5_gpio_ctrl_top : entity work.gpio_ctrl_top
      generic map (
         g_BUS_WIDTH => g_N_GPIO
      )
      port map (
         GPIO      => GPIO,
         GPIO_IN   => inst5_gpio_in,
         MUX_SEL   => inst5_mux_sel,
         DIR_0     => GPIO_DIR,
         DIR_1     => inst5_dir_1,
         OUT_VAL_0 => GPIO_OUT_VAL,
         OUT_VAL_1 => inst5_out_val_1

      );

   inst5_mux_sel   <= from_periphcfg.BOARD_GPIO_OVRD(g_N_GPIO - 1 downto 0);
   inst5_dir_1     <= from_periphcfg.BOARD_GPIO_DIR(g_N_GPIO - 1 downto 0);
   inst5_out_val_1 <= from_periphcfg.BOARD_GPIO_VAL(g_N_GPIO - 1 downto 0);

   -- ----------------------------------------------------------------------------
   -- Output ports
   -- ----------------------------------------------------------------------------

   FAN_CTRL_OUT <= FAN_SENS_IN when from_periphcfg.PERIPH_OUTPUT_OVRD_0(0) = '0' else
                   from_periphcfg.PERIPH_OUTPUT_VAL_0(0);

   GPIO_RD_VAL <= inst5_gpio_in;

   to_periphcfg_proc : process (inst5_gpio_in) is
   begin

      to_periphcfg.BOARD_GPIO_RD                        <= (others => '0');
      to_periphcfg.BOARD_GPIO_RD(g_N_GPIO - 1 downto 0) <= inst5_gpio_in;

   end process to_periphcfg_proc;

   to_periphcfg_proc2 : process (FAN_SENS_IN) is
   begin

      to_periphcfg.PERIPH_INPUT_RD_0    <= (others => '0');
      to_periphcfg.PERIPH_INPUT_RD_0(0) <= FAN_SENS_IN;

   end process to_periphcfg_proc2;

   to_periphcfg.PERIPH_INPUT_RD_1 <= (others => '0');

end architecture arch;


