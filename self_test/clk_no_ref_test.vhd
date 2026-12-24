-- ----------------------------------------------------------------------------
-- FILE:   clk_no_ref_test.vhd
-- DESCRIPTION:  Counts clock transitions with no reference clock
-- DATE:  Sep 5, 2016
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity clk_no_ref_test is
   port (
      -- input ports
      CLK             : in    std_logic;
      RESET_N         : in    std_logic;
      TEST_EN         : in    std_logic;
      TEST_CNT        : out   std_logic_vector(15 downto 0);
      TEST_COMPLETE   : out   std_logic;
      TEST_PASS_FAIL  : out   std_logic
   );
end entity clk_no_ref_test;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of clk_no_ref_test is

   -- declare signals,  components here
   signal cnt                       : unsigned (15 downto 0);
   signal cnt_en                    : std_logic;
   signal test_en_reg               : std_logic_vector(1 downto 0);

   type t_STATE is (IDLE, COUNT, COUNT_END);

   signal current_state, next_state : t_STATE;

begin

   -- ----------------------------------------------------------------------------
   -- clock cycle counter
   -- ----------------------------------------------------------------------------
   cnt_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if cnt_en = '1' then
            cnt <= cnt + 1;
         else
            cnt <= cnt;
         end if;
      end if;

   end process cnt_proc;

   cnt_en_proc : process (current_state) is
   begin

      if (current_state = COUNT or current_state = COUNT_END) then
         cnt_en <= '1';
      else
         cnt_en <= '0';
      end if;

   end process cnt_en_proc;

   test_complete_proc : process (current_state) is
   begin

      if (current_state = COUNT_END) then
         TEST_COMPLETE  <= '1';
         TEST_PASS_FAIL <= '1';
      else
         TEST_COMPLETE  <= '0';
         TEST_PASS_FAIL <= '0';
      end if;

   end process test_complete_proc;

   -- ----------------------------------------------------------------------------
   -- state machine
   -- ----------------------------------------------------------------------------

   fsm_f : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         current_state <= IDLE;
         test_en_reg   <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         current_state  <= next_state;
         test_en_reg(0) <= TEST_EN;
         test_en_reg(1) <= test_en_reg(0);
      end if;

   end process fsm_f;

   -- ----------------------------------------------------------------------------
   -- state machine combo
   -- ----------------------------------------------------------------------------
   fsm : process (current_state, test_en_reg(1), cnt) is
   begin

      next_state <= current_state;

      case current_state is

         when IDLE =>            -- idle state

            if test_en_reg(1) = '1' then
               next_state <= COUNT;
            else
               next_state <= IDLE;
            end if;

         when COUNT =>           -- enable counting

            if test_en_reg(1) = '1' then
               if cnt >= 65535 then
                  next_state <= COUNT_END;
               else
                  next_state <= COUNT;
               end if;
            else
               next_state <= IDLE;
            end if;

         when COUNT_END =>       -- counter overflow

            if test_en_reg(1) = '0' then
               next_state <= IDLE;
            else
               next_state <= COUNT_END;
            end if;

         when others =>
            next_state <= IDLE;

      end case;

   end process fsm;

   TEST_CNT <= std_logic_vector(cnt);

end architecture arch;





