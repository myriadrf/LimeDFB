-- ----------------------------------------------------------------------------
-- FILE:          pll_ps.vhd
-- DESCRIPTION:   control module for PLL dynamic phase shift
-- DATE:          11:21 AM Friday, January 19, 2018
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

entity pll_ps is
   port (
      CLK                           : in    std_logic;                    -- connect to PLL scanclk output
      RESET_N                       : in    std_logic;
      BUSY                          : out   std_logic;                    -- 1 - busy, 0 - not busy
      EN                            : in    std_logic;                    -- rising edge triggers dynamic phase shift
      PHASE                         : in    std_logic_vector(9 downto 0); -- phase value in steps
      CNT                           : in    std_logic_vector(2 downto 0); -- 000 - ALL, 001 -   M, 010 - C0,
      -- 011 -  C1, 100 -  C2, 101 - C3,
      -- 110 -  C4
      UPDOWN                        : in    std_logic;                    -- 1- UP, 0 - DOWN
      -- pll ports
      PLL_PHASECOUNTERSELECT        : out   std_logic_vector(2 downto 0);
      PLL_PHASEUPDOWN               : out   std_logic;
      PLL_PHASESTEP                 : out   std_logic;
      PLL_PHASEDONE                 : in    std_logic
   );
end entity pll_ps;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of pll_ps is

   -- declare signals,  components here
   signal en_reg                    : std_logic;
   signal phase_reg                 : std_logic_vector(9 downto 0);
   signal cnt_reg                   : std_logic_vector(2 downto 0);
   signal updown_reg                : std_logic;
   signal busy_reg                  : std_logic;

   signal current_phase_step_cnt    : unsigned(9 downto 0);
   signal phase_step_cnt            : unsigned(7 downto 0);
   signal check_phase_done_cnt      : unsigned(7 downto 0);
   signal pll_phasedone_neg_reg     : std_logic;
   signal pll_phasedone_pos_reg     : std_logic;

   constant c_TIMEOUT               : unsigned(7 downto 0) := x"0F";

   type t_STATE is (IDLE, CHECK_PHASE_STEP, PHASE_STEP, CHECK_PHASE_DONE, END_PHASE);

   signal current_state, next_state : t_STATE;

   attribute noprune : boolean;
   attribute noprune of pll_phasedone_neg_reg : signal is true;
   attribute noprune of pll_phasedone_pos_reg : signal is true;

begin

   -- ----------------------------------------------------------------------------
   -- Input registers
   -- ----------------------------------------------------------------------------
   en_reg_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         en_reg                <= '0';
         phase_reg             <= (others => '0');
         cnt_reg               <= (others => '0');
         updown_reg            <= '0';
         pll_phasedone_pos_reg <= '0';
      elsif (CLK'event and CLK = '1') then
         en_reg                <= EN;
         pll_phasedone_pos_reg <= pll_phasedone_neg_reg;

         -- capture on rising edge of en port
         if en_reg = '0' and EN = '1' then
            phase_reg  <= PHASE;
            cnt_reg    <= CNT;
            updown_reg <= UPDOWN;
         else
            phase_reg  <= phase_reg;
            cnt_reg    <= cnt_reg;
            updown_reg <= updown_reg;
         end if;
      end if;

   end process en_reg_proc;

   -- negative edge register
   pll_phasedone_neg_reg_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         pll_phasedone_neg_reg <= '0';
      elsif (CLK'event and CLK = '0') then
         pll_phasedone_neg_reg <= PLL_PHASEDONE;
      end if;

   end process pll_phasedone_neg_reg_proc;

   current_phase_step_cnt_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         current_phase_step_cnt <= (others => '0');
         phase_step_cnt         <= (others => '0');
         check_phase_done_cnt   <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         -- counter required for counting phase shift cycles
         if current_state = CHECK_PHASE_STEP then
            current_phase_step_cnt <= current_phase_step_cnt + 1;
         elsif current_state = IDLE then
            current_phase_step_cnt <= (others => '0');
         else
            current_phase_step_cnt <= current_phase_step_cnt;
         end if;

         -- counter required for phasestep signal
         if current_state = PHASE_STEP then
            phase_step_cnt <= phase_step_cnt + 1;
         else
            phase_step_cnt <= (others => '0');
         end if;

         if current_state = CHECK_PHASE_DONE then
            check_phase_done_cnt <= check_phase_done_cnt + 1;
         else
            check_phase_done_cnt <= (others => '0');
         end if;
      end if;

   end process current_phase_step_cnt_proc;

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
   fsm : process (current_state, EN, en_reg, current_phase_step_cnt,
                  phase_step_cnt, PLL_PHASEDONE, check_phase_done_cnt, phase_reg,
                  pll_phasedone_neg_reg) is
   begin

      next_state <= current_state;

      case current_state is

         when IDLE =>                              -- wait for start
            -- rising edge of ps_en and ps_mode = 1
            if EN = '1' and en_reg = '0' then
               next_state <= CHECK_PHASE_STEP;
            else
               next_state <= IDLE;
            end if;

         when CHECK_PHASE_STEP =>                  -- is max step count reached?

            if current_phase_step_cnt < unsigned(phase_reg) then
               next_state <= PHASE_STEP;
            else
               next_state <= END_PHASE;
            end if;

         when PHASE_STEP =>                        -- phase shift operation
            -- ensure that fsm stays at least two cycles in this state
            if pll_phasedone_neg_reg = '0' then
               -- if phase_step_cnt > 2 OR (pll_phasedone = '0' AND  phase_step_cnt > 0) then
               next_state <= CHECK_PHASE_DONE;
            elsif phase_step_cnt > c_TIMEOUT then  -- timeout
               next_state <= CHECK_PHASE_DONE;
            else
               next_state <= PHASE_STEP;
            end if;

         when CHECK_PHASE_DONE =>                  -- check if phase shift is successfully

            if pll_phasedone_neg_reg = '1' then
               -- if pll_phasedone = '1' then
               next_state <= CHECK_PHASE_STEP;
            elsif check_phase_done_cnt > c_TIMEOUT then
               next_state <= IDLE;
            end if;

         when END_PHASE =>
            next_state <= IDLE;

         when others =>
            next_state <= IDLE;

      end case;

   end process fsm;

   -- ----------------------------------------------------------------------------
   -- fsm dependant registers
   -- ----------------------------------------------------------------------------
   busy_reg_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         busy_reg <= '1';
      elsif (CLK'event and CLK = '1') then
         if current_state = IDLE then
            busy_reg <= '0';
         else
            busy_reg <= '1';
         end if;
      end if;

   end process busy_reg_proc;

   pll_phasestep_proc : process (current_state) is
   begin

      if current_state = PHASE_STEP then
         PLL_PHASESTEP <= '1';
      else
         PLL_PHASESTEP <= '0';
      end if;

   end process pll_phasestep_proc;

   -- ----------------------------------------------------------------------------
   -- output ports
   -- ----------------------------------------------------------------------------
   PLL_PHASECOUNTERSELECT <= cnt_reg;
   PLL_PHASEUPDOWN        <= updown_reg;
   BUSY                   <= busy_reg;

end architecture arch;


