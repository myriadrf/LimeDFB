-- ----------------------------------------------------------------------------
-- FILE:          gt_txrx_encoder_tb.vhd
-- DESCRIPTION:   Test bech description
-- DATE:          15:40 2023-04-25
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

entity gt_txrx_encoder_tb is
end entity gt_txrx_encoder_tb;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture tb_behave of gt_txrx_encoder_tb is

   constant c_CLK0_PERIOD           : time := 10 ns;
   constant c_CLK1_PERIOD           : time := 10 ns;
   -- signals
   signal clk0, clk1                : std_logic;
   signal reset_n                   : std_logic;

   constant c_CTRL_DATA_WIDTH       : integer := 512;

   constant c_DMA_CH_DATA_WIDTH     : integer := 128;
   constant c_DMA_CH_WORDS_TO_WRITE : integer := 256;

   signal ctrl_writer_data          : std_logic_vector(c_CTRL_DATA_WIDTH - 1 downto 0);
   signal ctrl_writer_valid         : std_logic;
   signal ctrl_writer_ready         : std_logic;

   signal data_trnsfr_cnt           : unsigned(16 downto 0);

   signal inst1_s_axis_tvalid       : std_logic;
   signal inst1_s_axis_tready       : std_logic;
   signal inst1_s_axis_tdata        : std_logic_vector(c_DMA_CH_DATA_WIDTH - 1 downto 0);
   signal inst1_s_axis_tlast        : std_logic;
   signal inst1_m_axis_tvalid       : std_logic;
   signal inst1_m_axis_tready       : std_logic;
   signal inst1_m_axis_tdata        : std_logic_vector(c_DMA_CH_DATA_WIDTH - 1 downto 0);
   signal inst1_m_axis_tlast        : std_logic;

   signal dut1_m_axis_tdata         : std_logic_vector(127 downto 0);
   signal dut1_m_axis_tlast         : std_logic;
   signal dut1_m_axis_tvalid        : std_logic;
   signal dut1_m_axis_tready        : std_logic;

   signal data_axis_tdata           : std_logic_vector(127 downto 0);
   signal data_axis_tlast           : std_logic;
   signal data_axis_tready          : std_logic;
   signal data_axis_tvalid          : std_logic;

   signal data_pkt_axis_tdata       : std_logic_vector(127 downto 0);
   signal data_pkt_axis_tlast       : std_logic;
   signal data_pkt_axis_tready      : std_logic;
   signal data_pkt_axis_tvalid      : std_logic;

   signal pkt_axis_tdata            : std_logic_vector(31 downto 0);
   signal pkt_axis_tlast            : std_logic;
   signal pkt_axis_tready           : std_logic;
   signal pkt_axis_tvalid           : std_logic;

   signal rec_ctrl_packet           : std_logic;
   signal rec_data_packet           : std_logic;
   signal rec_hdr                   : std_logic;

   signal rec_ctrl                  : std_logic_vector(127 downto 0);
   signal rec_data                  : std_logic_vector(127 downto 0);
   signal rec_cmp_data              : std_logic_vector(127 downto 0);
   signal rec_data_error            : std_logic;

   signal rx_axis_0_tvalid          : std_logic;
   signal rx_axis_0_tready          : std_logic;
   signal rx_axis_0_tdata           : std_logic_vector(511 downto 0);
   signal rx_axis_0_tlast           : std_logic;

   signal rx_axis_1_tvalid          : std_logic;
   signal rx_axis_1_tready          : std_logic;
   signal rx_axis_1_tdata           : std_logic_vector(127 downto 0);
   signal rx_axis_1_tlast           : std_logic;

   constant c_CTRL_TEST_PACKET      : std_logic_vector(511 downto 0) := x"44444444444444444444444444444444" &
                                                                        x"33333333333333333333333333333333" &
                                                                        x"22222222222222222222222222222222" &
                                                                        x"11111111111111111111111111111111";

