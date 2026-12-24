library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.math_real.all;
use ieee.std_logic_arith.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ------------------------------------ ---------------------------------------

entity nr_cfr is
   generic (
      g_ND : natural := 40
   );
   port (
      -- Clock related inputs
      EN          : in    std_logic; -- Sample pipeline clock enable
      SLEEP       : in    std_logic; -- Sleep signal
      CLK         : in    std_logic; -- Clock
      RESET       : in    std_logic; -- Reset
      RESET_MEM_N : in    std_logic;
      BYPASS      : in    std_logic; --  Bypass
      ODD         : in    std_logic;

      -- Data input signals
      XI          : in    std_logic_vector(15 downto 0);
      XQ          : in    std_logic_vector(15 downto 0);

      -- Filter configuration
      THRESHOLD   : in    std_logic_vector(15 downto 0);
      -- Coefficient memory interface
      MADDRESSF0  : in    std_logic_vector(8 downto 0);
      MADDRESSF1  : in    std_logic_vector(8 downto 0);

      MIMO_EN     : in    std_logic;
      SDIN        : in    std_logic; -- Data in
      SCLK        : in    std_logic; -- Data clock
      SEN         : in    std_logic; -- Enable signal (active low)
      SDOUT       : out   std_logic; -- Data out
      OEN         : out   std_logic;

      -- Filter output signals
      YI          : out   std_logic_vector(15 downto 0);
      YQ          : out   std_logic_vector(15 downto 0);
      XEN         : out   std_logic
   );
end entity nr_cfr;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture struct of nr_cfr is

   component nr_gfirhf is
      port (
         -- Clock related inputs
         SLEEP       : in    std_logic; -- Sleep signal
         CLK         : in    std_logic; -- Clock
         RESET       : in    std_logic; -- Reset
         RESET_MEM_N : in    std_logic;

         BYPASS      : in    std_logic;
         ODD         : in    std_logic;
         HALF        : in    std_logic;

         -- Data input signals
         XI          : in    std_logic_vector(15 downto 0);
         XQ          : in    std_logic_vector(15 downto 0);

         -- Coefficient memory interface
         MADDRESSF0  : in    std_logic_vector(8 downto 0);
         MADDRESSF1  : in    std_logic_vector(8 downto 0);

         MIMO_EN     : in    std_logic;
         SDIN        : in    std_logic; -- Data in
         SCLK        : in    std_logic; -- Data clock
         SEN         : in    std_logic; -- Enable signal (active low)
         SDOUT       : out   std_logic; -- Data out
         OEN         : out   std_logic;

         -- Filter output signals
         -- yi : OUT STD_LOGIC_VECTOR(24 DOWNTO 0);
         -- yq : OUT STD_LOGIC_VECTOR(24 DOWNTO 0);
         YI          : out   std_logic_vector(17 downto 0);
         YQ          : out   std_logic_vector(17 downto 0);
         XEN         : out   std_logic
      );
   end component nr_gfirhf;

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

   component nr_sqroot is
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
   end component nr_sqroot;

   component nr_division is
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
   end component nr_division;

   signal xi1             : std_logic_vector (17 downto 0);
   signal xq1             : std_logic_vector (17 downto 0);
   signal threshold1      : std_logic_vector (17 downto 0);
   signal sig7            : std_logic_vector (17 downto 0);
   signal sig8            : std_logic_vector (17 downto 0);
   signal e               : std_logic_vector (17 downto 0);
   signal c               : std_logic_vector (17 downto 0);
   signal sig9            : std_logic_vector (17 downto 0);
   signal sig10           : std_logic_vector (17 downto 0);
   signal f               : std_logic_vector (17 downto 0);
   signal y               : std_logic_vector (17 downto 0);
   signal o               : std_logic_vector (17 downto 0);
   signal b               : std_logic_vector (17 downto 0);
   signal xq2             : std_logic_vector (17 downto 0);
   signal xi2             : std_logic_vector (17 downto 0);
   signal b1              : std_logic_vector (17 downto 0);
   -- SIGNAL sig3, sig4, sig5, sig6 : STD_LOGIC_VECTOR (35 DOWNTO 0);
   signal sig1            : signed(35 downto 0);
   signal sig2            : signed(35 downto 0);
   signal sig11           : signed(35 downto 0);
   signal sig12           : signed(35 downto 0);

   type t_ARRAY1 is array (0 to 20) of std_logic;

   signal sign,    sleep1 : t_ARRAY1;

   constant c_DELAY       : integer := 66;                 -- delay of CFR

   type t_ARRAY2 is array (0 to c_DELAY) of std_logic_vector(17 downto 0);

   signal xi_reg,  xq_reg : t_ARRAY2;

   signal xen1            : std_logic;
   signal data_valid      : std_logic;
   signal gfir_sleep      : std_logic;
   -- SIGNAL o1, f1 : STD_LOGIC_VECTOR (24 DOWNTO 0);
   signal o1,      f1     : std_logic_vector (17 downto 0);

   signal   selsig        : std_logic_vector(7 downto 0);
   constant c_LE          : integer := 1;

   type t_ARRAY3 is array (0 to c_LE) of std_logic_vector(17 downto 0);

   signal cpom,    cpom2  : t_ARRAY3;
   signal max             : std_logic_vector(17 downto 0);
   signal min             : std_logic_vector(17 downto 0);
   signal cprim           : std_logic_vector(17 downto 0);
   signal cprim2          : std_logic_vector(17 downto 0);

   signal   sig13, sig14  : std_logic_vector(15 downto 0);
   constant c_ONE         : std_logic_vector(17 downto 0) := "01" & x"0000";
   constant c_ZERO        : std_logic_vector(17 downto 0) := (others => '0');

   signal sig3a           : std_logic_vector(23 downto 0);
   signal sig4a           : std_logic_vector(23 downto 0);
   signal sig5a           : std_logic_vector(23 downto 0);
   signal sig6a           : std_logic_vector(23 downto 0); -- temp
   signal ea              : std_logic_vector(11 downto 0); -- temp
   signal eb              : std_logic_vector(17 downto 0); -- temp
   signal ovr             : std_logic;

