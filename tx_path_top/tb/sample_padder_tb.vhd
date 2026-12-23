-- ----------------------------------------------------------------------------
-- FILE:          sample_padder_tb.vhd
-- DESCRIPTION:   Self-checking testbench for sample_padder
-- DATE:          2026-12-23
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- Padding (BYPASS = '0'): the input is a continuous stream of 12-bit samples,
-- packed little endian into 128-bit words (sample n = stream bits
-- 12n+11 .. 12n). Three input words (32 samples) give four output words;
-- output word m holds samples 8m .. 8m+7 as 16-bit lanes, each shifted left
-- by 4 bits (sample & "0000"). M_AXIS_TLAST is always '0'.
-- Bypass (BYPASS = '1'): data, valid, ready and last pass through unchanged.
--
-- The checker records every accepted input word and compares every output
-- word against the reference model. Random data, random input gaps, random
-- output back-pressure and random resets (RESET_N clears all buffered data:
-- the model restarts with the next accepted input word).
-- ----------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.limedfb_tb_pkg.all;

entity sample_padder_tb is
   generic (
      g_BYPASS    : boolean := false;
      g_IN_PCT    : natural range 1 to 100 := 100;  -- chance of a new input word per cycle
      g_READY_PCT : natural range 1 to 100 := 100;  -- chance of M_AXIS_TREADY = '1' per cycle
      g_MID_RESET : boolean := false;               -- random RESET_N pulses
      g_N_WORDS   : positive := 3000;               -- input words
      g_SEED      : positive := 1
   );
end entity sample_padder_tb;

