-- ----------------------------------------------------------------------------
-- FILE:          nmea_parser_tb.vhd
-- DESCRIPTION:
-- DATE:          4:49 PM Monday, February 26, 2018
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.nmea_parser_pkg.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity nmea_parser_tb is
end entity nmea_parser_tb;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture tb_behave of nmea_parser_tb is

   constant c_CLK0_PERIOD       : time := 10 ns;
   constant c_CLK1_PERIOD       : time := 10 ns;
   -- signals
   signal clk0, clk1            : std_logic;
   signal reset_n               : std_logic;

   --
   signal nmea_data             : std_logic_vector(7 downto 0);
   signal nmea_data_v           : std_logic;

   -- NOTE: str_to_slv function does not return <CR><LF> termination, they are aded at the end
   signal iiena_sentence_en     : std_logic_vector(103 downto 0) := str_to_slv("$IIENA,1*57") & x"0D" & x"0A";
   signal iiena_sentence_dis    : std_logic_vector(103 downto 0) := str_to_slv("$IIENA,0*56") & x"0D" & x"0A";

   -- signal IICFG_SENTENCE_1 : std_logic_vector(383 downto 0):=str_to_slv("$IICFG,30720000,1,307200000,3,3072000000,31*74") & x"0D" & x"0A";
   -- signal IICFG_SENTENCE_2 : std_logic_vector(391 downto 0):=str_to_slv("$IICFG,30720000,15,307200000,3,3072000000,31*41") & x"0D" & x"0A";
   -- signal IICFG_SENTENCE_3 : std_logic_vector(407 downto 0):=str_to_slv("$IICFG,30720000,18,307200000,39,3072000000,315*40") & x"0D" & x"0A";

   signal iicfg_sentence_1      : std_logic_vector(423 downto 0) := str_to_slv("$IICFG,01D4C000,0001,124F8000,0003,B71B0000,001F*4A") & x"0D" & x"0A";
   signal iicfg_sentence_2      : std_logic_vector(423 downto 0) := str_to_slv("$IICFG,01D4C000,0008,124F8000,0003,B71B0000,001F*43") & x"0D" & x"0A";
   signal iicfg_sentence_3      : std_logic_vector(423 downto 0) := str_to_slv("$IICFG,01D4C000,0002,124F8000,0004,B71B0000,0040*3D") & x"0D" & x"0A";

   signal iirst_sentence_rst1   : std_logic_vector(103 downto 0) := str_to_slv("$IIRST,1*48") & x"0D" & x"0A";
   signal iirst_sentence_rst0   : std_logic_vector(103 downto 0) := str_to_slv("$IIRST,0*49") & x"0D" & x"0A";

   signal iirst_sentence_irq_00 : std_logic_vector(119 downto 0) := str_to_slv("$IIIRQ,0,0*4A") & x"0D" & x"0A";
   signal iirst_sentence_irq_10 : std_logic_vector(119 downto 0) := str_to_slv("$IIIRQ,1,0*4B") & x"0D" & x"0A";
   signal iirst_sentence_irq_11 : std_logic_vector(119 downto 0) := str_to_slv("$IIIRQ,1,1*4A") & x"0D" & x"0A";
   signal iirst_sentence_irq_01 : std_logic_vector(119 downto 0) := str_to_slv("$IIIRQ,0,1*4B") & x"0D" & x"0A";

   signal mm_rd_req             : std_logic;
   signal mm_wr_req             : std_logic;
   signal mm_addr               : std_logic_vector(7 downto 0);
   signal mm_wr_data            : std_logic_vector(7 downto 0);
   signal mm_rd_data            : std_logic_vector(7 downto 0);
   signal mm_rd_datav           : std_logic;
   signal mm_wait_req           : std_logic;

   signal iiena_valid           : std_logic;
   signal iiena_en              : std_logic;

   signal iirst_valid           : std_logic;
   signal iirst_cnt             : std_logic;
   signal iiirq_valid           : std_logic;
   signal iiirq_en              : std_logic;
   signal iiirq_rst             : std_logic;

   procedure send_sentence (
      signal clk      : in std_logic;
      signal data     : out std_logic_vector(7 downto 0);
      signal data_v   : out std_logic;
      signal sentence : in std_logic_vector
   ) is
      -- Internal variable
      variable tmp_sentence : std_logic_vector(sentence'high downto 0);
   begin
      data_v       <= '0';
      data         <= (others => '0');
      tmp_sentence := sentence;
      wait until rising_edge(clk);
      -- SEND Sentence
      for i in 0 to tmp_sentence'length / 8 - 1 loop
         data         <= tmp_sentence(tmp_sentence'high downto tmp_sentence'high - 7);
         data_v       <= '1';
         wait until rising_edge(clk);
         data_v       <= '0';
         tmp_sentence := tmp_sentence(tmp_sentence'high - 8 downto 0) & x"00";
         wait until rising_edge(clk);
      end loop;
   end procedure send_sentence;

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

   -- ----------------------------------------------------------------------------
   -- Sending sentences
   -- ----------------------------------------------------------------------------
   nmea_data_v_proc : process is
   begin

      nmea_data_v <= '0';
      nmea_data   <= (others => '0');
      wait until rising_edge(clk0) and reset_n = '1';
      send_sentence(clk0, nmea_data, nmea_data_v, iiena_sentence_en);
      send_sentence(clk0, nmea_data, nmea_data_v, iiena_sentence_dis);
      send_sentence(clk0, nmea_data, nmea_data_v, iicfg_sentence_1);
      send_sentence(clk0, nmea_data, nmea_data_v, iicfg_sentence_2);
      send_sentence(clk0, nmea_data, nmea_data_v, iicfg_sentence_3);

      send_sentence(clk0, nmea_data, nmea_data_v, iirst_sentence_rst1);
      send_sentence(clk0, nmea_data, nmea_data_v, iirst_sentence_rst0);
      send_sentence(clk0, nmea_data, nmea_data_v, iirst_sentence_irq_00);
      send_sentence(clk0, nmea_data, nmea_data_v, iirst_sentence_irq_10);
      send_sentence(clk0, nmea_data, nmea_data_v, iirst_sentence_irq_11);
      send_sentence(clk0, nmea_data, nmea_data_v, iirst_sentence_irq_10);
      send_sentence(clk0, nmea_data, nmea_data_v, iirst_sentence_irq_01);
      wait;

   end process nmea_data_v_proc;

   -- ----------------------------------------------------------------------------
   -- Unit under test
   -- ----------------------------------------------------------------------------
   dut0_nmea_parser : entity work.nmea_parser
      port map (
         CLK     => clk0,
         RESET_N => reset_n,
         DATA    => nmea_data,
         DATA_V  => nmea_data_v,

         IIENA_VALID => iiena_valid,
         IIENA_EN    => iiena_en,

         IIRST_VALID => iirst_valid,
         IIRST_CNT   => iirst_cnt,
         IIIRQ_VALID => iiirq_valid,
         IIIRQ_EN    => iiirq_en,
         IIIRQ_RST   => iiirq_rst
      );

   inst_nmea_mm_driver : entity work.nmea_mm_driver
      port map (
         CLK     => clk0,
         RESET_N => reset_n,

         MM_RD_REQ   => mm_rd_req,
         MM_WR_REQ   => mm_wr_req,
         MM_ADDR     => mm_addr,
         MM_WR_DATA  => mm_wr_data,
         MM_RD_DATA  => mm_rd_data,
         MM_RD_DATAV => mm_rd_datav,
         MM_WAIT_REQ => mm_wait_req,

         MM_IRQ => '0',

         IIENA_VALID => iiena_valid,
         IIENA_EN    => iiena_en,

         IIRST_VALID => iirst_valid,
         IIRST_CNT   => iirst_cnt,
         IIIRQ_VALID => iiirq_valid,
         IIIRQ_EN    => iiirq_en,
         IIIRQ_RST   => iiirq_rst

      );

end architecture tb_behave;
