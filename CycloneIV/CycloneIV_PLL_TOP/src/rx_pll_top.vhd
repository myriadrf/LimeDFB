----------------------------------------------------------------------------
-- FILE: rx_pll_top.vhd
-- DESCRIPTION:top file for rx_pll modules
-- DATE:Jan 27, 2016
-- AUTHOR(s):Lime Microsystems
-- REVISIONS:
----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library altera_mf;
use altera_mf.altera_mf_components.all;

----------------------------------------------------------------------------
-- Entity declaration
----------------------------------------------------------------------------

entity rx_pll_top is
   generic (
      g_BANDWIDTH_TYPE          : string    := "AUTO";
      g_CLK0_DIVIDE_BY          : natural   := 1;
      g_CLK0_DUTY_CYCLE         : natural   := 50;
      g_CLK0_MULTIPLY_BY        : natural   := 1;
      g_CLK0_PHASE_SHIFT        : string    := "0";
      g_CLK1_DIVIDE_BY          : natural   := 1;
      g_CLK1_DUTY_CYCLE         : natural   := 50;
      g_CLK1_MULTIPLY_BY        : natural   := 1;
      g_CLK1_PHASE_SHIFT        : string    := "0";
      g_COMPENSATE_CLOCK        : string    := "CLK1";
      g_INCLK0_INPUT_FREQUENCY  : natural   := 6250;
      g_INTENDED_DEVICE_FAMILY  : string    := "Cyclone IV E";
      g_OPERATION_MODE          : string    := "SOURCE_SYNCHRONOUS";
      g_SCAN_CHAIN_MIF_FILE     : string    := "ip/pll/pll.mif";
      g_DRCT_C0_NDLY            : integer   := 1;
      g_DRCT_C1_NDLY            : integer   := 2;
      -- auto phase search: final phase = window centre + ps_bias steps (search direction)
      g_PS_BIAS                 : natural   := 0
   );
   port (
      -- PLL input
      PLL_INCLK         : in    std_logic;
      PLL_ARESET        : in    std_logic;
      PLL_LOGIC_RESET_N : in    std_logic;
      INV_C0            : in    std_logic;
      C0                : out   std_logic;                     -- muxed clock output
      C1                : out   std_logic;                     -- muxed clock output
      PLL_LOCKED        : out   std_logic;
      -- Bypass control
      CLK_ENA           : in    std_logic_vector(1 downto 0);  -- clock output enable
      DRCT_CLK_EN       : in    std_logic_vector(1 downto 0);  -- 1- Direct clk, 0 - PLL clocks
      -- Reconfiguration ports
      RCNFG_CLK         : in    std_logic;
      RCNFIG_ARESET     : in    std_logic;
      RCNFIG_EN         : in    std_logic;
      RCNFIG_DATA       : in    std_logic_vector(143 downto 0);
      RCNFIG_STATUS     : out   std_logic;
      -- Dynamic phase shift ports
      DYNPS_MODE        : in    std_logic;                     -- 0 - manual, 1 - auto
      DYNPS_ARESET_N    : in    std_logic;
      DYNPS_EN          : in    std_logic;
      DYNPS_TST         : in    std_logic;
      DYNPS_DIR         : in    std_logic;
      DYNPS_CNT_SEL     : in    std_logic_vector(2 downto 0);
      -- max phase steps in auto mode, phase steps to shift in manual mode
      DYNPS_PHASE       : in    std_logic_vector(9 downto 0);
      DYNPS_STEP_SIZE   : in    std_logic_vector(9 downto 0);
      DYNPS_BUSY        : out   std_logic;
      DYNPS_DONE        : out   std_logic;
      DYNPS_STATUS      : out   std_logic;
      -- signals from sample compare module (required for automatic phase searching)
      SMPL_CMP_EN       : out   std_logic;
      SMPL_CMP_DONE     : in    std_logic;
      SMPL_CMP_ERROR    : in    std_logic;
      DYNPS_DBG         : out   std_logic_vector(31 downto 0); -- last auto search result (pll_ps_fsm ps_dbg)
      -- Overall configuration PLL status
      BUSY              : out   std_logic
   );
