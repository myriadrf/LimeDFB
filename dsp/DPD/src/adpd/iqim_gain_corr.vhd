library IEEE;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- gain_ch is in [-4 do 4]
-- gain_ch 001.000...00 (13 zeroes after)

entity iqim_gain_corr is
   port (
      CLK                 : in    std_logic;
      RESET_N             : in    std_logic;
      EN                  : in    std_logic;
      BYPASS              : in    std_logic;

      YPI                 : in    std_logic_vector(15 downto 0);
      YPQ                 : in    std_logic_vector(15 downto 0);
      GAIN_CH             : in    std_logic_vector(15 downto 0);
      YPI_O               : out   std_logic_vector(15 downto 0);
      YPQ_O               : out   std_logic_vector(15 downto 0)
   );
end entity iqim_gain_corr;

architecture iqim_gain_corr_rtl of iqim_gain_corr is

   constant c_N        : natural := 18; -- Multiplier word length
   signal   ypi_prim   : std_logic_vector(c_N - 1 downto 0);
   signal   ypq_prim   : std_logic_vector(c_N - 1 downto 0);
   signal   gain_prim  : std_logic_vector(c_N - 1 downto 0);
   signal   ypi_sec    : std_logic_vector(15 downto 0);
   signal   ypq_sec    : std_logic_vector(15 downto 0);
   signal   sig1, sig2 : signed(2 * c_N - 1 downto 0);

begin

   -- gain_ch is in [-4 do 4]
   -- gain_ch 001.000...00 (13 zeroes after)
   -- ypq_prim is 0100..000 (16 zeroes after)
   ypi_prim_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if EN = '1' then
            ypi_prim <= YPI(15) & YPI & '0'; -- 18 bits
            ypq_prim <= YPQ(15) & YPQ & '0';

            gain_prim <= GAIN_CH & "00";     -- 18 bits

            sig1    <= signed(ypi_prim) * signed(gain_prim);
            sig2    <= signed(ypq_prim) * signed(gain_prim);
            ypi_sec <= STD_LOGIC_VECTOR(sig1(31 downto 16));
            ypq_sec <= STD_LOGIC_VECTOR(sig2(31 downto 16));
         end if;
      end if;

   end process ypi_prim_proc;

   write_output : process (CLK) is
   begin

      if (CLK'event and CLK = '1') then
         if EN = '1' then
            if BYPASS = '0' then
               YPI_O <= ypi_sec;
               YPQ_O <= ypq_sec;
            else
               YPI_O <= YPI;
               YPQ_O <= YPQ;
            end if;
         end if;
      end if;

   end process write_output;

end architecture iqim_gain_corr_rtl;
