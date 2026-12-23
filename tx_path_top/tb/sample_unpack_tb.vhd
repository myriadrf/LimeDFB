-- ----------------------------------------------------------------------------
-- FILE:          sample_unpack_tb.vhd
-- DESCRIPTION:   Self-checking testbench for SAMPLE_UNPACK
-- DATE:          2026-12-23
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- SAMPLE_UNPACK splits each 128-bit input word (eight 16-bit lanes L0..L7,
-- L0 = bits 15:0) into 64-bit output words, selected by CH_EN:
--   "11" (MIMO):   2 output words, word c = L(4c) & L(4c+1) & L(4c+2) & L(4c+3)
--   "01" (A only): 4 output words, word c = L(2c) & L(2c+1) & x"0000_0000"
--   "10" (B only): 4 output words, word c = x"0000_0000" & L(2c) & L(2c+1)
--   "00":          no output, input never accepted
-- The input word is accepted (S_AXIS_TREADY) together with its last output
-- word. Every output word is compared against this reference model.
--
-- Input: a first-word-fall-through FIFO with random gaps; the data is held
-- while S_AXIS_TVALID = '1' and S_AXIS_TREADY = '0'.
-- Output: always ready, randomly ready, or ready every second cycle
-- (LMS7002 TX in MIMO mode).
-- Reset: RESET_N and AXIS_ARESET_N each reset the chunk counter, so the
-- word at the input is output again from its first chunk.
-- Outputs are not checked while a reset is active: M_AXIS_TVALID follows
-- S_AXIS_TVALID also during reset (see the module documentation).
-- ----------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.limedfb_tb_pkg.all;

entity sample_unpack_tb is
   generic (
      g_CH_EN        : natural range 0 to 3 := 3;    -- CH_EN value
      g_IN_PCT       : natural range 1 to 100 := 100; -- chance of a new input word per cycle
      g_READY_PCT    : natural range 1 to 100 := 100; -- chance of M_AXIS_TREADY = '1' per cycle
      g_READY_TOGGLE : boolean := false;             -- M_AXIS_TREADY toggles every cycle
      g_MID_RESET    : boolean := false;             -- random RESET_N / AXIS_ARESET_N pulses
      g_N_WORDS      : positive := 5000;             -- input words
      g_SEED         : positive := 1
   );
end entity sample_unpack_tb;

architecture tb_behave of sample_unpack_tb is

   constant c_CLK_PERIOD : time := 8 ns;
   constant c_CH_EN      : std_logic_vector(1 downto 0) := std_logic_vector(to_unsigned(g_CH_EN, 2));
   constant c_CHUNKS     : natural := 4 / (1 + g_CH_EN / 3);   -- 2 in MIMO, 4 in SISO
   constant c_FULL_RATE  : boolean := g_IN_PCT = 100 and g_READY_PCT = 100
                                      and not g_READY_TOGGLE and not g_MID_RESET;

   signal clk           : std_logic := '0';
   signal reset_n       : std_logic := '0';
   signal areset_n      : std_logic := '0';
   signal s_axis_tdata  : std_logic_vector(127 downto 0) := (others => '0');
   signal s_axis_tready : std_logic;
   signal s_axis_tvalid : std_logic := '0';
   signal m_axis_tdata  : std_logic_vector(63 downto 0);
   signal m_axis_tready : std_logic := '0';
   signal m_axis_tvalid : std_logic;

   signal words_out     : natural := 0;     -- input words fully output
   signal stim_done     : boolean := false;

   -- 16-bit lane l of input word w. Consecutive lanes are all different, so
   -- swapped, repeated or skipped lanes and words are detected.
   function lane (w, l : natural) return std_logic_vector is
   begin
      return std_logic_vector(to_unsigned((((w * 8 + l) mod 65536) * 25173 + g_SEED * 7) mod 65536, 16));
   end function;

   function in_word (w : natural) return std_logic_vector is
      variable v : std_logic_vector(127 downto 0);
   begin
      for l in 0 to 7 loop
         v(16 * l + 15 downto 16 * l) := lane(w, l);
      end loop;
      return v;
   end function;

   function out_word (w, c : natural) return std_logic_vector is
   begin
      case g_CH_EN is
         when 3      => return lane(w, 4 * c) & lane(w, 4 * c + 1) & lane(w, 4 * c + 2) & lane(w, 4 * c + 3);
         when 1      => return lane(w, 2 * c) & lane(w, 2 * c + 1) & x"0000_0000";
         when others => return x"0000_0000" & lane(w, 2 * c) & lane(w, 2 * c + 1);
      end case;
   end function;

