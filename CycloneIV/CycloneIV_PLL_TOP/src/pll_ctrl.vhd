-- ----------------------------------------------------------------------------
-- FILE:          pll_ctrl.vhd
-- DESCRIPTION:   PLL control module
-- DATE:          3:32 PM Friday, May 11, 2018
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

entity pll_ctrl is
   generic (
      g_N_PLL       : integer := 2
   );
   port (
      -- Status Inputs
      PLLCFG_BUSY              : in    std_logic_vector(g_N_PLL - 1 downto 0);
      PLLCFG_DONE              : in    std_logic_vector(g_N_PLL - 1 downto 0);
      -- PLL Lock flags
      PLL_LOCK                 : in    std_logic_vector(g_N_PLL - 1 downto 0);
      -- PLL Configuratioin Related
      PHCFG_MODE               : out   std_logic;
      PHCFG_TST                : out   std_logic;
      PHCFG_START              : out   std_logic_vector(g_N_PLL - 1 downto 0); --
      PLLCFG_START             : out   std_logic_vector(g_N_PLL - 1 downto 0); --
      PLLRST_START             : out   std_logic_vector(g_N_PLL - 1 downto 0); --
      PHCFG_UPDN               : out   std_logic;                              --
      CNT_IND                  : out   std_logic_vector(4 downto 0);           --
      CNT_PHASE                : out   std_logic_vector(15 downto 0);          --
      PLLCFG_DATA              : out   std_logic_vector(143 downto 0);
      AUTO_PHCFG_DONE          : in    std_logic_vector(g_N_PLL - 1 downto 0);
      AUTO_PHCFG_ERR           : in    std_logic_vector(g_N_PLL - 1 downto 0);
      AUTO_PHCFG_SMPLS         : out   std_logic_vector(15 downto 0);
      AUTO_PHCFG_STEP          : out   std_logic_vector(15 downto 0);

      -- pllcfg ports
      -- to pllcfg
      -- Status Inputs
      OUT_PLLCFG_BUSY          : out   std_logic;
      OUT_PLLCFG_DONE          : out   std_logic;
      OUT_PHCFG_DONE           : out   std_logic;
      OUT_PHCFG_ERROR          : out   std_logic;
      -- PLL Lock flags
      OUT_PLL_LOCK             : out   std_logic_vector(15 downto 0);
      --  from pllcfg
      -- PLL Configuratioin Related
      IN_PHCFG_START           : in    std_logic;                              --
      IN_PLLCFG_START          : in    std_logic;                              --
      IN_PLLRST_START          : in    std_logic;                              --
      IN_PHCFG_UPDN            : in    std_logic;                              --
      IN_CNT_IND               : in    std_logic_vector(4 downto 0);           --
      IN_PLL_IND               : in    std_logic_vector(4 downto 0);           --
      IN_PHCFG_MODE            : in    std_logic;
      IN_PHCFG_TST             : in    std_logic;

      IN_CNT_PHASE             : in    std_logic_vector(15 downto 0);          --
      IN_CHP_CURR              : in    std_logic_vector(2 downto 0);           --
      IN_PLLCFG_VCODIV         : in    std_logic;                              --
      IN_PLLCFG_LF_RES         : in    std_logic_vector(4 downto 0);           -- (for Cyclone IV)
      IN_PLLCFG_LF_CAP         : in    std_logic_vector(1 downto 0);           -- (for cyclone IV)

      IN_M_ODDDIV              : in    std_logic;                              --
      IN_M_BYP                 : in    std_logic;                              --
      IN_N_ODDDIV              : in    std_logic;                              --
      IN_N_BYP                 : in    std_logic;                              --

      IN_C0_ODDDIV             : in    std_logic;                              --
      IN_C0_BYP                : in    std_logic;                              --
      IN_C1_ODDDIV             : in    std_logic;                              --
      IN_C1_BYP                : in    std_logic;                              --
      IN_C2_ODDDIV             : in    std_logic;                              --
      IN_C2_BYP                : in    std_logic;                              --
      IN_C3_ODDDIV             : in    std_logic;                              --
      IN_C3_BYP                : in    std_logic;                              --
      IN_C4_ODDDIV             : in    std_logic;                              --
      IN_C4_BYP                : in    std_logic;                              --
      IN_N_CNT                 : in    std_logic_vector(15 downto 0);          --
      IN_M_CNT                 : in    std_logic_vector(15 downto 0);          --
      IN_C0_CNT                : in    std_logic_vector(15 downto 0);          --
      IN_C1_CNT                : in    std_logic_vector(15 downto 0);          --
      IN_C2_CNT                : in    std_logic_vector(15 downto 0);          --
      IN_C3_CNT                : in    std_logic_vector(15 downto 0);          --
      IN_C4_CNT                : in    std_logic_vector(15 downto 0);          --
      IN_AUTO_PHCFG_SMPLS      : in    std_logic_vector(15 downto 0);
      IN_AUTO_PHCFG_STEP       : in    std_logic_vector(15 downto 0)
   );
