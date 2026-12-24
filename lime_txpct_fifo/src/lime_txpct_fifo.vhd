-- ----------------------------------------------------------------------------
-- FILE:          lime_txpct_fifo.vhd
-- DESCRIPTION:   Packet FIFO with RAM-backed payload storage
-- DATE:          May 5 2026
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity lime_txpct_fifo is
   generic (
      g_MAX_FIFO_WORDS  : positive := 1024;
      g_MAX_PACKETS     : positive := 4
   );
   port (
      CLK                    : in    std_logic;
      RST                    : in    std_logic;

      ----------------------------------------------------------------------------
      -- AXI-Stream input
      -- First beat  = 128-bit header
      -- Next beats  = 128-bit payload words
      ----------------------------------------------------------------------------
      S_AXIS_TDATA           : in    std_logic_vector(127 downto 0);
      S_AXIS_TVALID          : in    std_logic;
      S_AXIS_TREADY          : out   std_logic;

      ----------------------------------------------------------------------------
      -- AXI-Stream output
      -- All beats  = 128-bit payload words
      ----------------------------------------------------------------------------
      M_AXIS_TDATA           : out   std_logic_vector(127 downto 0);
      M_AXIS_TVALID          : out   std_logic;
      M_AXIS_TREADY          : in    std_logic;

      ----------------------------------------------------------------------------
      -- Control / immediate access to oldest committed packet
      ----------------------------------------------------------------------------
      -- Extra packet buffering threshold before starting sync_dis output (0 to 255 extra packets, capped to g_MAX_PACKETS-1; also released when the buffer is full)
      PCT_BUFF_CNT           : in    std_logic_vector(7 downto 0)  := (others => '0');
      -- Payload FIFO word threshold before starting sync_dis output (0 = disabled/no gating, >0 = wait for N words, capped to g_MAX_FIFO_WORDS; also released when the buffer is full)
      PAYLOAD_BUFF_CNT       : in    std_logic_vector(15 downto 0) := (others => '0');
      -- Pulse high for one clk cycle to start streaming the current packet.
      PCT_RD                 : in    std_logic;
      -- Pulse high for one clk cycle to discard the current packet.
      PCT_CLR                : in    std_logic;
      PCT_VALID              : out   std_logic;
      PCT_HEADER             : out   std_logic_vector(127 downto 0);

      ----------------------------------------------------------------------------
      -- Debug outputs exposing internal signals
      ----------------------------------------------------------------------------
      DEBUG_PACKETS_AVAIL    : out   std_logic_vector(natural(ceil(log2((real(g_MAX_PACKETS))))) downto 0);
      DEBUG_PACKETS_RESERVED : out   std_logic_vector(natural(ceil(log2((real(g_MAX_PACKETS))))) downto 0);

      DEBUG_STORE_STATE      : out   std_logic_vector(2 downto 0);
      DEBUG_READ_STATE       : out   std_logic_vector(1 downto 0);
      DEBUG_PAYLOAD_USED     : out   std_logic_vector(natural(ceil(log2((real(g_MAX_FIFO_WORDS))))) downto 0);
      DEBUG_PAYLOAD_WILL_FIT : out   std_logic
   );
