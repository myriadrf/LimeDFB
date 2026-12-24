-- ----------------------------------------------------------------------------
-- FILE:   bus_sync_reg.vhd
-- DESCRIPTION:  Synchronization with two register stages for bus signal
-- DATE:  Jan 13, 2016
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity bus_sync_reg is
   generic (
      g_BUS_WIDTH   : integer := 7
   );
   port (
      CLK         : in    std_logic;
      RESET_N     : in    std_logic;
      ASYNC_IN    : in    std_logic_vector(g_BUS_WIDTH - 1 downto 0);
      SYNC_OUT    : out   std_logic_vector(g_BUS_WIDTH - 1 downto 0)
   );
end entity bus_sync_reg;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of bus_sync_reg is

   -- declare signals,  components here
   signal sync_reg0, sync_reg1 : std_logic_vector (g_BUS_WIDTH - 1 downto 0);

begin

   sync_reg0_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         sync_reg0 <= (others => '0');
         sync_reg1 <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         sync_reg0 <= ASYNC_IN;
         sync_reg1 <= sync_reg0;
      end if;

   end process sync_reg0_proc;

   SYNC_OUT <= sync_reg1;

end architecture arch;






