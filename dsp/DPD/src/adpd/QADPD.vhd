-----------------------------------------------------------------------------
-- FILE:   QADPD.vhd
-- DESCRIPTION:  Quadrature predistorter model
-- DATE:          10:55 AM Friday, December 19, 2018
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use ieee.math_real.all;
-- USE ieee.std_logic_arith.ALL;
use ieee.numeric_std.all;

entity qadpd is
   generic (
      g_N     : natural := 4; -- memory depth
      g_M     : natural := 3; -- nonlinearity
      g_MUL_N : natural := 18 -- precision
   );
   port (
      CLK         : in    std_logic;
      SCLK        : in    std_logic;
      RESET_N     : in    std_logic;
      RESET_MEM_N : in    std_logic; -- reset coefficients
      XPI         : in    std_logic_vector(13 downto 0);
      XPQ         : in    std_logic_vector(13 downto 0);
      YPI         : out   std_logic_vector(17 downto 0);
      YPQ         : out   std_logic_vector(17 downto 0);
      SPI_CTRL    : in    std_logic_vector(15 downto 0);
      SPI_DATA    : in    std_logic_vector(15 downto 0)
   );
end entity qadpd;

architecture structure of qadpd is

   component adder is
      generic (
         g_RES_N : natural := 18;
         g_OP_N  : natural := 18;
         g_ADDI  : natural := 1 -- addition addi==1
      );
      port (
         DATAA : in    std_logic_vector(g_OP_N - 1 downto 0);
         DATAB : in    std_logic_vector(g_OP_N - 1 downto 0);
         RES   : out   std_logic_vector(g_RES_N - 1 downto 0)
      );
   end component adder;

   ---------------------------------------------------------------------------
   constant c_EXTENS                                        : std_logic_vector(g_MUL_N - 18 downto 0) := (others => '0');
   signal   xip                                             : std_logic_vector(g_MUL_N - 1 downto 0);
   signal   xqp                                             : std_logic_vector(g_MUL_N - 1 downto 0);
   signal   xip1                                            : std_logic_vector(g_MUL_N - 1 downto 0);
   signal   xqp1                                            : std_logic_vector(g_MUL_N - 1 downto 0);
   signal   xip2                                            : std_logic_vector(g_MUL_N - 1 downto 0);
   signal   xqp2                                            : std_logic_vector(g_MUL_N - 1 downto 0);
   signal   xip3                                            : std_logic_vector(g_MUL_N - 1 downto 0);
   signal   xqp3                                            : std_logic_vector(g_MUL_N - 1 downto 0);
   signal   sig1,    sig2                                   : signed(2 * g_MUL_N - 1 downto 0);
   signal   sig3                                            : std_logic_vector(g_MUL_N - 1 downto 0);
   signal   sig4                                            : std_logic_vector(g_MUL_N - 1 downto 0);
   signal   ep                                              : std_logic_vector(g_MUL_N - 1 downto 0);
   signal   ep2                                             : std_logic_vector(g_MUL_N - 1 downto 0);

   type t_COLS_M_18B is array (g_M downto 0) of std_logic_vector(g_MUL_N - 1 downto 0);

   type t_COLS_M_18B_SIGNED is array (g_M downto 0) of signed(g_MUL_N - 1 downto 0);

   signal epprim,    epsec                                  : t_COLS_M_18B_SIGNED;

   type t_MATR_MM_18B_SIGNED is array (g_M downto 0) of t_COLS_M_18B_SIGNED;

   signal xiep_z,    xqep_z                                 : t_MATR_MM_18B_SIGNED;
   signal xiep_z2,   xqep_z2                                : t_MATR_MM_18B_SIGNED;

   type t_COLS_M_36B is array (g_M downto 0) of std_logic_vector(2 * g_MUL_N - 1 downto 0);

   type t_COLS_M_36B_SIGNED is array (g_M downto 0) of signed(2 * g_MUL_N - 1 downto 0);

   type t_MATR_NM_36B is array (g_N downto 0) of t_COLS_M_36B;

   type t_MATR_NM_36B_SIGNED is array (g_N downto 0) of t_COLS_M_36B_SIGNED;

   signal xiep_s,    xqep_s                                 : t_COLS_M_36B_SIGNED;

   type t_MATR_NM_18B is array (g_N downto 0) of t_COLS_M_18B;

   signal a                                                 : t_MATR_NM_18B;
   signal ap                                                : t_MATR_NM_18B;
   signal b                                                 : t_MATR_NM_18B;
   signal bp                                                : t_MATR_NM_18B;
   signal xiep,      xqep                                   : t_MATR_NM_18B;
   signal res1                                              : t_MATR_NM_36B_SIGNED;
   signal res2                                              : t_MATR_NM_36B_SIGNED;
   signal res3                                              : t_MATR_NM_36B_SIGNED;
   signal res4                                              : t_MATR_NM_36B_SIGNED;

   type t_COLS_M_31B is array (g_M downto 0) of std_logic_vector(g_MUL_N + 12 downto 0);

   type t_MATR_NM_31B is array (g_N downto 0) of t_COLS_M_31B;

   signal res1_s                                            : t_MATR_NM_31B;
   signal res2_s                                            : t_MATR_NM_31B;
   signal res3_s                                            : t_MATR_NM_31B;
   signal res4_s                                            : t_MATR_NM_31B;
   signal ijypi,     ijypq                                  : t_MATR_NM_36B;

   type t_COLS_0_36B is array (0 downto 0) of std_logic_vector(2 * g_MUL_N - 1 downto 0);

   type t_COLS_0_36B_SIGNED is array (0 downto 0) of signed(2 * g_MUL_N - 1 downto 0);

   type t_COLS_0_18B is array (0 downto 0) of std_logic_vector(g_MUL_N - 1 downto 0);

   type t_MATR_N0_18B is array (g_N downto 0) of t_COLS_0_18B;

   signal c                                                 : t_MATR_N0_18B;
   signal d                                                 : t_MATR_N0_18B;
   signal cp                                                : t_MATR_N0_18B;
   signal dp                                                : t_MATR_N0_18B;

   type t_MATR_N0_36B is array (g_N downto 0) of t_COLS_0_36B;

   type t_MATR_N0_36B_SIGNED is array (g_N downto 0) of t_COLS_0_36B_SIGNED;

   signal res5                                              : t_MATR_N0_36B_SIGNED;
   signal res6                                              : t_MATR_N0_36B_SIGNED;
   signal res7                                              : t_MATR_N0_36B_SIGNED;
   signal res8                                              : t_MATR_N0_36B_SIGNED;

   type t_COLS_0_31B is array (0 downto 0) of std_logic_vector(g_MUL_N + 12 downto 0);

   type t_MATR_N0_31B is array (g_N downto 0) of t_COLS_0_31B;

   signal res5_s                                            : t_MATR_N0_31B;
   signal res6_s                                            : t_MATR_N0_31B;
   signal res7_s                                            : t_MATR_N0_31B;
   signal res8_s                                            : t_MATR_N0_31B;

   signal iiqpi,     iiqpq                                  : t_MATR_N0_36B;

   constant c_ZER                                           : std_logic_vector(g_MUL_N - 17 downto 0) := (others => '0');
   constant c_ALL_ZEROS                                     : std_logic_vector(g_MUL_N - 5 downto 0)  := (others => '0'); -- [-16, 16]
   constant c_ALL_ONES                                      : std_logic_vector(g_MUL_N - 5 downto 0)  := (others => '1'); -- [-16, 16]

   type t_MATR_MM_36B is array (g_M downto 0) of t_COLS_M_36B;

   type t_MATR_NMM_36B is array (g_N downto 0) of t_MATR_MM_36B;

   signal ijypi_s,   ijypq_s                                : t_MATR_NMM_36B;

   type t_COLS_M1_36B is array (g_M + 1 downto 0) of std_logic_vector(2 * g_MUL_N - 1 downto 0);

   type t_MATR_NM1_36B is array (g_N downto 0) of t_COLS_M1_36B;

   signal iypi_s,    iypq_s                                 : t_MATR_NM1_36B;

   type t_MATR_0M1_36B is array (0 downto 0) of t_COLS_M1_36B;

   type t_MATR_N0M1_36B is array (g_N downto 0) of t_MATR_0M1_36B;

   signal iiqpi_s,   iiqpq_s                                : t_MATR_N0M1_36B;

   type t_COLS_N_36B is array (g_N downto 0) of std_logic_vector(2 * g_MUL_N - 1 downto 0);

   type t_MATR_NN_36B is array (g_N downto 0) of t_COLS_N_36B;

   signal ypi_s,     ypq_s                                  : t_MATR_NN_36B;
   signal ypi_s2,    ypq_s2                                 : t_COLS_N_36B;

   signal sigi,      sigq                                   : std_logic_vector(g_MUL_N - 5 downto 0);                     -- [-16, 16]
   signal address_i, address_j                              : std_logic_vector(4 downto 0);

