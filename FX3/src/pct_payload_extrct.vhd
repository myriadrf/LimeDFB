-- ----------------------------------------------------------------------------
-- FILE:   pct_payload_extrct.vhd
-- DESCRIPTION:  extracts only data payload from stream packet
-- DATE:  June 17, 2016
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity pct_payload_extrct is
   generic (
      g_DATA_W         : integer := 32;
      g_HEADER_SIZE    : integer := 16;  -- pct header size in bytes
      g_PCT_SIZE       : integer := 4096 -- pct size in bytes
   );
   port (
      -- input ports
      CLK                : in    std_logic;
      RESET_N            : in    std_logic;
      PCT_DATA           : in    std_logic_vector(g_DATA_W - 1 downto 0);
      PCT_WR             : in    std_logic;
      PCT_PAYLOAD_DATA   : out   std_logic_vector(g_DATA_W - 1 downto 0);
      PCT_PAYLOAD_VALID  : out   std_logic;
      PCT_PAYLOAD_DEST   : out   std_logic_vector(1 downto 0)

   -- output ports
   );
end entity pct_payload_extrct;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of pct_payload_extrct is

   -- declare signals,  components here
   signal wr_cnt             : unsigned (15 downto 0);

   signal hdr_payload_reg    : std_logic_vector(g_DATA_W - 1 downto 0);

   signal payload_dest_reg   : std_logic_vector(1 downto 0);
   signal payload_size_reg   : std_logic_vector(15 downto 0);
   -- last word index of the packet, registered: (payload_size + header_size)*8/data_w - 1.
   -- It is computed from the header word captured at wr_cnt = 0 and is not used before
   -- wr_cnt = 4 (payload valid) or the end of the packet (wr_cnt wrap); the combinational
   -- version fed the FIFO write enable and was a failing sys-clock path.
   signal last_word_reg      : unsigned(16 downto 0);
   signal payload_valid_int  : std_logic;

begin

   -- ----------------------------------------------------------------------------
   -- Pcket write operation counter
   -- ----------------------------------------------------------------------------
   wr_cnt_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         wr_cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if PCT_WR = '1' then
            if wr_cnt < last_word_reg then
               wr_cnt <= wr_cnt + 1;
            else
               wr_cnt <= (others => '0');
            end if;
         else
            wr_cnt <= wr_cnt;
         end if;
      end if;

   end process wr_cnt_proc;

   -- ----------------------------------------------------------------------------
   -- to capture header values
   -- ----------------------------------------------------------------------------
   hdr_payload_reg_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         hdr_payload_reg <= (others => '1');
      elsif (CLK'event and CLK = '1') then
         if wr_cnt = 0 and PCT_WR = '1' then
            hdr_payload_reg <= PCT_DATA;
         else
            hdr_payload_reg <= hdr_payload_reg;
         end if;
      end if;

   end process hdr_payload_reg_proc;

   payload_dest_reg <= hdr_payload_reg(6 downto 5);
   payload_size_reg <= hdr_payload_reg(23 downto 8);

   last_word_reg_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         -- same value as derived from the reset header (all ones)
         last_word_reg <= to_unsigned((65535 + g_HEADER_SIZE) * 8 / g_DATA_W - 1, last_word_reg'length);
      elsif (CLK'event and CLK = '1') then
         last_word_reg <= to_unsigned((to_integer(unsigned(payload_size_reg)) + g_HEADER_SIZE) * 8 / g_DATA_W - 1, last_word_reg'length);
      end if;

   end process last_word_reg_proc;

   -- ----------------------------------------------------------------------------
   -- payload_wr signal process
   -- ----------------------------------------------------------------------------
   payload_valid_int_proc : process (wr_cnt, last_word_reg, PCT_WR) is
   begin

      if wr_cnt > 3 and wr_cnt <= last_word_reg then
         payload_valid_int <= PCT_WR;
      else
         payload_valid_int <= '0';
      end if;

   end process payload_valid_int_proc;

   -- registered outputs (one cycle latency; there is no back-pressure on this stream)
   pct_payload_valid_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         PCT_PAYLOAD_VALID <= '0';
         PCT_PAYLOAD_DATA  <= (others => '0');
         PCT_PAYLOAD_DEST  <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         PCT_PAYLOAD_VALID <= payload_valid_int;
         PCT_PAYLOAD_DATA  <= PCT_DATA;
         PCT_PAYLOAD_DEST  <= payload_dest_reg;
      end if;

   end process pct_payload_valid_proc;

end architecture arch;






