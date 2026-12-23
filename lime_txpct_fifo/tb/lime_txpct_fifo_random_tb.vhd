-- ----------------------------------------------------------------------------
-- FILE:          lime_txpct_fifo_random_tb.vhd
-- DESCRIPTION:   Random self-checking testbench for lime_txpct_fifo
-- DATE:          2026-12-23
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- Long random run against a scoreboard, with the packet read control used in
-- LimeSDR_GW (tx_path_top.py):
--   * a sample counter (rx_nr) counts every clock,
--   * when pct_valid = '1', pct_rd is pulsed (registered) if rx_nr equals the
--     packet sample number, pct_clr if rx_nr is past it.
--
-- Input: packets of random length (g_MIN_WORDS .. g_MAX_WORDS payload words)
-- with random gaps; header bytes not used by the FIFO hold random values.
-- Timestamped packets (sync_dis = 0) get increasing sample numbers, some of
-- them already in the past (late, g_LATE_PCT). sync_dis = 1 packets stream
-- automatically.
-- Output: m_axis_tready randomly low.
--
-- Scoreboard, packets in input order:
--   * while pct_valid = '1', pct_header must be the header of the oldest
--     packet (sample number, payload bytes, sync_dis; other bits 0),
--   * pct_rd / pct_clr act when pct_valid = '1' (the read state machine
--     waits in RD_META_CHECK): pct_clr discards the packet, pct_rd starts it,
--   * m_axis must output exactly the payload of every started packet, in
--     order, and nothing of a discarded packet. A timestamped packet must not
--     start without pct_rd.
-- ----------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.limedfb_tb_pkg.all;

entity lime_txpct_fifo_random_tb is
   generic (
      g_MAX_FIFO_WORDS   : positive := 512;
      g_MAX_PACKETS      : positive := 16;
      g_N_PACKETS        : positive := 300;
      g_MIN_WORDS        : natural  := 1;
      g_MAX_WORDS        : positive := 255;     -- 255 words = 4080-byte payload (4 KB packet)
      g_SYNC_MODE        : natural range 0 to 2 := 0;   -- 0: timestamped, 1: sync_dis, 2: mixed
      g_LATE_PCT         : natural range 0 to 100 := 10;  -- timestamped packets that are late
      g_IN_PCT           : natural range 1 to 100 := 90;  -- chance of an input word per cycle
      g_READY_PCT        : natural range 1 to 100 := 80;  -- chance of m_axis_tready = '1'
      g_PCT_BUFF_CNT     : natural range 0 to 255 := 0;
      g_PAYLOAD_BUFF_CNT : natural range 0 to 65535 := 0;
      g_SEED             : positive := 1
   );
end entity lime_txpct_fifo_random_tb;

