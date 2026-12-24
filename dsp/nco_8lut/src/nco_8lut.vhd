-- ----------------------------------------------------------------------------
-- FILE:  nco_8lut.vhd
-- DESCRIPTION:  NCO, implemented using 8 values LUT
-- DATE:  24 Jan 2014
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity nco_8lut is
   generic (
      g_ASIC_IMPL : boolean := False
   );
   port (
      CLK        : in    std_logic;                     -- Clock
      NRST       : in    std_logic;                     -- Reset
      EN         : in    std_logic;                     -- enable signal
      SWAPIQ     : in    std_logic;                     -- Swap I and Q channels
      MODE       : in    std_logic;                     -- NCO mode: 0 when NCO, 1 when DC
      NEWNCO     : in    std_logic;                     -- Produce new NCO value
      LDI        : in    std_logic;
      LDQ        : in    std_logic;                     -- Load output registers when rising edge with di and dq
      DIQ        : in    std_logic_vector(15 downto 0); -- Data to be loaded to output registers
      FCW        : in    std_logic_vector(1 downto 0);  -- Frequency control word
      FULLSCALEO : in    std_logic;                     -- Set to 1 if want full scale output. Set to 0 for -6dB (default).
      YI         : out   std_logic_vector(15 downto 0); -- Cosine ouput
      YQ         : out   std_logic_vector(15 downto 0)  -- Sine ouput
   );
end entity nco_8lut;

-- ----------------------------------------------------------------------------
-- Architecture of nco
-- ----------------------------------------------------------------------------

architecture nco_8lut_arch of nco_8lut is

   signal phs,     phr     : std_logic_vector(2 downto 0);   -- Phase accumulator related
   signal luts,    lutc    : std_logic_vector(15 downto 0);  -- sine & cosine LUTs
   signal lutsi            : std_logic_vector(15 downto 0);
   signal lutci            : std_logic_vector(15 downto 0);
   signal lutsfc           : std_logic_vector(15 downto 0);
   signal lutcfc           : std_logic_vector(15 downto 0);  -- Internal sine & cosine from LUTs
   signal syncldi, syncldq : std_logic_vector(2 downto 0);   -- Load synchronizers
   signal sum              : std_logic_vector(3 downto 0);   -- Adder's output

begin

   -- sine 8 point LUT
   luts <= x"0000" when phr = "000" else
           x"5A82" when phr = "001" else
           x"7FFF" when phr = "010" else
           x"5A82" when phr = "011" else
           x"0000" when phr = "100" else
           x"A57E" when phr = "101" else
           x"8001" when phr = "110" else
           x"A57E";

   -- cosine 8 point LUT
   lutc <= x"7FFF" when phr = "000" else
           x"5A82" when phr = "001" else
           x"0000" when phr = "010" else
           x"A57E" when phr = "011" else
           x"8001" when phr = "100" else
           x"A57E" when phr = "101" else
           x"0000" when phr = "110" else
           x"5A82";

   -- I and Q swap implementation
   lutsi <= luts when SWAPIQ = '0' else
            lutc;
   lutci <= lutc when SWAPIQ = '0' else
            luts;

   -- Full scale/-6dB implementation
   lutsfc <= lutsi when FULLSCALEO = '1' else
             lutsi(15) & lutsi(15 downto 1);
   lutcfc <= lutci when FULLSCALEO = '1' else
             lutci(15) & lutci(15 downto 1);

   -- Load synchronizers
   ildsync : process (CLK, NRST) is
   begin

      if (NRST = '0') then
         syncldi <= (others => '0');
         syncldq <= (others => '0');
      elsif rising_edge(CLK) then
         if EN = '1' then
            syncldi <= syncldi(1 downto 0) & LDI;
            syncldq <= syncldq(1 downto 0) & LDQ;
         end if;
      end if;

   end process ildsync;

   -- Use 4 bit Binary Carry Look Ahead (BCLA) adder implementation (ASIC implementation)

   asic_implementation : if g_ASIC_IMPL generate
      -- Phase accumulator
      inst_iphadd : entity work.bcla4b
         port map (
            A(3)          => '0',
            A(2 downto 0) => phr,
            B(3 downto 2) => "00",
            B(1 downto 0) => FCW,
            CIN           => '0',
            COUT          => open,
            S             => sum
         );

   end generate asic_implementation;

   -- Use general sum operator from FPGA synthesis tools (FPGA implementation)

   fpga_implementation : if NOT g_ASIC_IMPL generate

      sum_proc : process (all) is
      begin

         sum <= std_logic_vector(resize(unsigned(phr), 4) + resize(unsigned(FCW), 4));

      end process sum_proc;

   end generate fpga_implementation;

   phs <= sum(2 downto 0);

   phreg : process (CLK, NRST) is
   begin

      if (NRST = '0') then
         phr <= (others => '0');
      elsif rising_edge(CLK) then
         if EN = '1' and MODE = '0' and NEWNCO = '1' then
            phr <= phs;
         end if;
      end if;

   end process phreg;

   -- Registered outputs
   oreg : process (CLK, NRST) is
   begin

      if (NRST = '0') then
         YQ <= x"0000";
         YI <= x"7FFF";
      elsif rising_edge(CLK) then
         if EN = '1' then
            if MODE = '0' then
               YQ <= lutsfc;
               YI <= lutcfc;
            else
               if syncldi(2) = '0' and syncldi(1) = '1' then
                  YI <= DIQ;
               end if;
               if syncldq(2) = '0' and syncldq(1) = '1' then
                  YQ <= DIQ;
               end if;
            end if;
         end if;
      end if;

   end process oreg;

end architecture nco_8lut_arch;
