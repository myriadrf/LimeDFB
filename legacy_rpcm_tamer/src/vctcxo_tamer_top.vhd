-- ----------------------------------------------------------------------------
-- FILE:          vctcxo_tamer_top.vhd
-- DESCRIPTION:   describe file
-- DATE:          Jan 27, 2016
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity vctcxo_tamer_top is
   generic (
      g_BAUDRATE : integer := 9600
   );
   port (
      -- Physical VCXO tamer Interface
      TUNE_REF                : in    std_logic;
      VCTCXO_CLOCK            : in    std_logic;
      CLK100                  : in    std_logic;
      RESET_N                 : in    std_logic;
      -- UART
      UART_RX                 : in    std_logic;
      UART_TX                 : out   std_logic
   );
end entity vctcxo_tamer_top;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of vctcxo_tamer_top is

   -- declare signals,  components here

   -- USB serial
   signal usb_serial_reset_out        : std_logic;
   signal usb_serial_rx               : std_logic;
   signal usb_serial_tx               : std_logic;

   signal uart_data_stream_in_ack_int : std_logic;

   -- NMEA parser
   signal iiena_valid                 : std_logic;
   signal iiena_en                    : std_logic;
   signal iirst_valid                 : std_logic;
   signal iirst_cnt                   : std_logic;
   signal iiirq_valid                 : std_logic;
   signal iiirq_en                    : std_logic;
   signal iiirq_rst                   : std_logic;
   signal iicfg_valid                 : std_logic;
   signal iicfg_1s_target             : std_logic_vector(31 downto 0);
   signal iicfg_1s_tol                : std_logic_vector(31 downto 0);
   signal iicfg_10s_target            : std_logic_vector(31 downto 0);
   signal iicfg_10s_tol               : std_logic_vector(31 downto 0);
   signal iicfg_100s_target           : std_logic_vector(31 downto 0);
   signal iicfg_100s_tol              : std_logic_vector(31 downto 0);

   -- MM bus
   signal mm_rd_req                   : std_logic;
   signal mm_wr_req                   : std_logic;
   signal mm_addr                     : std_logic_vector(7 downto 0);
   signal mm_wr_data                  : std_logic_vector(7 downto 0);
   signal mm_rd_data                  : std_logic_vector(7 downto 0);
   signal mm_rd_datav                 : std_logic;
   signal mm_wait_req                 : std_logic;
   signal mm_irq                      : std_logic;

   signal pps_1s_error_v              : std_logic;
   signal pps_1s_error                : std_logic_vector(31 downto 0);
   signal pps_10s_error_v             : std_logic;
   signal pps_10s_error               : std_logic_vector(31 downto 0);
   signal pps_100s_error_v            : std_logic;
   signal pps_100s_error              : std_logic_vector(31 downto 0);

   signal pps_1s_count_v              : std_logic;
   signal pps_10s_count_v             : std_logic;
   signal pps_100s_count_v            : std_logic;

   signal uart_data_stream_in         : std_logic_vector(7 downto 0);
   signal uart_data_stream_in_stb     : std_logic;
   signal uart_data_stream_in_ack     : std_logic;

   signal uart_data_stream_out        : std_logic_vector(7 downto 0);
   signal uart_data_stream_out_stb    : std_logic;
   signal uart_data_stream_out_ack    : std_logic;

   attribute mark_debug : string;
   attribute mark_debug of uart_data_stream_out     : signal is "TRUE";
   attribute mark_debug of uart_data_stream_out_stb : signal is "TRUE";
   attribute mark_debug of uart_data_stream_out_ack : signal is "TRUE";

   attribute mark_debug of uart_data_stream_in     : signal is "TRUE";
   attribute mark_debug of uart_data_stream_in_stb : signal is "TRUE";
   attribute mark_debug of uart_data_stream_in_ack : signal is "TRUE";

   attribute mark_debug of mm_rd_req   : signal is "TRUE";
   attribute mark_debug of mm_wr_req   : signal is "TRUE";
   attribute mark_debug of mm_addr     : signal is "TRUE";
   attribute mark_debug of mm_wr_data  : signal is "TRUE";
   attribute mark_debug of mm_rd_data  : signal is "TRUE";
   attribute mark_debug of mm_rd_datav : signal is "TRUE";
   attribute mark_debug of mm_wait_req : signal is "TRUE";
   attribute mark_debug of mm_irq      : signal is "TRUE";

   attribute mark_debug of tune_ref : signal is "TRUE";

   attribute mark_debug of pps_1s_error     : signal is "TRUE";
   attribute mark_debug of pps_10s_error    : signal is "TRUE";
   attribute mark_debug of pps_100s_error   : signal is "TRUE";
   attribute mark_debug of pps_1s_count_v   : signal is "TRUE";
   attribute mark_debug of pps_10s_count_v  : signal is "TRUE";
   attribute mark_debug of pps_100s_count_v : signal is "TRUE";

   attribute mark_debug of iiena_valid       : signal is "TRUE";
   attribute mark_debug of iiena_en          : signal is "TRUE";
   attribute mark_debug of iicfg_valid       : signal is "TRUE";
   attribute mark_debug of iicfg_1s_target   : signal is "TRUE";
   attribute mark_debug of iicfg_1s_tol      : signal is "TRUE";
   attribute mark_debug of iicfg_10s_target  : signal is "TRUE";
   attribute mark_debug of iicfg_10s_tol     : signal is "TRUE";
   attribute mark_debug of iicfg_100s_target : signal is "TRUE";
   attribute mark_debug of iicfg_100s_tol    : signal is "TRUE";

   attribute mark_debug of iirst_valid : signal is "TRUE";
   attribute mark_debug of iirst_cnt   : signal is "TRUE";
   attribute mark_debug of iiirq_valid : signal is "TRUE";
   attribute mark_debug of iiirq_en    : signal is "TRUE";
   attribute mark_debug of iiirq_rst   : signal is "TRUE";

