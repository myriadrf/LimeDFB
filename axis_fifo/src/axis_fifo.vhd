-- ----------------------------------------------------------------------------
-- FILE:          axis_fifo.vhd
-- DESCRIPTION:   Vendor specific axis_fifo implementation
-- DATE:          09:45 2023-05-15
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

package axi_stream_fifo_pkg is

   function log2ceil (
      x: integer
   ) return integer;

end package axi_stream_fifo_pkg;

package body axi_stream_fifo_pkg is

   function log2ceil (
      x: integer
   ) return integer is
      variable res : integer := 0;
   begin
      while (2 ** res < x) loop
         res := res + 1;
      end loop;
      return res;
   end function log2ceil;

end package body axi_stream_fifo_pkg;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.axi_stream_fifo_pkg.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity axis_fifo is
   generic (
      g_VENDOR      : string  := "GENERIC";  -- "GENERIC" or "XILINX"
      g_DATA_WIDTH  : integer := 128;
      g_FIFO_DEPTH  : integer := 256;
      g_PACKET_MODE : boolean := true
   );
   port (
      -- AXI Stream Write Interface
      S_AXIS_ACLK    : in    std_logic;
      S_AXIS_ARESETN : in    std_logic;
      S_AXIS_TDATA   : in    std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      S_AXIS_TKEEP   : in    std_logic_vector(g_DATA_WIDTH / 8 - 1 downto 0);
      S_AXIS_TLAST   : in    std_logic;
      S_AXIS_TVALID  : in    std_logic;
      S_AXIS_TREADY  : out   std_logic;
      WRUSEDW        : out   std_logic_vector(log2ceil(g_FIFO_DEPTH) downto 0);

      -- AXI Stream Read Interface
      M_AXIS_ACLK    : in    std_logic;
      M_AXIS_ARESETN : in    std_logic;
      M_AXIS_TDATA   : out   std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      M_AXIS_TKEEP   : out   std_logic_vector(g_DATA_WIDTH / 8 - 1 downto 0);
      M_AXIS_TLAST   : out   std_logic;
      M_AXIS_TVALID  : out   std_logic;
      M_AXIS_TREADY  : in    std_logic;
      RDUSEDW        : out   std_logic_vector(log2ceil(g_FIFO_DEPTH) downto 0)
   );
