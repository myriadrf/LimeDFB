-- ----------------------------------------------------------------------------
-- FILE:          pll_ps_fsm.vhd
-- DESCRIPTION:   manual and automatic phase shift
-- DATE:          11:00 AM Monday, January 15, 2018
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES: max phase limit is "1111111110", see step_cnt_max_constant
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity pll_ps_fsm is
   generic (
      g_TIMEOUT_LIMIT   : integer := 262143; -- ~262,143 cycles (~2.62 ms @ 100MHz)
      g_RST_PLL_TIMEOUT : integer := 1023;   -- ~1023 cycles (~10.23 us @ 100MHz)
      -- post-search bias in phase steps, applied in the search direction:
      -- final phase = window centre + g_BIAS (0 = centre, legacy behaviour)
      g_BIAS            : natural := 0
   );
   port (
      CLK               : in    std_logic;
      RESET_N           : in    std_logic;
      -- module control ports
      PS_EN             : in    std_logic;                    -- 0 - disabled, 1 - enabled
      PS_RESET_AT_START : in    std_logic;                    -- 0 - disabled, 1 - enabled (PLL is reseted before start)
      PS_MODE           : in    std_logic;                    -- 0 - manual, 1 - auto
      PS_CNT            : in    std_logic_vector(2 downto 0);
      -- 000 - ALL, 001 -   M, 010 - C0,
      -- 011 -  C1, 100 -  C2, 101 - C3,
      -- 110 -  C4
      PS_UPDWN          : in    std_logic;                    -- 1- UP, 0 - DOWN
      PS_PHASE          : in    std_logic_vector(9 downto 0); -- phase to shift in manual mode,
      -- max phase limit in auto mode.
      PS_STEP_SIZE      : in    std_logic_vector(9 downto 0); -- step size in auto mode
      PS_DONE           : out   std_logic;                    -- 0 - not done,  1 - done
      PS_STATUS         : out   std_logic;                    -- 0 - OK, 1 - error
      -- pll ports
      PLL_LOCKED        : in    std_logic;                    -- pll lock status
      PLL_RECONFIG      : in    std_logic;                    -- PLL reconfiguration status
      PLL_RESET_REQ     : out   std_logic;                    -- reset request signal
      -- pll_ps_cntrl ports
      PS_CTRL_BUSY      : in    std_logic;
      PS_CTRL_EN        : out   std_logic;
      PS_CTRL_PHASE     : out   std_logic_vector(9 downto 0);
      PS_CTRL_CNT       : out   std_logic_vector(2 downto 0);
      PS_CTRL_UPDOWN    : out   std_logic;
      -- sample compare module
      SMPL_CMP_EN       : out   std_logic;
      SMPL_CMP_DONE     : in    std_logic;
      SMPL_CMP_ERROR    : in    std_logic;
      -- debug: result of the last automatic search, latched at its end (step_cnt units,
      -- relative to the search start): (31) error, (30) failure seen, (29:20) window min,
      -- (19:10) window max, (9:0) window centre (final phase before g_BIAS)
      PS_DBG            : out   std_logic_vector(31 downto 0)
   );