end entity pll_ctrl;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of pll_ctrl is

   -- declare signals,  components here
   signal pll_ind                 : std_logic_vector(4 downto 0);
   signal chp_curr                : std_logic_vector(2 downto 0);
   signal pllcfg_vcodiv           : std_logic;
   signal pllcfg_lf_res           : std_logic_vector(4 downto 0);
   signal pllcfg_lf_cap           : std_logic_vector(1 downto 0);
   signal m_odddiv                : std_logic;                     --
   signal m_byp                   : std_logic;                     --
   signal n_odddiv                : std_logic;                     --
   signal n_byp                   : std_logic;                     --
   signal c0_odddiv               : std_logic;                     --
   signal c0_byp                  : std_logic;                     --
   signal c1_odddiv               : std_logic;                     --
   signal c1_byp                  : std_logic;                     --
   signal c2_odddiv               : std_logic;                     --
   signal c2_byp                  : std_logic;                     --
   signal c3_odddiv               : std_logic;                     --
   signal c3_byp                  : std_logic;                     --
   signal c4_odddiv               : std_logic;                     --
   signal c4_byp                  : std_logic;                     --
   signal n_cnt                   : std_logic_vector(15 downto 0); --
   signal m_cnt                   : std_logic_vector(15 downto 0); --
   signal m_frac                  : std_logic_vector(31 downto 0); --
   signal c0_cnt                  : std_logic_vector(15 downto 0); --
   signal c1_cnt                  : std_logic_vector(15 downto 0); --
   signal c2_cnt                  : std_logic_vector(15 downto 0); --
   signal c3_cnt                  : std_logic_vector(15 downto 0); --
   signal c4_cnt                  : std_logic_vector(15 downto 0); --

   signal pllcfg_busy_bit         : std_logic;
   signal pllcfg_busy_vect        : std_logic_vector(15 downto 0);

   signal pllcfg_done_bit         : std_logic;
   signal pllcfg_done_vect        : std_logic_vector(15 downto 0);

   signal auto_phcfg_done_bit     : std_logic;
   signal auto_phcfg_done_vect    : std_logic_vector(15 downto 0);

   signal auto_phcfg_err_bit      : std_logic;
   signal auto_phcfg_err_vect     : std_logic_vector(15 downto 0);

   signal pll_lock_vect           : std_logic_vector(15 downto 0);

   signal phcfg_start_vect        : std_logic_vector(15 downto 0);
   signal pllcfg_start_vect       : std_logic_vector(15 downto 0);
   signal pllrst_start_vect       : std_logic_vector(15 downto 0);

   signal phcfg_start_bit         : std_logic;
   signal pllcfg_start_bit        : std_logic;
   signal pllrst_start_bit        : std_logic;

   signal pllcfg_data_rev         : std_logic_vector(143 downto 0);

