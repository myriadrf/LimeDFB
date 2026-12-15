-- ----------------------------------------------------------------------------
-- FILE:          pll_phase_track.vhd
-- DESCRIPTION:   Phase readback of one PLL output counter
-- DATE:          Dec 11, 2026
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- The Cyclone IV PLL shifts an output counter's phase in relative steps of 1/8
-- VCO period and does not report the resulting phase. This module counts the
-- PHASESTEP pulses sent to the tracked counter (PHASECOUNTERSELECT = g_CNT_SEL,
-- or "000" = all output counters) and keeps its phase in steps from the
-- reference phase: the phase after a PLL reset or reconfiguration.
-- The phase wraps at the counter period, 8 x counter division, taken from the
-- reconfiguration data when a reconfiguration starts.
--
-- Readback words, 16 bits each:
--   rb_status  : (0)    phase valid: the period is known (a reconfiguration has
--                       been seen)
--                (1)    the current phase was set by an automatic search
--                (3:2)  result of that phase configuration: 0 = success,
--                       1 = automatic search failed
--                (4)    window valid: rb_win_min/rb_win_max hold the window
--                       found by that search
--                (15:8) update count, incremented on every event below
--   rb_phase   : current counter phase in steps, 0 .. period - 1
--   rb_period  : steps per counter period (8 x division), 0 = unknown
--   rb_win_min : first passing step of the search window, 0 .. period - 1
--   rb_win_max : last passing step, rb_win_min + window width (exceeds
--                period - 1 when the window wraps through phase 0)
-- Events that update the flags (1) to (4) and the update count:
--   - ps_done of a phase configuration of the tracked counter or of all output
--     counters (ps_cnt): flags from its mode and result. Phase configurations
--     of other counters leave the flags as they are.
--   - Flags cleared: reconfiguration start; PLL reset outside a phase
--     configuration of the tracked counter; such a configuration released
--     (ps_en low) before its ps_done, as after a host timeout.
-- The window comes from the pll_ps_fsm result (ps_dbg: window min/max in steps
-- from the search start) and the phase at the search start.
-- ----------------------------------------------------------------------------
library ieee;
   use ieee.std_logic_1164.all;
   use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity pll_phase_track is
   generic (
      g_CNT_SEL : std_logic_vector(2 downto 0) := "011" -- tracked counter, "011" = C1
   );
   port (
      clk                    : in    std_logic;                     -- PLL scanclk (pll_ps clock)
      reset_n                : in    std_logic;
      -- PLL reset and reconfiguration
      pll_areset             : in    std_logic;                     -- PLL areset
      pll_configupdate       : in    std_logic;                     -- PLL configupdate
      pll_reconfig           : in    std_logic;                     -- reconfiguration start, rising edge
      cnt_cfg                : in    std_logic_vector(17 downto 0); -- (17) bypass, (16:9) high, (8) odd, (7:0) low
      -- Dynamic phase shift, as driven to the PLL
      pll_phasecounterselect : in    std_logic_vector(2 downto 0);
      pll_phaseupdown        : in    std_logic;                     -- 1 - up, 0 - down
      pll_phasestep          : in    std_logic;                     -- one pulse per step
      -- Phase configuration (pll_ps_top)
      ps_en                  : in    std_logic;                     -- rising edge starts a phase configuration
      ps_mode                : in    std_logic;                     -- 0 - manual, 1 - automatic search
      ps_cnt                 : in    std_logic_vector(2 downto 0);  -- target counter ("000" = all, "011" = C1)
      ps_updwn               : in    std_logic;                     -- search direction, 1 - up
      ps_done                : in    std_logic;                     -- rising edge ends a phase configuration
      ps_status              : in    std_logic;                     -- automatic search: 1 - failed
      ps_dbg                 : in    std_logic_vector(31 downto 0); -- pll_ps_fsm search result
      -- Readback
      rb_status              : out   std_logic_vector(15 downto 0);
      rb_phase               : out   std_logic_vector(15 downto 0);
      rb_period              : out   std_logic_vector(15 downto 0);
      rb_win_min             : out   std_logic_vector(15 downto 0);
      rb_win_max             : out   std_logic_vector(15 downto 0)
   );