architecture tb_behave of lime_txpct_fifo_random_tb is

   constant c_CLK_PERIOD : time := 8 ns;

   type t_ts_array is array (0 to g_N_PACKETS - 1) of std_logic_vector(63 downto 0);

   signal clk           : std_logic := '0';
   signal rst           : std_logic := '1';
   signal s_axis_tdata  : std_logic_vector(127 downto 0) := (others => '0');
   signal s_axis_tvalid : std_logic := '0';
   signal s_axis_tready : std_logic;
   signal m_axis_tdata  : std_logic_vector(127 downto 0);
   signal m_axis_tvalid : std_logic;
   signal m_axis_tready : std_logic := '0';
   signal pct_rd        : std_logic := '0';
   signal pct_clr       : std_logic := '0';
   signal pct_valid     : std_logic;
   signal pct_header    : std_logic_vector(127 downto 0);

   signal rx_nr         : unsigned(63 downto 0) := (others => '0');
   signal ts_arr        : t_ts_array := (others => (others => '0'));
   signal src_done      : boolean := false;
   signal check_done    : boolean := false;

   -- Park-Miller minimal standard generator step (Schrage's method, no overflow).
   function pm_next (x : positive) return positive is
      constant c_A : integer := 16807;
      constant c_M : integer := 2147483647;
      constant c_Q : integer := 127773;
      constant c_R : integer := 2836;
      variable t   : integer;
   begin
      t := c_A * (x mod c_Q) - c_R * (x / c_Q);
      if t <= 0 then
         t := t + c_M;
      end if;
      return t;
   end function;

   -- Deterministic pseudo-random 31-bit value for (a, b). Integer arithmetic:
   -- numeric_std multiplication is slow in simulation.
   function hash (a, b : natural) return unsigned is
      variable x : positive;
   begin
      x := (a * 7919 + b * 104729 + g_SEED * 31337) mod 2147483646 + 1;
      x := pm_next(pm_next(pm_next(x)));
      return to_unsigned(x, 32);
   end function;

   -- Packet lengths and flags, computed once.
   type t_nat_array is array (0 to g_N_PACKETS - 1) of natural;
   type t_bool_array is array (0 to g_N_PACKETS - 1) of boolean;
   type t_sl_array is array (0 to g_N_PACKETS - 1) of std_logic;

   function init_words return t_nat_array is
      variable a : t_nat_array;
   begin
      for k in a'range loop
         a(k) := g_MIN_WORDS + to_integer(hash(k, 1) mod (g_MAX_WORDS - g_MIN_WORDS + 1));
      end loop;
      return a;
   end function;

   function init_sync_dis return t_sl_array is
      variable a : t_sl_array;
   begin
      for k in a'range loop
         case g_SYNC_MODE is
            when 0      => a(k) := '0';
            when 1      => a(k) := '1';
            when others => a(k) := hash(k, 2)(5);
         end case;
      end loop;
      return a;
   end function;

   constant c_WORDS    : t_nat_array := init_words;
   constant c_SYNC_DIS : t_sl_array  := init_sync_dis;

   function init_late return t_bool_array is
      variable a : t_bool_array;
   begin
      for k in a'range loop
         a(k) := c_SYNC_DIS(k) = '0' and to_integer(hash(k, 3) mod 100) < g_LATE_PCT;
      end loop;
      return a;
   end function;

   constant c_LATE : t_bool_array := init_late;

   function pct_words (k : natural) return natural is
   begin
      return c_WORDS(k);
   end function;

   function pct_sync_dis (k : natural) return std_logic is
   begin
      return c_SYNC_DIS(k);
   end function;

   function pct_late (k : natural) return boolean is
   begin
      return c_LATE(k);
   end function;

   function payload (k, i : natural) return std_logic_vector is
   begin
      return std_logic_vector(to_unsigned(k, 32) & to_unsigned(i, 32) & hash(k, i + 10) & hash(i, k + 7));
   end function;

   -- Header sent to the FIFO: fields the FIFO does not use hold random bits.
   function header_in (k : natural; ts : std_logic_vector(63 downto 0)) return std_logic_vector is
      variable h : std_logic_vector(127 downto 0);
      variable r : unsigned(31 downto 0) := hash(k, 4);
      variable r2 : unsigned(31 downto 0) := hash(k, 5);
   begin
      h(127 downto 64) := ts;
      h(63 downto 32)  := std_logic_vector(r2);
      h(31 downto 24)  := std_logic_vector(r(31 downto 24));
      h(23 downto 8)   := std_logic_vector(to_unsigned(pct_words(k) * 16, 16));
      h(7 downto 5)    := std_logic_vector(r(7 downto 5));
      h(4)             := pct_sync_dis(k);
      h(3 downto 0)    := std_logic_vector(r(3 downto 0));
      return h;
   end function;

   -- pct_header as rebuilt by the FIFO.
   function header_out (k : natural; ts : std_logic_vector(63 downto 0)) return std_logic_vector is
      variable h : std_logic_vector(127 downto 0) := (others => '0');
   begin
      h(127 downto 64) := ts;
      h(23 downto 8)   := std_logic_vector(to_unsigned(pct_words(k) * 16, 16));
      h(4)             := pct_sync_dis(k);
      return h;
   end function;

begin

   clk <= not clk after c_CLK_PERIOD / 2;

   dut : entity work.lime_txpct_fifo
      generic map (
         g_MAX_FIFO_WORDS => g_MAX_FIFO_WORDS,
         g_MAX_PACKETS    => g_MAX_PACKETS
      )
      port map (
         clk                    => clk,
         rst                    => rst,
         s_axis_tdata           => s_axis_tdata,
         s_axis_tvalid          => s_axis_tvalid,
         s_axis_tready          => s_axis_tready,
         m_axis_tdata           => m_axis_tdata,
         m_axis_tvalid          => m_axis_tvalid,
         m_axis_tready          => m_axis_tready,
         pct_buff_cnt           => std_logic_vector(to_unsigned(g_PCT_BUFF_CNT, 8)),
         payload_buff_cnt       => std_logic_vector(to_unsigned(g_PAYLOAD_BUFF_CNT, 16)),
         pct_rd                 => pct_rd,
         pct_clr                => pct_clr,
         pct_valid              => pct_valid,
         pct_header             => pct_header,
         debug_packets_avail    => open,
         debug_packets_reserved => open,
         debug_store_state      => open,
         debug_read_state       => open,
         debug_payload_used     => open,
         debug_payload_will_fit => open
      );

   main_proc : process is
   begin
      tb_info("lime_txpct_fifo_random_tb: " & integer'image(g_MAX_FIFO_WORDS) & " words, "
              & integer'image(g_MAX_PACKETS) & " packets, payload " & integer'image(g_MIN_WORDS)
              & ".." & integer'image(g_MAX_WORDS) & " words, SYNC_MODE=" & integer'image(g_SYNC_MODE)
              & " LATE_PCT=" & integer'image(g_LATE_PCT) & " IN_PCT=" & integer'image(g_IN_PCT)
              & " READY_PCT=" & integer'image(g_READY_PCT) & " PCT_BUFF_CNT=" & integer'image(g_PCT_BUFF_CNT)
              & " PAYLOAD_BUFF_CNT=" & integer'image(g_PAYLOAD_BUFF_CNT) & " SEED=" & integer'image(g_SEED));
      rst <= '1';
      wait_clk(clk, 5);
      rst <= '0';
      wait until check_done;
      tb_finish;
   end process main_proc;

   -- -------------------------------------------------------------------------
   -- Sample counter and packet read control (as in tx_path_top.py)
   -- -------------------------------------------------------------------------
   control_proc : process (clk) is
   begin
      if rising_edge(clk) then
         rx_nr   <= rx_nr + 1;
         pct_rd  <= '0';
         pct_clr <= '0';
         if rst = '0' and pct_valid = '1' then
            if rx_nr = unsigned(pct_header(127 downto 64)) then
               pct_rd <= '1';
            elsif rx_nr > unsigned(pct_header(127 downto 64)) then
               pct_clr <= '1';
            end if;
         end if;
      end if;
   end process control_proc;

   -- -------------------------------------------------------------------------
   -- Output ready
   -- -------------------------------------------------------------------------
   ready_proc : process (clk) is
      variable s1  : positive := g_SEED + 100;
      variable s2  : positive := g_SEED + 101;
      variable rnd : real;
   begin
      if rising_edge(clk) then
         uniform(s1, s2, rnd);
         m_axis_tready <= '1' when rnd * 100.0 < real(g_READY_PCT) else '0';
      end if;
   end process ready_proc;

   -- -------------------------------------------------------------------------
   -- Packet source
   -- -------------------------------------------------------------------------
   src_proc : process is
      variable s1      : positive := g_SEED;
      variable s2      : positive := g_SEED + 1;
      variable ts_next : unsigned(63 downto 0) := to_unsigned(2000, 64);
      variable ts      : unsigned(63 downto 0);

      procedure send (data : std_logic_vector(127 downto 0)) is
         variable rnd : real;
      begin
         loop
            uniform(s1, s2, rnd);
            exit when rnd * 100.0 < real(g_IN_PCT);
            s_axis_tvalid <= '0';
            wait until rising_edge(clk);
         end loop;
         s_axis_tdata  <= data;
         s_axis_tvalid <= '1';
         loop
            wait until rising_edge(clk);
            exit when s_axis_tready = '1';
         end loop;
         s_axis_tvalid <= '0';
      end procedure;
   begin
      wait until rst = '0';
      wait until rising_edge(clk);
      for k in 0 to g_N_PACKETS - 1 loop
         -- Sample number: late packets point into the past; the others follow
         -- each other with room for the previous packet at the output rate.
         if pct_late(k) then
            ts := to_unsigned(to_integer(hash(k, 6) mod 1000), 64);
         else
            ts := ts_next;
            ts_next := ts_next + pct_words(k) * 100 / g_READY_PCT + 20
                       + to_integer(hash(k, 7) mod 64);
         end if;
         ts_arr(k) <= std_logic_vector(ts);
         send(header_in(k, std_logic_vector(ts)));
         for i in 0 to pct_words(k) - 1 loop
            send(payload(k, i));
         end loop;
      end loop;
      src_done <= true;
      wait;
   end process src_proc;

   -- -------------------------------------------------------------------------
   -- Scoreboard
   -- -------------------------------------------------------------------------
   check_proc : process is
      variable h        : natural := 0;       -- oldest packet not yet read or discarded
      variable started  : boolean := false;   -- packet h is being output
      variable idx      : natural := 0;       -- next payload word of packet h
      variable n_rd, n_clr, n_auto, n_words : natural := 0;
      variable idle     : natural := 0;
      variable valid_prev : boolean := false;
      variable expected : std_logic_vector(127 downto 0);

      -- sync_dis packets without payload produce nothing at the output.
      procedure skip_empty is
      begin
         while not started and h < g_N_PACKETS and pct_sync_dis(h) = '1' and pct_words(h) = 0 loop
            h := h + 1;
         end loop;
      end procedure;
   begin
      wait until rst = '0';
      loop
         wait until rising_edge(clk);

         if pct_valid = '1' then
            skip_empty;
            if h >= g_N_PACKETS or started then
               check(false, "pct_valid with no packet left or while packet " & integer'image(h) & " is being output");
            end if;
            if h < g_N_PACKETS then
               -- Compared when the packet appears and when it is read or discarded.
               if not valid_prev or pct_clr = '1' or pct_rd = '1' then
                  if pct_header = header_out(h, ts_arr(h)) then
                     check(true);
                  else
                     check_equal(pct_header, header_out(h, ts_arr(h)), "pct_header of packet " & integer'image(h));
                  end if;
               end if;
               if pct_clr = '1' then
                  n_clr := n_clr + 1;
                  check(rx_nr > unsigned(ts_arr(h)), "pct_clr of a packet that is not late");
                  h := h + 1;
               elsif pct_rd = '1' then
                  n_rd := n_rd + 1;
                  if pct_words(h) = 0 then
                     h := h + 1;
                  else
                     started := true;
                     idx := 0;
                  end if;
               end if;
            end if;
         end if;

         if m_axis_tvalid = '1' and m_axis_tready = '1' then
            skip_empty;
            if h >= g_N_PACKETS then
               check(false, "output word with no packet left");
            else
               if not started then
                  check_equal(pct_sync_dis(h), '1',
                              "packet " & integer'image(h) & " output without pct_rd");
                  n_auto := n_auto + 1;
                  started := true;
                  idx := 0;
               end if;
               expected := payload(h, idx);
               if m_axis_tdata = expected then
                  check(true);
               else
                  check_equal(m_axis_tdata, expected,
                              "packet " & integer'image(h) & " word " & integer'image(idx));
               end if;
               n_words := n_words + 1;
               idx := idx + 1;
               if idx = pct_words(h) then
                  started := false;
                  h := h + 1;
               end if;
            end if;
         end if;

         valid_prev := pct_valid = '1';
         skip_empty;
         if src_done and h = g_N_PACKETS then
            idle := idle + 1;
            exit when idle = 20;
         end if;
      end loop;

      check_equal(m_axis_tvalid, '0', "m_axis_tvalid after the last packet");
      check_equal(pct_valid, '0', "pct_valid after the last packet");
      tb_info("packets read: " & integer'image(n_rd) & ", discarded: " & integer'image(n_clr)
              & ", sync_dis: " & integer'image(n_auto) & ", payload words: " & integer'image(n_words));
      if g_SYNC_MODE /= 1 then
         check(n_rd > g_N_PACKETS / 4, "packets read with pct_rd: " & integer'image(n_rd));
      end if;
      if g_SYNC_MODE /= 0 then
         check(n_auto > 0, "sync_dis packets streamed: " & integer'image(n_auto));
      end if;
      if g_SYNC_MODE /= 1 and g_LATE_PCT > 0 then
         check(n_clr > 0, "packets discarded with pct_clr: " & integer'image(n_clr));
      end if;
      check_done <= true;
      wait;
   end process check_proc;

end architecture tb_behave;
