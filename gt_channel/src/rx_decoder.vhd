-- ----------------------------------------------------------------------------
-- FILE:          rx_decoder.vhd
-- DESCRIPTION:   AXIS slave accepts control and data packets and unpacks them
-- DATE:          10:03 2023-05-12
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- There is no flow control in this module. Accept all incomming data or loose it
-- Cannot introduce any back-pressure.
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity rx_decoder is
   generic (
      g_PKT_HEADER_WIDTH   : integer := 128;
      g_S_AXIS_DWIDTH      : integer := 128;
      g_M_AXIS_DWIDTH      : integer := 128
   );
   port (
      CLK               : in    std_logic;
      RESET_N           : in    std_logic;
      -- general data bus
      M_AXIS_0_TVALID   : out   std_logic;
      M_AXIS_0_TREADY   : in    std_logic;
      M_AXIS_0_TDATA    : out   std_logic_vector(g_M_AXIS_DWIDTH - 1 downto 0);
      M_AXIS_0_TLAST    : out   std_logic;
      -- AXI stream slave
      M_AXIS_1_TVALID   : out   std_logic;
      M_AXIS_1_TREADY   : in    std_logic;
      M_AXIS_1_TDATA    : out   std_logic_vector(g_M_AXIS_DWIDTH - 1 downto 0);
      M_AXIS_1_TLAST    : out   std_logic;
      -- AXI stream master
      S_AXIS_TVALID     : in    std_logic;
      S_AXIS_TREADY     : out   std_logic;
      S_AXIS_TDATA      : in    std_logic_vector(g_S_AXIS_DWIDTH - 1 downto 0);
      S_AXIS_TLAST      : in    std_logic
   );
end entity rx_decoder;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of rx_decoder is

   -- declare signals,  components here

   signal rec_hdr             : std_logic;
   signal rec_ctrl_packet     : std_logic;
   signal rec_data_packet     : std_logic;

   signal m_axis_0_tvalid_reg : std_logic;
   signal m_axis_0_tdata_reg  : std_logic_vector(g_M_AXIS_DWIDTH - 1 downto 0);
   signal m_axis_0_tlast_reg  : std_logic;

   signal m_axis_1_tvalid_reg : std_logic;
   signal m_axis_1_tdata_reg  : std_logic_vector(g_M_AXIS_DWIDTH - 1 downto 0);
   signal m_axis_1_tlast_reg  : std_logic;

   signal s_axis_tready_reg   : std_logic;
   signal s_axis_valid_write  : std_logic;

begin

   s_axis_valid_write <= S_AXIS_TVALID and s_axis_tready_reg;

   s_axis_tready_reg_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         s_axis_tready_reg <= '0';
      elsif rising_edge(CLK) then
         s_axis_tready_reg <= '1';
      end if;

   end process s_axis_tready_reg_proc;

   rec_hdr_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         rec_hdr <= '0';
      elsif rising_edge(CLK) then
         if s_axis_valid_write = '1' and S_AXIS_TLAST = '0' then
            rec_hdr <= '1';
         elsif s_axis_valid_write = '1' and S_AXIS_TLAST = '1' then
            rec_hdr <= '0';
         else
            rec_hdr <= rec_hdr;
         end if;
      end if;

   end process rec_hdr_proc;

   rec_ctrl_packet_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         rec_ctrl_packet <= '0';
         rec_data_packet <= '0';
      elsif rising_edge(CLK) then
         if s_axis_valid_write = '1' and rec_hdr = '0' then
            if S_AXIS_TDATA = x"00000000000000000000000000500000" then
               rec_ctrl_packet <= '1';
               rec_data_packet <= '0';
            elsif S_AXIS_TDATA = x"AA550000000000000000000000000001" then
               rec_ctrl_packet <= '0';
               rec_data_packet <= '1';
            else
               rec_ctrl_packet <= rec_ctrl_packet;
               rec_data_packet <= rec_data_packet;
            end if;
         elsif s_axis_valid_write = '1' and S_AXIS_TLAST = '1' then
            rec_ctrl_packet <= '0';
            rec_data_packet <= '0';
         else
            rec_ctrl_packet <= rec_ctrl_packet;
            rec_data_packet <= rec_data_packet;
         end if;
      end if;

   end process rec_ctrl_packet_proc;

   -- axis tdata
   m_axis_0_tdata_reg_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         m_axis_0_tdata_reg <= (others => '0');
         m_axis_1_tdata_reg <= (others => '0');
      elsif rising_edge(CLK) then
         -- axis 0
         if rec_ctrl_packet = '1' and s_axis_valid_write = '1' then
            m_axis_0_tdata_reg <= S_AXIS_TDATA;
         else
            m_axis_0_tdata_reg <= (others => '0');
         end if;

         -- axis 1
         if rec_data_packet = '1' and s_axis_valid_write = '1' then
            m_axis_1_tdata_reg <= S_AXIS_TDATA;
         else
            m_axis_1_tdata_reg <= (others => '0');
         end if;
      end if;

   end process m_axis_0_tdata_reg_proc;

   -- axis tvalid
   m_axis_0_tvalid_reg_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         m_axis_0_tvalid_reg <= '0';
         m_axis_1_tvalid_reg <= '0';
      elsif rising_edge(CLK) then
         if rec_ctrl_packet = '1' and s_axis_valid_write = '1' then
            m_axis_0_tvalid_reg <= '1';
         else
            m_axis_0_tvalid_reg <= '0';
         end if;

         if rec_data_packet = '1' and s_axis_valid_write = '1' then
            m_axis_1_tvalid_reg <= '1';
         else
            m_axis_1_tvalid_reg <= '0';
         end if;
      end if;

   end process m_axis_0_tvalid_reg_proc;

   -- axis tlast
   m_axis_0_tlast_reg_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         m_axis_0_tlast_reg <= '0';
         m_axis_1_tlast_reg <= '0';
      elsif rising_edge(CLK) then
         if rec_ctrl_packet = '1' and s_axis_valid_write = '1' and S_AXIS_TLAST = '1' then
            m_axis_0_tlast_reg <= '1';
         else
            m_axis_0_tlast_reg <= '0';
         end if;

         if rec_data_packet = '1' and s_axis_valid_write = '1' and S_AXIS_TLAST = '1' then
            m_axis_1_tlast_reg <= '1';
         else
            m_axis_1_tlast_reg <= '0';
         end if;
      end if;

   end process m_axis_0_tlast_reg_proc;

   -- ----------------------------------------------------------------------------
   -- Output ports
   -- ----------------------------------------------------------------------------
   M_AXIS_0_TVALID <= m_axis_0_tvalid_reg;
   M_AXIS_0_TDATA  <= m_axis_0_tdata_reg;
   M_AXIS_0_TLAST  <= m_axis_0_tlast_reg;

   M_AXIS_1_TVALID <= m_axis_1_tvalid_reg;
   M_AXIS_1_TDATA  <= m_axis_1_tdata_reg;
   M_AXIS_1_TLAST  <= m_axis_1_tlast_reg;

   S_AXIS_TREADY <= s_axis_tready_reg;

end architecture arch;


