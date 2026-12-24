-- ----------------------------------------------------------------------------
-- FILE:   sync_reg.vhd
-- DESCRIPTION:  Synchronization with two register stages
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

entity sync_reg is
   port (
      CLK         : in    std_logic;
      RESET_N     : in    std_logic;
      ASYNC_IN    : in    std_logic;
      SYNC_OUT    : out   std_logic
   );
end entity sync_reg;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of sync_reg is

   -- declare signals,  components here
   signal sync_reg : std_logic_vector (1 downto 0);

begin

   sync_reg_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         sync_reg <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         sync_reg <= sync_reg(0) & ASYNC_IN;
      end if;

   end process sync_reg_proc;

   SYNC_OUT <= sync_reg(1);

end architecture arch;






