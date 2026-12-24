-- ----------------------------------------------------------------------------
-- FILE:          cdc_sync_bus.vhd
-- DESCRIPTION:   General double Flip-Flop synchronizer for multiple bit data bus
-- DATE:          09:45 2025-02-05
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

entity cdc_sync_bus is
   generic (
      g_WIDTH : integer := 1
   );
   port (
      CLK   : in    std_logic;
      RST_N : in    std_logic;
      D     : in    std_logic_vector(g_WIDTH - 1 downto 0);
      Q     : out   std_logic_vector(g_WIDTH - 1 downto 0)
   );
end entity cdc_sync_bus;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of cdc_sync_bus is

   -- declare signals,  components here
   signal d_reg0 : std_logic_vector(g_WIDTH - 1 downto 0);
   signal d_reg1 : std_logic_vector(g_WIDTH - 1 downto 0);

begin

   d_reg0_proc : process (CLK, RST_N) is
   begin

      if RST_N = '0' then
         d_reg0 <= (others => '0');
         d_reg1 <= (others => '0');
      elsif rising_edge(CLK) then
         d_reg0 <= D;
         d_reg1 <= d_reg0;
      end if;

   end process d_reg0_proc;

   Q <= d_reg1;

end architecture arch;


