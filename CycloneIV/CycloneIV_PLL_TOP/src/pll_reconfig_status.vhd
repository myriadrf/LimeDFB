-- ----------------------------------------------------------------------------
-- FILE:   pll_reconfig_status.vhd
-- DESCRIPTION:  Shows when pll reconfiguration has been completed
-- DATE:  Mar 29, 2016
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity pll_reconfig_status is
   port (
      -- input ports
      CLK                : in    std_logic;
      RESET_N            : in    std_logic;
      RECONFIG_EN        : in    std_logic;
      SCANDONE           : in    std_logic;
      EXCLUDE_PS_STATUS  : in    std_logic;
      PS_EN              : in    std_logic;
      PS_STATUS          : in    std_logic;
      -- output ports
      RCFIG_COMPLETE     : out   std_logic
   );
end entity pll_reconfig_status;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of pll_reconfig_status is

   -- declare signals,  components here

   type t_STATE is (IDLE, RECONFIG_BEGIN, WAIT_PS_BEGIN, PS_BEGIN, RECONFIG_COMPLETE);

   signal current_state, next_state    : t_STATE;

   signal scandone_reg0, scandone_reg1 : std_logic;
   signal scandone_fall                : std_logic;
-- signal ps_en_reg0, ps_en_reg1 : std_logic;
-- signal ps_en_rising  : std_logic;

begin

   rcfig_complete_proc : process (current_state) is
   begin

      if (current_state = RECONFIG_COMPLETE) then
         RCFIG_COMPLETE <= '1';
      else
         RCFIG_COMPLETE <= '0';
      end if;

   end process rcfig_complete_proc;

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
   fsm : process (current_state, RECONFIG_EN, scandone_fall, PS_STATUS, EXCLUDE_PS_STATUS) is
   begin

      next_state <= current_state;

      case current_state is

         when IDLE =>              -- idle state, wait for reconfiguration enable

            if RECONFIG_EN = '1' then
               next_state <= RECONFIG_BEGIN;
            else
               next_state <= IDLE;
            end if;

         when RECONFIG_BEGIN =>    -- wait for reconfiguration complete

            if scandone_fall = '1' then
               if EXCLUDE_PS_STATUS = '0' then
                  next_state <= WAIT_PS_BEGIN;
               else
                  next_state <= RECONFIG_COMPLETE;
               end if;
            else
               next_state <= RECONFIG_BEGIN;
            end if;

         when WAIT_PS_BEGIN =>     -- wait for phase shift enable

            if PS_STATUS = '1' then
               next_state <= PS_BEGIN;
            else
               next_state <= WAIT_PS_BEGIN;
            end if;

         when PS_BEGIN =>          -- wait for phase shift complete

            if PS_STATUS = '0' then
               next_state <= RECONFIG_COMPLETE;
            else
               next_state <= PS_BEGIN;
            end if;

         when RECONFIG_COMPLETE => -- reconfig complete, wait for another reconfiguration

            if RECONFIG_EN = '0' then
               next_state <= IDLE;
            else
               next_state <= RECONFIG_COMPLETE;
            end if;

         when others =>
            next_state <= IDLE;

      end case;

   end process fsm;

   scandone_reg0_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         scandone_reg0 <= '0';
         scandone_reg1 <= '0';
      -- ps_en_reg0<='0';
      -- ps_en_reg1<='0';
      elsif (CLK'event and CLK = '1') then
         scandone_reg0 <= SCANDONE;
         scandone_reg1 <= scandone_reg0;
      -- ps_en_reg0<=ps_en;
      -- ps_en_reg1<=ps_en_reg0;
      end if;

   end process scandone_reg0_proc;

   scandone_fall <= '1' when scandone_reg0 = '0' and scandone_reg1 = '1' else
                    '0';
-- ps_en_rising  <= '1' when ps_en_reg0='1' and ps_en_reg1='0' else '0';

end architecture arch;




