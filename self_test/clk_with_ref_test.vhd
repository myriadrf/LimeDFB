-- ----------------------------------------------------------------------------
-- FILE:   clk_with_ref_test.vhd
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

entity clk_with_ref_test is
   port (
      -- input ports
      REFCLK          : in    std_logic;
      RESET_N         : in    std_logic;
      CLK0            : in    std_logic;
      CLK1            : in    std_logic;
      CLK2            : in    std_logic;
      CLK3            : in    std_logic;
      CLK4            : in    std_logic;
      CLK5            : in    std_logic;
      CLK6            : in    std_logic;
      TEST_EN         : in    std_logic;
      TEST_CNT0       : out   std_logic_vector(15 downto 0);
      TEST_CNT1       : out   std_logic_vector(15 downto 0);
      TEST_CNT2       : out   std_logic_vector(15 downto 0);
      TEST_CNT3       : out   std_logic_vector(15 downto 0);
      TEST_CNT4       : out   std_logic_vector(15 downto 0);
      TEST_CNT5       : out   std_logic_vector(15 downto 0);
      TEST_CNT6       : out   std_logic_vector(15 downto 0);
      TEST_COMPLETE   : out   std_logic;
      TEST_PASS_FAIL  : out   std_logic
   );
end entity clk_with_ref_test;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of clk_with_ref_test is

   -- declare signals,  components here
   signal cnt_ref_clk                        : unsigned (15 downto 0);
   signal cnt_ref_clk_en                     : std_logic;
   signal cnt_clk0                           : unsigned (15 downto 0);
   signal cnt_clk1                           : unsigned (15 downto 0);
   signal cnt_clk2                           : unsigned (15 downto 0);
   signal cnt_clk3                           : unsigned (15 downto 0);
   signal cnt_clk4                           : unsigned (15 downto 0);
   signal cnt_clk5                           : unsigned (15 downto 0);
   signal cnt_clk6                           : unsigned (15 downto 0);
   signal cnt_clk_en                         : std_logic;

   signal cnt_clk0_en_reg0, cnt_clk0_en_reg1 : std_logic;
   signal cnt_clk1_en_reg0, cnt_clk1_en_reg1 : std_logic;
   signal cnt_clk2_en_reg0, cnt_clk2_en_reg1 : std_logic;
   signal cnt_clk3_en_reg0, cnt_clk3_en_reg1 : std_logic;
   signal cnt_clk4_en_reg0, cnt_clk4_en_reg1 : std_logic;
   signal cnt_clk5_en_reg0, cnt_clk5_en_reg1 : std_logic;
   signal cnt_clk6_en_reg0, cnt_clk6_en_reg1 : std_logic;
   signal test_en_reg                        : std_logic_vector(1 downto 0);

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
         test_en_reg(0) <= TEST_EN;
         test_en_reg(1) <= test_en_reg(0);
         current_state  <= next_state;
      end if;

   end process fsm_f;

   -- ----------------------------------------------------------------------------
   -- state machine combo
   -- ----------------------------------------------------------------------------
   fsm : process (current_state, test_en_reg(1), cnt_ref_clk) is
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
               if cnt_ref_clk >= 65535 then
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

   -- ----------------------------------------------------------------------------
   -- clock cycle counter in clk1 domain
   -- ----------------------------------------------------------------------------
   cnt_clk1_proc : process (TEST_EN, CLK1) is
   begin

      if TEST_EN = '0' then
         cnt_clk1         <= (others => '0');
         cnt_clk1_en_reg0 <= '0';
         cnt_clk1_en_reg1 <= '0';
      elsif (CLK1'event and CLK1 = '1') then
         cnt_clk1_en_reg0 <= cnt_clk_en;
         cnt_clk1_en_reg1 <= cnt_clk1_en_reg0;
         if cnt_clk1_en_reg1 = '1' then
            cnt_clk1 <= cnt_clk1 + 1;
         else
            cnt_clk1 <= cnt_clk1;
         end if;
      end if;

   end process cnt_clk1_proc;

   -- ----------------------------------------------------------------------------
   -- clock cycle counter in clk2 domain
   -- ----------------------------------------------------------------------------
   cnt_clk2_proc : process (TEST_EN, CLK2) is
   begin

      if TEST_EN = '0' then
         cnt_clk2         <= (others => '0');
         cnt_clk2_en_reg0 <= '0';
         cnt_clk2_en_reg1 <= '0';
      elsif (CLK2'event and CLK2 = '1') then
         cnt_clk2_en_reg0 <= cnt_clk_en;
         cnt_clk2_en_reg1 <= cnt_clk2_en_reg0;
         if cnt_clk2_en_reg1 = '1' then
            cnt_clk2 <= cnt_clk2 + 1;
         else
            cnt_clk2 <= cnt_clk2;
         end if;
      end if;

   end process cnt_clk2_proc;

   -- ----------------------------------------------------------------------------
   -- clock cycle counter in clk3 domain
   -- ----------------------------------------------------------------------------
   cnt_clk3_proc : process (TEST_EN, CLK3) is
   begin

      if TEST_EN = '0' then
         cnt_clk3         <= (others => '0');
         cnt_clk3_en_reg0 <= '0';
         cnt_clk3_en_reg1 <= '0';
      elsif (CLK3'event and CLK3 = '1') then
         cnt_clk3_en_reg0 <= cnt_clk_en;
         cnt_clk3_en_reg1 <= cnt_clk3_en_reg0;
         if cnt_clk3_en_reg1 = '1' then
            cnt_clk3 <= cnt_clk3 + 1;
         else
            cnt_clk3 <= cnt_clk3;
         end if;
      end if;

   end process cnt_clk3_proc;

   -- ----------------------------------------------------------------------------
   -- clock cycle counter in clk4 domain
   -- ----------------------------------------------------------------------------
   cnt_clk4_proc : process (TEST_EN, CLK4) is
   begin

      if TEST_EN = '0' then
         cnt_clk4         <= (others => '0');
         cnt_clk4_en_reg0 <= '0';
         cnt_clk4_en_reg1 <= '0';
      elsif (CLK4'event and CLK4 = '1') then
         cnt_clk4_en_reg0 <= cnt_clk_en;
         cnt_clk4_en_reg1 <= cnt_clk4_en_reg0;
         if cnt_clk4_en_reg1 = '1' then
            cnt_clk4 <= cnt_clk4 + 1;
         else
            cnt_clk4 <= cnt_clk4;
         end if;
      end if;

   end process cnt_clk4_proc;

   -- ----------------------------------------------------------------------------
   -- clock cycle counter in clk5 domain
   -- ----------------------------------------------------------------------------
   cnt_clk5_proc : process (TEST_EN, CLK5) is
   begin

      if TEST_EN = '0' then
         cnt_clk5         <= (others => '0');
         cnt_clk5_en_reg0 <= '0';
         cnt_clk5_en_reg1 <= '0';
      elsif (CLK5'event and CLK5 = '1') then
         cnt_clk5_en_reg0 <= cnt_clk_en;
         cnt_clk5_en_reg1 <= cnt_clk5_en_reg0;
         if cnt_clk5_en_reg1 = '1' then
            cnt_clk5 <= cnt_clk5 + 1;
         else
            cnt_clk5 <= cnt_clk5;
         end if;
      end if;

   end process cnt_clk5_proc;

   -- ----------------------------------------------------------------------------
   -- clock cycle counter in clk6 domain
   -- ----------------------------------------------------------------------------
   cnt_clk6_proc : process (TEST_EN, CLK6) is
   begin

      if TEST_EN = '0' then
         cnt_clk6         <= (others => '0');
         cnt_clk6_en_reg0 <= '0';
         cnt_clk6_en_reg1 <= '0';
      elsif (CLK6'event and CLK6 = '1') then
         cnt_clk6_en_reg0 <= cnt_clk_en;
         cnt_clk6_en_reg1 <= cnt_clk6_en_reg0;
         if cnt_clk6_en_reg1 = '1' then
            cnt_clk6 <= cnt_clk6 + 1;
         else
            cnt_clk6 <= cnt_clk6;
         end if;
      end if;

   end process cnt_clk6_proc;

   TEST_CNT0 <= std_logic_vector(cnt_clk0);
   TEST_CNT1 <= std_logic_vector(cnt_clk1);
   TEST_CNT2 <= std_logic_vector(cnt_clk2);
   TEST_CNT3 <= std_logic_vector(cnt_clk3);
   TEST_CNT4 <= std_logic_vector(cnt_clk4);
   TEST_CNT5 <= std_logic_vector(cnt_clk5);
   TEST_CNT6 <= std_logic_vector(cnt_clk6);

end architecture arch;





