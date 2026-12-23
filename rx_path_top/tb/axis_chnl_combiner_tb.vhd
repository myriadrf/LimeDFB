-- ----------------------------------------------------------------------------
-- FILE:          axis_chnl_combiner_tb.vhd
-- DESCRIPTION:   Self-checking testbench for axis_chnl_combiner
-- DATE:          2026-12-23
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- The DUT takes 4 x 32-bit lanes per input beat, keeps the lanes selected by
-- s_axis_tuser (channel enable mask) and outputs them packed, 4 per beat.
-- Reference model: a FIFO of enabled 32-bit samples. Every output beat must
-- hold the next 4 samples of that FIFO, in order.
--
-- Generics:
--   g_FIXED_MASK    -1 = random mask per beat, 0..15 = constant mask
--   g_GAPS          random s_axis_tvalid gaps (8 %)
--   g_BACKPRESSURE  random m_axis_tready low (51 %)
--   g_MID_RESET     pulse aresetn in the middle of traffic
-- With a fixed mask, no gaps and no back-pressure the DUT must accept one
-- input beat every clock (full throughput).
-- ----------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.limedfb_tb_pkg.all;

entity axis_chnl_combiner_tb is
   generic (
      g_FIXED_MASK   : integer range -1 to 15 := -1;
      g_GAPS         : boolean  := true;
      g_BACKPRESSURE : boolean  := true;
      g_MID_RESET    : boolean  := false;
      g_TEST_CYCLES  : positive := 20000;
      g_SEED         : positive := 294
   );
end entity axis_chnl_combiner_tb;

architecture tb_behave of axis_chnl_combiner_tb is

   constant c_CLK_PERIOD   : time     := 8 ns;
   constant c_DRAIN_CYCLES : positive := 50;
   constant c_CAPACITY     : positive := 16;   -- 32-bit samples held by the DUT
   constant c_RESET_CYCLE  : positive := g_TEST_CYCLES / 2;
   constant c_RESET_LEN    : positive := 3;

   signal clk            : std_logic := '0';
   signal reset_n        : std_logic := '0';
   signal s_axis_tdata   : std_logic_vector(127 downto 0) := (others => '0');
   signal s_axis_tuser   : std_logic_vector(3 downto 0)   := (others => '0');
   signal s_axis_tvalid  : std_logic := '0';
   signal s_axis_tready  : std_logic;
   signal m_axis_tdata   : std_logic_vector(127 downto 0);
   signal m_axis_tkeep   : std_logic_vector(15 downto 0);
   signal m_axis_tvalid  : std_logic;
   signal m_axis_tready  : std_logic := '0';

   signal cycle          : natural := 0;   -- clock cycles since first reset release
   signal stim_done      : boolean := false;
   signal check_done     : boolean := false;

