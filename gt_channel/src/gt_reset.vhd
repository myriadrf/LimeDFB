-- ----------------------------------------------------------------------------
-- FILE:          gt_reset.vhd
-- DESCRIPTION:   Reset sequencer module for GT transceiver
-- DATE:          12:11 2023-04-04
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

entity gt_reset is
   port (
      INIT_CLK       : in    std_logic;
      USER_CLK       : in    std_logic;
      HARD_RESET_N   : in    std_logic;
      SOFT_RESET_N   : in    std_logic;
      -- GT reset out
      GT_RESET       : out   std_logic;
      RESET          : out   std_logic
   );
end entity gt_reset;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of gt_reset is

   -- declare signals,  components here
   constant c_CYCLES_BEFORE_RESET_DEASSERT   : integer := 7;
   constant c_CYCLES_BEFORE_GT_RESET_ASSERT  : integer := 15;

   type t_STATE is (IDLE, PWR_ON_ST_0, PWR_ON_ST_1, PWR_ON, SOFT_RESET_SEQ_0, IN_SOFT_RESET);

   signal current_state, next_state          : t_STATE;

   signal gt_reset_active_cnt                : unsigned (7 downto 0);
   signal reset_hold_cnt                     : unsigned (7 downto 0);

   signal gt_reset_reg                       : std_logic;
   signal reset_reg_init_clk                 : std_logic;
   signal reset_reg_cdc                      : std_logic;
   signal reset_reg_user_clk                 : std_logic;

begin

   reset_hold_cnt_proc : process (INIT_CLK, HARD_RESET_N) is
   begin

      if (HARD_RESET_N = '0') then
         reset_hold_cnt <= (others => '0');
      elsif (INIT_CLK'event and INIT_CLK = '1') then
         if current_state = PWR_ON_ST_1 or current_state = SOFT_RESET_SEQ_0 then
            reset_hold_cnt <= reset_hold_cnt + 1;
         elsif current_state = IDLE or current_state = PWR_ON then
            reset_hold_cnt <= (others => '0');
         else
            reset_hold_cnt <= reset_hold_cnt;
         end if;
      end if;

   end process reset_hold_cnt_proc;

   -- ----------------------------------------------------------------------------
   -- state machine, Synchronous to init_clk
   -- ----------------------------------------------------------------------------
   fsm_f : process (INIT_CLK, HARD_RESET_N) is
   begin

      if (HARD_RESET_N = '0') then
         current_state <= IDLE;
      elsif (INIT_CLK'event and INIT_CLK = '1') then
         current_state <= next_state;
      end if;

   end process fsm_f;

   -- ----------------------------------------------------------------------------
   -- state machine combo
   -- ----------------------------------------------------------------------------
   fsm : process (all) is
   begin

      next_state <= current_state;

      case current_state is

         when IDLE =>

            if SOFT_RESET_N = '1' then
               next_state <= PWR_ON_ST_0;
            else
               next_state <= IDLE;
            end if;

         when PWR_ON_ST_0 =>
            next_state <= PWR_ON_ST_1;

         when PWR_ON_ST_1 =>

            if reset_hold_cnt < c_CYCLES_BEFORE_RESET_DEASSERT then
               next_state <= PWR_ON_ST_1;
            else
               next_state <= PWR_ON;
            end if;

         when PWR_ON =>

            if SOFT_RESET_N = '0' then
               next_state <= SOFT_RESET_SEQ_0;
            else
               next_state <= PWR_ON;
            end if;

         when SOFT_RESET_SEQ_0 =>

            if reset_hold_cnt < c_CYCLES_BEFORE_GT_RESET_ASSERT then
               next_state <= SOFT_RESET_SEQ_0;
            else
               next_state <= IN_SOFT_RESET;
            end if;

         when IN_SOFT_RESET =>

            if SOFT_RESET_N = '0' then
               next_state <= IN_SOFT_RESET;
            else
               next_state <= PWR_ON_ST_0;
            end if;

         when others =>
            next_state <= IDLE;

      end case;

   end process fsm;

   gt_reset_reg_proc : process (INIT_CLK, HARD_RESET_N) is
   begin

      if (HARD_RESET_N = '0') then
         gt_reset_reg <= '1';
      elsif (INIT_CLK'event and INIT_CLK = '1') then
         if current_state = PWR_ON_ST_0 then
            gt_reset_reg <= '0';
         elsif current_state = IDLE or current_state = IN_SOFT_RESET then
            gt_reset_reg <= '1';
         else
            gt_reset_reg <= gt_reset_reg;
         end if;
      end if;

   end process gt_reset_reg_proc;

   reset_reg_init_clk_proc : process (INIT_CLK, HARD_RESET_N) is
   begin

      if (HARD_RESET_N = '0') then
         reset_reg_init_clk <= '1';
      elsif (INIT_CLK'event and INIT_CLK = '1') then
         if current_state = PWR_ON then
            reset_reg_init_clk <= '0';
         elsif current_state = IDLE or current_state = SOFT_RESET_SEQ_0 then
            reset_reg_init_clk <= '1';
         else
            reset_reg_init_clk <= reset_reg_init_clk;
         end if;
      end if;

   end process reset_reg_init_clk_proc;

   reset_reg_cdc_proc : process (USER_CLK, reset_reg_init_clk) is
   begin

      if (reset_reg_init_clk = '1') then
         reset_reg_cdc      <= '1';
         reset_reg_user_clk <= '1';
      elsif (USER_CLK'event and USER_CLK = '1') then
         reset_reg_cdc      <= '0';
         reset_reg_user_clk <= reset_reg_cdc;
      end if;

   end process reset_reg_cdc_proc;

   GT_RESET <= gt_reset_reg;
   RESET    <= reset_reg_user_clk;

end architecture arch;


