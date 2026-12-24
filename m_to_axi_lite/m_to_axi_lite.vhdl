-- ----------------------------------------------------------------------------
-- FILE:          m_to_axi_lite.vhd
-- DESCRIPTION:   Converts general data stream to AXI lite master
-- DATE:          10:43 2023-03-30
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- AXI4-Lite interface uses byte addresing
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity m_to_axi_lite is
   generic (
      g_DATA_WIDTH            : integer := 512; -- Has to be multiple of g_AXI_LITE_DATA_WIDTH
      g_AXI_LITE_DATA_WIDTH   : integer := 32;  -- 32 or 64
      g_AXI_LITE_ADDR_WIDTH   : integer := 32;
      g_AXI_LITE_PROT_WIDTH   : integer := 2;
      g_AXI_LITE_STB_WIDTH    : integer := 4;
      g_AXI_LITE_RESP_WIDTH   : integer := 2
   );
   port (
      CLK                  : in    std_logic;
      RESET_N              : in    std_logic;

      -- General data interface
      READER_DATA_VALID    : out   std_logic;
      READER_DATA          : out   std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      WRITER_DATA_VALID    : in    std_logic;
      WRITER_DATA          : in    std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      -- AXI4 lite master interface
      M_AXI_LITE_AWADDR    : out   std_logic_vector(g_AXI_LITE_ADDR_WIDTH - 1 downto 0);
      M_AXI_LITE_AWPROT    : out   std_logic_vector(g_AXI_LITE_PROT_WIDTH - 1 downto 0);
      M_AXI_LITE_AWVALID   : out   std_logic;
      M_AXI_LITE_AWREADY   : in    std_logic;
      M_AXI_LITE_WDATA     : out   std_logic_vector(g_AXI_LITE_DATA_WIDTH - 1 downto 0);
      M_AXI_LITE_WSTRB     : out   std_logic_vector(g_AXI_LITE_STB_WIDTH - 1 downto 0);
      M_AXI_LITE_WVALID    : out   std_logic;
      M_AXI_LITE_WREADY    : in    std_logic;
      M_AXI_LITE_BRESP     : in    std_logic_vector(g_AXI_LITE_RESP_WIDTH - 1 downto 0);
      M_AXI_LITE_BVALID    : in    std_logic;
      M_AXI_LITE_BREADY    : out   std_logic;
      M_AXI_LITE_ARADDR    : out   std_logic_vector(g_AXI_LITE_ADDR_WIDTH - 1 downto 0);
      M_AXI_LITE_ARPROT    : out   std_logic_vector(g_AXI_LITE_PROT_WIDTH - 1 downto 0);
      M_AXI_LITE_ARVALID   : out   std_logic;
      M_AXI_LITE_ARREADY   : in    std_logic;
      M_AXI_LITE_RDATA     : in    std_logic_vector(g_AXI_LITE_DATA_WIDTH - 1 downto 0);
      M_AXI_LITE_RRESP     : in    std_logic_vector(g_AXI_LITE_RESP_WIDTH - 1 downto 0);
      M_AXI_LITE_RVALID    : in    std_logic;
      M_AXI_LITE_RREADY    : out   std_logic
   );
end entity m_to_axi_lite;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of m_to_axi_lite is

   -- declare signals,  components here

   constant c_AXI_TRANSACTIONS      : integer := g_DATA_WIDTH / g_AXI_LITE_DATA_WIDTH;
   constant c_BYTES_IN_AXI_DATA     : integer := g_AXI_LITE_DATA_WIDTH / 8;

   signal writer_data_valid_reg     : std_logic;

   signal axi_write_cnt             : unsigned(7 downto 0);
   signal axi_read_cnt              : unsigned(7 downto 0);

   type t_STATE is (IDLE, AXI_WRITE_ADDR, AXI_WRITE, AXI_WRITE_RESP, AXI_READ_ADDR, AXI_READ, AXI_READ_RESP, AXI_READ_DONE);

   signal current_state, next_state : t_STATE;

   signal writer_data_reg           : std_logic_vector(g_DATA_WIDTH - 1 downto 0);
   signal reader_data_reg           : std_logic_vector(g_DATA_WIDTH - 1 downto 0);
   signal zeros                     : std_logic_vector(g_AXI_LITE_DATA_WIDTH - 1 downto 0) := (others => '0');

   signal m_axi_lite_awaddr_reg     : unsigned(g_AXI_LITE_ADDR_WIDTH - 1 downto 0);
   signal m_axi_lite_araddr_reg     : unsigned(g_AXI_LITE_ADDR_WIDTH - 1 downto 0);