begin

   -- Process to acknowledge incoming serial DATA
   uart_data_stream_in_ack_proc : process (CLK100) is
   begin

      if (CLK100'event and CLK100 = '1') then
         if uart_data_stream_in_stb = '1' and uart_data_stream_in_ack = '0' then
            uart_data_stream_in_ack <= '1';
         else
            uart_data_stream_in_ack <= '0';
         end if;
      end if;

   end process uart_data_stream_in_ack_proc;

   inst_nmea_parser : entity work.nmea_parser
      port map (
         CLK     => CLK100,
         RESET_N => RESET_N,
         DATA    => uart_data_stream_in,                                 -- NMEA data character
         DATA_V  => uart_data_stream_in_stb AND uart_data_stream_in_ack, -- NMEA data valid
         -- Parsed NMEA sentences (ASCII format)
         IIENA_VALID => iiena_valid,
         IIENA_EN    => iiena_en,

         IIRST_VALID => iirst_valid,
         IIRST_CNT   => iirst_cnt,
         IIIRQ_VALID => iiirq_valid,
         IIIRQ_EN    => iiirq_en,
         IIIRQ_RST   => iiirq_rst,

         IICFG_VALID       => iicfg_valid,
         IICFG_1S_TARGET   => iicfg_1s_target,
         IICFG_1S_TOL      => iicfg_1s_tol,
         IICFG_10S_TARGET  => iicfg_10s_target,
         IICFG_10S_TOL     => iicfg_10s_tol,
         IICFG_100S_TARGET => iicfg_100s_target,
         IICFG_100S_TOL    => iicfg_100s_tol
      );

   inst_nmea_mm_driver : entity work.nmea_mm_driver
      port map (
         CLK     => CLK100,
         RESET_N => RESET_N,

         MM_RD_REQ   => mm_rd_req,
         MM_WR_REQ   => mm_wr_req,
         MM_ADDR     => mm_addr,
         MM_WR_DATA  => mm_wr_data,
         MM_RD_DATA  => mm_rd_data,
         MM_RD_DATAV => mm_rd_datav,
         MM_WAIT_REQ => mm_wait_req,

         MM_IRQ => mm_irq,

         IIENA_VALID => iiena_valid,
         IIENA_EN    => iiena_en,

         IIRST_VALID => iirst_valid,
         IIRST_CNT   => iirst_cnt,
         IIIRQ_VALID => iiirq_valid,
         IIIRQ_EN    => iiirq_en,
         IIIRQ_RST   => iiirq_rst

      );

   -- ----------------------------------------------------------------------------
   -- vctcxo_tamer instance
   -- ----------------------------------------------------------------------------
   inst0_vctcxo_tamer : entity work.vctcxo_tamer
      port map (
         -- Physical Interface
         TUNE_REF     => TUNE_REF,
         VCTCXO_CLOCK => VCTCXO_CLOCK,
         -- Avalon-MM Interface
         MM_CLOCK    => CLK100,
         MM_RESET    => NOT RESET_N,
         MM_RD_REQ   => mm_rd_req,
         MM_WR_REQ   => mm_wr_req,
         MM_ADDR     => mm_addr,
         MM_WR_DATA  => mm_wr_data,
         MM_RD_DATA  => mm_rd_data,
         MM_RD_DATAV => mm_rd_datav,
         MM_WAIT_REQ => mm_wait_req,
         -- Avalon Interrupts
         MM_IRQ => mm_irq,

         PPS_1S_TARGET      => iicfg_1s_target,
         PPS_1S_ERROR_TOL   => iicfg_1s_tol,
         PPS_10S_TARGET     => iicfg_10s_target,
         PPS_10S_ERROR_TOL  => iicfg_10s_tol,
         PPS_100S_TARGET    => iicfg_100s_target,
         PPS_100S_ERROR_TOL => iicfg_100s_tol,

         -- Status registers
         PPS_1S_ERROR_V   => pps_1s_error_v,
         PPS_1S_ERROR     => pps_1s_error,
         PPS_10S_ERROR_V  => pps_10s_error_v,
         PPS_10S_ERROR    => pps_10s_error,
         PPS_100S_ERROR_V => pps_100s_error_v,
         PPS_100S_ERROR   => pps_100s_error,
         ACCURACY         => open,
         STATE            => open,
         DAC_TUNED_VAL    => open,
         PPS_1S_COUNT_V   => pps_1s_count_v,
         PPS_10S_COUNT_V  => pps_10s_count_v,
         PPS_100S_COUNT_V => pps_100s_count_v
      );

   inst_vctcxo_tamer_log : entity work.vctcxo_tamer_log
      port map (
         CLK     => CLK100,
         RESET_N => RESET_N,

         IRQ => mm_irq,
         -- Data to log
         PPS_1S_ERROR_V   => pps_1s_error_v,
         PPS_1S_ERROR     => pps_1s_error,
         PPS_10S_ERROR_V  => pps_10s_error_v,
         PPS_10S_ERROR    => pps_10s_error,
         PPS_100S_ERROR_V => pps_100s_error_v,
         PPS_100S_ERROR   => pps_100s_error,

         PPS_100S_COUNT_V => pps_100s_count_v,

         -- To uart module
         UART_DATA_IN     => uart_data_stream_out,
         UART_DATA_IN_STB => uart_data_stream_out_stb,
         UART_DATA_IN_ACK => uart_data_stream_out_ack

      );

   inst_uart : entity work.uart
      generic map (
         g_BAUD_RATE => g_BAUDRATE,
         -- Input Clock frequency in Hz
         g_CLOCK_FREQUENCY => 100000000
      )
      port map (
         -- System Clock
         CLOCK => CLK100,
         -- High-Active Asynchronous Reset
         RESET               => NOT RESET_N,
         DATA_STREAM_IN      => uart_data_stream_out,
         DATA_STREAM_IN_STB  => uart_data_stream_out_stb,
         DATA_STREAM_IN_ACK  => uart_data_stream_out_ack,
         DATA_STREAM_OUT     => uart_data_stream_in,
         DATA_STREAM_OUT_STB => uart_data_stream_in_stb,
         DATA_STREAM_OUT_ACK => uart_data_stream_in_ack,
         TX                  => UART_TX,
         RX                  => UART_RX
      );

-- ----------------------------------------------------------------------------
-- output ports
-- ----------------------------------------------------------------------------

end architecture arch;


