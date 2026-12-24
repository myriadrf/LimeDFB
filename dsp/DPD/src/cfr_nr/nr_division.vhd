library IEEE;
use ieee.std_logic_1164.all;

entity nr_division is
   generic (
      g_MUL_N : natural := 18
   );
   port (
      CLK        : in    std_logic;
      RESET_N    : in    std_logic;
      DATA_VALID : in    std_logic;
      A_IN       : in    std_logic_vector(17 downto 0);
      B_IN       : in    std_logic_vector(17 downto 0);
      Z_OUT      : out   std_logic_vector(17 downto 0)
   );
end entity nr_division;

architecture struct of nr_division is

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

   type t_MARRAY19X20 is array (18 downto 0) of std_logic_vector(19 downto 0);

   signal ax   : t_MARRAY19X20;
   signal bx   : t_MARRAY19X20;
   signal cx   : t_MARRAY19X20;

   type t_MARRAY19X18 is array (18 downto 0) of std_logic_vector(17 downto 0);

   signal b, c : t_MARRAY19X18;

   type t_MARRAY19X40 is array (18 downto 0) of std_logic_vector(39 downto 0);

   signal a    : t_MARRAY19X40;

begin

   z_out_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         Z_OUT <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if DATA_VALID = '1' then
            Z_OUT <= c(18);
         end if;
      end if;

   end process z_out_proc;

   a(0) <= A_IN(17) & A_IN(17) & A_IN(17) & A_IN & x"0000" & "000";
   b(0) <= B_IN;
   c(0) <= (others => '0');

   lab : for i in 1 to 18 generate

      ax(i) <= a(i - 1)(39 downto 20);
      bx(i) <= b(i - 1)(17) & b(i - 1)(17) & b(i - 1);

      inst_adder1 : adder
         generic map (
            g_RES_N => g_MUL_N + 2, g_OP_N => g_MUL_N + 2, g_ADDI => 0
         )
         port map (
            DATAA => ax(i),
            DATAB => bx(i),
            RES   => cx(i)
         );

      b_proc : process (CLK) is
      begin

         if CLK'event and CLK = '1' then
            if DATA_VALID = '1' then
               b(i) <= b(i - 1);
               if cx(i)(19) = '0' then
                  a(i) <= cx(i)(18 downto 0) & a(i - 1)(19 downto 0) & '0';
                  c(i) <= c(i - 1)(16 downto 0) & '1';
               else
                  a(i) <= a(i - 1)(38 downto 0) & '0';
                  c(i) <= c(i - 1)(16 downto 0) & '0';
               end if;
            end if;
         end if;

      end process b_proc;

   end generate lab;

end architecture struct;