end entity pll_ps_fsm;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of pll_ps_fsm is

   function adaptive_step (
      step_field : std_logic_vector(9 downto 0);
      phase_lim  : std_logic_vector(9 downto 0)
   ) return unsigned is
      variable v_reg  : unsigned(9 downto 0);
      variable v_auto : unsigned(9 downto 0);
   begin
      v_reg  := unsigned(step_field);
      v_auto := shift_right(resize(unsigned(phase_lim), 11) + 1, 6)(9 downto 0);

      if v_auto > v_reg then
         v_reg := v_auto;
      end if;

      if v_reg = 0 then
         v_reg := to_unsigned(1, 10);
      end if;

      return v_reg;
   end function adaptive_step;

   -- declare signals,  components here
   signal ps_done_reg_manual_mode           : std_logic;
   signal ps_ctrl_busy_reg                  : std_logic;
   signal ps_en_reg                         : std_logic;
   signal ps_cnt_reg                        : std_logic_vector(2 downto 0);
   signal ps_updwn_reg                      : std_logic;
   signal ps_phase_reg                      : std_logic_vector(9 downto 0);
   signal ps_step_size_reg                  : std_logic_vector(9 downto 0);
   signal step_sz                           : unsigned(9 downto 0); -- effective step (latched inputs)
   signal step_in                           : unsigned(9 downto 0); -- effective step (live inputs, idle)
   signal ps_bias                           : unsigned(9 downto 0); -- g_BIAS
   signal pll_reset_req_reg                 : std_logic;
   signal smpl_cmp_en_reg                   : std_logic;
   signal find_min                          : std_logic;
   signal find_max                          : std_logic;
   signal seen_fail                         : std_logic;            -- a failing phase was seen while looking for the minimum
   signal init_valid                        : std_logic;            -- passing run seen before the first failure
   signal init_min                          : unsigned(9 downto 0); -- that run (it may be truncated by the
   signal init_max                          : unsigned(9 downto 0); -- start of the range)
   signal step_cnt                          : unsigned(9 downto 0);
   signal step_cnt_min                      : unsigned(9 downto 0);
   signal step_cnt_max                      : unsigned(9 downto 0);
   signal step_cnt_diff                     : unsigned(9 downto 0);
   signal step_cnt_middle                   : unsigned(9 downto 0);
   signal step_cnt_reverse                  : unsigned(9 downto 0);
   signal ps_ctrl_en_reg                    : std_logic;
   signal prep_phase_cnt                    : unsigned(3 downto 0);
   signal ps_ctrl_phase_reg                 : std_logic_vector(9 downto 0);
   signal ps_ctrl_updwn_reg                 : std_logic;
   signal ps_done_reg                       : std_logic;
   signal ps_status_reg                     : std_logic;
   signal wait_after_ph_shift_cnt           : unsigned(7 downto 0);
   signal step_cnt_max_reg                  : unsigned(9 downto 0);
   signal step_cnt_max_constant             : unsigned(9 downto 0);

   signal   fsm_timer                       : unsigned(19 downto 0);
   signal   timeout_err                     : std_logic;
   constant c_FSM_TIMEOUT_LIMIT             : unsigned(19 downto 0) := to_unsigned(g_TIMEOUT_LIMIT, 20);
   constant c_RST_PLL_TIMEOUT               : unsigned(19 downto 0) := to_unsigned(g_RST_PLL_TIMEOUT, 20);

   type t_STATE is (
      IDLE, RST_PLL, WAIT_PLL_LOCK, CHECK_CMP_STATUS,
      CMP_SMPLS, MIN_FOUND, MAX_FOUND, CHECK_MAX_STEPS, PH_SHIFT, WAIT_AFTER_PH_SHIFT, END_SRCH, SEL_WINDOW, PREP_PHASE
   );

   signal current_state, next_state         : t_STATE;

   signal time_count                        : unsigned(31 downto 0);
   attribute noprune : boolean;
   attribute noprune of time_count : signal is true;

