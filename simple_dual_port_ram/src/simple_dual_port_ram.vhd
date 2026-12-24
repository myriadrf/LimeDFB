-- ----------------------------------------------------------------------------
-- FILE:          simple_dual_port_ram.vhd
-- DESCRIPTION:   Simple dual-port RAM with independent read and write clocks
-- DATE:          May 5 2026
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity simple_dual_port_ram is
   generic (
      g_DATA_WIDTH       : positive := 32;
      g_ADDR_WIDTH       : positive := 10;
      -- Number of words (0 = 2**ADDR_WIDTH). Smaller values let a non-power-of-two
      -- buffer use only the block RAM it needs; addresses must stay below DEPTH.
      g_DEPTH            : natural  := 0;

      -- Synthesis hints. Unsupported tools usually ignore unknown attributes.
      g_AMD_RAM_STYLE    : string   := "AUTO";       -- Vivado: "AUTO", "BLOCK", "DISTRIBUTED", "Ultra"
      g_INTEL_RAMSTYLE   : string   := "M20K";       -- Quartus: "M20K", "MLAB", "AUTO"
      g_LATTICE_RAMSTYLE : string   := "block_ram"   -- Lattice/Synplify/Radiant
   );
   port (
      -- Write port
      WR_CLK  : in    std_logic;
      WR_EN   : in    std_logic;
      WR_ADDR : in    std_logic_vector(g_ADDR_WIDTH - 1 downto 0);
      WR_DATA : in    std_logic_vector(g_DATA_WIDTH - 1 downto 0);

      -- Read port
      RD_CLK  : in    std_logic;
      RD_EN   : in    std_logic;
      RD_ADDR : in    std_logic_vector(g_ADDR_WIDTH - 1 downto 0);
      RD_DATA : out   std_logic_vector(g_DATA_WIDTH - 1 downto 0)
   );
end entity simple_dual_port_ram;

architecture rtl of simple_dual_port_ram is

   function ram_depth_f return positive is
   begin

      if g_DEPTH = 0 then
         return 2 ** g_ADDR_WIDTH;
      end if;

      return g_DEPTH;
   end function ram_depth_f;

   constant c_RAM_DEPTH : positive := ram_depth_f;

   type t_RAM is array (0 to c_RAM_DEPTH - 1)
        of std_logic_vector(g_DATA_WIDTH - 1 downto 0);

   signal ram           : t_RAM;

   signal rd_data_r     : std_logic_vector(g_DATA_WIDTH - 1 downto 0);

begin

   RD_DATA <= rd_data_r;

   --------------------------------------------------------------------
   -- Write port
   --------------------------------------------------------------------
   ram_proc : process (WR_CLK) is
   begin

      if rising_edge(WR_CLK) then
         if WR_EN = '1' then
            ram(to_integer(unsigned(WR_ADDR))) <= WR_DATA;
         end if;
      end if;

   end process ram_proc;

   --------------------------------------------------------------------
   -- Read port
   -- Synchronous, registered read.
   -- This is the preferred style for BRAM inference.
   --------------------------------------------------------------------
   rd_data_r_proc : process (RD_CLK) is
   begin

      if rising_edge(RD_CLK) then
         if RD_EN = '1' then
            rd_data_r <= ram(to_integer(unsigned(RD_ADDR)));
         end if;
      end if;

   end process rd_data_r_proc;

end architecture rtl;
