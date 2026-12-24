-- ----------------------------------------------------------------------------
-- FILE:   config_ctrl.vhd
-- DESCRIPTION:  controls altpll_reconfig module
-- DATE:  April 6, 2015
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity config_ctrl is
   port (
      CLK         : in    std_logic;
      RST         : in    std_logic;
      BUSY        : in    std_logic;

      ADDR        : in    std_logic_vector(7 downto 0);
      RD_DATA     : in    std_logic;
      SPI_DATA    : in    std_logic_vector(143 downto 0);
      EN_CONFIG   : in    std_logic;
      EN_CLK      : out   std_logic;
      WR_ROM      : out   std_logic;
      RECONFIG    : out   std_logic;
      CONFIG_DATA : out   std_logic
   );
end entity config_ctrl;

architecture arch of config_ctrl is

   type t_FSM is (IDLE, S0, W0, S1, W1);

   signal state_r,    state_n    : t_FSM;
   signal fall_r,     fall_n     : std_logic_vector(1 downto 0);
   signal q_r,        q_n        : std_logic;
   signal addr_r,     addr_n     : std_logic_vector(7 downto 0);
   signal clk_ctrl_r, clk_ctrl_n : std_logic;

   signal config                 : std_logic;
   signal stop_clk               : std_logic;

begin

   reg_proc : process (CLK, RST) is
   begin

      if RST = '1' then
         state_r    <= IDLE;
         clk_ctrl_r <= '0';
         addr_r     <= (others => '0');
         fall_r     <= (others => '0');
         q_r        <= '0';
      elsif rising_edge(CLK) then
         state_r    <= state_n;
         clk_ctrl_r <= clk_ctrl_n;
         addr_r     <= addr_n;
         q_r        <= q_n;
         fall_r     <= fall_n;
      end if;

   end process reg_proc;

   addr_n <= ADDR;
   fall_n <= fall_r(0) & EN_CONFIG;

   config   <= '1' when fall_r = "01" else
               '0';  -- detect config. signal change from '0' to '1'
   stop_clk <= '1' when fall_r = "10" else
               '0';  -- detect config. signal change from '1' to '0'

   data_proc : process (SPI_DATA, q_r, RD_DATA, addr_r) is
   begin

      q_n <= q_r;

      if RD_DATA = '1' then
         q_n <= SPI_DATA(to_integer(unsigned(addr_r)));
      end if;

   end process data_proc;

   CONFIG_DATA <= q_r;
   EN_CLK      <= clk_ctrl_r;

   ctrl_proc : process (BUSY, state_r, config, clk_ctrl_r, stop_clk) is
   begin

      state_n    <= state_r;
      clk_ctrl_n <= clk_ctrl_r;
      WR_ROM     <= '0';
      RECONFIG   <= '0';

      case state_r is

         when IDLE =>                -- wait for configuration commnad

            if config = '1' and BUSY = '0' then
               state_n <= S0;
            else
               if stop_clk = '1' then
                  clk_ctrl_n <= '0';
               end if;
               state_n <= state_r;
            end if;

         when S0 =>                  -- write data from SPI reg. to the altera pll reconfiguration core
            WR_ROM  <= '1';
            state_n <= W0;

         when W0 =>                  -- wait

            if BUSY = '0' then
               state_n <= S1;
            else
               state_n <= state_r;
            end if;                  --- assert reconfiguration signal

         when S1 =>
            RECONFIG <= '1';
            state_n  <= W1;

         when W1 =>                  -- disable clock output

            if BUSY = '0' then
               state_n    <= IDLE;
               clk_ctrl_n <= '1';    -- enable PLL clock input
            else
               state_n <= state_r;
            end if;

         when others =>
            state_n <= IDLE;

      end case;

   end process ctrl_proc;

end architecture arch;
