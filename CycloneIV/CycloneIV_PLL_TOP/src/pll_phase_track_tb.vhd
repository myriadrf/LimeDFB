-- ----------------------------------------------------------------------------
-- FILE:          pll_phase_track_tb.vhd
-- DESCRIPTION:   Testbench for pll_phase_track
-- DATE:          Dec 11, 2026
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- Self-checking: drives reconfigurations, manual steps, automatic searches
-- (with and without the PLL reset at the start, up and down, failed) and checks
-- the readback words. Also covers phase configurations of other counters (a
-- manual shift, a search that resets the PLL) and of all output counters, a
-- search released before its done, and a PLL reset inside a reconfiguration.
-- The C1 configuration field is taken from reconfiguration data built as in
-- pll_ctrl.vhd, with the extraction used in tx_pll_top.vhd.
-- Run: ghdl -a --std=08 pll_phase_track.vhd pll_phase_track_tb.vhd
--      ghdl -r --std=08 pll_phase_track_tb
-- ----------------------------------------------------------------------------
library ieee;
   use ieee.std_logic_1164.all;
   use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity pll_phase_track_tb is
end entity pll_phase_track_tb;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture tb_behave of pll_phase_track_tb is

   constant c_CLK_PERIOD : time := 10 ns;

   signal clk                    : std_logic := '0';
   signal reset_n                : std_logic := '0';
   signal pll_areset             : std_logic := '0';
   signal pll_configupdate       : std_logic := '0';
   signal pll_reconfig           : std_logic := '0';
   signal pllcfg_data            : std_logic_vector(143 downto 0) := (others => '0');
   signal cnt_cfg                : std_logic_vector(17 downto 0);
   signal pll_phasecounterselect : std_logic_vector(2 downto 0) := "011";
   signal pll_phaseupdown        : std_logic := '1';
   signal pll_phasestep          : std_logic := '0';
   signal ps_en                  : std_logic := '0';
   signal ps_mode                : std_logic := '0';
   signal ps_cnt                 : std_logic_vector(2 downto 0) := "011";
   signal ps_updwn               : std_logic := '1';
   signal ps_done                : std_logic := '0';
   signal ps_status              : std_logic := '0';
   signal ps_dbg                 : std_logic_vector(31 downto 0) := (others => '0');
   signal rb_status              : std_logic_vector(15 downto 0);
   signal rb_phase               : std_logic_vector(15 downto 0);
   signal rb_period              : std_logic_vector(15 downto 0);
   signal rb_win_min             : std_logic_vector(15 downto 0);
   signal rb_win_max             : std_logic_vector(15 downto 0);
   signal sim_done               : boolean := false;

   -- Reconfiguration data as built by pll_ctrl.vhd (only the C1 field is set)
   function pllcfg(c1_byp : std_logic; c1_high : natural; c1_low : natural) return std_logic_vector is
      variable rev  : std_logic_vector(143 downto 0) := (others => '0');
      variable data : std_logic_vector(143 downto 0);
   begin
      -- C1 field of pllcfg_data_rev: byp & high(7:0) & odd & low(7:0) at bits 71 downto 54
      rev(71)           := c1_byp;
      rev(70 downto 63) := std_logic_vector(to_unsigned(c1_high, 8));
      rev(62)           := '0';
      rev(61 downto 54) := std_logic_vector(to_unsigned(c1_low, 8));
      for i in 0 to 143 loop
         data(i) := rev(143 - i);
      end loop;
      return data;
   end function;

