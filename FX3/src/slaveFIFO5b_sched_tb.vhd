-- ----------------------------------------------------------------------------
-- FILE:          slaveFIFO5b_sched_tb.vhd
-- DESCRIPTION:   Thread scheduling testbench for slaveFIFO5b (ctrl_poll_skip, data_out_idle_skip).
--                Behavioural FX3 model: 1024-word DMA buffers per socket, flags derived
--                from the buffer state of the addressed socket (no 3-cycle flag latency,
--                the DUT waits for it anyway). FPGA side: TX FIFO drained and RX FIFO filled
--                at a constant sample rate, control packets injected periodically.
--                Reports TX underrun / RX overflow cycles, transferred words and the
--                worst control-packet latency. Not cycle-exact to the FX3; for A/B only.
-- Run (GHDL):    ghdl -a --std=08 slaveFIFO5b.vhd slaveFIFO5b_sched_tb.vhd
--                ghdl -r --std=08 slaveFIFO5b_sched_tb -gG_SKIP=16
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity slavefifo5b_sched_tb is
   generic (
      g_SKIP        : integer := 0;      -- ctrl_poll_skip
      g_RATE_PPM    : integer := 460000; -- RX (FPGA->PC) stream rate, words/cycle * 1e6 (0.46 = 184 MB/s)
      g_TX_RATE_PPM : integer := -1;     -- TX (PC->FPGA) rate; -1 = same as G_RATE_PPM, 0 = no TX (EP01 empty)
      g_EP01_SKIP   : integer := 0;      -- data_out_idle_skip
      g_CYCLES      : integer := 400000; -- simulated cycles (4 ms at 100 MHz)
      g_HOST_GAP    : integer := 0       -- cycles before the FX3 offers the next DMA buffer
   );
end entity slavefifo5b_sched_tb;

architecture sim of slavefifo5b_sched_tb is

   constant c_BUF        : integer := 1024;          -- words per 4 KB DMA buffer
   constant c_TX_DEPTH   : integer := 2048;          -- EP01 8 KB
   constant c_RX_DEPTH   : integer := 8192;          -- EP81 32 KB
   constant c_CT_DEPTH   : integer := 256;           -- EP0F / EP8F 1 KB
   constant c_TX_PREFILL : integer := 1024;

   signal clk,   reset_n : std_logic := '0';
   signal faddr          : std_logic_vector(4 downto 0);
   signal slrd           : std_logic;
   signal slwr           : std_logic;
   signal sloe           : std_logic;
   signal pktend         : std_logic;
   signal flaga, flagb   : std_logic := '0';

   signal tx_lvl         : integer := 0;             -- FPGA TX FIFO words (socket0)
   signal rx_lvl         : integer := 0;             -- FPGA RX FIFO words (socket2)
   signal ci_lvl         : integer := 0;             -- FPGA control IN FIFO words (socket3)
   signal co_pend        : integer := 0;             -- control OUT words waiting in FX3 (socket1)

   -- FX3 buffer model: words left in current buffer (OUT) / free in current buffer (IN)

   type t_INT_ARR is array (0 to 3) of integer;

   signal fx_left        : t_INT_ARR := (others => c_BUF);
   signal fx_gap         : t_INT_ARR := (others => 0);

   signal done           : boolean := false;

