-- ----------------------------------------------------------------------------
-- FILE:   nr_fehf.vhd
-- DESCRIPTION:  Filtering engine of the phase equaliser.
-- DATE:
-- AUTHOR(s):
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.numeric_std.all;
use work.nr_mem_package.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ------------------------------------ ---------------------------------------

entity nr_fehf is
   port (
      X     : in    std_logic_vector(17 downto 0); -- Input signal
      -- Filter configuration
      H     : in    t_marray16x16;
      -- Clock related inputs
      CLK   : in    std_logic;
      RESET : in    std_logic;
      SLEEP : in    std_logic;
      ODD   : in    std_logic;
      HALF  : in    std_logic;
      Y     : out   std_logic_vector(17 downto 0)  -- Filter output
   );
end entity nr_fehf;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture nr_fehf_arch of nr_fehf is

   component adder is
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
   end component adder;

   type t_MARRAY16X18 is array (15 downto 0) of std_logic_vector(17 downto 0);

   signal hprim, xprim : t_MARRAY16X18;

   type t_MARRAY32X18 is array (31 downto 0) of std_logic_vector(17 downto 0);

   signal mem          : t_MARRAY32X18;

   type t_MARRAY16X19 is array (15 downto 0) of std_logic_vector(18 downto 0);

   signal mem1         : t_MARRAY16X19;

   type t_MARRAY is array (15 downto 0) of signed(35 downto 0);

   signal res          : t_MARRAY;

   type t_MARRAY16X20 is array (15 downto 0) of std_logic_vector(19 downto 0);

   signal res1         : t_MARRAY16X20;

   type t_MARRAY8X20 is array (7 downto 0) of std_logic_vector(19 downto 0);

   signal res2         : t_MARRAY8X20;

   type t_MARRAY4X20 is array (3 downto 0) of std_logic_vector(19 downto 0);

   signal res3         : t_MARRAY4X20;

   type t_MARRAY2X20 is array (3 downto 0) of std_logic_vector(19 downto 0);

   signal res4         : t_MARRAY2X20;
   signal res5         : std_logic_vector(19 downto 0);
   signal en           : std_logic;

begin

   en <= NOT SLEEP;
   -- Reset and shift
   shift : process (CLK) is
   begin

      if CLK'event and CLK = '1' then
         if en = '1' then
            for i in 31 downto 1 loop
               mem(i) <= mem(i - 1);
            end loop;
            if (ODD = '1') then
               mem(16) <= mem(14); -- skip no.15
               mem(15) <= (others => '0');
            end if;
            mem(0) <= X;
         end if;
      end if;

   end process shift;

   l0 : for i in 0 to 15 generate

      inst_l1 : adder
         generic map (
            g_RES_N => 19, g_OP_N => 18, g_ADDI => 1
         )
         port map (
            DATAA => mem(i),
            DATAB => mem(31 - i),
            RES   => mem1(i)
         );

      hprim(i) <= H(i) & "00"; -- 18 bit

      l_new : process (CLK) is
      begin

         if CLK'event and CLK = '1' then
            if en = '1' then
               if HALF = '0' then
                  xprim(i) <= mem1(i)(18 downto 1);             -- 18 bit
               else
                  xprim(i) <= mem(i)(17) & mem(i)(17 downto 1); -- half='1'
               end if;
            end if;
         end if;

      end process l_new;

      res_proc : process (CLK) is
      begin

         if rising_edge(CLK) then
            if en = '1' then
               res(i)  <= signed(xprim(i)) * signed(hprim(i));
               res1(i) <= STD_LOGIC_VECTOR(res(i)(34 downto 15)); -- 20 bit
            end if;
         end if;

      end process res_proc;

   end generate l0;

   l4 : for i in 0 to 7 generate

      l5 : process (CLK) is
      begin

         if CLK'event and CLK = '1' then
            if en = '1' then
               res2(i) <= res1(i) + res1(15 - i);
            end if;
         end if;

      end process l5;

   end generate l4;

   l6 : for i in 0 to 3 generate

      l7 : process (CLK) is
      begin

         if CLK'event and CLK = '1' then
            if en = '1' then
               res3(i) <= res2(i) + res2(7 - i);
            end if;
         end if;

      end process l7;

   end generate l6;

   l8 : for i in 0 to 1 generate

      l9 : process (CLK) is
      begin

         if CLK'event and CLK = '1' then
            if en = '1' then
               res4(i) <= res3(i) + res3(3 - i);
            end if;
         end if;

      end process l9;

   end generate l8;

   l10 : process (CLK) is
   begin

      if CLK'event and CLK = '1' then
         if en = '1' then
            res5 <= res4(0) + res4(1);
         end if;
      end if;

   end process l10;

   Y <= res5(18 downto 1); -- to 18 bit

end architecture nr_fehf_arch;