begin

   address_i <= '0' & SPI_CTRL(7 downto 4);
   address_j <= '0' & SPI_CTRL(3 downto 0);

   a_proc : process (RESET_MEM_N, SCLK) is -- was  reset_n
   begin

      if RESET_MEM_N = '0' then
         for i in 0 to g_N loop
            for j in 0 to g_M loop
               a(i)(j)  <= (others => '0');
               ap(i)(j) <= (others => '0');
               b(i)(j)  <= (others => '0');
               bp(i)(j) <= (others => '0');
            end loop;
            for j in 0 to 0 loop
               c(i)(j)  <= (others => '0');
               d(i)(j)  <= (others => '0');
               cp(i)(j) <= (others => '0');
               dp(i)(j) <= (others => '0');
            end loop;
         end loop;

         a(0)(0)  <= x"2000" & c_ZER;                 -- [-4, 4]
         ap(0)(0) <= x"2000" & c_ZER;

      -- 2^^15
      elsif (SCLK'event and SCLK = '1') then
         if (SPI_CTRL(15 downto 12) = "0001") then    -- a coeff
            ap(CONV_INTEGER(address_i))(CONV_INTEGER(address_j)) <= SPI_DATA & SPI_CTRL(9 downto 8);
         elsif (SPI_CTRL(15 downto 12) = "0010") then -- b coeff
            bp(CONV_INTEGER(address_i))(CONV_INTEGER(address_j)) <= SPI_DATA & SPI_CTRL(9 downto 8);
         elsif (SPI_CTRL(15 downto 12) = "0011") then -- c coeff
            cp(CONV_INTEGER(address_i))(0) <= SPI_DATA & SPI_CTRL(9 downto 8);
         elsif (SPI_CTRL(15 downto 12) = "0100") then -- d coeff
            dp(CONV_INTEGER(address_i))(0) <= SPI_DATA & SPI_CTRL(9 downto 8);
         elsif (SPI_CTRL(15 downto 12) = "1111") then -- update all coeffs
            for i in 0 to g_N loop
               for j in 0 to g_M loop
                  a(i)(j) <= ap(i)(j);
                  b(i)(j) <= bp(i)(j);
               end loop;
               for j in 0 to 0 loop
                  c(i)(j) <= cp(i)(j);
                  d(i)(j) <= dp(i)(j);
               end loop;
            end loop;
         end if;
      end if;

   end process a_proc;

   xip_proc : process (CLK) is
   begin

      if (CLK'event and CLK = '1') then
         xip <= XPI(13) & XPI(13) & XPI(13) & XPI & c_EXTENS; -- xpi,xpq 14-bits [-8191,8192]
         xqp <= XPQ(13) & XPQ(13) & XPQ(13) & XPQ & c_EXTENS;
      end if;

   end process xip_proc;

   sig1_proc : process (CLK) is
   begin

      if (CLK'event and CLK = '1') then
         sig1                       <= signed(xip) * signed(xip);                                  -- 2^^14 x 2^^14 = 2^^28
         sig2                       <= signed(xqp) * signed(xqp);
         sig3(g_MUL_N - 1 downto 0) <= STD_LOGIC_VECTOR(sig1(2 * g_MUL_N - 5 downto g_MUL_N - 4)); -- FS  (31:14)  0001.00 ... 00
         sig4(g_MUL_N - 1 downto 0) <= STD_LOGIC_VECTOR(sig2(2 * g_MUL_N - 5 downto g_MUL_N - 4)); -- FS  -- 2^^14

         xip1 <= xip;
         xqp1 <= xqp;
         xip2 <= xip1;                                                                             -- 2^^14
         xqp2 <= xqp1;
      end if;

   end process sig1_proc;

   inst_add1 : adder
      generic map (
         g_RES_N => g_MUL_N, g_OP_N => g_MUL_N, g_ADDI => 1
      )
      port map (
         DATAA => sig3,
         DATAB => sig4,
         RES   => ep
      );

   xip3_proc : process (CLK) is
   begin

      if (CLK'event and CLK = '1') then
         xip3 <= xip2; -- 2^^14
         xqp3 <= xqp2;
         ep2  <= ep;   -- 2^^14
      end if;

   end process xip3_proc;

   xiep_z(0)(0) <= signed(xip3);
   xqep_z(0)(0) <= signed(xqp3);
   epprim(0)    <= signed(ep2);

   l1 : for j in 1 to g_M generate -- nonlinearity
      -- ovo su vrste
      if_proc : process (CLK) is
      begin

         if (CLK'event and CLK = '1') then
            xiep_s(j - 1) <= xiep_z(j - 1)(j - 1) * epprim(j - 1);              -- 2^^28
            xqep_s(j - 1) <= xqep_z(j - 1)(j - 1) * epprim(j - 1);
            xiep_z(j)(j)  <= xiep_s(j - 1)(2 * g_MUL_N - 5 downto g_MUL_N - 4); -- [31 30 29 28 .. 15 14]
            xqep_z(j)(j)  <= xqep_s(j - 1)(2 * g_MUL_N - 5 downto g_MUL_N - 4); -- [0  0  0  1  .. 0  0]
            epsec(j)      <= epprim(j - 1);
            epprim(j)     <= epsec(j);
         end if;

      end process if_proc;

      -- FS  -- 2^^14

      l2 : for k in 0 to j - 1 generate

         if_proc2 : process (CLK) is
         begin

            if (CLK'event and CLK = '1') then
               xiep_z2(j)(k) <= xiep_z(j - 1)(k);
               xqep_z2(j)(k) <= xqep_z(j - 1)(k);

               xiep_z(j)(k) <= xiep_z2(j)(k);
               xqep_z(j)(k) <= xqep_z2(j)(k);
            end if;

         end process if_proc2;

      end generate l2;

   end generate l1;

   l3 : for j in 0 to g_M generate -- nonlinearity
      xiep(0)(j) <= std_logic_vector(xiep_z(g_M)(j));
      xqep(0)(j) <= std_logic_vector(xqep_z(g_M)(j));
   end generate l3;

   l4 : for i in g_N downto 1 generate

      l5 : for j in 0 to g_M generate

         if_proc3 : process (CLK) is -- , reset_n
         begin

            if (CLK'event and CLK = '1') then
               xiep(i)(j) <= xiep(i - 1)(j);
               xqep(i)(j) <= xqep(i - 1)(j);
            end if;

         end process if_proc3;

      end generate l5;

   end generate l4;

   -------------------------------------------

   l6 : for i in 0 to g_N generate

      l7 : for j in 0 to g_M generate

         if_proc4 : process (CLK) is
         begin

            if (CLK'event and CLK = '1') then
               res1(i)(j) <= signed(a(i)(j)) * signed(xiep(i)(j));
               res2(i)(j) <= signed(b(i)(j)) * signed(xqep(i)(j));
               res3(i)(j) <= signed(a(i)(j)) * signed(xqep(i)(j));
               res4(i)(j) <= signed(b(i)(j)) * signed(xiep(i)(j));
               -- res1_s(i)(j) <= STD_LOGIC_VECTOR(res1(i)(j)(2 * mul_n - 6 downto 0 ));
               -- res2_s(i)(j) <= STD_LOGIC_VECTOR(res2(i)(j)(2 * mul_n - 6 downto 0 ));
               -- res3_s(i)(j) <= STD_LOGIC_VECTOR(res3(i)(j)(2 * mul_n - 6 downto 0 ));
               -- res4_s(i)(j) <= STD_LOGIC_VECTOR(res4(i)(j)(2 * mul_n - 6 downto 0 ));
               res1_s(i)(j) <= STD_LOGIC_VECTOR(res1(i)(j)(2 * g_MUL_N - 1 downto g_MUL_N - 13));
               res2_s(i)(j) <= STD_LOGIC_VECTOR(res2(i)(j)(2 * g_MUL_N - 1 downto g_MUL_N - 13));
               res3_s(i)(j) <= STD_LOGIC_VECTOR(res3(i)(j)(2 * g_MUL_N - 1 downto g_MUL_N - 13));
               res4_s(i)(j) <= STD_LOGIC_VECTOR(res4(i)(j)(2 * g_MUL_N - 1 downto g_MUL_N - 13));
            end if;

         end process if_proc4;

         inst_add2 : adder
            generic map (
               g_RES_N => 2 * g_MUL_N, g_OP_N => g_MUL_N + 13, g_ADDI => 0
            ) -- subtraction
            port map (
               DATAA => res1_s(i)(j),
               DATAB => res2_s(i)(j),
               RES   => ijypi(i)(j)
            );

         inst_add3 : adder
            generic map (
               g_RES_N => 2 * g_MUL_N, g_OP_N => g_MUL_N + 13, g_ADDI => 1
            ) -- addition
            port map (
               DATAA => res3_s(i)(j),
               DATAB => res4_s(i)(j),
               RES   => ijypq(i)(j)
            );

         if_proc5 : process (CLK) is -- 1. ppl
         begin

            if (CLK'event and CLK = '1') then -- pipeline
               ijypi_s(i)(j)(0) <= ijypi(i)(j);
               ijypq_s(i)(j)(0) <= ijypq(i)(j);
            end if;

         end process if_proc5;

         l8 : for k in 1 to g_M generate -- from 2. to M+1 ppl

            if_proc6 : process (CLK) is
            begin

               if (CLK'event and CLK = '1') then -- pipeline
                  ijypi_s(i)(j)(k) <= ijypi_s(i)(j)(k - 1);
                  ijypq_s(i)(j)(k) <= ijypq_s(i)(j)(k - 1);
               end if;

            end process if_proc6;

         end generate l8;

      end generate l7;

      -- ovde fali proces sa taktom
      if_proc7 : process (CLK) is
      begin

         if (CLK'event and CLK = '1') then    -- 2 ppl.
            iypi_s(i)(0) <= ijypi_s(i)(0)(0); -- init.
            iypq_s(i)(0) <= ijypq_s(i)(0)(0);
         end if;

      end process if_proc7;

      l9 : for k in 1 to g_M generate

         if_proc8 : process (CLK) is
         begin

            if (CLK'event and CLK = '1') then -- pipeline  3. to M+2 ppl
               iypi_s(i)(k) <= iypi_s(i)(k - 1) + ijypi_s(i)(k)(k);
               iypq_s(i)(k) <= iypq_s(i)(k - 1) + ijypq_s(i)(k)(k);
            end if;

         end process if_proc8;

      end generate l9;

      ----------------------------------
      ---- complex part

      l10 : for j in 0 to 0 generate -- nonlinearity

         if_proc9 : process (CLK) is
         begin

            if (CLK'event and CLK = '1') then
               res5(i)(j) <= signed(c(i)(j)) * signed(xiep(i)(j));
               res6(i)(j) <= signed(d(i)(j)) * signed(xqep(i)(j));
               res7(i)(j) <= signed(d(i)(j)) * signed(xiep(i)(j));
               res8(i)(j) <= signed(c(i)(j)) * signed(xqep(i)(j));
               -- res5_s(i)(j) <= STD_LOGIC_VECTOR(res5(i)(j)(2 * mul_n - 6 downto 0));
               -- res6_s(i)(j) <= STD_LOGIC_VECTOR(res6(i)(j)(2 * mul_n - 6 downto 0));
               -- res7_s(i)(j) <= STD_LOGIC_VECTOR(res7(i)(j)(2 * mul_n - 6 downto 0));
               -- res8_s(i)(j) <= STD_LOGIC_VECTOR(res8(i)(j)(2 * mul_n - 6 downto 0));
               res5_s(i)(j) <= STD_LOGIC_VECTOR(res5(i)(j)(2 * g_MUL_N - 1 downto g_MUL_N - 13));
               res6_s(i)(j) <= STD_LOGIC_VECTOR(res6(i)(j)(2 * g_MUL_N - 1 downto g_MUL_N - 13));
               res7_s(i)(j) <= STD_LOGIC_VECTOR(res7(i)(j)(2 * g_MUL_N - 1 downto g_MUL_N - 13));
               res8_s(i)(j) <= STD_LOGIC_VECTOR(res8(i)(j)(2 * g_MUL_N - 1 downto g_MUL_N - 13));
            end if;

         end process if_proc9;

         inst_add4 : adder
            generic map (
               g_RES_N => 2 * g_MUL_N, g_OP_N => g_MUL_N + 13, g_ADDI => 1
            ) -- addition
            port map (
               DATAA => res5_s(i)(j),
               DATAB => res6_s(i)(j),
               RES   => iiqpi(i)(j)
            );

         inst_add5 : adder
            generic map (
               g_RES_N => 2 * g_MUL_N, g_OP_N => g_MUL_N + 13, g_ADDI => 0
            ) -- subtraction
            port map (
               DATAA => res7_s(i)(j),
               DATAB => res8_s(i)(j),
               RES   => iiqpq(i)(j)
            );

         if_proc10 : process (CLK) is -- 1. ppl
         begin

            if (CLK'event and CLK = '1') then
               iiqpi_s(i)(0)(0) <= iiqpi(i)(0);
               iiqpq_s(i)(0)(0) <= iiqpq(i)(0);
            end if;

         end process if_proc10;

         l11 : for k in 1 to g_M + 1 generate -- from 2. to M+2 ppl

            if_proc11 : process (CLK) is
            begin

               if (CLK'event and CLK = '1') then -- pipeline
                  iiqpi_s(i)(0)(k) <= iiqpi_s(i)(0)(k - 1);
                  iiqpq_s(i)(0)(k) <= iiqpq_s(i)(0)(k - 1);
               end if;

            end process if_proc11;

         end generate l11;

         if_proc12 : process (CLK) is
         begin

            if (CLK'event and CLK = '1') then -- pipeline
               iypi_s(i)(g_M + 1) <= iypi_s(i)(g_M) + iiqpi_s(i)(0)(g_M + 1);
               iypq_s(i)(g_M + 1) <= iypq_s(i)(g_M) + iiqpq_s(i)(0)(g_M + 1);
            end if;

         end process if_proc12;

      end generate l10;

   end generate l6;

   ypi_s(0)(0) <= iypi_s(0)(g_M + 1);
   ypq_s(0)(0) <= iypq_s(0)(g_M + 1); -- memory

   if_proc13 : process (CLK) is
   begin

      if (CLK'event and CLK = '1') then   -- pipeline
         ypi_s2(0) <= iypi_s(0)(g_M + 1);
         ypq_s2(0) <= iypq_s(0)(g_M + 1); -- memory
      end if;

   end process if_proc13;

   l12 : for i in 1 to g_N generate

      ypi_s(i)(0) <= iypi_s(i)(g_M + 1);
      ypq_s(i)(0) <= iypq_s(i)(g_M + 1); -- memory

      l13 : for k in 1 to g_N generate

         if_proc14 : process (CLK) is
         begin

            if (CLK'event and CLK = '1') then -- pipeline
               ypi_s(i)(k) <= ypi_s(i)(k - 1);
               ypq_s(i)(k) <= ypq_s(i)(k - 1);
            end if;

         end process if_proc14;

      end generate l13;

      if_proc15 : process (CLK) is
      begin

         if (CLK'event and CLK = '1') then            -- pipeline
            ypi_s2(i) <= ypi_s2(i - 1) + ypi_s(i)(i);
            ypq_s2(i) <= ypq_s2(i - 1) + ypq_s(i)(i); -- memory
         end if;

      end process if_proc15;

   end generate l12;

   sigi <= ypi_s2(g_N)(2 * g_MUL_N - 1) & ypi_s2(g_N)(2 * g_MUL_N - 1) & ypi_s2(g_N)(2 * g_MUL_N - 1 downto g_MUL_N + 6);
   sigq <= ypq_s2(g_N)(2 * g_MUL_N - 1) & ypq_s2(g_N)(2 * g_MUL_N - 1) & ypq_s2(g_N)(2 * g_MUL_N - 1 downto g_MUL_N + 6);

   ypi_proc : process (CLK) is
   begin

      if (CLK'event and CLK = '1') then                           -- pipeline
         if (sigi = c_ALL_ZEROS) then
            YPI <= ypi_s2(g_N)(g_MUL_N + 6 downto g_MUL_N - 11);  -- [-4, 4]
         elsif (sigi = c_ALL_ONES) then
            YPI <= ypi_s2(g_N)(g_MUL_N + 6 downto g_MUL_N - 11);  -- [-4, 4]
         elsif sigi(g_MUL_N - 5) = '0' then
            YPI <= (17 => '0', others => '1');
         else
            YPI <= (17 => '1', others => '0');
         end if;
      end if;

   end process ypi_proc;

   ypq_proc : process (CLK) is
   begin

      if (CLK'event and CLK = '1') then -- pipeline
         if (sigq = c_ALL_ZEROS) then
            YPQ <= ypq_s2(g_N)(g_MUL_N + 6 downto g_MUL_N - 11);
         elsif (sigq = c_ALL_ONES) then
            YPQ <= ypq_s2(g_N)(g_MUL_N + 6 downto g_MUL_N - 11);
         elsif sigq(g_MUL_N - 5) = '0' then
            YPQ <= (17 => '0', others => '1');
         else
            YPQ <= (17 => '1', others => '0');
         end if;
      end if;

   end process ypq_proc;

end architecture structure;
