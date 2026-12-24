-- ----------------------------------------------------------------------------
-- FILE:          delay_ctrl_tb.vhd
-- DESCRIPTION:
-- DATE:          Feb 13, 2014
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

entity delayf_ctrl_tb is
end entity delayf_ctrl_tb;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture tb_behave of delayf_ctrl_tb is

   constant c_CLK0_PERIOD     : time := 10 ns;
   constant c_CLK1_PERIOD     : time := 10 ns;
   -- signals
   signal clk0, clk1          : std_logic;
   signal reset_n             : std_logic;

   signal dut0_en             : std_logic;
   signal dut0_phase          : std_logic_vector(7 downto 0);
   signal dut0_sel            : std_logic_vector(2 downto 0);
   signal dut0_updown         : std_logic;

   signal dut0_smpl_cmp_en    : std_logic;
   signal dut0_smpl_cmp_done  : std_logic;
   signal dut0_smpl_cmp_error : std_logic;

begin

   clock0 : process is
   begin

      clk0 <= '0';
      wait for c_CLK0_PERIOD / 2;
      clk0 <= '1';
      wait for c_CLK0_PERIOD / 2;

   end process clock0;

   clock : process is
   begin

      clk1 <= '0';
      wait for c_CLK1_PERIOD / 2;
      clk1 <= '1';
      wait for c_CLK1_PERIOD / 2;

   end process clock;

   res : process is
   begin

      reset_n <= '0';
      wait for 20 ns;
      reset_n <= '1';
      wait;

   end process res;

   dut0_en_proc : process is
   begin

      dut0_en <= '0';
      wait until reset_n = '1' and rising_edge(clk0);
      dut0_en <= '1';
      wait;

   end process dut0_en_proc;

   -- only min found
   -- process is
   -- begin
   --   dut0_smpl_cmp_done      <= '0';
   --   dut0_smpl_cmp_error     <= '0';
   --   wait until rising_edge(dut0_smpl_cmp_en) and reset_n = '1';
   --   wait until rising_edge(clk0);
   --   dut0_smpl_cmp_done      <= '1';
   --   dut0_smpl_cmp_error     <= '0';
   --   wait until rising_edge(clk0);
   --   wait until rising_edge(clk0);
   -- end process;

   -- ERROR
   -- process is
   -- begin
   --   dut0_smpl_cmp_done      <= '0';
   --   dut0_smpl_cmp_error     <= '0';
   --   wait until rising_edge(dut0_smpl_cmp_en) and reset_n = '1';
   --   wait until rising_edge(clk0);
   --   dut0_smpl_cmp_done      <= '1';
   --   dut0_smpl_cmp_error     <= '1';
   --   wait until falling_edge(dut0_smpl_cmp_en) and reset_n = '1';
   --   wait until rising_edge(clk0);
   --   dut0_smpl_cmp_done      <= '0';
   --   dut0_smpl_cmp_error     <= '0';
   -- end process;

   dut0_smpl_cmp_done_proc : process is
   begin

      dut0_smpl_cmp_done  <= '0';
      dut0_smpl_cmp_error <= '0';
      -- ERROR
      wait until rising_edge(dut0_smpl_cmp_en) and reset_n = '1';
      wait until rising_edge(clk0);
      dut0_smpl_cmp_done  <= '1';
      dut0_smpl_cmp_error <= '1';
      wait until falling_edge(dut0_smpl_cmp_en) and reset_n = '1';
      wait until rising_edge(clk0);
      dut0_smpl_cmp_done  <= '0';
      dut0_smpl_cmp_error <= '0';
      -- ERROR
      wait until rising_edge(dut0_smpl_cmp_en) and reset_n = '1';
      wait until rising_edge(clk0);
      dut0_smpl_cmp_done  <= '1';
      dut0_smpl_cmp_error <= '1';
      wait until falling_edge(dut0_smpl_cmp_en) and reset_n = '1';
      wait until rising_edge(clk0);
      dut0_smpl_cmp_done  <= '0';
      dut0_smpl_cmp_error <= '0';
      -- OK min
      wait until rising_edge(dut0_smpl_cmp_en) and reset_n = '1';
      wait until rising_edge(clk0);
      dut0_smpl_cmp_done  <= '1';
      dut0_smpl_cmp_error <= '0';
      wait until falling_edge(dut0_smpl_cmp_en) and reset_n = '1';
      wait until rising_edge(clk0);
      dut0_smpl_cmp_done  <= '0';
      dut0_smpl_cmp_error <= '0';
      -- OK
      wait until rising_edge(dut0_smpl_cmp_en) and reset_n = '1';
      wait until rising_edge(clk0);
      dut0_smpl_cmp_done  <= '1';
      dut0_smpl_cmp_error <= '0';
      wait until falling_edge(dut0_smpl_cmp_en) and reset_n = '1';
      wait until rising_edge(clk0);
      dut0_smpl_cmp_done  <= '0';
      dut0_smpl_cmp_error <= '0';
      -- ERRO MAX
      wait until rising_edge(dut0_smpl_cmp_en) and reset_n = '1';
      wait until rising_edge(clk0);
      dut0_smpl_cmp_done  <= '1';
      dut0_smpl_cmp_error <= '1';
      wait until falling_edge(dut0_smpl_cmp_en) and reset_n = '1';
      wait until rising_edge(clk0);
      dut0_smpl_cmp_done  <= '0';
      dut0_smpl_cmp_error <= '0';
      -- OK midle
      wait until rising_edge(dut0_smpl_cmp_en) and reset_n = '1';
      wait until rising_edge(clk0);
      dut0_smpl_cmp_done  <= '1';
      dut0_smpl_cmp_error <= '0';
      wait until falling_edge(dut0_smpl_cmp_en) and reset_n = '1';
      wait until rising_edge(clk0);
      dut0_smpl_cmp_done  <= '0';
      dut0_smpl_cmp_error <= '0';

   end process dut0_smpl_cmp_done_proc;

   dut0_phase  <= x"00";
   dut0_sel    <= "000";
   dut0_updown <= '1';

   -- phsft_dut0 : entity work.delayf_ctrl
   -- port map(
   --   clk               => clk0,
   --   reset_n           => reset_n,
   --   busy              => open,
   --   en                => dut0_en,
   --   phase             => dut0_phase,
   --   updown            => dut0_updown,
   --   --delayf ports
   --   delayf_loadn      => open,
   --   delayf_move       => open,
   --   delayf_direction  => open
   -- );

   dut0 : entity work.delay_ctrl_top
      port map (
         CLK     => clk0,
         RESET_N => reset_n,
         --
         DELAY_EN    => dut0_en,
         DELAY_SEL   => "00",
         DELAY_DIR   => '0',
         DELAY_MODE  => '1',
         DELAY_DONE  => open,
         DELAY_ERROR => open,
         -- signals from sample compare module (required for automatic phase searching)
         SMPL_CMP_EN    => dut0_smpl_cmp_en,
         SMPL_CMP_DONE  => dut0_smpl_cmp_done,
         SMPL_CMP_ERROR => dut0_smpl_cmp_error,
         SMPL_CMP_CNT   => open,

         DELAYF_LOADN     => open,
         DELAYF_MOVE      => open,
         DELAYF_DIRECTION => open

      );

end architecture tb_behave;

