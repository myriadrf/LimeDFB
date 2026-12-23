-- ----------------------------------------------------------------------------
-- FILE:          data2packets_fsm_tb.vhd
-- DESCRIPTION:   Self-checking testbench for DATA2PACKETS_FSM
-- DATE:          2026-12-23
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- Environment, as in LimeSDR_GW (rx_path_top.py, Data2PacketsFSM):
--   * Input: 128-bit words, S_AXIS_TLAST on the last word of every frame
--     (g_FRAME_LEN = 1 for 16-bit samples, 3 for 12-bit packed samples).
--     Word n carries sequence number n in every 32-bit lane.
--   * Output: written into a 512-word FIFO (model). M_AXIS_TREADY = FIFO not
--     full, WR_DATA_COUNT_AXIS = FIFO level. The FIFO is read with
--     probability g_DRAIN_PCT % per clock, so a rate below the input rate
--     forces the FSM to drop samples. With g_DRAIN_STALLS reading also stops
--     for long random periods (host not reading), so the FIFO fills up.
--   * PCT_HDR_0 is a constant, PCT_HDR_1 counts input transfers (like the
--     sample counter in LimeSDR_GW), so a header must carry the sequence
--     number of the first payload word of its packet.
--
-- Checks:
--   * Every packet is 1 header word + (g_PCT_SIZE - 1) payload words,
--     M_AXIS_TLAST only on the last word.
--   * Header = PCT_HDR_1 & PCT_HDR_0, PCT_HDR_1 = first payload sequence number.
--   * Every input word accepted outside the DROP_SAMPLES state
--     (DBG_DROP_SAMPLES = '0') appears in the output once and in order.
--   * Dropped samples are whole frames: the first word kept after a drop
--     starts a frame.
--   * The FSM never writes into a full FIFO (it ignores M_AXIS_TREADY while
--     writing a packet, so a write into a full FIFO is lost data).
--   * With g_DRAIN_PCT = 100 no samples are dropped.
-- ----------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.limedfb_tb_pkg.all;

entity data2packets_fsm_tb is
   generic (
      g_PCT_SIZE    : positive := 256;     -- packet size in 128-bit words, header included
      g_FRAME_LEN   : positive := 1;       -- input words per S_AXIS_TLAST
      g_DRAIN_PCT   : natural  := 100;     -- output FIFO read probability per clock, %
      g_GAPS        : boolean  := false;   -- random S_AXIS_TVALID gaps
      g_DRAIN_STALLS: boolean  := false;   -- output FIFO reads stop for long random periods
      g_MID_RESET   : boolean  := false;   -- pulse ARESET_N in the middle of the run
      g_N_PACKETS   : positive := 40;      -- packets to check
      g_SEED        : positive := 1
   );
end entity data2packets_fsm_tb;

architecture tb_behave of data2packets_fsm_tb is

   constant c_CLK_PERIOD : time    := 8 ns;
   constant c_FIFO_DEPTH : natural := 512;
   constant c_HDR_0      : std_logic_vector(63 downto 0) := x"A5A5_0000_1234_5678";
   constant c_QUEUE_LEN  : natural := 64;

   signal clk            : std_logic := '0';
   signal reset_n        : std_logic := '0';

   signal pct_hdr_1      : std_logic_vector(63 downto 0) := (others => '0');
   signal s_axis_tvalid  : std_logic := '0';
   signal s_axis_tready  : std_logic;
   signal s_axis_tdata   : std_logic_vector(127 downto 0) := (others => '0');
   signal s_axis_tlast   : std_logic := '0';
   signal m_axis_tvalid  : std_logic;
   signal m_axis_tready  : std_logic := '1';
   signal m_axis_tdata   : std_logic_vector(127 downto 0);
   signal m_axis_tlast   : std_logic;
   signal wr_data_count  : std_logic_vector(9 downto 0) := (others => '0');
   signal dbg_drop       : std_logic;

   signal packets_done   : natural := 0;
   signal mid_reset_done : boolean := false;
   signal stop_stim      : boolean := false;

   function word_of (n : natural) return std_logic_vector is
      constant lane : std_logic_vector(31 downto 0) := std_logic_vector(to_unsigned(n, 32));
   begin
      return lane & lane & lane & lane;
   end function;

