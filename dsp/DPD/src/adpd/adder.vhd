library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

entity adder is
   generic (
      g_RES_N : natural := 18;
      g_OP_N  : natural := 18;
      g_ADDI  : natural := 1
   );
   port (
      DATAA : in    std_logic_vector (g_OP_N - 1 downto 0);
      DATAB : in    std_logic_vector (g_OP_N - 1 downto 0);
      RES   : out   std_logic_vector (g_RES_N - 1 downto 0)
   );
end entity adder;

architecture adder of adder is

   signal exta, extb : std_logic_vector(g_RES_N - g_OP_N - 1 downto 0);

begin

   exta <= (others => DATAA(g_OP_N - 1));
   extb <= (others => DATAB(g_OP_N - 1));

   res_proc : process (DATAA, DATAB, exta, extb) is
   begin

      if g_ADDI = 1 then
         RES <= (exta & DATAA) + (extb & DATAB);
      else
         RES <= (exta & DATAA) - (extb & DATAB);
      end if;

   end process res_proc;

end architecture adder;
