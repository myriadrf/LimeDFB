-- ----------------------------------------------------------------------------
-- FILE:   busy_delay.vhd
-- DESCRIPTION:  describe
-- DATE:  Feb 13, 2014
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity busy_delay is
   generic (
      g_CLOCK_PERIOD   : integer := 10;       -- input clock period in ns
      g_DELAY_TIME     : integer := 100       -- delay time in ms
   -- counter_value=delay_time*1000/clock_period<2^32
   -- delay counter is 32bit wide,
   );
   port (
      -- input ports
      CLK      : in    std_logic;
      RESET_N  : in    std_logic;
      BUSY_IN  : in    std_logic;
      BUSY_OUT : out   std_logic
   );
end entity busy_delay;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of busy_delay is

   -- declare signals,  components here
   signal   cnt                     : unsigned(31 downto 0);
   signal   busy_in_reg             : std_logic_vector(2 downto 0);
   signal   busy_rising             : std_logic;
   signal   busy_falling            : std_logic;
   signal   cnt_reset               : std_logic;
   signal   cnt_en                  : std_logic;
   signal   cnt_max                 : unsigned(31 downto 0);
   constant c_CNT_MAX_INTEGER       : integer := (g_DELAY_TIME * 1000000) / g_CLOCK_PERIOD;

   type t_STATE is (IDLE, RESET_COUNTER, DELAY_BUSY);

   signal current_state, next_state : t_STATE;

begin

   cnt_max <= to_unsigned(c_CNT_MAX_INTEGER, cnt_max'length);

   cnt_reset_proc : process (current_state) is
   begin

      if current_state = RESET_COUNTER then
         cnt_reset <= '1';
      else
         cnt_reset <= '0';
      end if;

   end process cnt_reset_proc;

   sync_reg : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         busy_in_reg <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         busy_in_reg <= busy_in_reg(1 downto 0) & BUSY_IN;
      end if;

   end process sync_reg;

   busy_out_sig : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         BUSY_OUT <= '0';
      elsif (CLK'event and CLK = '1') then
         if current_state = DELAY_BUSY or busy_in_reg(2) = '1' then
            BUSY_OUT <= '1';
         else
            BUSY_OUT <= '0';
         end if;
      end if;

   end process busy_out_sig;

   busy_rising  <= '1' when busy_in_reg(2 downto 1) = "01" else
                   '0';
   busy_falling <= '1' when busy_in_reg(2 downto 1) = "10" else
                   '0';

   cnt_en_proc : process (current_state, busy_in_reg) is
   begin

      if current_state = DELAY_BUSY and busy_in_reg(2) = '0' then
         cnt_en <= '1';
      else
         cnt_en <= '0';
      end if;

   end process cnt_en_proc;

   cnt_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if cnt_reset = '1' then
            cnt <= (others => '0');
         elsif cnt_en = '1' then
            if cnt < cnt_max then
               cnt <= cnt + 1;
            else
               cnt <= (others => '0');
            end if;
         else
            cnt <= cnt;
         end if;
      end if;

   end process cnt_proc;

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
   fsm : process (current_state, busy_rising, cnt_max, cnt) is
   begin

      next_state <= current_state;

      case current_state is

         when IDLE =>                   -- idle state

            if busy_rising = '1' then
               next_state <= RESET_COUNTER;
            else
               next_state <= IDLE;
            end if;

         when RESET_COUNTER =>          -- reset counter
            next_state <= DELAY_BUSY;

         when DELAY_BUSY =>             -- reset cnt if busy is captured again and wait for delay time

            if busy_rising = '1' then
               next_state <= RESET_COUNTER;
            else
               if cnt = cnt_max then
                  next_state <= IDLE;
               else
                  next_state <= DELAY_BUSY;
               end if;
            end if;

         when others =>
            next_state <= IDLE;

      end case;

   end process fsm;

end architecture arch;