begin

   pllcfg_busy_vect(g_N_PLL - 1 downto 0) <= PLLCFG_BUSY;
   pllcfg_busy_vect(15 downto g_N_PLL)    <= (others => '0');

   pllcfg_done_vect(g_N_PLL - 1 downto 0) <= PLLCFG_DONE;
   pllcfg_done_vect(15 downto g_N_PLL)    <= (others => '0');

   auto_phcfg_done_vect(g_N_PLL - 1 downto 0) <= AUTO_PHCFG_DONE;
   auto_phcfg_done_vect(15 downto g_N_PLL)    <= (others => '0');

   auto_phcfg_err_vect(g_N_PLL - 1 downto 0) <= AUTO_PHCFG_ERR;
   auto_phcfg_err_vect(15 downto g_N_PLL)    <= (others => '0');

   pll_lock_vect(g_N_PLL - 1 downto 0) <= PLL_LOCK;
   pll_lock_vect(15 downto g_N_PLL)    <= (others => '0');

   pllcfg_busy_bit_proc : process (pll_ind, pllcfg_busy_vect, pllcfg_done_vect) is
   begin

      pllcfg_busy_bit <= pllcfg_busy_vect(to_integer(unsigned(pll_ind)));
      pllcfg_done_bit <= pllcfg_done_vect(to_integer(unsigned(pll_ind)));

   end process pllcfg_busy_bit_proc;

   auto_phcfg_done_bit_proc : process (pll_ind, auto_phcfg_done_vect, auto_phcfg_err_vect) is
   begin

      auto_phcfg_done_bit <= auto_phcfg_done_vect(to_integer(unsigned(pll_ind)));
      auto_phcfg_err_bit  <= auto_phcfg_err_vect(to_integer(unsigned(pll_ind)));

   end process auto_phcfg_done_bit_proc;

   phcfg_start_vect_proc : process (pll_ind, phcfg_start_bit) is
   begin

      phcfg_start_vect                                <= (others => '0');
      phcfg_start_vect(to_integer(unsigned(pll_ind))) <= phcfg_start_bit;

   end process phcfg_start_vect_proc;

   pllcfg_start_vect_proc : process (pll_ind, pllcfg_start_bit) is
   begin

      pllcfg_start_vect                                <= (others => '0');
      pllcfg_start_vect(to_integer(unsigned(pll_ind))) <= pllcfg_start_bit;

   end process pllcfg_start_vect_proc;

   pllrst_start_vect_proc : process (pll_ind, pllrst_start_bit) is
   begin

      pllrst_start_vect                                <= (others => '0');
      pllrst_start_vect(to_integer(unsigned(pll_ind))) <= pllrst_start_bit;

   end process pllrst_start_vect_proc;

   PHCFG_START  <= phcfg_start_vect(g_N_PLL - 1 downto 0);
   PLLCFG_START <= pllcfg_start_vect(g_N_PLL - 1 downto 0);
   PLLRST_START <= pllrst_start_vect(g_N_PLL - 1 downto 0);

   OUT_PLLCFG_BUSY <= pllcfg_busy_bit;
   OUT_PLLCFG_DONE <= pllcfg_done_bit;
   OUT_PHCFG_DONE  <= auto_phcfg_done_bit;
   OUT_PHCFG_ERROR <= auto_phcfg_err_bit;
   OUT_PLL_LOCK    <= pll_lock_vect;

   phcfg_start_bit  <= IN_PHCFG_START;
   pllcfg_start_bit <= IN_PLLCFG_START;
   pllrst_start_bit <= IN_PLLRST_START;

   PHCFG_UPDN       <= IN_PHCFG_UPDN;
   CNT_IND          <= IN_CNT_IND;
   pll_ind          <= IN_PLL_IND;
   PHCFG_MODE       <= IN_PHCFG_MODE;
   PHCFG_TST        <= IN_PHCFG_TST;
   CNT_PHASE        <= IN_CNT_PHASE;
   chp_curr         <= IN_CHP_CURR;
   pllcfg_vcodiv    <= IN_PLLCFG_VCODIV;
   pllcfg_lf_res    <= IN_PLLCFG_LF_RES;
   pllcfg_lf_cap    <= IN_PLLCFG_LF_CAP;
   m_odddiv         <= IN_M_ODDDIV;
   m_byp            <= IN_M_BYP;
   n_odddiv         <= IN_N_ODDDIV;
   n_byp            <= IN_N_BYP;
   c0_odddiv        <= IN_C0_ODDDIV;
   c0_byp           <= IN_C0_BYP;
   c1_odddiv        <= IN_C1_ODDDIV;
   c1_byp           <= IN_C1_BYP;
   c2_odddiv        <= IN_C2_ODDDIV;
   c2_byp           <= IN_C2_BYP;
   c3_odddiv        <= IN_C3_ODDDIV;
   c3_byp           <= IN_C3_BYP;
   c4_odddiv        <= IN_C4_ODDDIV;
   c4_byp           <= IN_C4_BYP;
   n_cnt            <= IN_N_CNT;
   m_cnt            <= IN_M_CNT;
   c0_cnt           <= IN_C0_CNT;
   c1_cnt           <= IN_C1_CNT;
   c2_cnt           <= IN_C2_CNT;
   c3_cnt           <= IN_C3_CNT;
   c4_cnt           <= IN_C4_CNT;
   AUTO_PHCFG_SMPLS <= IN_AUTO_PHCFG_SMPLS;
   AUTO_PHCFG_STEP  <= IN_AUTO_PHCFG_STEP;

   pllcfg_data_rev <= "00" & pllcfg_lf_cap & pllcfg_lf_res & pllcfg_vcodiv & "00000" & chp_curr &
   -- N
                      n_byp & n_cnt (15 downto 8) &
                      n_odddiv & n_cnt (7 downto 0) &
   -- M
                      m_byp & m_cnt (15 downto 8) &
                      m_odddiv & m_cnt (7 downto 0) &
                      c0_byp & c0_cnt (15 downto 8) & -- c0
                      c0_odddiv & c0_cnt (7 downto 0) &
                      c1_byp & c1_cnt (15 downto 8) & -- c1
                      c1_odddiv & c1_cnt (7 downto 0) &
                      c2_byp & c2_cnt (15 downto 8) & -- c2
                      c2_odddiv & c2_cnt (7 downto 0) &
                      c3_byp & c3_cnt (15 downto 8) & -- c3
                      c3_odddiv & c3_cnt (7 downto 0) &
                      c4_byp & c4_cnt (15 downto 8) & -- c4
                      c4_odddiv & c4_cnt (7 downto 0);

   for_lop : for i in 0 to 143 generate
      pllcfg_data(i) <= pllcfg_data_rev(143 - i);
   end generate for_lop;

end architecture arch;




