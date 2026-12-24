-- ----------------------------------------------------------------------------
-- FILE:          my_module.vhd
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

entity data_pkt is
   generic (
      g_PKT_HEADER_WIDTH   : integer := 128;
      g_DATA_DWIDTH        : integer := 128;
      g_AXIS_DWIDTH        : integer := 128
   );
   port (
      CLK            : in    std_logic;
      RESET_N        : in    std_logic;
      S_AXIS_TDATA   : in    std_logic_vector(g_AXIS_DWIDTH - 1 downto 0);
      S_AXIS_TLAST   : in    std_logic;
      S_AXIS_TREADY  : out   std_logic;
      S_AXIS_TVALID  : in    std_logic;
      M_AXIS_TDATA   : out   std_logic_vector(g_AXIS_DWIDTH - 1 downto 0);
      M_AXIS_TLAST   : out   std_logic;
      M_AXIS_TREADY  : in    std_logic;
      M_AXIS_TVALID  : out   std_logic
   );
end entity data_pkt;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of data_pkt is

   -- declare signals,  components here

   type t_TDATA_ARRAY is array (0 to 1) of std_logic_vector (g_AXIS_DWIDTH - 1 downto 0);

   signal tdata_reg                 : t_TDATA_ARRAY;

   type t_STATE is (IDLE, WR_HEADER, WR_DATA);

   signal current_state, next_state : t_STATE;

   signal m_axis_tlast_reg          : std_logic;
   signal s_axis_tready_reg         : std_logic;
   signal s_axis_valid_write        : std_logic;

   signal m_axis_tvalid_reg         : std_logic;
   signal m_axis_valid_write        : std_logic;

   signal s_axi_wr_cnt              : unsigned(3 downto 0);

   signal pending_slave_write_cnt   : unsigned(3 downto 0);

   signal pending_write             : std_logic;

   signal last_word                 : std_logic;

begin

   s_axis_valid_write <= S_AXIS_TVALID       and s_axis_tready_reg;
   m_axis_valid_write <= m_axis_tvalid_reg   and M_AXIS_TREADY;

   if_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         tdata_reg(0) <= x"AA550000000000000000000000000001";
         tdata_reg(1) <= (others => '0');
      elsif rising_edge(CLK) then
         if s_axis_valid_write = '1' then
            tdata_reg(0) <= S_AXIS_TDATA;
            tdata_reg(1) <= tdata_reg(0);
         elsif m_axis_valid_write = '1' and last_word = '1' then
            tdata_reg(0) <= x"AA550000000000000000000000000001";
            tdata_reg(1) <= tdata_reg(0);
         else
            tdata_reg <= tdata_reg;
         end if;
      end if;

   end process if_proc;

   pending_write_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         pending_write <= '0';
      elsif rising_edge(CLK) then
         if s_axis_valid_write = '1' then
            pending_write <= '1';
         elsif s_axis_valid_write = '0' and m_axis_valid_write = '1' then
            pending_write <= '0';
         else
            pending_write <= pending_write;
         end if;
      end if;

   end process pending_write_proc;

   pending_slave_write_cnt_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         pending_slave_write_cnt <= (others => '0');
      elsif rising_edge(CLK) then
         if s_axis_valid_write = '1' and m_axis_valid_write = '0' then
            pending_slave_write_cnt <= pending_slave_write_cnt + 1;
         elsif s_axis_valid_write = '0' and m_axis_valid_write = '1' then
            pending_slave_write_cnt <= pending_slave_write_cnt - 1;
         else
            pending_slave_write_cnt <= pending_slave_write_cnt;
         end if;
      end if;

   end process pending_slave_write_cnt_proc;

   last_word_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         last_word <= '0';
      elsif rising_edge(CLK) then
         if s_axis_valid_write = '1' and S_AXIS_TLAST = '1' then
            last_word <= '1';
         elsif m_axis_valid_write = '1' and last_word = '1' then
            last_word <= '0';
         else
            last_word <= last_word;
         end if;
      end if;

   end process last_word_proc;

   s_axis_tready_reg <= M_AXIS_TREADY and NOT last_word;
   m_axis_tvalid_reg <= S_AXIS_TVALID or last_word;

   m_axis_tlast_reg <= last_word;

   S_AXIS_TREADY <= s_axis_tready_reg;

   M_AXIS_TLAST  <= m_axis_tlast_reg;
   M_AXIS_TVALID <= m_axis_tvalid_reg;
   M_AXIS_TDATA  <= tdata_reg(0);

end architecture arch;