begin

   clk <= not clk after c_CLK_PERIOD / 2 when not sim_done else
          '0';

   -- C1 field extraction, as in tx_pll_top.vhd / rx_pll_top.vhd
   c1_cfg_gen : for i in 0 to 17 generate
      cnt_cfg(i) <= pllcfg_data(89 - i);
   end generate c1_cfg_gen;

   dut : entity work.pll_phase_track
      port map (
         clk                    => clk,
         reset_n                => reset_n,
         pll_areset             => pll_areset,
         pll_configupdate       => pll_configupdate,
         pll_reconfig           => pll_reconfig,
         cnt_cfg                => cnt_cfg,
         pll_phasecounterselect => pll_phasecounterselect,
         pll_phaseupdown        => pll_phaseupdown,
         pll_phasestep          => pll_phasestep,
         ps_en                  => ps_en,
         ps_mode                => ps_mode,
         ps_cnt                 => ps_cnt,
         ps_updwn               => ps_updwn,
         ps_done                => ps_done,
         ps_status              => ps_status,
         ps_dbg                 => ps_dbg,
         rb_status              => rb_status,
         rb_phase               => rb_phase,
         rb_period              => rb_period,
         rb_win_min             => rb_win_min,
         rb_win_max             => rb_win_max
      );

   stim : process is

      procedure tick (n : natural) is
      begin
         for i in 1 to n loop
            wait until rising_edge(clk);
         end loop;
      end procedure;

      procedure steps (n : natural; sel : std_logic_vector(2 downto 0); up : std_logic) is
      begin
         pll_phasecounterselect <= sel;
         pll_phaseupdown        <= up;
         for i in 1 to n loop
            pll_phasestep <= '1';
            tick(2);
            pll_phasestep <= '0';
            tick(2);
         end loop;
      end procedure;

      -- rst: PLL reset inside the reconfiguration, as pll_reconfig_module drives it
      procedure reconfig (byp : std_logic; high : natural; low : natural; rst : boolean := false) is
      begin
         pllcfg_data  <= pllcfg(byp, high, low);
         tick(2);
         pll_reconfig <= '1';
         tick(4);
         pll_configupdate <= '1';
         tick(1);
         pll_configupdate <= '0';
         if (rst) then
            pll_areset <= '1';
            tick(3);
            pll_areset <= '0';
         end if;
         tick(4);
         pll_reconfig <= '0';
         tick(2);
      end procedure;

      procedure start (mode : std_logic; up : std_logic) is
      begin
         ps_mode  <= mode;
         ps_updwn <= up;
         tick(1);
         ps_en <= '1';
         tick(2);
      end procedure;

      procedure finish (status : std_logic; dbg_min : natural; dbg_max : natural) is
      begin
         ps_dbg(29 downto 20) <= std_logic_vector(to_unsigned(dbg_min, 10));
         ps_dbg(19 downto 10) <= std_logic_vector(to_unsigned(dbg_max, 10));
         ps_dbg(9 downto 0)   <= std_logic_vector(to_unsigned((dbg_min + dbg_max) / 2, 10));
         ps_status            <= status;
         ps_done              <= '1';
         tick(20); -- longer than the window reduction
         ps_en   <= '0';
         tick(2);
         ps_done   <= '0';
         ps_status <= '0';
         tick(2);
      end procedure;

      procedure areset is
      begin
         pll_areset <= '1';
         tick(3);
         pll_areset <= '0';
         tick(2);
      end procedure;

      procedure check (name : string; cnt : natural; flags : natural; phase : natural; period : natural;
                       wmin : natural; wmax : natural) is
      begin
         assert unsigned(rb_status(15 downto 8)) = cnt
            report name & ": update count " & integer'image(to_integer(unsigned(rb_status(15 downto 8)))) &
                   " /= " & integer'image(cnt) severity failure;
         assert unsigned(rb_status(7 downto 0)) = flags
            report name & ": flags " & integer'image(to_integer(unsigned(rb_status(7 downto 0)))) &
                   " /= " & integer'image(flags) severity failure;
         assert unsigned(rb_phase) = phase
            report name & ": phase " & integer'image(to_integer(unsigned(rb_phase))) &
                   " /= " & integer'image(phase) severity failure;
         assert unsigned(rb_period) = period
            report name & ": period " & integer'image(to_integer(unsigned(rb_period))) &
                   " /= " & integer'image(period) severity failure;
         assert unsigned(rb_win_min) = wmin
            report name & ": win_min " & integer'image(to_integer(unsigned(rb_win_min))) &
                   " /= " & integer'image(wmin) severity failure;
         assert unsigned(rb_win_max) = wmax
            report name & ": win_max " & integer'image(to_integer(unsigned(rb_win_max))) &
                   " /= " & integer'image(wmax) severity failure;
         report name & ": ok";
      end procedure;

      -- flags: (0) phase valid, (1) auto, (2) failed, (4) window valid
      constant c_MAN  : natural := 1;
      constant c_AUTO : natural := 16#13#;
      constant c_FAIL : natural := 16#07#;

   begin

      tick(3);
      reset_n <= '1';
      tick(3);
      check("after reset", 0, 0, 0, 0, 0, 0);

      -- Steps before any reconfiguration: counted, but the phase is not valid
      steps(3, "011", '1');
      check("no period yet", 0, 0, 3, 0, 0, 0);

      -- C1 = 4 + 4 -> period 64
      reconfig('0', 4, 4);
      check("reconfig 64", 1, c_MAN, 0, 64, 0, 0);

      -- Manual: 70 steps up on C1 wraps to 6; C0 steps are ignored
      start('0', '1');
      steps(70, "011", '1');
      steps(5, "010", '1');
      finish('0', 0, 0);
      check("manual up", 2, c_MAN, 6, 64, 0, 0);

      -- Manual: 10 steps down -> 60
      start('0', '0');
      steps(10, "011", '0');
      finish('0', 0, 0);
      check("manual down", 3, c_MAN, 60, 64, 0, 0);

      -- All output counters: 5 up -> 65 mod 64 = 1 (no phase configuration end: count unchanged)
      steps(5, "000", '1');
      check("all counters", 3, c_MAN, 1, 64, 0, 0);

      -- Automatic search with the PLL reset at its start: sweep 40 up, final move 13 down
      start('1', '1');
      areset;
      steps(40, "011", '1');
      steps(13, "011", '0');
      finish('0', 20, 30);
      check("search", 4, c_AUTO, 27, 64, 20, 30);

      -- Manual 33 up -> 60, then a search from 60 without a reset: window wraps
      start('0', '1');
      steps(33, "011", '1');
      finish('0', 0, 0);
      check("manual to 60", 5, c_MAN, 60, 64, 0, 0);
      start('1', '1');
      steps(10, "011", '1');
      finish('0', 3, 9);
      check("search wrap", 6, c_AUTO, 6, 64, 63, 69);

      -- Downward search from 6: window 6 - 10 .. 6 - 2 -> 60 .. 68
      start('1', '0');
      steps(4, "011", '0');
      finish('0', 2, 10);
      check("search down", 7, c_AUTO, 2, 64, 60, 68);

      -- Manual shift on non-C1 (C0) after a successful search: C1 phase, window, flags and count stay intact
      start('1', '1');
      areset;
      steps(20, "011", '1');
      finish('0', 10, 18);
      check("search before non-C1", 8, c_AUTO, 20, 64, 10, 18);
      ps_cnt <= "010";
      start('0', '1');
      steps(3, "010", '1');
      finish('0', 0, 0);
      ps_cnt <= "011";
      check("non-C1 manual shift", 8, c_AUTO, 20, 64, 10, 18);

      -- Failed search: phase still tracked, window cleared
      start('1', '1');
      steps(2, "011", '1');
      finish('1', 0, 0);
      check("search failed", 9, c_FAIL, 22, 64, 0, 0);

      -- Reset outside a phase configuration: phase back to 0, search flags cleared, count incremented
      areset;
      check("areset", 10, c_MAN, 0, 64, 0, 0);

      -- Bypassed C1 -> period 8; largest division 255 + 255 -> 4080
      reconfig('1', 4, 4);
      check("bypass", 11, c_MAN, 0, 8, 0, 0);
      steps(9, "011", '1');
      check("bypass wrap", 11, c_MAN, 1, 8, 0, 0);
      reconfig('0', 255, 255);
      check("div 510", 12, c_MAN, 0, 4080, 0, 0);
      steps(1, "011", '0');
      check("div 510 down", 12, c_MAN, 4079, 4080, 0, 0);

      -- Search over more than a period: window min reduced, width kept
      reconfig('0', 2, 2);
      start('1', '1');
      areset;
      steps(50, "011", '1');
      finish('0', 40, 47);
      check("search > period", 14, c_AUTO, 18, 32, 8, 15);

      -- Manual shift of all output counters: C1 moves, tracked as a C1 configuration
      ps_cnt <= "000";
      start('0', '1');
      steps(3, "000", '1');
      finish('0', 0, 0);
      ps_cnt <= "011";
      check("all counters manual", 15, c_MAN, 21, 32, 0, 0);

      -- Search from 21: window 21 + 1 .. 21 + 5
      start('1', '1');
      steps(4, "011", '1');
      finish('0', 1, 5);
      check("search from 21", 16, c_AUTO, 25, 32, 22, 26);

      -- Search on C0 with the PLL reset at its start: C1 back at the reference
      -- phase, flags cleared by the reset, the C0 result ignored
      ps_cnt <= "010";
      start('1', '1');
      areset;
      steps(6, "010", '1');
      finish('0', 2, 4);
      ps_cnt <= "011";
      check("non-C1 search", 17, c_MAN, 0, 32, 0, 0);

      -- Search from the reference phase
      start('1', '1');
      areset;
      steps(9, "011", '1');
      finish('0', 3, 6);
      check("search from 0", 18, c_AUTO, 9, 32, 3, 6);

      -- Search released before its done (host timeout): phase kept, flags cleared
      start('1', '1');
      areset;
      steps(7, "011", '1');
      ps_en <= '0';
      tick(4);
      check("released search", 19, c_MAN, 7, 32, 0, 0);

      -- PLL reset inside a reconfiguration: counted once, with the reconfiguration
      reconfig('0', 3, 3, true);
      check("reconfig with reset", 20, c_MAN, 0, 48, 0, 0);

      report "pll_phase_track_tb: all checks passed";
      sim_done <= true;
      wait;

   end process stim;

end architecture tb_behave;
