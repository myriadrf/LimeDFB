-- ----------------------------------------------------------------------------
-- FILE:          rx_path_top_tb.vhd
-- DESCRIPTION:   Self-checking testbench for RX_PATH_TOP (sample counters)
-- DATE:          2026-12-23
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- RX_PATH_TOP (rx_path_top.vhd) contains two 64-bit counters:
--   * SMPL_NR_OUT, clocked by S_AXIS_IQSMPLS_ACLK:
--     clear on SMPL_NR_CLR, load SMPL_NR_IN on SMPL_NR_LD, +1 on SMPL_NR_INCR.
--   * bp_sample_nr_counter, clocked by CLK: clear / load as above, and on
--     every S_AXIS_IQSMPLS_TVALID and S_AXIS_IQSMPLS_TREADY:
--       12-bit samples (CFG_SMPL_WIDTH = "10"): only on TLAST, +8 when both
--       channels are enabled (CFG_CH_EN = "11"), +16 otherwise;
--       other widths: +2 when both channels are enabled, +4 otherwise.
-- Each counter is compared against a reference model in its own clock domain.
-- All inputs change at random times from a third clock, so both domains see
-- them asynchronously, as with unrelated clocks in hardware.
-- ----------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.limedfb_tb_pkg.all;

entity rx_path_top_tb is
   generic (
      g_CLK_PERIOD_PS   : positive := 8000;    -- CLK
      g_S_CLK_PERIOD_PS : positive := 8000;    -- S_AXIS_IQSMPLS_ACLK
      g_N_CYCLES        : positive := 20000;   -- stimulus changes
      g_SEED            : positive := 1
   );
end entity rx_path_top_tb;

architecture tb_behave of rx_path_top_tb is

   constant c_CLK_PERIOD   : time := g_CLK_PERIOD_PS * 1 ps;
   constant c_S_CLK_PERIOD : time := g_S_CLK_PERIOD_PS * 1 ps;
   constant c_STIM_PERIOD  : time := 6789 ps;   -- unrelated to both clocks

   signal clk          : std_logic := '0';
   signal s_clk        : std_logic := '0';
   signal stim_clk     : std_logic := '0';
   signal reset_n      : std_logic := '0';
   signal s_aresetn    : std_logic := '0';
   signal tvalid       : std_logic := '0';
   signal tready       : std_logic := '0';
   signal tlast        : std_logic := '0';
   signal ch_en        : std_logic_vector(1 downto 0) := "11";
   signal smpl_width   : std_logic_vector(1 downto 0) := "10";
   signal nr_clr       : std_logic := '0';
   signal nr_incr      : std_logic := '0';
   signal nr_ld        : std_logic := '0';
   signal nr_in        : std_logic_vector(63 downto 0) := (others => '0');
   signal bp_counter   : std_logic_vector(63 downto 0);
   signal smpl_nr_out  : std_logic_vector(63 downto 0);

   signal stim_done    : boolean := false;

   procedure rand_bit (variable s1, s2 : inout positive; p : real; signal o : out std_logic) is
      variable rnd : real;
   begin
      uniform(s1, s2, rnd);
      o <= '1' when rnd < p else '0';
   end procedure;