begin

   threshold1 <= "00" & THRESHOLD;
   data_valid <= xen1 and EN;
   XEN        <= data_valid;
   gfir_sleep <= SLEEP or NOT EN;

   xi1_proc : process (CLK) is
   begin

      if CLK'event and CLK = '1' then
         if (data_valid = '1') then
            xi1 <= XI(15) & XI & '0';
            xq1 <= XQ(15) & XQ & '0';
         end if;
      end if;

   end process xi1_proc;

   sig1_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if (data_valid = '1') then
            sig1  <= signed(xi1) * signed(xi1);
            sig2  <= signed(xq1) * signed(xq1);
            sig3a <= STD_LOGIC_VECTOR(sig1(33 downto 10)); -- temp
            sig4a <= STD_LOGIC_VECTOR(sig2(33 downto 10)); -- temp
         end if;
      end if;

   end process sig1_proc;

   -- sig3 <= STD_LOGIC_VECTOR(sig1(33 DOWNTO 0)) & "00";
   -- sig4 <= STD_LOGIC_VECTOR(sig2(33 DOWNTO 0)) & "00";

   -- Adder1 : adder GENERIC MAP(res_n => 36, op_n => 36, addi => 1) PORT MAP(dataa => sig3, datab => sig4, res => sig5);
   inst_adder1a : adder
      generic map (
         g_RES_N => 24, g_OP_N => 24, g_ADDI => 1
      )
      port map (
         DATAA => sig3a,
         DATAB => sig4a,
         RES   => sig5a
      );  -- temp

   sig6a_proc : process (CLK) is
   begin

      if CLK'event and CLK = '1' then
         if (data_valid = '1') then
            -- sig6 <= sig5;
            sig6a <= sig5a; -- temp
         end if;
      end if;

   end process sig6a_proc;

   -- Sqroot1 : nr_sqroot GENERIC MAP(mul_n => 18, root => true) PORT MAP(clk => clk, reset_n => reset, data_valid => data_valid, A_in => sig6, B_out => e);
   inst_sqroot1a : nr_sqroot
      generic map (
         g_MUL_N => 12, g_ROOT => true
      )
      port map (
         CLK        => CLK,
         RESET_N    => RESET,
         DATA_VALID => data_valid,
         A_IN       => sig6a,
         B_OUT      => ea
      ); -- temp

   eb <= ea & "000000";
   -- Adder2 : adder GENERIC MAP(res_n => 18, op_n => 18, addi => 0) PORT MAP(dataa => e, datab => threshold1, res => sig7);
   inst_adder2 : adder
      generic map (
         g_RES_N => 18, g_OP_N => 18, g_ADDI => 0
      )
      port map (
         DATAA => eb,
         DATAB => threshold1,
         RES   => sig7
      ); -- temp

   sign(0) <= sig7(17);

   -- Div1 : nr_division GENERIC MAP(mul_n => 18) PORT MAP(clk => clk, reset_n => reset, data_valid => data_valid, A_in => threshold1, B_in => e, Z_out => sig8);
   inst_div1 : nr_division
      generic map (
         g_MUL_N => 18
      )
      port map (
         CLK        => CLK,
         RESET_N    => RESET,
         DATA_VALID => data_valid,
         A_IN       => threshold1,
         B_IN       => eb,
         Z_OUT      => sig8
      );  -- temp

   sleep1(0) <= SLEEP;

   lab0 : for i in 1 to 19 generate

      if_proc : process (CLK) is
      begin

         if CLK'event and CLK = '1' then
            if (data_valid = '1') then
               sign(i)   <= sign(i - 1);
               sleep1(i) <= sleep1(i - 1);
            end if;
         end if;

      end process if_proc;

   end generate lab0;

   c <= sig8 when (sign(19) = '0' and sleep1(19) = '0') else
        c_ONE;

   cprim_proc : process (CLK) is

      variable pommin : std_logic_vector(17 downto 0);

   begin

      if CLK'event and CLK = '1' then
         if (data_valid = '1') then
            if (min = cpom(c_LE)) then
               cprim <= cpom(c_LE);
            else
               cprim <= c_ONE;
            end if;

            cpom(0) <= c;
            pommin  := c;
            for i in 0 to c_LE - 1 loop
               cpom(i + 1) <= cpom(i);
               if (pommin > cpom(i)) then
                  pommin := cpom(i);
               end if;
            end loop;
         end if;
      end if;

      min <= pommin;

   end process cprim_proc;

   cprim2_proc : process (CLK) is

      variable pommax : std_logic_vector(17 downto 0);

   begin

      if CLK'event and CLK = '1' then
         if (data_valid = '1') then
            if (max = cpom2(0)) then
               cprim2 <= cpom2(0);
            else
               cprim2 <= c_ONE;
            end if;

            cpom2(0) <= cprim;
            pommax   := cprim;
            for i in 0 to c_LE - 1 loop
               cpom2(i + 1) <= cpom2(i);
               if (pommax > cpom2(i)) then
                  pommax := cpom2(i);
               end if;
            end loop;
         end if;
      end if;

      max <= pommax;

   end process cprim2_proc;

   sig10_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if (data_valid = '1') then
            sig10 <= c_ONE - cprim2 - f;
            if (sig10(17) = '0') then
               y <= sig10;
            else
               y <= c_ZERO;
            end if;
         end if;
      end if;

   end process sig10_proc;

   inst_gfir : nr_gfirhf
      port map (
         SLEEP       => gfir_sleep,
         CLK         => CLK,
         RESET       => RESET,
         RESET_MEM_N => RESET_MEM_N,
         BYPASS      => '0',
         XI          => y(17 downto 2),
         XQ          => y(17 downto 2),
         MADDRESSF0  => MADDRESSF0,
         MADDRESSF1  => MADDRESSF1,
         MIMO_EN     => MIMO_EN,
         SDIN        => SDIN,
         SCLK        => SCLK,
         SEN         => SEN,
         SDOUT       => SDOUT,
         OEN         => OEN,
         YI          => o1,
         YQ          => f1,
         XEN         => xen1,
         ODD         => ODD,
         HALF        => '1'
      );

   -- o <= o1(23 DOWNTO 6);
   -- f <= f1(24 DOWNTO 7);
   o <= o1(16 downto 0) & '0';
   f <= f1(17 downto 0);

   inst_adder5 : adder
      generic map (
         g_RES_N => 18, g_OP_N => 18, g_ADDI => 0
      )
      port map (
         DATAA => c_ONE,
         DATAB => o,
         RES   => b1
      );

   b_proc : process (CLK) is
   begin

      if CLK'event and CLK = '1' then
         if (data_valid = '1') then
            b <= b1;
         end if;
      end if;

   end process b_proc;

   xi_reg(0) <= xi1;
   xq_reg(0) <= xq1;

   -- lab1 : FOR i IN 1 TO 66 GENERATE

   lab1 : for i in 1 to c_DELAY generate

      if_proc2 : process (CLK) is
      begin

         if CLK'event and CLK = '1' then
            if (data_valid = '1') then
               xi_reg(i) <= xi_reg(i - 1);
               xq_reg(i) <= xq_reg(i - 1);
            end if;
         end if;

      end process if_proc2;

   end generate lab1;

   -- selsig <= "01000010"; --66
   xi2_proc : process (CLK) is
   begin

      if CLK'event and CLK = '1' then
         if (data_valid = '1') then
            xi2 <= xi_reg(c_DELAY);
            xq2 <= xq_reg(c_DELAY);
         end if;
      end if;

   end process xi2_proc;

   sig11_proc : process (CLK) is
   begin

      if rising_edge(CLK) then
         if (data_valid = '1') then
            sig11 <= signed(xi2) * signed(b);
            sig12 <= signed(xq2) * signed(b);
         end if;
      end if;

   end process sig11_proc;

   sig13 <= STD_LOGIC_VECTOR(sig11(32 downto 17));
   sig14 <= STD_LOGIC_VECTOR(sig12(32 downto 17));

   yi_proc : process (CLK) is
   begin

      if CLK'event and CLK = '1' then
         if (data_valid = '1') then
            if BYPASS = '0' then
               YI <= sig13;
               YQ <= sig14;
            else
               YI <= xi2(16 downto 1);
               YQ <= xq2(16 downto 1);
            end if;
         end if;
      end if;

   end process yi_proc;

end architecture struct;