end entity axis_fifo;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture rtl of axis_fifo is

   constant c_PTR_WIDTH                 : integer := log2ceil(g_FIFO_DEPTH);

   signal g_wptr_sync, g_rptr_sync      : std_logic_vector(c_PTR_WIDTH downto 0);
   signal b_wptr,      b_rptr           : std_logic_vector(c_PTR_WIDTH downto 0);
   signal g_wptr,      g_rptr           : std_logic_vector(c_PTR_WIDTH downto 0);

   signal waddr,       raddr            : std_logic_vector(c_PTR_WIDTH - 1 downto 0);

   signal wr_en,       rd_en            : std_logic;
   signal full,        empty            : std_logic;

   signal wrusedw_sig                   : std_logic_vector(log2ceil(g_FIFO_DEPTH) downto 0);

   -- Packet write pointers
   signal pctwr_en                      : std_logic;
   signal g_pctrptr_sync                : std_logic_vector(c_PTR_WIDTH downto 0) := (others => '0');
   signal b_pctwptr                     : std_logic_vector(c_PTR_WIDTH downto 0);
   signal g_pctwptr                     : std_logic_vector(c_PTR_WIDTH downto 0);

   signal pctwrusedw                    : std_logic_vector(log2ceil(g_FIFO_DEPTH) downto 0);
   signal pctfull                       : std_logic;

   -- Pct read pointers
   signal pctrd_en                      : std_logic;
   signal g_pctwptr_sync                : std_logic_vector(c_PTR_WIDTH downto 0) := (others => '0');
   signal b_pctrptr                     : std_logic_vector(c_PTR_WIDTH downto 0);
   signal g_pctrptr                     : std_logic_vector(c_PTR_WIDTH downto 0);

   signal pctrdusedw                    : std_logic_vector(log2ceil(g_FIFO_DEPTH) downto 0);
   signal pctempty                      : std_logic;

   signal pct_overflow                  : std_logic;
   signal pct_overflow_latch            : std_logic;
   signal pct_overflow_latch_d1         : std_logic;
   signal pct_overflow_rdsync           : std_logic;

   signal fwft_valid                    : std_logic;

   signal mem_dout                      : std_logic_vector(g_DATA_WIDTH + g_DATA_WIDTH / 8 downto 0);

   signal m_axis_tvalid_reg             : std_logic;
   signal m_axis_tvalid_ack             : std_logic;

   component wptr_handler is
      generic (
         g_PTR_WIDTH : integer := 3
      );
      port (
         WCLK        : in    std_logic;
         WRST_N      : in    std_logic;
         W_EN        : in    std_logic;
         G_RPTR_SYNC : in    std_logic_vector(g_PTR_WIDTH downto 0);
         B_WPTR      : out   std_logic_vector(g_PTR_WIDTH downto 0);
         G_WPTR      : out   std_logic_vector(g_PTR_WIDTH downto 0);
         USEDW       : out   std_logic_vector(g_PTR_WIDTH downto 0);
         FULL        : out   std_logic
      );
   end component wptr_handler;

   component rptr_handler is
      generic (
         g_PTR_WIDTH : integer := 3
      );
      port (
         RCLK        : in    std_logic;
         RRST_N      : in    std_logic;
         R_EN        : in    std_logic;
         G_WPTR_SYNC : in    std_logic_vector(g_PTR_WIDTH downto 0);
         B_RPTR      : out   std_logic_vector(g_PTR_WIDTH downto 0);
         G_RPTR      : out   std_logic_vector(g_PTR_WIDTH downto 0);
         USEDW       : out   std_logic_vector(g_PTR_WIDTH downto 0);
         EMPTY       : out   std_logic
      );
   end component rptr_handler;

   component ram_mem_wrapper is
      generic (
         g_VENDOR          : string  := "XILINX";
         g_RAM_WIDTH       : integer := 64;
         g_RAM_DEPTH       : integer := 256;
         g_RAM_PERFORMANCE : string  := "LOW_LATENCY"
      );
      port (
         ADDRA  : in    std_logic_vector((log2ceil(g_RAM_DEPTH) - 1) downto 0); -- Write address bus, width determined from RAM_DEPTH
         ADDRB  : in    std_logic_vector((log2ceil(g_RAM_DEPTH) - 1) downto 0); -- Read address bus, width determined from RAM_DEPTH
         DINA   : in    std_logic_vector(g_RAM_WIDTH - 1 downto 0);             -- RAM input data
         CLKA   : in    std_logic;                                              -- Write Clock
         CLKB   : in    std_logic;                                              -- Read Clock
         WEA    : in    std_logic;                                              -- Write enable
         ENB    : in    std_logic;                                              -- RAM Enable, for additional power savings, disable port when not in use
         RSTB   : in    std_logic;                                              -- Output reset (does not affect memory contents)
         REGCEB : in    std_logic;                                              -- Output register enable
         DOUTB  : out   std_logic_vector(g_RAM_WIDTH - 1 downto 0)              -- RAM output data
      );
   end component ram_mem_wrapper;