end entity lime_txpct_fifo;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture rtl of lime_txpct_fifo is

   constant c_AXIS_DATA_WIDTH                   : positive := 128;

   --  The following function calculates the address width based on specified RAM depth

   function clogb2 (
      depth : natural
   ) return integer is
   begin
      return natural(ceil(log2((real(depth)))));
   end function clogb2;

   constant c_META_MEM_ADDR_WIDTH               : positive := clogb2(g_MAX_PACKETS);
   constant c_PAYLOAD_MEM_ADDR_WIDTH            : integer  := clogb2(g_MAX_FIFO_WORDS);
   constant c_PACKET_PAYLOAD_SIZE_WIDTH         : positive := 16;
   constant c_PAYLOAD_DEPTH_POW2                : boolean  := (2 ** c_PAYLOAD_MEM_ADDR_WIDTH = g_MAX_FIFO_WORDS);

   -- Payload RAM address increment; wraps at g_MAX_FIFO_WORDS (non-power-of-two sizes,
   -- e.g. 3072 words = 48 KB). Power-of-two sizes keep the plain binary roll-over.

   function payload_addr_next (
      addr : std_logic_vector
   ) return std_logic_vector is
   begin

      if not c_PAYLOAD_DEPTH_POW2 and unsigned(addr) = g_MAX_FIFO_WORDS - 1 then
         return std_logic_vector(to_unsigned(0, addr'length));
      end if;

      return std_logic_vector(unsigned(addr) + 1);
   end function payload_addr_next;

   signal s_axis_handshake                      : std_logic;
   signal s_axis_tready_reg                     : std_logic;

   type t_STORE_STATE_TYPE is (ST_IDLE, ST_WAIT_HEADER, ST_CHECK_PAYLOAD_LENGTH, ST_STORE_PAYLOAD, ST_STORE_META);

   signal current_store_state, next_store_state : t_STORE_STATE_TYPE;

   type t_READ_STATE_TYPE is (RD_IDLE, RD_META_CHECK, RD_READ_PAYLOAD, RD_DONE);

   signal current_read_state,  next_read_state  : t_READ_STATE_TYPE;

   signal store_cnt                             : unsigned(c_PACKET_PAYLOAD_SIZE_WIDTH - 1 downto 0);
   signal store_pckt_hdr_accepted               : std_logic;
   signal store_pckt_payload_will_fit           : std_logic;

   -- metadata_ram signals
   constant c_META_RAM_DATA_WIDTH               : positive := c_PAYLOAD_MEM_ADDR_WIDTH + 1 + c_PACKET_PAYLOAD_SIZE_WIDTH + 64;

   subtype st_meta_mem_data is std_logic_vector(c_META_RAM_DATA_WIDTH - 1 downto 0);

   subtype st_meta_mem_addr is std_logic_vector(c_META_MEM_ADDR_WIDTH - 1 downto 0);

   signal meta_mem_wr_en                        : std_logic;
   signal meta_mem_wr_addr                      : st_meta_mem_addr;
   signal meta_mem_wr_data                      : st_meta_mem_data;
   signal meta_mem_rd_en                        : std_logic        := '0';
   signal meta_mem_rd_addr                      : st_meta_mem_addr := (others => '0');
   signal meta_mem_rd_data                      : st_meta_mem_data;
   signal meta_mem_used_count                   : unsigned(c_META_MEM_ADDR_WIDTH downto 0);           -- Complete packets available to read side
   signal meta_mem_reserved_count               : unsigned(c_META_MEM_ADDR_WIDTH downto 0);           -- Slots reserved, including packet currently being stored
   signal meta_mem_full                         : std_logic;

   -- payload_ram signals

   subtype st_payload_mem_addr is std_logic_vector(c_PAYLOAD_MEM_ADDR_WIDTH - 1 downto 0);

   signal payload_mem_wr_en                     : std_logic;
   signal payload_mem_wr_addr                   : st_payload_mem_addr;
   signal payload_mem_wr_data                   : std_logic_vector(c_AXIS_DATA_WIDTH - 1 downto 0);
   signal payload_mem_rd_en                     : std_logic := '0';
   signal payload_mem_rd_en_d                   : std_logic;
   signal payload_mem_rd_addr                   : st_payload_mem_addr;
   signal payload_mem_rd_data                   : std_logic_vector(c_AXIS_DATA_WIDTH - 1 downto 0);
   signal payload_mem_used_count                : unsigned(c_PAYLOAD_MEM_ADDR_WIDTH downto 0);

   -- metadata

   type t_PACKET_META is record
      payload_addr_begin : st_payload_mem_addr;
      sync_dis           : std_logic;
      payload_words      : std_logic_vector(c_PACKET_PAYLOAD_SIZE_WIDTH - 1 downto 0);
      sample_nr          : std_logic_vector(63 downto 0);
   end record t_packet_meta;

   -- Helper function to assign t_packet_meta record to std_logic_vector

   function pack_meta (
      meta : t_PACKET_META
   ) return st_meta_mem_data is
   begin
      return
         meta.payload_addr_begin &
         meta.sync_dis &
         meta.payload_words &
         meta.sample_nr;
   end function pack_meta;

   function unpack_meta (
      data : st_meta_mem_data
   ) return t_PACKET_META is
      variable ret : t_PACKET_META;
   begin
      ret.payload_addr_begin := data(c_META_RAM_DATA_WIDTH - 1 downto
                                     c_META_RAM_DATA_WIDTH - c_PAYLOAD_MEM_ADDR_WIDTH);

      ret.sync_dis := data(64 + c_PACKET_PAYLOAD_SIZE_WIDTH);

      ret.payload_words := data(64 + c_PACKET_PAYLOAD_SIZE_WIDTH - 1 downto 64);

      ret.sample_nr := data(63 downto 0);

      return ret;
   end function unpack_meta;

   function reconstruct_header (
      meta : t_PACKET_META
   ) return std_logic_vector is
      variable ret           : std_logic_vector(127 downto 0);
      variable payload_bytes : unsigned(15 downto 0);
   begin
      ret := (others => '0');

      -- Original header sample number
      ret(127 downto 64) := meta.sample_nr;

      -- Convert payload words back to payload bytes.
      -- payload_words = payload_bytes / 16
      -- payload_bytes = payload_words * 16
      payload_bytes    := shift_left(unsigned(meta.payload_words), 4);
      ret(23 downto 8) := std_logic_vector(payload_bytes);

      -- sync_dis bit
      ret(4) := meta.sync_dis;

      return ret;
   end function reconstruct_header;

   signal wr_meta                               : t_PACKET_META;
   signal rd_meta                               : t_PACKET_META;
   signal rd_meta_valid                         : std_logic := '0';
   signal rd_meta_pop                           : std_logic;
   signal rd_meta_pending                       : std_logic;

   signal m_axis_tdata_int                      : std_logic_vector(c_AXIS_DATA_WIDTH - 1 downto 0);
   signal m_axis_tvalid_int                     : std_logic;
   signal m_axis_handshake                      : std_logic;

   signal payload_last_word                     : std_logic;
   signal payload_discard                       : std_logic;

   -- Number of payload RAM read requests issued for current packet
   signal payload_rd_req_cnt                    : unsigned(c_PACKET_PAYLOAD_SIZE_WIDTH - 1 downto 0);

   -- Number of AXI words still to be accepted by downstream for current packet
   signal payload_tx_remaining                  : unsigned(c_PACKET_PAYLOAD_SIZE_WIDTH - 1 downto 0);

   signal payload_buf0                          : std_logic_vector(c_AXIS_DATA_WIDTH - 1 downto 0);
   signal payload_buf1                          : std_logic_vector(c_AXIS_DATA_WIDTH - 1 downto 0);
   signal payload_buf_count                     : unsigned(1 downto 0);

   signal payload_buf_push                      : std_logic;
   signal payload_axis_pop                      : std_logic;
   signal payload_can_issue                     : std_logic;
   signal payload_read_start                    : std_logic;
   signal payload_is_empty                      : std_logic;

   signal sync_dis_stream_started               : std_logic := '0';
   signal sync_dis_buff_ready                   : std_logic;
   signal sync_dis_buff_ready_comb              : std_logic;
   signal payload_mem_free                      : unsigned(c_PAYLOAD_MEM_ADDR_WIDTH downto 0);        -- registered free space
   signal store_check_wait                      : std_logic;                                          -- first ST_CHECK_PAYLOAD_LENGTH cycle, will_fit not valid yet
   signal wr_payload_last                       : unsigned(c_PACKET_PAYLOAD_SIZE_WIDTH - 1 downto 0); -- registered payload_words - 1
   signal store_left                            : unsigned(c_PACKET_PAYLOAD_SIZE_WIDTH - 1 downto 0); -- payload beats left after the current one
   signal payload_discard_words                 : unsigned(c_PACKET_PAYLOAD_SIZE_WIDTH - 1 downto 0); -- registered discard amount
   signal payload_rd_left                       : unsigned(c_PACKET_PAYLOAD_SIZE_WIDTH - 1 downto 0); -- RAM reads still to issue
   signal store_blocked                         : std_logic;
   signal pct_buff_cnt_capped                   : unsigned(c_META_MEM_ADDR_WIDTH downto 0);
   signal payload_buff_cnt_capped               : unsigned(c_PAYLOAD_MEM_ADDR_WIDTH downto 0);

begin

   -- ----------------------------------------------------------------------------
   -- Packet metadata memory
   -- ----------------------------------------------------------------------------
   inst_metadata_mem : entity work.simple_dual_port_ram
      generic map (
         g_DATA_WIDTH => c_META_RAM_DATA_WIDTH,
         g_ADDR_WIDTH => c_META_MEM_ADDR_WIDTH
      )
      port map (
         WR_CLK  => CLK,
         WR_EN   => meta_mem_wr_en,
         WR_ADDR => meta_mem_wr_addr,
         WR_DATA => meta_mem_wr_data,
         RD_CLK  => CLK,
         RD_EN   => meta_mem_rd_en,
         RD_ADDR => meta_mem_rd_addr,
         RD_DATA => meta_mem_rd_data
      );

   -- Meta data memory write handling
   meta_mem_wr_en_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if RST = '1' then
            meta_mem_wr_en   <= '0';
            meta_mem_wr_addr <= (others => '0');
            meta_mem_wr_data <= (others => '0');
         else
            if current_store_state = ST_STORE_META then
               meta_mem_wr_en   <= '1';
               meta_mem_wr_data <= pack_meta(wr_meta);
            else
               meta_mem_wr_en <= '0';
            end if;

            if meta_mem_wr_en = '1' then
               meta_mem_wr_addr <= std_logic_vector(unsigned(meta_mem_wr_addr) + 1);
            else
               meta_mem_wr_addr <= meta_mem_wr_addr;
            end if;
         end if;
      end if;

   end process meta_mem_wr_en_proc;

   -- meta_mem_reserved_count - allocated slots incl. in-progress packet, used for backpressure.
   -- meta_mem_used_count -  committed packets only, used for read-side packet availability.
   meta_mem_used_count_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if RST = '1' then
            meta_mem_used_count     <= (others => '0');
            meta_mem_reserved_count <= (others => '0');
         else
            -- Used-count update
            if meta_mem_wr_en = '1' and meta_mem_rd_en = '0' then
               meta_mem_used_count <= meta_mem_used_count + 1;
            elsif meta_mem_wr_en = '0' and meta_mem_rd_en = '1' then
               meta_mem_used_count <= meta_mem_used_count - 1;
            else
               meta_mem_used_count <= meta_mem_used_count;
            end if;

            -- Slots reserved update
            if store_pckt_hdr_accepted = '1' and meta_mem_rd_en = '0' then
               meta_mem_reserved_count <= meta_mem_reserved_count + 1;
            elsif store_pckt_hdr_accepted = '0' and meta_mem_rd_en = '1' then
               meta_mem_reserved_count <= meta_mem_reserved_count - 1;
            else
               meta_mem_reserved_count <= meta_mem_reserved_count;
            end if;
         end if;
      end if;

   end process meta_mem_used_count_proc;

   meta_mem_full           <= '0' when meta_mem_reserved_count < g_MAX_PACKETS else
                              '1';
   store_pckt_hdr_accepted <= '1' when current_store_state = ST_WAIT_HEADER and s_axis_handshake = '1' else
                              '0';
   -- Timing (lms_tx at 122.88 MHz on LimeSDR-USB): the free-space subtraction and the
   -- comparison are registered, so the store FSM only sees flop outputs. In
   -- ST_CHECK_PAYLOAD_LENGTH no payload is being written (the last write was at least
   -- two cycles earlier), so payload_mem_used_count can only fall: the registered
   -- free space is conservative. The first cycle of ST_CHECK_PAYLOAD_LENGTH is skipped
   -- (store_check_wait) because wr_meta.payload_words was loaded on the edge entering it.
   payload_mem_free_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if RST = '1' then
            payload_mem_free            <= (others => '0');
            store_pckt_payload_will_fit <= '0';
            wr_payload_last             <= (others => '0');
            store_check_wait            <= '0';
         else
            payload_mem_free <= to_unsigned(g_MAX_FIFO_WORDS, payload_mem_free'length) - payload_mem_used_count;
            if unsigned(wr_meta.payload_words) <= resize(payload_mem_free, wr_meta.payload_words'length) then
               store_pckt_payload_will_fit <= '1';
            else
               store_pckt_payload_will_fit <= '0';
            end if;
            -- valid from the second ST_CHECK_PAYLOAD_LENGTH cycle on, i.e. before ST_STORE_PAYLOAD
            wr_payload_last <= unsigned(wr_meta.payload_words) - 1;
            if current_store_state = ST_WAIT_HEADER and s_axis_handshake = '1' then
               store_check_wait <= '1';
            else
               store_check_wait <= '0';
            end if;
         end if;
      end if;

   end process payload_mem_free_proc;

   meta_mem_rd_en <= '1' when rd_meta_valid = '0' and rd_meta_pending = '0' and  meta_mem_used_count /= 0 else
                     '0';

   meta_mem_rd_addr_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if RST = '1' then
            meta_mem_rd_addr <= (others => '0');
         else
            if meta_mem_rd_en = '1' then
               meta_mem_rd_addr <= std_logic_vector(unsigned(meta_mem_rd_addr) + 1);
            end if;
         end if;
      end if;

   end process meta_mem_rd_addr_proc;

   -- ----------------------------------------------------------------------------
   -- Packet Payload memory
   -- ----------------------------------------------------------------------------
   inst_payload_mem : entity work.simple_dual_port_ram
      generic map (
         g_DATA_WIDTH => c_AXIS_DATA_WIDTH,
         g_ADDR_WIDTH => c_PAYLOAD_MEM_ADDR_WIDTH,
         g_DEPTH      => g_MAX_FIFO_WORDS
      )
      port map (
         WR_CLK  => CLK,
         WR_EN   => payload_mem_wr_en,
         WR_ADDR => payload_mem_wr_addr,
         WR_DATA => payload_mem_wr_data,
         RD_CLK  => CLK,
         RD_EN   => payload_mem_rd_en,
         RD_ADDR => payload_mem_rd_addr,
         RD_DATA => payload_mem_rd_data
      );

   -- Payload mem write enable and data
   payload_mem_wr_data_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         -- Registered s_axis_tdata to have better performance
         payload_mem_wr_data <= S_AXIS_TDATA;

         if current_store_state = ST_STORE_PAYLOAD and s_axis_handshake = '1' then
            payload_mem_wr_en <= '1';
         else
            payload_mem_wr_en <= '0';
         end if;
      end if;

   end process payload_mem_wr_data_proc;

   -- Payload mem address
   payload_mem_wr_addr_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if RST = '1' then
            payload_mem_wr_addr <= (others => '0');
         else
            if payload_mem_wr_en = '1' then
               payload_mem_wr_addr <= payload_addr_next(payload_mem_wr_addr);
            end if;
         end if;
      end if;

   end process payload_mem_wr_addr_proc;

   -- Payload mem space used
   payload_mem_used_count_proc : process (CLK) is

      variable v_used : unsigned(payload_mem_used_count'range);

   begin

      if rising_edge(CLK) then
         if RST = '1' then
            payload_mem_used_count <= (others => '0');
            payload_discard_words  <= (others => '0');
         else
            -- The discarded packet's words are released one cycle late (timing: keeps the
            -- 16-bit subtraction out of the increment/decrement path). Until then the used
            -- count is overestimated by that packet, which only delays will_fit.
            if payload_discard = '1' then
               payload_discard_words <= unsigned(rd_meta.payload_words);
            else
               payload_discard_words <= (others => '0');
            end if;

            v_used := payload_mem_used_count;

            if payload_mem_wr_en = '1' then
               v_used := v_used + 1;
            end if;

            -- Release one word when payload RAM read is issued
            if payload_mem_rd_en = '1' then
               v_used := v_used - 1;
            end if;

            -- Release entire packet when discarded
            v_used := v_used - resize(payload_discard_words, v_used'length);

            payload_mem_used_count <= v_used;
         end if;
      end if;

   end process payload_mem_used_count_proc;

   -- Payload RAM read logic
   payload_issue_comb : process (all) is

      variable v_occ_after : integer range 0 to 3;

   begin

      payload_can_issue <= '0';

      v_occ_after := to_integer(payload_buf_count);

      -- No credit is taken for an AXI pop in this clock: that would put m_axis_tready
      -- (combinational from the downstream FIFO level) in front of the RAM read address
      -- and the used-word counter (122.88 MHz timing on LimeSDR-USB). Conservative: a
      -- read is issued only when the 2-entry buffer has room without the pop, which still
      -- far exceeds the TX sample rate (at most one 128-bit word per few clocks).

      -- RAM data returning this clock consumes one buffer slot
      if payload_buf_push = '1' then
         v_occ_after := v_occ_after + 1;
      end if;

      if current_read_state = RD_READ_PAYLOAD then
         -- equivalent to payload_rd_req_cnt < rd_meta.payload_words (timing: zero test only)
         if payload_rd_left /= 0 then
            if v_occ_after < 2 then
               payload_can_issue <= '1';
            end if;
         end if;
      end if;

   end process payload_issue_comb;

   payload_mem_rd_en <= payload_can_issue;

   -- Payload read address and counters
   payload_mem_rd_addr_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if RST = '1' then
            payload_mem_rd_addr <= (others => '0');
            payload_mem_rd_en_d <= '0';

            payload_rd_req_cnt   <= (others => '0');
            payload_rd_left      <= (others => '0');
            payload_tx_remaining <= (others => '0');
         else
            -- Delay RAM read request by one clock to mark valid RAM output
            payload_mem_rd_en_d <= payload_mem_rd_en;

            -- Packet payload read start, either explicit pct_rd or automatic sync_dis
            if payload_read_start = '1' then
               payload_mem_rd_addr <= rd_meta.payload_addr_begin;
               payload_rd_req_cnt  <= (others => '0');
               payload_rd_left     <= unsigned(rd_meta.payload_words);

               -- Load number of words that must be accepted by m_axis.
               payload_tx_remaining <= unsigned(rd_meta.payload_words);
            else
               -- Issue payload RAM read
               -- RAM samples old payload_mem_rd_addr on this clock edge.
               if payload_mem_rd_en = '1' then
                  payload_mem_rd_addr <= payload_addr_next(payload_mem_rd_addr);
                  payload_rd_req_cnt  <= payload_rd_req_cnt + 1;
                  payload_rd_left     <= payload_rd_left - 1;
               end if;

               -- Downstream accepted one AXI word.
               if current_read_state = RD_READ_PAYLOAD and m_axis_handshake = '1' then
                  if payload_tx_remaining /= 0 then
                     payload_tx_remaining <= payload_tx_remaining - 1;
                  end if;
               end if;
            end if;

            if current_read_state = RD_DONE then
               payload_rd_req_cnt   <= (others => '0');
               payload_rd_left      <= (others => '0');
               payload_tx_remaining <= (others => '0');
            end if;
         end if;
      end if;

   end process payload_mem_rd_addr_proc;

   -- ----------------------------------------------------------------------------
   -- Packet Write logic
   -- ----------------------------------------------------------------------------

   -- Helper signals
   s_axis_handshake <= S_AXIS_TVALID and s_axis_tready_reg;

   -- Packet store State machine
   store_fsm_f : process (CLK) is
   begin

      if rising_edge(CLK) then
         if (RST = '1') then
            current_store_state <= ST_IDLE;
         else
            current_store_state <= next_store_state;
         end if;
      end if;

   end process store_fsm_f;

   -- Packet store state machine combo
   store_fsm : process (all) is
   begin

      next_store_state <= current_store_state;

      case current_store_state is

         when ST_IDLE =>                                   -- state
            next_store_state <= ST_WAIT_HEADER;

         when ST_WAIT_HEADER =>

            if s_axis_handshake = '1' then
               next_store_state <= ST_CHECK_PAYLOAD_LENGTH;
            end if;

         when ST_CHECK_PAYLOAD_LENGTH =>

            if store_pckt_payload_will_fit = '1' and store_check_wait = '0' then
               if unsigned(wr_meta.payload_words) = 0 then -- zero length payload should not be allowed from host, but just in case
                  next_store_state <= ST_STORE_META;
               else
                  next_store_state <= ST_STORE_PAYLOAD;
               end if;
            end if;

         when ST_STORE_PAYLOAD =>

            if s_axis_handshake = '1' then
               -- equivalent to store_cnt >= payload_words - 1 (timing: zero test only)
               if store_left = 0 then
                  next_store_state <= ST_STORE_META;
               end if;
            end if;

         when ST_STORE_META =>
            next_store_state <= ST_WAIT_HEADER;

         when others =>
            next_store_state <= ST_IDLE;

      end case;

   end process store_fsm;

   s_axis_tready_reg_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if RST = '1' then
            s_axis_tready_reg <= '0';
         -- Using next_store_state intentionally to deassert s_axis_tready
         -- immediately after the last payload word.
         elsif next_store_state = ST_WAIT_HEADER and meta_mem_full = '0' then
            s_axis_tready_reg <= '1';
         elsif next_store_state = ST_STORE_PAYLOAD then
            s_axis_tready_reg <= '1';
         else
            s_axis_tready_reg <= '0';
         end if;
      end if;

   end process s_axis_tready_reg_proc;

   store_cnt_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if RST = '1' then
            store_cnt  <= (others => '0');
            store_left <= (others => '0');
         else
            -- Loaded every cycle outside ST_STORE_PAYLOAD; on the edge that enters
            -- ST_STORE_PAYLOAD (earliest the 2nd ST_CHECK_PAYLOAD_LENGTH cycle)
            -- wr_payload_last already holds the new packet's payload_words - 1.
            if current_store_state /= ST_STORE_PAYLOAD then
               store_left <= wr_payload_last;
            elsif s_axis_handshake = '1' then
               store_left <= store_left - 1;
            end if;

            if current_store_state = ST_STORE_PAYLOAD then
               if s_axis_handshake = '1' then
                  store_cnt <= store_cnt + 1;
               else
                  store_cnt <= store_cnt;
               end if;
            else
               store_cnt <= (others => '0');
            end if;
         end if;
      end if;

   end process store_cnt_proc;

   -- Storing wr metadata in temp register
   wr_meta_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if RST = '1' then
            wr_meta.payload_addr_begin <= (others => '0');
            wr_meta.sync_dis           <= '0';
            wr_meta.payload_words      <= (others => '0');
            wr_meta.sample_nr          <= (others => '0');
         else
            if current_store_state = ST_WAIT_HEADER and s_axis_handshake = '1' then
               wr_meta.payload_addr_begin <= payload_mem_wr_addr;
               wr_meta.sync_dis           <= S_AXIS_TDATA(4);
               -- Payload size is in bytes. Stored in  23 downto 8 range. Dividing by 16 to get payload in words
               wr_meta.payload_words <= "0000" & S_AXIS_TDATA(23 downto 12);
               wr_meta.sample_nr     <= S_AXIS_TDATA(127 downto 64);
            end if;
         end if;
      end if;

   end process wr_meta_proc;

   -- ----------------------------------------------------------------------------
   -- Packet Read logic
   -- ----------------------------------------------------------------------------

   payload_discard <= '1' when current_read_state = RD_META_CHECK and
                               rd_meta_valid = '1' and
                               rd_meta.sync_dis = '0' and
                               PCT_CLR = '1' else
                      '0';

   payload_last_word <= '1' when payload_tx_remaining = 1 else
                        '0';

   payload_is_empty <= '1' when unsigned(rd_meta.payload_words) = 0 else
                       '0';

   -- Buffering threshold capping: clamp requested values to the configured buffer dimensions.
   -- Note: this alone does not guarantee the thresholds are reachable (payload RAM may fill up
   -- before g_MAX_PACKETS packets are stored); store_blocked below handles that case.
   pct_buff_cnt_capped <= to_unsigned(g_MAX_PACKETS - 1, meta_mem_used_count'length)
                          when unsigned(PCT_BUFF_CNT) > (g_MAX_PACKETS - 1) else
                          resize(unsigned(PCT_BUFF_CNT), meta_mem_used_count'length);

   payload_buff_cnt_capped <= to_unsigned(g_MAX_FIFO_WORDS, payload_mem_used_count'length)
                              when unsigned(PAYLOAD_BUFF_CNT) > g_MAX_FIFO_WORDS else
                              resize(unsigned(PAYLOAD_BUFF_CNT), payload_mem_used_count'length);

   -- Write side is stalled: no free metadata slot, or the next packet's payload does not fit.
   -- While the head packet is held, occupancy can only grow until this point, so once the writer
   -- is stalled no further buffering is possible and the start thresholds must be released.
   store_blocked <= '1' when (current_store_state = ST_WAIT_HEADER          and meta_mem_full = '1') or
                             (current_store_state = ST_CHECK_PAYLOAD_LENGTH and store_check_wait = '0' and store_pckt_payload_will_fit = '0') else
                    '0';

   -- Stream start buffering for sync_dis packets:
   -- Once stream has started, enough extra packets and payload words are accumulated,
   -- or the buffer cannot accept more data, allow sync_dis packets to stream automatically.
   -- Registered (one cycle later start of a sync_dis stream; removes the
   -- payload_buff_cnt/pct_buff_cnt compare from the payload read-address path).
   sync_dis_buff_ready_comb <= '1' when sync_dis_stream_started = '1' or
                                        store_blocked = '1' or
                                        (
                                  meta_mem_used_count >= pct_buff_cnt_capped and
                                  (payload_buff_cnt_capped = 0 or payload_mem_used_count >= payload_buff_cnt_capped)
                               ) else
                               '0';

   sync_dis_buff_ready_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if RST = '1' then
            sync_dis_buff_ready <= '0';
         else
            sync_dis_buff_ready <= sync_dis_buff_ready_comb;
         end if;
      end if;

   end process sync_dis_buff_ready_proc;

   sync_dis_stream_started_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if RST = '1' then
            sync_dis_stream_started <= '0';
         else
            if current_read_state = RD_META_CHECK and payload_read_start = '1' and rd_meta.sync_dis = '1' then
               sync_dis_stream_started <= '1';
            end if;
         end if;
      end if;

   end process sync_dis_stream_started_proc;

   -- Intended behavior for payload read:
   --    sync_dis = 0, pct_clr = 1:
   --    discard packet
   --
   --    sync_dis = 0, pct_rd = 1, pct_clr = 0:
   --    stream packet
   --
   --    sync_dis = 1:
   --    auto-stream packet, regardless of pct_rd/pct_clr (gated by stream start buffering)
   payload_read_start <= '1' when current_read_state = RD_META_CHECK and
                                  rd_meta_valid = '1' and
                                  (
                            (rd_meta.sync_dis = '1' and sync_dis_buff_ready = '1') or
                            (rd_meta.sync_dis = '0' and PCT_CLR = '0' and PCT_RD = '1')
                         ) else
                         '0';

   -- Packet read State machine
   read_fsm_f : process (CLK) is
   begin

      if rising_edge(CLK) then
         if (RST = '1') then
            current_read_state <= RD_IDLE;
         else
            current_read_state <= next_read_state;
         end if;
      end if;

   end process read_fsm_f;

   -- Packet read state machine combo
   read_fsm : process (all) is
   begin

      next_read_state <= current_read_state;

      case current_read_state is

         when RD_IDLE => -- state

            if rd_meta_valid = '1' then
               next_read_state <= RD_META_CHECK;
            end if;

         when RD_META_CHECK =>

            if payload_discard = '1' then
               next_read_state <= RD_DONE;
            elsif payload_read_start = '1' then
               if payload_is_empty = '1' then
                  next_read_state <= RD_DONE;
               else
                  next_read_state <= RD_READ_PAYLOAD;
               end if;
            end if;

         when RD_READ_PAYLOAD =>

            if payload_last_word = '1' and m_axis_handshake = '1' then
               next_read_state <= RD_DONE;
            end if;

         when RD_DONE =>
            next_read_state <= RD_IDLE;

         when others =>
            next_read_state <= RD_IDLE;

      end case;

   end process read_fsm;

   rd_meta_pop <= '1' when current_read_state = RD_DONE else
                  '0';

   rd_meta_valid_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if RST = '1' then
            rd_meta_valid   <= '0';
            rd_meta_pending <= '0';

            rd_meta.payload_addr_begin <= (others => '0');
            rd_meta.sync_dis           <= '0';
            rd_meta.payload_words      <= (others => '0');
            rd_meta.sample_nr          <= (others => '0');
         else
            -- Issue metadata RAM read
            if meta_mem_rd_en = '1' then
               rd_meta_pending <= '1';
            -- One-cycle RAM latency: data is valid while rd_meta_pending was high
            elsif rd_meta_pending = '1' then
               rd_meta_pending <= '0';
            end if;

            -- Capture metadata after RAM latency
            if rd_meta_pending = '1' then
               rd_meta       <= unpack_meta(meta_mem_rd_data);
               rd_meta_valid <= '1';
            end if;

            -- Clear current metadata when packet is consumed/discarded
            if rd_meta_pop = '1' then
               rd_meta_valid <= '0';
            end if;
         end if;
      end if;

   end process rd_meta_valid_proc;

   -- ----------------------------------------------------------------------------
   -- m_axis handling
   -- ----------------------------------------------------------------------------
   m_axis_tdata_int  <= payload_buf0;
   m_axis_tvalid_int <= '1' when payload_buf_count /= "00" else
                        '0';

   m_axis_handshake <= m_axis_tvalid_int and M_AXIS_TREADY;

   payload_axis_pop <= m_axis_handshake;

   -- payload_mem_rd_data is valid one clock after payload_mem_rd_en
   payload_buf_push <= payload_mem_rd_en_d;

   -- 2-entry AXI output buffer
   payload_buf0_proc : process (CLK) is

      variable v_buf0  : std_logic_vector(c_AXIS_DATA_WIDTH - 1 downto 0);
      variable v_buf1  : std_logic_vector(c_AXIS_DATA_WIDTH - 1 downto 0);
      variable v_count : integer range 0 to 2;

   begin

      if rising_edge(CLK) then
         if RST = '1' then
            payload_buf0      <= (others => '0');
            payload_buf1      <= (others => '0');
            payload_buf_count <= (others => '0');
         else
            v_buf0  := payload_buf0;
            v_buf1  := payload_buf1;
            v_count := to_integer(payload_buf_count);

            -- Pop accepted AXI word
            if payload_axis_pop = '1' then
               if v_count = 2 then
                  v_buf0 := v_buf1;
               end if;

               if v_count > 0 then
                  v_count := v_count - 1;
               end if;
            end if;

            -- Push newly returned RAM word
            if payload_buf_push = '1' then
               if v_count = 0 then
                  v_buf0 := payload_mem_rd_data;
               elsif v_count = 1 then
                  v_buf1 := payload_mem_rd_data;
               end if;

               if v_count < 2 then
                  v_count := v_count + 1;
               end if;
            end if;

            -- Safety clear after packet completion or discard
            if current_read_state = RD_DONE then
               v_count := 0;
            end if;

            payload_buf0      <= v_buf0;
            payload_buf1      <= v_buf1;
            payload_buf_count <= to_unsigned(v_count, payload_buf_count'length);
         end if;
      end if;

   end process payload_buf0_proc;

   -- ----------------------------------------------------------------------------
   -- Output assignment
   -- ----------------------------------------------------------------------------
   S_AXIS_TREADY <= s_axis_tready_reg;

   -- pct_valid is not asserted when sync_dis is set in the packet header;
   -- the packet is automatically read in this case.
   -- Since rd_meta_valid becomes in RD_IDLE state it is also checked with RD_META_CHECK
   -- to allow issue pct_read when timestamps are equal instead of waiting on next cycle
   PCT_VALID  <= '1' when (current_read_state = RD_META_CHECK or current_read_state = RD_IDLE) and
                          rd_meta_valid = '1' and
                          rd_meta.sync_dis = '0' else
                 '0';
   PCT_HEADER <= reconstruct_header(rd_meta);

   M_AXIS_TDATA  <= m_axis_tdata_int;
   M_AXIS_TVALID <= m_axis_tvalid_int;

   DEBUG_PACKETS_AVAIL    <= std_logic_vector(meta_mem_used_count);
   DEBUG_PACKETS_RESERVED <= std_logic_vector(meta_mem_reserved_count);

   with current_store_state select debug_store_state <=
      "000" when ST_IDLE,
      "001" when ST_WAIT_HEADER,
      "010" when ST_CHECK_PAYLOAD_LENGTH,
      "011" when ST_STORE_PAYLOAD,
      "100" when ST_STORE_META,
      "111" when others;

   with current_read_state select debug_read_state <=
      "00" when RD_IDLE,
      "01" when RD_META_CHECK,
      "10" when RD_READ_PAYLOAD,
      "11" when RD_DONE;

   DEBUG_PAYLOAD_USED     <= std_logic_vector(payload_mem_used_count);
   DEBUG_PAYLOAD_WILL_FIT <= store_pckt_payload_will_fit;

end architecture rtl;