begin

   writer_data_valid_reg_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         writer_data_valid_reg <= '0';
      elsif (CLK'event and CLK = '1') then
         writer_data_valid_reg <= WRITER_DATA_VALID;
      end if;

   end process writer_data_valid_reg_proc;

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

         -- Wait for risign edge of writer data valid signal
         when IDLE =>

            if WRITER_DATA_VALID = '1' and writer_data_valid_reg = '0' then
               next_state <= AXI_WRITE_ADDR;
            else
               next_state <= IDLE;
            end if;

         -- Set address
         when AXI_WRITE_ADDR =>

            if M_AXI_LITE_AWREADY = '1' then
               next_state <= AXI_WRITE;
            else
               next_state <= AXI_WRITE_ADDR;
            end if;

         -- Write value
         when AXI_WRITE =>

            if M_AXI_LITE_WREADY = '1' then
               next_state <= AXI_WRITE_RESP;
            else
               next_state <= AXI_WRITE;
            end if;

         -- Handshake done, wait for write response
         when AXI_WRITE_RESP =>

            if M_AXI_LITE_BVALID = '1' then
               -- Repeat write proccess untill we write all
               if axi_write_cnt < c_AXI_TRANSACTIONS then
                  next_state <= AXI_WRITE_ADDR;
               else
                  next_state <= AXI_READ_ADDR;
               end if;
            else
               next_state <= AXI_WRITE_RESP;
            end if;

         when AXI_READ_ADDR =>

            if M_AXI_LITE_ARREADY = '1' then
               next_state <= AXI_READ;
            else
               next_state <= AXI_READ_ADDR;
            end if;

         -- Read word
         when AXI_READ =>

            if M_AXI_LITE_RVALID = '1' then
               if axi_read_cnt < c_AXI_TRANSACTIONS - 1 then
                  next_state <= AXI_READ_ADDR;
               else
                  next_state <= AXI_READ_DONE;
               end if;
            else
               next_state <= AXI_READ;
            end if;

         when AXI_READ_DONE =>
            next_state <= IDLE;

         when others =>

      end case;

   end process fsm;

   -- ----------------------------------------------------------------------------
   -- Write logic
   -- ----------------------------------------------------------------------------
   m_axi_lite_awvalid_proc : process (current_state) is
   begin

      if current_state = AXI_WRITE_ADDR then
         M_AXI_LITE_AWVALID <= '1';
      else
         M_AXI_LITE_AWVALID <= '0';
      end if;

      if current_state = AXI_WRITE then
         M_AXI_LITE_WVALID <= '1';
      else
         M_AXI_LITE_WVALID <= '0';
      end if;

      if current_state = AXI_WRITE_RESP or current_state = AXI_READ_RESP then
         M_AXI_LITE_BREADY <= '1';
      else
         M_AXI_LITE_BREADY <= '0';
      end if;

   end process m_axi_lite_awvalid_proc;

   axi_write_cnt_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         axi_write_cnt         <= (others => '0');
         m_axi_lite_awaddr_reg <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if M_AXI_LITE_WREADY = '1' and current_state = AXI_WRITE then
            axi_write_cnt         <= axi_write_cnt + 1;
            m_axi_lite_awaddr_reg <= m_axi_lite_awaddr_reg + c_BYTES_IN_AXI_DATA;
         elsif current_state = IDLE then
            axi_write_cnt         <= (others => '0');
            m_axi_lite_awaddr_reg <= (others => '0');
         else
            axi_write_cnt         <= axi_write_cnt;
            m_axi_lite_awaddr_reg <= m_axi_lite_awaddr_reg;
         end if;
      end if;

   end process axi_write_cnt_proc;

   writer_data_reg_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         writer_data_reg <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if WRITER_DATA_VALID = '1' and writer_data_valid_reg = '0' then
            writer_data_reg <= WRITER_DATA;
         elsif M_AXI_LITE_WREADY = '1' and current_state = AXI_WRITE then
            writer_data_reg <= writer_data_reg(g_DATA_WIDTH - g_AXI_LITE_DATA_WIDTH - 1 downto 0) & zeros;
         else
            writer_data_reg <= writer_data_reg;
         end if;
      end if;

   end process writer_data_reg_proc;

   -- ----------------------------------------------------------------------------
   -- Read logic
   -- ----------------------------------------------------------------------------
   m_axi_lite_arvalid_proc : process (current_state) is
   begin

      if current_state = AXI_READ_ADDR then
         M_AXI_LITE_ARVALID <= '1';
      else
         M_AXI_LITE_ARVALID <= '0';
      end if;

      if current_state = AXI_READ then
         M_AXI_LITE_RREADY <= '1';
      else
         M_AXI_LITE_RREADY <= '0';
      end if;

      if current_state = AXI_READ_DONE then
         READER_DATA_VALID <= '1';
      else
         READER_DATA_VALID <= '0';
      end if;

   end process m_axi_lite_arvalid_proc;

   axi_read_cnt_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         axi_read_cnt          <= (others => '0');
         m_axi_lite_araddr_reg <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if M_AXI_LITE_RVALID = '1' and current_state = AXI_READ then
            axi_read_cnt          <= axi_read_cnt + 1;
            m_axi_lite_araddr_reg <= m_axi_lite_araddr_reg + c_BYTES_IN_AXI_DATA;
         elsif current_state = IDLE then
            axi_read_cnt          <= (others => '0');
            m_axi_lite_araddr_reg <= (others => '0');
         else
            axi_read_cnt          <= axi_read_cnt;
            m_axi_lite_araddr_reg <= m_axi_lite_araddr_reg;
         end if;
      end if;

   end process axi_read_cnt_proc;

   reader_data_reg_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         reader_data_reg <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if M_AXI_LITE_RVALID = '1' and current_state = AXI_READ then
            reader_data_reg <= reader_data_reg(g_DATA_WIDTH - g_AXI_LITE_DATA_WIDTH - 1 downto 0) & M_AXI_LITE_RDATA;
         else
            reader_data_reg <= reader_data_reg;
         end if;
      end if;

   end process reader_data_reg_proc;

   M_AXI_LITE_WDATA  <= writer_data_reg(g_DATA_WIDTH - 1 downto g_DATA_WIDTH - g_AXI_LITE_DATA_WIDTH);
   M_AXI_LITE_AWADDR <= std_logic_vector(m_axi_lite_awaddr_reg);

   M_AXI_LITE_ARADDR <= std_logic_vector(m_axi_lite_araddr_reg);

   READER_DATA <= reader_data_reg;

   M_AXI_LITE_WSTRB  <= (others => '1');
   M_AXI_LITE_AWPROT <= (others => '0');

end architecture arch;


