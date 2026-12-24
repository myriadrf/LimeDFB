-- ----------------------------------------------------------------------------
-- FILE:          smpl_cmp.vhd
-- DESCRIPTION:   sample compare module
-- DATE:          5:19 PM Monday, December 11, 2017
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

entity smpl_cmp is
   generic (
      g_SMPL_WIDTH  : integer              := 12;
      g_ONE_CHNL    : integer range 0 to 1 := 0 -- integer instead of boolean to avoid multilanguage issues
   );
   port (
      CLK                : in    std_logic;
      RESET_N            : in    std_logic;
      FIDM               : in    std_logic                                   := '0';
      -- '0': every I/Q word must equal its cmp_* value (constant test pattern).
      -- '1': pattern of txiq_tst_ptrn with g_ALT_PTRN = 1: every I word must be cmp_*I or
      --      cmp_*Q (0xAAA/0x555) and every Q word all-zeros or all-ones. Any bit error moves
      --      a word out of its set, and an I<->Q (half-period) slip puts a word in the wrong set.
      ALT_PTRN           : in    std_logic                                   := '0';
      -- alt_ptrn mode only: '1' = channel A (IQSEL = fidm) Q words must be all-zeros and
      -- channel B Q words all-ones, as sent by txiq_tst_ptrn (A frames have IQSEL = 0, the
      -- same level lms7002_tx uses for channel A while streaming). This rejects an A/B
      -- (frame) swap, which the AAA/555 patterns cannot see. '0' = either value on either channel.
      ALT_AB_STRICT      : in    std_logic                                   := '1';
      -- Values to compare with (changing defaults not recommended)
      CMP_AI             : in    std_logic_vector(g_SMPL_WIDTH - 1 downto 0) := x"AAA";
      CMP_AQ             : in    std_logic_vector(g_SMPL_WIDTH - 1 downto 0) := x"555";
      CMP_BI             : in    std_logic_vector(g_SMPL_WIDTH - 1 downto 0) := x"AAA";
      CMP_BQ             : in    std_logic_vector(g_SMPL_WIDTH - 1 downto 0) := x"555";
      -- control and status
      CMP_START          : in    std_logic                                   := '0';
      CMP_LENGTH         : in    std_logic_vector(15 downto 0)               := x"00FF";  -- buffer length to check
      CMP_DONE           : out   std_logic;                                               -- '1' - indicates when sample compare is done
      CMP_ERROR          : out   std_logic;                                               -- '0' - no errors, '1' - captured error
      CMP_ERROR_CNT      : out   std_logic_vector(15 downto 0);
      -- debug
      DEBUG_AI_ERR       : out   std_logic;
      DEBUG_AQ_ERR       : out   std_logic;
      DEBUG_BI_ERR       : out   std_logic;
      DEBUG_BQ_ERR       : out   std_logic;
      DEBUG_IQ_ERR       : out   std_logic;
      DEBUG_STATE        : out   std_logic_vector(1 downto 0);
      DEBUG_SMPL_ERR     : out   std_logic;
      DEBUG_SMPL_ERR_CNT : out   std_logic_vector(15 downto 0);
      DEBUG_COMPARE_CNT  : out   std_logic_vector(15 downto 0);
      DEBUG_WAIT_CNT     : out   std_logic_vector(3 downto 0);
      DEBUG_COMPARE_STOP : out   std_logic;
      DEBUG_STOP_EVENT   : out   std_logic;
      DEBUG_DIQ_H_REG    : out   std_logic_vector(g_SMPL_WIDTH downto 0);
      DEBUG_DIQ_L_REG    : out   std_logic_vector(g_SMPL_WIDTH downto 0);
      -- DIQ bus
      DIQ_H              : in    std_logic_vector(g_SMPL_WIDTH downto 0);
      DIQ_L              : in    std_logic_vector(g_SMPL_WIDTH downto 0)
   );
end entity smpl_cmp;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of smpl_cmp is

   -- declare signals,  components here
   signal   diq_h_reg               : std_logic_vector(g_SMPL_WIDTH downto 0);
   signal   diq_l_reg               : std_logic_vector(g_SMPL_WIDTH downto 0);
   signal   fidm_reg                : std_logic;
   signal   alt_ptrn_reg            : std_logic;
   signal   alt_ab_strict_reg       : std_logic;
   constant c_ALL_ZEROS             : std_logic_vector(g_SMPL_WIDTH - 1 downto 0) := (others => '0');
   constant c_ALL_ONES              : std_logic_vector(g_SMPL_WIDTH - 1 downto 0) := (others => '1');
   signal   cmp_done_reg            : std_logic;
   signal   cmp_start_reg           : std_logic;
   signal   cmp_error_reg           : std_logic;
   signal   cmp_error_cnt_reg       : std_logic_vector(15 downto 0);

   signal ai_err                    : std_logic;
   signal aq_err                    : std_logic;
   signal bi_err                    : std_logic;
   signal bq_err                    : std_logic;
   signal iq_sel_err                : std_logic;
   signal smpl_err                  : std_logic;
   signal smpl_err_cnt              : unsigned(15 downto 0);

   signal compare_cnt               : unsigned(15 downto 0);
   signal wait_cnt                  : unsigned(3 downto 0);
   signal compare_stop              : std_logic;
   signal stop_event                : std_logic;

   type t_STATE is (IDLE, WAIT_CYC, COMPARE, COMPARE_DONE);

   signal current_state, next_state : t_STATE;