begin

   clk <= not clk after c_CLK_PERIOD / 2;

   dut : entity work.axis_chnl_combiner
      port map (
         aclk                => clk,
         aresetn             => reset_n,
         s_axis_tdata        => s_axis_tdata,
         s_axis_tkeep        => x"FFFF",
         s_axis_tuser        => s_axis_tuser,
         s_axis_tlast        => '0',
         s_axis_tvalid       => s_axis_tvalid,
         s_axis_tready       => s_axis_tready,
         m_axis_tdata        => m_axis_tdata,
         m_axis_tkeep        => m_axis_tkeep,
         m_axis_tlast        => open,
         m_axis_tvalid       => m_axis_tvalid,
         m_axis_tready       => m_axis_tready,
         debug_write_pointer => open,
         debug_read_pointer  => open,
         debug_wrusedw       => open,
         debug_pipeline_en   => open
      );

   -- -------------------------------------------------------------------------
   -- Main: reset, optional mid-traffic reset, finish
   -- -------------------------------------------------------------------------
   main_proc : process is
   begin
      tb_info("axis_chnl_combiner_tb: mask=" & integer'image(g_FIXED_MASK)
              & " gaps=" & boolean'image(g_GAPS)
              & " backpressure=" & boolean'image(g_BACKPRESSURE)
              & " mid_reset=" & boolean'image(g_MID_RESET)
              & " seed=" & integer'image(g_SEED));

      reset_n <= '0';
      wait_clk(clk, 3);
      check_equal(m_axis_tvalid, '0', "m_axis_tvalid during reset");
      check_equal(s_axis_tready, '0', "s_axis_tready during reset");
      reset_n <= '1';

      if g_MID_RESET then
         wait until rising_edge(clk) and cycle = c_RESET_CYCLE;
         reset_n <= '0';
         wait_clk(clk, 1);
         for i in 1 to c_RESET_LEN loop
            wait for 1 ns;
            check_equal(m_axis_tvalid, '0', "m_axis_tvalid during mid-traffic reset");
            check_equal(s_axis_tready, '0', "s_axis_tready during mid-traffic reset");
            wait_clk(clk, 1);
         end loop;
         reset_n <= '1';
      end if;

      wait until check_done;
      tb_finish;
   end process main_proc;

   cycle_proc : process (clk) is
   begin
      if rising_edge(clk) and (reset_n = '1' or cycle > 0) then
         cycle <= cycle + 1;
      end if;
   end process cycle_proc;

   -- -------------------------------------------------------------------------
   -- Stimulus: one random stream drives gaps, masks and stalls, so a seed
   -- reproduces the whole run. Every input lane carries a unique sequence
   -- number, so a lost, duplicated or reordered sample is always detected.
   -- -------------------------------------------------------------------------
   stim_proc : process is
      variable seed1       : positive := g_SEED;
      variable seed2       : positive := g_SEED + 1;
      variable rnd         : real;
      variable next_sample : natural  := 1;
   begin
      wait until reset_n = '1';
      for i in 1 to g_TEST_CYCLES loop
         wait until rising_edge(clk);
         -- AXI-Stream: hold data and mask while the beat is not accepted.
         if s_axis_tvalid = '0' or s_axis_tready = '1' then
            uniform(seed1, seed2, rnd);
            if g_GAPS and rnd < 0.08 then
               s_axis_tvalid <= '0';
            else
               s_axis_tvalid <= '1';
               uniform(seed1, seed2, rnd);
               if g_FIXED_MASK = -1 then
                  s_axis_tuser <= std_logic_vector(to_unsigned(integer(floor(rnd * 16.0)), 4));
               else
                  s_axis_tuser <= std_logic_vector(to_unsigned(g_FIXED_MASK, 4));
               end if;
               for lane in 0 to 3 loop
                  s_axis_tdata(32 * lane + 31 downto 32 * lane) <=
                     std_logic_vector(to_unsigned(next_sample, 32));
                  next_sample := next_sample + 1;
               end loop;
            end if;
         end if;

         uniform(seed1, seed2, rnd);
         if g_BACKPRESSURE and rnd >= 0.49 then
            m_axis_tready <= '0';
         else
            m_axis_tready <= '1';
         end if;
      end loop;

      -- Let the last pending input beat be accepted, then drain the output.
      m_axis_tready <= '1';
      wait until rising_edge(clk) and (s_axis_tvalid = '0' or s_axis_tready = '1');
      s_axis_tvalid <= '0';
      stim_done <= true;
      wait;
   end process stim_proc;

   -- -------------------------------------------------------------------------
   -- Scoreboard
   -- -------------------------------------------------------------------------
   check_proc : process is
      type t_FIFO is array (0 to c_CAPACITY - 1) of std_logic_vector(31 downto 0);
      variable fifo          : t_FIFO;
      variable written       : natural := 0;
      variable consumed      : natural := 0;
      variable accepted      : natural := 0;
      variable out_beats     : natural := 0;
      variable seen_masks    : std_logic_vector(15 downto 0) := (others => '0');
      variable stalled       : boolean := false;
      variable previous_data : std_logic_vector(127 downto 0);
   begin
      wait until reset_n = '1';
      loop
         wait until rising_edge(clk);
         exit when stim_done and cycle > g_TEST_CYCLES + c_DRAIN_CYCLES;

         if reset_n = '0' then
            -- Data held by the DUT is discarded by reset.
            consumed := written;
            stalled  := false;
            next;
         end if;

         -- AXI-Stream rule: a stalled output beat must not change.
         if stalled then
            check_equal(m_axis_tvalid, '1', "m_axis_tvalid dropped during stall");
            check_equal(m_axis_tdata, previous_data, "m_axis_tdata changed during stall");
         end if;
         stalled       := m_axis_tvalid = '1' and m_axis_tready = '0';
         previous_data := m_axis_tdata;

         -- Output beat: compare 4 lanes with the reference FIFO.
         if m_axis_tvalid = '1' then
            check(written - consumed >= 4,
                  "m_axis_tvalid with fewer than 4 samples available (underflow)");
            check_equal(m_axis_tkeep, x"FFFF", "m_axis_tkeep");
            for lane in 0 to 3 loop
               check_equal(m_axis_tdata(32 * lane + 31 downto 32 * lane),
                           fifo((consumed + lane) mod c_CAPACITY),
                           "output sample " & integer'image(consumed + lane));
            end loop;
            if m_axis_tready = '1' then
               consumed  := consumed + 4;
               out_beats := out_beats + 1;
            end if;
         end if;

         -- Input beat: push enabled lanes into the reference FIFO.
         if s_axis_tvalid = '1' and s_axis_tready = '1' then
            accepted := accepted + 1;
            seen_masks(to_integer(unsigned(s_axis_tuser))) := '1';
            for lane in 0 to 3 loop
               if s_axis_tuser(lane) = '1' then
                  check(written - consumed < c_CAPACITY,
                        "more than " & integer'image(c_CAPACITY) & " samples outstanding (overflow)");
                  fifo(written mod c_CAPACITY) := s_axis_tdata(32 * lane + 31 downto 32 * lane);
                  written := written + 1;
               end if;
            end loop;
         end if;
      end loop;

      -- End of test: everything that fills a whole output beat was received.
      check(written - consumed < 4,
            "pending samples at end of test: " & integer'image(written - consumed));
      check(out_beats > 0 or g_FIXED_MASK = 0, "no output beats received");
      if g_FIXED_MASK = -1 then
         check_equal(seen_masks, x"FFFF", "all 16 channel masks exercised");
      elsif not g_GAPS and not g_BACKPRESSURE and not g_MID_RESET then
         check_equal(accepted, g_TEST_CYCLES, "input beats accepted at full throughput");
      end if;
      tb_info("accepted beats " & integer'image(accepted)
              & ", output beats " & integer'image(out_beats)
              & ", partial samples " & integer'image(written - consumed));
      check_done <= true;
      wait;
   end process check_proc;

end architecture tb_behave;
