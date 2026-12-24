-- ----------------------------------------------------------------------------
-- FILE:          delay_ctrl_top.vhd
-- DESCRIPTION:   top control module for delay control for LMS7002 DIQ interface
-- DATE:          April 03, 2022
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity delay_ctrl_top is
   port (
      CLK               : in    std_logic;
      RESET_N           : in    std_logic;
      --
      DELAY_EN          : in    std_logic;
      DELAY_SEL         : in    std_logic_vector(1 downto 0); -- 0 FCLK1, 1 - TX_DIQ(not supported), 2 - FLCK2(not supported), 3 - RX_DIQ
      DELAY_DIR         : in    std_logic;
      DELAY_MODE        : in    std_logic;                    -- 0 - manual(not supported), 1 - auto
      DELAY_DONE        : out   std_logic;
      DELAY_ERROR       : out   std_logic;
      -- signals from sample compare module (required for automatic phase searching)
      SMPL_CMP_EN       : out   std_logic;
      SMPL_CMP_DONE     : in    std_logic;
      SMPL_CMP_ERROR    : in    std_logic;
      SMPL_CMP_CNT      : out   std_logic_vector(15 downto 0);

      DELAYF_LOADN      : out   std_logic;
      DELAYF_MOVE       : out   std_logic;
      DELAYF_DIRECTION  : out   std_logic
   );
end entity delay_ctrl_top;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of delay_ctrl_top is

   -- declare signals,  components here

   signal inst0_delayf_ctrl_en      : std_logic;
   signal inst0_delayf_ctrl_ndelay  : std_logic_vector(7 downto 0);
   signal inst0_delayf_ctrl_dir     : std_logic;

   signal inst2_busy                : std_logic;
   signal inst2_done                : std_logic;

begin

   -- ----------------------------------------------------------------------------
   -- FSM
   -- ----------------------------------------------------------------------------
   inst0_delay_ctrl_fsm : entity work.delay_ctrl_fsm
      port map (
         CLK     => CLK,
         RESET_N => RESET_N,

         DELAY_EN    => DELAY_EN,
         DELAY_SEL   => DELAY_SEL,
         DELAY_DIR   => DELAY_DIR,
         DELAY_MODE  => DELAY_MODE,
         DELAY_DONE  => DELAY_DONE,
         DELAY_ERROR => DELAY_ERROR,
         -- signals from sample compare module (required for automatic phase searching)
         SMPL_CMP_EN    => SMPL_CMP_EN,
         SMPL_CMP_DONE  => SMPL_CMP_DONE,
         SMPL_CMP_ERROR => SMPL_CMP_ERROR,
         SMPL_CMP_CNT   => SMPL_CMP_CNT,

         DELAYF_CTRL_EN     => inst0_delayf_ctrl_en,
         DELAYF_CTRL_BUSY   => inst2_busy,
         DELAYF_CTRL_DONE   => inst2_done,
         DELAYF_CTRL_NDELAY => inst0_delayf_ctrl_ndelay,
         DELAYF_CTRL_DIR    => inst0_delayf_ctrl_dir
      );

   inst2_delayf_ctrl : entity work.delayf_ctrl
      port map (
         CLK     => CLK,
         RESET_N => RESET_N,
         EN      => inst0_delayf_ctrl_en,
         BUSY    => inst2_busy,
         DONE    => inst2_done,
         NDELAY  => inst0_delayf_ctrl_ndelay,
         UPDOWN  => inst0_delayf_ctrl_dir,
         -- delayf ports
         DELAYF_LOADN     => DELAYF_LOADN,
         DELAYF_MOVE      => DELAYF_MOVE,
         DELAYF_DIRECTION => DELAYF_DIRECTION
      );

end architecture arch;


