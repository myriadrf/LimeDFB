-- ----------------------------------------------------------------------------
-- FILE:          vctcxo_tamer_log.vhd
-- DESCRIPTION:   VCTCXO tamer data logger with uart module interface
-- DATE:          2:47 PM Wednesday, March 21, 2018
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.string_pkg.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity vctcxo_tamer_log is
   port (
      CLK                  : in    std_logic;
      RESET_N              : in    std_logic;

      IRQ                  : in    std_logic;
      -- Data to log
      PPS_1S_ERROR_V       : in    std_logic;
      PPS_1S_ERROR         : in    std_logic_vector(31 downto 0);
      PPS_10S_ERROR_V      : in    std_logic;
      PPS_10S_ERROR        : in    std_logic_vector(31 downto 0);
      PPS_100S_ERROR_V     : in    std_logic;
      PPS_100S_ERROR       : in    std_logic_vector(31 downto 0);

      PPS_100S_COUNT_V     : in    std_logic;

      -- To uart module
      UART_DATA_IN         : out   std_logic_vector(7 downto 0);
      UART_DATA_IN_STB     : out   std_logic;
      UART_DATA_IN_ACK     : in    std_logic
   );
end entity vctcxo_tamer_log;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of vctcxo_tamer_log is

   -- declare signals,  components here
   constant c_COMMA                 : std_logic_vector(7 downto 0) := x"2C";
   constant c_CR                    : std_logic_vector(7 downto 0) := x"0D";
   constant c_LF                    : std_logic_vector(7 downto 0) := x"0A";
   constant c_MESSAGE_BYTES         : integer                      := 38;
   constant c_NMEA_START_CHAR_POS   : integer                      := 38;
   constant c_NMEA_START_CHAR_LENGT : integer                      := 1;
   constant c_CRC_POS               : integer                      := 33;

   signal shift_en                  : std_logic;
   signal ack_cnt                   : unsigned(7 downto 0);

   signal data_reg                  : std_logic_vector(c_MESSAGE_BYTES * 8 - 1 downto 0);
   signal iista_message_reg         : std_logic_vector(c_MESSAGE_BYTES * 8 - 1 downto 0);
   alias  a_iista_start             : std_logic_vector( 7 downto 0) is iista_message_reg(303 downto 296);
   alias  a_iista_tid_sid           : std_logic_vector(39 downto 0) is iista_message_reg(295 downto 256);
   alias  a_iista_d0_sep            : std_logic_vector( 7 downto 0) is iista_message_reg(255 downto 248);
   alias  a_iista_d0                : std_logic_vector(63 downto 0) is iista_message_reg(247 downto 184);
   alias  a_iista_d1_sep            : std_logic_vector( 7 downto 0) is iista_message_reg(183 downto 176);
   alias  a_iista_d1                : std_logic_vector(63 downto 0) is iista_message_reg(175 downto 112);
   alias  a_iista_d2_sep            : std_logic_vector( 7 downto 0) is iista_message_reg(111 downto 104);
   alias  a_iista_d2                : std_logic_vector(63 downto 0) is iista_message_reg(103 downto 40);
   alias  a_iista_crc_sep           : std_logic_vector( 7 downto 0) is iista_message_reg( 39 downto 32);
   alias  a_iista_crc               : std_logic_vector(15 downto 0) is iista_message_reg( 31 downto 16);
   alias  a_iista_end               : std_logic_vector(15 downto 0) is iista_message_reg( 15 downto 0);
   signal data_reg_leftmost_byte    : std_logic_vector(7 downto 0);

   type t_STATE is (IDLE, CAPTURE_MESSAGE, CALC_CRC, SET_STB, STB_ACK);

   signal current_state, next_state : t_STATE;

   signal irq_reg                   : std_logic;

   signal crc_cnt                   : unsigned(7 downto 0);
   signal crc                       : std_logic_vector(7 downto 0);

   constant c_ZERO_32B_VECTOR       : std_logic_vector(31 downto 0) := x"00000000";

   signal pps_100s_count_v_reg      : std_logic;