begin

   -- ----------------------------------------------------------------------------
   -- WR/RD pointers
   -- ----------------------------------------------------------------------------
   -- write pointer to read clock domain sync
   inst_sync_wptr : entity work.cdc_sync_bus
      generic map (
         g_WIDTH => c_PTR_WIDTH + 1
      )
      port map (
         CLK   => M_AXIS_ACLK,
         RST_N => M_AXIS_ARESETN,
         D     => g_wptr,
         Q     => g_wptr_sync
      );

   -- read pointer to write clock domain sync
   inst_sync_rptr : entity work.cdc_sync_bus
      generic map (
         g_WIDTH => c_PTR_WIDTH + 1
      )
      port map (
         CLK   => S_AXIS_ACLK,
         RST_N => S_AXIS_ARESETN,
         D     => g_rptr,
         Q     => g_rptr_sync
      );

   -- Write pointer
   wr_en <= S_AXIS_TVALID;

   inst_wptr_h : wptr_handler
      generic map (
         g_PTR_WIDTH => c_PTR_WIDTH
      )
      port map (
         WCLK        => S_AXIS_ACLK,
         WRST_N      => S_AXIS_ARESETN,
         W_EN        => wr_en,
         G_RPTR_SYNC => g_rptr_sync,
         B_WPTR      => b_wptr,
         G_WPTR      => g_wptr,
         USEDW       => wrusedw_sig,
         FULL        => full
      );

   -- Read pointer

   packet_mode_rd_en : if g_PACKET_MODE generate
      rd_en <= '1' when (empty = '0' and (pctempty = '0' or pct_overflow_rdsync = '1')) and (fwft_valid = '0' or M_AXIS_TREADY = '1') else
               '0';
   end generate packet_mode_rd_en;

   normal_mode_rd_en : if NOT g_PACKET_MODE generate
      rd_en <= '1' when empty = '0' and (fwft_valid = '0' or M_AXIS_TREADY = '1') else
               '0';
   end generate normal_mode_rd_en;

   inst_rptr_h : rptr_handler
      generic map (
         g_PTR_WIDTH => c_PTR_WIDTH
      )
      port map (
         RCLK        => M_AXIS_ACLK,
         RRST_N      => M_AXIS_ARESETN,
         R_EN        => rd_en,
         G_WPTR_SYNC => g_wptr_sync,
         B_RPTR      => b_rptr,
         G_RPTR      => g_rptr,
         USEDW       => RDUSEDW,
         EMPTY       => empty
      );

   waddr <= b_wptr(b_wptr'left - 1 downto 0);
   raddr <= b_rptr(b_rptr'left - 1 downto 0);

   -- ----------------------------------------------------------------------------
   -- WR/RD packet pointers for packet mode
   -- ----------------------------------------------------------------------------

   packet_mode_logic : if g_PACKET_MODE generate

      -- Catch pct_overflow when FIFO is full but tlast not received
      pct_overflow_latch_proc : process (S_AXIS_ACLK, S_AXIS_ARESETN) is
      begin

         if S_AXIS_ARESETN = '0' then
            pct_overflow_latch <= '0';
         elsif rising_edge(S_AXIS_ACLK) then
            if S_AXIS_TVALID = '1' and S_AXIS_TLAST = '0' and unsigned(wrusedw_sig) >= g_FIFO_DEPTH - 1 then
               pct_overflow_latch <= '1';
            elsif S_AXIS_TVALID = '1' and S_AXIS_TLAST = '1' and full = '0' then
               pct_overflow_latch <= '0';
            else
               pct_overflow_latch <= pct_overflow_latch;
            end if;
         end if;

      end process pct_overflow_latch_proc;

      -- Synck to m_axis_aclk
      inst_cdc_sync : entity work.cdc_sync_bit
         port map (
            CLK   => M_AXIS_ACLK,
            RST_N => M_AXIS_ARESETN,
            D     => pct_overflow_latch,
            Q     => pct_overflow_rdsync
         );

      -- Write Packet counter pointer hadler
      pctwr_en <= (S_AXIS_TVALID and S_AXIS_TLAST and NOT full);

      inst_pct_wptr_h : wptr_handler
         generic map (
            g_PTR_WIDTH => c_PTR_WIDTH
         )
         port map (
            WCLK        => S_AXIS_ACLK,
            WRST_N      => S_AXIS_ARESETN,
            W_EN        => pctwr_en,
            G_RPTR_SYNC => g_pctrptr_sync,
            B_WPTR      => b_pctwptr,
            G_WPTR      => g_pctwptr,
            USEDW       => pctwrusedw,
            FULL        => pctfull
         );

      -- Read Packet counter pointer handler
      pctrd_en <= fwft_valid and mem_dout(0) and M_AXIS_TREADY;

      inst_pct_rptr_h : rptr_handler
         generic map (
            g_PTR_WIDTH => c_PTR_WIDTH
         )
         port map (
            RCLK        => M_AXIS_ACLK,
            RRST_N      => M_AXIS_ARESETN,
            R_EN        => pctrd_en,
            G_WPTR_SYNC => g_pctwptr_sync,
            B_RPTR      => b_pctrptr,
            G_RPTR      => g_pctrptr,
            USEDW       => pctrdusedw,
            EMPTY       => pctempty
         );

      -- Packet write pointer to read clock domain sync
      inst_sync_pctwptr : entity work.cdc_sync_bus
         generic map (
            g_WIDTH => c_PTR_WIDTH + 1
         )
         port map (
            CLK   => M_AXIS_ACLK,
            RST_N => M_AXIS_ARESETN,
            D     => g_pctwptr,
            Q     => g_pctwptr_sync
         );

      -- Packet read pointer to write clock domain sync
      inst_sync_pctrptr : entity work.cdc_sync_bus
         generic map (
            g_WIDTH => c_PTR_WIDTH + 1
         )
         port map (
            CLK   => S_AXIS_ACLK,
            RST_N => S_AXIS_ARESETN,
            D     => g_pctrptr,
            Q     => g_pctrptr_sync
         );

   end generate packet_mode_logic;

   -- ----------------------------------------------------------------------------
   -- Control for First Word Fall trough logic (must have for AXIS FIFO logic)
   -- ----------------------------------------------------------------------------
   fwft_valid_proc : process (M_AXIS_ACLK, M_AXIS_ARESETN) is
   begin

      if M_AXIS_ARESETN = '0' then
         fwft_valid <= '0';
      elsif rising_edge(M_AXIS_ACLK) then
         if empty = '0' and rd_en = '1' then
            fwft_valid <= '1';
         elsif m_axis_tvalid_ack = '1' then
            fwft_valid <= '0';
         else
            fwft_valid <= fwft_valid;
         end if;
      end if;

   end process fwft_valid_proc;

   -- ----------------------------------------------------------------------------
   -- RAM memory implementation
   -- ----------------------------------------------------------------------------
   inst_ram : ram_mem_wrapper
      generic map (
         g_VENDOR          => g_VENDOR,
         g_RAM_WIDTH       => g_DATA_WIDTH + g_DATA_WIDTH / 8 + 1,
         g_RAM_DEPTH       => g_FIFO_DEPTH,
         g_RAM_PERFORMANCE => "LOW_LATENCY"
      )
      port map (
         ADDRA  => waddr,                                      -- Write address bus, width determined from RAM_DEPTH
         ADDRB  => raddr,                                      -- Read address bus, width determined from RAM_DEPTH
         DINA   => S_AXIS_TDATA & S_AXIS_TKEEP & S_AXIS_TLAST, -- RAM input data
         CLKA   => S_AXIS_ACLK,                                -- Write Clock
         CLKB   => M_AXIS_ACLK,                                -- Read Clock
         WEA    => wr_en AND NOT full,                         -- Write enable
         ENB    => rd_en,                                      -- RAM Enable, for additional power savings, disable port when not in use
         RSTB   => '0',                                        -- Output reset (does not affect memory contents)
         REGCEB => '1',                                        -- Output register enable
         DOUTB  => mem_dout                                    -- RAM output data
      );

   m_axis_tvalid_ack <= m_axis_tvalid_reg and M_AXIS_TREADY;

   -- ----------------------------------------------------------------------------
   -- Output ports
   -- ----------------------------------------------------------------------------
   S_AXIS_TREADY <= NOT full and S_AXIS_ARESETN and M_AXIS_ARESETN;

   packet_mode_m_axistvalid : if g_PACKET_MODE generate
      m_axis_tvalid_reg <= fwft_valid and (NOT pctempty or pct_overflow_rdsync);
   end generate packet_mode_m_axistvalid;

   normal_mode_m_axistvalid : if NOT g_PACKET_MODE generate
      m_axis_tvalid_reg <= fwft_valid;
   end generate normal_mode_m_axistvalid;

   M_AXIS_TVALID <= m_axis_tvalid_reg;
   M_AXIS_TDATA  <= mem_dout(g_DATA_WIDTH + g_DATA_WIDTH / 8 downto g_DATA_WIDTH / 8 + 1);
   M_AXIS_TKEEP  <= mem_dout(g_DATA_WIDTH / 8 downto 1);
   M_AXIS_TLAST  <= mem_dout(0);

   WRUSEDW <= wrusedw_sig;

end architecture rtl;
