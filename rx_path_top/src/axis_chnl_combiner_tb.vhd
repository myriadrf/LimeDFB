-- ----------------------------------------------------------------------------
-- FILE:          axis_chnl_combiner_tb.vhd
-- DESCRIPTION:   Test bench for axis_chnl_combiner module
-- DATE:          12:58 2025-07-14
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.std_logic_textio.all;
use ieee.math_real.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity axis_chnl_combiner_tb is
end entity axis_chnl_combiner_tb;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture tb_behave of axis_chnl_combiner_tb is

   constant c_CLK0_PERIOD     : time := 10 ns;
   constant c_CLK1_PERIOD     : time := 10 ns;
   constant c_CLK2_PERIOD     : time := 10 ns;

   constant c_DATA_WIDTH      : integer := 128;

   -- signals
   signal clk0                : std_logic;
   signal clk1                : std_logic;
   signal clk2                : std_logic;
   signal reset_n             : std_logic;

   signal s_axis_tdata        : std_logic_vector(c_DATA_WIDTH - 1 downto 0);
   signal s_axis_tkeep        : std_logic_vector(c_DATA_WIDTH / 8 - 1 downto 0);
   signal s_axis_tuser        : std_logic_vector(c_DATA_WIDTH / 8 / 4 - 1 downto 0);
   signal s_axis_tlast        : std_logic;
   signal s_axis_tvalid       : std_logic;
   signal s_axis_tready       : std_logic;

   signal m_axis_tdata        : std_logic_vector(c_DATA_WIDTH - 1 downto 0);
   signal m_axis_tkeep        : std_logic_vector(c_DATA_WIDTH / 8 - 1 downto 0);
   signal m_axis_tlast        : std_logic;
   signal m_axis_tvalid       : std_logic;
   signal m_axis_tready       : std_logic;

   type t_SAMPLE_ARRAY is array (0 to 19) of std_logic_vector(31 downto 0);

   signal test_sample_array   : t_SAMPLE_ARRAY;
   signal tdata_reg_array     : t_SAMPLE_ARRAY;

   signal trnsfer_index       : unsigned(3 downto 0);

   signal ch0_index           : unsigned(4 downto 0);
   signal ch1_index           : unsigned(4 downto 0);
   signal ch2_index           : unsigned(4 downto 0);
   signal ch3_index           : unsigned(4 downto 0);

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

   clock2 : process is
   begin

      clk2 <= '0';
      wait for c_CLK2_PERIOD / 2;
      clk2 <= '1';
      wait for c_CLK2_PERIOD / 2;

   end process clock2;

   res : process is
   begin

      reset_n <= '0';
      wait for 20 ns;
      reset_n <= '1';
      wait;

   end process res;

   test_sample_array(0) <= x"33221100";
   test_sample_array(1) <= x"77665544";
   test_sample_array(2) <= x"BBAA9988";
   test_sample_array(3) <= x"FFEEDDCC";

   test_sample_array(4) <= x"77665544";
   test_sample_array(5) <= x"BBAA9988";
   test_sample_array(6) <= x"BBAA9988";
   test_sample_array(7) <= x"FFEEDDCC";

   test_sample_array(8)  <= x"BBAA9988";
   test_sample_array(9)  <= x"77665544";
   test_sample_array(10) <= x"BBAA9988";
   test_sample_array(11) <= x"FFEEDDCC";

   test_sample_array(12) <= x"FFEEDDCC";
   test_sample_array(13) <= x"77665544";
   test_sample_array(14) <= x"BBAA9988";
   test_sample_array(15) <= x"FFEEDDCC";

   test_sample_array(16) <= x"33221100";
   test_sample_array(17) <= x"77665544";
   test_sample_array(18) <= x"BBAA9988";
   test_sample_array(19) <= x"FFEEDDCC";

   inst_axis_byte_combiner : entity work.axis_chnl_combiner
      generic map (
         g_DATA_WIDTH => 128
      )
      port map (
         ACLK    => clk0,
         ARESETN => reset_n,
         -- AXI Stream Write Interface
         S_AXIS_TDATA  => s_axis_tdata,
         S_AXIS_TKEEP  => s_axis_tkeep,
         S_AXIS_TUSER  => s_axis_tuser,
         S_AXIS_TLAST  => s_axis_tlast,
         S_AXIS_TVALID => s_axis_tvalid,
         S_AXIS_TREADY => s_axis_tready,
         -- AXI Stream Read Interface
         M_AXIS_TDATA  => m_axis_tdata,
         M_AXIS_TKEEP  => m_axis_tkeep,
         M_AXIS_TLAST  => m_axis_tlast,
         M_AXIS_TVALID => m_axis_tvalid,
         M_AXIS_TREADY => m_axis_tready
      );

   -- Generate s_axis_tuser

   s_axis_tdata_proc : process is

      variable seed1, seed2  : positive;
      variable rand          : real;
      variable range_of_rand : real    := 10.0;
      variable rand_num      : integer := 0;

   begin

      s_axis_tdata  <= (others => '0');
      s_axis_tuser  <= "0000";
      s_axis_tkeep  <= x"0000";
      s_axis_tvalid <= '0';
      wait until rising_edge(clk0) and reset_n = '1';
      s_axis_tkeep  <= x"000F";

      -------------------------------------------------------------
      s_axis_tvalid <= '1';
      s_axis_tuser  <= "0101";
      s_axis_tdata  <= x"00000000_77665544_00000000_33221100";
      wait until rising_edge(clk0) and s_axis_tready = '1';
      s_axis_tdata  <= x"00000000_FFEEDDCC_00000000_BBAA9988";
      wait until rising_edge(clk0) and s_axis_tready = '1';
      s_axis_tdata  <= x"00000000_FFEEDDCC_00000000_BBAA9988";
      wait until rising_edge(clk0) and s_axis_tready = '1';
      s_axis_tdata  <= x"00000000_77665544_00000000_33221100";
      wait until rising_edge(clk0) and s_axis_tready = '1';
      s_axis_tvalid <= '0';
      s_axis_tuser  <= "0000";
      s_axis_tdata  <= (others => '0');

      uniform(seed1, seed2, rand);
      rand_num := integer(rand * range_of_rand);
      for i in 0 to rand_num loop
         wait until rising_edge(clk0);
      end loop;

      -------------------------------------------------------------
      s_axis_tvalid <= '1';
      s_axis_tuser  <= "1010";
      s_axis_tdata  <= x"77665544_00000000_33221100_00000000";
      wait until rising_edge(clk0) and s_axis_tready = '1';
      s_axis_tdata  <= x"FFEEDDCC_00000000_BBAA9988_00000000";
      wait until rising_edge(clk0) and s_axis_tready = '1';
      s_axis_tdata  <= x"77665544_00000000_33221100_00000000";
      wait until rising_edge(clk0) and s_axis_tready = '1';
      s_axis_tdata  <= x"FFEEDDCC_00000000_BBAA9988_00000000";
      wait until rising_edge(clk0) and s_axis_tready = '1';

      s_axis_tvalid <= '0';
      s_axis_tuser  <= "0000";
      s_axis_tdata  <= (others => '0');

      uniform(seed1, seed2, rand);
      rand_num := integer(rand * range_of_rand);
      for i in 0 to rand_num loop
         wait until rising_edge(clk0);
      end loop;

      -------------------------------------------------------------
      s_axis_tvalid <= '1';
      s_axis_tuser  <= "0001";
      s_axis_tdata  <= x"00000000_00000000_00000000_33221100";
      wait until rising_edge(clk0) and s_axis_tready = '1';
      s_axis_tdata  <= x"00000000_00000000_00000000_77665544";
      wait until rising_edge(clk0) and s_axis_tready = '1';
      s_axis_tdata  <= x"00000000_00000000_00000000_BBAA9988";
      wait until rising_edge(clk0) and s_axis_tready = '1';
      s_axis_tdata  <= x"00000000_00000000_00000000_FFEEDDCC";
      wait until rising_edge(clk0) and s_axis_tready = '1';

      s_axis_tvalid <= '0';
      s_axis_tuser  <= "0000";
      s_axis_tdata  <= (others => '0');

      uniform(seed1, seed2, rand);
      rand_num := integer(rand * range_of_rand);
      for i in 0 to rand_num loop
         wait until rising_edge(clk0);
      end loop;

      -------------------------------------------------------------
      s_axis_tvalid <= '1';
      s_axis_tuser  <= "1111";
      s_axis_tdata  <= x"FFEEDDCC_BBAA9988_77665544_33221100";
      wait until rising_edge(clk0) and s_axis_tvalid = '1' and s_axis_tready = '1';
      s_axis_tdata  <= x"FFEEDDCC_BBAA9988_77665544_33221100";
      wait until rising_edge(clk0) and s_axis_tvalid = '1' and s_axis_tready = '1';
      s_axis_tdata  <= x"FFEEDDCC_BBAA9988_77665544_33221100";
      wait until rising_edge(clk0) and s_axis_tvalid = '1' and s_axis_tready = '1';
      s_axis_tdata  <= x"FFEEDDCC_BBAA9988_77665544_33221100";
      wait until rising_edge(clk0) and s_axis_tvalid = '1' and s_axis_tready = '1';

      s_axis_tvalid <= '0';
      s_axis_tuser  <= "0000";
      s_axis_tdata  <= (others => '0');

      uniform(seed1, seed2, rand);
      rand_num := integer(rand * range_of_rand);
      for i in 0 to rand_num loop
         wait until rising_edge(clk0);
      end loop;

      -------------------------------------------------------------
      s_axis_tvalid <= '1';
      s_axis_tuser  <= "0111";
      s_axis_tdata  <= x"00000000_BBAA9988_77665544_33221100";
      wait until rising_edge(clk0) and s_axis_tready = '1';
      s_axis_tdata  <= x"00000000_77665544_33221100_FFEEDDCC";
      wait until rising_edge(clk0) and s_axis_tready = '1';
      s_axis_tdata  <= x"00000000_33221100_FFEEDDCC_BBAA9988";
      wait until rising_edge(clk0) and s_axis_tready = '1';
      s_axis_tdata  <= x"00000000_FFEEDDCC_BBAA9988_77665544";
      wait until rising_edge(clk0) and s_axis_tready = '1';

      s_axis_tvalid <= '0';
      s_axis_tuser  <= "0000";
      s_axis_tdata  <= (others => '0');

      uniform(seed1, seed2, rand);
      rand_num := integer(rand * range_of_rand);
      for i in 0 to rand_num loop
         wait until rising_edge(clk0);
      end loop;

      -------------------------------------------------------------
      s_axis_tvalid <= '1';
      s_axis_tuser  <= "1011";
      s_axis_tdata  <= x"BBAA9988_00000000_77665544_33221100";
      wait until rising_edge(clk0) and s_axis_tready = '1';
      s_axis_tdata  <= x"77665544_00000000_33221100_FFEEDDCC";
      wait until rising_edge(clk0) and s_axis_tready = '1';
      s_axis_tdata  <= x"33221100_00000000_FFEEDDCC_BBAA9988";
      wait until rising_edge(clk0) and s_axis_tready = '1';
      s_axis_tdata  <= x"FFEEDDCC_00000000_BBAA9988_77665544";
      wait until rising_edge(clk0) and s_axis_tready = '1';

      s_axis_tvalid <= '0';
      s_axis_tuser  <= "0000";
      s_axis_tdata  <= (others => '0');

      uniform(seed1, seed2, rand);
      rand_num := integer(rand * range_of_rand);
      for i in 0 to rand_num loop
         wait until rising_edge(clk0);
      end loop;

      wait;

   end process s_axis_tdata_proc;

   -- Generate M_AXIS_TREADY
   m_axis_tready_proc : process is

      variable seed1, seed2  : positive;
      variable rand          : real;
      variable range_of_rand : real    := 10.0;
      variable rand_num      : integer := 0;

   begin

      m_axis_tready <= '0';
      wait until rising_edge(clk0) and reset_n = '1' and m_axis_tvalid = '1';
      m_axis_tready <= '0';

      uniform(seed1, seed2, rand);
      rand_num := integer(rand * range_of_rand);
      for i in 0 to rand_num loop
         wait until rising_edge(clk0);
      end loop;

      m_axis_tready <= '1';

      uniform(seed1, seed2, rand);
      rand_num := integer(rand * range_of_rand);
      for i in 0 to rand_num loop
         wait until rising_edge(clk0);
      end loop;

   end process m_axis_tready_proc;

end architecture tb_behave;