begin

   clk     <= not clk after 5 ns when not done;
   reset_n <= '1' after 100 ns;

   dut : entity work.slavefifo5b
      generic map (
         g_NUM_OF_SOCKETS          => 4, g_DATA_WIDTH => 32, g_DATA_DMA_SIZE => 4096, g_CONTROL_DMA_SIZE => 4096,
         g_DATA_PCT_SIZE           => 4096, g_CONTROL_PCT_SIZE => 64,
         g_SOCKET0_WRUSEDW_SIZE    => 12, g_SOCKET0_RDUSEDW_SIZE => 12,
         g_SOCKET1_WRUSEDW_SIZE    => 9,  g_SOCKET1_RDUSEDW_SIZE => 9,
         g_SOCKET2_WRUSEDW_SIZE    => 14, g_SOCKET2_RDUSEDW_SIZE => 14,
         g_SOCKET3_WRUSEDW_SIZE    => 9,  g_SOCKET3_RDUSEDW_SIZE => 9,
         g_SOCKET0_MAX_WRWORDS_INT => C_TX_DEPTH, g_SOCKET1_MAX_WRWORDS_INT => C_CT_DEPTH,
         g_SOCKET2_MAX_WRWORDS_INT => C_RX_DEPTH, g_SOCKET3_MAX_WRWORDS_INT => C_CT_DEPTH,
         g_CTRL_POLL_SKIP          => g_SKIP, g_DATA_OUT_IDLE_SKIP => g_EP01_SKIP
      )
      port map (
         RESET_N              => reset_n,
         CLK                  => clk,
         CLK_OUT              => open,
         USB_SPEED            => '1',
         SLCS                 => open,
         FDATA                => open,
         FADDR                => faddr,
         SLRD                 => slrd,
         SLOE                 => sloe,
         SLWR                 => slwr,
         FLAGA                => flaga,
         FLAGB                => flagb,
         FLAGC                => '0',
         FLAGD                => '0',
         PKTEND               => pktend,
         EPSWITCH             => open,
         SOCKET0_FIFO_RESET_N => '1',
         SOCKET0_FIFO_DATA    => open,
         SOCKET0_FIFO_Q       => (others => '0'),
         SOCKET0_FIFO_WRUSEDW => std_logic_vector(to_unsigned(tx_lvl, 12)),
         SOCKET0_FIFO_RDUSEDW => (others => '0'),
         SOCKET0_FIFO_WR      => open,
         SOCKET0_FIFO_RD      => open,
         SOCKET1_FIFO_RESET_N => '1',
         SOCKET1_FIFO_DATA    => open,
         SOCKET1_FIFO_Q       => (others => '0'),
         SOCKET1_FIFO_WRUSEDW => (others => '0'),
         SOCKET1_FIFO_RDUSEDW => (others => '0'),
         SOCKET1_FIFO_WR      => open,
         SOCKET1_FIFO_RD      => open,
         SOCKET2_FIFO_DATA    => open,
         SOCKET2_FIFO_Q       => (others => '0'),
         SOCKET2_FIFO_WRUSEDW => (others => '0'),
         SOCKET2_FIFO_RDUSEDW => std_logic_vector(to_unsigned(rx_lvl, 14)),
         SOCKET2_FIFO_WR      => open,
         SOCKET2_FIFO_RD      => open,
         SOCKET3_FIFO_DATA    => open,
         SOCKET3_FIFO_Q       => (others => '0'),
         SOCKET3_FIFO_WRUSEDW => (others => '0'),
         SOCKET3_FIFO_RDUSEDW => std_logic_vector(to_unsigned(ci_lvl, 9)),
         SOCKET3_FIFO_WR      => open,
         SOCKET3_FIFO_RD      => open,
         GPIF_BUSY            => open
      );

   -- FX3 flags for the addressed socket. OUT sockets (0,1): buffer ready and > 3 words left
   -- (watermark covering the read pipeline). IN sockets (2,3): buffer free and > 2 words of room.
   flag_p : process (all) is

      variable a   : integer;
      variable rdy : boolean;

   begin

      a := to_integer(unsigned(faddr(1 downto 0)));

      if a = 1 then
         rdy := co_pend > 0;
      elsif a = 0 and g_TX_RATE_PPM = 0 then
         rdy := false;
      else
         rdy := fx_gap(a) = 0;
      end if;

      if a = 0 or a = 1 then
         if a = 1 then
            flaga <= '1' when rdy else '0';
            flagb <= '1' when co_pend > 3 else '0';
         else
            flaga <= '1' when rdy else '0';
            flagb <= '1' when rdy and fx_left(a) > 3 else '0';
         end if;
      else
         flaga <= '1' when rdy else '0';
         flagb <= '1' when rdy and fx_left(a) > 2 else '0';
      end if;

   end process flag_p;

   model : process (clk) is

      variable acc_tx, acc_rx   : integer := 0;
      variable a                : integer;
      variable cyc              : integer := 0;
      variable tx_under         : integer := 0;
      variable rx_over          : integer := 0;
      variable tx_words         : integer := 0;
      variable rx_words         : integer := 0;
      variable co_t0            : integer := 0;
      variable ci_t0            : integer := 0;
      variable co_lat_max       : integer := 0;
      variable ci_lat_max       : integer := 0;
      variable co_n             : integer := 0;
      variable ci_n             : integer := 0;
      variable co_wait, ci_wait : boolean := false;
      variable started          : boolean := false;
      variable tx_rate          : integer;

   begin

      if rising_edge(clk) then
         if reset_n = '1' then
            cyc := cyc + 1;
            a   := to_integer(unsigned(faddr(1 downto 0)));
            -- GPIF transfers
            if slrd = '0' then
               if a = 0 then
                  tx_lvl     <= tx_lvl + 1;
                  tx_words   := tx_words + 1;
                  fx_left(0) <= fx_left(0) - 1;
                  if fx_left(0) = 1 then
                     fx_left(0) <= c_BUF;
                     fx_gap(0)  <= g_HOST_GAP;
                  end if;
               elsif a = 1 and co_pend > 0 then
                  co_pend <= co_pend - 1;
               end if;
            end if;
            if slwr = '0' then
               if a = 2 then
                  rx_words   := rx_words + 1;
                  fx_left(2) <= fx_left(2) - 1;
                  if fx_left(2) = 1 then
                     fx_left(2) <= c_BUF;
                     fx_gap(2)  <= g_HOST_GAP;
                  end if;
               elsif a = 3 and ci_lvl > 0 then
                  ci_lvl <= ci_lvl - 1;
               end if;
            end if;
            if pktend = '0' and a = 2 then
               fx_left(2) <= c_BUF;
               fx_gap(2)  <= g_HOST_GAP;
            end if;
            for i in 0 to 3 loop
               if fx_gap(i) > 0 then
                  fx_gap(i) <= fx_gap(i) - 1;
               end if;
            end loop;

            -- FPGA side: sample-rate drain / fill (TX starts after a prefill, like the txpct buffer)
            if g_TX_RATE_PPM < 0 then
               tx_rate := g_RATE_PPM;
            else
               tx_rate := g_TX_RATE_PPM;
            end if;
            acc_tx := acc_tx + tx_rate; acc_rx := acc_rx + g_RATE_PPM;
            if not started and tx_lvl >= c_TX_PREFILL and tx_rate > 0 then
               started := true;
            end if;
            if acc_tx >= 1000000 then
               acc_tx := acc_tx - 1000000;
               if started then
                  if tx_lvl > 0 then
                     if slrd = '0' and a = 0 then
                        tx_lvl <= tx_lvl;
                     else
                        tx_lvl <= tx_lvl - 1;
                     end if;
                  else
                     tx_under := tx_under + 1;
                  end if;
               end if;
            end if;
            if acc_rx >= 1000000 then
               acc_rx := acc_rx - 1000000;
               if rx_lvl < c_RX_DEPTH then
                  if slwr = '0' and a = 2 then
                     rx_lvl <= rx_lvl;
                  else
                     rx_lvl <= rx_lvl + 1;
                  end if;
               else
                  rx_over := rx_over + 1;
               end if;
            elsif slwr = '0' and a = 2 and rx_lvl > 0 then
               rx_lvl <= rx_lvl - 1;
            end if;

            -- control traffic: one 16-word packet each way every 20000 cycles, offset
            if cyc mod 20000 = 5000 and not co_wait then
               co_pend <= 16;
               co_wait := true; co_t0 := cyc;
            end if;
            if co_wait and co_pend = 0 and cyc > co_t0 + 1 then
               co_wait := false; co_n := co_n + 1;
               if cyc - co_t0 > co_lat_max then
                  co_lat_max := cyc - co_t0;
               end if;
            end if;
            if cyc mod 20000 = 15000 and not ci_wait then
               ci_lvl  <= 16;
               ci_wait := true; ci_t0 := cyc;
            end if;
            if ci_wait and ci_lvl = 0 and cyc > ci_t0 + 1 then
               ci_wait := false; ci_n := ci_n + 1;
               if cyc - ci_t0 > ci_lat_max then
                  ci_lat_max := cyc - ci_t0;
               end if;
            end if;

            if cyc = g_CYCLES then
               report "RESULT skip=" & integer'image(g_SKIP) &
                      " ep01skip=" & integer'image(g_EP01_SKIP) & " tx_ppm=" & integer'image(tx_rate) &
                      " rate_ppm=" & integer'image(g_RATE_PPM) & " gap=" & integer'image(g_HOST_GAP) &
                      " | tx_words=" & integer'image(tx_words) & " rx_words=" & integer'image(rx_words) &
                      " tx_under=" & integer'image(tx_under) & " rx_over=" & integer'image(rx_over) &
                      " | ctrl_out n=" & integer'image(co_n) & " maxlat=" & integer'image(co_lat_max) &
                      " ctrl_in n=" & integer'image(ci_n) & " maxlat=" & integer'image(ci_lat_max);
               done <= true;
            end if;
         end if;
      end if;

   end process model;

end architecture sim;
