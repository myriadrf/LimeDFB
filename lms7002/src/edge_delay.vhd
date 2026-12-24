-- ----------------------------------------------------------------------------
-- FILE:          edge_delay.vhd
-- DESCRIPTION:   describe file
-- DATE:          Jan 27, 2016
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

entity edge_delay is
   port (
      CLK      : in    std_logic;
      RESET_N  : in    std_logic;
      -- Parameters
      RISE_DLY : in    std_logic_vector(15 downto 0);
      FALL_DLY : in    std_logic_vector(15 downto 0);
      D        : in    std_logic;  -- Signal in
      Q        : out   std_logic   -- Delayed signal out
   );
end entity edge_delay;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of edge_delay is

   -- declare signals,  components here
   signal d_reg                     : std_logic_vector(1 downto 0);
   signal rise_cnt                  : unsigned(15 downto 0);
   signal fall_cnt                  : unsigned(15 downto 0);
   signal q_reg                     : std_logic;

   type t_STATE is (IDLE, RISE_DELAY, ASSERT_Q, WAIT_FALL, FALL_DELAY);

   signal current_state, next_state : t_STATE;

begin

   -- ----------------------------------------------------------------------------
   -- Input registers
   -- ----------------------------------------------------------------------------
   d_reg_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         d_reg <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         d_reg <= d_reg(0) & D;
      end if;

   end process d_reg_proc;

   -- ----------------------------------------------------------------------------
   -- Delay counters
   -- ----------------------------------------------------------------------------
   rise_cnt_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         rise_cnt <= (others => '0');
         fall_cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if current_state = IDLE then
            rise_cnt <= (others => '0');
         elsif current_state = RISE_DELAY then
            rise_cnt <= rise_cnt + 1;
         else
            rise_cnt <= rise_cnt;
         end if;

         if current_state = IDLE or current_state = WAIT_FALL then
            fall_cnt <= (others => '0');
         elsif current_state = FALL_DELAY then
            fall_cnt <= fall_cnt + 1;
         else
            fall_cnt <= fall_cnt;
         end if;
      end if;

   end process rise_cnt_proc;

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
   fsm : process (current_state, D, RISE_DLY, FALL_DLY, rise_cnt, fall_cnt) is
   begin

      next_state <= current_state;

      case current_state is

         when IDLE => -- idle state

            if D = '1' then
               next_state <= RISE_DELAY;
            else
               next_state <= IDLE;
            end if;

         when RISE_DELAY =>

            if D = '1' then
               if rise_cnt < unsigned(RISE_DLY) then
                  next_state <= RISE_DELAY;
               else
                  next_state <= WAIT_FALL;
               end if;
            else
               next_state <= FALL_DELAY;
            end if;

         when WAIT_FALL =>

            if D = '1' then
               next_state <= WAIT_FALL;
            else
               next_state <= FALL_DELAY;
            end if;

         when FALL_DELAY =>

            if D = '0' then
               if fall_cnt < unsigned(FALL_DLY) then
                  next_state <= FALL_DELAY;
               else
                  next_state <= IDLE;
               end if;
            else
               next_state <= WAIT_FALL;
            end if;

         when others =>
            next_state <= IDLE;

      end case;

   end process fsm;

   -- ----------------------------------------------------------------------------
   -- output registers
   -- ----------------------------------------------------------------------------
   q_reg_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         q_reg <= '0';
      elsif (CLK'event and CLK = '1') then
         if current_state = WAIT_FALL then
            q_reg <= '1';
         elsif current_state = IDLE or current_state = RISE_DELAY then
            q_reg <= '0';
         else
            q_reg <= q_reg;
         end if;
      end if;

   end process q_reg_proc;

   -- ----------------------------------------------------------------------------
   -- output ports
   -- ----------------------------------------------------------------------------
   Q <= q_reg;

end architecture arch;


