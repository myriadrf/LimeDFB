-- ----------------------------------------------------------------------------
-- FILE:          delayf_ctrl.vhd
-- DESCRIPTION:   Control module for DELAYF primitive
-- DATE:          Marh 29, 2022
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

entity delayf_ctrl is
   port (
      CLK                : in    std_logic;
      RESET_N            : in    std_logic;
      EN                 : in    std_logic;                     -- rising edge triggers dynamic phase shift
      BUSY               : out   std_logic;                     -- 1 - busy, 0 - not busy
      DONE               : out   std_logic;
      NDELAY             : in    std_logic_vector(7 downto 0);  -- phase value in steps (max=128, min=0 resets to default delay)
      UPDOWN             : in    std_logic;                     -- 0- UP, 1- DOWN
      -- delayf ports
      DELAYF_LOADN       : out   std_logic;
      DELAYF_MOVE        : out   std_logic;
      DELAYF_DIRECTION   : out   std_logic
   );
end entity delayf_ctrl;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of delayf_ctrl is

   -- declare signals,  components here

   type t_STATE is (IDLE, LOAD_DEFAULT, TRIGGER_MOVE,  MOVE, MOVE_WAIT, CHECK_MOVE_CNT, MOVE_DONE);

   signal current_state, next_state : t_STATE;

   signal en_reg                    : std_logic_vector(1 downto 0);
   signal ndelay_reg                : std_logic_vector(NDELAY'length - 1 downto 0);
   signal move_cnt                  : unsigned(NDELAY'length - 1 downto 0);
   signal load_default_cnt          : unsigned(3 downto 0);
   signal move_delay_cnt            : unsigned(3 downto 0);
   signal move_wait_cnt             : unsigned(3 downto 0);

begin

   -- To capture rising edge of en
   en_reg_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         en_reg <= (others => '0');
      elsif rising_edge(CLK) then
         en_reg <= en_reg(0) & EN;
      end if;

   end process en_reg_proc;

   -- Capture all required inputs only on idle state
   ndelay_reg_proc : process (all) is
   begin

      if RESET_N = '0' then
         ndelay_reg       <= (others => '0');
         DELAYF_DIRECTION <= '0';
      elsif rising_edge(CLK) then
         if current_state = IDLE then
            ndelay_reg       <= NDELAY;
            DELAYF_DIRECTION <= UPDOWN;
         else
            ndelay_reg       <= ndelay_reg;
            DELAYF_DIRECTION <= DELAYF_DIRECTION;
         end if;
      end if;

   end process ndelay_reg_proc;

   -- Count trigger_move cycles
   move_cnt_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         move_cnt <= (others => '0');
      elsif rising_edge(CLK) then
         if current_state = TRIGGER_MOVE then
            move_cnt <= move_cnt + 1;
         elsif current_state = IDLE then
            move_cnt <= (others => '0');
         else
            move_cnt <= move_cnt;
         end if;
      end if;

   end process move_cnt_proc;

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
   -- State machine combo
   -- ----------------------------------------------------------------------------
   fsm : process (all) is
   begin

      next_state <= current_state;

      case current_state is

         when IDLE =>

            if en_reg = "01" then  -- rising edge of en
               if unsigned(ndelay_reg) = 0 then
                  next_state <= LOAD_DEFAULT;
               else
                  next_state <= TRIGGER_MOVE;
               end if;
            else
               next_state <= IDLE;
            end if;

         when LOAD_DEFAULT =>

            if unsigned(load_default_cnt) > 0 then
               next_state <= LOAD_DEFAULT;
            else
               next_state <= MOVE_DONE;
            end if;

         when TRIGGER_MOVE =>
            next_state <= MOVE;

         when MOVE =>

            if move_delay_cnt > 0 then
               next_state <= MOVE;
            else
               next_state <= CHECK_MOVE_CNT;
            end if;

         when CHECK_MOVE_CNT =>

            if move_cnt < unsigned(ndelay_reg) then
               next_state <= MOVE_WAIT;
            else
               next_state <= MOVE_DONE;
            end if;

         when MOVE_WAIT =>

            if move_wait_cnt > 0 then
               next_state <= MOVE_WAIT;
            else
               next_state <= TRIGGER_MOVE;
            end if;

         when MOVE_DONE =>
            next_state <= IDLE;

         when others =>

      end case;

   end process fsm;

   -- ----------------------------------------------------------------------------
   -- Output registers depending from fsm
   -- ----------------------------------------------------------------------------
   delayf_loadn_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         DELAYF_LOADN     <= '1';
         DELAYF_MOVE      <= '0';
         BUSY             <= '1';
         DONE             <= '0';
         load_default_cnt <= (others => '0');
         move_delay_cnt   <= (others => '0');
         move_wait_cnt    <= (others => '0');
      elsif rising_edge(CLK) then
         if current_state = IDLE then
            BUSY <= '0';
         else
            BUSY <= '1';
         end if;

         if current_state = LOAD_DEFAULT then
            DELAYF_LOADN <= '0';
         else
            DELAYF_LOADN <= '1';
         end if;

         if current_state = LOAD_DEFAULT then
            load_default_cnt <= load_default_cnt - 1;
         else
            load_default_cnt <= (others => '1');
         end if;

         if current_state = MOVE then
            DELAYF_MOVE <= '1';
         else
            DELAYF_MOVE <= '0';
         end if;

         if current_state = MOVE then
            move_delay_cnt <= move_delay_cnt - 1;
         else
            move_delay_cnt <= (others => '1');
         end if;

         if current_state = MOVE_WAIT then
            move_wait_cnt <= move_wait_cnt - 1;
         else
            move_wait_cnt <= (others => '1');
         end if;

         if current_state = MOVE_DONE then
            DONE <= '1';
         else
            DONE <= '0';
         end if;
      end if;

   end process delayf_loadn_proc;

end architecture arch;