begin

   clk <= not clk after c_CLK_PERIOD / 2;

   dut : entity work.SAMPLE_UNPACK
      port map (
         AXIS_ACLK     => clk,
         AXIS_ARESET_N => areset_n,
         RESET_N       => reset_n,
         S_AXIS_TDATA  => s_axis_tdata,
         S_AXIS_TREADY => s_axis_tready,
         S_AXIS_TVALID => s_axis_tvalid,
         S_AXIS_TLAST  => '0',
         M_AXIS_TDATA  => m_axis_tdata,
         M_AXIS_TREADY => m_axis_tready,
         M_AXIS_TVALID => m_axis_tvalid,
         CH_EN         => c_CH_EN
      );

   main_proc : process is
   begin
      tb_info("sample_unpack_tb: CH_EN=" & integer'image(g_CH_EN)
              & " IN_PCT=" & integer'image(g_IN_PCT) & " READY_PCT=" & integer'image(g_READY_PCT)
              & " READY_TOGGLE=" & boolean'image(g_READY_TOGGLE)
              & " MID_RESET=" & boolean'image(g_MID_RESET) & " SEED=" & integer'image(g_SEED));
      wait until stim_done;
      if g_CH_EN = 0 then
         check_equal(words_out, 0, "words output with CH_EN = 00");
      else
         wait until words_out = g_N_WORDS for 1 ms;
         check_equal(words_out, g_N_WORDS, "input words fully output");
      end if;
      wait_clk(clk, 5);
      tb_finish;
   end process main_proc;

   -- -------------------------------------------------------------------------
   -- Input FIFO, output ready and resets
   -- -------------------------------------------------------------------------
   stim_proc : process is
      variable s1     : positive := g_SEED;
      variable s2     : positive := g_SEED + 1;
      variable rnd    : real;
      variable queued : natural := 0;    -- words generated, not yet at the output side of the FIFO
      variable head   : natural := 0;    -- index of the word at the FIFO output
      variable gen    : natural := 0;    -- words generated
      variable rst_len : natural := 0;
      variable cycles  : natural := 0;
   begin
      reset_n  <= '0';
      areset_n <= '0';
      wait_clk(clk, 3);
      reset_n  <= '1';
      areset_n <= '1';
      loop
         wait until rising_edge(clk);
         -- FIFO: a word leaves on a transfer, a new word arrives at random.
         if s_axis_tvalid = '1' and s_axis_tready = '1' then
            head := head + 1;
         end if;
         uniform(s1, s2, rnd);
         if gen < g_N_WORDS and gen - head < 16 and rnd * 100.0 < real(g_IN_PCT) then
            gen := gen + 1;
         end if;
         if head < gen then
            s_axis_tvalid <= '1';
            s_axis_tdata  <= in_word(head);
         else
            s_axis_tvalid <= '0';
         end if;

         -- Output ready.
         uniform(s1, s2, rnd);
         if g_READY_TOGGLE then
            m_axis_tready <= not m_axis_tready;
         else
            m_axis_tready <= '1' when rnd * 100.0 < real(g_READY_PCT) else '0';
         end if;

         -- Random reset pulses of 1 to 3 cycles on one of the two resets.
         if g_MID_RESET then
            if rst_len > 0 then
               rst_len := rst_len - 1;
            else
               reset_n  <= '1';
               areset_n <= '1';
               uniform(s1, s2, rnd);
               if rnd < 0.003 and gen < g_N_WORDS - 50 then
                  uniform(s1, s2, rnd);
                  rst_len := integer(floor(rnd * 3.0));   -- cycles after this one
                  uniform(s1, s2, rnd);
                  if rnd < 0.5 then reset_n <= '0'; else areset_n <= '0'; end if;
               end if;
            end if;
         end if;

         cycles := cycles + 1;
         exit when g_CH_EN = 0 and cycles = 1000;
         exit when head = g_N_WORDS;
      end loop;
      s_axis_tvalid <= '0';
      stim_done <= true;
      wait;
   end process stim_proc;

   -- -------------------------------------------------------------------------
   -- Checker: reference model of the chunk sequence
   -- -------------------------------------------------------------------------
   check_proc : process is
      variable w, c         : natural := 0;    -- expected input word and chunk
      variable started      : boolean := false;
      variable gap, bubbles : natural := 0;
      variable n_out        : natural := 0;
   begin
      loop
         wait until rising_edge(clk);
         exit when stim_done and (g_CH_EN = 0 or w = g_N_WORDS);
         if reset_n = '0' or areset_n = '0' then
            c := 0;                               -- the input word starts again
         elsif g_CH_EN = 0 then
            check_equal(m_axis_tvalid, '0', "M_AXIS_TVALID with CH_EN = 00");
            check_equal(s_axis_tready, '0', "S_AXIS_TREADY with CH_EN = 00");
         else
            check_equal(m_axis_tvalid, s_axis_tvalid, "M_AXIS_TVALID follows S_AXIS_TVALID");
            if m_axis_tvalid = '1' and m_axis_tready = '1' then
               check_equal(m_axis_tdata, out_word(w, c),
                           "output word " & integer'image(n_out) & " (input word "
                           & integer'image(w) & ", chunk " & integer'image(c) & ")");
               check_equal(s_axis_tready = '1', c = c_CHUNKS - 1,
                           "S_AXIS_TREADY only with the last chunk, chunk " & integer'image(c));
               n_out := n_out + 1;
               bubbles := bubbles + gap;
               gap := 0;
               started := true;
               if c = c_CHUNKS - 1 then
                  c := 0;
                  w := w + 1;
                  words_out <= w;
               else
                  c := c + 1;
               end if;
            else
               check_equal(s_axis_tready, '0', "S_AXIS_TREADY without an output transfer");
               if started then
                  gap := gap + 1;
               end if;
            end if;
         end if;
      end loop;
      if c_FULL_RATE then
         check_equal(bubbles, 0, "cycles without output at full rate");
      end if;
      wait;
   end process check_proc;

end architecture tb_behave;
