-- ----------------------------------------------------------------------------
-- FILE:          pll_ps_top.vhd
-- DESCRIPTION:   describe file
-- DATE:          4:31 PM Friday, January 12, 2018
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES: in auto mode pll_ps_fsm automatically adjust C1 output clock phase
-- to get correct samples from external interface (checking is done trough
-- smpl_cmp module)
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity pll_ps_top is
   generic (
      g_BIAS                        : natural := 0  -- see pll_ps_fsm
   );
   port (
      CLK                           : in    std_logic;
      RESET_N                       : in    std_logic;
      -- module control ports
      PS_EN                         : in    std_logic;                     -- rising edge triggers dynamic phase shift
      PS_MODE                       : in    std_logic;                     -- 0 - manual, 1 - auto
      PS_TST                        : in    std_logic;
      PS_CNT                        : in    std_logic_vector(2 downto 0);
      -- 000 - ALL, 001 -   M, 010 - C0,
      -- 011 -  C1, 100 -  C2, 101 - C3,
      -- 110 -  C4
      PS_UPDWN                      : in    std_logic;                     -- 1- UP, 0 - DOWN
      PS_PHASE                      : in    std_logic_vector(9 downto 0);  -- phase value in steps
      PS_STEP_SIZE                  : in    std_logic_vector(9 downto 0);
      PS_BUSY                       : out   std_logic;
      PS_DONE                       : out   std_logic;
      PS_STATUS                     : out   std_logic;
      -- pll ports
      PLL_PHASECOUNTERSELECT        : out   std_logic_vector(2 downto 0);
      PLL_PHASEUPDOWN               : out   std_logic;
      PLL_PHASESTEP                 : out   std_logic;
      PLL_PHASEDONE                 : in    std_logic;
      PLL_LOCKED                    : in    std_logic;
      PLL_RECONFIG                  : in    std_logic;
      PLL_RESET_REQ                 : out   std_logic;
      -- sample compare module
      SMPL_CMP_EN                   : out   std_logic;
      SMPL_CMP_DONE                 : in    std_logic;
      SMPL_CMP_ERROR                : in    std_logic;
      PS_DBG                        : out   std_logic_vector(31 downto 0)  -- see pll_ps_fsm
   );
end entity pll_ps_top;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of pll_ps_top is

   -- declare signals,  components here

   signal ps_tst_reg                : std_logic;
   signal ps_en_reg                 : std_logic;
   -- inst 0
   signal inst0_ph_step             : std_logic;
   signal inst0_ps_status           : std_logic;
   signal inst0_busy                : std_logic;

   -- isnt1
   signal inst1_ps_en               : std_logic;
   signal inst1_ps_done             : std_logic;
   signal inst1_ps_status           : std_logic;
   signal inst1_ps_ctrl_phase       : std_logic_vector(9 downto 0);
   signal inst1_ps_ctrl_en          : std_logic;
   signal inst1_smpl_cmp_en         : std_logic;
   signal inst1_pll_reset_req       : std_logic;
   signal inst1_ps_ctrl_cnt         : std_logic_vector(2 downto 0);
   signal inst1_ps_ctrl_updown      : std_logic;

   signal ps_en_tst                 : std_logic;
   signal ps_disable_cnt            : unsigned(7 downto 0);

   type t_STATE is (IDLE, CHECK_MODE, PS_ENABLE, PS_DISABLE);

   signal current_state, next_state : t_STATE;

