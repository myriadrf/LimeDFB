-- ----------------------------------------------------------------------------
-- FILE:          delay_ctrl_fsm.vhd
-- DESCRIPTION:   FSM for delay control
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

entity delay_ctrl_fsm is
   port (
      CLK                : in    std_logic;
      RESET_N            : in    std_logic;

      DELAY_EN           : in    std_logic;
      DELAY_SEL          : in    std_logic_vector(1 downto 0);  -- 0 FCLK1, 1 - TX_DIQ(not supported), 2 - FLCK2(not supported), 3 - RX_DIQ
      DELAY_DIR          : in    std_logic;
      DELAY_MODE         : in    std_logic;                     -- 0 - manual, 1 - auto
      DELAY_DONE         : out   std_logic;
      DELAY_ERROR        : out   std_logic;
      -- signals from sample compare module (required for automatic phase searching)
      SMPL_CMP_EN        : out   std_logic;
      SMPL_CMP_DONE      : in    std_logic;
      SMPL_CMP_ERROR     : in    std_logic;
      SMPL_CMP_CNT       : out   std_logic_vector(15 downto 0);
      --
      DELAYF_CTRL_EN     : out   std_logic;                     -- rising edge triggers dynamic phase shift
      DELAYF_CTRL_BUSY   : in    std_logic;                     -- 1 - busy, 0 - not busy
      DELAYF_CTRL_DONE   : in    std_logic;                     -- 1 - busy, 0 - not busy
      DELAYF_CTRL_NDELAY : out   std_logic_vector(7 downto 0);  -- phase value in steps (max=128, min=0 resets to default delay)
      DELAYF_CTRL_DIR    : out   std_logic                      -- 1- Decrease, 0- Increase
   );