architecture tb_behave of sample_padder_tb is

   constant c_CLK_PERIOD : time := 8 ns;
   constant c_FULL_RATE  : boolean := g_IN_PCT = 100 and g_READY_PCT = 100 and not g_MID_RESET;

   type t_ring is array (0 to 15) of std_logic_vector(127 downto 0);

   signal clk           : std_logic := '0';
   signal reset_n       : std_logic := '0';
   signal s_axis_tvalid : std_logic := '0';
   signal s_axis_tdata  : std_logic_vector(127 downto 0) := (others => '0');
   signal s_axis_tready : std_logic;
   signal s_axis_tlast  : std_logic := '0';
   signal m_axis_tdata  : std_logic_vector(127 downto 0);
   signal m_axis_tvalid : std_logic;
   signal m_axis_tready : std_logic := '0';
   signal m_axis_tlast  : std_logic;
   signal bypass        : std_logic := '0';

   signal stim_done     : boolean := false;
   signal check_done    : boolean := false;

   -- Random vector built from 16-bit chunks.
   procedure random_slv (variable s1, s2 : inout positive; result : out std_logic_vector) is
      variable rnd : real;
      variable v   : std_logic_vector(result'length - 1 downto 0);
   begin
      for i in 0 to result'length / 16 - 1 loop
         uniform(s1, s2, rnd);
         v(16 * i + 15 downto 16 * i) := std_logic_vector(to_unsigned(integer(floor(rnd * 65536.0)), 16));
      end loop;
      result := v;
   end procedure;

begin

   clk    <= not clk after c_CLK_PERIOD / 2;
   bypass <= '1' when g_BYPASS else '0';

   dut : entity work.sample_padder
      port map (
         CLK           => clk,
         RESET_N       => reset_n,
         S_AXIS_TVALID => s_axis_tvalid,
         S_AXIS_TDATA  => s_axis_tdata,
         S_AXIS_TREADY => s_axis_tready,
         S_AXIS_TLAST  => s_axis_tlast,
         M_AXIS_TDATA  => m_axis_tdata,
         M_AXIS_TVALID => m_axis_tvalid,
         M_AXIS_TREADY => m_axis_tready,
         M_AXIS_TLAST  => m_axis_tlast,
         BYPASS        => bypass
      );

   main_proc : process is
   begin
      tb_info("sample_padder_tb: BYPASS=" & boolean'image(g_BYPASS)
              & " IN_PCT=" & integer'image(g_IN_PCT) & " READY_PCT=" & integer'image(g_READY_PCT)
              & " MID_RESET=" & boolean'image(g_MID_RESET) & " SEED=" & integer'image(g_SEED));
      wait until check_done;
      tb_finish;
   end process main_proc;

   -- -------------------------------------------------------------------------
   -- Stimulus: input words with random gaps (held until accepted), random
   -- output ready, random resets.
   -- -------------------------------------------------------------------------
   stim_proc : process is
      variable s1      : positive := g_SEED;
      variable s2      : positive := g_SEED + 1;
      variable rnd     : real;
      variable gen     : natural := 0;
      variable data    : std_logic_vector(127 downto 0);
      variable rst_len : natural := 0;
   begin
      reset_n <= '0';
      wait_clk(clk, 3);
      reset_n <= '1';
      while gen < g_N_WORDS or s_axis_tvalid = '1' loop
         wait until rising_edge(clk);
         if s_axis_tvalid = '0' or s_axis_tready = '1' then
            uniform(s1, s2, rnd);
            if gen < g_N_WORDS and rnd * 100.0 < real(g_IN_PCT) then
               random_slv(s1, s2, data);
               s_axis_tdata  <= data;
               uniform(s1, s2, rnd);
               s_axis_tlast  <= '1' when rnd < 0.1 else '0';
               s_axis_tvalid <= '1';
               gen := gen + 1;
            else
               s_axis_tvalid <= '0';
            end if;
         end if;

         uniform(s1, s2, rnd);
         m_axis_tready <= '1' when rnd * 100.0 < real(g_READY_PCT) else '0';

         if g_MID_RESET then
            if rst_len > 0 then
               rst_len := rst_len - 1;
            else
               reset_n <= '1';
               uniform(s1, s2, rnd);
               if rnd < 0.003 and gen < g_N_WORDS - 50 then
                  uniform(s1, s2, rnd);
                  rst_len := integer(floor(rnd * 3.0));   -- cycles after this one
                  reset_n <= '0';
               end if;
            end if;
         end if;
      end loop;
      s_axis_tvalid <= '0';
      reset_n <= '1';
      -- Let the output drain.
      for i in 1 to 100 * 100 / g_READY_PCT loop
         wait until rising_edge(clk);
         m_axis_tready <= '1' when (i mod 2 = 0 or g_READY_PCT = 100) else '0';
      end loop;
      stim_done <= true;
      wait;
   end process stim_proc;

   -- -------------------------------------------------------------------------
   -- Checker
   -- -------------------------------------------------------------------------
   check_proc : process is
      variable ring     : t_ring;
      variable last     : std_logic_vector(15 downto 0);
      variable n_in     : natural := 0;    -- input words accepted since reset
      variable n_out    : natural := 0;    -- output words since reset
      variable total    : natural := 0;    -- output words in the whole run
      variable expected : std_logic_vector(127 downto 0);
      variable pair     : std_logic_vector(255 downto 0);
      variable bit_pos, w, need : natural;
      variable started  : boolean := false;
      variable gap, bubbles : natural := 0;
      variable resets   : natural := 0;
   begin
      loop
         wait until rising_edge(clk);
         exit when stim_done;
         if reset_n = '0' then
            if n_in > 0 or n_out > 0 then
               resets := resets + 1;
            end if;
            n_in  := 0;
            n_out := 0;
            started := false;
            gap := 0;
         else
            -- Record the accepted input word.
            if s_axis_tvalid = '1' and s_axis_tready = '1' then
               ring(n_in mod 16) := s_axis_tdata;
               last(n_in mod 16) := s_axis_tlast;
               n_in := n_in + 1;
            end if;

            if m_axis_tvalid = '1' and m_axis_tready = '1' then
               if g_BYPASS then
                  check(n_out < n_in, "output word " & integer'image(n_out) & " without an input word");
                  check_equal(m_axis_tdata, ring(n_out mod 16), "output word " & integer'image(n_out));
                  check_equal(m_axis_tlast, last(n_out mod 16), "M_AXIS_TLAST, word " & integer'image(n_out));
               else
                  -- Output word n_out holds samples 8*n_out .. 8*n_out+7.
                  need := (n_out / 4) * 3 + 2;   -- last input word of this group of three
                  check(need < n_in, "output word " & integer'image(n_out) & " before its 3 input words");
                  check(n_in - (n_out / 4) * 3 <= 6, "input words buffered: " & integer'image(n_in - (n_out / 4) * 3));
                  for j in 0 to 7 loop
                     bit_pos := (8 * n_out + j) * 12;
                     w := bit_pos / 128;
                     pair := ring((w + 1) mod 16) & ring(w mod 16);
                     expected(16 * j + 15 downto 16 * j) :=
                        pair(bit_pos mod 128 + 11 downto bit_pos mod 128) & "0000";
                  end loop;
                  check_equal(m_axis_tdata, expected, "output word " & integer'image(n_out));
                  check_equal(m_axis_tlast, '0', "M_AXIS_TLAST while padding");
               end if;
               n_out := n_out + 1;
               total := total + 1;
               bubbles := bubbles + gap;
               gap := 0;
               started := true;
            elsif started then
               gap := gap + 1;
            end if;
         end if;
      end loop;

      -- Every accepted word must be output: all of them in bypass mode,
      -- every complete group of three when padding.
      if g_BYPASS then
         check_equal(n_out, n_in, "output words = input words");
      else
         check_equal(n_out, (n_in / 3) * 4, "output words = 4 per 3 input words");
      end if;
      check(total > g_N_WORDS / 2, "output words in the run: " & integer'image(total));
      if g_MID_RESET then
         check(resets > 0, "resets during traffic: " & integer'image(resets));
      end if;
      if c_FULL_RATE then
         check_equal(bubbles, 0, "cycles without output at full rate");
      end if;
      check_done <= true;
      wait;
   end process check_proc;

end architecture tb_behave;
