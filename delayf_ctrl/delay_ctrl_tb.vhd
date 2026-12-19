-- ----------------------------------------------------------------------------
-- FILE:          delay_ctrl_tb.vhd
-- DESCRIPTION:   Testbench for delay_ctrl_top (automatic delay search)
-- DATE:          Feb 13, 2014
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
--    Dec 16, 2026: self-checking, sample compare model, window readback checks
--    Dec 17, 2026: search from tap 0 over taps 0 to 127, DELAYF model with
--                  default tap and direction
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- Self-checking. A DELAYF model tracks the tap (LOADN loads the default tap,
-- each MOVE moves one tap in the DIRECTION; a move past tap 0 or 127 is an
-- error) and a sample compare model passes when the tap is inside one of the
-- windows of the scenario. Each scenario runs one automatic search and checks
-- done / error, the final tap (middle of the first passing window: first +
-- (last - first) / 2), the win_min / win_max readback and the number of sample
-- compares (one per tap up to the end of the window, one more at the first
-- passing tap, compared again before the sweep goes on, and one at the middle).
-- A "flaky" tap passes its first compare and fails later ones, which makes the
-- compare at the middle of the window fail.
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
   constant c_MAX_TAP    : integer := 127;

   signal clk            : std_logic := '0';
   signal reset_n        : std_logic := '0';
   signal delay_en       : std_logic := '0';
   signal delay_def      : std_logic_vector(7 downto 0) := std_logic_vector(to_unsigned(40, 8));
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

   -- DELAYF model: current tap
   signal tap            : integer := 40;
   signal move_reg       : std_logic := '0';
   signal move_err       : integer := 0;
   -- Passing windows of the current scenario, in taps (lo > hi: never passes)
   signal pass_lo        : integer := 0;
   signal pass_hi        : integer := -1;
   signal pass_lo2       : integer := 0;
   signal pass_hi2       : integer := -1;
   -- Tap that passes its first compare and fails later ones (-1: none)
   signal flaky_tap      : integer := -1;
   -- Sample compares in the current scenario
   signal n_cmp          : integer := 0;
   signal cmp_clr        : boolean := false;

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
         delay_def        => delay_def,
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

   -- DELAYF: LOADN loads the default tap, a MOVE rising edge moves one tap
   delay_model : process (clk) is
   begin
      if rising_edge(clk) then
         move_reg <= delayf_move;
         if (delayf_loadn = '0') then
            tap <= to_integer(unsigned(delay_def));
         elsif (delayf_move = '1' and move_reg = '0') then
            if (delayf_dir = '1') then
               if (tap = 0) then
                  report "FAIL: DELAYF moved down at tap 0"
                     severity error;
                  move_err <= move_err + 1;
               else
                  tap <= tap - 1;
               end if;
            else
               if (tap = c_MAX_TAP) then
                  report "FAIL: DELAYF moved up at tap 127"
                     severity error;
                  move_err <= move_err + 1;
               else
                  tap <= tap + 1;
               end if;
            end if;
         end if;
      end if;
   end process delay_model;

   smpl_cmp_model : process is
      variable v_flaky_seen : boolean := false;
      variable v_pass       : boolean;
   begin
      wait until rising_edge(clk) and (smpl_cmp_en = '1' or cmp_clr);
      if (cmp_clr) then
         n_cmp        <= 0;
         v_flaky_seen := false;
         wait until rising_edge(clk) and not cmp_clr;
      else
         n_cmp <= n_cmp + 1;
         for i in 1 to 3 loop
            wait until rising_edge(clk);
         end loop;
         v_pass := (tap >= pass_lo and tap <= pass_hi) or (tap >= pass_lo2 and tap <= pass_hi2);
         if (tap = flaky_tap) then
            v_pass       := v_pass and not v_flaky_seen;
            v_flaky_seen := true;
         end if;
         smpl_cmp_done <= '1';
         if (v_pass) then
            smpl_cmp_error <= '0';
         else
            smpl_cmp_error <= '1';
         end if;
         wait until rising_edge(clk) and smpl_cmp_en = '0';
         smpl_cmp_done  <= '0';
         smpl_cmp_error <= '0';
      end if;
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

      -- One automatic search. exp_cmp < 0: compare count not checked.
      procedure search (def, lo, hi, lo2, hi2, flaky : integer; exp_err : std_logic;
                        exp_min, exp_max, exp_tap, exp_cmp : integer; name : string) is
      begin
         delay_def <= std_logic_vector(to_unsigned(def, 8));
         pass_lo   <= lo;
         pass_hi   <= hi;
         pass_lo2  <= lo2;
         pass_hi2  <= hi2;
         flaky_tap <= flaky;
         cmp_clr   <= true;
         tick(2);
         cmp_clr   <= false;
         tick(2);
         delay_en  <= '1';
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
         if (exp_tap >= 0) then
            check(tap = exp_tap,
                  name & ": final tap = " & integer'image(tap) &
                  ", expected " & integer'image(exp_tap));
         end if;
         if (exp_cmp >= 0) then
            check(n_cmp = exp_cmp,
                  name & ": sample compares = " & integer'image(n_cmp) &
                  ", expected " & integer'image(exp_cmp));
         end if;
         delay_en <= '0';
         tick(20);
         check(delay_done = '1', name & ": done not held after the release");
         check(move_err = 0, name & ": DELAYF moved past the end of its range");
      end procedure;

   begin

      reset_n <= '0';
      tick(4);
      reset_n <= '1';
      tick(4);
      check(unsigned(win_min) = 0 and unsigned(win_max) = 0, "window not 0 after reset");
      check(tap = 40, "tap not the default after reset");

      --     def  window     window 2  flaky err  min  max  tap  compares
      -- FCLK1 default tap 40
      search(40,   0, 127,   0,  -1,   -1, '0',   0, 127,  63, 130, "def 40, all taps pass");
      search(40,   2,   2,   0,  -1,   -1, '0',   2,   2,   2,   6, "def 40, window 2..2");
      search(40,  10,  30,   0,  -1,   -1, '0',  10,  30,  20,  34, "def 40, window 10..30");
      search(40,   0,   5,   0,  -1,   -1, '0',   0,   5,   2,   9, "def 40, window 0..5");
      search(40, 100, 200,   0,  -1,   -1, '0', 100, 127, 113, 130, "def 40, window 100..end");
      search(40, 110, 127,   0,  -1,   -1, '0', 110, 127, 118, 130, "def 40, window 110..127");
      search(40,  40,  40,   0,  -1,   -1, '0',  40,  40,  40,  44, "def 40, middle at the default tap");
      search(40,  10,  20,  50,  90,   -1, '0',  10,  20,  15,  24, "def 40, first of two windows");
      search(40, 127, 127,   0,  -1,   -1, '0', 127, 127, 127, 130, "def 40, window 127..127");
      search(40,  10,  30,   0,  -1,   20, '1', 127, 127,  -1,  34, "def 40, middle fails, window held");
      search(40,   1,   0,   0,  -1,   -1, '1', 127, 127,  -1, 128, "def 40, no window, window held");
      -- RX data input default tap 1
      search( 1,   0, 127,   0,  -1,   -1, '0',   0, 127,  63, 130, "def 1, all taps pass");
      search( 1,   5,  60,   0,  -1,   -1, '0',   5,  60,  32,  64, "def 1, window 5..60");
      search( 1,   0,   2,   0,  -1,   -1, '0',   0,   2,   1,   6, "def 1, middle at the default tap");
      -- Default tap 0 (the move to tap 0 is a reload)
      search( 0,   0, 127,   0,  -1,   -1, '0',   0, 127,  63, 130, "def 0, all taps pass");
      search( 0,   0,   0,   0,  -1,   -1, '0',   0,   0,   0,   4, "def 0, window 0..0");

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
