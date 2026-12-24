-- ----------------------------------------------------------------------------
-- FILE:   slaveFIFO5b.vhd
-- DESCRIPTION:  Slave FIFO interface in 5bit addres mode for USB3.0 device (CYUSB301X)
-- DATE:  Oct 07, 2016
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity slavefifo5b is
   generic (
      g_NUM_OF_SOCKETS          : integer := 1;
      g_DATA_WIDTH              : integer := 32;                -- when data_width is changed to 16b, socketx_wrusedw_size and
      -- socketx_rdusedw_size has to be doubled to maintain same size
      g_DATA_DMA_SIZE           : integer := 1024;              -- data endpoint dma size in bytes
      g_CONTROL_DMA_SIZE        : integer := 1024;              -- control endpoint dma size in bytes
      g_DATA_PCT_SIZE           : integer := 1024;              -- packet size in bytes
      g_CONTROL_PCT_SIZE        : integer := 64;                -- packet size in bytes, should be less then max dma size
      g_SOCKET0_WRUSEDW_SIZE    : integer := 11;
      g_SOCKET0_RDUSEDW_SIZE    : integer := 10;
      g_SOCKET1_WRUSEDW_SIZE    : integer := 11;
      g_SOCKET1_RDUSEDW_SIZE    : integer := 10;
      g_SOCKET2_WRUSEDW_SIZE    : integer := 11;
      g_SOCKET2_RDUSEDW_SIZE    : integer := 10;
      g_SOCKET3_WRUSEDW_SIZE    : integer := 11;
      g_SOCKET3_RDUSEDW_SIZE    : integer := 10;
      g_SOCKET0_MAX_WRWORDS_INT : integer;
      g_SOCKET1_MAX_WRWORDS_INT : integer;
      g_SOCKET2_MAX_WRWORDS_INT : integer;
      g_SOCKET3_MAX_WRWORDS_INT : integer;
      -- 0: poll all four threads every round (original behaviour).
      -- N>0: skip the FPGA->PC control thread (EP8F) while its FIFO holds no packet,
      --      and poll the PC->FPGA control thread (EP0F) only every N-th round
      --      (saves the ~9-cycle flag-latency visit of each idle control thread).
      g_CTRL_POLL_SKIP          : integer := 0;
      -- 0: off. N>0: once the PC->FPGA data thread (socket 0) has found the FX3 empty
      --    (flagA low) on 64 consecutive visits, poll it only every N-th round; the
      --    first data read restores normal polling. A streaming TX can not trigger it
      --    (64 empty rounds is far beyond any TX buffer), visits that end on a full
      --    FPGA TX buffer do not count as empty.
      g_DATA_OUT_IDLE_SKIP      : integer := 0
   );
   port (
      RESET_N                 : in    std_logic;                         -- input reset active low
      CLK                     : in    std_logic;                         -- input clk 100 Mhz
      CLK_OUT                 : out   std_logic;                         -- output clk 100 Mhz
      USB_SPEED               : in    std_logic;                         -- USB3.0 - 1, USB2.0 - 0
      SLCS                    : out   std_logic;                         -- output chip select
      FDATA                   : inout std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      FADDR                   : out   std_logic_vector(4 downto 0);      -- output fifo address
      SLRD                    : out   std_logic;                         -- output read select
      SLOE                    : out   std_logic;                         -- output output enable select
      SLWR                    : out   std_logic;                         -- output write select

      FLAGA                   : in    std_logic;
      FLAGB                   : in    std_logic;
      FLAGC                   : in    std_logic;                         -- Not used in 5bit addres mode
      FLAGD                   : in    std_logic;                         -- Not used in 5bit addres mode

      PKTEND                  : out   std_logic;                         -- output pkt end
      EPSWITCH                : out   std_logic;

      -- socket 0 (configured to read data from it PC->FPGA)
      SOCKET0_FIFO_RESET_N    : in    std_logic;
      SOCKET0_FIFO_DATA       : out   std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      SOCKET0_FIFO_Q          : in    std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      SOCKET0_FIFO_WRUSEDW    : in    std_logic_vector(g_SOCKET0_WRUSEDW_SIZE - 1 downto 0);
      SOCKET0_FIFO_RDUSEDW    : in    std_logic_vector(g_SOCKET0_RDUSEDW_SIZE - 1 downto 0);
      SOCKET0_FIFO_WR         : out   std_logic;
      SOCKET0_FIFO_RD         : out   std_logic;

      -- socket 1 (configured to read control data from it PC->FPGA)
      SOCKET1_FIFO_RESET_N    : in    std_logic;
      SOCKET1_FIFO_DATA       : out   std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      SOCKET1_FIFO_Q          : in    std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      SOCKET1_FIFO_WRUSEDW    : in    std_logic_vector(g_SOCKET1_WRUSEDW_SIZE - 1 downto 0);
      SOCKET1_FIFO_RDUSEDW    : in    std_logic_vector(g_SOCKET1_RDUSEDW_SIZE - 1 downto 0);
      SOCKET1_FIFO_WR         : out   std_logic;
      SOCKET1_FIFO_RD         : out   std_logic;

      -- socket 2 (configured to write data to it FPGA->PC)
      SOCKET2_FIFO_DATA       : out   std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      SOCKET2_FIFO_Q          : in    std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      SOCKET2_FIFO_WRUSEDW    : in    std_logic_vector(g_SOCKET2_WRUSEDW_SIZE - 1 downto 0);
      SOCKET2_FIFO_RDUSEDW    : in    std_logic_vector(g_SOCKET2_RDUSEDW_SIZE - 1 downto 0);
      SOCKET2_FIFO_WR         : out   std_logic;
      SOCKET2_FIFO_RD         : out   std_logic;

      -- socket 3 (configured to write control data to it FPGA->PC)
      SOCKET3_FIFO_DATA       : out   std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      SOCKET3_FIFO_Q          : in    std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      SOCKET3_FIFO_WRUSEDW    : in    std_logic_vector(g_SOCKET3_WRUSEDW_SIZE - 1 downto 0);
      SOCKET3_FIFO_RDUSEDW    : in    std_logic_vector(g_SOCKET3_RDUSEDW_SIZE - 1 downto 0);
      SOCKET3_FIFO_WR         : out   std_logic;
      SOCKET3_FIFO_RD         : out   std_logic;
      GPIF_BUSY               : out   std_logic
   );
