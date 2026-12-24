-- ----------------------------------------------------------------------------
-- FILE:          cdc_sync_bit.vhd
-- DESCRIPTION:   General double Flip-Flop synchronizer for one bit
-- DATE:          09:45 2023-05-15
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

entity cdc_sync_bit is
   port (
      CLK   : in    std_logic;
      RST_N : in    std_logic;
      D     : in    std_logic;
      Q     : out   std_logic
   );
end entity cdc_sync_bit;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of cdc_sync_bit is

   -- declare signals,  components here

   signal d_reg0 : std_logic;
   signal d_reg1 : std_logic;

begin

   d_reg0_proc : process (CLK, RST_N) is
   begin

      if RST_N = '0' then
         d_reg0 <= '0';
         d_reg1 <= '0';
      elsif rising_edge(CLK) then
         d_reg0 <= D;
         d_reg1 <= d_reg0;
      end if;

   end process d_reg0_proc;

   Q <= d_reg1;

end architecture arch;


