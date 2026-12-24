-- ----------------------------------------------------------------------------
-- FILE:   singl_clk_with_ref_test.vhd
-- DESCRIPTION:  Counts clock transitions for defined time period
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

entity singl_clk_with_ref_test is
   generic (
      g_CLOCK_TARGET : integer
   );
   port (
      -- input ports
      REFCLK          : in    std_logic;                     --! Reference clock
      RESET_N         : in    std_logic;                     --! Reset, active low
      CLK0            : in    std_logic;                     --! Clock to be tested

      TEST_EN         : in    std_logic;                     --! Test enable
      TEST_CNT0       : out   std_logic_vector(23 downto 0); --! Number of clock cycles counted during test
      TEST_COMPLETE   : out   std_logic;                     --! Test complete
      -- not implemented
      TEST_PASS_FAIL  : out   std_logic                      -- Test pass
   );
end entity singl_clk_with_ref_test;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of singl_clk_with_ref_test is

   -- declare signals,  components here
   signal cnt_ref_clk                        : unsigned (23 downto 0);
   signal cnt_ref_clk_en                     : std_logic;
   signal cnt_clk0                           : unsigned (23 downto 0);
   signal cnt_clk_en                         : std_logic;
   signal test_en_reg                        : std_logic_vector(1 downto 0);

   signal cnt_clk0_en_reg0, cnt_clk0_en_reg1 : std_logic;

   type t_STATE is (IDLE, COUNT, COUNT_END);

   signal current_state,    next_state       : t_STATE;

begin

   -- ----------------------------------------------------------------------------
   -- test complete signal
   -- ----------------------------------------------------------------------------
   test_complete_proc : process (current_state) is
   begin

      if (current_state = COUNT_END) then
         TEST_COMPLETE <= '1';
      else
         TEST_COMPLETE <= '0';
      end if;

   end process test_complete_proc;

   -- ----------------------------------------------------------------------------
   -- reference counter enable
   -- ----------------------------------------------------------------------------
   cnt_ref_clk_en_proc : process (current_state) is
   begin

      if (current_state = COUNT) then
         cnt_ref_clk_en <= '1';
      else
         cnt_ref_clk_en <= '0';
      end if;

   end process cnt_ref_clk_en_proc;

   -- ----------------------------------------------------------------------------
   -- clock cycle counter in ref_clk domain
   -- ----------------------------------------------------------------------------
   cnt_ref_clk_proc : process (RESET_N, REFCLK) is
   begin

      if RESET_N = '0' then
         cnt_ref_clk <= (others => '0');
      elsif (REFCLK'event and REFCLK = '1') then
         if cnt_ref_clk_en = '1' then
            cnt_ref_clk <= cnt_ref_clk + 1;
         else
            cnt_ref_clk <= (others => '0');
         end if;
      end if;

   end process cnt_ref_clk_proc;

   -- ----------------------------------------------------------------------------
   -- state machine
   -- ----------------------------------------------------------------------------

   fsm_f : process (REFCLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         current_state <= IDLE;
         test_en_reg   <= (others => '0');
      elsif (REFCLK'event and REFCLK = '1') then
         current_state  <= next_state;
         test_en_reg(0) <= TEST_EN;
         test_en_reg(1) <= test_en_reg(0);
      end if;

   end process fsm_f;

   -- ----------------------------------------------------------------------------
   -- state machine combo
   -- ----------------------------------------------------------------------------
   fsm : process (current_state, test_en_reg(1), cnt_ref_clk) is
   begin

      next_state <= current_state;

      case current_state is

         when IDLE =>                                -- idle state

            if test_en_reg(1) = '1' then
               next_state <= COUNT;
            else
               next_state <= IDLE;
            end if;

         when COUNT =>                               -- enable counting

            if test_en_reg(1) = '1' then
               if cnt_ref_clk >= g_CLOCK_TARGET then -- 0.1s , if using 125MHz reflock
                  next_state <= COUNT_END;
               else
                  next_state <= COUNT;
               end if;
            else
               next_state <= IDLE;
            end if;

         when COUNT_END =>                           -- counter overflow

            if test_en_reg(1) = '0' then
               next_state <= IDLE;
            else
               next_state <= COUNT_END;
            end if;

         when others =>
            next_state <= IDLE;

      end case;

   end process fsm;

   cnt_clk_en_proc : process (current_state) is
   begin

      if (current_state = COUNT) then
         cnt_clk_en <= '1';
      else
         cnt_clk_en <= '0';
      end if;

   end process cnt_clk_en_proc;

   -- ----------------------------------------------------------------------------
   -- clock cycle counter in clk0 domain
   -- ----------------------------------------------------------------------------
   cnt_clk0_proc : process (TEST_EN, CLK0) is
   begin

      if TEST_EN = '0' then
         cnt_clk0         <= (others => '0');
         cnt_clk0_en_reg0 <= '0';
         cnt_clk0_en_reg1 <= '0';
      elsif (CLK0'event and CLK0 = '1') then
         cnt_clk0_en_reg0 <= cnt_clk_en;
         cnt_clk0_en_reg1 <= cnt_clk0_en_reg0;
         if cnt_clk0_en_reg1 = '1' then
            cnt_clk0 <= cnt_clk0 + 1;
         else
            cnt_clk0 <= cnt_clk0;
         end if;
      end if;

   end process cnt_clk0_proc;

   TEST_CNT0 <= std_logic_vector(cnt_clk0);

end architecture arch;