begin

   -- "1111111111" forces to search in whole phase step range if maximum value not found
   -- Effective step size in auto mode: max(register step, steps per period / 64), at least 1.
   -- LimeSuiteNG writes steps per interface period - 1 into ps_phase (CNT_PHASE) before an
   -- automatic search. Keeping ~64 compares per period bounds the search time at low interface
   -- frequencies (where a period is up to ~1024 steps and each compare takes longer), so the
   -- search ends before the host moves on to the next PLL (fixed 10 ms waits on LimeSDR-USB);
   -- at >= 112 MHz (80 steps per period) the register step (1) is used. ps_phase = 0 (host not
   -- writing it) leaves the register step unchanged.
   -- step_sz is registered: its inputs only change when a search starts (ps_en rising edge)
   -- and it is first used several states later; the combinational adaptive_step logic in
   -- front of the FSM decisions was the worst sys-clock (FX3_PCLK) path.
   step_sz_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         step_sz <= to_unsigned(1, step_sz'length);
      elsif rising_edge(CLK) then
         step_sz <= adaptive_step(ps_step_size_reg, ps_phase_reg);
      end if;

   end process step_sz_proc;

   step_in               <= adaptive_step(PS_STEP_SIZE, PS_PHASE);
   ps_bias               <= to_unsigned(g_BIAS, ps_bias'length);
   step_cnt_max_constant <= (others => '1');

   -- ----------------------------------------------------------------------------
   -- Test counter
   -- ----------------------------------------------------------------------------
   time_count_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         time_count <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if PS_EN = '1' and ps_done_reg = '0' then
            time_count <= time_count + 1;
         elsif PS_EN = '1' and ps_done_reg = '1' then
            time_count <= time_count;
         else
            time_count <= (others => '0');
         end if;
      end if;

   end process time_count_proc;

   -- ----------------------------------------------------------------------------
   -- Input registers
   -- ----------------------------------------------------------------------------
   ps_ctrl_busy_reg_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         ps_ctrl_busy_reg <= '0';
         ps_en_reg        <= '0';
         ps_cnt_reg       <= (others => '0');
         ps_phase_reg     <= (others => '0');
         ps_step_size_reg <= (others => '0');
         ps_updwn_reg     <= '0';
      elsif (CLK'event and CLK = '1') then
         ps_ctrl_busy_reg <= PS_CTRL_BUSY;
         ps_en_reg        <= PS_EN;

         -- input registers latched on ps_en rising edge
         if PS_EN = '1' and ps_en_reg = '0' then
            ps_cnt_reg       <= PS_CNT;
            ps_updwn_reg     <= PS_UPDWN;
            ps_phase_reg     <= PS_PHASE;
            ps_step_size_reg <= PS_STEP_SIZE;
         else
            ps_cnt_reg       <= ps_cnt_reg;
            ps_updwn_reg     <= ps_updwn_reg;
            ps_phase_reg     <= ps_phase_reg;
            ps_step_size_reg <= ps_step_size_reg;
         end if;
      end if;

   end process ps_ctrl_busy_reg_proc;

   -- ----------------------------------------------------------------------------
   -- Other registers
   -- ----------------------------------------------------------------------------
   step_cnt_max_reg_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         step_cnt_max_reg <= (others => '1');
      elsif (CLK'event and CLK = '1') then
         step_cnt_max_reg <= step_cnt_max_constant - step_sz;
      end if;

   end process step_cnt_max_reg_proc;

   ps_done_reg_manual_mode_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         ps_done_reg_manual_mode <= '0';
      elsif (CLK'event and CLK = '1') then
         if PS_EN = '0' then
            ps_done_reg_manual_mode <= '0';
         elsif ps_ctrl_busy_reg = '1' and PS_CTRL_BUSY = '0' then
            ps_done_reg_manual_mode <= '1';
         else
            ps_done_reg_manual_mode <= ps_done_reg_manual_mode;
         end if;
      end if;

   end process ps_done_reg_manual_mode_proc;

   -- ----------------------------------------------------------------------------
   -- state machine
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
   -- state machine combo
   -- ----------------------------------------------------------------------------
   fsm : process (current_state, PS_EN, PS_MODE, PS_RESET_AT_START, PLL_LOCKED,
                  SMPL_CMP_DONE, SMPL_CMP_ERROR, find_min, find_max, seen_fail,
                  PS_CTRL_BUSY, ps_ctrl_busy_reg, ps_en_reg, step_cnt,
                  prep_phase_cnt, wait_after_ph_shift_cnt, step_cnt_max_reg, fsm_timer) is
   begin

      next_state <= current_state;

      case current_state is

         when IDLE =>                                              -- wait for start
            -- rising edge of ps_en and ps_mode = 1
            if ((PS_EN = '1' and ps_en_reg = '0') and PS_MODE = '1') then
               if PS_RESET_AT_START = '1' then
                  next_state <= RST_PLL;
               else
                  next_state <= WAIT_PLL_LOCK;
               end if;
            else
               next_state <= IDLE;
            end if;

         when RST_PLL =>                                           -- reset pll

            if PLL_LOCKED = '0' or fsm_timer > c_RST_PLL_TIMEOUT then
               next_state <= WAIT_PLL_LOCK;
            else
               next_state <= RST_PLL;
            end if;

         when WAIT_PLL_LOCK =>                                     -- wait pll lock

            if PLL_LOCKED = '1' then
               -- check if this is not end of procedure
               if find_min = '1' or find_max = '1' then
                  next_state <= CHECK_CMP_STATUS;
               else
                  next_state <= PH_SHIFT;
               end if;
            elsif fsm_timer > c_FSM_TIMEOUT_LIMIT then
               next_state <= END_SRCH;
            else
               next_state <= WAIT_PLL_LOCK;
            end if;

         when CHECK_CMP_STATUS =>

            if SMPL_CMP_DONE = '0' then
               next_state <= CMP_SMPLS;
            elsif fsm_timer > c_FSM_TIMEOUT_LIMIT then
               next_state <= END_SRCH;
            else
               next_state <= CHECK_CMP_STATUS;
            end if;

         when CMP_SMPLS =>                                         -- get status from compared samples

            if SMPL_CMP_DONE = '1' then
               -- check if we are looking for minimum phase
               if find_min = '1' then
                  -- Accept the minimum only on a fail -> pass transition. A pass seen before
                  -- any failure may be in the middle of a window that straddles the start
                  -- phase, which would bias the midpoint. Failures at the first two
                  -- steps (step_cnt <= 2) are ignored, as before, because the compare
                  -- right after the PLL reset may be invalid.
                  if SMPL_CMP_ERROR = '0' and seen_fail = '1' then
                     next_state <= MIN_FOUND;
                  else
                     next_state <= CHECK_MAX_STEPS;
                  end if;
               -- check if we are looking for maximum phase
               elsif find_max = '1' then
                  if SMPL_CMP_ERROR = '1' then
                     next_state <= MAX_FOUND;
                  else
                     next_state <= CHECK_MAX_STEPS;
                  end if;
               -- otherwise end searching
               else
                  next_state <= END_SRCH;
               end if;
            elsif fsm_timer > c_FSM_TIMEOUT_LIMIT then
               next_state <= END_SRCH;
            else
               next_state <= CMP_SMPLS;
            end if;

         when MIN_FOUND =>                                         -- minimum phase is found, proceed
            next_state <= CHECK_MAX_STEPS;

         when MAX_FOUND =>                                         -- maximum phase is found, prepare final phase value
            next_state <= SEL_WINDOW;

         when SEL_WINDOW =>                                        -- keep the larger of [min, max] and the initial passing run
            next_state <= PREP_PHASE;

         when CHECK_MAX_STEPS =>

            if step_cnt < step_cnt_max_reg then
               next_state <= PH_SHIFT;
            else
               -- End of range:
               --  * minimum found, maximum not: window extends to the end of the range,
               --    centre on [min, last tested step];
               --  * no failure seen at all: every phase passes, centre on the range;
               --  * failures seen but no passing window after them: error.
               if find_min = '0' or seen_fail = '0' then
                  next_state <= SEL_WINDOW;
               else
                  next_state <= END_SRCH;
               end if;
            end if;

         when PH_SHIFT =>

            if PS_CTRL_BUSY = '0' and ps_ctrl_busy_reg = '1' then  -- falling edge
               next_state <= WAIT_AFTER_PH_SHIFT;
            elsif fsm_timer > c_FSM_TIMEOUT_LIMIT then
               next_state <= END_SRCH;
            else
               next_state <= PH_SHIFT;
            end if;

         when WAIT_AFTER_PH_SHIFT =>

            if wait_after_ph_shift_cnt > x"FD" then
               next_state <= CHECK_CMP_STATUS;
            else
               next_state <= WAIT_AFTER_PH_SHIFT;
            end if;

         when PREP_PHASE =>                                        -- wait some cycles until final phase value is calculated

            if prep_phase_cnt > 2 then
               next_state <= PH_SHIFT;
            else
               next_state <= PREP_PHASE;
            end if;

         when END_SRCH =>                                          -- end searching procedure
            next_state <= IDLE;

         when others =>
            next_state <= IDLE;

      end case;

   end process fsm;

   -- ----------------------------------------------------------------------------
   -- fsm dependant registers
   -- ----------------------------------------------------------------------------
   find_min_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         find_min                <= '1';
         find_max                <= '1';
         step_cnt                <= (others => '0');
         step_cnt_min            <= (others => '0');
         step_cnt_max            <= (others => '1');
         prep_phase_cnt          <= (others => '0');
         wait_after_ph_shift_cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         -- minimum phase search control bit for fsm
         if current_state = IDLE then
            find_min <= '1';
         elsif current_state = MIN_FOUND or current_state = PREP_PHASE then
            find_min <= '0';
         else
            find_min <= find_min;
         end if;

         -- maximum phase search control bit for fsm
         if current_state = IDLE then
            find_max <= '1';
         elsif current_state = MAX_FOUND or current_state = PREP_PHASE then
            find_max <= '0';
         else
            find_max <= find_max;
         end if;

         -- failing phase seen while searching for the minimum
         if current_state = IDLE then
            seen_fail <= '0';
         elsif current_state = CMP_SMPLS and SMPL_CMP_DONE = '1' and find_min = '1' and
               SMPL_CMP_ERROR = '1' and step_cnt > 2 then
            seen_fail <= '1';
         end if;

         -- passing run before the first failure (the window may straddle the start phase;
         -- it is only used if the window found after the failure is smaller, e.g. when
         -- that one is truncated by the end of the range at low interface frequencies)
         if current_state = IDLE then
            init_valid <= '0';
            init_min   <= (others => '0');
            init_max   <= (others => '0');
         elsif current_state = CMP_SMPLS and SMPL_CMP_DONE = '1' and find_min = '1' and
               seen_fail = '0' and step_cnt > 2 then
            if SMPL_CMP_ERROR = '0' and init_valid = '0' then
               init_valid <= '1';
               init_min   <= step_cnt;
            elsif SMPL_CMP_ERROR = '1' then
               init_max <= step_cnt - step_sz;
            end if;
         end if;

         -- minimum phase shift register
         if current_state = SEL_WINDOW and init_valid = '1' and seen_fail = '1' and
            (init_max - init_min) > (step_cnt_max - step_cnt_min) then
            step_cnt_min <= init_min;
         elsif current_state = MIN_FOUND then
            step_cnt_min <= step_cnt;
         elsif current_state = IDLE then
            step_cnt_min <= (others => '0');
         else
            step_cnt_min <= step_cnt_min;
         end if;

         -- maximum phase shift value register
         if current_state = SEL_WINDOW and init_valid = '1' and seen_fail = '1' and
            (init_max - init_min) > (step_cnt_max - step_cnt_min) then
            step_cnt_max <= init_max;
         elsif current_state = MAX_FOUND then
            -- minus 1 step, because last phase step is always invalid
            step_cnt_max <= step_cnt - step_sz;
         elsif current_state = CHECK_MAX_STEPS and step_cnt >= step_cnt_max_reg and find_max = '1' then
            -- end of range without a maximum: last tested step is the window end
            step_cnt_max <= step_cnt;
         elsif current_state = IDLE then
            step_cnt_max <= step_cnt_max_constant;
         else
            step_cnt_max <= step_cnt_max;
         end if;

         -- counter for phase shift value
         -- (only when a further shift follows: when the range is exhausted the PLL stays
         -- at the last tested step, and step_cnt must match it for the final reverse shift)
         if current_state = CHECK_MAX_STEPS and step_cnt < step_cnt_max_reg then
            step_cnt <= step_cnt + step_sz;
         elsif current_state = IDLE then
            step_cnt <= (others => '0');
         else
            step_cnt <= step_cnt;
         end if;

         -- counter to hold fsm in prep_phase state
         if current_state = PREP_PHASE then
            prep_phase_cnt <= prep_phase_cnt + 1;
         else
            prep_phase_cnt <= (others => '0');
         end if;

         if current_state = WAIT_AFTER_PH_SHIFT then
            wait_after_ph_shift_cnt <= wait_after_ph_shift_cnt + 1;
         else
            wait_after_ph_shift_cnt <= (others => '0');
         end if;
      end if;

   end process find_min_proc;

   -- ----------------------------------------------------------------------------
   -- FSM watchdog timer
   -- ----------------------------------------------------------------------------
   fsm_timer_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         fsm_timer   <= (others => '0');
         timeout_err <= '0';
      elsif (CLK'event and CLK = '1') then
         if current_state = IDLE then
            fsm_timer   <= (others => '0');
            timeout_err <= '0';
         elsif current_state /= next_state then
            fsm_timer <= (others => '0');
         else
            if fsm_timer /= unsigned'(x"FFFFF") then
               fsm_timer <= fsm_timer + 1;
            end if;
            if (current_state = WAIT_PLL_LOCK or current_state = CHECK_CMP_STATUS or
                current_state = CMP_SMPLS or current_state = PH_SHIFT) and
               (fsm_timer > c_FSM_TIMEOUT_LIMIT) then
               timeout_err <= '1';
            end if;
         end if;
      end if;

   end process fsm_timer_proc;

   -- ----------------------------------------------------------------------------
   -- output registers
   -- ----------------------------------------------------------------------------
   pll_reset_req_reg_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         pll_reset_req_reg <= '0';
         smpl_cmp_en_reg   <= '0';
         ps_ctrl_en_reg    <= '0';
         ps_ctrl_phase_reg <= (others => '0');
         ps_done_reg       <= '0';
         ps_status_reg     <= '0';
      elsif (CLK'event and CLK = '1') then
         -- pll reset request
         if current_state = RST_PLL then
            pll_reset_req_reg <= '1';
         else
            pll_reset_req_reg <= '0';
         end if;

         -- sample compare enable
         if current_state = CMP_SMPLS then
            smpl_cmp_en_reg <= '1';
         else
            smpl_cmp_en_reg <= '0';
         end if;

         -- phase shift control module enable
         if current_state = PH_SHIFT then
            ps_ctrl_en_reg <= '1';
         else
            ps_ctrl_en_reg <= '0';
         end if;

         -- phase shift control module phase register
         if current_state = IDLE then
            ps_ctrl_phase_reg <= std_logic_vector(step_in);
         elsif current_state = PREP_PHASE then
            -- final move from the last tested phase to centre + bias:
            -- back by (reverse - bias), or forward by (bias - reverse) if the bias is larger
            if step_cnt_reverse >= ps_bias then
               ps_ctrl_phase_reg <= std_logic_vector(step_cnt_reverse - ps_bias);
            else
               ps_ctrl_phase_reg <= std_logic_vector(ps_bias - step_cnt_reverse);
            end if;
         else
            ps_ctrl_phase_reg <= ps_ctrl_phase_reg;
         end if;

         -- phase shift control module phase direction register
         if current_state = IDLE then
            ps_ctrl_updwn_reg <= PS_UPDWN;
         elsif current_state = PREP_PHASE then
            if step_cnt_reverse >= ps_bias then
               ps_ctrl_updwn_reg <= not ps_updwn_reg;
            else
               ps_ctrl_updwn_reg <= ps_updwn_reg;
            end if;
         else
            ps_ctrl_updwn_reg <= ps_ctrl_updwn_reg;
         end if;

         -- phase shift done register
         if PS_EN = '0' then
            ps_done_reg <= '0';
         elsif current_state = END_SRCH then
            ps_done_reg <= '1';
         else
            ps_done_reg <= ps_done_reg;
         end if;

         -- phase shift status register
         if PS_EN = '0' then
            ps_status_reg <= '0';
         elsif current_state = END_SRCH then
            if timeout_err = '1' or find_min = '1' then
               ps_status_reg <= '1';
            else
               ps_status_reg <= SMPL_CMP_ERROR;
            end if;
         else
            ps_status_reg <= ps_status_reg;
         end if;
      end if;

   end process pll_reset_req_reg_proc;

   -- ----------------------------------------------------------------------------
   -- debug readback: last search result
   -- ----------------------------------------------------------------------------
   ps_dbg_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         PS_DBG <= (others => '0');
      elsif rising_edge(CLK) then
         if current_state = END_SRCH then
            if timeout_err = '1' or find_min = '1' then
               PS_DBG(31) <= '1';
            else
               PS_DBG(31) <= SMPL_CMP_ERROR;
            end if;
            PS_DBG(30)           <= seen_fail;
            PS_DBG(29 downto 20) <= std_logic_vector(step_cnt_min);
            PS_DBG(19 downto 10) <= std_logic_vector(step_cnt_max);
            PS_DBG(9 downto 0)   <= std_logic_vector(step_cnt_middle);
         end if;
      end if;

   end process ps_dbg_proc;

   -- ----------------------------------------------------------------------------
   -- calculate required phase shift
   -- ----------------------------------------------------------------------------
   step_cnt_diff_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         step_cnt_diff    <= (others => '0');
         step_cnt_middle  <= (others => '0');
         step_cnt_reverse <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         step_cnt_diff    <= step_cnt_max - step_cnt_min;
         step_cnt_middle  <= unsigned('0' & step_cnt_diff(9 downto 1)) + step_cnt_min;
         step_cnt_reverse <= step_cnt - step_cnt_middle;
      end if;

   end process step_cnt_diff_proc;

   -- ----------------------------------------------------------------------------
   -- output ports
   -- ----------------------------------------------------------------------------
   PS_CTRL_EN     <= PS_EN when PS_MODE = '0' else
                     ps_ctrl_en_reg;
   PS_CTRL_CNT    <= PS_CNT when PS_MODE = '0' else
                     ps_cnt_reg;
   PS_CTRL_UPDOWN <= PS_UPDWN when PS_MODE = '0' else
                     ps_ctrl_updwn_reg;
   PS_CTRL_PHASE  <= PS_PHASE when PS_MODE = '0' else
                     ps_ctrl_phase_reg;
   PS_DONE        <= ps_done_reg_manual_mode when PS_MODE = '0' else
                     ps_done_reg;
   PS_STATUS      <= PS_CTRL_BUSY when PS_MODE = '0' else
                     ps_status_reg;

   PLL_RESET_REQ <= pll_reset_req_reg;
   SMPL_CMP_EN   <= smpl_cmp_en_reg;

end architecture arch;


