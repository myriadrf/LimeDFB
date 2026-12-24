-- ----------------------------------------------------------------------------
-- FILE:          my_module.vhd
-- DESCRIPTION:   describe file
-- DATE:          Jan 27, 2016
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity my_module is
   generic (
      g_DATA_WIDTH   : integer := 12
   );
   port (
      CLK      : in    std_logic;
      RESET_N  : in    std_logic;
      D        : in    std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      Q        : out   std_logic_vector(g_DATA_WIDTH - 1 downto 0)
   );
end entity my_module;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of my_module is

   -- declare signals,  components here
   signal d_reg : std_logic_vector(g_DATA_WIDTH - 1 downto 0);

begin

   d_reg_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         d_reg <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         d_reg <= D;
      end if;

   end process d_reg_proc;

   Q <= d_reg;

end architecture arch;