begin

   -- Input register for irq
   irq_reg_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         irq_reg              <= '0';
         pps_100s_count_v_reg <= '0';
      elsif rising_edge(CLK) then
         irq_reg              <= IRQ;
         pps_100s_count_v_reg <= PPS_100S_COUNT_V;
      end if;

   end process irq_reg_proc;

   a_iista_start_proc : process (CLK) is
   begin

      if (CLK'event and CLK = '1') then
         if IRQ = '1' and irq_reg = '0' then
            a_IISTA_START   <= str_to_slv("$");
            a_IISTA_TID_SID <= str_to_slv("IIERR");
            a_IISTA_D0_SEP  <= str_to_slv(",");
            a_IISTA_D1_SEP  <= str_to_slv(",");
            a_IISTA_D2_SEP  <= str_to_slv(",");
            a_IISTA_CRC_SEP <= str_to_slv("*");
            a_IISTA_CRC     <= str_to_slv("00");
            a_IISTA_END     <= c_CR & c_LF;
         elsif PPS_100S_COUNT_V = '1' and pps_100s_count_v_reg = '0' and current_state = IDLE then
            a_IISTA_START   <= str_to_slv("$");
            a_IISTA_TID_SID <= str_to_slv("IISTA");
            a_IISTA_D0_SEP  <= str_to_slv(",");
            a_IISTA_D1_SEP  <= str_to_slv(",");
            a_IISTA_D2_SEP  <= str_to_slv(",");
            a_IISTA_CRC_SEP <= str_to_slv("*");
            a_IISTA_CRC     <= str_to_slv("00");
            a_IISTA_END     <= c_CR & c_LF;
         end if;
      end if;

   end process a_iista_start_proc;

   a_iista_d0_proc : process (CLK) is
   begin

      if (CLK'event and CLK = '1') then
         if IRQ = '1' and irq_reg = '0' and PPS_1S_ERROR_V = '0'  then
            a_IISTA_D0 <= conv_slv_to_char(c_ZERO_32B_VECTOR);
         elsif (IRQ = '1' and irq_reg = '0' and PPS_1S_ERROR_V = '1') or (PPS_100S_COUNT_V = '1' and pps_100s_count_v_reg = '0' and current_state = IDLE) then
            a_IISTA_D0 <= conv_slv_to_char(PPS_1S_ERROR);
         end if;
      end if;

   end process a_iista_d0_proc;

   a_iista_d1_proc : process (CLK) is
   begin

      if (CLK'event and CLK = '1') then
         if IRQ = '1' and irq_reg = '0' and (PPS_1S_ERROR_V = '1' or PPS_10S_ERROR_V = '0') then
            a_IISTA_D1 <= conv_slv_to_char(c_ZERO_32B_VECTOR);
         elsif (IRQ = '1' and irq_reg = '0' and PPS_10S_ERROR_V = '1') or (PPS_100S_COUNT_V = '1' and pps_100s_count_v_reg = '0' and current_state = IDLE) then
            a_IISTA_D1 <= conv_slv_to_char(PPS_10S_ERROR);
         end if;
      end if;

   end process a_iista_d1_proc;

   a_iista_d2_proc : process (CLK) is
   begin

      if (CLK'event and CLK = '1') then
         if IRQ = '1' and irq_reg = '0' and (PPS_1S_ERROR_V = '1' or PPS_10S_ERROR_V = '1' or PPS_100S_ERROR_V = '0') then
            a_IISTA_D2 <= conv_slv_to_char(c_ZERO_32B_VECTOR);
         elsif (IRQ = '1' and irq_reg = '0' and PPS_100S_ERROR_V = '1') or (PPS_100S_COUNT_V = '1' and pps_100s_count_v_reg = '0' and current_state = IDLE) then
            a_IISTA_D2 <= conv_slv_to_char(PPS_100S_ERROR);
         end if;
      end if;

   end process a_iista_d2_proc;

   -- Capture all characters to one array on rising edge of irq
   data_reg_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         data_reg <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if current_state = CAPTURE_MESSAGE then
            data_reg <= iista_message_reg;
         elsif shift_en = '1' then
            if ack_cnt = c_CRC_POS then
               -- Adding calculated CRC and CR LF characters
               data_reg(data_reg'left downto data_reg'left - 31) <= conv_slv_to_char(crc) & c_CR & c_LF;
            else
               data_reg <= data_reg(data_reg'left - 8 downto 0) & x"00";
            end if;
         else
            data_reg <= data_reg;
         end if;
      end if;

   end process data_reg_proc;

   data_reg_leftmost_byte <= data_reg(data_reg'left downto data_reg'left - 7);

   -- Calculate CRC
   crc_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         crc <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if current_state = IDLE then
            crc <= (others => '0');
         -- Start $ charackter is not included into CRC. CRC is being calculated until CRC character position
         elsif current_state = STB_ACK and data_reg_leftmost_byte /= x"24" and ack_cnt < c_CRC_POS then
            crc <= crc xor data_reg_leftmost_byte;
         else
            crc <= crc;
         end if;
      end if;

   end process crc_proc;

   -- Count ack signal from UART
   ack_cnt_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         ack_cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if current_state = STB_ACK then
            ack_cnt <= ack_cnt + 1;
         elsif current_state = IDLE then
            ack_cnt <= (others => '0');
         else
            ack_cnt <= ack_cnt;
         end if;
      end if;

   end process ack_cnt_proc;

   -- ----------------------------------------------------------------------------
   -- state machine
   -- ----------------------------------------------------------------------------
   fsm_f : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         current_state <= IDLE;
      elsif (CLK'event and CLK = '1') then
         current_state <= next_state;
      end if;

   end process fsm_f;

   -- ----------------------------------------------------------------------------
   -- state machine combo
   -- ----------------------------------------------------------------------------
   fsm : process (all) is
   begin

      next_state <= current_state;

      case current_state is

         when IDLE =>         -- idle state waiting for capture enable

            if (IRQ = '1' and irq_reg = '0') or (PPS_100S_COUNT_V = '1' and pps_100s_count_v_reg = '0') then
               next_state <= CAPTURE_MESSAGE;
            else
               next_state <= IDLE;
            end if;

         when CAPTURE_MESSAGE =>
            next_state <= SET_STB;

         when SET_STB =>      -- send one character

            if UART_DATA_IN_ACK = '1' then
               next_state <= STB_ACK;
            else
               next_state <= SET_STB;
            end if;

         when STB_ACK =>      -- check if this is last character

            if ack_cnt < c_MESSAGE_BYTES - 1 then
               next_state <= SET_STB;
            else
               next_state <= IDLE;
            end if;

         when others =>
            next_state <= IDLE;

      end case;

   end process fsm;

   -- Generate UART stb signal
   uart_data_in_stb_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         UART_DATA_IN_STB <= '0';
      elsif (CLK'event and CLK = '1') then
         -- if current_state = set_stb AND uart_data_in_ack= '0' then
         if current_state = SET_STB then
            UART_DATA_IN_STB <= '1';
         else
            UART_DATA_IN_STB <= '0';
         end if;
      end if;

   end process uart_data_in_stb_proc;

   -- Enable signal for data_reg shift register
   shift_en <= '1' when current_state = STB_ACK else
               '0';

   -- ----------------------------------------------------------------------------
   -- Output ports
   -- ----------------------------------------------------------------------------
   UART_DATA_IN <= data_reg(data_reg'left downto data_reg'left - 7);

end architecture arch;


