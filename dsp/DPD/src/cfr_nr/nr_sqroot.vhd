library IEEE;
use ieee.std_logic_1164.all;

entity nr_sqroot is
   generic (
      g_MUL_N : natural := 18;
      g_ROOT  : boolean
   );
   port (
      CLK        : in    std_logic;
      RESET_N    : in    std_logic;
      DATA_VALID : in    std_logic;
      A_IN       : in    std_logic_vector(2 * g_MUL_N - 1 downto 0);
      B_OUT      : out   std_logic_vector(g_MUL_N - 1 downto 0)
   );
end entity nr_sqroot;

architecture nr_sqroot1 of nr_sqroot is

   component adder is
      generic (
         g_RES_N : natural := g_MUL_N;
         g_OP_N  : natural := g_MUL_N;
         g_ADDI  : natural := 1
      );
      port (
         DATAA : in    std_logic_vector (g_OP_N - 1 downto 0);
         DATAB : in    std_logic_vector (g_OP_N - 1 downto 0);
         RES   : out   std_logic_vector (g_RES_N - 1 downto 0)
      );
   end component adder;

   type t_MARRAY19X20 is array (g_MUL_N downto 0) of std_logic_vector(g_MUL_N + 1 downto 0);

   signal ax       : t_MARRAY19X20;
   signal bx       : t_MARRAY19X20;
   signal cx       : t_MARRAY19X20;

   type t_MARRAY19X18 is array (g_MUL_N downto 0) of std_logic_vector(g_MUL_N - 1 downto 0);

   signal b, c     : t_MARRAY19X18;

   type t_MARRAY19X56 is array (g_MUL_N downto 0) of std_logic_vector(3 * g_MUL_N + 1 downto 0); -- 39

   signal   a      : t_MARRAY19X56;
   constant c_ZERO : std_logic_vector(g_MUL_N + 1 downto 0) := (others => '0');

begin

   b_out_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         B_OUT <= (others => '0');
      elsif CLK'event and CLK = '1' then
         if DATA_VALID = '1' then
            if (g_ROOT = true) then
               B_OUT <= b(g_MUL_N);
            else
               B_OUT <= c(g_MUL_N);
            end if;
         end if;
      end if;

   end process b_out_proc;

   a(0) <= c_ZERO & A_IN;
   b(0) <= (others => '0');
   c(0) <= A_IN(2 * g_MUL_N - 1 downto g_MUL_N);

   lab : for i in 1 to g_MUL_N generate

      ax(i) <= a(i - 1)(3 * g_MUL_N + 1 downto 2 * g_MUL_N);
      bx(i) <= b(i - 1) & "01";

      inst_adder1 : adder
         generic map (
            g_RES_N => g_MUL_N + 2, g_OP_N => g_MUL_N + 2, g_ADDI => 0
         )
         port map (
            DATAA => ax(i),
            DATAB => bx(i),
            RES   => cx(i)
         );

      c_proc : process (CLK) is
      begin

         if CLK'event and CLK = '1' then
            if DATA_VALID = '1' then
               c(i) <= c(i - 1);
               if cx(i)(g_MUL_N + 1) = '0' then
                  a(i) <= cx(i)(g_MUL_N - 1 downto 0) & a(i - 1)(2 * g_MUL_N - 1 downto 0) & "00";
                  b(i) <= b(i - 1)(g_MUL_N - 2 downto 0) & '1';
               else
                  a(i) <= a(i - 1)(3 * g_MUL_N - 1 downto 0) & "00";
                  b(i) <= b(i - 1)(g_MUL_N - 2 downto 0) & '0';
               end if;
            end if;
         end if;

      end process c_proc;

   end generate lab;

end architecture nr_sqroot1;
