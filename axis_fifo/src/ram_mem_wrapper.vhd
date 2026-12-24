-- ----------------------------------------------------------------------------
-- FILE:          ram_mem_wrapper.vhd
-- DESCRIPTION:   Wrapper for vendor specific RAM memories
-- DATE:          15:55 2024-06-12
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

package ram_pkg is

   function clogb2 (
      depth: in natural
   ) return integer;

end package ram_pkg;

package body ram_pkg is

   function clogb2 (
      depth : in natural
   ) return integer is
      variable temp    : integer := depth;
      variable ret_val : integer := 0;
   begin
      while temp > 1 loop
         ret_val := ret_val + 1;
         temp    := temp / 2;
      end loop;

      return ret_val;
   end function clogb2;

end package body ram_pkg;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.ram_pkg.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity ram_mem_wrapper is
   generic (
      g_VENDOR          : string  := "GENERIC";        -- "GENERIC", "XILINX"
      g_RAM_WIDTH       : integer := 64;
      g_RAM_DEPTH       : integer := 256;
      g_RAM_PERFORMANCE : string  := "LOW_LATENCY"     -- "LOW_LATENCY" or "HIGH_PERFORMANCE"
   );
   port (
      ADDRA  : in    std_logic_vector((clogb2(g_RAM_DEPTH) - 1) downto 0); -- Write address bus, width determined from RAM_DEPTH
      ADDRB  : in    std_logic_vector((clogb2(g_RAM_DEPTH) - 1) downto 0); -- Read address bus, width determined from RAM_DEPTH
      DINA   : in    std_logic_vector(g_RAM_WIDTH - 1 downto 0);           -- RAM input data
      CLKA   : in    std_logic;                                            -- Write Clock
      CLKB   : in    std_logic;                                            -- Read Clock
      WEA    : in    std_logic;                                            -- Write enable
      ENB    : in    std_logic;                                            -- RAM Enable, for additional power savings, disable port when not in use
      RSTB   : in    std_logic;                                            -- Output reset (does not affect memory contents)
      REGCEB : in    std_logic;                                            -- Output register enable
      DOUTB  : out   std_logic_vector(g_RAM_WIDTH - 1 downto 0)            -- RAM output data
   );
end entity ram_mem_wrapper;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of ram_mem_wrapper is

   -- declare signals,  components here

   type t_FIFO_RAM is array (0 to g_RAM_DEPTH - 1) of std_logic_vector(g_RAM_WIDTH - 1 downto 0);

   signal fifo_ram   : t_FIFO_RAM;
   signal ram_data   : std_logic_vector(g_RAM_WIDTH - 1 downto 0);
   signal addrb_old  : std_logic_vector((clogb2(g_RAM_DEPTH) - 1) downto 0);
   signal addrb_mux  : std_logic_vector((clogb2(g_RAM_DEPTH) - 1) downto 0);

   component xilinx_simple_dual_port_2_clock_ram is
      generic (
         g_RAM_WIDTH       : integer := 64;                   -- Specify RAM data width
         g_RAM_DEPTH       : integer := 512;                  -- Specify RAM depth (number of entries)
         g_RAM_PERFORMANCE : string := "LOW_LATENCY";         -- Select "HIGH_PERFORMANCE" or "LOW_LATENCY"
         g_INIT_FILE       : string := "RAM_INIT.dat"         -- Specify name/location of RAM initialization file if using one (leave blank if not)
      );
      port (
         ADDRA  : in    std_logic_vector((clogb2(g_RAM_DEPTH) - 1) downto 0);     -- Write address bus, width determined from RAM_DEPTH
         ADDRB  : in    std_logic_vector((clogb2(g_RAM_DEPTH) - 1) downto 0);     -- Read address bus, width determined from RAM_DEPTH
         DINA   : in    std_logic_vector(g_RAM_WIDTH - 1 downto 0);               -- RAM input data
         CLKA   : in    std_logic;                                                -- Write Clock
         CLKB   : in    std_logic;                                                -- Read Clock
         WEA    : in    std_logic;                                                -- Write enable
         ENB    : in    std_logic;                                                -- RAM Enable, for additional power savings, disable port when not in use
         RSTB   : in    std_logic;                                                -- Output reset (does not affect memory contents)
         REGCEB : in    std_logic;                                                -- Output register enable
         DOUTB  : out   std_logic_vector(g_RAM_WIDTH - 1 downto 0)                -- RAM output data
      );
   end component xilinx_simple_dual_port_2_clock_ram;

begin

   -- ----------------------------------------------------------------------------
   -- Generic RAM memory
   -- ----------------------------------------------------------------------------

   generic_ram : if g_VENDOR = "GENERIC" generate
      -- Write Data to RAM
      fifo_ram_proc : process (CLKA) is
      begin

         if rising_edge(CLKA) then
            if WEA = '1' then
               fifo_ram(to_integer(unsigned(ADDRA))) <= DINA;
            end if;
         end if;

      end process fifo_ram_proc;

      -- Read Data from RAM
      -- Quartus seems to get confused with read enable (enb) and infers lots of
      -- unnecessary logic. Doing this acts the same as read enable, but Quartus
      -- does not get confused.
      addrb_mux <= ADDRB when ENB = '1' else
                   addrb_old;

      addrb_old_proc : process (CLKB) is
      begin

         if rising_edge(CLKB) then
            if ENB = '1' then
               addrb_old <= ADDRB;
            end if;
            --            if enb = '1' then
            ram_data <= fifo_ram(to_integer(unsigned(addrb_mux)));
         --            end if;
         end if;

      end process addrb_old_proc;

      -- Adding extra register stage if g_RAM_PERFORMANCE=HIGH_PERFORMANCE.

      add_output_reg : if g_RAM_PERFORMANCE = "HIGH_PERFORMANCE" generate

         doutb_proc : process (CLKB) is
         begin

            if rising_edge(CLKB) then
               if REGCEB = '1' then
                  DOUTB <= ram_data;
               end if;
            end if;

         end process doutb_proc;

      end generate add_output_reg;

      -- Data from memory directly wired to output without register stage, saving one cycle

      no_output_reg : if g_RAM_PERFORMANCE = "LOW_LATENCY" generate
         DOUTB <= ram_data;
      end generate no_output_reg;

   end generate generic_ram;

   -- ----------------------------------------------------------------------------
   -- XILINX recomended Dual port RAM memory implementation
   -- ----------------------------------------------------------------------------

   xilinx_ram : if g_VENDOR = "XILINX" generate

      inst_ram_mem : xilinx_simple_dual_port_2_clock_ram
         generic map (
            g_RAM_WIDTH       => g_RAM_WIDTH,
            g_RAM_DEPTH       => g_RAM_DEPTH,
            g_RAM_PERFORMANCE => g_RAM_PERFORMANCE,
            g_INIT_FILE       => ""
         )
         port map (
            ADDRA  => ADDRA,
            ADDRB  => ADDRB,
            DINA   => DINA,
            CLKA   => CLKA,
            CLKB   => CLKB,
            WEA    => WEA,
            ENB    => ENB,
            RSTB   => RSTB,
            REGCEB => REGCEB,
            DOUTB  => DOUTB
         );

   end generate xilinx_ram;

end architecture arch;