end entity rx_pll_top;

----------------------------------------------------------------------------
-- Architecture
----------------------------------------------------------------------------

architecture arch of rx_pll_top is

   -- declare signals,  components here
   signal pll_areset_n                 : std_logic;
   signal pll_inclk_global             : std_logic;

   signal c0_global                    : std_logic;
   signal c1_global                    : std_logic;

   signal rcnfig_en_sync               : std_logic;
   signal rcnfig_data_sync             : std_logic_vector(143 downto 0);
   signal rcnfig_areset_sync           : std_logic;

   signal dynps_areset_n_sync          : std_logic;
   signal dynps_en_sync                : std_logic;
   signal dynps_dir_sync               : std_logic;
   signal dynps_cnt_sel_sync           : std_logic_vector(2 downto 0);
   signal dynps_phase_sync             : std_logic_vector(9 downto 0);
   signal dynps_step_size_sync         : std_logic_vector(9 downto 0);
   signal rcnfig_en_sync_scanclk       : std_logic;
   signal dynps_mode_sync              : std_logic;
   signal dynps_tst_sync               : std_logic;

   signal smpl_cmp_done_sync           : std_logic;
   signal smpl_cmp_error_sync          : std_logic;

   -- inst0
   signal inst0_wr_rom                 : std_logic;
   signal inst0_reconfig               : std_logic;
   signal inst0_config_data            : std_logic;
   -- inst1
   signal inst1_busy                   : std_logic;
   signal inst1_pll_areset             : std_logic;
   signal inst1_pll_configupdate       : std_logic;
   signal inst1_pll_scanclk            : std_logic;
   signal inst1_pll_scanclkena         : std_logic;
   signal inst1_pll_scandata           : std_logic;
   -- reconfig module -> PLL scan interface, registered (see scan_pipe)
   signal pll_areset_q                 : std_logic := '0';
   signal pll_configupdate_q           : std_logic := '0';
   signal pll_scanclkena_q             : std_logic := '0';
   signal pll_scandata_q               : std_logic := '0';
   signal inst1_rom_address_out        : std_logic_vector(7 downto 0);
   signal inst1_write_rom_ena          : std_logic;
   signal inst1_pll_areset_in          : std_logic;
   -- inst2
   signal inst2_pll_phasestep          : std_logic;
   signal inst2_ps_status              : std_logic;
   signal inst2_ps_busy                : std_logic;
   signal inst2_ps_done                : std_logic;
   signal inst2_pll_reset_req          : std_logic;
   signal inst2_pll_phasecounterselect : std_logic_vector(2 downto 0);
   signal inst2_pll_phaseupdown        : std_logic;

   -- inst3
   signal inst3_inclk                  : std_logic_vector(1 downto 0);
   signal inst3_clk                    : std_logic_vector(4 downto 0);
   signal inst3_locked                 : std_logic;
   signal inst3_locked_scanclk         : std_logic;
   signal inst3_phasedone              : std_logic;
   signal inst3_scandataout            : std_logic;
   signal inst3_scandone               : std_logic;

   -- isnt4
   signal inst4_rcfig_complete         : std_logic;

   -- inst5
   signal inst5_c0_pol_h               : std_logic_vector(0 downto 0);
   signal inst5_c0_pol_l               : std_logic_vector(0 downto 0);
   signal inst5_dataout                : std_logic_vector(0 downto 0);

   signal drct_c0_dly_chain            : std_logic_vector(g_DRCT_C0_NDLY - 1 downto 0);
   signal drct_c1_dly_chain            : std_logic_vector(g_DRCT_C1_NDLY - 1 downto 0);

   signal c0_mux, c1_mux               : std_logic;
   signal locked_mux                   : std_logic;

   component clkctrl is
      port (
         INCLK  : in    std_logic := '0'; --  altclkctrl_input.inclk
         ENA    : in    std_logic := '0'; --                  .ena
         OUTCLK : out   std_logic         -- altclkctrl_output.outclk
      );
   end component clkctrl;

   -- vsg_off generic_020 (vendor component, keep its generic names)
   component altpll is
      generic (
         BANDWIDTH_TYPE           : string;
         CLK0_DIVIDE_BY           : natural;
         CLK0_DUTY_CYCLE          : natural;
         CLK0_MULTIPLY_BY         : natural;
         CLK0_PHASE_SHIFT         : string;
         CLK1_DIVIDE_BY           : natural;
         CLK1_DUTY_CYCLE          : natural;
         CLK1_MULTIPLY_BY         : natural;
         CLK1_PHASE_SHIFT         : string;
         COMPENSATE_CLOCK         : string;
         INCLK0_INPUT_FREQUENCY   : natural;
         INTENDED_DEVICE_FAMILY   : string;
         LPM_HINT                 : string;
         LPM_TYPE                 : string;
         OPERATION_MODE           : string;
         PLL_TYPE                 : string;
         PORT_ACTIVECLOCK         : string;
         PORT_ARESET              : string;
         PORT_CLKBAD0             : string;
         PORT_CLKBAD1             : string;
         PORT_CLKLOSS             : string;
         PORT_CLKSWITCH           : string;
         PORT_CONFIGUPDATE        : string;
         PORT_FBIN                : string;
         PORT_INCLK0              : string;
         PORT_INCLK1              : string;
         PORT_LOCKED              : string;
         PORT_PFDENA              : string;
         PORT_PHASECOUNTERSELECT  : string;
         PORT_PHASEDONE           : string;
         PORT_PHASESTEP           : string;
         PORT_PHASEUPDOWN         : string;
         PORT_PLLENA              : string;
         PORT_SCANACLR            : string;
         PORT_SCANCLK             : string;
         PORT_SCANCLKENA          : string;
         PORT_SCANDATA            : string;
         PORT_SCANDATAOUT         : string;
         PORT_SCANDONE            : string;
         PORT_SCANREAD            : string;
         PORT_SCANWRITE           : string;
         PORT_CLK0                : string;
         PORT_CLK1                : string;
         PORT_CLK2                : string;
         PORT_CLK3                : string;
         PORT_CLK4                : string;
         PORT_CLK5                : string;
         PORT_CLKENA0             : string;
         PORT_CLKENA1             : string;
         PORT_CLKENA2             : string;
         PORT_CLKENA3             : string;
         PORT_CLKENA4             : string;
         PORT_CLKENA5             : string;
         PORT_EXTCLK0             : string;
         PORT_EXTCLK1             : string;
         PORT_EXTCLK2             : string;
         PORT_EXTCLK3             : string;
         SELF_RESET_ON_LOSS_LOCK  : string;
         WIDTH_CLOCK              : natural;
         WIDTH_PHASECOUNTERSELECT : natural;
         SCAN_CHAIN_MIF_FILE      : string
      );
      port (
         ARESET               : in    std_logic;
         CONFIGUPDATE         : in    std_logic;
         INCLK                : in    std_logic_vector (1 downto 0);
         PFDENA               : in    std_logic;
         PHASECOUNTERSELECT   : in    std_logic_vector (2 downto 0);
         PHASESTEP            : in    std_logic;
         PHASEUPDOWN          : in    std_logic;
         SCANCLK              : in    std_logic;
         SCANCLKENA           : in    std_logic;
         SCANDATA             : in    std_logic;
         CLK                  : out   std_logic_vector (4 downto 0);
         LOCKED               : out   std_logic;
         PHASEDONE            : out   std_logic;
         SCANDATAOUT          : out   std_logic;
         SCANDONE             : out   std_logic
      );
   end component altpll;