begin

   clk      <= not clk after c_CLK_PERIOD / 2;
   s_clk    <= not s_clk after c_S_CLK_PERIOD / 2;
   stim_clk <= not stim_clk after c_STIM_PERIOD / 2;

   dut : entity work.rx_path_top
      port map (
         CLK                    => clk,
         RESET_N                => reset_n,
         S_AXIS_IQSMPLS_ACLK    => s_clk,
         S_AXIS_IQSMPLS_ARESETN => s_aresetn,
         S_AXIS_IQSMPLS_TVALID  => tvalid,
         S_AXIS_IQSMPLS_TREADY  => tready,
         S_AXIS_IQSMPLS_TLAST   => tlast,
         CFG_CH_EN              => ch_en,
         CFG_SMPL_WIDTH         => smpl_width,
         bp_sample_nr_counter   => bp_counter,
         SMPL_NR_CLR            => nr_clr,
         SMPL_NR_INCR           => nr_incr,
         SMPL_NR_LD             => nr_ld,
         SMPL_NR_IN             => nr_in,
         SMPL_NR_OUT            => smpl_nr_out
      );

   main_proc : process is
   begin
      tb_info("rx_path_top_tb: CLK=" & integer'image(g_CLK_PERIOD_PS) & " ps"
              & " S_AXIS_IQSMPLS_ACLK=" & integer'image(g_S_CLK_PERIOD_PS) & " ps"
              & " SEED=" & integer'image(g_SEED));
      wait for 5 * (c_CLK_PERIOD + c_S_CLK_PERIOD);
      check_equal(bp_counter, (63 downto 0 => '0'), "bp_sample_nr_counter during reset");
      check_equal(smpl_nr_out, (63 downto 0 => '0'), "SMPL_NR_OUT during reset");
      wait until stim_done;
      wait for 5 * (c_CLK_PERIOD + c_S_CLK_PERIOD);
      tb_finish;
   end process main_proc;

   -- -------------------------------------------------------------------------
   -- Stimulus (own clock): random handshake, configuration, clear, load,
   -- increment and resets of both domains.
   -- -------------------------------------------------------------------------
   stim_proc : process is
      variable s1  : positive := g_SEED;
      variable s2  : positive := g_SEED + 1;
      variable rnd : real;
   begin
      wait for 5 * (c_CLK_PERIOD + c_S_CLK_PERIOD);
      reset_n   <= '1';
      s_aresetn <= '1';
      for i in 1 to g_N_CYCLES loop
         wait until rising_edge(stim_clk);
         rand_bit(s1, s2, 0.7, tvalid);
         rand_bit(s1, s2, 0.8, tready);
         rand_bit(s1, s2, 0.35, tlast);
         rand_bit(s1, s2, 0.6, nr_incr);
         rand_bit(s1, s2, 0.005, nr_clr);
         rand_bit(s1, s2, 0.01, nr_ld);
         for b in 0 to 3 loop
            uniform(s1, s2, rnd);
            nr_in(16 * b + 15 downto 16 * b) <= std_logic_vector(to_unsigned(integer(floor(rnd * 65536.0)), 16));
         end loop;
         -- Configuration changes rarely, as from a register write.
         uniform(s1, s2, rnd);
         if rnd < 0.01 then
            uniform(s1, s2, rnd);
            ch_en <= std_logic_vector(to_unsigned(integer(floor(rnd * 4.0)), 2));
            uniform(s1, s2, rnd);
            smpl_width <= std_logic_vector(to_unsigned(integer(floor(rnd * 4.0)), 2));
         end if;
         uniform(s1, s2, rnd);
         reset_n   <= '0' when rnd < 0.002 else '1';
         uniform(s1, s2, rnd);
         s_aresetn <= '0' when rnd < 0.002 else '1';
      end loop;
      reset_n   <= '1';
      s_aresetn <= '1';
      stim_done <= true;
      wait;
   end process stim_proc;

   -- -------------------------------------------------------------------------
   -- SMPL_NR_OUT reference model (S_AXIS_IQSMPLS_ACLK domain, async reset)
   -- -------------------------------------------------------------------------
   smpl_nr_check : process is
      variable cnt : unsigned(63 downto 0) := (others => '0');
   begin
      wait until rising_edge(s_clk) or s_aresetn = '0';
      if s_aresetn = '0' then
         cnt := (others => '0');
      elsif rising_edge(s_clk) then
         if nr_clr = '1' then
            cnt := (others => '0');
         elsif nr_ld = '1' then
            cnt := unsigned(nr_in);
         elsif nr_incr = '1' then
            cnt := cnt + 1;
         end if;
      end if;
      wait for 1 ps;
      check_equal(unsigned(smpl_nr_out), cnt, "SMPL_NR_OUT");
   end process smpl_nr_check;

   -- -------------------------------------------------------------------------
   -- bp_sample_nr_counter reference model (CLK domain, async reset)
   -- -------------------------------------------------------------------------
   bp_check : process is
      variable cnt : unsigned(63 downto 0) := (others => '0');
      variable seen_12b, seen_16b : boolean := false;
   begin
      wait until rising_edge(clk) or reset_n = '0' or stim_done;
      if stim_done then
         check(seen_12b and seen_16b, "both 12-bit and 16-bit increments exercised");
         wait;
      end if;
      if reset_n = '0' then
         cnt := (others => '0');
      elsif rising_edge(clk) then
         if nr_clr = '1' then
            cnt := (others => '0');
         elsif nr_ld = '1' then
            cnt := unsigned(nr_in);
         elsif tvalid = '1' and tready = '1' then
            if smpl_width = "10" then
               if tlast = '1' then
                  cnt := cnt + 8 when ch_en = "11" else cnt + 16;
                  seen_12b := true;
               end if;
            else
               cnt := cnt + 2 when ch_en = "11" else cnt + 4;
               seen_16b := true;
            end if;
         end if;
      end if;
      wait for 1 ps;
      check_equal(unsigned(bp_counter), cnt, "bp_sample_nr_counter");
   end process bp_check;

end architecture tb_behave;