end entity slavefifo5b;

architecture arch of slavefifo5b is

   -- stream IN fsm

   type t_STATES is (
      IDLE, PREP_THREAD_ADDR, WAIT_DMA_RDY, WAIT_FLG_LATENCY,
      PREP_SOCKET_ADDR, WAIT_SOCKET_DELAY, PREP_WR_ADDR, ASSERT_EPSWITCH,
      WAIT_VALID_FLAG, WAIT_FLAGA, WAIT_FLAGB, STREAM_OUT_READ, STREAM_IN_IDLE,
      STREAM_IN_WAIT_FLAGB, STREAM_IN_WRITE, STREAM_IN_PKTEND, STREAM_IN_WRITE_WR_DELAY, STREAM_OUT_READ_RD_AND_OE_DELAY,
      STREAM_OUT_READ_OE_DELAY
   );

   signal current_state, next_state  : t_STATES;

   signal stream_in_cnt              : unsigned(31 downto 0);

   signal slwr_streamin_n            : std_logic;
   signal slwr_streamin_n_d          : std_logic;
   signal slrd_streamout_n           : std_logic;
   signal slrd_streamout_n_d         : std_logic;
   signal slrd_streamout_n_d1        : std_logic;
   signal pktend_streamin_n          : std_logic;
   signal flaga_d                    : std_logic;
   signal flagb_d                    : std_logic;
   signal flagc_d                    : std_logic;
   signal flagd_d                    : std_logic;
   signal sloe_stream_n              : std_logic;

   type t_SOCKET_ARRAY is array (0 to 7) of std_logic_vector(2 downto 0);

   type t_THREAD_ARRAY is array (0 to 3) of std_logic_vector(1 downto 0);

   signal socket_array_thread0       : t_SOCKET_ARRAY;
   signal socket_array_thread1       : t_SOCKET_ARRAY;
   signal socket_array_thread2       : t_SOCKET_ARRAY;
   signal socket_array_thread3       : t_SOCKET_ARRAY;

   signal array_of_threads           : t_THREAD_ARRAY;

   signal thread_addr_cnt            : unsigned(1 downto 0);
   signal skip_thread                : std_logic;
   signal ctrl_out_div_cnt           : unsigned(7 downto 0);
   signal ep01_empty_cnt             : unsigned(6 downto 0);
   signal ep01_backoff               : std_logic;
   signal data_out_div_cnt           : unsigned(7 downto 0);
   signal thread_addr_reg            : std_logic_vector(1 downto 0);
   signal socket_addr_cnt            : unsigned (2 downto 0);
   signal socket_addr_reg            : std_logic_vector(2 downto 0);
   signal wait_flaga_cnt             : unsigned (7 downto 0);
   signal assert_cnt                 : unsigned (7 downto 0);

   signal ddr_clk_out                : std_logic_vector(0 downto 0);

   signal flg_latency_cnt            : unsigned(4 downto 0);

   signal faddr_reg                  : std_logic_vector(4 downto 0);

   signal thread0_socket_reg         : std_logic_vector(2 downto 0);
   signal thread1_socket_reg         : std_logic_vector(2 downto 0);
   signal thread2_socket_reg         : std_logic_vector(2 downto 0);
   signal thread3_socket_reg         : std_logic_vector(2 downto 0);
   signal rd_wr                      : std_logic_vector(31 downto 0);
   signal socket_type                : std_logic_vector(31 downto 0);
   signal socket_fifo_wr             : std_logic;
   signal socket_fifo_rd             : std_logic;
   signal socket_fifo_rdy            : std_logic_vector(31 downto 0);
   signal socket_fifo_q              : std_logic_vector(g_DATA_WIDTH - 1 downto 0);

   signal socket0_fifo_rdy           : std_logic;
   signal socket0_max_wrwords        : unsigned(g_SOCKET0_WRUSEDW_SIZE - 1 downto 0);
   signal socket0_fifo_reserve       : unsigned(g_SOCKET0_WRUSEDW_SIZE - 1 downto 0);
   signal socket0_fifo_wr_watermark  : unsigned(g_SOCKET0_WRUSEDW_SIZE - 1 downto 0);
   signal socket0_fifo_rd_watermark  : unsigned(g_SOCKET0_RDUSEDW_SIZE - 1 downto 0);

   signal socket1_fifo_rdy           : std_logic;
   signal socket1_max_wrwords        : unsigned(g_SOCKET1_WRUSEDW_SIZE - 1 downto 0);
   signal socket1_fifo_reserve       : unsigned(g_SOCKET1_WRUSEDW_SIZE - 1 downto 0);
   signal socket1_fifo_wr_watermark  : unsigned(g_SOCKET1_WRUSEDW_SIZE - 1 downto 0);
   signal socket1_fifo_rd_watermark  : unsigned(g_SOCKET1_RDUSEDW_SIZE - 1 downto 0);

   signal socket2_fifo_rdy           : std_logic;
   signal socket2_max_wrwords        : unsigned(g_SOCKET2_WRUSEDW_SIZE - 1 downto 0);
   signal socket2_fifo_reserve       : unsigned(g_SOCKET2_WRUSEDW_SIZE - 1 downto 0);
   signal socket2_fifo_wr_watermark  : unsigned(g_SOCKET2_WRUSEDW_SIZE - 1 downto 0);
   signal socket2_fifo_rd_watermark  : unsigned(g_SOCKET2_RDUSEDW_SIZE - 1 downto 0);

   signal socket3_fifo_rdy           : std_logic;
   signal socket3_max_wrwords        : unsigned(g_SOCKET3_WRUSEDW_SIZE - 1 downto 0);
   signal socket3_fifo_reserve       : unsigned(g_SOCKET3_WRUSEDW_SIZE - 1 downto 0);
   signal socket3_fifo_wr_watermark  : unsigned(g_SOCKET3_WRUSEDW_SIZE - 1 downto 0);
   signal socket3_fifo_rd_watermark  : unsigned(g_SOCKET3_RDUSEDW_SIZE - 1 downto 0);

   signal rd_oe_delay_cnt            : unsigned(1 downto 0);
   signal oe_delay_cnt               : unsigned(1 downto 0);

   signal slrd_cnt                   : unsigned(15 downto 0);
   signal slwr_cnt                   : unsigned(15 downto 0);

   attribute noprune : boolean;
   attribute noprune of slrd_cnt : signal is true;
   attribute noprune of slwr_cnt : signal is true;

   signal max_control_pct_cnt        : unsigned(15 downto 0);
   signal max_data_pct_cnt           : unsigned(15 downto 0);

   attribute noprune of max_data_pct_cnt : signal is true;

   constant c_USB2DIV                : integer := 1024 / 512;