begin

   -- ----------------------------------------------------------------------------
   -- DEBUG
   -- ----------------------------------------------------------------------------
   DEBUG_IQ_ERR       <= iq_sel_err;
   DEBUG_AI_ERR       <= ai_err;
   DEBUG_AQ_ERR       <= aq_err;
   DEBUG_BI_ERR       <= bi_err;
   DEBUG_BQ_ERR       <= bq_err;
   DEBUG_SMPL_ERR     <= smpl_err;
   DEBUG_SMPL_ERR_CNT <= std_logic_vector(smpl_err_cnt);
   DEBUG_COMPARE_CNT  <= std_logic_vector(compare_cnt);
   DEBUG_WAIT_CNT     <= std_logic_vector(wait_cnt);
   DEBUG_COMPARE_STOP <= compare_stop;
   DEBUG_STOP_EVENT   <= stop_event;
   DEBUG_DIQ_H_REG    <= diq_h_reg;
   DEBUG_DIQ_L_REG    <= diq_l_reg;

   with current_state select DEBUG_STATE <=
      "00" when IDLE,
      "01" when WAIT_CYC,
      "10" when COMPARE,
      "11" when COMPARE_DONE,
      "00" when others;

   -- ----------------------------------------------------------------------------
   -- Input registers
   -- ----------------------------------------------------------------------------
   diq_h_reg_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         diq_h_reg         <= (others => '0');
         diq_l_reg         <= (others => '0');
         fidm_reg          <= '0';
         alt_ptrn_reg      <= '0';
         alt_ab_strict_reg <= '1';
         cmp_start_reg     <= '0';
      elsif (CLK'event and CLK = '1') then
         diq_h_reg         <= DIQ_H;
         diq_l_reg         <= DIQ_L;
         fidm_reg          <= FIDM;
         alt_ptrn_reg      <= ALT_PTRN;
         alt_ab_strict_reg <= ALT_AB_STRICT;
         cmp_start_reg     <= CMP_START;
      end if;

   end process diq_h_reg_proc;

   -- ----------------------------------------------------------------------------
   -- Compare samples
   -- ----------------------------------------------------------------------------
   ai_err_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         ai_err     <= '0';
         aq_err     <= '0';
         bi_err     <= '0';
         bq_err     <= '0';
         iq_sel_err <= '0';
         smpl_err   <= '0';
      elsif (CLK'event and CLK = '1') then
         if g_ONE_CHNL = 0 then
            smpl_err <= ai_err or aq_err or bi_err or bq_err or iq_sel_err;
         else
            smpl_err <= ai_err or aq_err or iq_sel_err;
         end if;

         -- compare IQ_SEL signal
         if diq_h_reg(g_SMPL_WIDTH) = diq_l_reg(g_SMPL_WIDTH) then
            iq_sel_err <= '0';
         else
            iq_sel_err <= '1';
         end if;

         -- compare ch. A samples
         if diq_h_reg(g_SMPL_WIDTH) = fidm_reg and diq_l_reg(g_SMPL_WIDTH) = fidm_reg then
            -- AI
            if diq_l_reg(g_SMPL_WIDTH - 1 downto 0) = CMP_AI or
               (alt_ptrn_reg = '1' and diq_l_reg(g_SMPL_WIDTH - 1 downto 0) = CMP_AQ) then
               ai_err <= '0';
            else
               ai_err <= '1';
            end if;
            -- AQ
            if (alt_ptrn_reg = '0' and diq_h_reg(g_SMPL_WIDTH - 1 downto 0) = CMP_AQ) or
               (alt_ptrn_reg = '1' and (diq_h_reg(g_SMPL_WIDTH - 1 downto 0) = c_ALL_ZEROS or
                                          (alt_ab_strict_reg = '0' and diq_h_reg(g_SMPL_WIDTH - 1 downto 0) = c_ALL_ONES))) then
               aq_err <= '0';
            else
               aq_err <= '1';
            end if;
         else
            ai_err <= ai_err;
            aq_err <= aq_err;
         end if;

         -- compare ch. B samples
         if diq_h_reg(g_SMPL_WIDTH) /= fidm_reg and diq_l_reg(g_SMPL_WIDTH) /= fidm_reg then
            -- BI
            if diq_l_reg(g_SMPL_WIDTH - 1 downto 0) = CMP_BI or
               (alt_ptrn_reg = '1' and diq_l_reg(g_SMPL_WIDTH - 1 downto 0) = CMP_BQ) then
               bi_err <= '0';
            else
               bi_err <= '1';
            end if;
            -- BQ
            if (alt_ptrn_reg = '0' and diq_h_reg(g_SMPL_WIDTH - 1 downto 0) = CMP_BQ) or
               (alt_ptrn_reg = '1' and (diq_h_reg(g_SMPL_WIDTH - 1 downto 0) = c_ALL_ONES or
                                          (alt_ab_strict_reg = '0' and diq_h_reg(g_SMPL_WIDTH - 1 downto 0) = c_ALL_ZEROS))) then
               bq_err <= '0';
            else
               bq_err <= '1';
            end if;
         else
            bi_err <= bi_err;
            bq_err <= bq_err;
         end if;
      end if;

   end process ai_err_proc;

   -- ----------------------------------------------------------------------------
   -- Counter
   -- ----------------------------------------------------------------------------
   compare_cnt_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         compare_cnt  <= (others => '0');
         compare_stop <= '0';
      elsif (CLK'event and CLK = '1') then
         if current_state = COMPARE then
            compare_cnt <= compare_cnt + 1;
         else
            compare_cnt <= (others => '0');
         end if;

         if compare_cnt > unsigned(CMP_LENGTH) - 1 then
            compare_stop <= '1';
         else
            compare_stop <= '0';
         end if;
      end if;

   end process compare_cnt_proc;

   wait_cnt_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         wait_cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if current_state = WAIT_CYC then
            wait_cnt <= wait_cnt + 1;
         else
            wait_cnt <= (others => '0');
         end if;
      end if;

   end process wait_cnt_proc;

   smpl_err_cnt_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         smpl_err_cnt      <= (others => '0');
         cmp_error_cnt_reg <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if current_state = COMPARE then
            if smpl_err = '1' then
               smpl_err_cnt <= smpl_err_cnt + 1;
            else
               smpl_err_cnt <= smpl_err_cnt;
            end if;
         else
            smpl_err_cnt <= (others => '0');
         end if;

         if current_state = COMPARE_DONE then
            cmp_error_cnt_reg <= std_logic_vector(smpl_err_cnt);
         elsif current_state = COMPARE then
            cmp_error_cnt_reg <= (others => '0');
         else
            cmp_error_cnt_reg <= cmp_error_cnt_reg;
         end if;
      end if;

   end process smpl_err_cnt_proc;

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
   fsm : process (current_state, CMP_START, cmp_start_reg, compare_stop, smpl_err, wait_cnt) is
   begin

      next_state <= current_state;

      case current_state is

         when IDLE =>                     -- wait for start

            if CMP_START = '1' and cmp_start_reg = '0' then
               next_state <= WAIT_CYC;
            else
               next_state <= IDLE;
            end if;

         when WAIT_CYC =>                 -- wait clock cycles to capture registers and errors

            if wait_cnt > 3 then
               next_state <= COMPARE;
            else
               next_state <= WAIT_CYC;
            end if;

         when COMPARE =>                  -- state to compare samples

            if compare_stop = '1' or smpl_err = '1' then
               -- if compare_stop = '1' then
               next_state <= COMPARE_DONE;
            else
               next_state <= COMPARE;
            end if;

         when COMPARE_DONE =>
            next_state <= IDLE;

         when others =>
            next_state <= IDLE;

      end case;

   end process fsm;

   stop_event <= compare_stop or smpl_err;

   -- ----------------------------------------------------------------------------
   -- Output registers
   -- ----------------------------------------------------------------------------
   cmp_done_reg_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         cmp_done_reg <= '0';
      elsif (CLK'event and CLK = '1') then
         if current_state = COMPARE_DONE then
            cmp_done_reg <= '1';
         elsif current_state = IDLE and CMP_START = '0' then
            cmp_done_reg <= '0';
         else
            cmp_done_reg <= cmp_done_reg;
         end if;
      end if;

   end process cmp_done_reg_proc;

   cmp_error_reg_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         cmp_error_reg <= '0';
      elsif (CLK'event and CLK = '1') then
         if smpl_err = '1' and current_state = COMPARE then
            cmp_error_reg <= '1';
         elsif current_state = IDLE and CMP_START = '0'then
            cmp_error_reg <= '0';
         else
            cmp_error_reg <= cmp_error_reg;
         end if;
      end if;

   end process cmp_error_reg_proc;

   CMP_DONE  <= cmp_done_reg;
   CMP_ERROR <= cmp_error_reg;

   CMP_ERROR_CNT <= cmp_error_cnt_reg;

end architecture arch;