begin

   clk <= not clk after c_CLK_PERIOD / 2;

   dut : entity work.data2packets_fsm
      port map (
         ACLK               => clk,
         ARESET_N           => reset_n,
         PCT_SIZE           => std_logic_vector(to_unsigned(g_PCT_SIZE, 16)),
         PCT_HDR_0          => c_HDR_0,
         PCT_HDR_1          => pct_hdr_1,
         S_AXIS_TVALID      => s_axis_tvalid,
         S_AXIS_TREADY      => s_axis_tready,
         S_AXIS_TDATA       => s_axis_tdata,
         S_AXIS_TLAST       => s_axis_tlast,
         M_AXIS_TVALID      => m_axis_tvalid,
         M_AXIS_TREADY      => m_axis_tready,
         M_AXIS_TDATA       => m_axis_tdata,
         M_AXIS_TLAST       => m_axis_tlast,
         WR_DATA_COUNT_AXIS => wr_data_count,
         DBG_DROP_SAMPLES   => dbg_drop,
         DBG_WR_HEADER      => open,
         DBG_STATE          => open,
         DBG_WR_CNT         => open
      );

   -- -------------------------------------------------------------------------
   -- Main
   -- -------------------------------------------------------------------------
   main_proc : process is
   begin
      tb_info("data2packets_fsm_tb: PCT_SIZE=" & integer'image(g_PCT_SIZE)
              & " FRAME_LEN=" & integer'image(g_FRAME_LEN)
              & " DRAIN_PCT=" & integer'image(g_DRAIN_PCT)
              & " GAPS=" & boolean'image(g_GAPS)
              & " DRAIN_STALLS=" & boolean'image(g_DRAIN_STALLS)
              & " MID_RESET=" & boolean'image(g_MID_RESET)
              & " SEED=" & integer'image(g_SEED));
      reset_n <= '0';
      wait_clk(clk, 3);
      wait for 1 ns;
      check_equal(m_axis_tvalid, '0', "M_AXIS_TVALID during reset");
      check_equal(s_axis_tready, '0', "S_AXIS_TREADY during reset");
      reset_n <= '1';

      if g_MID_RESET then
         wait until packets_done = g_N_PACKETS / 2;
         wait_clk(clk, g_PCT_SIZE / 3 + 1);       -- somewhere inside a packet
         reset_n <= '0';
         wait_clk(clk, 1);
         wait for 1 ns;
         check_equal(m_axis_tvalid, '0', "M_AXIS_TVALID during mid-traffic reset");
         check_equal(s_axis_tready, '0', "S_AXIS_TREADY during mid-traffic reset");
         wait_clk(clk, 2);
         reset_n <= '1';
         mid_reset_done <= true;
      end if;

      wait until packets_done = g_N_PACKETS;
      stop_stim <= true;
      wait_clk(clk, 2);
      tb_finish;
   end process main_proc;

   -- -------------------------------------------------------------------------
   -- Input stream: sequence numbers, TLAST every g_FRAME_LEN words.
   -- PCT_HDR_1 counts accepted words (sample counter).
   -- -------------------------------------------------------------------------
   stim_proc : process is
      variable seed1 : positive := g_SEED;
      variable seed2 : positive := g_SEED + 1;
      variable rnd   : real;
      variable seq   : natural  := 0;
   begin
      wait until reset_n = '1';
      loop
         -- Present word seq (or a gap), hold it until it is accepted.
         uniform(seed1, seed2, rnd);
         if g_GAPS and rnd < 0.1 then
            s_axis_tvalid <= '0';
            wait until rising_edge(clk);
         else
            s_axis_tvalid <= '1';
            s_axis_tdata  <= word_of(seq);
            s_axis_tlast  <= '1' when seq mod g_FRAME_LEN = g_FRAME_LEN - 1 else '0';
            loop
               wait until rising_edge(clk);
               exit when s_axis_tready = '1' and reset_n = '1';
            end loop;
            seq := seq + 1;
            pct_hdr_1 <= std_logic_vector(to_unsigned(seq, 64));
         end if;
         exit when stop_stim;
      end loop;
      s_axis_tvalid <= '0';
      wait;
   end process stim_proc;

   -- -------------------------------------------------------------------------
   -- Output FIFO model: level, full flag, random reads
   -- -------------------------------------------------------------------------
   fifo_proc : process (clk) is
      variable seed1 : positive := g_SEED + 7;
      variable seed2 : positive := g_SEED + 8;
      variable rnd   : real;
      variable level : natural := 0;
      variable paused : boolean := false;
   begin
      if rising_edge(clk) then
         if reset_n = '0' then
            level := 0;          -- the FIFO is reset together with the FSM
         else
            if m_axis_tvalid = '1' then
               check(level < c_FIFO_DEPTH, "M_AXIS_TVALID while the output FIFO is full: word lost");
               if level < c_FIFO_DEPTH then
                  level := level + 1;
               end if;
            end if;
            uniform(seed1, seed2, rnd);
            if level > 0 and rnd * 100.0 < real(g_DRAIN_PCT) then
               level := level - 1;
            end if;
         end if;
         m_axis_tready <= '1' when level < c_FIFO_DEPTH else '0';
         wr_data_count <= std_logic_vector(to_unsigned(level, 10));
      end if;
   end process fifo_proc;

   -- -------------------------------------------------------------------------
   -- Scoreboard
   -- -------------------------------------------------------------------------
   check_proc : process (clk) is
      type t_QUEUE is array (0 to c_QUEUE_LEN - 1) of natural;
      variable queue        : t_QUEUE;
      variable q_wr, q_rd   : natural := 0;
      variable beat         : natural := 0;       -- word index inside the packet
      variable hdr_seq      : natural := 0;
      variable dropped      : natural := 0;
      variable in_seq       : natural := 0;
      variable after_drop   : boolean := false;
      variable got          : natural;
      variable n_packets    : natural := 0;
      variable exp_last     : std_logic;
   begin
      if rising_edge(clk) then
         if reset_n = '0' then
            q_wr := 0; q_rd := 0; beat := 0;
            after_drop := false;
         else
            -- Output side (word written into the FIFO at this edge).
            if m_axis_tvalid = '1' then
               exp_last := '1' when beat = g_PCT_SIZE - 1 else '0';
               check_equal(m_axis_tlast, exp_last,
                           "M_AXIS_TLAST on word " & integer'image(beat) & " of packet " & integer'image(n_packets));
               if beat = 0 then
                  check_equal(m_axis_tdata(63 downto 0), c_HDR_0, "header PCT_HDR_0, packet " & integer'image(n_packets));
                  hdr_seq := to_integer(unsigned(m_axis_tdata(95 downto 64)));
                  check_equal(m_axis_tdata(127 downto 96), (31 downto 0 => '0'), "header PCT_HDR_1 upper bits");
               else
                  if q_rd = q_wr then
                     check(false, "payload word without matching input word, packet "
                                  & integer'image(n_packets) & " word " & integer'image(beat));
                  else
                     got := queue(q_rd mod c_QUEUE_LEN);
                     q_rd := q_rd + 1;
                     check_equal(m_axis_tdata, word_of(got),
                                 "payload, packet " & integer'image(n_packets) & " word " & integer'image(beat));
                     if beat = 1 then
                        check_equal(hdr_seq, got, "header PCT_HDR_1 = first payload sample number, packet "
                                                   & integer'image(n_packets));
                     end if;
                  end if;
               end if;
               if beat = g_PCT_SIZE - 1 then
                  beat := 0;
                  n_packets := n_packets + 1;
                  packets_done <= n_packets;
                  if n_packets = g_N_PACKETS then
                     tb_info("packets " & integer'image(n_packets) & ", dropped words " & integer'image(dropped));
                     if g_DRAIN_PCT >= 100 then
                        check_equal(dropped, 0, "no drops when the output FIFO is always read");
                     else
                        check(dropped > 0, "drop path not exercised (raise input rate or lower g_DRAIN_PCT)");
                     end if;
                  end if;
               else
                  beat := beat + 1;
               end if;
            end if;

            -- Input side.
            if s_axis_tvalid = '1' and s_axis_tready = '1' then
               in_seq := to_integer(unsigned(s_axis_tdata(31 downto 0)));
               if dbg_drop = '1' then
                  dropped    := dropped + 1;
                  after_drop := true;
               else
                  if after_drop then
                     check_equal(in_seq mod g_FRAME_LEN, 0,
                                 "first word kept after a drop must start a frame (sample "
                                 & integer'image(in_seq) & ")");
                     after_drop := false;
                  end if;
                  check(q_wr - q_rd < c_QUEUE_LEN, "scoreboard queue overflow");
                  queue(q_wr mod c_QUEUE_LEN) := in_seq;
                  q_wr := q_wr + 1;
               end if;
            end if;
         end if;

      end if;
   end process check_proc;

end architecture tb_behave;