begin -- architecture begining

   -- Physical sockets accesing order
   socket_array_thread0 <= ("000", "100", "001", "101", "010", "110", "011", "111");
   socket_array_thread1 <= ("000", "100", "001", "101", "010", "110", "011", "111");
   socket_array_thread2 <= ("000", "100", "001", "101", "010", "110", "011", "111");
   socket_array_thread3 <= ("000", "100", "001", "101", "010", "110", "011", "111");
   -- Threads accesing order
   array_of_threads <= ("00", "01", "10", "11");
   -- Define to which of logical sockets write operation (PC->FPGA)can be issued. (with logical '1')
   rd_wr <= "00000000000000000000000000001100";
   -- Define which of logical sockets are for control. (with logical '1')
   socket_type <= "00000000000000000000000000001010";

   -- to determine socket0 watermarks and when socket is ready
   socket0_max_wrwords <= to_unsigned(g_SOCKET0_MAX_WRWORDS_INT, g_SOCKET0_WRUSEDW_SIZE);

   socket0_fifo_reserve <= to_unsigned((g_DATA_PCT_SIZE * 8) / g_DATA_WIDTH, socket0_fifo_reserve'length) when (socket_type(0) = '0' and USB_SPEED = '1') else
                           to_unsigned((g_DATA_PCT_SIZE * 8) / g_DATA_WIDTH / c_USB2DIV, socket0_fifo_reserve'length) when (socket_type(0) = '0' and USB_SPEED = '0') else
                           to_unsigned((g_CONTROL_PCT_SIZE * 8) / g_DATA_WIDTH, socket0_fifo_reserve'length);

   socket0_fifo_rd_watermark <= to_unsigned((g_DATA_PCT_SIZE * 8) / g_DATA_WIDTH, socket0_fifo_rd_watermark'length) when (socket_type(0) = '0' and USB_SPEED = '1') else
                                to_unsigned((g_DATA_PCT_SIZE * 8) / g_DATA_WIDTH / c_USB2DIV, socket0_fifo_rd_watermark'length) when (socket_type(0) = '0' and USB_SPEED = '0') else
                                to_unsigned((g_CONTROL_PCT_SIZE * 8) / g_DATA_WIDTH, socket0_fifo_rd_watermark'length);

   socket0_fifo_wr_watermark <= socket0_max_wrwords - socket0_fifo_reserve;

   socket0_fifo_rdy <= '1' when (rd_wr(0) = '0' and
                                   SOCKET0_FIFO_RESET_N = '1' and
                                   unsigned(SOCKET0_FIFO_WRUSEDW) <= socket0_fifo_wr_watermark) else
                       '1' when (rd_wr(0) = '1' and
                                   SOCKET0_FIFO_RESET_N = '1' and
                                   unsigned(SOCKET0_FIFO_RDUSEDW) >= socket0_fifo_rd_watermark) else
                       '0';

   -- to determine socket1 watermarks and when socket is ready
   socket1_max_wrwords <= to_unsigned(g_SOCKET1_MAX_WRWORDS_INT, g_SOCKET1_WRUSEDW_SIZE);

   socket1_fifo_reserve <= to_unsigned((g_DATA_PCT_SIZE * 8) / g_DATA_WIDTH, socket1_fifo_reserve'length) when (socket_type(1) = '0' and USB_SPEED = '1') else
                           to_unsigned((g_DATA_PCT_SIZE * 8) / g_DATA_WIDTH / c_USB2DIV, socket1_fifo_reserve'length) when (socket_type(1) = '0' and USB_SPEED = '0') else
                           to_unsigned((g_CONTROL_PCT_SIZE * 8) / g_DATA_WIDTH, socket1_fifo_reserve'length);

   socket1_fifo_rd_watermark <= to_unsigned((g_DATA_PCT_SIZE * 8) / g_DATA_WIDTH, socket1_fifo_rd_watermark'length) when (socket_type(1) = '0' and USB_SPEED = '1') else
                                to_unsigned((g_DATA_PCT_SIZE * 8) / g_DATA_WIDTH / c_USB2DIV, socket1_fifo_rd_watermark'length) when (socket_type(1) = '0' and USB_SPEED = '0') else
                                to_unsigned((g_CONTROL_PCT_SIZE * 8) / g_DATA_WIDTH, socket1_fifo_rd_watermark'length);

   socket1_fifo_wr_watermark <= socket1_max_wrwords - socket1_fifo_reserve;

   socket1_fifo_rdy <= '1' when (rd_wr(1) = '0' and
                                   SOCKET1_FIFO_RESET_N = '1' and
                                   unsigned(SOCKET1_FIFO_WRUSEDW) <= socket1_fifo_wr_watermark) else
                       '1' when (rd_wr(1) = '1' and
                                   SOCKET1_FIFO_RESET_N = '1' and
                                   unsigned(SOCKET1_FIFO_RDUSEDW) >= socket1_fifo_rd_watermark) else
                       '0';

   -- to determine socket2 watermarks and when socket is ready
   socket2_max_wrwords <= to_unsigned(g_SOCKET2_MAX_WRWORDS_INT, g_SOCKET2_WRUSEDW_SIZE);

   socket2_fifo_reserve <= to_unsigned((g_DATA_PCT_SIZE * 8) / g_DATA_WIDTH, socket2_fifo_reserve'length) when (socket_type(2) = '0' and USB_SPEED = '1') else
                           to_unsigned((g_DATA_PCT_SIZE * 8) / g_DATA_WIDTH / c_USB2DIV, socket2_fifo_reserve'length) when (socket_type(2) = '0' and USB_SPEED = '0') else
                           to_unsigned((g_CONTROL_PCT_SIZE * 8) / g_DATA_WIDTH, socket2_fifo_reserve'length);

   socket2_fifo_rd_watermark <= to_unsigned((g_DATA_PCT_SIZE * 8) / g_DATA_WIDTH, socket2_fifo_rd_watermark'length) when (socket_type(2) = '0' and USB_SPEED = '1') else
                                to_unsigned((g_DATA_PCT_SIZE * 8) / g_DATA_WIDTH / c_USB2DIV, socket2_fifo_rd_watermark'length) when (socket_type(2) = '0' and USB_SPEED = '0') else
                                to_unsigned((g_CONTROL_PCT_SIZE * 8) / g_DATA_WIDTH, socket2_fifo_rd_watermark'length);

   socket2_fifo_wr_watermark <= socket2_max_wrwords - socket2_fifo_reserve;

   socket2_fifo_rdy <= '1' when (rd_wr(2) = '0' and unsigned(SOCKET2_FIFO_WRUSEDW) <= socket2_fifo_wr_watermark) else
                       '1' when (rd_wr(2) = '1' and unsigned(SOCKET2_FIFO_RDUSEDW) >= socket2_fifo_rd_watermark) else
                       '0';

   -- to determine socket3 watermarks and when socket is ready
   socket3_max_wrwords <= to_unsigned(g_SOCKET3_MAX_WRWORDS_INT, g_SOCKET3_WRUSEDW_SIZE);

   socket3_fifo_reserve <= to_unsigned((g_DATA_PCT_SIZE * 8) / g_DATA_WIDTH, socket3_fifo_reserve'length) when (socket_type(3) = '0' and USB_SPEED = '1') else
                           to_unsigned((g_DATA_PCT_SIZE * 8) / g_DATA_WIDTH / c_USB2DIV, socket3_fifo_reserve'length) when (socket_type(3) = '0' and USB_SPEED = '0') else
                           to_unsigned((g_CONTROL_PCT_SIZE * 8) / g_DATA_WIDTH, socket3_fifo_reserve'length);

   socket3_fifo_rd_watermark <= to_unsigned((g_DATA_PCT_SIZE * 8) / g_DATA_WIDTH, socket3_fifo_rd_watermark'length) when (socket_type(3) = '0' and USB_SPEED = '1') else
                                to_unsigned((g_DATA_PCT_SIZE * 8) / g_DATA_WIDTH / c_USB2DIV, socket3_fifo_rd_watermark'length) when (socket_type(3) = '0' and USB_SPEED = '0') else
                                to_unsigned((g_CONTROL_PCT_SIZE * 8) / g_DATA_WIDTH, socket3_fifo_rd_watermark'length);

   socket3_fifo_wr_watermark <= socket3_max_wrwords - socket3_fifo_reserve;

   socket3_fifo_rdy <= '1' when (rd_wr(3) = '0' and unsigned(SOCKET3_FIFO_WRUSEDW) <= socket3_fifo_wr_watermark) else
                       '1' when (rd_wr(3) = '1' and unsigned(SOCKET3_FIFO_RDUSEDW) >= socket3_fifo_rd_watermark) else
                       '0';

   socket_fifo_rdy <= x"0000000" & socket3_fifo_rdy & socket2_fifo_rdy & socket1_fifo_rdy & socket0_fifo_rdy;

   CLK_OUT <= CLK;

   -- output signal asignments
   -- slrd   <= slrd_streamOUT_n;
   SLWR <= slwr_streamin_n_d;

   SLOE   <= sloe_stream_n;
   PKTEND <= pktend_streamin_n;
   SLCS   <= '0';

   slrd_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         SLRD <= '1';
      elsif (CLK'event and CLK = '1') then
         SLRD <= slrd_streamout_n;
      end if;

   end process slrd_proc;

   GPIF_BUSY <= (not slrd_streamout_n) or (not slwr_streamin_n_d);

   -- To determine size for DMA transfers depending on USB speed (USB3.0 or USB2.0)
   max_control_pct_cnt_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         max_control_pct_cnt <= to_unsigned(g_CONTROL_PCT_SIZE * 8 / g_DATA_WIDTH, max_control_pct_cnt'length);
         max_data_pct_cnt    <= to_unsigned(g_DATA_PCT_SIZE * 8 / g_DATA_WIDTH, max_data_pct_cnt'length) - 2;
      elsif (CLK'event and CLK = '1') then
         if USB_SPEED = '1' then
            max_control_pct_cnt <= to_unsigned(g_CONTROL_PCT_SIZE * 8 / g_DATA_WIDTH, max_control_pct_cnt'length);
            max_data_pct_cnt    <= to_unsigned(g_DATA_PCT_SIZE * 8 / g_DATA_WIDTH, max_data_pct_cnt'length) - 2;
         else
            if g_CONTROL_PCT_SIZE < g_CONTROL_DMA_SIZE then
               max_control_pct_cnt <= to_unsigned(g_CONTROL_PCT_SIZE * 8 / g_DATA_WIDTH, max_control_pct_cnt'length);
            else
               max_control_pct_cnt <= to_unsigned(g_CONTROL_PCT_SIZE * 8 / g_DATA_WIDTH / c_USB2DIV, max_control_pct_cnt'length);
            end if;
            max_data_pct_cnt <= to_unsigned(g_DATA_PCT_SIZE * 8 / g_DATA_WIDTH / c_USB2DIV, max_data_pct_cnt'length) - 2;
         end if;
      end if;

   end process max_control_pct_cnt_proc;

   sloe_stream_n_proc : process (current_state) is
   begin

      if ((current_state = STREAM_OUT_READ) or
          (current_state = STREAM_OUT_READ_RD_AND_OE_DELAY) or
          (current_state = STREAM_OUT_READ_OE_DELAY)) then
         sloe_stream_n <= '0';
      else
         sloe_stream_n <= '1';
      end if;

   end process sloe_stream_n_proc;

   slwr_streamin_n_d_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         slwr_streamin_n_d <= '1';
      elsif (CLK'event and CLK = '1') then
         slwr_streamin_n_d <= slwr_streamin_n;
      end if;

   end process slwr_streamin_n_d_proc;

   slwr_streamin_n_proc : process (current_state) is
   begin

      if (current_state = STREAM_IN_WRITE) then
         slwr_streamin_n <= '0';
      else
         slwr_streamin_n <= '1';
      end if;

   end process slwr_streamin_n_proc;

   slrd_streamout_n_proc : process (current_state) is
   begin

      if ((current_state = STREAM_OUT_READ) or (current_state = STREAM_OUT_READ_RD_AND_OE_DELAY)) then
         slrd_streamout_n <= '0';
      else
         slrd_streamout_n <= '1';
      end if;

   end process slrd_streamout_n_proc;

   pktend_streamin_n_proc : process (current_state) is
   begin

      if ((current_state = STREAM_IN_PKTEND)) then
         pktend_streamin_n <= '0';
      else
         pktend_streamin_n <= '1';
      end if;

   end process pktend_streamin_n_proc;

   epswitch_proc : process (current_state) is
   begin

      if ((current_state = ASSERT_EPSWITCH or current_state = WAIT_DMA_RDY)) then
         EPSWITCH <= '0';
      else
         EPSWITCH <= '1';
      end if;

   end process epswitch_proc;

   slrd_streamout_n_d_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         slrd_streamout_n_d  <= '1';
         slrd_streamout_n_d1 <= '1';
         socket_fifo_wr      <= '0';
      elsif (CLK'event and CLK = '1') then
         slrd_streamout_n_d  <= slrd_streamout_n;
         slrd_streamout_n_d1 <= slrd_streamout_n_d;
         socket_fifo_wr      <= not slrd_streamout_n_d1;
      end if;

   end process slrd_streamout_n_d_proc;

   socket_fifo_rd_proc : process (current_state) is
   begin

      if ((current_state = STREAM_IN_WRITE)) then
         socket_fifo_rd <= '1';
      else
         socket_fifo_rd <= '0';
      end if;

   end process socket_fifo_rd_proc;

   socket_fifo_q_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         socket_fifo_q <= (others => '0');
      elsif (CLK'event and CLK = '1') then

         case faddr_reg is

            when "00000" =>
               socket_fifo_q <= SOCKET0_FIFO_Q;

            when "00001" =>
               socket_fifo_q <= SOCKET1_FIFO_Q;

            when "00010" =>
               socket_fifo_q <= SOCKET2_FIFO_Q;

            when "00011" =>
               socket_fifo_q <= SOCKET3_FIFO_Q;

            when others =>
               socket_fifo_q <= (others => '0');

         end case;

      end if;

   end process socket_fifo_q_proc;

   -- socket_fifo_q <= socket0_fifo_q when faddr_reg="00000" else
   --            socket1_fifo_q when faddr_reg="00001" else
   --            socket2_fifo_q when faddr_reg="00010" else
   --            socket3_fifo_q when faddr_reg="00011" else
   --            (others=>'0');

   fdata_proc : process (slwr_streamin_n_d, socket_fifo_q) is
   begin

      if (slwr_streamin_n_d = '0') then
         FDATA <= socket_fifo_q;
      else
         FDATA <= (others => 'Z');
      end if;

   end process fdata_proc;

   socket0_fifo_wr_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         SOCKET0_FIFO_WR <= '0';
         SOCKET1_FIFO_WR <= '0';
         SOCKET2_FIFO_WR <= '0';
         SOCKET3_FIFO_WR <= '0';
      elsif (CLK'event and CLK = '1') then
         if faddr_reg = "00000" then
            SOCKET0_FIFO_WR <= socket_fifo_wr;
         else
            SOCKET0_FIFO_WR <= '0';
         end if;

         if faddr_reg = "00001" then
            SOCKET1_FIFO_WR <= socket_fifo_wr;
         else
            SOCKET1_FIFO_WR <= '0';
         end if;

         if faddr_reg = "00010" then
            SOCKET2_FIFO_WR <= socket_fifo_wr;
         else
            SOCKET2_FIFO_WR <= '0';
         end if;

         if faddr_reg = "00011" then
            SOCKET3_FIFO_WR <= socket_fifo_wr;
         else
            SOCKET3_FIFO_WR <= '0';
         end if;
      end if;

   end process socket0_fifo_wr_proc;

   -- socket0_fifo_wr  <= socket_fifo_wr when faddr_reg = "00000" else '0';
   -- socket1_fifo_wr  <= socket_fifo_wr when faddr_reg = "00001" else '0';
   -- socket2_fifo_wr  <= socket_fifo_wr when faddr_reg = "00010" else '0';
   -- socket3_fifo_wr  <= socket_fifo_wr when faddr_reg = "00011" else '0';

   SOCKET0_FIFO_RD <= socket_fifo_rd when faddr_reg = "00000" else
                      '0';
   SOCKET1_FIFO_RD <= socket_fifo_rd when faddr_reg = "00001" else
                      '0';
   SOCKET2_FIFO_RD <= socket_fifo_rd when faddr_reg = "00010" else
                      '0';
   SOCKET3_FIFO_RD <= socket_fifo_rd when faddr_reg = "00011" else
                      '0';

   SOCKET0_FIFO_DATA <= FDATA(g_DATA_WIDTH - 1 downto 0);
   SOCKET1_FIFO_DATA <= FDATA(g_DATA_WIDTH - 1 downto 0);
   SOCKET2_FIFO_DATA <= FDATA(g_DATA_WIDTH - 1 downto 0);
   SOCKET3_FIFO_DATA <= FDATA(g_DATA_WIDTH - 1 downto 0);

   -- flopping the INPUTs flags
   flaga_d_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         flaga_d <= '0';
         flagb_d <= '0';
         flagc_d <= '0';
         flagd_d <= '0';
      elsif (CLK'event and CLK = '1') then
         flaga_d <= FLAGA;
         flagb_d <= FLAGB;
         flagc_d <= FLAGC;
         flagd_d <= FLAGD;
      end if;

   end process flaga_d_proc;

   -- counter to delay the read and output enable signal
   rd_oe_delay_cnt_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         rd_oe_delay_cnt <= "00";
      elsif (CLK'event and CLK = '1') then
         if (current_state = STREAM_OUT_READ) then
            rd_oe_delay_cnt <= "00";
         elsif ((current_state = STREAM_OUT_READ_RD_AND_OE_DELAY) and (rd_oe_delay_cnt > 0)) then
            rd_oe_delay_cnt <= rd_oe_delay_cnt - 1;
         else
            rd_oe_delay_cnt <= rd_oe_delay_cnt;
         end if;
      end if;

   end process rd_oe_delay_cnt_proc;

   -- Counter to delay the OUTPUT Enable(oe) signal
   oe_delay_cnt_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         oe_delay_cnt <= "00";
      elsif (CLK'event and CLK = '1') then
         if (current_state = STREAM_OUT_READ_RD_AND_OE_DELAY or current_state = IDLE) then
            oe_delay_cnt <= "11";
         -- oe_delay_cnt <= "01";
         elsif ((current_state = STREAM_OUT_READ_OE_DELAY) and (oe_delay_cnt > 0)) then
            oe_delay_cnt <= oe_delay_cnt - 1;
         else
            oe_delay_cnt <= oe_delay_cnt;
         end if;
      end if;

   end process oe_delay_cnt_proc;

   -- Counter to count read operations from FX3
   slrd_cnt_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         slrd_cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if (slrd_streamout_n = '0') then
            slrd_cnt <= slrd_cnt + 1;
         else
            slrd_cnt <= (others => '0');
         end if;
      end if;

   end process slrd_cnt_proc;

   -- counter to count write operations to FX3
   slwr_cnt_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         slwr_cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if (slwr_streamin_n_d = '0') then
            slwr_cnt <= slwr_cnt + 1;
         else
            slwr_cnt <= (others => '0');
         end if;
      end if;

   end process slwr_cnt_proc;

   -- there are 4 threads to switch
   thread_addr_cnt_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         thread_addr_cnt <= "00";
      elsif (CLK'event and CLK = '1') then
         if (current_state = PREP_THREAD_ADDR) or (current_state = IDLE and skip_thread = '1') then
            if thread_addr_cnt < 3 then
               thread_addr_cnt <= thread_addr_cnt + 1;
            else
               thread_addr_cnt <= "00";
            end if;
         else
            thread_addr_cnt <= thread_addr_cnt;
         end if;
      end if;

   end process thread_addr_cnt_proc;

   -- there are 8 sockets to switch (currently only first is used, switching to others not tested!)
   socket_addr_cnt_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         socket_addr_cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if (current_state = PREP_SOCKET_ADDR and faddr_reg(1 downto 0) = "11") then
            if socket_addr_cnt < 7 then
               socket_addr_cnt <= socket_addr_cnt + 1;
            else
               socket_addr_cnt <= (others => '0');
            end if;
         else
            socket_addr_cnt <= socket_addr_cnt;
         end if;
      end if;

   end process socket_addr_cnt_proc;

   -- to prepare logical socket addres
   faddr_reg_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         faddr_reg <= "00000";
      elsif (CLK'event and CLK = '1') then
         if current_state = PREP_THREAD_ADDR then
            if  array_of_threads(to_integer(thread_addr_cnt)) = "00" then
               faddr_reg(4 downto 2) <= thread0_socket_reg;
            elsif array_of_threads(to_integer(thread_addr_cnt)) = "01" then
               faddr_reg(4 downto 2) <= thread1_socket_reg;
            elsif array_of_threads(to_integer(thread_addr_cnt)) = "10" then
               faddr_reg(4 downto 2) <= thread2_socket_reg;
            else
               faddr_reg(4 downto 2) <= thread3_socket_reg;
            end if;
            faddr_reg(1 downto 0) <= array_of_threads(to_integer(thread_addr_cnt));
         elsif current_state = PREP_SOCKET_ADDR then
            faddr_reg(4 downto 2) <= socket_array_thread0(to_integer(socket_addr_cnt));
            faddr_reg(1 downto 0) <= faddr_reg(1 downto 0);
         else
            faddr_reg(4 downto 0) <= faddr_reg(4 downto 0);
         end if;
      end if;

   end process faddr_reg_proc;

   FADDR <= faddr_reg;

   -- when thread is swiched there is 3 cycle latency to valid flag, this counter is used to wait for it
   flg_latency_cnt_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         flg_latency_cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if current_state = WAIT_FLG_LATENCY then
            flg_latency_cnt <= flg_latency_cnt + 1;
         else
            flg_latency_cnt <= (others => '0');
         end if;
      end if;

   end process flg_latency_cnt_proc;

   -- when EPSWITCH# signal is used there is 68 cycle latency to valid flag, this counter is used to wait for it
   assert_cnt_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         assert_cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if current_state = ASSERT_EPSWITCH then
            assert_cnt <= assert_cnt + 1;
         else
            assert_cnt <= (others => '0');
         end if;
      end if;

   end process assert_cnt_proc;

   -- to remember last soscket address
   thread0_socket_reg_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         thread0_socket_reg <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if current_state = PREP_THREAD_ADDR and array_of_threads(to_integer(thread_addr_cnt)) = "00" then
            thread0_socket_reg <= socket_array_thread0(to_integer(socket_addr_cnt));
         else
            thread0_socket_reg <= thread0_socket_reg;
         end if;
      end if;

   end process thread0_socket_reg_proc;

   thread1_socket_reg_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         thread1_socket_reg <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if current_state = PREP_THREAD_ADDR and array_of_threads(to_integer(thread_addr_cnt)) = "01" then
            thread1_socket_reg <= socket_array_thread1(to_integer(socket_addr_cnt));
         else
            thread1_socket_reg <= thread1_socket_reg;
         end if;
      end if;

   end process thread1_socket_reg_proc;

   thread2_socket_reg_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         thread2_socket_reg <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if current_state = PREP_THREAD_ADDR and array_of_threads(to_integer(thread_addr_cnt)) = "10" then
            thread2_socket_reg <= socket_array_thread2(to_integer(socket_addr_cnt));
         else
            thread2_socket_reg <= thread2_socket_reg;
         end if;
      end if;

   end process thread2_socket_reg_proc;

   thread3_socket_reg_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         thread3_socket_reg <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if current_state = PREP_THREAD_ADDR and array_of_threads(to_integer(thread_addr_cnt)) = "11" then
            thread3_socket_reg <= socket_array_thread3(to_integer(socket_addr_cnt));
         else
            thread3_socket_reg <= thread3_socket_reg;
         end if;
      end if;

   end process thread3_socket_reg_proc;

   -- ----------------------------------------------------------------------------
   -- Idle control-thread poll skip (ctrl_poll_skip) and EP01 idle backoff (data_out_idle_skip).
   -- Logical socket = thread index here (socket_array_threadX(0) = "000", prep_socket_addr
   -- is never entered). The skip decision is taken in the idle state and costs one cycle.
   -- ----------------------------------------------------------------------------
   skip_thread <= '1' when g_CTRL_POLL_SKIP /= 0 and
                           socket_type(to_integer(thread_addr_cnt)) = '1' and
                           ((rd_wr(to_integer(thread_addr_cnt)) = '1' and socket_fifo_rdy(to_integer(thread_addr_cnt)) = '0') or
                     (rd_wr(to_integer(thread_addr_cnt)) = '0' and ctrl_out_div_cnt /= 0)) else
                  '1' when g_DATA_OUT_IDLE_SKIP /= 0 and thread_addr_cnt = 0 and
                           ep01_backoff = '1' and data_out_div_cnt /= 0 else
                  '0';

   -- EP01 idle backoff (data_out_idle_skip)
   ep01_backoff <= ep01_empty_cnt(6);   -- >= 64 consecutive empty visits

   ep01_empty_cnt_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         ep01_empty_cnt   <= (others => '0');
         data_out_div_cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if g_DATA_OUT_IDLE_SKIP /= 0 then
            if current_state = STREAM_OUT_READ and faddr_reg = "00000" then
               ep01_empty_cnt <= (others => '0');
            elsif current_state = WAIT_FLAGA and faddr_reg = "00000" and flaga_d = '0' and ep01_backoff = '0' then
               ep01_empty_cnt <= ep01_empty_cnt + 1;
            end if;
            if thread_addr_cnt = 0 then
               if current_state = IDLE and skip_thread = '1' then
                  data_out_div_cnt <= data_out_div_cnt - 1;
               elsif current_state = PREP_THREAD_ADDR then
                  data_out_div_cnt <= to_unsigned(g_DATA_OUT_IDLE_SKIP - 1, data_out_div_cnt'length);
               end if;
            end if;
         end if;
      end if;

   end process ep01_empty_cnt_proc;

   ctrl_out_div_cnt_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         ctrl_out_div_cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if g_CTRL_POLL_SKIP /= 0 and socket_type(to_integer(thread_addr_cnt)) = '1' and rd_wr(to_integer(thread_addr_cnt)) = '0' then
            if current_state = IDLE and skip_thread = '1' then
               ctrl_out_div_cnt <= ctrl_out_div_cnt - 1;
            elsif current_state = PREP_THREAD_ADDR then
               ctrl_out_div_cnt <= to_unsigned(g_CTRL_POLL_SKIP - 1, ctrl_out_div_cnt'length);
            end if;
         end if;
      end if;

   end process ctrl_out_div_cnt_proc;

   -- stream state machine
   stream_in_fsm_f : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         current_state <= IDLE;
      elsif (CLK'event and CLK = '1') then
         current_state <= next_state;
      end if;

   end process stream_in_fsm_f;

   -- Stream state machine combo
   stream_fsm : process (current_state, flaga_d, flagb_d, FLAGB, flg_latency_cnt, rd_wr, faddr_reg,
                         rd_oe_delay_cnt, oe_delay_cnt, slwr_cnt, socket_type,
                         max_control_pct_cnt, socket_fifo_rdy, skip_thread) is
   begin

      next_state <= current_state;

      case current_state is

         when IDLE =>

            if skip_thread = '1' then
               next_state <= IDLE;
            else
               next_state <= PREP_THREAD_ADDR;
            end if;

         when PREP_THREAD_ADDR =>
            next_state <= WAIT_FLG_LATENCY;

         when WAIT_FLG_LATENCY =>                -- wait for valid flag

            if flg_latency_cnt >= 4 then
               next_state <= WAIT_FLAGA;
            else
               next_state <= WAIT_FLG_LATENCY;
            end if;

         when WAIT_FLAGA =>                      -- wait when DMA buffer is ready

            if flaga_d = '1' then
               next_state <= WAIT_FLAGB;
            else
               next_state <= IDLE;
            end if;

         when WAIT_FLAGB =>                      -- wait when DMA buffer is ready and internal FPGA socket buffers are ready

            if flagb_d = '1' then
               if rd_wr(to_integer(unsigned(faddr_reg))) = '1' then
                  if socket_fifo_rdy(to_integer(unsigned(faddr_reg))) = '1' then
                     next_state <= STREAM_IN_WRITE;
                  else
                     next_state <= IDLE;
                  end if;
               else
                  if socket_fifo_rdy(to_integer(unsigned(faddr_reg))) = '1' then
                     next_state <= STREAM_OUT_READ;
                  else
                     next_state <= IDLE;
                  end if;
               end if;
            else
               next_state <= WAIT_FLAGB;
            end if;

         when STREAM_IN_WRITE =>                 -- execute write to FX3 (FPGA ->PC) operation, and terminate depending on socket type

            if (FLAGB = '0') then
               next_state <= IDLE;
            elsif (slwr_cnt = max_control_pct_cnt - 2 and socket_type(to_integer(unsigned(faddr_reg))) = '1') then
               next_state <= STREAM_IN_PKTEND;
            else
               next_state <= STREAM_IN_WRITE;
            end if;

         when STREAM_IN_PKTEND =>                -- short packet write is used when socket is configured as control socket
            next_state <= IDLE;

         when STREAM_IN_WRITE_WR_DELAY =>        -- write watermark words=2
            next_state <= IDLE;

         when STREAM_OUT_READ =>                 -- execute read operation from FX3 (PC->FPGA)

            if (flagb_d = '0') then
               -- next_state <= stream_out_read_rd_and_oe_delay;
               next_state <= STREAM_OUT_READ_OE_DELAY;
            else
               next_state <= STREAM_OUT_READ;
            end if;

         when STREAM_OUT_READ_RD_AND_OE_DELAY => -- read watermark words=3

            if (rd_oe_delay_cnt = "00") then
               next_state <= STREAM_OUT_READ_OE_DELAY;
            else
               next_state <= STREAM_OUT_READ_RD_AND_OE_DELAY;
            end if;

         when STREAM_OUT_READ_OE_DELAY =>

            if (oe_delay_cnt = "00") then
               next_state <= IDLE;
            else
               next_state <= STREAM_OUT_READ_OE_DELAY;
            end if;

         when others =>
            next_state <= IDLE;

      end case;

   end process stream_fsm;

end architecture arch;