begin

   clock0 : process is
   begin

      clk0 <= '0';
      wait for c_CLK0_PERIOD / 2;
      clk0 <= '1';
      wait for c_CLK0_PERIOD / 2;

   end process clock0;

   clock1 : process is
   begin

      clk1 <= '0';
      wait for c_CLK1_PERIOD / 2;
      clk1 <= '1';
      wait for c_CLK1_PERIOD / 2;

   end process clock1;

   res : process is
   begin

      reset_n <= '0';
      wait for 20 ns;
      reset_n <= '1';
      wait;

   end process res;

   -- ----------------------------------------------------------------------------
   -- Simulate Control channel
   -- ----------------------------------------------------------------------------
   ctrl_writer_valid_proc : process is

      variable seed1, seed2  : positive;
      variable rand          : real;
      variable range_of_rand : real    := 64000.0;
      variable rand_num      : integer := 0;

   begin

      ctrl_writer_valid <= '0';
      ctrl_writer_data  <= (others => '0');
      wait until rising_edge(clk0) and reset_n = '1' and ctrl_writer_ready = '1';
      ctrl_writer_valid <= '1';
      ctrl_writer_data  <= c_CTRL_TEST_PACKET;
      wait until rising_edge(clk0);
      ctrl_writer_valid <= '0';
      uniform(seed1, seed2, rand);
      rand_num          := integer(rand * range_of_rand);
      for i in 0 to rand_num loop
         wait until rising_edge(clk0);
      end loop;

   end process ctrl_writer_valid_proc;

   -- ----------------------------------------------------------------------------
   -- Simulate DMA channel
   -- ----------------------------------------------------------------------------
   inst1_s_axis_tvalid_proc : process is

      variable seed1, seed2  : positive;
      variable rand          : real;
      variable range_of_rand : real    := 320.0;
      variable rand_num      : integer := 0;

   begin

      inst1_s_axis_tvalid <= '0';
      wait until rising_edge(clk0) and reset_n = '1';
      inst1_s_axis_tvalid <= '1';
      for i in 0 to c_DMA_CH_WORDS_TO_WRITE - 1 loop
         wait until rising_edge(clk0) and inst1_s_axis_tready = '1';
      end loop;
      inst1_s_axis_tvalid <= '0';
      uniform(seed1, seed2, rand);
      rand_num            := integer(rand * range_of_rand);
      for i in 0 to rand_num loop
         wait until rising_edge(clk0);
      end loop;

   end process inst1_s_axis_tvalid_proc;

   inst1_s_axis_tdata_proc : process (clk0, reset_n) is
   begin

      if reset_n = '0' then
         inst1_s_axis_tdata <= (others => '0');
      elsif rising_edge(clk0) then
         if inst1_s_axis_tvalid = '1' and inst1_s_axis_tready = '1' then
            inst1_s_axis_tdata <= std_logic_vector(unsigned(inst1_s_axis_tdata) + 1);
         end if;
      end if;

   end process inst1_s_axis_tdata_proc;

   data_trnsfr_cnt_proc : process (clk0, reset_n) is
   begin

      if reset_n = '0' then
         data_trnsfr_cnt <= (others => '0');
      elsif rising_edge(clk0) then
         if inst1_s_axis_tvalid = '1' and inst1_s_axis_tready = '1' and data_trnsfr_cnt = c_DMA_CH_WORDS_TO_WRITE - 1 then
            data_trnsfr_cnt <= (others => '0');
         elsif inst1_s_axis_tvalid = '1' and inst1_s_axis_tready = '1' then
            data_trnsfr_cnt <= data_trnsfr_cnt + 1;
         end if;
      end if;

   end process data_trnsfr_cnt_proc;

   inst1_s_axis_tlast_proc : process (clk0, reset_n) is
   begin

      if reset_n = '0' then
         inst1_s_axis_tlast <= '0';
      elsif rising_edge(clk0) then
         if inst1_s_axis_tvalid = '1' and data_trnsfr_cnt = c_DMA_CH_WORDS_TO_WRITE - 1 and inst1_s_axis_tready = '1' then
            inst1_s_axis_tlast <= '0';
         elsif inst1_s_axis_tvalid = '1' and data_trnsfr_cnt = c_DMA_CH_WORDS_TO_WRITE - 2 and inst1_s_axis_tready = '1' then
            inst1_s_axis_tlast <= '1';
         end if;
      end if;

   end process inst1_s_axis_tlast_proc;

   -- vsg_off port_map_002 (vendor IP, keep its port names)
   inst1_data_fifo : entity work.axis_data_fifo_0
      port map (
         s_axis_aresetn => reset_n,
         s_axis_aclk    => clk0,
         s_axis_tvalid  => inst1_s_axis_tvalid,
         s_axis_tready  => inst1_s_axis_tready,
         s_axis_tdata   => inst1_s_axis_tdata,
         s_axis_tlast   => inst1_s_axis_tlast,
         m_axis_aclk    => clk0,
         m_axis_tvalid  => data_axis_tvalid,
         m_axis_tready  => data_axis_tready,
         m_axis_tdata   => data_axis_tdata,
         m_axis_tlast   => data_axis_tlast
      );

   -- vsg_on port_map_002

   -- process is
   -- begin
   --   dut1_m_axis_tready <= '0';
   --   wait until dut1_m_axis_tvalid = '1' and rising_edge(clk0);
   --   wait until rising_edge(clk0);
   --   dut1_m_axis_tready <= '1';
   --   wait until rising_edge(clk0);
   --   wait until rising_edge(clk0);
   --   wait until rising_edge(clk0);
   --   dut1_m_axis_tready <= '0';
   --   wait until rising_edge(clk0);
   --   wait until rising_edge(clk0);
   --   dut1_m_axis_tready <= '0';
   --   wait until rising_edge(clk0);
   --   dut1_m_axis_tready <= '1';
   -- end process;

   --   dut1: entity work.ctrl_pkt
   --   generic map(
   --      g_CTRL_DWIDTH  => 512,
   --      g_AXIS_DWIDTH  => 128
   --   )
   --   port map(
   --      clk            => clk0,
   --      reset_n        => reset_n,
   --      ctrl_data      => ctrl_writer_data,
   --      ctrl_valid     => ctrl_writer_valid,
   --      ctrl_ready     => ctrl_writer_ready,
   --      m_axis_tdata   => dut1_m_axis_tdata,
   --      m_axis_tlast   => dut1_m_axis_tlast,
   --      m_axis_tready  => dut1_m_axis_tready,
   --      m_axis_tvalid  => dut1_m_axis_tvalid
   --   );
   --
   --   dut2 : entity work.data_pkt
   --   generic map (
   --      g_PKT_HEADER_WIDTH   => 128,
   --      g_DATA_DWIDTH        => 128,
   --      g_AXIS_DWIDTH        => 128
   --   )
   --   port map(
   --      clk            => clk0,
   --      reset_n        => reset_n,
   --      s_axis_tdata   => data_axis_tdata,
   --      s_axis_tlast   => data_axis_tlast,
   --      s_axis_tready  => data_axis_tready,
   --      s_axis_tvalid  => data_axis_tvalid,
   --      m_axis_tdata   => data_pkt_axis_tdata,
   --      m_axis_tlast   => data_pkt_axis_tlast,
   --      m_axis_tready  => data_pkt_axis_tready,
   --      m_axis_tvalid  => data_pkt_axis_tvalid
   --   );
   --
   --
   --   dut3 : entity work.axis_interconnect_0
   --   PORT MAP (
   --      ACLK                 => clk0,
   --      ARESETN              => reset_n,
   --
   --      S00_AXIS_ACLK        => clk0,
   --      S00_AXIS_ARESETN     => reset_n,
   --      S00_AXIS_TVALID      => dut1_m_axis_tvalid,
   --      S00_AXIS_TREADY      => dut1_m_axis_tready,
   --      S00_AXIS_TDATA       => dut1_m_axis_tdata,
   --      S00_AXIS_TLAST       => dut1_m_axis_tlast,
   --
   --      S01_AXIS_ACLK        => clk0,
   --      S01_AXIS_ARESETN     => reset_n,
   --      S01_AXIS_TVALID      => data_pkt_axis_tvalid,
   --      S01_AXIS_TREADY      => data_pkt_axis_tready,
   --      S01_AXIS_TDATA       => data_pkt_axis_tdata,
   --      S01_AXIS_TLAST       => data_pkt_axis_tlast,
   --
   --      M00_AXIS_ACLK        => clk0,
   --      M00_AXIS_ARESETN     => reset_n,
   --      M00_AXIS_TVALID      => pkt_axis_tvalid,
   --      M00_AXIS_TREADY      => pkt_axis_tready,
   --      M00_AXIS_TDATA       => pkt_axis_tdata,
   --      M00_AXIS_TLAST       => pkt_axis_tlast,
   --
   --      S00_ARB_REQ_SUPPRESS => '0',
   --      S01_ARB_REQ_SUPPRESS => '0'
   --  );

   dut1 : entity work.gt_tx_encoder
      generic map (
         g_PKT_HEADER_WIDTH      => 128,
         g_I_AXIS_DWIDTH         => 128,
         g_S_AXIS_0_DWIDTH       => 512,
         g_S_AXIS_0_BUFFER_WORDS => 16,
         g_S_AXIS_1_DWIDTH       => 128,
         g_S_AXIS_1_BUFFER_WORDS => 512,
         g_M_AXIS_DWIDTH         => 32,
         g_M_AXIS_BUFFER_WORDS   => 1024
      )
      port map (
         -- AXI stream slave
         S_AXIS_0_ACLK    => clk0,
         S_AXIS_0_ARESETN => reset_n,
         S_AXIS_0_TVALID  => ctrl_writer_valid,
         S_AXIS_0_TREADY  => ctrl_writer_ready,
         S_AXIS_0_TDATA   => ctrl_writer_data,
         S_AXIS_0_TLAST   => '0',              -- not used
         -- AXI stream slave
         S_AXIS_1_ACLK    => clk0,
         S_AXIS_1_ARESETN => reset_n,
         S_AXIS_1_TVALID  => data_axis_tvalid,
         S_AXIS_1_TREADY  => data_axis_tready,
         S_AXIS_1_TDATA   => data_axis_tdata,
         S_AXIS_1_TLAST   => data_axis_tlast,
         -- Control
         S_AXIS_0_ARB_REQ_SUPRESS => '0',
         S_AXIS_1_ARB_REQ_SUPRESS => '0',
         -- AXI stream master
         M_AXIS_ACLK    => clk0,
         M_AXIS_ARESETN => reset_n,
         M_AXIS_TVALID  => pkt_axis_tvalid,
         M_AXIS_TREADY  => pkt_axis_tready,
         M_AXIS_TDATA   => pkt_axis_tdata,
         M_AXIS_TLAST   => pkt_axis_tlast
      );

   dut2 : entity work.gt_rx_decoder
      generic map (
         g_PKT_HEADER_WIDTH      => 128,
         g_I_AXIS_DWIDTH         => 128,
         g_S_AXIS_DWIDTH         => 32,
         g_S_AXIS_BUFFER_WORDS   => 2048,
         g_M_AXIS_0_DWIDTH       => 512,
         g_M_AXIS_0_BUFFER_WORDS => 16,
         g_M_AXIS_1_DWIDTH       => 128,
         g_M_AXIS_1_BUFFER_WORDS => 512
      )
      port map (
         CLK     => clk0,
         RESET_N => reset_n,
         -- general data bus
         M_AXIS_0_ACLK   => clk0,
         M_AXIS_0_TVALID => rx_axis_0_tvalid,
         M_AXIS_0_TREADY => rx_axis_0_tready,
         M_AXIS_0_TDATA  => rx_axis_0_tdata,
         M_AXIS_0_TLAST  => rx_axis_0_tlast,
         -- AXI stream slave
         M_AXIS_1_ACLK   => clk0,
         M_AXIS_1_TVALID => rx_axis_1_tvalid,
         M_AXIS_1_TREADY => rx_axis_1_tready,
         M_AXIS_1_TDATA  => rx_axis_1_tdata,
         M_AXIS_1_TLAST  => rx_axis_1_tlast,
         -- AXI stream master
         S_AXIS_ACLK    => clk0,
         S_AXIS_ARESETN => reset_n,
         S_AXIS_TVALID  => pkt_axis_tvalid,
         S_AXIS_TREADY  => pkt_axis_tready,
         S_AXIS_TDATA   => pkt_axis_tdata,
         S_AXIS_TLAST   => pkt_axis_tlast
      );

   rx_axis_0_tready_proc : process (clk0, reset_n) is
   begin

      if reset_n = '0' then
         rx_axis_0_tready <= '0';
      elsif rising_edge(clk0) then
         rx_axis_0_tready <= '1';

         if rx_axis_0_tvalid = '1' and rx_axis_0_tready = '1' then
            if rx_axis_0_tdata /= c_CTRL_TEST_PACKET then
               report "--------------------------------------------------------------------------------"
                  severity NOTE;
               report "Test FAIL - control packet does not match"
                  severity ERROR;
               report "--------------------------------------------------------------------------------"
                  severity NOTE;
               assert false
                  report "Test: ERROR control packed does not match"
                  severity failure;
            end if;
         end if;
      end if;

   end process rx_axis_0_tready_proc;

   rec_cmp_data_proc : process (clk0, reset_n) is
   begin

      if reset_n = '0' then
         rec_cmp_data     <= (others => '0');
         rx_axis_1_tready <= '0';
      elsif rising_edge(clk0) then
         rx_axis_1_tready <= '1';

         if rx_axis_1_tvalid = '1' and rx_axis_1_tready = '1'  then
            rec_cmp_data <= std_logic_vector(unsigned(rec_cmp_data) + 1);

            if rec_cmp_data /= rx_axis_1_tdata then
               report "--------------------------------------------------------------------------------"
                  severity NOTE;
               report "Test FAIL - rx data packed does not match with tx"
                  severity ERROR;
               report "--------------------------------------------------------------------------------"
                  severity NOTE;
               assert false
                  report "Test: ERROR rx data packed does not match with tx"
                  severity failure;
            end if;
         end if;
      end if;

   end process rec_cmp_data_proc;

end architecture tb_behave;

