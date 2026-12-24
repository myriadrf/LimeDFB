-- ----------------------------------------------------------------------------
-- FILE:          sample_padder_tb.vhd
-- DESCRIPTION:   Test bech for sample_padder module
-- DATE:          12:58 2024-05-27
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

entity sample_padder_tb is
end entity sample_padder_tb;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture tb_behave of sample_padder_tb is

   constant c_CLK0_PERIOD    : time := 10 ns;

   -- signals
   signal clk0               : std_logic;
   signal reset_n            : std_logic;

   type t_SAMPLE_ARRAY is array (0 to 3) of std_logic_vector(127 downto 0);

   signal test_sample_array  : t_SAMPLE_ARRAY;

   signal test_sample_cnt    : unsigned(1 downto 0);

   signal s_axis_tvalid      : std_logic;
   signal s_axis_tdata       : std_logic_vector(127 downto 0);
   signal s_axis_tready      : std_logic;
   signal s_axis_tlast       : std_logic;
   signal m_axis_tdata       : std_logic_vector(127 downto 0);
   signal m_axis_tvalid      : std_logic;
   signal m_axis_tready      : std_logic;
   signal m_axis_tlast       : std_logic;

begin

   s_axis_tlast <= '0';

   test_sample_array(0) <= x"AA555222555AAA555AAA555AAA555111";
   test_sample_array(1) <= x"5AAA555AAA555333555AAA555AAA555A";
   test_sample_array(2) <= x"555AAA555AAA555AAA555444555AAA55";

   clock0 : process is
   begin

      clk0 <= '0';
      wait for c_CLK0_PERIOD / 2;
      clk0 <= '1';
      wait for c_CLK0_PERIOD / 2;

   end process clock0;

   res : process is
   begin

      reset_n <= '0';
      wait for 20 ns;
      reset_n <= '1';
      wait;

   end process res;

   test_sample_cnt_proc : process (clk0, reset_n) is
   begin

      if reset_n = '0' then
         test_sample_cnt <= (others => '0');
      elsif rising_edge(clk0) then
         if s_axis_tvalid = '1' and s_axis_tready = '1' then
            if test_sample_cnt < 2 then
               test_sample_cnt <= test_sample_cnt + 1;
            else
               test_sample_cnt <= (others => '0');
            end if;
         else
            test_sample_cnt <= test_sample_cnt;
         end if;
      end if;

   end process test_sample_cnt_proc;

   -- Generate S_AXIS_TVALID
   s_axis_tvalid_proc : process is

      variable seed1, seed2  : positive;
      variable rand          : real;
      variable range_of_rand : real    := 10.0;
      variable rand_num      : integer := 0;

   begin

      s_axis_tvalid <= '0';
      wait until rising_edge(clk0) and reset_n = '1';
      s_axis_tvalid <= '1';

      uniform(seed1, seed2, rand);
      rand_num := integer(rand * range_of_rand);
      for i in 0 to rand_num loop
         wait until rising_edge(clk0);
      end loop;

      s_axis_tvalid <= '0';

      uniform(seed1, seed2, rand);
      rand_num := integer(rand * range_of_rand);
      for i in 0 to rand_num loop
         wait until rising_edge(clk0);
      end loop;

   end process s_axis_tvalid_proc;

   -- Generate M_AXIS_TREADY
   m_axis_tready_proc : process is

      variable seed1, seed2  : positive;
      variable rand          : real;
      variable range_of_rand : real    := 10.0;
      variable rand_num      : integer := 0;

   begin

      m_axis_tready <= '0';
      wait until rising_edge(clk0) and reset_n = '1';
      m_axis_tready <= '1';

      uniform(seed1, seed2, rand);
      rand_num := integer(rand * range_of_rand);
      for i in 0 to rand_num loop
         wait until rising_edge(clk0);
      end loop;

      m_axis_tready <= '0';

      uniform(seed1, seed2, rand);
      rand_num := integer(rand * range_of_rand);
      for i in 0 to rand_num loop
         wait until rising_edge(clk0);
      end loop;

   end process m_axis_tready_proc;

   s_axis_tdata <= test_sample_array(to_integer(test_sample_cnt));

   dut_sample_padder : entity work.sample_padder
      port map (
         -- input ports
         CLK     => clk0,
         RESET_N => reset_n,
         --
         S_AXIS_TVALID => s_axis_tvalid,
         S_AXIS_TDATA  => s_axis_tdata,
         S_AXIS_TREADY => s_axis_tready,
         S_AXIS_TLAST  => s_axis_tlast,
         --
         M_AXIS_TDATA  => m_axis_tdata,
         M_AXIS_TVALID => m_axis_tvalid,
         M_AXIS_TREADY => m_axis_tready,
         M_AXIS_TLAST  => m_axis_tlast,
         --
         BYPASS => '0'
      );

end architecture tb_behave;
