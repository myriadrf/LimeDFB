library ieee;
use ieee.std_logic_1164.all;

entity reset_synchronizer is
   generic (
      g_INPUT_LEVEL     : std_logic   := '1';
      g_OUTPUT_LEVEL    : std_logic   := '1'
   );
   port (
      CLOCK           : in    std_logic;
      ASYNC           : in    std_logic;
      SYNC            : out   std_logic
   );
end entity reset_synchronizer;

architecture arch of reset_synchronizer is

begin

   synchronize : process (CLOCK, ASYNC) is

      variable reg0, reg1 : std_logic;

   begin

      if (ASYNC = g_INPUT_LEVEL) then
         SYNC <= g_OUTPUT_LEVEL;
         reg0 := g_OUTPUT_LEVEL;
         reg1 := g_OUTPUT_LEVEL;
      elsif (rising_edge(CLOCK)) then
         SYNC <= reg1;
         reg1 := reg0;
         reg0 := not g_OUTPUT_LEVEL;
      end if;

   end process synchronize;

end architecture arch;

