-- ----------------------------------------------------------------------------
-- FILE:          delay_ctrl_tb.vhd
-- DESCRIPTION:   Testbench for delay_ctrl_top (automatic delay search)
-- DATE:          Feb 13, 2014
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
--    Dec 16, 2026: self-checking, sample compare model, window readback checks
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- Self-checking. A delay model counts the DELAYF control pulses (LOADN back to
-- the default delay, one step per MOVE) and a sample compare model passes when
-- the delay, in steps from the default, is inside the window of the scenario.
-- Each scenario runs one automatic search and checks done / error, the final
-- delay (min + (first failing step - min) / 2) and the win_min / win_max
-- readback. Scenario 1 is the stimulus of the original testbench (fail, fail,
-- pass, pass, fail, pass at the centre).
-- Run: ghdl -a --std=08 delayf_ctrl.vhd delay_ctrl_fsm.vhd delay_ctrl_top.vhd delay_ctrl_tb.vhd
--      ghdl -r --std=08 delayf_ctrl_tb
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

   constant c_CLK_PERIOD : time := 10 ns;

   signal clk            : std_logic := '0';
   signal reset_n        : std_logic := '0';
   signal delay_en       : std_logic := '0';
   signal delay_done     : std_logic;
   signal delay_error    : std_logic;
   signal win_min        : std_logic_vector(7 downto 0);
   signal win_max        : std_logic_vector(7 downto 0);
   signal smpl_cmp_en    : std_logic;
   signal smpl_cmp_done  : std_logic := '0';
   signal smpl_cmp_error : std_logic := '0';
   signal delayf_loadn   : std_logic;
   signal delayf_move    : std_logic;
   signal delayf_dir     : std_logic;
   signal sim_done       : boolean := false;

   -- Delay model: steps from the default delay
   signal steps          : integer := 0;
   signal move_reg       : std_logic := '0';
   -- Passing window of the current scenario, in steps (pass_lo > pass_hi: never passes)
   signal pass_lo        : integer := 0;
   signal pass_hi        : integer := -1;

begin

   clk <= not clk after c_CLK_PERIOD / 2 when not sim_done else
          '0';

   dut : entity work.delay_ctrl_top
      port map (
         clk              => clk,
         reset_n          => reset_n,
         delay_en         => delay_en,
         delay_sel        => "00",
         delay_dir        => '0',
         delay_mode       => '1',
         delay_done       => delay_done,
         delay_error      => delay_error,
         win_min          => win_min,
         win_max          => win_max,
         smpl_cmp_en      => smpl_cmp_en,
         smpl_cmp_done    => smpl_cmp_done,
         smpl_cmp_error   => smpl_cmp_error,
         smpl_cmp_cnt     => open,
         delayf_loadn     => delayf_loadn,
         delayf_move      => delayf_move,
         delayf_direction => delayf_dir
      );

   -- Delay model
   delay_model : process (clk) is
   begin

      if rising_edge(clk) then
         move_reg <= delayf_move;
         if (delayf_loadn = '0') then
            steps <= 0;
         elsif (delayf_move = '1' and move_reg = '0') then
            assert delayf_dir = '0'
               report "DELAYF direction is not 'increase'"
               severity error;
            steps <= steps + 1;
         end if;
      end if;

   end process delay_model;

   -- Sample compare model: result a few cycles after smpl_cmp_en rises, held while
   -- smpl_cmp_en is high (smpl_cmp_en is the compare reset in the design)
   smpl_cmp_model : process is
   begin

      wait until rising_edge(clk) and smpl_cmp_en = '1';

      for i in 1 to 3 loop
         wait until rising_edge(clk);
      end loop;

      smpl_cmp_done <= '1';
      if (steps >= pass_lo and steps <= pass_hi) then
         smpl_cmp_error <= '0';
      else
         smpl_cmp_error <= '1';
      end if;

      wait until rising_edge(clk) and smpl_cmp_en = '0';
      smpl_cmp_done  <= '0';
      smpl_cmp_error <= '0';

   end process smpl_cmp_model;

   stim : process is

      variable v_fail : natural := 0;

      procedure tick (n : natural) is
      begin

         for i in 1 to n loop
            wait until rising_edge(clk);
         end loop;

      end procedure;

      procedure check (cond : boolean; msg : string) is
      begin

         if (not cond) then
            report "FAIL: " & msg
               severity error;
            v_fail := v_fail + 1;
         end if;

      end procedure;

      -- One automatic search. exp_err: search fails. exp_min / exp_max: expected
      -- window readback, exp_steps: expected final delay.
      procedure search (lo, hi : integer; exp_err : std_logic;
                        exp_min, exp_max, exp_steps : natural; name : string) is
      begin

         pass_lo  <= lo;
         pass_hi  <= hi;
         tick(2);
         delay_en <= '1';
         tick(2);
         check(delay_done = '0', name & ": done not cleared at the start");
         wait until rising_edge(clk) and delay_done = '1' for 2 ms;
         check(delay_done = '1', name & ": no done");
         check(delay_error = exp_err, name & ": error = " & std_logic'image(delay_error));
         check(to_integer(unsigned(win_min)) = exp_min,
               name & ": win_min = " & integer'image(to_integer(unsigned(win_min))) &
               ", expected " & integer'image(exp_min));
         check(to_integer(unsigned(win_max)) = exp_max,
               name & ": win_max = " & integer'image(to_integer(unsigned(win_max))) &
               ", expected " & integer'image(exp_max));
         if (exp_err = '0') then
            check(steps = exp_steps,
                  name & ": final delay = " & integer'image(steps) &
                  ", expected " & integer'image(exp_steps));
         end if;
         delay_en <= '0';
         tick(20);
         check(delay_done = '1', name & ": done not held after the release");

      end procedure;

   begin

      reset_n <= '0';
      tick(4);
      reset_n <= '1';
      tick(4);
      check(unsigned(win_min) = 0 and unsigned(win_max) = 0, "window not 0 after reset");

      -- 1: original stimulus: fail 0, 1, pass 2 (min, checked twice), fail 3 (max = 3),
      --    centre 2 + (3 - 2) / 2 = 2
      search(2, 2, '0', 2, 2, 2, "window 2..2");
      -- 2: window inside the range: centre 10 + (31 - 10) / 2 = 20
      search(10, 30, '0', 10, 30, 20, "window 10..30");
      -- 3: window from the first step
      search(0, 5, '0', 0, 5, 3, "window 0..5");
      -- 4: window up to the end of the range (128 steps): last passing step 128,
      --    max_delay = 128, centre 100 + (128 - 100) / 2 = 114
      search(100, 200, '0', 100, 128, 114, "window 100..end");
      -- 5: the range ends on a failing step right after the window: max_delay is 128 as in
      --    4, but the last passing step is 127
      search(110, 127, '0', 110, 127, 119, "window 110..127");
      -- 6: never passes: error, window readback held from 5
      search(1, 0, '1', 110, 127, 0, "no window");

      if (v_fail = 0) then
         report "delay_ctrl_tb: all checks passed";
      else
         report "delay_ctrl_tb: " & integer'image(v_fail) & " checks failed"
            severity failure;
      end if;
      sim_done <= true;
      wait;

   end process stim;

end architecture tb_behave;
