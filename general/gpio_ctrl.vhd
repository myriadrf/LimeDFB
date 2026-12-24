-- ----------------------------------------------------------------------------
-- FILE:   gpio_ctrl.vhd
-- DESCRIPTION:  GPIO with controled direction.
-- DATE:  March 17, 2017
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity gpio_ctrl is
   port (
      GPIO       : inout std_logic;
      GPIO_IN    : out   std_logic;
      MUX_SEL    : in    std_logic;   -- mux select
      DIR_0      : in    std_logic;   -- 0 - input, 1 - output.
      DIR_1      : in    std_logic;   -- 0 - input, 1 - output.
      OUT_VAL_0  : in    std_logic;
      OUT_VAL_1  : in    std_logic
   );
end entity gpio_ctrl;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of gpio_ctrl is

   -- declare signals,  components here

   signal gpio_dir  : std_logic;
   signal gpio_val  : std_logic;

begin

   -- mux
   gpio_dir <= DIR_0 when MUX_SEL = '0' else
               DIR_1;
   gpio_val <= OUT_VAL_0 when MUX_SEL = '0' else
               OUT_VAL_1;

   -- tri state buffer
   GPIO <= gpio_val when gpio_dir = '1' else
           'Z';

   GPIO_IN <= GPIO;

end architecture arch;





