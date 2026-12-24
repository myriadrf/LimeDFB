library ieee;
use ieee.std_logic_1164.all;

entity synchronizer is
   generic (
      g_RESET_LEVEL : std_logic   := '1'
   );
   port (
      RESET       : in    std_logic;
      CLOCK       : in    std_logic;
      ASYNC       : in    std_logic;
      SYNC        : out   std_logic
   );
end entity synchronizer;

architecture arch of synchronizer is

begin

   synchronize : process (CLOCK, RESET) is

      variable reg0, reg1 : std_logic;

   begin

      if (RESET = '1') then
         SYNC <= g_RESET_LEVEL;
         reg0 := g_RESET_LEVEL;
         reg1 := g_RESET_LEVEL;
      elsif (rising_edge(CLOCK)) then
         SYNC <= reg1;
         reg1 := reg0;
         reg0 := ASYNC;
      end if;

   end process synchronize;

end architecture arch;

