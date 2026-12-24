-- ----------------------------------------------------------------------------
-- FILE:   slaveFIFO5b_tb.vhd
-- DESCRIPTION:
-- DATE:  Feb 13, 2014
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity slavefifo5b_tb is
end entity slavefifo5b_tb;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture tb_behave of slavefifo5b_tb is

   constant c_CLK0_PERIOD   : time := 32.55208 ns;
   constant c_CLK1_PERIOD   : time := 10 ns;
   -- signals
   signal clk0, clk1        : std_logic;
   signal reset_n           : std_logic;

begin

   clock0 : process is
   begin

      clk0 <= '0';
      wait for c_CLK0_PERIOD / 2;
      clk0 <= '1';
      wait for c_CLK0_PERIOD / 2;

   end process clock0;

   clock : process is
   begin

      clk1 <= '0';
      wait for c_CLK1_PERIOD / 2;
      clk1 <= '1';
      wait for c_CLK1_PERIOD / 2;

   end process clock;

   res : process is
   begin

      reset_n <= '0';
      wait for 20 ns;
      reset_n <= '1';
      wait;

   end process res;

   inst_slavefifo : entity work.slavefifo5b
      generic map (
         g_NUM_OF_SOCKETS       => 1,
         g_DATA_WIDTH           => 16,
         g_DATA_DMA_SIZE        => 1024, -- data endpoint dma size in bytes
         g_CONTROL_DMA_SIZE     => 1024, -- control endpoint dma size in bytes
         g_DATA_PCT_SIZE        => 1024, -- packet size in bytes
         g_CONTROL_PCT_SIZE     => 64,   -- packet size in bytes, should be less then max dma size
         g_SOCKET0_WRUSEDW_SIZE => 11,
         g_SOCKET0_RDUSEDW_SIZE => 10,
         g_SOCKET1_WRUSEDW_SIZE => 11,
         g_SOCKET1_RDUSEDW_SIZE => 10,
         g_SOCKET2_WRUSEDW_SIZE => 11,
         g_SOCKET2_RDUSEDW_SIZE => 10,
         g_SOCKET3_WRUSEDW_SIZE => 11,
         g_SOCKET3_RDUSEDW_SIZE => 10
      )
      port map (
         RESET_N   => reset_n,
         CLK       => clk0,
         CLK_OUT   => open,
         USB_SPEED => '1',
         SLCS      => open,
         FDATA     => open,
         FADDR     => open,
         SLRD      => open,
         SLOE      => open,
         SLWR      => open,

         FLAGA => '1',
         FLAGB => '1',
         FLAGC => '0',
         FLAGD => '0',

         PKTEND   => open,
         EPSWITCH => open,

         SOCKET0_FIFO_DATA    => open,
         SOCKET0_FIFO_Q       => (others => '1'),
         SOCKET0_FIFO_WRUSEDW => (others => '1'),
         SOCKET0_FIFO_RDUSEDW => (others => '1'),
         SOCKET0_FIFO_WR      => open,
         SOCKET0_FIFO_RD      => open,

         SOCKET1_FIFO_DATA    => open,
         SOCKET1_FIFO_Q       => (others => '1'),
         SOCKET1_FIFO_WRUSEDW => (others => '1'),
         SOCKET1_FIFO_RDUSEDW => (others => '1'),
         SOCKET1_FIFO_WR      => open,
         SOCKET1_FIFO_RD      => open,

         SOCKET2_FIFO_DATA    => open,
         SOCKET2_FIFO_Q       => (others => '1'),
         SOCKET2_FIFO_WRUSEDW => (others => '1'),
         SOCKET2_FIFO_RDUSEDW => (others => '1'),
         SOCKET2_FIFO_WR      => open,
         SOCKET2_FIFO_RD      => open,

         SOCKET3_FIFO_DATA    => open,
         SOCKET3_FIFO_Q       => (others => '1'),
         SOCKET3_FIFO_WRUSEDW => (others => '1'),
         SOCKET3_FIFO_RDUSEDW => (others => '1'),
         SOCKET3_FIFO_WR      => open,
         SOCKET3_FIFO_RD      => open

      );

end architecture tb_behave;