-- vsg_on generic_020

begin

   pll_areset_n <= not PLL_ARESET;

   ----------------------------------------------------------------------------
   -- Synchronization registers
   ----------------------------------------------------------------------------
   inst_sync_reg0 : entity work.sync_reg
      port map (
         CLK      => RCNFG_CLK,
         RESET_N  => PLL_LOGIC_RESET_N,
         ASYNC_IN => RCNFIG_EN,
         SYNC_OUT => rcnfig_en_sync
      );

   inst_sync_reg1 : entity work.sync_reg
      port map (
         CLK      => inst1_pll_scanclk,
         RESET_N  => PLL_LOGIC_RESET_N,
         ASYNC_IN => DYNPS_EN,
         SYNC_OUT => dynps_en_sync
      );

   inst_sync_reg2 : entity work.sync_reg
      port map (
         CLK      => inst1_pll_scanclk,
         RESET_N  => PLL_LOGIC_RESET_N,
         ASYNC_IN => DYNPS_DIR,
         SYNC_OUT => dynps_dir_sync
      );

   inst_sync_reg3 : entity work.sync_reg
      port map (
         CLK      => inst1_pll_scanclk,
         RESET_N  => PLL_LOGIC_RESET_N,
         ASYNC_IN => RCNFIG_EN,
         SYNC_OUT => rcnfig_en_sync_scanclk
      );

   inst_sync_reg4 : entity work.sync_reg
      port map (
         CLK      => inst1_pll_scanclk,
         RESET_N  => PLL_LOGIC_RESET_N,
         ASYNC_IN => DYNPS_MODE,
         SYNC_OUT => dynps_mode_sync
      );

   inst_sync_reg5 : entity work.sync_reg
      port map (
         CLK      => inst1_pll_scanclk,
         RESET_N  => PLL_LOGIC_RESET_N,
         ASYNC_IN => SMPL_CMP_DONE,
         SYNC_OUT => smpl_cmp_done_sync
      );

   inst_sync_reg6 : entity work.sync_reg
      port map (
         CLK      => inst1_pll_scanclk,
         RESET_N  => PLL_LOGIC_RESET_N,
         ASYNC_IN => SMPL_CMP_ERROR,
         SYNC_OUT => smpl_cmp_error_sync
      );

   inst_sync_reg7 : entity work.sync_reg
      port map (
         CLK      => inst1_pll_scanclk,
         RESET_N  => PLL_LOGIC_RESET_N,
         ASYNC_IN => DYNPS_ARESET_N,
         SYNC_OUT => dynps_areset_n_sync
      );

   inst_sync_reg8 : entity work.sync_reg
      port map (
         CLK      => RCNFG_CLK,
         RESET_N  => PLL_LOGIC_RESET_N,
         ASYNC_IN => RCNFIG_ARESET,
         SYNC_OUT => rcnfig_areset_sync
      );

   inst_sync_reg9 : entity work.sync_reg
      port map (
         CLK      => inst1_pll_scanclk,
         RESET_N  => PLL_LOGIC_RESET_N,
         ASYNC_IN => DYNPS_TST,
         SYNC_OUT => dynps_tst_sync
      );

   inst_sync_reg10 : entity work.sync_reg
      port map (
         CLK      => inst1_pll_scanclk,
         RESET_N  => PLL_LOGIC_RESET_N,
         ASYNC_IN => inst3_locked,
         SYNC_OUT => inst3_locked_scanclk
      );

   inst_bus_sync_reg0 : entity work.bus_sync_reg
      generic map (
         g_BUS_WIDTH => 144
      )
      port map (
         CLK      => RCNFG_CLK,
         RESET_N  => PLL_LOGIC_RESET_N,
         ASYNC_IN => RCNFIG_DATA,
         SYNC_OUT => rcnfig_data_sync
      );

   inst_bus_sync_reg1 : entity work.bus_sync_reg
      generic map (
         g_BUS_WIDTH => 3
      )
      port map (
         CLK      => inst1_pll_scanclk,
         RESET_N  => PLL_LOGIC_RESET_N,
         ASYNC_IN => DYNPS_CNT_SEL,
         SYNC_OUT => dynps_cnt_sel_sync
      );

   inst_bus_sync_reg2 : entity work.bus_sync_reg
      generic map (
         g_BUS_WIDTH => 10
      )
      port map (
         CLK      => inst1_pll_scanclk,
         RESET_N  => PLL_LOGIC_RESET_N,
         ASYNC_IN => DYNPS_PHASE,
         SYNC_OUT => dynps_phase_sync
      );

   inst_bus_sync_reg3 : entity work.bus_sync_reg
      generic map (
         g_BUS_WIDTH => 10
      )
      port map (
         CLK      => inst1_pll_scanclk,
         RESET_N  => PLL_LOGIC_RESET_N,
         ASYNC_IN => DYNPS_STEP_SIZE,
         SYNC_OUT => dynps_step_size_sync
      );

   ----------------------------------------------------------------------------
   -- pll_reconfig_module controller instance
   ----------------------------------------------------------------------------
   inst0_config_ctrl : entity work.config_ctrl
      port map (
         CLK         => RCNFG_CLK,
         RST         => rcnfig_areset_sync,
         BUSY        => inst1_busy,
         ADDR        => inst1_rom_address_out,
         RD_DATA     => inst1_write_rom_ena,
         SPI_DATA    => rcnfig_data_sync,
         EN_CONFIG   => rcnfig_en_sync,
         EN_CLK      => open,
         WR_ROM      => inst0_wr_rom,
         RECONFIG    => inst0_reconfig,
         CONFIG_DATA => inst0_config_data
      );

   ----------------------------------------------------------------------------
   -- pll_reconfig_module instance
   ----------------------------------------------------------------------------
   inst1_pll_areset_in <= PLL_ARESET or inst2_pll_reset_req;

   inst1_pll_reconfig_module : entity work.pll_reconfig_module
      port map (
         CLOCK             => RCNFG_CLK,
         COUNTER_PARAM     => (others => '0'),
         COUNTER_TYPE      => (others => '0'),
         DATA_IN           => (others => '0'),
         PLL_ARESET_IN     => inst1_pll_areset_in,
         PLL_SCANDATAOUT   => inst3_scandataout,
         PLL_SCANDONE      => inst3_scandone,
         READ_PARAM        => '0',
         RECONFIG          => inst0_reconfig,
         RESET             => rcnfig_areset_sync,
         RESET_ROM_ADDRESS => '0',
         ROM_DATA_IN       => inst0_config_data,
         WRITE_FROM_ROM    => inst0_wr_rom,
         WRITE_PARAM       => '0',
         BUSY              => inst1_busy,
         DATA_OUT          => open,
         PLL_ARESET        => inst1_pll_areset,
         PLL_CONFIGUPDATE  => inst1_pll_configupdate,
         PLL_SCANCLK       => inst1_pll_scanclk,
         PLL_SCANCLKENA    => inst1_pll_scanclkena,
         PLL_SCANDATA      => inst1_pll_scandata,
         ROM_ADDRESS_OUT   => inst1_rom_address_out,
         WRITE_ROM_ENA     => inst1_write_rom_ena
      );

   ----------------------------------------------------------------------------
   -- Dynamic phase shift controller instance
   ----------------------------------------------------------------------------
   -- pll_ps_cntrl_inst2 : entity work.pll_ps_cntrl
   --   port map(
   --      clk               => inst1_pll_scanclk,
   --      reset_n           => pll_areset_n,
   --      phase             => dynps_phase_sync,
   --      ps_en             => dynps_en_sync,
   --      ph_done           => inst3_phasedone,
   --      pll_locked        => inst3_locked,
   --      pll_reconfig      => rcnfig_en_sync_scanclk,
   --      ph_step           => inst2_pll_phasestep,
   --      ps_status         => inst2_ps_status,
   --      psen_cnt_out      => open
   --      );

   inst2_pll_ps_top : entity work.pll_ps_top
      generic map (
         g_BIAS => g_PS_BIAS
      )
      port map (
         CLK     => inst1_pll_scanclk,
         RESET_N => dynps_areset_n_sync,
         -- module control ports
         PS_EN        => dynps_en_sync,
         PS_MODE      => dynps_mode_sync,
         PS_TST       => dynps_tst_sync,
         PS_CNT       => dynps_cnt_sel_sync,
         PS_UPDWN     => dynps_dir_sync,
         PS_PHASE     => dynps_phase_sync,
         PS_STEP_SIZE => dynps_step_size_sync,
         PS_BUSY      => inst2_ps_busy,
         PS_DONE      => inst2_ps_done,
         PS_STATUS    => inst2_ps_status,
         -- pll ports
         PLL_PHASECOUNTERSELECT => inst2_pll_phasecounterselect,
         PLL_PHASEUPDOWN        => inst2_pll_phaseupdown,
         PLL_PHASESTEP          => inst2_pll_phasestep,
         PLL_PHASEDONE          => inst3_phasedone,
         PLL_LOCKED             => inst3_locked_scanclk,
         PLL_RECONFIG           => rcnfig_en_sync_scanclk,
         PLL_RESET_REQ          => inst2_pll_reset_req,
         -- sample compare module
         SMPL_CMP_EN    => SMPL_CMP_EN,
         SMPL_CMP_DONE  => smpl_cmp_done_sync,
         SMPL_CMP_ERROR => smpl_cmp_error_sync,
         PS_DBG         => DYNPS_DBG

      );

   inst3_inclk <= '0' & PLL_INCLK;
   ----------------------------------------------------------------------------
   -- PLL instance
   ----------------------------------------------------------------------------
   inst3_altpll : altpll
      generic map (
         BANDWIDTH_TYPE           => g_BANDWIDTH_TYPE,
         CLK0_DIVIDE_BY           => g_CLK0_DIVIDE_BY,
         CLK0_DUTY_CYCLE          => g_CLK0_DUTY_CYCLE,
         CLK0_MULTIPLY_BY         => g_CLK0_MULTIPLY_BY,
         CLK0_PHASE_SHIFT         => g_CLK0_PHASE_SHIFT,
         CLK1_DIVIDE_BY           => g_CLK1_DIVIDE_BY,
         CLK1_DUTY_CYCLE          => g_CLK1_DUTY_CYCLE,
         CLK1_MULTIPLY_BY         => g_CLK1_MULTIPLY_BY,
         CLK1_PHASE_SHIFT         => g_CLK1_PHASE_SHIFT,
         COMPENSATE_CLOCK         => g_COMPENSATE_CLOCK,
         INCLK0_INPUT_FREQUENCY   => g_INCLK0_INPUT_FREQUENCY,
         INTENDED_DEVICE_FAMILY   => g_INTENDED_DEVICE_FAMILY,
         LPM_HINT                 => "CBX_MODULE_PREFIX=pll",
         LPM_TYPE                 => "altpll",
         OPERATION_MODE           => g_OPERATION_MODE,
         PLL_TYPE                 => "AUTO",
         PORT_ACTIVECLOCK         => "PORT_UNUSED",
         PORT_ARESET              => "PORT_USED",
         PORT_CLKBAD0             => "PORT_UNUSED",
         PORT_CLKBAD1             => "PORT_UNUSED",
         PORT_CLKLOSS             => "PORT_UNUSED",
         PORT_CLKSWITCH           => "PORT_UNUSED",
         PORT_CONFIGUPDATE        => "PORT_USED",
         PORT_FBIN                => "PORT_UNUSED",
         PORT_INCLK0              => "PORT_USED",
         PORT_INCLK1              => "PORT_UNUSED",
         PORT_LOCKED              => "PORT_USED",
         PORT_PFDENA              => "PORT_USED",
         PORT_PHASECOUNTERSELECT  => "PORT_USED",
         PORT_PHASEDONE           => "PORT_USED",
         PORT_PHASESTEP           => "PORT_USED",
         PORT_PHASEUPDOWN         => "PORT_USED",
         PORT_PLLENA              => "PORT_UNUSED",
         PORT_SCANACLR            => "PORT_UNUSED",
         PORT_SCANCLK             => "PORT_USED",
         PORT_SCANCLKENA          => "PORT_USED",
         PORT_SCANDATA            => "PORT_USED",
         PORT_SCANDATAOUT         => "PORT_USED",
         PORT_SCANDONE            => "PORT_USED",
         PORT_SCANREAD            => "PORT_UNUSED",
         PORT_SCANWRITE           => "PORT_UNUSED",
         PORT_CLK0                => "PORT_USED",
         PORT_CLK1                => "PORT_USED",
         PORT_CLK2                => "PORT_UNUSED",
         PORT_CLK3                => "PORT_UNUSED",
         PORT_CLK4                => "PORT_UNUSED",
         PORT_CLK5                => "PORT_UNUSED",
         PORT_CLKENA0             => "PORT_UNUSED",
         PORT_CLKENA1             => "PORT_UNUSED",
         PORT_CLKENA2             => "PORT_UNUSED",
         PORT_CLKENA3             => "PORT_UNUSED",
         PORT_CLKENA4             => "PORT_UNUSED",
         PORT_CLKENA5             => "PORT_UNUSED",
         PORT_EXTCLK0             => "PORT_UNUSED",
         PORT_EXTCLK1             => "PORT_UNUSED",
         PORT_EXTCLK2             => "PORT_UNUSED",
         PORT_EXTCLK3             => "PORT_UNUSED",
         SELF_RESET_ON_LOSS_LOCK  => "OFF",
         WIDTH_CLOCK              => 5,
         WIDTH_PHASECOUNTERSELECT => 3,
         SCAN_CHAIN_MIF_FILE      => g_SCAN_CHAIN_MIF_FILE
      )
      port map (
         ARESET             => pll_areset_q,
         CONFIGUPDATE       => pll_configupdate_q,
         INCLK              => inst3_inclk,
         PFDENA             => '1',
         PHASECOUNTERSELECT => inst2_pll_phasecounterselect,
         PHASESTEP          => inst2_pll_phasestep,
         PHASEUPDOWN        => inst2_pll_phaseupdown,
         SCANCLK            => inst1_pll_scanclk,
         SCANCLKENA         => pll_scanclkena_q,
         SCANDATA           => pll_scandata_q,
         CLK                => inst3_clk,
         LOCKED             => inst3_locked,
         PHASEDONE          => inst3_phasedone,
         SCANDATAOUT        => inst3_scandataout,
         SCANDONE           => inst3_scandone
      );

   -- ----------------------------------------------------------------------------
   -- Reconfiguration scan interface pipeline: the reconfig module drives scandata
   -- straight from its M9K output, and the M9K -> PLL scan register path (to the PLL
   -- at the die edge) was a failing sys-clock path. scandata, scanclkena, configupdate
   -- and areset are all delayed by the same one scanclk cycle (scanclk itself is not),
   -- so their relative timing - the scan protocol - is unchanged (handbook vol.1, PLL
   -- reconfiguration steps 1-6).
   -- ----------------------------------------------------------------------------
   scan_pipe : process (inst1_pll_scanclk) is
   begin

      if rising_edge(inst1_pll_scanclk) then
         pll_areset_q       <= inst1_pll_areset;
         pll_configupdate_q <= inst1_pll_configupdate;
         pll_scanclkena_q   <= inst1_pll_scanclkena;
         pll_scandata_q     <= inst1_pll_scandata;
      end if;

   end process scan_pipe;

   inst4_pll_reconfig_status : entity work.pll_reconfig_status
      port map (
         CLK               => inst1_pll_scanclk,
         RESET_N           => pll_areset_n,
         RECONFIG_EN       => rcnfig_en_sync_scanclk,
         SCANDONE          => inst3_scandone,
         EXCLUDE_PS_STATUS => '0',
         PS_EN             => dynps_en_sync,
         PS_STATUS         => inst2_ps_status,
         RCFIG_COMPLETE    => inst4_rcfig_complete

      );

   -- ----------------------------------------------------------------------------
   -- c0 direct output lcell delay chain
   -- ----------------------------------------------------------------------------

   c0_dly_instx_gen : for i in 0 to g_DRCT_C0_NDLY - 1 generate
      -- first lcell instance

      first : if i = 0 generate

         inst_lcell0 : lcell
            port map (
               A_IN  => pll_inclk_global,
               A_OUT => drct_c0_dly_chain(i)
            );

      end generate first;

      -- rest of the lcell instance

      rest : if i > 0 generate

         inst_lcellx : lcell
            port map (
               A_IN  => drct_c0_dly_chain(i - 1),
               A_OUT => drct_c0_dly_chain(i)
            );

      end generate rest;

   end generate c0_dly_instx_gen;

   -- ----------------------------------------------------------------------------
   -- c1 direct output lcell delay chain
   -- ----------------------------------------------------------------------------

   c1_dly_instx_gen : for i in 0 to g_DRCT_C1_NDLY - 1 generate
      -- first lcell instance

      first : if i = 0 generate

         inst_lcell0 : lcell
            port map (
               A_IN  => pll_inclk_global,
               A_OUT => drct_c1_dly_chain(i)
            );

      end generate first;

      -- rest of the lcell instance

      rest : if i > 0 generate

         inst_lcellx : lcell
            port map (
               A_IN  => drct_c1_dly_chain(i - 1),
               A_OUT => drct_c1_dly_chain(i)
            );

      end generate rest;

   end generate c1_dly_instx_gen;

   -- ----------------------------------------------------------------------------
   -- c0 clk MUX
   -- ----------------------------------------------------------------------------
   c0_mux <= inst3_clk(0) when DRCT_CLK_EN(0) = '0' else
             drct_c0_dly_chain(g_DRCT_C0_NDLY - 1);

   -- ----------------------------------------------------------------------------
   -- c1 clk MUX
   -- ----------------------------------------------------------------------------
   c1_mux <= inst3_clk(1) when DRCT_CLK_EN(1) = '0' else
             drct_c1_dly_chain(g_DRCT_C1_NDLY - 1);

   locked_mux <= pll_areset_n when (DRCT_CLK_EN(0) = '1' or DRCT_CLK_EN(1) = '1') else
                 inst3_locked;

   inst5_c0_pol_h(0) <= not INV_C0;
   inst5_c0_pol_l(0) <= INV_C0;

   -- ----------------------------------------------------------------------------
   -- DDR output buffer
   -- ----------------------------------------------------------------------------
   inst5_altddio_out_component : altddio_out
      generic map (
         EXTEND_OE_DISABLE      => "OFF",
         INTENDED_DEVICE_FAMILY => g_INTENDED_DEVICE_FAMILY,
         INVERT_OUTPUT          => "OFF",
         LPM_HINT               => "UNUSED",
         LPM_TYPE               => "altddio_out",
         OE_REG                 => "UNREGISTERED",
         POWER_UP_HIGH          => "OFF",
         WIDTH                  => 1
      )
      port map (
         ACLR     => '0',
         DATAIN_H => inst5_c0_pol_h,
         DATAIN_L => inst5_c0_pol_l,
         OUTCLOCK => c0_global,
         DATAOUT  => inst5_dataout
      );

   -- ----------------------------------------------------------------------------
   -- Clock control buffers
   -- ----------------------------------------------------------------------------
   inst6_clkctrl : clkctrl
      port map (
         INCLK  => PLL_INCLK,
         ENA    => '1',
         OUTCLK => pll_inclk_global
      );

   inst7_clkctrl : clkctrl
      port map (
         INCLK  => c0_mux,
         ENA    => CLK_ENA(0),
         OUTCLK => c0_global
      );

   inst8_clkctrl : clkctrl
      port map (
         INCLK  => c1_mux,
         ENA    => CLK_ENA(1),
         OUTCLK => c1_global
      );

   -- ----------------------------------------------------------------------------
   -- To output ports
   -- ----------------------------------------------------------------------------
   C0            <= inst5_dataout(0);
   C1            <= c1_global;
   PLL_LOCKED    <= locked_mux;
   RCNFIG_STATUS <= inst4_rcfig_complete;
   DYNPS_DONE    <= inst2_ps_done;
   DYNPS_STATUS  <= inst2_ps_status;
   BUSY          <= inst1_busy or inst2_ps_status;

end architecture arch;





