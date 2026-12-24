-- ----------------------------------------------------------------------------
-- FILE:          counter64.vhd
-- DESCRIPTION:   Simple two stage counter with variable increments
-- DATE:          09:45 2025-08-14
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

entity counter64 is
   generic (
      g_WIDTH        : integer := 64;
      g_ADD_OUTREG   : boolean := false
   );
   port (
      CLK      : in    std_logic;
      RST      : in    std_logic;
      INC_EN   : in    std_logic;
      INC_VAL  : in    std_logic_vector(g_WIDTH / 2 - 1 downto 0);
      LD       : in    std_logic;
      LD_VAL   : in    std_logic_vector(g_WIDTH - 1 downto 0);
      COUNT_O  : out   std_logic_vector(g_WIDTH - 1 downto 0)
   );
end entity counter64;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture rtl of counter64 is

   -- Stage 0 registers
   signal lo0           : unsigned(g_WIDTH / 2 - 1 downto 0);
   signal hi0           : unsigned(g_WIDTH / 2 - 1 downto 0);
   signal sum0_extended : unsigned(g_WIDTH / 2 downto 0);
   signal carry0        : std_logic;

   -- Stage 1 registers (final)
   signal lo1           : unsigned(g_WIDTH / 2 - 1 downto 0);
   signal hi1           : unsigned(g_WIDTH / 2 - 1 downto 0);

begin

   --------------------------------------------------------------------
   -- Stage 0: add increment to low 32 bits and detect carry
   --------------------------------------------------------------------
   sum0_extended <= ('0' & lo0) + ('0' & unsigned(INC_VAL));
   carry0        <= sum0_extended(g_WIDTH / 2); -- Unsigned overflow detection

   lo0_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if RST = '1' then
            lo0 <= (others => '0');
            hi0 <= (others => '0');
         elsif LD = '1' then
            -- load low and high slices
            lo0 <= unsigned(LD_VAL(g_WIDTH / 2 - 1 downto 0));
            hi0 <= unsigned(LD_VAL(g_WIDTH - 1 downto g_WIDTH / 2));
         elsif INC_EN = '1' then
            lo0 <= sum0_extended(g_WIDTH / 2 - 1 downto 0);
            if carry0 = '1' then
               hi0 <= hi0 + to_unsigned(1, hi0'length);
            else
               hi0 <= hi0;
            end if;
         end if;
      end if;

   end process lo0_proc;

   --------------------------------------------------------------------
   -- Stage 1: optional output register
   --------------------------------------------------------------------
   -- Add extra register for full 64-bit counter output

   with_outreg : if g_ADD_OUTREG generate

      lo1_proc : process (CLK) is
      begin

         if rising_edge(CLK) then
            if RST = '1' then
               lo1 <= (others => '0');
               hi1 <= (others => '0');
            elsif INC_EN = '1' then
               lo1 <= lo0;
               hi1 <= hi0;
            end if;
         end if;

      end process lo1_proc;

   end generate with_outreg;

   -- No extra register here

   no_outreg : if not g_ADD_OUTREG generate
      lo1 <= lo0;
      hi1 <= hi0;
   end generate no_outreg;

   --------------------------------------------------------------------
   -- Output ports
   --------------------------------------------------------------------
   COUNT_O <= std_logic_vector(hi1) & std_logic_vector(lo1);

end architecture rtl;