end entity pll_phase_track;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of pll_phase_track is

   signal phase        : unsigned(11 downto 0);
   signal period       : unsigned(11 downto 0);
   signal step_reg     : std_logic;
   signal reconfig_reg : std_logic;
   signal en_reg       : std_logic;
   signal done_reg     : std_logic;
   signal areset_reg   : std_logic;
   signal cfg_active   : std_logic; -- phase configuration of the tracked counter in progress

   signal auto_mode    : std_logic;
   signal search_up    : std_logic;
   signal start_phase  : unsigned(11 downto 0);

   signal win_busy     : std_logic;
   signal win_acc      : signed(13 downto 0);
   signal win_width    : unsigned(9 downto 0);
   signal win_min      : unsigned(11 downto 0);
   signal win_max      : unsigned(12 downto 0);

   signal flag_auto    : std_logic;
   signal flag_failed  : std_logic;
   signal flag_window  : std_logic;
   signal update_cnt   : unsigned(7 downto 0);
   signal phase_valid  : std_logic;

begin

   process (clk, reset_n)

      variable v_div      : unsigned(8 downto 0);
      variable v_step     : boolean;
      variable v_dbg_min  : unsigned(9 downto 0);
      variable v_dbg_max  : unsigned(9 downto 0);

   begin

      if (reset_n = '0') then
         phase        <= (others => '0');
         period       <= (others => '0');
         step_reg     <= '0';
         reconfig_reg <= '0';
         en_reg       <= '0';
         done_reg     <= '0';
         areset_reg   <= '0';
         cfg_active   <= '0';
         auto_mode    <= '0';
         search_up    <= '1';
         start_phase  <= (others => '0');
         win_busy     <= '0';
         win_acc      <= (others => '0');
         win_width    <= (others => '0');
         win_min      <= (others => '0');
         win_max      <= (others => '0');
         flag_auto    <= '0';
         flag_failed  <= '0';
         flag_window  <= '0';
         update_cnt   <= (others => '0');
      elsif rising_edge(clk) then
         step_reg     <= pll_phasestep;
         reconfig_reg <= pll_reconfig;
         en_reg       <= ps_en;
         done_reg     <= ps_done;
         areset_reg   <= pll_areset;

         -- Tracked counter phase: one step per PHASESTEP pulse, wraps at the period
         v_step := pll_phasestep = '1' and step_reg = '0' and
                   (pll_phasecounterselect = g_CNT_SEL or pll_phasecounterselect = "000");

         if (v_step) then
            if (pll_phaseupdown = '1') then
               if (period /= 0 and phase = period - 1) then
                  phase <= (others => '0');
               else
                  phase <= phase + 1;
               end if;
            else
               if (phase = 0 and period /= 0) then
                  phase <= period - 1;
               else
                  phase <= phase - 1;
               end if;
            end if;
         end if;

         -- Reconfiguration start: new period, phase configuration flags cleared
         if (pll_reconfig = '1' and reconfig_reg = '0') then
            if (cnt_cfg(17) = '1') then
               v_div := to_unsigned(1, v_div'length);
            else
               v_div := resize(unsigned(cnt_cfg(16 downto 9)), v_div'length) +
                        resize(unsigned(cnt_cfg(7 downto 0)), v_div'length);
            end if;
            period      <= resize(v_div & "000", period'length);
            phase       <= (others => '0');
            cfg_active  <= '0';
            win_busy    <= '0';
            flag_auto   <= '0';
            flag_failed <= '0';
            flag_window <= '0';
            update_cnt  <= update_cnt + 1;
         end if;

         -- Phase configuration start. Only configurations of the tracked counter,
         -- or of all output counters, move its phase and set the flags.
         if (ps_en = '1' and en_reg = '0') then
            if (ps_cnt = g_CNT_SEL or ps_cnt = "000") then
               cfg_active <= '1';
            end if;
            auto_mode   <= ps_mode;
            search_up   <= ps_updwn;
            start_phase <= phase;
         end if;

         -- PLL reset or configuration update: back at the reference phase. The
         -- automatic search resets the PLL at its start, so it starts from 0 too.
         -- A reset outside a phase configuration of the tracked counter, and
         -- outside a reconfiguration, also clears the flags.
         if (pll_areset = '1' or pll_configupdate = '1') then
            phase       <= (others => '0');
            start_phase <= (others => '0');
            if (pll_areset = '1' and areset_reg = '0' and cfg_active = '0' and pll_reconfig = '0') then
               win_busy    <= '0';
               flag_auto   <= '0';
               flag_failed <= '0';
               flag_window <= '0';
               update_cnt  <= update_cnt + 1;
            end if;
         end if;

         -- Phase configuration end: ps_done, or ps_en released before it (the
         -- counter may have moved, so the flags no longer describe its phase)
         if (cfg_active = '1') then
            if (ps_done = '1' and done_reg = '0') then
               cfg_active <= '0';
               if (auto_mode = '1' and ps_status = '0') then
                  -- Window in steps from the search start, reduced to one period below
                  v_dbg_min := unsigned(ps_dbg(29 downto 20));
                  v_dbg_max := unsigned(ps_dbg(19 downto 10));
                  win_width <= v_dbg_max - v_dbg_min;
                  if (search_up = '1') then
                     win_acc <= signed(resize(start_phase, win_acc'length)) +
                                signed(resize(v_dbg_min, win_acc'length));
                  else
                     win_acc <= signed(resize(start_phase, win_acc'length)) -
                                signed(resize(v_dbg_max, win_acc'length));
                  end if;
                  win_busy <= '1';
               else
                  flag_auto   <= auto_mode;
                  flag_failed <= auto_mode;
                  flag_window <= '0';
                  update_cnt  <= update_cnt + 1;
               end if;
            elsif (ps_en = '0') then
               cfg_active  <= '0';
               win_busy    <= '0';
               flag_auto   <= '0';
               flag_failed <= '0';
               flag_window <= '0';
               update_cnt  <= update_cnt + 1;
            end if;
         end if;

         -- Window reduction to 0 .. period - 1, one add or subtract per cycle
         if (win_busy = '1') then
            if (period = 0) then
               win_busy    <= '0';
               flag_auto   <= '1';
               flag_failed <= '0';
               flag_window <= '0';
               update_cnt  <= update_cnt + 1;
            elsif (win_acc < 0) then
               win_acc <= win_acc + signed(resize(period, win_acc'length));
            elsif (win_acc >= signed(resize(period, win_acc'length))) then
               win_acc <= win_acc - signed(resize(period, win_acc'length));
            else
               win_busy    <= '0';
               win_min     <= unsigned(win_acc(11 downto 0));
               win_max     <= resize(unsigned(win_acc(11 downto 0)), win_max'length) +
                              resize(win_width, win_max'length);
               flag_auto   <= '1';
               flag_failed <= '0';
               flag_window <= '1';
               update_cnt  <= update_cnt + 1;
            end if;
         end if;
      end if;

   end process;

   phase_valid <= '1' when period /= 0 else
                  '0';

   rb_status  <= std_logic_vector(update_cnt) & "000" & flag_window & '0' & flag_failed &
                 flag_auto & phase_valid;
   rb_phase   <= std_logic_vector(resize(phase, rb_phase'length));
   rb_period  <= std_logic_vector(resize(period, rb_period'length));
   rb_win_min <= std_logic_vector(resize(win_min, rb_win_min'length)) when flag_window = '1' else
                 (others => '0');
   rb_win_max <= std_logic_vector(resize(win_max, rb_win_max'length)) when flag_window = '1' else
                 (others => '0');

end architecture arch;