end entity delay_ctrl_fsm;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of delay_ctrl_fsm is

   -- declare signals,  components here

   -- type state_type is (idle, reset_delay, move_delay, check_state, check_samples, min_found, max_found, move_to_middle, error, done);
   -- signal current_state, next_state : state_type;

   signal delay_en_reg             : std_logic;
   signal min_found_reg            : std_logic;
   signal max_found_reg            : std_logic;
   signal ndelay                   : unsigned(DELAYF_CTRL_NDELAY'length - 1 downto 0);
   signal move_cnt                 : unsigned(DELAYF_CTRL_NDELAY'length - 1 downto 0);

   signal min_delay                : unsigned(DELAYF_CTRL_NDELAY'length - 1 downto 0);
   signal max_delay                : unsigned(DELAYF_CTRL_NDELAY'length - 1 downto 0);
   signal delay_range              : unsigned(DELAYF_CTRL_NDELAY'length - 1 downto 0);
   signal half_delay_range         : unsigned(DELAYF_CTRL_NDELAY'length - 1 downto 0);
   signal middle_delay             : unsigned(DELAYF_CTRL_NDELAY'length - 1 downto 0);

   signal move_wait_cnt            : unsigned(3 downto 0);

   signal smpl_cmp_done_reg        : std_logic;

   signal delayf_ctrl_en_reg       : std_logic;
   signal delayf_ctrl_done_reg     : std_logic;

   constant c_MAX_DELAY_STEPS      : integer := 128;

   -- attribute syn_state_machine                  : boolean;
   -- attribute syn_state_machine of current_state : signal is true;
   -- attribute syn_encoding                    : string;
   -- attribute syn_encoding of current_state   : signal is "binary";
   -- attribute syn_encoding of next_state      : signal is "binary";

   -- attribute syn_enum_encoding : string;
   -- attribute syn_enum_encoding of state_type : type is "sequential";

   -- attribute enum_encoding: string;
   -- attribute enum_encoding of state_type: type is
   -- "0000 0001 0010 0011 0100 0101 0110 0111 1000 1001";

   signal current_state            : std_logic_vector(11 downto 0);
   signal next_state               : std_logic_vector(11 downto 0);
   signal debug_curent_state       : std_logic_vector(11 downto 0);

   constant c_IDLE                 : std_logic_vector(11 downto 0) := 12x"800";
   constant c_RESET_DELAY          : std_logic_vector(11 downto 0) := 12x"400";
   constant c_MOVE_DELAY           : std_logic_vector(11 downto 0) := 12x"200";
   constant c_MOVE_WAIT            : std_logic_vector(11 downto 0) := 12x"100";
   constant c_CHECK_STATE          : std_logic_vector(11 downto 0) := 12x"080";
   constant c_CHECK_SMPL_CMP_DONE  : std_logic_vector(11 downto 0) := 12x"040";
   constant c_CHECK_SAMPLES        : std_logic_vector(11 downto 0) := 12x"020";
   constant c_MIN_FOUND            : std_logic_vector(11 downto 0) := 12x"010";
   constant c_MAX_FOUND            : std_logic_vector(11 downto 0) := 12x"008";
   constant c_MOVE_TO_MIDDLE       : std_logic_vector(11 downto 0) := 12x"004";
   constant c_ERROR                : std_logic_vector(11 downto 0) := 12x"002";
   constant c_DONE                 : std_logic_vector(11 downto 0) := 12x"001";

   attribute syn_encoding                    : string;
   attribute syn_encoding of current_state : signal is "safe,onehot";
   attribute syn_encoding of next_state    : signal is "safe,onehot";

-- attribute keep: boolean;
-- attribute keep of debug_curent_state      : signal is true;

begin

   -- ----------------------------------------------------------------------------
   -- Input registers
   -- ----------------------------------------------------------------------------
   delay_en_reg_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         delay_en_reg         <= '0';
         smpl_cmp_done_reg    <= '0';
         delayf_ctrl_done_reg <= '0';
      elsif rising_edge(CLK) then
         delay_en_reg         <= DELAY_EN;
         smpl_cmp_done_reg    <= SMPL_CMP_DONE;
         delayf_ctrl_done_reg <= DELAYF_CTRL_DONE;
      end if;

   end process delay_en_reg_proc;

   -- ----------------------------------------------------------------------------
   -- State machine
   -- ----------------------------------------------------------------------------
   fsm_f : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         current_state <= c_IDLE;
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

         when c_IDLE =>

            if delay_en_reg = '0' and DELAY_EN = '1' then
               if DELAY_MODE = '1' then
                  next_state <= c_RESET_DELAY;
               else
                  next_state <= c_IDLE;
               end if;
            else
               next_state <= c_IDLE;
            end if;

         when c_RESET_DELAY =>

            if delayf_ctrl_done_reg = '0' and DELAYF_CTRL_DONE = '1' then
               if min_found_reg = '1' and max_found_reg = '1' then
                  next_state <= c_MOVE_TO_MIDDLE;
               else
                  next_state <= c_CHECK_SMPL_CMP_DONE;
               end if;
            else
               next_state <= c_RESET_DELAY;
            end if;

         when c_CHECK_STATE =>

            if min_found_reg = '1' and max_found_reg = '1' then
               next_state <= c_RESET_DELAY;
            else
               next_state <= c_CHECK_SMPL_CMP_DONE;
            end if;

         when c_CHECK_SMPL_CMP_DONE =>

            if smpl_cmp_done_reg = '1' or SMPL_CMP_DONE = '1' then
               next_state <= c_CHECK_SMPL_CMP_DONE;
            else
               next_state <= c_CHECK_SAMPLES;
            end if;

         when c_CHECK_SAMPLES =>

            if smpl_cmp_done_reg = '0' and SMPL_CMP_DONE = '1' then
               if SMPL_CMP_ERROR = '0' and min_found_reg = '0' and max_found_reg = '0' then
                  next_state <= c_MIN_FOUND;
               elsif SMPL_CMP_ERROR = '0' and min_found_reg = '1' and max_found_reg = '1' then
                  next_state <= c_DONE;
               elsif SMPL_CMP_ERROR = '1' and min_found_reg = '1' and max_found_reg = '0'then
                  next_state <= c_MAX_FOUND;
               elsif SMPL_CMP_ERROR = '1' and min_found_reg = '1' and max_found_reg = '1'then
                  next_state <= c_ERROR;
               else
                  if unsigned(move_cnt) < c_MAX_DELAY_STEPS then
                     next_state <= c_MOVE_DELAY;
                  else
                     if min_found_reg = '1' then
                        next_state <= c_MAX_FOUND;
                     else
                        next_state <= c_ERROR;
                     end if;
                  end if;
               end if;
            else
               next_state <= c_CHECK_SAMPLES;
            end if;

         when c_MOVE_DELAY =>

            if delayf_ctrl_done_reg = '0' and DELAYF_CTRL_DONE = '1' then
               next_state <= c_MOVE_WAIT;
            else
               next_state <= c_MOVE_DELAY;
            end if;

         when c_MOVE_WAIT =>

            if unsigned(move_wait_cnt) > 0 then
               next_state <= c_MOVE_WAIT;
            else
               next_state <= c_CHECK_STATE;
            end if;

         when c_MOVE_TO_MIDDLE =>

            if delayf_ctrl_done_reg = '0' and DELAYF_CTRL_DONE = '1' then
               next_state <= c_CHECK_SMPL_CMP_DONE;
            else
               next_state <= c_MOVE_TO_MIDDLE;
            end if;

         when c_MIN_FOUND =>
            next_state <= c_CHECK_STATE;

         when c_MAX_FOUND =>
            next_state <= c_CHECK_STATE;

         when c_DONE =>
            next_state <= c_IDLE;

         when c_ERROR =>
            next_state <= c_IDLE;

         when others =>
            next_state <= c_IDLE;

      end case;

   end process fsm;

   delay_range      <= max_delay - min_delay;
   half_delay_range <= '0' & delay_range(delay_range'length - 1 downto 1);
   -- ----------------------------------------------------------------------------
   -- FSM dependant registers
   -- ----------------------------------------------------------------------------
   ndelay_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         ndelay             <= (others => '0');
         delayf_ctrl_en_reg <= '0';
         SMPL_CMP_EN        <= '0';
         min_found_reg      <= '0';
         max_found_reg      <= '0';
         move_cnt           <= (others => '0');
         min_delay          <= (others => '0');
         max_delay          <= (others => '0');
         DELAY_DONE         <= '0';
         DELAY_ERROR        <= '0';
         move_wait_cnt      <= (others => '0');
      elsif rising_edge(CLK) then
         if current_state = c_RESET_DELAY then
            ndelay <= (others => '0');
         elsif current_state = c_MOVE_TO_MIDDLE then
            ndelay <= min_delay + half_delay_range;
         else
            ndelay <= to_unsigned(1, ndelay'length);
         end if;

         if (current_state = c_MOVE_DELAY or current_state = c_RESET_DELAY or current_state = c_MOVE_TO_MIDDLE) and delayf_ctrl_en_reg = '0' then
            delayf_ctrl_en_reg <= '1';
         elsif (delayf_ctrl_done_reg = '0' and DELAYF_CTRL_DONE = '1') or current_state = c_IDLE then
            delayf_ctrl_en_reg <= '0';
         else
            delayf_ctrl_en_reg <= delayf_ctrl_en_reg;
         end if;

         if current_state = c_CHECK_SAMPLES then
            SMPL_CMP_EN <= '1';
         else
            SMPL_CMP_EN <= '0';
         end if;

         if current_state = c_MIN_FOUND then
            min_found_reg <= '1';
         elsif current_state = c_IDLE then
            min_found_reg <= '0';
         else
            min_found_reg <= min_found_reg;
         end if;

         if current_state = c_MAX_FOUND then
            max_found_reg <= '1';
         elsif current_state = c_IDLE then
            max_found_reg <= '0';
         else
            max_found_reg <= max_found_reg;
         end if;

         if current_state = c_IDLE then
            move_cnt <= (others => '0');
         elsif current_state = c_MOVE_DELAY and delayf_ctrl_en_reg = '0' then
            move_cnt <= move_cnt + 1;
         else
            move_cnt <= move_cnt;
         end if;

         if current_state = c_MIN_FOUND then
            min_delay <= move_cnt;
         elsif current_state = c_IDLE then
            min_delay <= (others => '0');
         else
            min_delay <= min_delay;
         end if;

         if current_state = c_MAX_FOUND then
            max_delay <= move_cnt;
         elsif current_state = c_IDLE then
            max_delay <= to_unsigned(c_MAX_DELAY_STEPS, max_delay'length);
         else
            max_delay <= max_delay;
         end if;

         if current_state = c_DONE or current_state = c_ERROR then
            DELAY_DONE <= '1';
         elsif delay_en_reg = '0' and DELAY_EN = '1' then
            DELAY_DONE <= '0';
         else
            DELAY_DONE <= DELAY_DONE;
         end if;

         if current_state = c_DONE then
            DELAY_ERROR <= '0';
         elsif current_state = c_ERROR then
            DELAY_ERROR <= '1';
         elsif delay_en_reg = '0' and DELAY_EN = '1' then
            DELAY_ERROR <= '0';
         else
            DELAY_ERROR <= DELAY_ERROR;
         end if;

         if current_state = c_MOVE_WAIT then
            move_wait_cnt <= move_wait_cnt - 1;
         else
            move_wait_cnt <= (others => '1');
         end if;
      end if;

   end process ndelay_proc;

   -- ----------------------------------------------------------------------------
   -- output ports
   -- ----------------------------------------------------------------------------
   DELAYF_CTRL_NDELAY <= std_logic_vector(ndelay);

   DELAYF_CTRL_EN  <= delayf_ctrl_en_reg;
   DELAYF_CTRL_DIR <= '0';

end architecture arch;