begin

   -- ----------------------------------------------------------------------------
   -- Input registers
   -- ----------------------------------------------------------------------------
   ps_tst_reg_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         ps_tst_reg <= '0';
         ps_en_reg  <= '0';
      elsif (CLK'event and CLK = '1') then
         ps_tst_reg <= PS_TST;
         ps_en_reg  <= PS_EN;
      end if;

   end process ps_tst_reg_proc;

   -- ----------------------------------------------------------------------------
   -- state machine for testing
   -- ----------------------------------------------------------------------------
   fsm_f : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         current_state <= IDLE;
      elsif (CLK'event and CLK = '1') then
         current_state <= next_state;
      end if;

   end process fsm_f;

   -- ----------------------------------------------------------------------------
   -- state machine combo for testing
   -- ----------------------------------------------------------------------------
   fsm : process (current_state, PS_TST, ps_en_reg, PS_EN, inst1_ps_done, ps_disable_cnt,
                  inst1_ps_status) is
   begin

      next_state <= current_state;

      case current_state is

         when IDLE =>                     -- wait for start

            if PS_EN = '1' and ps_en_reg = '0' then
               next_state <= CHECK_MODE;
            else
               next_state <= IDLE;
            end if;

         when CHECK_MODE =>               -- check if this is test mode

            if PS_TST = '1' then
               next_state <= PS_ENABLE;
            else
               next_state <= IDLE;
            end if;

         when PS_ENABLE =>                -- enable and wait for done

            if inst1_ps_done = '1' then
               if inst1_ps_status = '1' then
                  next_state <= IDLE;
               else
                  next_state <= PS_DISABLE;
               end if;
            else
               next_state <= PS_ENABLE;
            end if;

         when PS_DISABLE =>               -- diable and go to idle or enable again

            if ps_disable_cnt > 7 then
               if PS_EN = '1' then
                  next_state <= PS_ENABLE;
               else
                  next_state <= IDLE;
               end if;
            else
               next_state <= PS_DISABLE;
            end if;

         when others =>
            next_state <= IDLE;

      end case;

   end process fsm;

   -- ----------------------------------------------------------------------------
   -- fsm dependant registers
   -- ----------------------------------------------------------------------------
   ps_disable_cnt_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         ps_disable_cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if current_state = PS_DISABLE then
            ps_disable_cnt <= ps_disable_cnt + 1;
         else
            ps_disable_cnt <= (others => '0');
         end if;
      end if;

   end process ps_disable_cnt_proc;

   inst1_ps_en_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         inst1_ps_en <= '0';
      elsif (CLK'event and CLK = '1') then
         if PS_TST = '0' then
            inst1_ps_en <= PS_EN;
         else
            if current_state = PS_ENABLE then
               inst1_ps_en <= '1';
            else
               inst1_ps_en <= '0';
            end if;
         end if;
      end if;

   end process inst1_ps_en_proc;

   -- ----------------------------------------------------------------------------
   -- lower level instances
   -- ----------------------------------------------------------------------------
   inst0_pll_ps : entity work.pll_ps
      port map (
         CLK     => CLK,
         RESET_N => RESET_N,
         BUSY    => inst0_busy,
         EN      => inst1_ps_ctrl_en,
         PHASE   => inst1_ps_ctrl_phase,
         CNT     => inst1_ps_ctrl_cnt,
         UPDOWN  => inst1_ps_ctrl_updown,
         -- pll ports
         PLL_PHASECOUNTERSELECT => PLL_PHASECOUNTERSELECT,
         PLL_PHASEUPDOWN        => PLL_PHASEUPDOWN,
         PLL_PHASESTEP          => PLL_PHASESTEP,
         PLL_PHASEDONE          => PLL_PHASEDONE

      );

   inst1_pll_ps_fsm : entity work.pll_ps_fsm
      generic map (
         g_BIAS => g_BIAS
      )
      port map (
         CLK     => CLK,
         RESET_N => RESET_N,
         -- module control ports
         PS_EN             => inst1_ps_en,
         PS_RESET_AT_START => '1',
         PS_MODE           => PS_MODE,
         PS_CNT            => PS_CNT,
         PS_UPDWN          => PS_UPDWN,
         PS_PHASE          => PS_PHASE,
         PS_STEP_SIZE      => PS_STEP_SIZE,
         PS_DONE           => inst1_ps_done,
         PS_STATUS         => inst1_ps_status,
         -- pll ports
         PLL_LOCKED    => PLL_LOCKED,
         PLL_RECONFIG  => PLL_RECONFIG,
         PLL_RESET_REQ => inst1_pll_reset_req,
         -- pll_ps_cntrl ports
         PS_CTRL_BUSY   => inst0_busy,
         PS_CTRL_EN     => inst1_ps_ctrl_en,
         PS_CTRL_PHASE  => inst1_ps_ctrl_phase,
         PS_CTRL_CNT    => inst1_ps_ctrl_cnt,
         PS_CTRL_UPDOWN => inst1_ps_ctrl_updown,
         -- sample compare module
         SMPL_CMP_EN    => inst1_smpl_cmp_en,
         SMPL_CMP_DONE  => SMPL_CMP_DONE,
         SMPL_CMP_ERROR => SMPL_CMP_ERROR,
         PS_DBG         => PS_DBG
      );

   -- output ports
   PS_DONE       <= inst1_ps_done;
   PS_STATUS     <= inst1_ps_status;
   SMPL_CMP_EN   <= inst1_smpl_cmp_en;
   PLL_RESET_REQ <= inst1_pll_reset_req;

end architecture arch;


