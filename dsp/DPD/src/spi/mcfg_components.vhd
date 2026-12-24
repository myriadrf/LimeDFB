-- ----------------------------------------------------------------------------
-- FILE:  mcfg_components.vhd
-- DESCRIPTION:  This package contains all component declarations.
-- DATE:  Dec 31, 2013
-- AUTHOR(s):  Lime Microsystems
-- REVISION
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

-- ----------------------------------------------------------------------------
-- Package declaration
-- ----------------------------------------------------------------------------

package mcfg_components is

   -- ----------------------------------------------------------------------------

   -- ----------------------------------------------------------------------------
   component mcfg32w_fsm is
      port (
         ADDRESS      : in    std_logic_vector(9 downto 0);  -- Hardware address
         INST_REG     : in    std_logic_vector(15 downto 0); -- Instruction register (read only here)
         SCLK         : in    std_logic;                     -- Serial clock
         SEN          : in    std_logic;                     -- Serial enable
         RESET        : in    std_logic;                     -- Reset
         INST_REG_EN  : out   std_logic;                     -- Instruction register enable
         DIN_REG_EN   : out   std_logic;                     -- Data in register enable
         DOUT_REG_SEN : out   std_logic;                     -- Data out register shift enable
         DOUT_REG_LEN : out   std_logic;                     -- Data out register load enable
         MEM_WE       : out   std_logic;                     -- Memory write enable
         OE           : out   std_logic;                     -- Output enable
         STATEO       : out   std_logic_vector(5 downto 0)
      );
   end component mcfg32w_fsm;

   -- ----------------------------------------------------------------------------
   component mcfg32wm_fsm is
      port (
         ADDRESS      : in    std_logic_vector(9 downto 0);  -- Hardware address
         MIMO_EN      : in    std_logic;
         INST_REG     : in    std_logic_vector(15 downto 0); -- Instruction register (read only here)
         SCLK         : in    std_logic;                     -- Serial clock
         SEN          : in    std_logic;                     -- Serial enable
         RESET        : in    std_logic;                     -- Reset
         INST_REG_EN  : out   std_logic;                     -- Instruction register enable
         DIN_REG_EN   : out   std_logic;                     -- Data in register enable
         DOUT_REG_SEN : out   std_logic;                     -- Data out register shift enable
         DOUT_REG_LEN : out   std_logic;                     -- Data out register load enable
         MEM_WE       : out   std_logic;                     -- Memory write enable
         OE           : out   std_logic;                     -- Output enable
         STATEO       : out   std_logic_vector(5 downto 0)
      );
   end component mcfg32wm_fsm;

   -- ----------------------------------------------------------------------------
   component mcfg32wmp_fsm is
      port (
         ADDRESS      : in    std_logic_vector(9 downto 0);  -- Hardware address
         MIMO_EN      : in    std_logic;
         INST_REG     : in    std_logic_vector(15 downto 0); -- Instruction register (read only here)
         SCLK         : in    std_logic;                     -- Serial clock
         SEN          : in    std_logic;                     -- Serial enable
         RESET        : in    std_logic;                     -- Reset
         INST_REG_EN  : out   std_logic;                     -- Instruction register enable
         DIN_REG_EN   : out   std_logic;                     -- Data in register enable
         DOUT_REG_SEN : out   std_logic;                     -- Data out register shift enable
         DOUT_REG_LEN : out   std_logic;                     -- Data out register load enable
         MEM_WE       : out   std_logic;                     -- Memory write enable
         OE           : out   std_logic;                     -- Output enable
         STATEO       : out   std_logic_vector(5 downto 0);

         IODIR        : out   std_logic; -- IO pin direction control
         MODE         : in    std_logic  -- 3 or 4 SPI mode
      );
   end component mcfg32wmp_fsm;

   -- ----------------------------------------------------------------------------
   component mcfg64w_fsm is
      port (
         ADDRESS      : in    std_logic_vector(8 downto 0);  -- Hardware address
         INST_REG     : in    std_logic_vector(15 downto 0); -- Instruction register (read only here)
         SCLK         : in    std_logic;                     -- Serial clock
         SEN          : in    std_logic;                     -- Serial enable
         RESET        : in    std_logic;                     -- Reset
         INST_REG_EN  : out   std_logic;                     -- Instruction register enable
         DIN_REG_EN   : out   std_logic;                     -- Data in register enable
         DOUT_REG_SEN : out   std_logic;                     -- Data out register shift enable
         DOUT_REG_LEN : out   std_logic;                     -- Data out register load enable
         MEM_WE       : out   std_logic;                     -- Memory write enable
         OE           : out   std_logic;                     -- Output enable
         STATEO       : out   std_logic_vector(5 downto 0)
      );
   end component mcfg64w_fsm;

   -- ----------------------------------------------------------------------------
   component mcfg64wm_fsm is
      port (
         ADDRESS      : in    std_logic_vector(8 downto 0);  -- Hardware address
         MIMO_EN      : in    std_logic;
         INST_REG     : in    std_logic_vector(15 downto 0); -- Instruction register (read only here)
         SCLK         : in    std_logic;                     -- Serial clock
         SEN          : in    std_logic;                     -- Serial enable
         RESET        : in    std_logic;                     -- Reset
         INST_REG_EN  : out   std_logic;                     -- Instruction register enable
         DIN_REG_EN   : out   std_logic;                     -- Data in register enable
         DOUT_REG_SEN : out   std_logic;                     -- Data out register shift enable
         DOUT_REG_LEN : out   std_logic;                     -- Data out register load enable
         MEM_WE       : out   std_logic;                     -- Memory write enable
         OE           : out   std_logic;                     -- Output enable
         STATEO       : out   std_logic_vector(5 downto 0)
      );
   end component mcfg64wm_fsm;

   -- ----------------------------------------------------------------------------
   component mcfg128w_fsm is
      port (
         ADDRESS      : in    std_logic_vector(7 downto 0);  -- Hardware address
         MIMO_EN      : in    std_logic;
         INST_REG     : in    std_logic_vector(15 downto 0); -- Instruction register (read only here)
         SCLK         : in    std_logic;                     -- Serial clock
         SEN          : in    std_logic;                     -- Serial enable
         RESET        : in    std_logic;                     -- Reset
         INST_REG_EN  : out   std_logic;                     -- Instruction register enable
         DIN_REG_EN   : out   std_logic;                     -- Data in register enable
         DOUT_REG_SEN : out   std_logic;                     -- Data out register shift enable
         DOUT_REG_LEN : out   std_logic;                     -- Data out register load enable
         MEM_WE       : out   std_logic;                     -- Memory write enable
         OE           : out   std_logic;                     -- Output enable
         STATEO       : out   std_logic_vector(5 downto 0);
         IODIR        : out   std_logic;                     -- IO pin direction control
         MODE         : in    std_logic                      -- 3 or 4 SPI mode
      );
   end component mcfg128w_fsm;

   -- ----------------------------------------------------------------------------
   component mcfg128wm_fsm is
      port (
         ADDRESS      : in    std_logic_vector(7 downto 0);  -- Hardware address
         MIMO_EN      : in    std_logic;
         INST_REG     : in    std_logic_vector(15 downto 0); -- Instruction register (read only here)
         SCLK         : in    std_logic;                     -- Serial clock
         SEN          : in    std_logic;                     -- Serial enable
         RESET        : in    std_logic;                     -- Reset
         INST_REG_EN  : out   std_logic;                     -- Instruction register enable
         DIN_REG_EN   : out   std_logic;                     -- Data in register enable
         DOUT_REG_SEN : out   std_logic;                     -- Data out register shift enable
         DOUT_REG_LEN : out   std_logic;                     -- Data out register load enable
         MEM_WE       : out   std_logic;                     -- Memory write enable
         OE           : out   std_logic;                     -- Output enable
         STATEO       : out   std_logic_vector(5 downto 0);
         IODIR        : out   std_logic;                     -- IO pin direction control
         MODE         : in    std_logic                      -- 3 or 4 SPI mode
      );
   end component mcfg128wm_fsm;

   -- ----------------------------------------------------------------------------
   component mcfg is
      port (
         -- Address and location of this module
         -- Will be hard wired at the top level
         MADDRESS        : in    std_logic_vector(9 downto 0);
         MIMO_EN         : in    std_logic; -- MIMO enable, from TOP SPI

         -- Serial port IOs
         SDIN            : in    std_logic; -- Data in
         SCLK            : in    std_logic; -- Data clock
         SEN             : in    std_logic; -- Enable signal (active low)
         SDOUT           : out   std_logic; -- Data out

         -- Signals coming from the pins or top level serial interface
         HRESET          : in    std_logic; -- Hard reset signal, resets everything
         TXEN            : in    std_logic; -- Power down all modules when txen=0

         OEN             : out   std_logic;

         EN              : buffer std_logic;
         NCOF            : buffer std_logic_vector (31 downto 0);
         STATEO          : out   std_logic_vector(5 downto 0);
         GCORRI          : out   std_logic_vector(10 downto 0);
         GCORRQ          : out   std_logic_vector(10 downto 0);
         IQCORR          : out   std_logic_vector(11 downto 0);
         DCCORRI         : out   std_logic_vector(7 downto 0);
         DCCORRQ         : out   std_logic_vector(7 downto 0);
         FSINC_POLARITY  : out   std_logic;                    -- 1: frame start, when 1; 0: frame start, when 0.
         INTERLEAVE_MODE : out   std_logic;                    -- 0: IQ; 1: QI.
         CLK_POL         : out   std_logic;                    -- 0: positive; 1: negative.
         OVR             : out   std_logic_vector(2 downto 0); -- HBI interpolation ratio
         GFIR1L          : out   std_logic_vector(2 downto 0); -- Length of GPFIR1
         GFIR1N          : out   std_logic_vector(7 downto 0); -- Clock division ratio of GPFIR1
         GFIR2L          : out   std_logic_vector(2 downto 0); -- Length of GPFIR2
         GFIR2N          : out   std_logic_vector(7 downto 0); -- Clock division ratio of GPFIR2
         GFIR3L          : out   std_logic_vector(2 downto 0); -- Length of GPFIR3
         GFIR3N          : out   std_logic_vector(7 downto 0); -- Clock division ratio of GPFIR3
         TNCOF           : buffer std_logic_vector (31 downto 0);
         INSEL           : out   std_logic;
         PH_BYP          : out   std_logic;
         GC_BYP          : out   std_logic;
         GFIR1_BYP       : out   std_logic;
         GFIR2_BYP       : out   std_logic;
         GFIR3_BYP       : out   std_logic;
         DC_BYP          : out   std_logic;
         CMIX_BYP        : out   std_logic;
         ISINC_BYP       : out   std_logic
      );
   end component mcfg;

   -- ----------------------------------------------------------------------------
   component ncocfg is
      port (
         -- Address and location of this module
         -- Will be hard wired at the top level
         MADDRESS : in    std_logic_vector(8 downto 0);
         MIMO_EN  : in    std_logic; -- MIMO enable, from TOP SPI

         -- Clock for shadow register
         CLK      : in    std_logic;

         -- Serial port IOs
         SDIN     : in    std_logic; -- Data in
         SCLK     : in    std_logic; -- Data clock
         SEN      : in    std_logic; -- Enable signal (active low)
         SDOUT    : out   std_logic; -- Data out

         -- Signals coming from the pins or top level serial interface
         LRESET   : in    std_logic; -- Logic reset signal, resets logic cells only
         MRESET   : in    std_logic; -- Memory reset signal, resets configuration memory only
         OEN      : out   std_logic;

         PHO      : out   std_logic_vector(15 downto 0);
         FCW      : out   std_logic_vector(31 downto 0);

         DTHBIT   : out   std_logic_vector(3 downto 0)
      );
   end component ncocfg;

   -- ----------------------------------------------------------------------------
   component mcfg12c64w16b_fsm is
      port (
         ADDRESS      : in    std_logic_vector(4 downto 0);  -- Hardware address
         INST_REG     : in    std_logic_vector(11 downto 0); -- Instruction register (read only here)
         SCLK         : in    std_logic;                     -- Serial clock
         SEN          : in    std_logic;                     -- Serial enable
         RESET        : in    std_logic;                     -- Reset
         INST_REG_EN  : out   std_logic;                     -- Instruction register enable
         DIN_REG_EN   : out   std_logic;                     -- Data in register enable
         DOUT_REG_SEN : out   std_logic;                     -- Data out register shift enable
         DOUT_REG_LEN : out   std_logic;                     -- Data out register load enable
         MEM_WE       : out   std_logic;                     -- Memory write enable
         OE           : out   std_logic;                     -- Output enable
         STATEO       : out   std_logic_vector(4 downto 0)
      );
   end component mcfg12c64w16b_fsm;

   -- ----------------------------------------------------------------------------
   component mcfg12c128w16b_fsm is
      port (
         ADDRESS      : in    std_logic_vector(3 downto 0);  -- Hardware address
         INST_REG     : in    std_logic_vector(11 downto 0); -- Instruction register (read only here)
         SCLK         : in    std_logic;                     -- Serial clock
         SEN          : in    std_logic;                     -- Serial enable
         RESET        : in    std_logic;                     -- Reset
         INST_REG_EN  : out   std_logic;                     -- Instruction register enable
         DIN_REG_EN   : out   std_logic;                     -- Data in register enable
         DOUT_REG_SEN : out   std_logic;                     -- Data out register shift enable
         DOUT_REG_LEN : out   std_logic;                     -- Data out register load enable
         MEM_WE       : out   std_logic;                     -- Memory write enable
         OE           : out   std_logic;                     -- Output enable
         STATEO       : out   std_logic_vector(4 downto 0)
      );
   end component mcfg12c128w16b_fsm;

   -- ----------------------------------------------------------------------------
   component topcfg is
      port (
         -- Address and location of this module
         -- These signals will be hard wired at the top level
         MADDRESS                 : in    std_logic_vector(3 downto 0);

         -- Serial port A IOs
         SDIN                     : in    std_logic; -- Data in
         SCLK                     : in    std_logic; -- Data clock
         SEN                      : in    std_logic; -- Enable signal (active low)
         SDOUT                    : out   std_logic; -- Data out
         OEN                      : out   std_logic; -- Enable for data out
         SDDIR                    : out   std_logic; -- SDIO  direction control

         -- Signals coming from the pins or top level serial interface
         HRESET                   : in    std_logic; -- Hard reset signal, resets everything
         CLK                      : in    std_logic; -- Master clock (40MHz), drives shadow register

         --=== Control lines ===--

         -- MIMO channel select
         MIMO1EN                  : in    std_logic;
         -- mimo2en: in std_logic;

         -- Soft enables
         -- stxen1: in std_logic;
         -- stxen2: in std_logic;
         -- srxen1: in std_logic;
         -- srxen2: in std_logic;

         -- AFE control lines
         ISEL_DAC_AFE             : out   std_logic_vector(2 downto 0);
         MODE_INTERLEAVE_AFE      : out   std_logic;
         MUX_AFE_1                : out   std_logic_vector(1 downto 0);
         MUX_AFE_2                : out   std_logic_vector(1 downto 0);
         PD_AFE                   : out   std_logic;
         PD_RX_AFE1               : out   std_logic;
         PD_RX_AFE2               : out   std_logic;
         PD_TX_AFE1               : out   std_logic;
         PD_TX_AFE2               : out   std_logic;

         -- BIAS control lines
         RESRV_BIAS               : out   std_logic_vector(10 downto 0);
         MUX_BIAS_OUT             : out   std_logic_vector(1 downto 0);
         RP_CALIB_BIAS            : out   std_logic_vector(4 downto 0);
         PD_FRP_BIAS              : out   std_logic;
         PD_F_BIAS                : out   std_logic;
         PD_PTRP_BIAS             : out   std_logic;
         PD_PT_BIAS               : out   std_logic;
         PD_BIAS_MASTER           : out   std_logic;

         -- XBUF control lines
         SLFB_XBUF_RX             : out   std_logic;
         SLFB_XBUF_TX             : out   std_logic;
         BYP_XBUF_RX              : out   std_logic;
         BYP_XBUF_TX              : out   std_logic;
         EN_OUT2_XBUF_TX          : out   std_logic;
         EN_TBUFIN_XBUF_RX        : out   std_logic;
         PD_XBUF_RX               : out   std_logic;
         PD_XBUF_TX               : out   std_logic;

         -- CLKGEN control lines
         RESRV_CGN                : out   std_logic_vector(3 downto 1);

         VCO_CMPHO_CGEN           : in    std_logic;
         VCO_CMPLO_CGEN           : in    std_logic;
         COARSEPLL_COMPO_CGEN     : in    std_logic;
         COARSE_STEPDONE_CGEN     : in    std_logic;

         REV_CLKDAC_CGEN          : out   std_logic;
         REV_CLKADC_CGEN          : out   std_logic;

         CP2_CLKGEN               : out   std_logic_vector(3 downto 0);
         CP3_CLKGEN               : out   std_logic_vector(3 downto 0);
         CZ_CLKGEN                : out   std_logic_vector(3 downto 0);

         ICT_VCO_CGEN             : out   std_logic_vector(4 downto 0);
         CSW_VCO_CGEN             : out   std_logic_vector(7 downto 0);
         COARSE_START_CGEN        : out   std_logic;

         REVPH_PFD_CGEN           : out   std_logic;
         IOFFSET_CP_CGEN          : out   std_logic_vector(5 downto 0);
         IPULSE_CP_CGEN           : out   std_logic_vector(5 downto 0);

         CLKH_OV_CLKL_CLKGN       : out   std_logic_vector(1 downto 0);
         DIV_OUTCH_CLKGEN         : out   std_logic_vector(7 downto 0);
         TST_CLKGEN               : out   std_logic_vector(2 downto 0);

         REV_SDMCLK_CGEN          : out   std_logic;
         SEL_SDMCLK_CGEN          : out   std_logic;
         SX_DITHER_EN_CGEN        : out   std_logic;
         INT_SDM_CGEN             : out   std_logic_vector(9 downto 0);
         FRAC_SDM_CGEN            : out   std_logic_vector(19 downto 0);

         SPDUP_VCO_CGEN           : out   std_logic;
         RESET_N_CGEN             : out   std_logic;
         EN_ADCCLKH_CLKGN         : out   std_logic;
         EN_COARSE_CKLGEN         : out   std_logic;
         EN_INTONLY_SDM_CGEN      : out   std_logic;
         EN_SDM_CLK_CGEN          : out   std_logic;
         EN_SDM_TSTO_CGEN         : out   std_logic;
         PD_CP_CGEN               : out   std_logic;
         PD_FDIV_FB_CGEN          : out   std_logic;
         PD_FDIV_O_CGEN           : out   std_logic;
         PD_SDM_CGEN              : out   std_logic;
         PD_VCO_CGEN              : out   std_logic;
         PD_VCO_COMP_CGEN         : out   std_logic;

         -- LDO control lines
         RDIV_AFE                 : out   std_logic_vector(7 downto 0);
         RDIV_SPIBUF              : out   std_logic_vector(7 downto 0);

         RDIV_CPGN                : out   std_logic_vector(7 downto 0);
         RDIV_CPSXR               : out   std_logic_vector(7 downto 0);

         RDIV_CPSXT               : out   std_logic_vector(7 downto 0);
         RDIV_DIG                 : out   std_logic_vector(7 downto 0);

         RDIV_DIGGN               : out   std_logic_vector(7 downto 0);
         RDIV_DIGSXR              : out   std_logic_vector(7 downto 0);

         RDIV_DIGSXT              : out   std_logic_vector(7 downto 0);
         RDIV_DIVGN               : out   std_logic_vector(7 downto 0);

         RDIV_DIVSXR              : out   std_logic_vector(7 downto 0);
         RDIV_DIVSXT              : out   std_logic_vector(7 downto 0);

         RDIV_LNA12               : out   std_logic_vector(7 downto 0);
         RDIV_LNA14               : out   std_logic_vector(7 downto 0);

         RDIV_MXRFE               : out   std_logic_vector(7 downto 0);
         RDIV_RBB                 : out   std_logic_vector(7 downto 0);

         RDIV_RXBUF               : out   std_logic_vector(7 downto 0);
         RDIV_TBB                 : out   std_logic_vector(7 downto 0);

         RDIV_TIA12               : out   std_logic_vector(7 downto 0);
         RDIV_TIA14               : out   std_logic_vector(7 downto 0);

         RDIV_TLOB                : out   std_logic_vector(7 downto 0);
         RDIV_TPAD                : out   std_logic_vector(7 downto 0);

         RDIV_TXBUF               : out   std_logic_vector(7 downto 0);
         RDIV_VCOGN               : out   std_logic_vector(7 downto 0);

         RDIV_VCOSXR              : out   std_logic_vector(7 downto 0);
         RDIV_VCOSXT              : out   std_logic_vector(7 downto 0);

         SPDUP_LDO_AFE            : out   std_logic;
         SPDUP_LDO_CPGN           : out   std_logic;
         SPDUP_LDO_CPSXR          : out   std_logic;
         SPDUP_LDO_CPSXT          : out   std_logic;
         SPDUP_LDO_DIG            : out   std_logic;
         SPDUP_LDO_DIGGN          : out   std_logic;
         SPDUP_LDO_DIGSXR         : out   std_logic;
         SPDUP_LDO_DIGSXT         : out   std_logic;
         SPDUP_LDO_DIVGN          : out   std_logic;

         SPDUP_LDO_DIVSXR         : out   std_logic;
         SPDUP_LDO_DIVSXT         : out   std_logic;
         SPDUP_LDO_LNA12          : out   std_logic;
         SPDUP_LDO_LNA14          : out   std_logic;
         SPDUP_LDO_MXRFE          : out   std_logic;
         SPDUP_LDO_RBB            : out   std_logic;
         SPDUP_LDO_RXBUF          : out   std_logic;
         SPDUP_LDO_TBB            : out   std_logic;
         SPDUP_LDO_TIA12          : out   std_logic;
         SPDUP_LDO_TIA14          : out   std_logic;
         SPDUP_LDO_TLOB           : out   std_logic;
         SPDUP_LDO_TPAD           : out   std_logic;
         SPDUP_LDO_TXBUF          : out   std_logic;
         SPDUP_LDO_VCOGN          : out   std_logic;
         SPDUP_LDO_VCOSXR         : out   std_logic;
         SPDUP_LDO_VCOSXT         : out   std_logic;

         BYP_LDO_AFE              : out   std_logic;
         BYP_LDO_CPGN             : out   std_logic;
         BYP_LDO_CPSXR            : out   std_logic;
         BYP_LDO_CPSXT            : out   std_logic;
         BYP_LDO_DIG              : out   std_logic;
         BYP_LDO_DIGGN            : out   std_logic;
         BYP_LDO_DIGSXR           : out   std_logic;
         BYP_LDO_DIGSXT           : out   std_logic;
         BYP_LDO_DIVGN            : out   std_logic;
         BYP_LDO_DIVSXR           : out   std_logic;
         BYP_LDO_DIVSXT           : out   std_logic;
         BYP_LDO_LNA12            : out   std_logic;
         BYP_LDO_LNA14            : out   std_logic;
         BYP_LDO_MXRFE            : out   std_logic;
         BYP_LDO_RBB              : out   std_logic;
         BYP_LDO_RXBUF            : out   std_logic;

         BYP_LDO_TBB              : out   std_logic;
         BYP_LDO_TIA12            : out   std_logic;
         BYP_LDO_TIA14            : out   std_logic;
         BYP_LDO_TLOB             : out   std_logic;
         BYP_LDO_TPAD             : out   std_logic;
         BYP_LDO_TXBUF            : out   std_logic;
         BYP_LDO_VCOGN            : out   std_logic;
         BYP_LDO_VCOSXR           : out   std_logic;
         BYP_LDO_VCOSXT           : out   std_logic;

         EN_LOADIMP_LDO_AFE       : out   std_logic;
         EN_LOADIMP_LDO_CPGN      : out   std_logic;
         EN_LOADIMP_LDO_CPSXR     : out   std_logic;

         EN_LOADIMP_LDO_CPSXT     : out   std_logic;
         EN_LOADIMP_LDO_DIG       : out   std_logic;
         EN_LOADIMP_LDO_DIGGN     : out   std_logic;
         EN_LOADIMP_LDO_DIGSXR    : out   std_logic;
         EN_LOADIMP_LDO_DIGSXT    : out   std_logic;
         EN_LOADIMP_LDO_DIVGN     : out   std_logic;
         EN_LOADIMP_LDO_DIVSXR    : out   std_logic;
         EN_LOADIMP_LDO_DIVSXT    : out   std_logic;
         EN_LOADIMP_LDO_LNA12     : out   std_logic;
         EN_LOADIMP_LDO_LNA14     : out   std_logic;
         EN_LOADIMP_LDO_MXRFE     : out   std_logic;
         EN_LOADIMP_LDO_RBB       : out   std_logic;
         EN_LOADIMP_LDO_RXBUF     : out   std_logic;
         EN_LOADIMP_LDO_TBB       : out   std_logic;
         EN_LOADIMP_LDO_TIA12     : out   std_logic;
         EN_LOADIMP_LDO_TIA14     : out   std_logic;

         EN_LOADIMP_LDO_TLOB      : out   std_logic;
         EN_LOADIMP_LDO_TPAD      : out   std_logic;
         EN_LOADIMP_LDO_TXBUF     : out   std_logic;
         EN_LOADIMP_LDO_VCOGN     : out   std_logic;
         EN_LOADIMP_LDO_VCOSXR    : out   std_logic;
         EN_LOADIMP_LDO_VCOSXT    : out   std_logic;
         EN_LDO_AFE               : out   std_logic;
         EN_LDO_CPGN              : out   std_logic;
         EN_LDO_CPSXR             : out   std_logic;
         EN_LDO_TLOB              : out   std_logic;
         EN_LDO_TPAD              : out   std_logic;
         EN_LDO_TXBUF             : out   std_logic;
         EN_LDO_VCOGN             : out   std_logic;
         EN_LDO_VCOSXR            : out   std_logic;
         EN_LDO_VCOSXT            : out   std_logic;
         EN_LDO_CPSXT             : out   std_logic;

         EN_LDO_DIG               : out   std_logic;
         EN_LDO_DIGGN             : out   std_logic;
         EN_LDO_DIGSXR            : out   std_logic;
         EN_LDO_DIGSXT            : out   std_logic;
         EN_LDO_DIVGN             : out   std_logic;
         EN_LDO_DIVSXR            : out   std_logic;
         EN_LDO_DIVSXT            : out   std_logic;
         EN_LDO_LNA12             : out   std_logic;
         EN_LDO_LNA14             : out   std_logic;
         EN_LDO_MXRFE             : out   std_logic;
         EN_LDO_RBB               : out   std_logic;
         EN_LDO_RXBUF             : out   std_logic;
         EN_LDO_TBB               : out   std_logic;
         EN_LDO_TIA12             : out   std_logic;
         EN_LDO_TIA14             : out   std_logic;

         BYP_LDO_DIGIP1           : out   std_logic;
         PD_LDO_DIGIP1            : out   std_logic;
         EN_LOADIMP_LDO_DIGIP1    : out   std_logic;
         RDIV_DIGIP1              : out   std_logic_vector(7 downto 0);
         SPDUP_LDO_DIGIP1         : out   std_logic;
         BYP_LDO_DIGIP2           : out   std_logic;
         PD_LDO_DIGIP2            : out   std_logic;
         EN_LOADIMP_LDO_DIGIP2    : out   std_logic;
         RDIV_DIGIP2              : out   std_logic_vector(7 downto 0);
         SPDUP_LDO_DIGIP2         : out   std_logic;
         PD_LDO_SPIBUF            : out   std_logic;
         EN_LOADIMP_LDO_SPIBUF    : out   std_logic;
         BYP_LDO_SPIBUF           : out   std_logic;
         SPDUP_LDO_SPIBUF         : out   std_logic;

         -- BIST
         BSIGT                    : in    std_logic_vector(22 downto 0); -- SXT BIST signature
         BSIGR                    : in    std_logic_vector(22 downto 0); -- SXR BIST signature
         BSIGC                    : in    std_logic_vector(22 downto 0); -- CGEN BIST signature
         BSTATE                   : in    std_logic;                     -- State of BIST
         BSTART                   : out   std_logic;                     -- Sart BIST
         BENT                     : out   std_logic;                     -- BIST enable for SXT
         BENR                     : out   std_logic;                     -- BIST enable for SXR
         BENC                     : out   std_logic;                     -- BIST enable for CGEN

         -- Clock delay buffer related
         CDSN_TXATSP              : out   std_logic;
         CDSN_TXBTSP              : out   std_logic;
         CDSN_RXATSP              : out   std_logic;
         CDSN_RXBTSP              : out   std_logic;
         CDSN_TXALML              : out   std_logic;
         CDSN_TXBLML              : out   std_logic;
         CDSN_RXALML              : out   std_logic;
         CDSN_RXBLML              : out   std_logic;
         CDSN_MCLK2               : out   std_logic;
         CDSN_MCLK1               : out   std_logic;

         CDS_TXATSP               : out   std_logic_vector(3 downto 0);
         CDS_TXBTSP               : out   std_logic_vector(3 downto 0);
         CDS_RXATSP               : out   std_logic_vector(3 downto 0);
         CDS_RXBTSP               : out   std_logic_vector(3 downto 0);

         CDS_TXALML               : out   std_logic_vector(3 downto 0);
         CDS_TXBLML               : out   std_logic_vector(3 downto 0);
         CDS_RXALML               : out   std_logic_vector(3 downto 0);
         CDS_RXBLML               : out   std_logic_vector(3 downto 0);

         CDS_MCLK2                : out   std_logic_vector(3 downto 0);
         CDS_MCLK1                : out   std_logic_vector(3 downto 0);

         EN_SDM_TSTO_SXR          : out   std_logic;
         EN_SDM_TSTO_SXT          : out   std_logic;

         -- SPARE
         SPARE0                   : out   std_logic_vector(15 downto 0);
         SPARE1                   : out   std_logic_vector(15 downto 0);
         SPARE2                   : out   std_logic_vector(15 downto 0);
         SPARE3                   : out   std_logic_vector(15 downto 0)
      );
   end component topcfg;

   -- ----------------------------------------------------------------------------
   component atrxcfg is
      port (
         -- Address and location of this module
         -- These signals will be hard wired at the top level
         MADDRESS               : in    std_logic_vector(3 downto 0);

         -- Serial port A IOs
         SDIN                   : in    std_logic; -- Data in
         SCLK                   : in    std_logic; -- Data clock
         SEN                    : in    std_logic; -- Enable signal (active low)
         SDOUT                  : out   std_logic; -- Data out
         OEN                    : out   std_logic; -- Enable for data out

         -- Signals coming from the pins or top level serial interface
         HRESET                 : in    std_logic; -- Hard reset signal, resets everything
         CLK                    : in    std_logic; -- Master clock (40MHz), drives shadow register

         --=== Control lines ===--

         -- MIMO channel select
         -- msid: in std_logic;        -- MIMO/SISO identification. From PAD.
         MIMO_EN                : in    std_logic; --
         BNAID                  : in    std_logic; -- A/B ID: 1: B, 0: A

         -- Soft enables
         STXEN                  : in    std_logic;
         SRXEN                  : in    std_logic;

         -- TRF control lines
         CDC_I_TRF              : out   std_logic_vector(3 downto 0);
         CDC_Q_TRF              : out   std_logic_vector(3 downto 0);
         --
         LOBIASN_TXM_TRF        : out   std_logic_vector(4 downto 0);
         LOBIASP_TXX_TRF        : out   std_logic_vector(4 downto 0);
         --
         GCAS_GNDREF_TXPAD_TRF  : out   std_logic;
         ICT_LIN_TXPAD_TRF      : out   std_logic_vector(4 downto 0);
         ICT_MAIN_TXPAD_TRF     : out   std_logic_vector(4 downto 0);
         VGCAS_TXPAD_TRF        : out   std_logic_vector(4 downto 0);
         --
         SEL_BAND1_TRF          : out   std_logic;
         SEL_BAND2_TRF          : out   std_logic;
         F_TXPAD_TRF            : out   std_logic_vector(2 downto 0);
         L_LOOPB_TXPAD_TRF      : out   std_logic_vector(1 downto 0);
         LOSS_LIN_TXPAD_TRF     : out   std_logic_vector(4 downto 0);
         LOSS_MAIN_TXPAD_TRF    : out   std_logic_vector(4 downto 0);
         EN_LOOPB_TXPAD_TRF     : out   std_logic;
         --
         EN_LOWBWLOMX_TMX_TRF   : out   std_logic;
         EN_NEXTTX_TRF          : out   std_logic;
         EN_AMPHF_PDET_TRF      : out   std_logic_vector(1 downto 0);
         LOADR_PDET_TRF         : out   std_logic_vector(1 downto 0);

         PD_PDET_TRF            : out   std_logic;
         PD_TLOBUF_TRF          : out   std_logic;
         PD_TXPAD_TRF           : out   std_logic;

         -- TBB control lines
         RESRV_TBB              : out   std_logic_vector(5 downto 0);
         --
         TSTIN_TBB              : out   std_logic_vector(1 downto 0);
         BYPLADDER_TBB          : out   std_logic;
         CCAL_LPFLAD_TBB        : out   std_logic_vector(4 downto 0);
         RCAL_LPFS5_TBB         : out   std_logic_vector(7 downto 0);
         --
         RCAL_LPFH_TBB          : out   std_logic_vector(7 downto 0);
         RCAL_LPFLAD_TBB        : out   std_logic_vector(7 downto 0);
         --
         CG_IAMP_TBB            : out   std_logic_vector(5 downto 0);
         ICT_IAMP_FRP_TBB       : out   std_logic_vector(4 downto 0);
         ICT_IAMP_GG_FRP_TBB    : out   std_logic_vector(4 downto 0);
         --
         ICT_LPFH_F_TBB         : out   std_logic_vector(4 downto 0);
         ICT_LPFLAD_F_TBB       : out   std_logic_vector(4 downto 0);
         ICT_LPFLAD_PT_TBB      : out   std_logic_vector(4 downto 0);
         --
         ICT_LPFS5_F_TBB        : out   std_logic_vector(4 downto 0);
         ICT_LPFS5_PT_TBB       : out   std_logic_vector(4 downto 0);
         ICT_LPF_H_PT_TBB       : out   std_logic_vector(4 downto 0);
         --
         STATPULSE_TBB          : out   std_logic;
         LOOPB_TBB              : out   std_logic_vector(2 downto 0);
         PD_LPFH_TBB            : out   std_logic;
         PD_LPFIAMP_TBB         : out   std_logic;
         PD_LPFLAD_TBB          : out   std_logic;
         PD_LPFS5_TBB           : out   std_logic;
         PD_TBB                 : out   std_logic;

         -- RFE control lines
         RCOMP_TIA_RFE          : out   std_logic_vector(3 downto 0);
         RFB_TIA_RFE            : out   std_logic_vector(4 downto 0);
         --
         G_LNA_RFE              : out   std_logic_vector(3 downto 0);
         G_RXLOOPB_RFE          : out   std_logic_vector(3 downto 0);
         G_TIA_RFE              : out   std_logic_vector(1 downto 0);
         --
         CAP_RXMXO_RFE          : out   std_logic_vector(4 downto 0);
         CCOMP_TIA_RFE          : out   std_logic_vector(3 downto 0);
         CFB_TIA_RFE            : out   std_logic_vector(11 downto 0);
         CGSIN_LNA_RFE          : out   std_logic_vector(4 downto 0);
         --
         ICT_LNACMO_RFE         : out   std_logic_vector(4 downto 0);
         ICT_LNA_RFE            : out   std_logic_vector(4 downto 0);
         ICT_LODC_RFE           : out   std_logic_vector(4 downto 0);
         --
         ICT_LOOPB_RFE          : out   std_logic_vector(4 downto 0);
         ICT_TIAMAIN_RFE        : out   std_logic_vector(4 downto 0);
         ICT_TIAOUT_RFE         : out   std_logic_vector(4 downto 0);
         --
         DCOFFI_RFE             : out   std_logic_vector(6 downto 0);
         DCOFFQ_RFE             : out   std_logic_vector(6 downto 0);
         --
         SEL_PATH_RFE           : out   std_logic_vector(1 downto 0);
         EN_DCOFF_RXFE_RFE      : out   std_logic;
         EN_INSHSW_H_RFE        : out   std_logic;
         EN_INSHSW_LB1_RFE      : out   std_logic;
         EN_INSHSW_LB2_RFE      : out   std_logic;
         EN_INSHSW_L_RFE        : out   std_logic;
         EN_INSHSW_W_RFE        : out   std_logic;
         EN_NEXTRX_RFE          : out   std_logic;
         --
         CDC_I_RFE              : out   std_logic_vector(3 downto 0);
         CDC_Q_RFE              : out   std_logic_vector(3 downto 0);

         PD_LNA_RFE             : out   std_logic;
         PD_RLOOPB_1_RFE        : out   std_logic;
         PD_RLOOPB_2_RFE        : out   std_logic;
         PD_MXLOBUF_RFE         : out   std_logic;
         PD_QGEN_RFE            : out   std_logic;
         PD_RSSI_RFE            : out   std_logic;
         PD_TIA_RFE             : out   std_logic;

         -- RBB control lines
         RESRV_RBB              : out   std_logic_vector(6 downto 0);
         --
         INPUT_CTL_PGA_RBB      : out   std_logic_vector(2 downto 0);
         RCC_CTL_PGA_RBB        : out   std_logic_vector(4 downto 0);
         C_CTL_PGA_RBB          : out   std_logic_vector(7 downto 0);
         --
         OSW_PGA_RBB            : out   std_logic;
         ICT_PGA_OUT_RBB        : out   std_logic_vector(4 downto 0);
         ICT_PGA_IN_RBB         : out   std_logic_vector(4 downto 0);
         G_PGA_RBB              : out   std_logic_vector(4 downto 0);
         --
         ICT_LPF_IN_RBB         : out   std_logic_vector(4 downto 0);
         ICT_LPF_OUT_RBB        : out   std_logic_vector(4 downto 0);
         --
         RCC_CTL_LPFL_RBB       : out   std_logic_vector(2 downto 0);
         C_CTL_LPFL_RBB         : out   std_logic_vector(10 downto 0);
         --
         R_CTL_LPF_RBB          : out   std_logic_vector(4 downto 0);
         RCC_CTL_LPFH_RBB       : out   std_logic_vector(2 downto 0);
         C_CTL_LPFH_RBB         : out   std_logic_vector(7 downto 0);
         --
         EN_LB_LPFH_RBB         : out   std_logic;
         EN_LB_LPFL_RBB         : out   std_logic;
         PD_LPFH_RBB            : out   std_logic;
         PD_LPFL_RBB            : out   std_logic;
         PD_PGA_RBB             : out   std_logic;

         -- SX control lines
         RESRV_SX               : out   std_logic_vector(4 downto 0);

         VCO_CMPHO_SX           : in    std_logic;
         VCO_CMPLO_SX           : in    std_logic;
         COARSEPLL_COMPO_SX     : in    std_logic;
         COARSE_STEPDONE_SX     : in    std_logic;

         --
         CP2_PLL_SX             : out   std_logic_vector(3 downto 0);
         CP3_PLL_SX             : out   std_logic_vector(3 downto 0);
         CZ_SX                  : out   std_logic_vector(3 downto 0);
         --
         REVPH_PFD_SX           : out   std_logic;
         IOFFSET_CP_SX          : out   std_logic_vector(5 downto 0);
         IPULSE_CP_SX           : out   std_logic_vector(5 downto 0);
         --
         RSEL_LDO_VCO_SX        : out   std_logic_vector(4 downto 0);
         CSW_VCO_SX             : out   std_logic_vector(7 downto 0);
         SEL_VCO_SX             : out   std_logic_vector(1 downto 0);
         COARSE_START_SX        : out   std_logic;
         --
         VDIV_VCO_SX            : out   std_logic_vector(7 downto 0);
         ICT_VCO_SX             : out   std_logic_vector(7 downto 0);
         --
         PW_DIV2_LOCH_SX        : out   std_logic_vector(2 downto 0);
         PW_DIV4_LOCH_SX        : out   std_logic_vector(2 downto 0);
         DIV_LOCH_SX            : out   std_logic_vector(2 downto 0);
         TST_SX_SX              : out   std_logic_vector(2 downto 0);
         SEL_SDMCLK_SX          : out   std_logic;
         SX_DITHER_EN_SX        : out   std_logic;
         REV_SDMCLK_SX          : out   std_logic;
         --
         INT_SDM_SX             : out   std_logic_vector(9 downto 0);
         FRAC_SDM_SX            : out   std_logic_vector(19 downto 0);
         --
         RESET_N_SX             : out   std_logic;
         SPDUP_VCO_SX           : out   std_logic;
         BYPLDO_VCO_SX          : out   std_logic;
         EN_COARSEPLL_SX        : out   std_logic;
         CURLIM_VCO_SX          : out   std_logic;
         EN_DIV2_DIVPROG_SX     : out   std_logic;
         EN_INTONLY_SDM_SX      : out   std_logic;
         EN_SDM_CLK_SX          : out   std_logic;
         PD_FBDIV_SX            : out   std_logic;
         PD_LOCH_T2RBUF         : out   std_logic;
         PD_CP_SX               : out   std_logic;
         PD_FDIV_SX             : out   std_logic;
         PD_SDM_SX              : out   std_logic;
         PD_VCO_COMP_SX         : out   std_logic;
         PD_VCO_SX              : out   std_logic
      );
   end component atrxcfg;

   -- ----------------------------------------------------------------------------
   component lmlcfg is
      port (
         -- Address and location of this module
         -- Will be hard wired at the top level
         MADDRESS         : in    std_logic_vector(9 downto 0);
         MIMO_EN          : in    std_logic; -- MIMO enable, from TOP SPI

         -- Serial port IOs
         SDIN             : in    std_logic;                     -- Data in
         SCLK             : in    std_logic;                     -- Data clock
         SEN              : in    std_logic;                     -- Enable signal (active low)
         SDOUT            : out   std_logic;                     -- Data out
         OEN              : out   std_logic;
         SDIO_INO         : out   std_logic;                     -- SDIO direction control
         SMDIN            : in    std_logic_vector (9 downto 0); -- Inputs from other SPI modules

         -- Signals coming from the pins or top level serial interface
         HRESET           : in    std_logic; -- Logic reset signal, resets logic cells only
         TXEN             : in    std_logic; -- Power down all TX modules when txen=0
         RXEN             : in    std_logic; -- Power down all RX modules when rxen=0

         -- Version, Revision and Mask. Hardwired in layout
         VER              : in    std_logic_vector(4 downto 0);
         REV              : in    std_logic_vector(4 downto 0);
         MASK             : in    std_logic_vector(5 downto 0);

         -- Clock Multiplexers
         RXWRCLK_SEL      : out   std_logic_vector(1 downto 0);
         RXRDCLK_SEL      : out   std_logic_vector(1 downto 0);
         TXWRCLK_SEL      : out   std_logic_vector(1 downto 0);
         TXRDCLK_SEL      : out   std_logic_vector(1 downto 0);
         TXMUX_SEL        : out   std_logic_vector(1 downto 0);
         RXMUX_SEL        : out   std_logic_vector(1 downto 0);

         -- LML Module Enable
         MOD_EN           : out   std_logic;

         -- LimeLight Control lines
         -- Port1
         LML1_AIP         : out   std_logic_vector(1 downto 0); -- AI sample position, for RX part
         LML1_AQP         : out   std_logic_vector(1 downto 0); -- AQ sample position, for RX part
         LML1_BIP         : out   std_logic_vector(1 downto 0); -- BI sample position, for RX part
         LML1_BQP         : out   std_logic_vector(1 downto 0); -- BQ sample position, for RX part

         LML1_S0S         : out   std_logic_vector(1 downto 0); -- Sample #0 source (00:ai, 01:aq, 10:bi, 11:bq), for TX part
         LML1_S1S         : out   std_logic_vector(1 downto 0); -- Sample #1 source (00:ai, 01:aq, 10:bi, 11:bq), for TX part
         LML1_S2S         : out   std_logic_vector(1 downto 0); -- Sample #2 source (00:ai, 01:aq, 10:bi, 11:bq), for TX part
         LML1_S3S         : out   std_logic_vector(1 downto 0); -- Sample #3 source (00:ai, 01:aq, 10:bi, 11:bq), for TX part

         LML1_TX_PRE      : out   std_logic_vector(7 downto 0); -- Wait for clock # before BB2RF burst
         LML1_TX_PST      : out   std_logic_vector(7 downto 0); -- Wait for clock # after BB2RF burst
         LML1_RX_PRE      : out   std_logic_vector(7 downto 0); -- Wait for clock # before RF2BB burst
         LML1_RX_PST      : out   std_logic_vector(7 downto 0); -- Wait for clock # after RF2BB burst

         LML1_MODE        : out   std_logic; -- JESD207: 1; TRXIQ: 0
         LML1_TXNRXIQ     : out   std_logic; -- TXIQ/RXIQ mode selection, when mode = '0': '1' - TXIQ, '0' - RXIQ
         LML1_FIDM        : out   std_logic; -- WHEN mode = 0 (TRXIQ): External Frame ID mode.

         -- Port2
         LML2_AIP         : out   std_logic_vector(1 downto 0); -- AI sample position, for RX part
         LML2_AQP         : out   std_logic_vector(1 downto 0); -- AQ sample position, for RX part
         LML2_BIP         : out   std_logic_vector(1 downto 0); -- BI sample position, for RX part
         LML2_BQP         : out   std_logic_vector(1 downto 0); -- BQ sample position, for RX part

         LML2_S0S         : out   std_logic_vector(1 downto 0); -- Sample #0 source (00:ai, 01:aq, 10:bi, 11:bq), for TX part
         LML2_S1S         : out   std_logic_vector(1 downto 0); -- Sample #1 source (00:ai, 01:aq, 10:bi, 11:bq), for TX part
         LML2_S2S         : out   std_logic_vector(1 downto 0); -- Sample #2 source (00:ai, 01:aq, 10:bi, 11:bq), for TX part
         LML2_S3S         : out   std_logic_vector(1 downto 0); -- Sample #3 source (00:ai, 01:aq, 10:bi, 11:bq), for TX part

         LML2_TX_PRE      : out   std_logic_vector(7 downto 0); -- Wait for clock # before BB2RF burst
         LML2_TX_PST      : out   std_logic_vector(7 downto 0); -- Wait for clock # after BB2RF burst
         LML2_RX_PRE      : out   std_logic_vector(7 downto 0); -- Wait for clock # before RF2BB burst
         LML2_RX_PST      : out   std_logic_vector(7 downto 0); -- Wait for clock # after RF2BB burst

         LML2_MODE        : out   std_logic; -- JESD207: 1; TRXIQ: 0
         LML2_TXNRXIQ     : out   std_logic; -- TXIQ/RXIQ mode selection, when mode = '0': '1' - TXIQ, '0' - RXIQ
         LML2_FIDM        : out   std_logic; -- WHEN mode = 0 (TRXIQ): External Frame ID mode.

         -- Direction control of ports
         ENABLEDIRCTR1    : out   std_logic;
         ENABLEDIR1       : out   std_logic;
         ENABLEDIRCTR2    : out   std_logic;
         ENABLEDIR2       : out   std_logic;
         DIQDIRCTR1       : out   std_logic;
         DIQDIR1          : out   std_logic;
         DIQDIRCTR2       : out   std_logic;
         DIQDIR2          : out   std_logic;

         -- Dividers for MCLK signals, internal signals
         FCLK1INV         : out   std_logic;
         FCLK2INV         : out   std_logic;
         MCLK1DLY         : out   std_logic_vector(1 downto 0);
         MCLK2DLY         : out   std_logic_vector(1 downto 0);
         RXDIVEN          : out   std_logic;
         TXDIVEN          : out   std_logic;
         MCLK1SRC         : out   std_logic_vector(1 downto 0);
         MCLK2SRC         : out   std_logic_vector(1 downto 0);
         RXCLKDIVIDER     : out   std_logic_vector(7 downto 0); --
         TXCLKDIVIDER     : out   std_logic_vector(7 downto 0); --

         -- Control lines for pads
         SEN_PE           : out   std_logic;
         SCLK_PE          : out   std_logic;
         SDO_PE           : out   std_logic;
         SDIO_PE          : out   std_logic;
         SDIO_DS          : out   std_logic;
         SCL_DS           : out   std_logic;
         SCL_PE           : out   std_logic;
         SDA_DS           : out   std_logic;
         SDA_PE           : out   std_logic;
         RXCLK_PE         : out   std_logic;
         TXCLK_PE         : out   std_logic;

         MCLK1_PE         : out   std_logic;
         FCLK1_PE         : out   std_logic;
         TXNRX1_PE        : out   std_logic;
         IQ_SEL_EN_1_PE   : out   std_logic;
         DIQ1_PE          : out   std_logic;
         DIQ1_DS          : out   std_logic;
         MCLK2_PE         : out   std_logic;
         FCLK2_PE         : out   std_logic;
         TXNRX2_PE        : out   std_logic;
         IQ_SEL_EN_2_PE   : out   std_logic;
         DIQ2_PE          : out   std_logic;
         DIQ2_DS          : out   std_logic;

         MIMO_EN_A        : out   std_logic;
         MIMO_EN_B        : out   std_logic;
         TXEN_A           : out   std_logic;
         TXEN_B           : out   std_logic;
         RXEN_A           : out   std_logic;
         RXEN_B           : out   std_logic;
         SRST_TXFIFO      : out   std_logic;
         SRST_RXFIFO      : out   std_logic;
         MRST_RX_A        : out   std_logic;
         LRST_RX_A        : out   std_logic;
         MRST_RX_B        : out   std_logic;
         LRST_RX_B        : out   std_logic;
         MRST_TX_A        : out   std_logic;
         LRST_TX_A        : out   std_logic;
         MRST_TX_B        : out   std_logic;
         LRST_TX_B        : out   std_logic;

         MIMO_NEN         : in    std_logic -- From PAD. 0: MIMO; 1: SISO.
      );
   end component lmlcfg;

   -- ----------------------------------------------------------------------------
   component achipcfg is
      port (
         -- Address and location of this module
         -- These signals will be hard wired at the top level
         MADDRESS_TOP            : in    std_logic_vector(3 downto 0);
         MADDRESS_ATRX           : in    std_logic_vector(3 downto 0);

         -- Serial port A IOs
         SDIN                    : in    std_logic; -- Data in
         SCLK                    : in    std_logic; -- Data clock
         SEN                     : in    std_logic; -- Enable signal (active low)
         SDOUT                   : out   std_logic; -- Data out
         -- oen:  out std_logic;      -- Enable for data out
         -- spim_sdout:  in std_logic_vector (13 downto 0);  --Inputs from other SPI modules connected
         -- sddir:  out std_logic;  -- SDIO direction control

         -- Signals coming from the pins or top level serial interface
         HRESET                  : in    std_logic; -- Hard reset signal, resets everything
         CLK                     : in    std_logic; -- Master clock (40MHz), drives shadow register
         BCLK                    : in    std_logic; -- BIST clock

         --=== Control lines ===--

         -- MIMO channel select
         MIMO1EN                 : in    std_logic;
         MIMO2EN                 : in    std_logic;

         -- Soft enables
         STXEN1                  : in    std_logic;
         STXEN2                  : in    std_logic;
         SRXEN1                  : in    std_logic;
         SRXEN2                  : in    std_logic;

         --============================= FROM TOP CONFIGURATION =============================--
         -- AFE control lines
         ISEL_DAC_AFE            : out   std_logic_vector(2 downto 0);
         MODE_INTERLEAVE_AFE     : out   std_logic;
         MUX_AFE_1               : out   std_logic_vector(1 downto 0);
         MUX_AFE_2               : out   std_logic_vector(1 downto 0);
         PD_AFE                  : out   std_logic;
         PD_RX_AFE1              : out   std_logic;
         PD_RX_AFE2              : out   std_logic;
         PD_TX_AFE1              : out   std_logic;
         PD_TX_AFE2              : out   std_logic;

         -- BIAS control lines
         RESRV_BIAS              : out   std_logic_vector(10 downto 0);
         MUX_BIAS_OUT            : out   std_logic_vector(1 downto 0);
         RP_CALIB_BIAS           : out   std_logic_vector(4 downto 0);
         PD_FRP_BIAS             : out   std_logic;
         PD_F_BIAS               : out   std_logic;
         PD_PTRP_BIAS            : out   std_logic;
         PD_PT_BIAS              : out   std_logic;
         PD_BIAS_MASTER          : out   std_logic;

         -- XBUF control lines
         SLFB_XBUF_RX            : out   std_logic;
         SLFB_XBUF_TX            : out   std_logic;
         BYP_XBUF_RX             : out   std_logic;
         BYP_XBUF_TX             : out   std_logic;
         EN_OUT2_XBUF_TX         : out   std_logic;
         EN_TBUFIN_XBUF_RX       : out   std_logic;
         PD_XBUF_RX              : out   std_logic;
         PD_XBUF_TX              : out   std_logic;

         -- CLKGEN control lines
         SDM_TSTO_CGEN           : in    std_logic_vector(13 downto 0);
         RESRV_CGN               : out   std_logic_vector(3 downto 1);

         VCO_CMPHO_CGEN          : in    std_logic;
         VCO_CMPLO_CGEN          : in    std_logic;
         COARSEPLL_COMPO_CGEN    : in    std_logic;
         COARSE_STEPDONE_CGEN    : in    std_logic;

         REV_CLKDAC_CGEN         : out   std_logic;
         REV_CLKADC_CGEN         : out   std_logic;

         CP2_CLKGEN              : out   std_logic_vector(3 downto 0);
         CP3_CLKGEN              : out   std_logic_vector(3 downto 0);
         CZ_CLKGEN               : out   std_logic_vector(3 downto 0);

         ICT_VCO_CGEN            : out   std_logic_vector(4 downto 0);
         CSW_VCO_CGEN            : out   std_logic_vector(7 downto 0);
         COARSE_START_CGEN       : out   std_logic;

         REVPH_PFD_CGEN          : out   std_logic;
         IOFFSET_CP_CGEN         : out   std_logic_vector(5 downto 0);
         IPULSE_CP_CGEN          : out   std_logic_vector(5 downto 0);

         CLKH_OV_CLKL_CLKGN      : out   std_logic_vector(1 downto 0);
         DIV_OUTCH_CLKGEN        : out   std_logic_vector(7 downto 0);
         TST_CLKGEN              : out   std_logic_vector(2 downto 0);

         REV_SDMCLK_CGEN         : out   std_logic;
         SEL_SDMCLK_CGEN         : out   std_logic;
         SX_DITHER_EN_CGEN       : out   std_logic;
         INT_SDM_CGEN            : out   std_logic_vector(9 downto 0);
         FRAC_SDM_CGEN           : out   std_logic_vector(19 downto 0);

         SPDUP_VCO_CGEN          : out   std_logic;
         RESET_N_CGEN            : out   std_logic;
         EN_ADCCLKH_CLKGN        : out   std_logic;
         EN_COARSE_CKLGEN        : out   std_logic;
         EN_INTONLY_SDM_CGEN     : out   std_logic;
         EN_SDM_CLK_CGEN         : out   std_logic;
         EN_SDM_TSTO_CGEN        : out   std_logic;
         PD_CP_CGEN              : out   std_logic;
         PD_FDIV_FB_CGEN         : out   std_logic;
         PD_FDIV_O_CGEN          : out   std_logic;
         PD_SDM_CGEN             : out   std_logic;
         PD_VCO_CGEN             : out   std_logic;
         PD_VCO_COMP_CGEN        : out   std_logic;

         -- LDO control lines
         RDIV_AFE                : out   std_logic_vector(7 downto 0);
         RDIV_SPIBUF             : out   std_logic_vector(7 downto 0);

         RDIV_CPGN               : out   std_logic_vector(7 downto 0);
         RDIV_CPSXR              : out   std_logic_vector(7 downto 0);

         RDIV_CPSXT              : out   std_logic_vector(7 downto 0);
         RDIV_DIG                : out   std_logic_vector(7 downto 0);

         RDIV_DIGGN              : out   std_logic_vector(7 downto 0);
         RDIV_DIGSXR             : out   std_logic_vector(7 downto 0);

         RDIV_DIGSXT             : out   std_logic_vector(7 downto 0);
         RDIV_DIVGN              : out   std_logic_vector(7 downto 0);

         RDIV_DIVSXR             : out   std_logic_vector(7 downto 0);
         RDIV_DIVSXT             : out   std_logic_vector(7 downto 0);

         RDIV_LNA12              : out   std_logic_vector(7 downto 0);
         RDIV_LNA14              : out   std_logic_vector(7 downto 0);

         RDIV_MXRFE              : out   std_logic_vector(7 downto 0);
         RDIV_RBB                : out   std_logic_vector(7 downto 0);

         RDIV_RXBUF              : out   std_logic_vector(7 downto 0);
         RDIV_TBB                : out   std_logic_vector(7 downto 0);

         RDIV_TIA12              : out   std_logic_vector(7 downto 0);
         RDIV_TIA14              : out   std_logic_vector(7 downto 0);

         RDIV_TLOB               : out   std_logic_vector(7 downto 0);
         RDIV_TPAD               : out   std_logic_vector(7 downto 0);

         RDIV_TXBUF              : out   std_logic_vector(7 downto 0);
         RDIV_VCOGN              : out   std_logic_vector(7 downto 0);

         RDIV_VCOSXR             : out   std_logic_vector(7 downto 0);
         RDIV_VCOSXT             : out   std_logic_vector(7 downto 0);

         SPDUP_LDO_AFE           : out   std_logic;
         SPDUP_LDO_CPGN          : out   std_logic;
         SPDUP_LDO_CPSXR         : out   std_logic;
         SPDUP_LDO_CPSXT         : out   std_logic;
         SPDUP_LDO_DIG           : out   std_logic;
         SPDUP_LDO_DIGGN         : out   std_logic;
         SPDUP_LDO_DIGSXR        : out   std_logic;
         SPDUP_LDO_DIGSXT        : out   std_logic;
         SPDUP_LDO_DIVGN         : out   std_logic;

         SPDUP_LDO_DIVSXR        : out   std_logic;
         SPDUP_LDO_DIVSXT        : out   std_logic;
         SPDUP_LDO_LNA12         : out   std_logic;
         SPDUP_LDO_LNA14         : out   std_logic;
         SPDUP_LDO_MXRFE         : out   std_logic;
         SPDUP_LDO_RBB           : out   std_logic;
         SPDUP_LDO_RXBUF         : out   std_logic;
         SPDUP_LDO_TBB           : out   std_logic;
         SPDUP_LDO_TIA12         : out   std_logic;
         SPDUP_LDO_TIA14         : out   std_logic;
         SPDUP_LDO_TLOB          : out   std_logic;
         SPDUP_LDO_TPAD          : out   std_logic;
         SPDUP_LDO_TXBUF         : out   std_logic;
         SPDUP_LDO_VCOGN         : out   std_logic;
         SPDUP_LDO_VCOSXR        : out   std_logic;
         SPDUP_LDO_VCOSXT        : out   std_logic;

         BYP_LDO_AFE             : out   std_logic;
         BYP_LDO_CPGN            : out   std_logic;
         BYP_LDO_CPSXR           : out   std_logic;
         BYP_LDO_CPSXT           : out   std_logic;
         BYP_LDO_DIG             : out   std_logic;
         BYP_LDO_DIGGN           : out   std_logic;
         BYP_LDO_DIGSXR          : out   std_logic;
         BYP_LDO_DIGSXT          : out   std_logic;
         BYP_LDO_DIVGN           : out   std_logic;
         BYP_LDO_DIVSXR          : out   std_logic;
         BYP_LDO_DIVSXT          : out   std_logic;
         BYP_LDO_LNA12           : out   std_logic;
         BYP_LDO_LNA14           : out   std_logic;
         BYP_LDO_MXRFE           : out   std_logic;
         BYP_LDO_RBB             : out   std_logic;
         BYP_LDO_RXBUF           : out   std_logic;

         BYP_LDO_TBB             : out   std_logic;
         BYP_LDO_TIA12           : out   std_logic;
         BYP_LDO_TIA14           : out   std_logic;
         BYP_LDO_TLOB            : out   std_logic;
         BYP_LDO_TPAD            : out   std_logic;
         BYP_LDO_TXBUF           : out   std_logic;
         BYP_LDO_VCOGN           : out   std_logic;
         BYP_LDO_VCOSXR          : out   std_logic;
         BYP_LDO_VCOSXT          : out   std_logic;

         EN_LOADIMP_LDO_AFE      : out   std_logic;
         EN_LOADIMP_LDO_CPGN     : out   std_logic;
         EN_LOADIMP_LDO_CPSXR    : out   std_logic;

         EN_LOADIMP_LDO_CPSXT    : out   std_logic;
         EN_LOADIMP_LDO_DIG      : out   std_logic;
         EN_LOADIMP_LDO_DIGGN    : out   std_logic;
         EN_LOADIMP_LDO_DIGSXR   : out   std_logic;
         EN_LOADIMP_LDO_DIGSXT   : out   std_logic;
         EN_LOADIMP_LDO_DIVGN    : out   std_logic;
         EN_LOADIMP_LDO_DIVSXR   : out   std_logic;
         EN_LOADIMP_LDO_DIVSXT   : out   std_logic;
         EN_LOADIMP_LDO_LNA12    : out   std_logic;
         EN_LOADIMP_LDO_LNA14    : out   std_logic;
         EN_LOADIMP_LDO_MXRFE    : out   std_logic;
         EN_LOADIMP_LDO_RBB      : out   std_logic;
         EN_LOADIMP_LDO_RXBUF    : out   std_logic;
         EN_LOADIMP_LDO_TBB      : out   std_logic;
         EN_LOADIMP_LDO_TIA12    : out   std_logic;
         EN_LOADIMP_LDO_TIA14    : out   std_logic;

         EN_LOADIMP_LDO_TLOB     : out   std_logic;
         EN_LOADIMP_LDO_TPAD     : out   std_logic;
         EN_LOADIMP_LDO_TXBUF    : out   std_logic;
         EN_LOADIMP_LDO_VCOGN    : out   std_logic;
         EN_LOADIMP_LDO_VCOSXR   : out   std_logic;
         EN_LOADIMP_LDO_VCOSXT   : out   std_logic;
         EN_LDO_AFE              : out   std_logic;
         EN_LDO_CPGN             : out   std_logic;
         EN_LDO_CPSXR            : out   std_logic;
         EN_LDO_TLOB             : out   std_logic;
         EN_LDO_TPAD             : out   std_logic;
         EN_LDO_TXBUF            : out   std_logic;
         EN_LDO_VCOGN            : out   std_logic;
         EN_LDO_VCOSXR           : out   std_logic;
         EN_LDO_VCOSXT           : out   std_logic;
         EN_LDO_CPSXT            : out   std_logic;

         EN_LDO_DIG              : out   std_logic;
         EN_LDO_DIGGN            : out   std_logic;
         EN_LDO_DIGSXR           : out   std_logic;
         EN_LDO_DIGSXT           : out   std_logic;
         EN_LDO_DIVGN            : out   std_logic;
         EN_LDO_DIVSXR           : out   std_logic;
         EN_LDO_DIVSXT           : out   std_logic;
         EN_LDO_LNA12            : out   std_logic;
         EN_LDO_LNA14            : out   std_logic;
         EN_LDO_MXRFE            : out   std_logic;
         EN_LDO_RBB              : out   std_logic;
         EN_LDO_RXBUF            : out   std_logic;
         EN_LDO_TBB              : out   std_logic;
         EN_LDO_TIA12            : out   std_logic;
         EN_LDO_TIA14            : out   std_logic;

         BYP_LDO_DIGIP1          : out   std_logic;
         PD_LDO_DIGIP1           : out   std_logic;
         EN_LOADIMP_LDO_DIGIP1   : out   std_logic;
         RDIV_DIGIP1             : out   std_logic_vector(7 downto 0);
         SPDUP_LDO_DIGIP1        : out   std_logic;
         BYP_LDO_DIGIP2          : out   std_logic;
         PD_LDO_DIGIP2           : out   std_logic;
         EN_LOADIMP_LDO_DIGIP2   : out   std_logic;
         RDIV_DIGIP2             : out   std_logic_vector(7 downto 0);
         SPDUP_LDO_DIGIP2        : out   std_logic;
         PD_LDO_SPIBUF           : out   std_logic;
         EN_LOADIMP_LDO_SPIBUF   : out   std_logic;
         BYP_LDO_SPIBUF          : out   std_logic;
         SPDUP_LDO_SPIBUF        : out   std_logic;

         -- Clock delay buffer related
         CDSN_TXATSP             : out   std_logic;
         CDSN_TXBTSP             : out   std_logic;
         CDSN_RXATSP             : out   std_logic;
         CDSN_RXBTSP             : out   std_logic;
         CDSN_TXALML             : out   std_logic;
         CDSN_TXBLML             : out   std_logic;
         CDSN_RXALML             : out   std_logic;
         CDSN_RXBLML             : out   std_logic;
         CDSN_MCLK2              : out   std_logic;
         CDSN_MCLK1              : out   std_logic;

         CDS_TXATSP              : out   std_logic_vector(3 downto 0);
         CDS_TXBTSP              : out   std_logic_vector(3 downto 0);
         CDS_RXATSP              : out   std_logic_vector(3 downto 0);
         CDS_RXBTSP              : out   std_logic_vector(3 downto 0);

         CDS_TXALML              : out   std_logic_vector(3 downto 0);
         CDS_TXBLML              : out   std_logic_vector(3 downto 0);
         CDS_RXALML              : out   std_logic_vector(3 downto 0);
         CDS_RXBLML              : out   std_logic_vector(3 downto 0);

         CDS_MCLK2               : out   std_logic_vector(3 downto 0);
         CDS_MCLK1               : out   std_logic_vector(3 downto 0);

         -- SPARE
         SPARE0                  : out   std_logic_vector(15 downto 0);
         SPARE1                  : out   std_logic_vector(15 downto 0);
         SPARE2                  : out   std_logic_vector(15 downto 0);
         SPARE3                  : out   std_logic_vector(15 downto 0);

         --============================= FROM ATRX CONFIGURATION, CNANNEL 1 =============================--
         -- TRF control lines
         CDC_I_TRF_1             : out   std_logic_vector(3 downto 0);
         CDC_Q_TRF_1             : out   std_logic_vector(3 downto 0);
         --
         LOBIASN_TXM_TRF_1       : out   std_logic_vector(4 downto 0);
         LOBIASP_TXX_TRF_1       : out   std_logic_vector(4 downto 0);
         --
         GCAS_GNDREF_TXPAD_TRF_1 : out   std_logic;
         ICT_LIN_TXPAD_TRF_1     : out   std_logic_vector(4 downto 0);
         ICT_MAIN_TXPAD_TRF_1    : out   std_logic_vector(4 downto 0);
         VGCAS_TXPAD_TRF_1       : out   std_logic_vector(4 downto 0);
         --
         SEL_BAND1_TRF_1         : out   std_logic;
         SEL_BAND2_TRF_1         : out   std_logic;
         F_TXPAD_TRF_1           : out   std_logic_vector(2 downto 0);
         L_LOOPB_TXPAD_TRF_1     : out   std_logic_vector(1 downto 0);
         LOSS_LIN_TXPAD_TRF_1    : out   std_logic_vector(4 downto 0);
         LOSS_MAIN_TXPAD_TRF_1   : out   std_logic_vector(4 downto 0);
         EN_LOOPB_TXPAD_TRF_1    : out   std_logic;
         --
         EN_LOWBWLOMX_TMX_TRF_1  : out   std_logic;
         EN_NEXTTX_TRF_1         : out   std_logic;
         EN_AMPHF_PDET_TRF_1     : out   std_logic_vector(1 downto 0);
         LOADR_PDET_TRF_1        : out   std_logic_vector(1 downto 0);

         PD_PDET_TRF_1           : out   std_logic;
         PD_TLOBUF_TRF_1         : out   std_logic;
         PD_TXPAD_TRF_1          : out   std_logic;

         -- TBB control lines
         RESRV_TBB_1             : out   std_logic_vector(5 downto 0);
         --
         TSTIN_TBB_1             : out   std_logic_vector(1 downto 0);
         BYPLADDER_TBB_1         : out   std_logic;
         CCAL_LPFLAD_TBB_1       : out   std_logic_vector(4 downto 0);
         RCAL_LPFS5_TBB_1        : out   std_logic_vector(7 downto 0);
         --
         RCAL_LPFH_TBB_1         : out   std_logic_vector(7 downto 0);
         RCAL_LPFLAD_TBB_1       : out   std_logic_vector(7 downto 0);
         --
         CG_IAMP_TBB_1           : out   std_logic_vector(5 downto 0);
         ICT_IAMP_FRP_TBB_1      : out   std_logic_vector(4 downto 0);
         ICT_IAMP_GG_FRP_TBB_1   : out   std_logic_vector(4 downto 0);
         --
         ICT_LPFH_F_TBB_1        : out   std_logic_vector(4 downto 0);
         ICT_LPFLAD_F_TBB_1      : out   std_logic_vector(4 downto 0);
         ICT_LPFLAD_PT_TBB_1     : out   std_logic_vector(4 downto 0);
         --
         ICT_LPFS5_F_TBB_1       : out   std_logic_vector(4 downto 0);
         ICT_LPFS5_PT_TBB_1      : out   std_logic_vector(4 downto 0);
         ICT_LPF_H_PT_TBB_1      : out   std_logic_vector(4 downto 0);
         --
         STATPULSE_TBB_1         : out   std_logic;
         LOOPB_TBB_1             : out   std_logic_vector(2 downto 0);
         PD_LPFH_TBB_1           : out   std_logic;
         PD_LPFIAMP_TBB_1        : out   std_logic;
         PD_LPFLAD_TBB_1         : out   std_logic;
         PD_LPFS5_TBB_1          : out   std_logic;
         PD_TBB_1                : out   std_logic;

         -- RFE control lines

         PD_LNA_RFE_1            : out   std_logic;
         SEL_PATH_RFE_1          : out   std_logic_vector(1 downto 0);

         --
         RCOMP_TIA_RFE_1         : out   std_logic_vector(3 downto 0);
         RFB_TIA_RFE_1           : out   std_logic_vector(4 downto 0);
         --
         G_LNA_RFE_1             : out   std_logic_vector(3 downto 0);
         G_RXLOOPB_RFE_1         : out   std_logic_vector(3 downto 0);
         G_TIA_RFE_1             : out   std_logic_vector(1 downto 0);
         --
         CAP_RXMXO_RFE_1         : out   std_logic_vector(4 downto 0);
         CCOMP_TIA_RFE_1         : out   std_logic_vector(3 downto 0);
         CFB_TIA_RFE_1           : out   std_logic_vector(11 downto 0);
         CGSIN_LNA_RFE_1         : out   std_logic_vector(4 downto 0);
         --
         ICT_LNACMO_RFE_1        : out   std_logic_vector(4 downto 0);
         ICT_LNA_RFE_1           : out   std_logic_vector(4 downto 0);
         ICT_LODC_RFE_1          : out   std_logic_vector(4 downto 0);
         --
         ICT_LOOPB_RFE_1         : out   std_logic_vector(4 downto 0);
         ICT_TIAMAIN_RFE_1       : out   std_logic_vector(4 downto 0);
         ICT_TIAOUT_RFE_1        : out   std_logic_vector(4 downto 0);
         --
         DCOFFI_RFE_1            : out   std_logic_vector(6 downto 0);
         DCOFFQ_RFE_1            : out   std_logic_vector(6 downto 0);
         --
         EN_DCOFF_RXFE_RFE_1     : out   std_logic;
         EN_INSHSW_H_RFE_1       : out   std_logic;
         EN_INSHSW_LB1_RFE_1     : out   std_logic;
         EN_INSHSW_LB2_RFE_1     : out   std_logic;
         EN_INSHSW_L_RFE_1       : out   std_logic;
         EN_INSHSW_W_RFE_1       : out   std_logic;
         EN_NEXTRX_RFE_1         : out   std_logic;
         --
         PD_RLOOPB_1_RFE_1       : out   std_logic;
         PD_RLOOPB_2_RFE_1       : out   std_logic;
         PD_MXLOBUF_RFE_1        : out   std_logic;
         PD_QGEN_RFE_1           : out   std_logic;
         PD_RSSI_RFE_1           : out   std_logic;
         PD_TIA_RFE_1            : out   std_logic;

         -- RBB control lines
         RESRV_RBB_1             : out   std_logic_vector(6 downto 0);
         --
         INPUT_CTL_PGA_RBB_1     : out   std_logic_vector(2 downto 0);
         RCC_CTL_PGA_RBB_1       : out   std_logic_vector(4 downto 0);
         C_CTL_PGA_RBB_1         : out   std_logic_vector(7 downto 0);
         --
         OSW_PGA_RBB_1           : out   std_logic;
         ICT_PGA_OUT_RBB_1       : out   std_logic_vector(4 downto 0);
         ICT_PGA_IN_RBB_1        : out   std_logic_vector(4 downto 0);
         G_PGA_RBB_1             : out   std_logic_vector(4 downto 0);
         --
         ICT_LPF_IN_RBB_1        : out   std_logic_vector(4 downto 0);
         ICT_LPF_OUT_RBB_1       : out   std_logic_vector(4 downto 0);
         --
         RCC_CTL_LPFL_RBB_1      : out   std_logic_vector(2 downto 0);
         C_CTL_LPFL_RBB_1        : out   std_logic_vector(10 downto 0);
         --
         R_CTL_LPF_RBB_1         : out   std_logic_vector(4 downto 0);
         RCC_CTL_LPFH_RBB_1      : out   std_logic_vector(2 downto 0);
         C_CTL_LPFH_RBB_1        : out   std_logic_vector(7 downto 0);
         --
         EN_LB_LPFH_RBB_1        : out   std_logic;
         EN_LB_LPFL_RBB_1        : out   std_logic;
         PD_LPFH_RBB_1           : out   std_logic;
         PD_LPFL_RBB_1           : out   std_logic;
         PD_PGA_RBB_1            : out   std_logic;

         -- SX control lines
         RESRVE_SXR              : out   std_logic_vector(4 downto 0);

         -- aditional, instead resrv
         PD_FBDIV_SXR            : out   std_logic;
         PD_FBDIV_SXT            : out   std_logic;
         CDC_I_RFE_1             : out   std_logic_vector(3 downto 0);
         CDC_Q_RFE_1             : out   std_logic_vector(3 downto 0);
         CDC_I_RFE_2             : out   std_logic_vector(3 downto 0);
         CDC_Q_RFE_2             : out   std_logic_vector(3 downto 0);

         --
         VCO_CMPHO_SXR           : in    std_logic;
         VCO_CMPLO_SXR           : in    std_logic;
         COARSEPLL_COMPO_SXR     : in    std_logic;
         COARSE_STEPDONE_SXR     : in    std_logic;

         SDM_TSTO_SXR            : in    std_logic_vector(13 downto 0);

         --
         CP2_PLL_SXR             : out   std_logic_vector(3 downto 0);
         CP3_PLL_SXR             : out   std_logic_vector(3 downto 0);
         CZ_SXR                  : out   std_logic_vector(3 downto 0);
         --
         REVPH_PFD_SXR           : out   std_logic;
         IOFFSET_CP_SXR          : out   std_logic_vector(5 downto 0);
         IPULSE_CP_SXR           : out   std_logic_vector(5 downto 0);
         --
         RSEL_LDO_VCO_SXR        : out   std_logic_vector(4 downto 0);
         CSW_VCO_SXR             : out   std_logic_vector(7 downto 0);
         SEL_VCO_SXR             : out   std_logic_vector(1 downto 0);
         COARSE_START_SXR        : out   std_logic;
         --
         VDIV_VCO_SXR            : out   std_logic_vector(7 downto 0);
         ICT_VCO_SXR             : out   std_logic_vector(7 downto 0);
         --
         PW_DIV2_LOCH_SXR        : out   std_logic_vector(2 downto 0);
         PW_DIV4_LOCH_SXR        : out   std_logic_vector(2 downto 0);
         DIV_LOCH_SXR            : out   std_logic_vector(2 downto 0);
         TST_SX_SXR              : out   std_logic_vector(2 downto 0);
         SEL_SDMCLK_SXR          : out   std_logic;
         SX_DITHER_EN_SXR        : out   std_logic;
         REV_SDMCLK_SXR          : out   std_logic;
         --
         INT_SDM_SXR             : out   std_logic_vector(9 downto 0);
         FRAC_SDM_SXR            : out   std_logic_vector(19 downto 0);
         --
         RESET_N_SXR             : out   std_logic;
         SPDUP_VCO_SXR           : out   std_logic;
         BYPLDO_VCO_SXR          : out   std_logic;
         EN_COARSEPLL_SXR        : out   std_logic;
         CURLIM_VCO_SXR          : out   std_logic;
         EN_DIV2_DIVPROG_SXR     : out   std_logic;
         EN_INTONLY_SDM_SXR      : out   std_logic;
         EN_SDM_CLK_SXR          : out   std_logic;
         EN_SDM_TSTO_SXR         : out   std_logic;
         PD_CP_SXR               : out   std_logic;
         PD_FDIV_SXR             : out   std_logic;
         PD_SDM_SXR              : out   std_logic;
         PD_VCO_COMP_SXR         : out   std_logic;
         PD_VCO_SXR              : out   std_logic;

         --============================= FROM ATRX CONFIGURATION, CNANNEL 2 =============================--
         -- TRF control lines
         CDC_I_TRF_2             : out   std_logic_vector(3 downto 0);
         CDC_Q_TRF_2             : out   std_logic_vector(3 downto 0);
         --
         LOBIASN_TXM_TRF_2       : out   std_logic_vector(4 downto 0);
         LOBIASP_TXX_TRF_2       : out   std_logic_vector(4 downto 0);
         --
         GCAS_GNDREF_TXPAD_TRF_2 : out   std_logic;
         ICT_LIN_TXPAD_TRF_2     : out   std_logic_vector(4 downto 0);
         ICT_MAIN_TXPAD_TRF_2    : out   std_logic_vector(4 downto 0);
         VGCAS_TXPAD_TRF_2       : out   std_logic_vector(4 downto 0);
         --
         SEL_BAND1_TRF_2         : out   std_logic;
         SEL_BAND2_TRF_2         : out   std_logic;
         F_TXPAD_TRF_2           : out   std_logic_vector(2 downto 0);
         L_LOOPB_TXPAD_TRF_2     : out   std_logic_vector(1 downto 0);
         LOSS_LIN_TXPAD_TRF_2    : out   std_logic_vector(4 downto 0);
         LOSS_MAIN_TXPAD_TRF_2   : out   std_logic_vector(4 downto 0);
         EN_LOOPB_TXPAD_TRF_2    : out   std_logic;
         --
         EN_LOWBWLOMX_TMX_TRF_2  : out   std_logic;
         EN_NEXTTX_TRF_2         : out   std_logic;
         EN_AMPHF_PDET_TRF_2     : out   std_logic_vector(1 downto 0);
         LOADR_PDET_TRF_2        : out   std_logic_vector(1 downto 0);

         PD_PDET_TRF_2           : out   std_logic;
         PD_TLOBUF_TRF_2         : out   std_logic;
         PD_TXPAD_TRF_2          : out   std_logic;

         -- TBB control lines
         RESRV_TBB_2             : out   std_logic_vector(5 downto 0);
         --
         TSTIN_TBB_2             : out   std_logic_vector(1 downto 0);
         BYPLADDER_TBB_2         : out   std_logic;
         CCAL_LPFLAD_TBB_2       : out   std_logic_vector(4 downto 0);
         RCAL_LPFS5_TBB_2        : out   std_logic_vector(7 downto 0);
         --
         RCAL_LPFH_TBB_2         : out   std_logic_vector(7 downto 0);
         RCAL_LPFLAD_TBB_2       : out   std_logic_vector(7 downto 0);
         --
         CG_IAMP_TBB_2           : out   std_logic_vector(5 downto 0);
         ICT_IAMP_FRP_TBB_2      : out   std_logic_vector(4 downto 0);
         ICT_IAMP_GG_FRP_TBB_2   : out   std_logic_vector(4 downto 0);
         --
         ICT_LPFH_F_TBB_2        : out   std_logic_vector(4 downto 0);
         ICT_LPFLAD_F_TBB_2      : out   std_logic_vector(4 downto 0);
         ICT_LPFLAD_PT_TBB_2     : out   std_logic_vector(4 downto 0);
         --
         ICT_LPFS5_F_TBB_2       : out   std_logic_vector(4 downto 0);
         ICT_LPFS5_PT_TBB_2      : out   std_logic_vector(4 downto 0);
         ICT_LPF_H_PT_TBB_2      : out   std_logic_vector(4 downto 0);
         --
         STATPULSE_TBB_2         : out   std_logic;
         LOOPB_TBB_2             : out   std_logic_vector(2 downto 0);
         PD_LPFH_TBB_2           : out   std_logic;
         PD_LPFIAMP_TBB_2        : out   std_logic;
         PD_LPFLAD_TBB_2         : out   std_logic;
         PD_LPFS5_TBB_2          : out   std_logic;
         PD_TBB_2                : out   std_logic;

         -- RFE control lines

         PD_LNA_RFE_2            : out   std_logic;
         SEL_PATH_RFE_2          : out   std_logic_vector(1 downto 0);

         --

         RCOMP_TIA_RFE_2         : out   std_logic_vector(3 downto 0);
         RFB_TIA_RFE_2           : out   std_logic_vector(4 downto 0);
         --
         G_LNA_RFE_2             : out   std_logic_vector(3 downto 0);
         G_RXLOOPB_RFE_2         : out   std_logic_vector(3 downto 0);
         G_TIA_RFE_2             : out   std_logic_vector(1 downto 0);
         --
         CAP_RXMXO_RFE_2         : out   std_logic_vector(4 downto 0);
         CCOMP_TIA_RFE_2         : out   std_logic_vector(3 downto 0);
         CFB_TIA_RFE_2           : out   std_logic_vector(11 downto 0);
         CGSIN_LNA_RFE_2         : out   std_logic_vector(4 downto 0);
         --
         ICT_LNACMO_RFE_2        : out   std_logic_vector(4 downto 0);
         ICT_LNA_RFE_2           : out   std_logic_vector(4 downto 0);
         ICT_LODC_RFE_2          : out   std_logic_vector(4 downto 0);
         --
         ICT_LOOPB_RFE_2         : out   std_logic_vector(4 downto 0);
         ICT_TIAMAIN_RFE_2       : out   std_logic_vector(4 downto 0);
         ICT_TIAOUT_RFE_2        : out   std_logic_vector(4 downto 0);
         --
         DCOFFI_RFE_2            : out   std_logic_vector(6 downto 0);
         DCOFFQ_RFE_2            : out   std_logic_vector(6 downto 0);
         --
         EN_DCOFF_RXFE_RFE_2     : out   std_logic;
         EN_INSHSW_H_RFE_2       : out   std_logic;
         EN_INSHSW_LB1_RFE_2     : out   std_logic;
         EN_INSHSW_LB2_RFE_2     : out   std_logic;
         EN_INSHSW_L_RFE_2       : out   std_logic;
         EN_INSHSW_W_RFE_2       : out   std_logic;
         EN_NEXTRX_RFE_2         : out   std_logic;
         --
         PD_RLOOPB_1_RFE_2       : out   std_logic;
         PD_RLOOPB_2_RFE_2       : out   std_logic;
         PD_MXLOBUF_RFE_2        : out   std_logic;
         PD_QGEN_RFE_2           : out   std_logic;
         PD_RSSI_RFE_2           : out   std_logic;
         PD_TIA_RFE_2            : out   std_logic;

         -- RBB control lines
         RESRV_RBB_2             : out   std_logic_vector(6 downto 0);
         --
         INPUT_CTL_PGA_RBB_2     : out   std_logic_vector(2 downto 0);
         RCC_CTL_PGA_RBB_2       : out   std_logic_vector(4 downto 0);
         C_CTL_PGA_RBB_2         : out   std_logic_vector(7 downto 0);
         --
         OSW_PGA_RBB_2           : out   std_logic;
         ICT_PGA_OUT_RBB_2       : out   std_logic_vector(4 downto 0);
         ICT_PGA_IN_RBB_2        : out   std_logic_vector(4 downto 0);
         G_PGA_RBB_2             : out   std_logic_vector(4 downto 0);
         --
         ICT_LPF_IN_RBB_2        : out   std_logic_vector(4 downto 0);
         ICT_LPF_OUT_RBB_2       : out   std_logic_vector(4 downto 0);
         --
         RCC_CTL_LPFL_RBB_2      : out   std_logic_vector(2 downto 0);
         C_CTL_LPFL_RBB_2        : out   std_logic_vector(10 downto 0);
         --
         R_CTL_LPF_RBB_2         : out   std_logic_vector(4 downto 0);
         RCC_CTL_LPFH_RBB_2      : out   std_logic_vector(2 downto 0);
         C_CTL_LPFH_RBB_2        : out   std_logic_vector(7 downto 0);
         --
         EN_LB_LPFH_RBB_2        : out   std_logic;
         EN_LB_LPFL_RBB_2        : out   std_logic;
         PD_LPFH_RBB_2           : out   std_logic;
         PD_LPFL_RBB_2           : out   std_logic;
         PD_PGA_RBB_2            : out   std_logic;

         -- SX control lines
         RESRV_SXT               : out   std_logic;

         --
         VCO_CMPHO_SXT           : in    std_logic;
         VCO_CMPLO_SXT           : in    std_logic;
         COARSEPLL_COMPO_SXT     : in    std_logic;
         COARSE_STEPDONE_SXT     : in    std_logic;

         SDM_TSTO_SXT            : in    std_logic_vector(13 downto 0);

         --
         CP2_PLL_SXT             : out   std_logic_vector(3 downto 0);
         CP3_PLL_SXT             : out   std_logic_vector(3 downto 0);
         CZ_SXT                  : out   std_logic_vector(3 downto 0);
         --
         REVPH_PFD_SXT           : out   std_logic;
         IOFFSET_CP_SXT          : out   std_logic_vector(5 downto 0);
         IPULSE_CP_SXT           : out   std_logic_vector(5 downto 0);
         --
         RSEL_LDO_VCO_SXT        : out   std_logic_vector(4 downto 0);
         CSW_VCO_SXT             : out   std_logic_vector(7 downto 0);
         SEL_VCO_SXT             : out   std_logic_vector(1 downto 0);
         COARSE_START_SXT        : out   std_logic;
         --
         VDIV_VCO_SXT            : out   std_logic_vector(7 downto 0);
         ICT_VCO_SXT             : out   std_logic_vector(7 downto 0);
         --
         PW_DIV2_LOCH_SXT        : out   std_logic_vector(2 downto 0);
         PW_DIV4_LOCH_SXT        : out   std_logic_vector(2 downto 0);
         DIV_LOCH_SXT            : out   std_logic_vector(2 downto 0);
         TST_SX_SXT              : out   std_logic_vector(2 downto 0);
         SEL_SDMCLK_SXT          : out   std_logic;
         SX_DITHER_EN_SXT        : out   std_logic;
         REV_SDMCLK_SXT          : out   std_logic;
         --
         INT_SDM_SXT             : out   std_logic_vector(9 downto 0);
         FRAC_SDM_SXT            : out   std_logic_vector(19 downto 0);
         --
         RESET_N_SXT             : out   std_logic;
         SPDUP_VCO_SXT           : out   std_logic;
         BYPLDO_VCO_SXT          : out   std_logic;
         EN_COARSEPLL_SXT        : out   std_logic;
         CURLIM_VCO_SXT          : out   std_logic;
         EN_DIV2_DIVPROG_SXT     : out   std_logic;
         EN_INTONLY_SDM_SXT      : out   std_logic;
         EN_SDM_CLK_SXT          : out   std_logic;
         EN_SDM_TSTO_SXT         : out   std_logic;
         PD_LOCH_T2RBUF          : out   std_logic;
         PD_CP_SXT               : out   std_logic;
         PD_FDIV_SXT             : out   std_logic;
         PD_SDM_SXT              : out   std_logic;
         PD_VCO_COMP_SXT         : out   std_logic;
         PD_VCO_SXT              : out   std_logic
      );
   end component achipcfg;

   -- ----------------------------------------------------------------------------
   component acbufl is
      port (
         ------------------------------------------
         -- connects to spi modulle

         -- AFE control lines
         MUX_AFE_1_I               : in    std_logic_vector(1 downto 0);
         MUX_AFE_2_I               : in    std_logic_vector(1 downto 0);
         PD_AFE_I                  : in    std_logic;

         -- BIAS control lines
         RESRV_BIAS_I              : in    std_logic_vector(10 downto 0);
         MUX_BIAS_OUT_I            : in    std_logic_vector(1 downto 0);
         RP_CALIB_BIAS_I           : in    std_logic_vector(4 downto 0);
         PD_FRP_BIAS_I             : in    std_logic;
         PD_F_BIAS_I               : in    std_logic;
         PD_PTRP_BIAS_I            : in    std_logic;
         PD_PT_BIAS_I              : in    std_logic;
         PD_BIAS_MASTER_I          : in    std_logic;

         -- XBUF control lines
         SLFB_XBUF_TX_I            : in    std_logic;
         BYP_XBUF_TX_I             : in    std_logic;
         EN_OUT2_XBUF_TX_I         : in    std_logic;
         PD_XBUF_TX_I              : in    std_logic;

         -- CLKGEN control lines

         -- LDO control lines
         RDIV_CPGN_I               : in    std_logic_vector(7 downto 0);
         RDIV_CPSXT_I              : in    std_logic_vector(7 downto 0);
         RDIV_DIG_I                : in    std_logic_vector(7 downto 0);
         RDIV_DIGGN_I              : in    std_logic_vector(7 downto 0);
         RDIV_DIGSXT_I             : in    std_logic_vector(7 downto 0);
         RDIV_DIVGN_I              : in    std_logic_vector(7 downto 0);
         RDIV_DIVSXT_I             : in    std_logic_vector(7 downto 0);
         RDIV_TBB_I                : in    std_logic_vector(7 downto 0);
         RDIV_TLOB_I               : in    std_logic_vector(7 downto 0);
         RDIV_TPAD_I               : in    std_logic_vector(7 downto 0);
         RDIV_TXBUF_I              : in    std_logic_vector(7 downto 0);
         RDIV_VCOGN_I              : in    std_logic_vector(7 downto 0);
         RDIV_VCOSXT_I             : in    std_logic_vector(7 downto 0);
         SPDUP_LDO_CPGN_I          : in    std_logic;
         SPDUP_LDO_CPSXT_I         : in    std_logic;
         SPDUP_LDO_DIG_I           : in    std_logic;
         SPDUP_LDO_DIGGN_I         : in    std_logic;
         SPDUP_LDO_DIGSXT_I        : in    std_logic;
         SPDUP_LDO_DIVGN_I         : in    std_logic;
         SPDUP_LDO_DIVSXT_I        : in    std_logic;
         SPDUP_LDO_TBB_I           : in    std_logic;
         SPDUP_LDO_TLOB_I          : in    std_logic;
         SPDUP_LDO_TPAD_I          : in    std_logic;
         SPDUP_LDO_TXBUF_I         : in    std_logic;
         SPDUP_LDO_VCOGN_I         : in    std_logic;
         SPDUP_LDO_VCOSXT_I        : in    std_logic;
         BYP_LDO_CPGN_I            : in    std_logic;
         BYP_LDO_CPSXT_I           : in    std_logic;
         BYP_LDO_DIG_I             : in    std_logic;
         BYP_LDO_DIGGN_I           : in    std_logic;
         BYP_LDO_DIGSXT_I          : in    std_logic;
         BYP_LDO_DIVGN_I           : in    std_logic;
         BYP_LDO_DIVSXT_I          : in    std_logic;
         BYP_LDO_TBB_I             : in    std_logic;
         BYP_LDO_TLOB_I            : in    std_logic;
         BYP_LDO_TPAD_I            : in    std_logic;
         BYP_LDO_TXBUF_I           : in    std_logic;
         BYP_LDO_VCOGN_I           : in    std_logic;
         BYP_LDO_VCOSXT_I          : in    std_logic;
         EN_LOADIMP_LDO_CPGN_I     : in    std_logic;
         EN_LOADIMP_LDO_CPSXT_I    : in    std_logic;
         EN_LOADIMP_LDO_DIG_I      : in    std_logic;
         EN_LOADIMP_LDO_DIGGN_I    : in    std_logic;
         EN_LOADIMP_LDO_DIGSXT_I   : in    std_logic;
         EN_LOADIMP_LDO_DIVGN_I    : in    std_logic;
         EN_LOADIMP_LDO_DIVSXT_I   : in    std_logic;
         EN_LOADIMP_LDO_TBB_I      : in    std_logic;
         EN_LOADIMP_LDO_TLOB_I     : in    std_logic;
         EN_LOADIMP_LDO_TPAD_I     : in    std_logic;
         EN_LOADIMP_LDO_TXBUF_I    : in    std_logic;
         EN_LOADIMP_LDO_VCOGN_I    : in    std_logic;
         EN_LOADIMP_LDO_VCOSXT_I   : in    std_logic;
         EN_LDO_CPGN_I             : in    std_logic;
         EN_LDO_TLOB_I             : in    std_logic;
         EN_LDO_TPAD_I             : in    std_logic;
         EN_LDO_TXBUF_I            : in    std_logic;
         EN_LDO_VCOGN_I            : in    std_logic;
         EN_LDO_VCOSXT_I           : in    std_logic;
         EN_LDO_CPSXT_I            : in    std_logic;
         EN_LDO_DIG_I              : in    std_logic;
         EN_LDO_DIGGN_I            : in    std_logic;
         EN_LDO_DIGSXT_I           : in    std_logic;
         EN_LDO_DIVGN_I            : in    std_logic;
         EN_LDO_DIVSXT_I           : in    std_logic;
         EN_LDO_TBB_I              : in    std_logic;

         --============================= FROM ATRX CONFIGURATION, CNANNEL 1 =============================--
         -- TRF control lines
         LOBIASN_TXM_TRF_1_I       : in    std_logic_vector(4 downto 0);
         LOBIASP_TXX_TRF_1_I       : in    std_logic_vector(4 downto 0);
         --
         GCAS_GNDREF_TXPAD_TRF_1_I : in    std_logic;
         ICT_LIN_TXPAD_TRF_1_I     : in    std_logic_vector(4 downto 0);
         ICT_MAIN_TXPAD_TRF_1_I    : in    std_logic_vector(4 downto 0);
         VGCAS_TXPAD_TRF_1_I       : in    std_logic_vector(4 downto 0);
         --
         SEL_BAND1_TRF_1_I         : in    std_logic;
         SEL_BAND2_TRF_1_I         : in    std_logic;
         F_TXPAD_TRF_1_I           : in    std_logic_vector(2 downto 0);
         L_LOOPB_TXPAD_TRF_1_I     : in    std_logic_vector(1 downto 0);
         LOSS_LIN_TXPAD_TRF_1_I    : in    std_logic_vector(4 downto 0);
         LOSS_MAIN_TXPAD_TRF_1_I   : in    std_logic_vector(4 downto 0);
         EN_LOOPB_TXPAD_TRF_1_I    : in    std_logic;
         --
         EN_LOWBWLOMX_TMX_TRF_1_I  : in    std_logic;
         EN_NEXTTX_TRF_1_I         : in    std_logic;
         EN_AMPHF_PDET_TRF_1_I     : in    std_logic_vector(1 downto 0);
         LOADR_PDET_TRF_1_I        : in    std_logic_vector(1 downto 0);

         PD_PDET_TRF_1_I           : in    std_logic;
         PD_TLOBUF_TRF_1_I         : in    std_logic;
         PD_TXPAD_TRF_1_I          : in    std_logic;

         -- TBB control lines
         RESRV_TBB_1_I             : in    std_logic_vector(5 downto 0);
         --
         TSTIN_TBB_1_I             : in    std_logic_vector(1 downto 0);
         BYPLADDER_TBB_1_I         : in    std_logic;
         CCAL_LPFLAD_TBB_1_I       : in    std_logic_vector(4 downto 0);
         RCAL_LPFS5_TBB_1_I        : in    std_logic_vector(7 downto 0);
         --
         RCAL_LPFH_TBB_1_I         : in    std_logic_vector(7 downto 0);
         RCAL_LPFLAD_TBB_1_I       : in    std_logic_vector(7 downto 0);
         --
         CG_IAMP_TBB_1_I           : in    std_logic_vector(5 downto 0);
         ICT_IAMP_FRP_TBB_1_I      : in    std_logic_vector(4 downto 0);
         ICT_IAMP_GG_FRP_TBB_1_I   : in    std_logic_vector(4 downto 0);
         --
         ICT_LPFH_F_TBB_1_I        : in    std_logic_vector(4 downto 0);
         ICT_LPFLAD_F_TBB_1_I      : in    std_logic_vector(4 downto 0);
         ICT_LPFLAD_PT_TBB_1_I     : in    std_logic_vector(4 downto 0);
         --
         ICT_LPFS5_F_TBB_1_I       : in    std_logic_vector(4 downto 0);
         ICT_LPFS5_PT_TBB_1_I      : in    std_logic_vector(4 downto 0);
         ICT_LPF_H_PT_TBB_1_I      : in    std_logic_vector(4 downto 0);
         --
         STATPULSE_TBB_1_I         : in    std_logic;
         LOOPB_TBB_1_I             : in    std_logic_vector(2 downto 0);
         PD_LPFH_TBB_1_I           : in    std_logic;
         PD_LPFIAMP_TBB_1_I        : in    std_logic;
         PD_LPFLAD_TBB_1_I         : in    std_logic;
         PD_LPFS5_TBB_1_I          : in    std_logic;
         PD_TBB_1_I                : in    std_logic;

         -- RFE control lines

         RCOMP_TIA_RFE_1_I         : in    std_logic_vector(3 downto 0);
         RFB_TIA_RFE_1_I           : in    std_logic_vector(4 downto 0);
         --
         G_LNA_RFE_1_I             : in    std_logic_vector(3 downto 0);
         G_RXLOOPB_RFE_1_I         : in    std_logic_vector(3 downto 0);
         G_TIA_RFE_1_I             : in    std_logic_vector(1 downto 0);
         --
         CAP_RXMXO_RFE_1_I         : in    std_logic_vector(4 downto 0);
         CCOMP_TIA_RFE_1_I         : in    std_logic_vector(3 downto 0);
         CFB_TIA_RFE_1_I           : in    std_logic_vector(11 downto 0);
         CGSIN_LNA_RFE_1_I         : in    std_logic_vector(4 downto 0);
         --
         ICT_LNACMO_RFE_1_I        : in    std_logic_vector(4 downto 0);
         ICT_LNA_RFE_1_I           : in    std_logic_vector(4 downto 0);
         ICT_LODC_RFE_1_I          : in    std_logic_vector(4 downto 0);
         --
         ICT_LOOPB_RFE_1_I         : in    std_logic_vector(4 downto 0);
         ICT_TIAMAIN_RFE_1_I       : in    std_logic_vector(4 downto 0);
         ICT_TIAOUT_RFE_1_I        : in    std_logic_vector(4 downto 0);
         --
         DCOFFI_RFE_1_I            : in    std_logic_vector(6 downto 0);
         DCOFFQ_RFE_1_I            : in    std_logic_vector(6 downto 0);
         --
         EN_DCOFF_RXFE_RFE_1_I     : in    std_logic;
         EN_INSHSW_H_RFE_1_I       : in    std_logic;
         EN_INSHSW_LB1_RFE_1_I     : in    std_logic;
         EN_INSHSW_LB2_RFE_1_I     : in    std_logic;
         EN_INSHSW_L_RFE_1_I       : in    std_logic;
         EN_INSHSW_W_RFE_1_I       : in    std_logic;
         EN_NEXTRX_RFE_1_I         : in    std_logic;
         --
         PD_RLOOPB_1_RFE_1_I       : in    std_logic;
         PD_RLOOPB_2_RFE_1_I       : in    std_logic;
         PD_MXLOBUF_RFE_1_I        : in    std_logic;
         PD_QGEN_RFE_1_I           : in    std_logic;
         PD_RSSI_RFE_1_I           : in    std_logic;
         PD_TIA_RFE_1_I            : in    std_logic;

         -- RBB control lines
         RESRV_RBB_1_I             : in    std_logic_vector(6 downto 0);
         --
         INPUT_CTL_PGA_RBB_1_I     : in    std_logic_vector(2 downto 0);
         RCC_CTL_PGA_RBB_1_I       : in    std_logic_vector(4 downto 0);
         C_CTL_PGA_RBB_1_I         : in    std_logic_vector(7 downto 0);
         --
         OSW_PGA_RBB_1_I           : in    std_logic;
         ICT_PGA_OUT_RBB_1_I       : in    std_logic_vector(4 downto 0);
         ICT_PGA_IN_RBB_1_I        : in    std_logic_vector(4 downto 0);
         G_PGA_RBB_1_I             : in    std_logic_vector(4 downto 0);
         --
         ICT_LPF_IN_RBB_1_I        : in    std_logic_vector(4 downto 0);
         ICT_LPF_OUT_RBB_1_I       : in    std_logic_vector(4 downto 0);
         --
         RCC_CTL_LPFL_RBB_1_I      : in    std_logic_vector(2 downto 0);
         C_CTL_LPFL_RBB_1_I        : in    std_logic_vector(10 downto 0);
         --
         R_CTL_LPF_RBB_1_I         : in    std_logic_vector(4 downto 0);
         RCC_CTL_LPFH_RBB_1_I      : in    std_logic_vector(2 downto 0);
         C_CTL_LPFH_RBB_1_I        : in    std_logic_vector(7 downto 0);
         --
         EN_LB_LPFH_RBB_1_I        : in    std_logic;
         EN_LB_LPFL_RBB_1_I        : in    std_logic;
         PD_LPFH_RBB_1_I           : in    std_logic;
         PD_LPFL_RBB_1_I           : in    std_logic;
         PD_PGA_RBB_1_I            : in    std_logic;

         -- SX control lines
         RESRVE_SXR_I              : in    std_logic_vector(4 downto 0);

         --
         VCO_CMPHO_SXR_O           : out   std_logic;
         VCO_CMPLO_SXR_O           : out   std_logic;
         COARSEPLL_COMPO_SXR_O     : out   std_logic;
         COARSE_STEPDONE_SXR_O     : out   std_logic;
         SDM_TSTO_SXR_O            : out   std_logic_vector(13 downto 0);

         --
         CP2_PLL_SXR_I             : in    std_logic_vector(3 downto 0);
         CP3_PLL_SXR_I             : in    std_logic_vector(3 downto 0);
         CZ_SXR_I                  : in    std_logic_vector(3 downto 0);
         --
         REVPH_PFD_SXR_I           : in    std_logic;
         IOFFSET_CP_SXR_I          : in    std_logic_vector(5 downto 0);
         IPULSE_CP_SXR_I           : in    std_logic_vector(5 downto 0);
         --
         RSEL_LDO_VCO_SXR_I        : in    std_logic_vector(4 downto 0);
         CSW_VCO_SXR_I             : in    std_logic_vector(7 downto 0);
         SEL_VCO_SXR_I             : in    std_logic_vector(1 downto 0);
         COARSE_START_SXR_I        : in    std_logic;
         --
         VDIV_VCO_SXR_I            : in    std_logic_vector(7 downto 0);
         ICT_VCO_SXR_I             : in    std_logic_vector(7 downto 0);
         --
         PW_DIV2_LOCH_SXR_I        : in    std_logic_vector(2 downto 0);
         PW_DIV4_LOCH_SXR_I        : in    std_logic_vector(2 downto 0);
         DIV_LOCH_SXR_I            : in    std_logic_vector(2 downto 0);
         TST_SX_SXR_I              : in    std_logic_vector(2 downto 0);
         SEL_SDMCLK_SXR_I          : in    std_logic;
         SX_DITHER_EN_SXR_I        : in    std_logic;
         REV_SDMCLK_SXR_I          : in    std_logic;
         --
         INT_SDM_SXR_I             : in    std_logic_vector(9 downto 0);
         FRAC_SDM_SXR_I            : in    std_logic_vector(19 downto 0);
         --
         RESET_N_SXR_I             : in    std_logic;
         SPDUP_VCO_SXR_I           : in    std_logic;
         BYPLDO_VCO_SXR_I          : in    std_logic;
         EN_COARSEPLL_SXR_I        : in    std_logic;
         CURLIM_VCO_SXR_I          : in    std_logic;
         EN_DIV2_DIVPROG_SXR_I     : in    std_logic;
         EN_INTONLY_SDM_SXR_I      : in    std_logic;
         EN_SDM_CLK_SXR_I          : in    std_logic;
         EN_SDM_TSTO_SXR_I         : in    std_logic;
         PD_CP_SXR_I               : in    std_logic;
         PD_FDIV_SXR_I             : in    std_logic;
         PD_SDM_SXR_I              : in    std_logic;
         PD_VCO_COMP_SXR_I         : in    std_logic;
         PD_VCO_SXR_I              : in    std_logic;

         --============================= FROM ATRX CONFIGURATION, CNANNEL 2 =============================--
         -- TRF control lines
         LOBIASN_TXM_TRF_2_I       : in    std_logic_vector(4 downto 0);
         LOBIASP_TXX_TRF_2_I       : in    std_logic_vector(4 downto 0);
         --
         GCAS_GNDREF_TXPAD_TRF_2_I : in    std_logic;
         ICT_LIN_TXPAD_TRF_2_I     : in    std_logic_vector(4 downto 0);
         ICT_MAIN_TXPAD_TRF_2_I    : in    std_logic_vector(4 downto 0);
         VGCAS_TXPAD_TRF_2_I       : in    std_logic_vector(4 downto 0);
         --
         SEL_BAND1_TRF_2_I         : in    std_logic;
         SEL_BAND2_TRF_2_I         : in    std_logic;
         F_TXPAD_TRF_2_I           : in    std_logic_vector(2 downto 0);
         L_LOOPB_TXPAD_TRF_2_I     : in    std_logic_vector(1 downto 0);
         LOSS_LIN_TXPAD_TRF_2_I    : in    std_logic_vector(4 downto 0);
         LOSS_MAIN_TXPAD_TRF_2_I   : in    std_logic_vector(4 downto 0);
         EN_LOOPB_TXPAD_TRF_2_I    : in    std_logic;
         --
         EN_LOWBWLOMX_TMX_TRF_2_I  : in    std_logic;
         EN_NEXTTX_TRF_2_I         : in    std_logic;
         EN_AMPHF_PDET_TRF_2_I     : in    std_logic_vector(1 downto 0);
         LOADR_PDET_TRF_2_I        : in    std_logic_vector(1 downto 0);

         PD_PDET_TRF_2_I           : in    std_logic;
         PD_TLOBUF_TRF_2_I         : in    std_logic;
         PD_TXPAD_TRF_2_I          : in    std_logic;

         -- TBB control lines
         RESRV_TBB_2_I             : in    std_logic_vector(5 downto 0);
         --
         TSTIN_TBB_2_I             : in    std_logic_vector(1 downto 0);
         BYPLADDER_TBB_2_I         : in    std_logic;
         CCAL_LPFLAD_TBB_2_I       : in    std_logic_vector(4 downto 0);
         RCAL_LPFS5_TBB_2_I        : in    std_logic_vector(7 downto 0);
         --
         RCAL_LPFH_TBB_2_I         : in    std_logic_vector(7 downto 0);
         RCAL_LPFLAD_TBB_2_I       : in    std_logic_vector(7 downto 0);
         --
         CG_IAMP_TBB_2_I           : in    std_logic_vector(5 downto 0);
         ICT_IAMP_FRP_TBB_2_I      : in    std_logic_vector(4 downto 0);
         ICT_IAMP_GG_FRP_TBB_2_I   : in    std_logic_vector(4 downto 0);
         --
         ICT_LPFH_F_TBB_2_I        : in    std_logic_vector(4 downto 0);
         ICT_LPFLAD_F_TBB_2_I      : in    std_logic_vector(4 downto 0);
         ICT_LPFLAD_PT_TBB_2_I     : in    std_logic_vector(4 downto 0);
         --
         ICT_LPFS5_F_TBB_2_I       : in    std_logic_vector(4 downto 0);
         ICT_LPFS5_PT_TBB_2_I      : in    std_logic_vector(4 downto 0);
         ICT_LPF_H_PT_TBB_2_I      : in    std_logic_vector(4 downto 0);
         --
         STATPULSE_TBB_2_I         : in    std_logic;
         LOOPB_TBB_2_I             : in    std_logic_vector(2 downto 0);
         PD_LPFH_TBB_2_I           : in    std_logic;
         PD_LPFIAMP_TBB_2_I        : in    std_logic;
         PD_LPFLAD_TBB_2_I         : in    std_logic;
         PD_LPFS5_TBB_2_I          : in    std_logic;
         PD_TBB_2_I                : in    std_logic;

         -- RFE control lines
         RCOMP_TIA_RFE_2_I         : in    std_logic_vector(3 downto 0);
         RFB_TIA_RFE_2_I           : in    std_logic_vector(4 downto 0);
         --
         G_LNA_RFE_2_I             : in    std_logic_vector(3 downto 0);
         G_RXLOOPB_RFE_2_I         : in    std_logic_vector(3 downto 0);
         G_TIA_RFE_2_I             : in    std_logic_vector(1 downto 0);
         --
         CAP_RXMXO_RFE_2_I         : in    std_logic_vector(4 downto 0);
         CCOMP_TIA_RFE_2_I         : in    std_logic_vector(3 downto 0);
         CFB_TIA_RFE_2_I           : in    std_logic_vector(11 downto 0);
         CGSIN_LNA_RFE_2_I         : in    std_logic_vector(4 downto 0);
         --
         ICT_LNACMO_RFE_2_I        : in    std_logic_vector(4 downto 0);
         ICT_LNA_RFE_2_I           : in    std_logic_vector(4 downto 0);
         ICT_LODC_RFE_2_I          : in    std_logic_vector(4 downto 0);
         --
         ICT_LOOPB_RFE_2_I         : in    std_logic_vector(4 downto 0);
         ICT_TIAMAIN_RFE_2_I       : in    std_logic_vector(4 downto 0);
         ICT_TIAOUT_RFE_2_I        : in    std_logic_vector(4 downto 0);
         --
         DCOFFI_RFE_2_I            : in    std_logic_vector(6 downto 0);
         DCOFFQ_RFE_2_I            : in    std_logic_vector(6 downto 0);
         --
         EN_DCOFF_RXFE_RFE_2_I     : in    std_logic;
         EN_INSHSW_H_RFE_2_I       : in    std_logic;
         EN_INSHSW_LB1_RFE_2_I     : in    std_logic;
         EN_INSHSW_LB2_RFE_2_I     : in    std_logic;
         EN_INSHSW_L_RFE_2_I       : in    std_logic;
         EN_INSHSW_W_RFE_2_I       : in    std_logic;
         EN_NEXTRX_RFE_2_I         : in    std_logic;
         --
         PD_RLOOPB_1_RFE_2_I       : in    std_logic;
         PD_RLOOPB_2_RFE_2_I       : in    std_logic;
         PD_MXLOBUF_RFE_2_I        : in    std_logic;
         PD_QGEN_RFE_2_I           : in    std_logic;
         PD_RSSI_RFE_2_I           : in    std_logic;
         PD_TIA_RFE_2_I            : in    std_logic;

         -- RBB control lines
         RESRV_RBB_2_I             : in    std_logic_vector(6 downto 0);
         --
         INPUT_CTL_PGA_RBB_2_I     : in    std_logic_vector(2 downto 0);
         RCC_CTL_PGA_RBB_2_I       : in    std_logic_vector(4 downto 0);
         C_CTL_PGA_RBB_2_I         : in    std_logic_vector(7 downto 0);
         --
         OSW_PGA_RBB_2_I           : in    std_logic;
         ICT_PGA_OUT_RBB_2_I       : in    std_logic_vector(4 downto 0);
         ICT_PGA_IN_RBB_2_I        : in    std_logic_vector(4 downto 0);
         G_PGA_RBB_2_I             : in    std_logic_vector(4 downto 0);
         --
         ICT_LPF_IN_RBB_2_I        : in    std_logic_vector(4 downto 0);
         ICT_LPF_OUT_RBB_2_I       : in    std_logic_vector(4 downto 0);
         --
         RCC_CTL_LPFL_RBB_2_I      : in    std_logic_vector(2 downto 0);
         C_CTL_LPFL_RBB_2_I        : in    std_logic_vector(10 downto 0);
         --
         R_CTL_LPF_RBB_2_I         : in    std_logic_vector(4 downto 0);
         RCC_CTL_LPFH_RBB_2_I      : in    std_logic_vector(2 downto 0);
         C_CTL_LPFH_RBB_2_I        : in    std_logic_vector(7 downto 0);
         --
         EN_LB_LPFH_RBB_2_I        : in    std_logic;
         EN_LB_LPFL_RBB_2_I        : in    std_logic;
         PD_LPFH_RBB_2_I           : in    std_logic;
         PD_LPFL_RBB_2_I           : in    std_logic;
         PD_PGA_RBB_2_I            : in    std_logic;

         -- SX control lines
         RESRV_SXT_I               : in    std_logic;
         VCO_CMPHO_SXT_O           : out   std_logic;
         VCO_CMPLO_SXT_O           : out   std_logic;
         COARSEPLL_COMPO_SXT_O     : out   std_logic;
         COARSE_STEPDONE_SXT_O     : out   std_logic;
         -- SDM_TSTO_SXT_o:  out std_logic_vector(13 downto 0);
         --
         CP2_PLL_SXT_I             : in    std_logic_vector(3 downto 0);
         CP3_PLL_SXT_I             : in    std_logic_vector(3 downto 0);
         CZ_SXT_I                  : in    std_logic_vector(3 downto 0);
         --
         REVPH_PFD_SXT_I           : in    std_logic;
         IOFFSET_CP_SXT_I          : in    std_logic_vector(5 downto 0);
         IPULSE_CP_SXT_I           : in    std_logic_vector(5 downto 0);
         --
         RSEL_LDO_VCO_SXT_I        : in    std_logic_vector(4 downto 0);
         CSW_VCO_SXT_I             : in    std_logic_vector(7 downto 0);
         SEL_VCO_SXT_I             : in    std_logic_vector(1 downto 0);
         COARSE_START_SXT_I        : in    std_logic;
         --
         VDIV_VCO_SXT_I            : in    std_logic_vector(7 downto 0);
         ICT_VCO_SXT_I             : in    std_logic_vector(7 downto 0);
         --
         PW_DIV2_LOCH_SXT_I        : in    std_logic_vector(2 downto 0);
         PW_DIV4_LOCH_SXT_I        : in    std_logic_vector(2 downto 0);
         DIV_LOCH_SXT_I            : in    std_logic_vector(2 downto 0);
         TST_SX_SXT_I              : in    std_logic_vector(2 downto 0);
         SEL_SDMCLK_SXT_I          : in    std_logic;
         SX_DITHER_EN_SXT_I        : in    std_logic;
         REV_SDMCLK_SXT_I          : in    std_logic;
         --
         INT_SDM_SXT_I             : in    std_logic_vector(9 downto 0);
         FRAC_SDM_SXT_I            : in    std_logic_vector(19 downto 0);
         --
         RESET_N_SXT_I             : in    std_logic;
         SPDUP_VCO_SXT_I           : in    std_logic;
         BYPLDO_VCO_SXT_I          : in    std_logic;
         EN_COARSEPLL_SXT_I        : in    std_logic;
         CURLIM_VCO_SXT_I          : in    std_logic;
         EN_DIV2_DIVPROG_SXT_I     : in    std_logic;
         EN_INTONLY_SDM_SXT_I      : in    std_logic;
         EN_SDM_CLK_SXT_I          : in    std_logic;
         EN_SDM_TSTO_SXT_I         : in    std_logic;
         PD_LOCH_T2RBUF_I          : in    std_logic;
         PD_CP_SXT_I               : in    std_logic;
         PD_FDIV_SXT_I             : in    std_logic;
         PD_SDM_SXT_I              : in    std_logic;
         PD_VCO_COMP_SXT_I         : in    std_logic;
         PD_VCO_SXT_I              : in    std_logic;

         -- aditional, instead resrv
         PD_FBDIV_SXR_I            : in    std_logic;
         PD_FBDIV_SXT_I            : in    std_logic;

         CDC_I_RFE_1_I             : in    std_logic_vector(3 downto 0);
         CDC_Q_RFE_1_I             : in    std_logic_vector(3 downto 0);
         CDC_I_RFE_2_I             : in    std_logic_vector(3 downto 0);
         CDC_Q_RFE_2_I             : in    std_logic_vector(3 downto 0);

         CDC_I_TRF_1_I             : in    std_logic_vector(3 downto 0);
         CDC_Q_TRF_1_I             : in    std_logic_vector(3 downto 0);

         CDC_I_TRF_2_I             : in    std_logic_vector(3 downto 0);
         CDC_Q_TRF_2_I             : in    std_logic_vector(3 downto 0);

         ------------------------------------------
         -- connects to other modulles

         -- AFE control lines
         MUX_AFE_1                 : out   std_logic_vector(1 downto 0);
         MUX_AFE_2                 : out   std_logic_vector(1 downto 0);
         PD_AFE                    : out   std_logic;

         -- BIAS control lines
         RESRV_BIAS                : out   std_logic_vector(10 downto 0);
         MUX_BIAS_OUT              : out   std_logic_vector(1 downto 0);
         RP_CALIB_BIAS             : out   std_logic_vector(4 downto 0);
         PD_FRP_BIAS               : out   std_logic;
         PD_F_BIAS                 : out   std_logic;
         PD_PTRP_BIAS              : out   std_logic;
         PD_PT_BIAS                : out   std_logic;
         PD_BIAS_MASTER            : out   std_logic;

         -- XBUF control lines
         SLFB_XBUF_TX              : out   std_logic;
         BYP_XBUF_TX               : out   std_logic;
         EN_OUT2_XBUF_TX           : out   std_logic;
         PD_XBUF_TX                : out   std_logic;

         -- CLKGEN control lines

         -- LDO control lines
         RDIV_CPGN                 : out   std_logic_vector(7 downto 0);
         RDIV_CPSXT                : out   std_logic_vector(7 downto 0);
         RDIV_DIG                  : out   std_logic_vector(7 downto 0);
         RDIV_DIGGN                : out   std_logic_vector(7 downto 0);
         RDIV_DIGSXT               : out   std_logic_vector(7 downto 0);
         RDIV_DIVGN                : out   std_logic_vector(7 downto 0);
         RDIV_DIVSXT               : out   std_logic_vector(7 downto 0);
         RDIV_TBB                  : out   std_logic_vector(7 downto 0);
         RDIV_TLOB                 : out   std_logic_vector(7 downto 0);
         RDIV_TPAD                 : out   std_logic_vector(7 downto 0);
         RDIV_TXBUF                : out   std_logic_vector(7 downto 0);
         RDIV_VCOGN                : out   std_logic_vector(7 downto 0);
         RDIV_VCOSXT               : out   std_logic_vector(7 downto 0);
         SPDUP_LDO_CPGN            : out   std_logic;
         SPDUP_LDO_CPSXT           : out   std_logic;
         SPDUP_LDO_DIG             : out   std_logic;
         SPDUP_LDO_DIGGN           : out   std_logic;
         SPDUP_LDO_DIGSXT          : out   std_logic;
         SPDUP_LDO_DIVGN           : out   std_logic;
         SPDUP_LDO_DIVSXT          : out   std_logic;
         SPDUP_LDO_TBB             : out   std_logic;
         SPDUP_LDO_TLOB            : out   std_logic;
         SPDUP_LDO_TPAD            : out   std_logic;
         SPDUP_LDO_TXBUF           : out   std_logic;
         SPDUP_LDO_VCOGN           : out   std_logic;
         SPDUP_LDO_VCOSXT          : out   std_logic;
         BYP_LDO_CPGN              : out   std_logic;
         BYP_LDO_CPSXT             : out   std_logic;
         BYP_LDO_DIG               : out   std_logic;
         BYP_LDO_DIGGN             : out   std_logic;
         BYP_LDO_DIGSXT            : out   std_logic;
         BYP_LDO_DIVGN             : out   std_logic;
         BYP_LDO_DIVSXT            : out   std_logic;
         BYP_LDO_TBB               : out   std_logic;
         BYP_LDO_TLOB              : out   std_logic;
         BYP_LDO_TPAD              : out   std_logic;
         BYP_LDO_TXBUF             : out   std_logic;
         BYP_LDO_VCOGN             : out   std_logic;
         BYP_LDO_VCOSXT            : out   std_logic;
         EN_LOADIMP_LDO_CPGN       : out   std_logic;
         EN_LOADIMP_LDO_CPSXT      : out   std_logic;
         EN_LOADIMP_LDO_DIG        : out   std_logic;
         EN_LOADIMP_LDO_DIGGN      : out   std_logic;
         EN_LOADIMP_LDO_DIGSXT     : out   std_logic;
         EN_LOADIMP_LDO_DIVGN      : out   std_logic;
         EN_LOADIMP_LDO_DIVSXT     : out   std_logic;
         EN_LOADIMP_LDO_TBB        : out   std_logic;
         EN_LOADIMP_LDO_TLOB       : out   std_logic;
         EN_LOADIMP_LDO_TPAD       : out   std_logic;
         EN_LOADIMP_LDO_TXBUF      : out   std_logic;
         EN_LOADIMP_LDO_VCOGN      : out   std_logic;
         EN_LOADIMP_LDO_VCOSXT     : out   std_logic;
         EN_LDO_CPGN               : out   std_logic;
         EN_LDO_TLOB               : out   std_logic;
         EN_LDO_TPAD               : out   std_logic;
         EN_LDO_TXBUF              : out   std_logic;
         EN_LDO_VCOGN              : out   std_logic;
         EN_LDO_VCOSXT             : out   std_logic;
         EN_LDO_CPSXT              : out   std_logic;
         EN_LDO_DIG                : out   std_logic;
         EN_LDO_DIGGN              : out   std_logic;
         EN_LDO_DIGSXT             : out   std_logic;
         EN_LDO_DIVGN              : out   std_logic;
         EN_LDO_DIVSXT             : out   std_logic;
         EN_LDO_TBB                : out   std_logic;

         --============================= FROM ATRX CONFIGURATION, CNANNEL 1 =============================--
         -- TRF control lines
         LOBIASN_TXM_TRF_1         : out   std_logic_vector(4 downto 0);
         LOBIASP_TXX_TRF_1         : out   std_logic_vector(4 downto 0);
         --
         GCAS_GNDREF_TXPAD_TRF_1   : out   std_logic;
         ICT_LIN_TXPAD_TRF_1       : out   std_logic_vector(4 downto 0);
         ICT_MAIN_TXPAD_TRF_1      : out   std_logic_vector(4 downto 0);
         VGCAS_TXPAD_TRF_1         : out   std_logic_vector(4 downto 0);
         --
         SEL_BAND1_TRF_1           : out   std_logic;
         SEL_BAND2_TRF_1           : out   std_logic;
         F_TXPAD_TRF_1             : out   std_logic_vector(2 downto 0);
         L_LOOPB_TXPAD_TRF_1       : out   std_logic_vector(1 downto 0);
         LOSS_LIN_TXPAD_TRF_1      : out   std_logic_vector(4 downto 0);
         LOSS_MAIN_TXPAD_TRF_1     : out   std_logic_vector(4 downto 0);
         EN_LOOPB_TXPAD_TRF_1      : out   std_logic;
         --
         EN_LOWBWLOMX_TMX_TRF_1    : out   std_logic;
         EN_NEXTTX_TRF_1           : out   std_logic;
         EN_AMPHF_PDET_TRF_1       : out   std_logic_vector(1 downto 0);
         LOADR_PDET_TRF_1          : out   std_logic_vector(1 downto 0);

         PD_PDET_TRF_1             : out   std_logic;
         PD_TLOBUF_TRF_1           : out   std_logic;
         PD_TXPAD_TRF_1            : out   std_logic;

         -- TBB control lines
         RESRV_TBB_1               : out   std_logic_vector(5 downto 0);
         --
         TSTIN_TBB_1               : out   std_logic_vector(1 downto 0);
         BYPLADDER_TBB_1           : out   std_logic;
         CCAL_LPFLAD_TBB_1         : out   std_logic_vector(4 downto 0);
         RCAL_LPFS5_TBB_1          : out   std_logic_vector(7 downto 0);
         --
         RCAL_LPFH_TBB_1           : out   std_logic_vector(7 downto 0);
         RCAL_LPFLAD_TBB_1         : out   std_logic_vector(7 downto 0);
         --
         CG_IAMP_TBB_1             : out   std_logic_vector(5 downto 0);
         ICT_IAMP_FRP_TBB_1        : out   std_logic_vector(4 downto 0);
         ICT_IAMP_GG_FRP_TBB_1     : out   std_logic_vector(4 downto 0);
         --
         ICT_LPFH_F_TBB_1          : out   std_logic_vector(4 downto 0);
         ICT_LPFLAD_F_TBB_1        : out   std_logic_vector(4 downto 0);
         ICT_LPFLAD_PT_TBB_1       : out   std_logic_vector(4 downto 0);
         --
         ICT_LPFS5_F_TBB_1         : out   std_logic_vector(4 downto 0);
         ICT_LPFS5_PT_TBB_1        : out   std_logic_vector(4 downto 0);
         ICT_LPF_H_PT_TBB_1        : out   std_logic_vector(4 downto 0);
         --
         STATPULSE_TBB_1           : out   std_logic;
         LOOPB_TBB_1               : out   std_logic_vector(2 downto 0);
         PD_LPFH_TBB_1             : out   std_logic;
         PD_LPFIAMP_TBB_1          : out   std_logic;
         PD_LPFLAD_TBB_1           : out   std_logic;
         PD_LPFS5_TBB_1            : out   std_logic;
         PD_TBB_1                  : out   std_logic;

         -- RFE control lines

         RCOMP_TIA_RFE_1           : out   std_logic_vector(3 downto 0);
         RFB_TIA_RFE_1             : out   std_logic_vector(4 downto 0);
         --
         G_LNA_RFE_1               : out   std_logic_vector(3 downto 0);
         G_RXLOOPB_RFE_1           : out   std_logic_vector(3 downto 0);
         G_TIA_RFE_1               : out   std_logic_vector(1 downto 0);
         --
         CAP_RXMXO_RFE_1           : out   std_logic_vector(4 downto 0);
         CCOMP_TIA_RFE_1           : out   std_logic_vector(3 downto 0);
         CFB_TIA_RFE_1             : out   std_logic_vector(11 downto 0);
         CGSIN_LNA_RFE_1           : out   std_logic_vector(4 downto 0);
         --
         ICT_LNACMO_RFE_1          : out   std_logic_vector(4 downto 0);
         ICT_LNA_RFE_1             : out   std_logic_vector(4 downto 0);
         ICT_LODC_RFE_1            : out   std_logic_vector(4 downto 0);
         --
         ICT_LOOPB_RFE_1           : out   std_logic_vector(4 downto 0);
         ICT_TIAMAIN_RFE_1         : out   std_logic_vector(4 downto 0);
         ICT_TIAOUT_RFE_1          : out   std_logic_vector(4 downto 0);
         --
         DCOFFI_RFE_1              : out   std_logic_vector(6 downto 0);
         DCOFFQ_RFE_1              : out   std_logic_vector(6 downto 0);
         --
         EN_DCOFF_RXFE_RFE_1       : out   std_logic;
         EN_INSHSW_H_RFE_1         : out   std_logic;
         EN_INSHSW_LB1_RFE_1       : out   std_logic;
         EN_INSHSW_LB2_RFE_1       : out   std_logic;
         EN_INSHSW_L_RFE_1         : out   std_logic;
         EN_INSHSW_W_RFE_1         : out   std_logic;
         EN_NEXTRX_RFE_1           : out   std_logic;
         --
         PD_RLOOPB_1_RFE_1         : out   std_logic;
         PD_RLOOPB_2_RFE_1         : out   std_logic;
         PD_MXLOBUF_RFE_1          : out   std_logic;
         PD_QGEN_RFE_1             : out   std_logic;
         PD_RSSI_RFE_1             : out   std_logic;
         PD_TIA_RFE_1              : out   std_logic;

         -- RBB control lines
         RESRV_RBB_1               : out   std_logic_vector(6 downto 0);
         --
         INPUT_CTL_PGA_RBB_1       : out   std_logic_vector(2 downto 0);
         RCC_CTL_PGA_RBB_1         : out   std_logic_vector(4 downto 0);
         C_CTL_PGA_RBB_1           : out   std_logic_vector(7 downto 0);
         --
         OSW_PGA_RBB_1             : out   std_logic;
         ICT_PGA_OUT_RBB_1         : out   std_logic_vector(4 downto 0);
         ICT_PGA_IN_RBB_1          : out   std_logic_vector(4 downto 0);
         G_PGA_RBB_1               : out   std_logic_vector(4 downto 0);
         --
         ICT_LPF_IN_RBB_1          : out   std_logic_vector(4 downto 0);
         ICT_LPF_OUT_RBB_1         : out   std_logic_vector(4 downto 0);
         --
         RCC_CTL_LPFL_RBB_1        : out   std_logic_vector(2 downto 0);
         C_CTL_LPFL_RBB_1          : out   std_logic_vector(10 downto 0);
         --
         R_CTL_LPF_RBB_1           : out   std_logic_vector(4 downto 0);
         RCC_CTL_LPFH_RBB_1        : out   std_logic_vector(2 downto 0);
         C_CTL_LPFH_RBB_1          : out   std_logic_vector(7 downto 0);
         --
         EN_LB_LPFH_RBB_1          : out   std_logic;
         EN_LB_LPFL_RBB_1          : out   std_logic;
         PD_LPFH_RBB_1             : out   std_logic;
         PD_LPFL_RBB_1             : out   std_logic;
         PD_PGA_RBB_1              : out   std_logic;

         -- SX control lines
         RESRVE_SXR                : out   std_logic_vector(4 downto 0);

         --
         VCO_CMPHO_SXR             : in    std_logic;
         VCO_CMPLO_SXR             : in    std_logic;
         COARSEPLL_COMPO_SXR       : in    std_logic;
         COARSE_STEPDONE_SXR       : in    std_logic;
         SDM_TSTO_SXR              : in    std_logic_vector(13 downto 0);

         --
         CP2_PLL_SXR               : out   std_logic_vector(3 downto 0);
         CP3_PLL_SXR               : out   std_logic_vector(3 downto 0);
         CZ_SXR                    : out   std_logic_vector(3 downto 0);
         --
         REVPH_PFD_SXR             : out   std_logic;
         IOFFSET_CP_SXR            : out   std_logic_vector(5 downto 0);
         IPULSE_CP_SXR             : out   std_logic_vector(5 downto 0);
         --
         RSEL_LDO_VCO_SXR          : out   std_logic_vector(4 downto 0);
         CSW_VCO_SXR               : out   std_logic_vector(7 downto 0);
         SEL_VCO_SXR               : out   std_logic_vector(1 downto 0);
         COARSE_START_SXR          : out   std_logic;
         --
         VDIV_VCO_SXR              : out   std_logic_vector(7 downto 0);
         ICT_VCO_SXR               : out   std_logic_vector(7 downto 0);
         --
         PW_DIV2_LOCH_SXR          : out   std_logic_vector(2 downto 0);
         PW_DIV4_LOCH_SXR          : out   std_logic_vector(2 downto 0);
         DIV_LOCH_SXR              : out   std_logic_vector(2 downto 0);
         TST_SX_SXR                : out   std_logic_vector(2 downto 0);
         SEL_SDMCLK_SXR            : out   std_logic;
         SX_DITHER_EN_SXR          : out   std_logic;
         REV_SDMCLK_SXR            : out   std_logic;
         --
         INT_SDM_SXR               : out   std_logic_vector(9 downto 0);
         FRAC_SDM_SXR              : out   std_logic_vector(19 downto 0);
         --
         RESET_N_SXR               : out   std_logic;
         SPDUP_VCO_SXR             : out   std_logic;
         BYPLDO_VCO_SXR            : out   std_logic;
         EN_COARSEPLL_SXR          : out   std_logic;
         CURLIM_VCO_SXR            : out   std_logic;
         EN_DIV2_DIVPROG_SXR       : out   std_logic;
         EN_INTONLY_SDM_SXR        : out   std_logic;
         EN_SDM_CLK_SXR            : out   std_logic;
         EN_SDM_TSTO_SXR           : out   std_logic;
         PD_CP_SXR                 : out   std_logic;
         PD_FDIV_SXR               : out   std_logic;
         PD_SDM_SXR                : out   std_logic;
         PD_VCO_COMP_SXR           : out   std_logic;
         PD_VCO_SXR                : out   std_logic;

         --============================= FROM ATRX CONFIGURATION, CNANNEL 2 =============================--
         -- TRF control lines
         LOBIASN_TXM_TRF_2         : out   std_logic_vector(4 downto 0);
         LOBIASP_TXX_TRF_2         : out   std_logic_vector(4 downto 0);
         --
         GCAS_GNDREF_TXPAD_TRF_2   : out   std_logic;
         ICT_LIN_TXPAD_TRF_2       : out   std_logic_vector(4 downto 0);
         ICT_MAIN_TXPAD_TRF_2      : out   std_logic_vector(4 downto 0);
         VGCAS_TXPAD_TRF_2         : out   std_logic_vector(4 downto 0);
         --
         SEL_BAND1_TRF_2           : out   std_logic;
         SEL_BAND2_TRF_2           : out   std_logic;
         F_TXPAD_TRF_2             : out   std_logic_vector(2 downto 0);
         L_LOOPB_TXPAD_TRF_2       : out   std_logic_vector(1 downto 0);
         LOSS_LIN_TXPAD_TRF_2      : out   std_logic_vector(4 downto 0);
         LOSS_MAIN_TXPAD_TRF_2     : out   std_logic_vector(4 downto 0);
         EN_LOOPB_TXPAD_TRF_2      : out   std_logic;
         --
         EN_LOWBWLOMX_TMX_TRF_2    : out   std_logic;
         EN_NEXTTX_TRF_2           : out   std_logic;
         EN_AMPHF_PDET_TRF_2       : out   std_logic_vector(1 downto 0);
         LOADR_PDET_TRF_2          : out   std_logic_vector(1 downto 0);

         PD_PDET_TRF_2             : out   std_logic;
         PD_TLOBUF_TRF_2           : out   std_logic;
         PD_TXPAD_TRF_2            : out   std_logic;

         -- TBB control lines
         RESRV_TBB_2               : out   std_logic_vector(5 downto 0);
         --
         TSTIN_TBB_2               : out   std_logic_vector(1 downto 0);
         BYPLADDER_TBB_2           : out   std_logic;
         CCAL_LPFLAD_TBB_2         : out   std_logic_vector(4 downto 0);
         RCAL_LPFS5_TBB_2          : out   std_logic_vector(7 downto 0);
         --
         RCAL_LPFH_TBB_2           : out   std_logic_vector(7 downto 0);
         RCAL_LPFLAD_TBB_2         : out   std_logic_vector(7 downto 0);
         --
         CG_IAMP_TBB_2             : out   std_logic_vector(5 downto 0);
         ICT_IAMP_FRP_TBB_2        : out   std_logic_vector(4 downto 0);
         ICT_IAMP_GG_FRP_TBB_2     : out   std_logic_vector(4 downto 0);
         --
         ICT_LPFH_F_TBB_2          : out   std_logic_vector(4 downto 0);
         ICT_LPFLAD_F_TBB_2        : out   std_logic_vector(4 downto 0);
         ICT_LPFLAD_PT_TBB_2       : out   std_logic_vector(4 downto 0);
         --
         ICT_LPFS5_F_TBB_2         : out   std_logic_vector(4 downto 0);
         ICT_LPFS5_PT_TBB_2        : out   std_logic_vector(4 downto 0);
         ICT_LPF_H_PT_TBB_2        : out   std_logic_vector(4 downto 0);
         --
         STATPULSE_TBB_2           : out   std_logic;
         LOOPB_TBB_2               : out   std_logic_vector(2 downto 0);
         PD_LPFH_TBB_2             : out   std_logic;
         PD_LPFIAMP_TBB_2          : out   std_logic;
         PD_LPFLAD_TBB_2           : out   std_logic;
         PD_LPFS5_TBB_2            : out   std_logic;
         PD_TBB_2                  : out   std_logic;

         -- RFE control lines
         RCOMP_TIA_RFE_2           : out   std_logic_vector(3 downto 0);
         RFB_TIA_RFE_2             : out   std_logic_vector(4 downto 0);
         --
         G_LNA_RFE_2               : out   std_logic_vector(3 downto 0);
         G_RXLOOPB_RFE_2           : out   std_logic_vector(3 downto 0);
         G_TIA_RFE_2               : out   std_logic_vector(1 downto 0);
         --
         CAP_RXMXO_RFE_2           : out   std_logic_vector(4 downto 0);
         CCOMP_TIA_RFE_2           : out   std_logic_vector(3 downto 0);
         CFB_TIA_RFE_2             : out   std_logic_vector(11 downto 0);
         CGSIN_LNA_RFE_2           : out   std_logic_vector(4 downto 0);
         --
         ICT_LNACMO_RFE_2          : out   std_logic_vector(4 downto 0);
         ICT_LNA_RFE_2             : out   std_logic_vector(4 downto 0);
         ICT_LODC_RFE_2            : out   std_logic_vector(4 downto 0);
         --
         ICT_LOOPB_RFE_2           : out   std_logic_vector(4 downto 0);
         ICT_TIAMAIN_RFE_2         : out   std_logic_vector(4 downto 0);
         ICT_TIAOUT_RFE_2          : out   std_logic_vector(4 downto 0);
         --
         DCOFFI_RFE_2              : out   std_logic_vector(6 downto 0);
         DCOFFQ_RFE_2              : out   std_logic_vector(6 downto 0);
         --
         EN_DCOFF_RXFE_RFE_2       : out   std_logic;
         EN_INSHSW_H_RFE_2         : out   std_logic;
         EN_INSHSW_LB1_RFE_2       : out   std_logic;
         EN_INSHSW_LB2_RFE_2       : out   std_logic;
         EN_INSHSW_L_RFE_2         : out   std_logic;
         EN_INSHSW_W_RFE_2         : out   std_logic;
         EN_NEXTRX_RFE_2           : out   std_logic;
         --
         PD_RLOOPB_1_RFE_2         : out   std_logic;
         PD_RLOOPB_2_RFE_2         : out   std_logic;
         PD_MXLOBUF_RFE_2          : out   std_logic;
         PD_QGEN_RFE_2             : out   std_logic;
         PD_RSSI_RFE_2             : out   std_logic;
         PD_TIA_RFE_2              : out   std_logic;

         -- RBB control lines
         RESRV_RBB_2               : out   std_logic_vector(6 downto 0);
         --
         INPUT_CTL_PGA_RBB_2       : out   std_logic_vector(2 downto 0);
         RCC_CTL_PGA_RBB_2         : out   std_logic_vector(4 downto 0);
         C_CTL_PGA_RBB_2           : out   std_logic_vector(7 downto 0);
         --
         OSW_PGA_RBB_2             : out   std_logic;
         ICT_PGA_OUT_RBB_2         : out   std_logic_vector(4 downto 0);
         ICT_PGA_IN_RBB_2          : out   std_logic_vector(4 downto 0);
         G_PGA_RBB_2               : out   std_logic_vector(4 downto 0);
         --
         ICT_LPF_IN_RBB_2          : out   std_logic_vector(4 downto 0);
         ICT_LPF_OUT_RBB_2         : out   std_logic_vector(4 downto 0);
         --
         RCC_CTL_LPFL_RBB_2        : out   std_logic_vector(2 downto 0);
         C_CTL_LPFL_RBB_2          : out   std_logic_vector(10 downto 0);
         --
         R_CTL_LPF_RBB_2           : out   std_logic_vector(4 downto 0);
         RCC_CTL_LPFH_RBB_2        : out   std_logic_vector(2 downto 0);
         C_CTL_LPFH_RBB_2          : out   std_logic_vector(7 downto 0);
         --
         EN_LB_LPFH_RBB_2          : out   std_logic;
         EN_LB_LPFL_RBB_2          : out   std_logic;
         PD_LPFH_RBB_2             : out   std_logic;
         PD_LPFL_RBB_2             : out   std_logic;
         PD_PGA_RBB_2              : out   std_logic;

         -- SX control lines
         RESRV_SXT                 : out   std_logic;
         VCO_CMPHO_SXT             : in    std_logic;
         VCO_CMPLO_SXT             : in    std_logic;
         COARSEPLL_COMPO_SXT       : in    std_logic;
         COARSE_STEPDONE_SXT       : in    std_logic;
         -- SDM_TSTO_SXT:  in std_logic_vector(13 downto 0);
         --
         CP2_PLL_SXT               : out   std_logic_vector(3 downto 0);
         CP3_PLL_SXT               : out   std_logic_vector(3 downto 0);
         CZ_SXT                    : out   std_logic_vector(3 downto 0);
         --
         REVPH_PFD_SXT             : out   std_logic;
         IOFFSET_CP_SXT            : out   std_logic_vector(5 downto 0);
         IPULSE_CP_SXT             : out   std_logic_vector(5 downto 0);
         --
         RSEL_LDO_VCO_SXT          : out   std_logic_vector(4 downto 0);
         CSW_VCO_SXT               : out   std_logic_vector(7 downto 0);
         SEL_VCO_SXT               : out   std_logic_vector(1 downto 0);
         COARSE_START_SXT          : out   std_logic;
         --
         VDIV_VCO_SXT              : out   std_logic_vector(7 downto 0);
         ICT_VCO_SXT               : out   std_logic_vector(7 downto 0);
         --
         PW_DIV2_LOCH_SXT          : out   std_logic_vector(2 downto 0);
         PW_DIV4_LOCH_SXT          : out   std_logic_vector(2 downto 0);
         DIV_LOCH_SXT              : out   std_logic_vector(2 downto 0);
         TST_SX_SXT                : out   std_logic_vector(2 downto 0);
         SEL_SDMCLK_SXT            : out   std_logic;
         SX_DITHER_EN_SXT          : out   std_logic;
         REV_SDMCLK_SXT            : out   std_logic;
         --
         INT_SDM_SXT               : out   std_logic_vector(9 downto 0);
         FRAC_SDM_SXT              : out   std_logic_vector(19 downto 0);
         --
         RESET_N_SXT               : out   std_logic;
         SPDUP_VCO_SXT             : out   std_logic;
         BYPLDO_VCO_SXT            : out   std_logic;
         EN_COARSEPLL_SXT          : out   std_logic;
         CURLIM_VCO_SXT            : out   std_logic;
         EN_DIV2_DIVPROG_SXT       : out   std_logic;
         EN_INTONLY_SDM_SXT        : out   std_logic;
         EN_SDM_CLK_SXT            : out   std_logic;
         EN_SDM_TSTO_SXT           : out   std_logic;
         PD_LOCH_T2RBUF            : out   std_logic;
         PD_CP_SXT                 : out   std_logic;
         PD_FDIV_SXT               : out   std_logic;
         PD_SDM_SXT                : out   std_logic;
         PD_VCO_COMP_SXT           : out   std_logic;
         PD_VCO_SXT                : out   std_logic;

         -- aditional, instead resrv
         PD_FBDIV_SXR              : out   std_logic;
         PD_FBDIV_SXT              : out   std_logic;

         CDC_I_RFE_1               : out   std_logic_vector(3 downto 0);
         CDC_Q_RFE_1               : out   std_logic_vector(3 downto 0);
         CDC_I_RFE_2               : out   std_logic_vector(3 downto 0);
         CDC_Q_RFE_2               : out   std_logic_vector(3 downto 0);

         CDC_I_TRF_1               : out   std_logic_vector(3 downto 0);
         CDC_Q_TRF_1               : out   std_logic_vector(3 downto 0);

         CDC_I_TRF_2               : out   std_logic_vector(3 downto 0);
         CDC_Q_TRF_2               : out   std_logic_vector(3 downto 0)
      );
   end component acbufl;

   -- ----------------------------------------------------------------------------
   component acbufr is
      port (
         ------------------------------------------
         -- connects to spi modulle

         BYP_LDO_AFE_I           : in    std_logic;
         BYP_LDO_CPSXR_I         : in    std_logic;
         BYP_LDO_DIGSXR_I        : in    std_logic;
         BYP_LDO_DIVSXR_I        : in    std_logic;
         BYP_LDO_LNA12_I         : in    std_logic;
         BYP_LDO_LNA14_I         : in    std_logic;
         BYP_LDO_MXRFE_I         : in    std_logic;
         BYP_LDO_RBB_I           : in    std_logic;
         BYP_LDO_RXBUF_I         : in    std_logic;
         BYP_LDO_TIA12_I         : in    std_logic;
         BYP_LDO_TIA14_I         : in    std_logic;
         BYP_LDO_VCOSXR_I        : in    std_logic;
         BYP_XBUF_RX_I           : in    std_logic;
         CLKH_OV_CLKL_CLKGN_I    : in    std_logic_vector(1 downto 0);
         COARSEPLL_COMPO_CGEN_O  : out   std_logic;
         COARSE_START_CGEN_I     : in    std_logic;
         COARSE_STEPDONE_CGEN_O  : out   std_logic;
         CP2_CLKGEN_I            : in    std_logic_vector(3 downto 0);
         CP3_CLKGEN_I            : in    std_logic_vector(3 downto 0);
         CZ_CLKGEN_I             : in    std_logic_vector(3 downto 0);
         CSW_VCO_CGEN_I          : in    std_logic_vector(7 downto 0);
         DIV_OUTCH_CLKGEN_I      : in    std_logic_vector(7 downto 0);
         EN_ADCCLKH_CLKGN_I      : in    std_logic;
         EN_COARSE_CKLGEN_I      : in    std_logic;
         EN_INTONLY_SDM_CGEN_I   : in    std_logic;
         EN_LDO_AFE_I            : in    std_logic;
         EN_LDO_CPSXR_I          : in    std_logic;
         EN_LDO_DIGSXR_I         : in    std_logic;
         EN_LDO_DIVSXR_I         : in    std_logic;
         EN_LDO_LNA12_I          : in    std_logic;
         EN_LDO_LNA14_I          : in    std_logic;
         EN_LDO_MXRFE_I          : in    std_logic;
         EN_LDO_RBB_I            : in    std_logic;
         EN_LDO_RXBUF_I          : in    std_logic;
         EN_LDO_TIA12_I          : in    std_logic;
         EN_LDO_TIA14_I          : in    std_logic;
         EN_LDO_VCOSXR_I         : in    std_logic;
         EN_LOADIMP_LDO_AFE_I    : in    std_logic;
         EN_LOADIMP_LDO_CPSXR_I  : in    std_logic;
         EN_LOADIMP_LDO_DIGSXR_I : in    std_logic;
         EN_LOADIMP_LDO_DIVSXR_I : in    std_logic;
         EN_LOADIMP_LDO_LNA12_I  : in    std_logic;
         EN_LOADIMP_LDO_LNA14_I  : in    std_logic;
         EN_LOADIMP_LDO_MXRFE_I  : in    std_logic;
         EN_LOADIMP_LDO_RBB_I    : in    std_logic;
         EN_LOADIMP_LDO_RXBUF_I  : in    std_logic;
         EN_LOADIMP_LDO_TIA12_I  : in    std_logic;
         EN_LOADIMP_LDO_TIA14_I  : in    std_logic;
         EN_LOADIMP_LDO_VCOSXR_I : in    std_logic;
         EN_SDM_CLK_CGEN_I       : in    std_logic;
         EN_SDM_TSTO_CGEN_I      : in    std_logic;
         EN_TBUFIN_XBUF_RX_I     : in    std_logic;
         FRAC_SDM_CGEN_I         : in    std_logic_vector(19 downto 0);
         ICT_VCO_CGEN_I          : in    std_logic_vector(4 downto 0);
         INT_SDM_CGEN_I          : in    std_logic_vector(9 downto 0);
         IOFFSET_CP_CGEN_I       : in    std_logic_vector(5 downto 0);
         IPULSE_CP_CGEN_I        : in    std_logic_vector(5 downto 0);
         ISEL_DAC_AFE_I          : in    std_logic_vector(2 downto 0);
         MODE_INTERLEAVE_AFE_I   : in    std_logic;
         PD_CP_CGEN_I            : in    std_logic;
         PD_FDIV_FB_CGEN_I       : in    std_logic;
         PD_FDIV_O_CGEN_I        : in    std_logic;
         PD_LNA_RFE_1_I          : in    std_logic;
         PD_LNA_RFE_2_I          : in    std_logic;
         PD_RX_AFE1_I            : in    std_logic;
         PD_RX_AFE2_I            : in    std_logic;
         PD_SDM_CGEN_I           : in    std_logic;
         PD_TX_AFE1_I            : in    std_logic;
         PD_TX_AFE2_I            : in    std_logic;
         PD_VCO_CGEN_I           : in    std_logic;
         PD_VCO_COMP_CGEN_I      : in    std_logic;
         PD_XBUF_RX_I            : in    std_logic;
         RDIV_AFE_I              : in    std_logic_vector(7 downto 0);
         RDIV_CPSXR_I            : in    std_logic_vector(7 downto 0);
         RDIV_DIGSXR_I           : in    std_logic_vector(7 downto 0);
         RDIV_DIVSXR_I           : in    std_logic_vector(7 downto 0);
         RDIV_LNA12_I            : in    std_logic_vector(7 downto 0);
         RDIV_LNA14_I            : in    std_logic_vector(7 downto 0);
         RDIV_MXRFE_I            : in    std_logic_vector(7 downto 0);
         RDIV_RBB_I              : in    std_logic_vector(7 downto 0);
         RDIV_RXBUF_I            : in    std_logic_vector(7 downto 0);
         RDIV_TIA12_I            : in    std_logic_vector(7 downto 0);
         RDIV_TIA14_I            : in    std_logic_vector(7 downto 0);
         RDIV_VCOSXR_I           : in    std_logic_vector(7 downto 0);
         RESET_N_CGEN_I          : in    std_logic;
         RESRV_CGN_I             : in    std_logic_vector(3 downto 1);
         REVPH_PFD_CGEN_I        : in    std_logic;
         REV_CLKADC_CGEN_I       : in    std_logic;
         REV_CLKDAC_CGEN_I       : in    std_logic;
         REV_SDMCLK_CGEN_I       : in    std_logic;
         SDM_TSTO_CGEN_O         : out   std_logic_vector(13 downto 0);
         SEL_PATH_RFE_1_I        : in    std_logic_vector(1 downto 0);
         SEL_PATH_RFE_2_I        : in    std_logic_vector(1 downto 0);
         SEL_SDMCLK_CGEN_I       : in    std_logic;
         SLFB_XBUF_RX_I          : in    std_logic;
         SPDUP_LDO_AFE_I         : in    std_logic;
         SPDUP_LDO_CPSXR_I       : in    std_logic;
         SPDUP_LDO_DIGSXR_I      : in    std_logic;
         SPDUP_LDO_DIVSXR_I      : in    std_logic;
         SPDUP_LDO_LNA12_I       : in    std_logic;
         SPDUP_LDO_LNA14_I       : in    std_logic;
         SPDUP_LDO_MXRFE_I       : in    std_logic;
         SPDUP_LDO_RBB_I         : in    std_logic;
         SPDUP_LDO_RXBUF_I       : in    std_logic;
         SPDUP_LDO_TIA12_I       : in    std_logic;
         SPDUP_LDO_TIA14_I       : in    std_logic;
         SPDUP_LDO_VCOSXR_I      : in    std_logic;
         SPDUP_VCO_CGEN_I        : in    std_logic;
         SX_DITHER_EN_CGEN_I     : in    std_logic;
         TST_CLKGEN_I            : in    std_logic_vector(2 downto 0);
         VCO_CMPHO_CGEN_O        : out   std_logic;
         VCO_CMPLO_CGEN_O        : out   std_logic;

         BYP_LDO_DIGIP1_I        : in    std_logic;
         PD_LDO_DIGIP1_I         : in    std_logic;
         EN_LOADIMP_LDO_DIGIP1_I : in    std_logic;
         RDIV_DIGIP1_I           : in    std_logic_vector(7 downto 0);
         SPDUP_LDO_DIGIP1_I      : in    std_logic;
         BYP_LDO_DIGIP2_I        : in    std_logic;
         PD_LDO_DIGIP2_I         : in    std_logic;
         EN_LOADIMP_LDO_DIGIP2_I : in    std_logic;
         RDIV_DIGIP2_I           : in    std_logic_vector(7 downto 0);
         SPDUP_LDO_DIGIP2_I      : in    std_logic;

         SDM_TSTO_SXT_O          : out   std_logic_vector(13 downto 0);
         BYP_LDO_SPIBUF_I        : in    std_logic;
         PD_LDO_SPIBUF_I         : in    std_logic;
         EN_LOADIMP_LDO_SPIBUF_I : in    std_logic;
         RDIV_SPIBUF_I           : in    std_logic_vector(7 downto 0);
         SPDUP_LDO_SPIBUF_I      : in    std_logic;

         CDSN_TXATSP_I           : in    std_logic;
         CDSN_TXBTSP_I           : in    std_logic;
         CDSN_RXATSP_I           : in    std_logic;
         CDSN_RXBTSP_I           : in    std_logic;
         CDSN_TXALML_I           : in    std_logic;
         CDSN_TXBLML_I           : in    std_logic;
         CDSN_RXALML_I           : in    std_logic;
         CDSN_RXBLML_I           : in    std_logic;
         CDSN_MCLK2_I            : in    std_logic;
         CDSN_MCLK1_I            : in    std_logic;
         CDS_TXATSP_I            : in    std_logic_vector(3 downto 0);
         CDS_TXBTSP_I            : in    std_logic_vector(3 downto 0);
         CDS_RXATSP_I            : in    std_logic_vector(3 downto 0);
         CDS_RXBTSP_I            : in    std_logic_vector(3 downto 0);
         CDS_TXALML_I            : in    std_logic_vector(3 downto 0);
         CDS_TXBLML_I            : in    std_logic_vector(3 downto 0);
         CDS_RXALML_I            : in    std_logic_vector(3 downto 0);
         CDS_RXBLML_I            : in    std_logic_vector(3 downto 0);
         CDS_MCLK2_I             : in    std_logic_vector(3 downto 0);
         CDS_MCLK1_I             : in    std_logic_vector(3 downto 0);

         SPARE0_I                : in    std_logic_vector(15 downto 0);
         SPARE1_I                : in    std_logic_vector(15 downto 0);
         SPARE2_I                : in    std_logic_vector(15 downto 0);
         SPARE3_I                : in    std_logic_vector(15 downto 0);

         ------------------------------------------
         -- connects to external modulles

         BYP_LDO_AFE             : out   std_logic;
         BYP_LDO_CPSXR           : out   std_logic;
         BYP_LDO_DIGSXR          : out   std_logic;
         BYP_LDO_DIVSXR          : out   std_logic;
         BYP_LDO_LNA12           : out   std_logic;
         BYP_LDO_LNA14           : out   std_logic;
         BYP_LDO_MXRFE           : out   std_logic;
         BYP_LDO_RBB             : out   std_logic;
         BYP_LDO_RXBUF           : out   std_logic;
         BYP_LDO_TIA12           : out   std_logic;
         BYP_LDO_TIA14           : out   std_logic;
         BYP_LDO_VCOSXR          : out   std_logic;
         BYP_XBUF_RX             : out   std_logic;
         CLKH_OV_CLKL_CLKGN      : out   std_logic_vector(1 downto 0);
         COARSEPLL_COMPO_CGEN    : in    std_logic;
         COARSE_START_CGEN       : out   std_logic;
         COARSE_STEPDONE_CGEN    : in    std_logic;
         CP2_CLKGEN              : out   std_logic_vector(3 downto 0);
         CP3_CLKGEN              : out   std_logic_vector(3 downto 0);
         CZ_CLKGEN               : out   std_logic_vector(3 downto 0);
         CSW_VCO_CGEN            : out   std_logic_vector(7 downto 0);
         DIV_OUTCH_CLKGEN        : out   std_logic_vector(7 downto 0);
         EN_ADCCLKH_CLKGN        : out   std_logic;
         EN_COARSE_CKLGEN        : out   std_logic;
         EN_INTONLY_SDM_CGEN     : out   std_logic;
         EN_LDO_AFE              : out   std_logic;
         EN_LDO_CPSXR            : out   std_logic;
         EN_LDO_DIGSXR           : out   std_logic;
         EN_LDO_DIVSXR           : out   std_logic;
         EN_LDO_LNA12            : out   std_logic;
         EN_LDO_LNA14            : out   std_logic;
         EN_LDO_MXRFE            : out   std_logic;
         EN_LDO_RBB              : out   std_logic;
         EN_LDO_RXBUF            : out   std_logic;
         EN_LDO_TIA12            : out   std_logic;
         EN_LDO_TIA14            : out   std_logic;
         EN_LDO_VCOSXR           : out   std_logic;
         EN_LOADIMP_LDO_AFE      : out   std_logic;
         EN_LOADIMP_LDO_CPSXR    : out   std_logic;
         EN_LOADIMP_LDO_DIGSXR   : out   std_logic;
         EN_LOADIMP_LDO_DIVSXR   : out   std_logic;
         EN_LOADIMP_LDO_LNA12    : out   std_logic;
         EN_LOADIMP_LDO_LNA14    : out   std_logic;
         EN_LOADIMP_LDO_MXRFE    : out   std_logic;
         EN_LOADIMP_LDO_RBB      : out   std_logic;
         EN_LOADIMP_LDO_RXBUF    : out   std_logic;
         EN_LOADIMP_LDO_TIA12    : out   std_logic;
         EN_LOADIMP_LDO_TIA14    : out   std_logic;
         EN_LOADIMP_LDO_VCOSXR   : out   std_logic;
         EN_SDM_CLK_CGEN         : out   std_logic;
         EN_SDM_TSTO_CGEN        : out   std_logic;
         EN_TBUFIN_XBUF_RX       : out   std_logic;
         FRAC_SDM_CGEN           : out   std_logic_vector(19 downto 0);
         ICT_VCO_CGEN            : out   std_logic_vector(4 downto 0);
         INT_SDM_CGEN            : out   std_logic_vector(9 downto 0);
         IOFFSET_CP_CGEN         : out   std_logic_vector(5 downto 0);
         IPULSE_CP_CGEN          : out   std_logic_vector(5 downto 0);
         ISEL_DAC_AFE            : out   std_logic_vector(2 downto 0);
         MODE_INTERLEAVE_AFE     : out   std_logic;
         PD_CP_CGEN              : out   std_logic;
         PD_FDIV_FB_CGEN         : out   std_logic;
         PD_FDIV_O_CGEN          : out   std_logic;
         PD_LNA_RFE_1            : out   std_logic;
         PD_LNA_RFE_2            : out   std_logic;
         PD_RX_AFE1              : out   std_logic;
         PD_RX_AFE2              : out   std_logic;
         PD_SDM_CGEN             : out   std_logic;
         PD_TX_AFE1              : out   std_logic;
         PD_TX_AFE2              : out   std_logic;
         PD_VCO_CGEN             : out   std_logic;
         PD_VCO_COMP_CGEN        : out   std_logic;
         PD_XBUF_RX              : out   std_logic;
         RDIV_AFE                : out   std_logic_vector(7 downto 0);
         RDIV_CPSXR              : out   std_logic_vector(7 downto 0);
         RDIV_DIGSXR             : out   std_logic_vector(7 downto 0);
         RDIV_DIVSXR             : out   std_logic_vector(7 downto 0);
         RDIV_LNA12              : out   std_logic_vector(7 downto 0);
         RDIV_LNA14              : out   std_logic_vector(7 downto 0);
         RDIV_MXRFE              : out   std_logic_vector(7 downto 0);
         RDIV_RBB                : out   std_logic_vector(7 downto 0);
         RDIV_RXBUF              : out   std_logic_vector(7 downto 0);
         RDIV_TIA12              : out   std_logic_vector(7 downto 0);
         RDIV_TIA14              : out   std_logic_vector(7 downto 0);
         RDIV_VCOSXR             : out   std_logic_vector(7 downto 0);
         RESET_N_CGEN            : out   std_logic;
         RESRV_CGN               : out   std_logic_vector(3 downto 1);
         REVPH_PFD_CGEN          : out   std_logic;
         REV_CLKADC_CGEN         : out   std_logic;
         REV_CLKDAC_CGEN         : out   std_logic;
         REV_SDMCLK_CGEN         : out   std_logic;
         SDM_TSTO_CGEN           : in    std_logic_vector(13 downto 0);
         SEL_PATH_RFE_1          : out   std_logic_vector(1 downto 0);
         SEL_PATH_RFE_2          : out   std_logic_vector(1 downto 0);
         SEL_SDMCLK_CGEN         : out   std_logic;
         SLFB_XBUF_RX            : out   std_logic;
         SPDUP_LDO_AFE           : out   std_logic;
         SPDUP_LDO_CPSXR         : out   std_logic;
         SPDUP_LDO_DIGSXR        : out   std_logic;
         SPDUP_LDO_DIVSXR        : out   std_logic;
         SPDUP_LDO_LNA12         : out   std_logic;
         SPDUP_LDO_LNA14         : out   std_logic;
         SPDUP_LDO_MXRFE         : out   std_logic;
         SPDUP_LDO_RBB           : out   std_logic;
         SPDUP_LDO_RXBUF         : out   std_logic;
         SPDUP_LDO_TIA12         : out   std_logic;
         SPDUP_LDO_TIA14         : out   std_logic;
         SPDUP_LDO_VCOSXR        : out   std_logic;
         SPDUP_VCO_CGEN          : out   std_logic;
         SX_DITHER_EN_CGEN       : out   std_logic;
         TST_CLKGEN              : out   std_logic_vector(2 downto 0);
         VCO_CMPHO_CGEN          : in    std_logic;
         VCO_CMPLO_CGEN          : in    std_logic;

         BYP_LDO_DIGIP1          : out   std_logic;
         PD_LDO_DIGIP1           : out   std_logic;
         EN_LOADIMP_LDO_DIGIP1   : out   std_logic;
         RDIV_DIGIP1             : out   std_logic_vector(7 downto 0);
         SPDUP_LDO_DIGIP1        : out   std_logic;
         BYP_LDO_DIGIP2          : out   std_logic;
         PD_LDO_DIGIP2           : out   std_logic;
         EN_LOADIMP_LDO_DIGIP2   : out   std_logic;
         RDIV_DIGIP2             : out   std_logic_vector(7 downto 0);
         SPDUP_LDO_DIGIP2        : out   std_logic;

         SDM_TSTO_SXT            : in    std_logic_vector(13 downto 0);
         BYP_LDO_SPIBUF          : out   std_logic;
         PD_LDO_SPIBUF           : out   std_logic;
         EN_LOADIMP_LDO_SPIBUF   : out   std_logic;
         RDIV_SPIBUF             : out   std_logic_vector(7 downto 0);
         SPDUP_LDO_SPIBUF        : out   std_logic;

         CDSN_TXATSP             : out   std_logic;
         CDSN_TXBTSP             : out   std_logic;
         CDSN_RXATSP             : out   std_logic;
         CDSN_RXBTSP             : out   std_logic;
         CDSN_TXALML             : out   std_logic;
         CDSN_TXBLML             : out   std_logic;
         CDSN_RXALML             : out   std_logic;
         CDSN_RXBLML             : out   std_logic;
         CDSN_MCLK2              : out   std_logic;
         CDSN_MCLK1              : out   std_logic;
         CDS_TXATSP              : out   std_logic_vector(3 downto 0);
         CDS_TXBTSP              : out   std_logic_vector(3 downto 0);
         CDS_RXATSP              : out   std_logic_vector(3 downto 0);
         CDS_RXBTSP              : out   std_logic_vector(3 downto 0);
         CDS_TXALML              : out   std_logic_vector(3 downto 0);
         CDS_TXBLML              : out   std_logic_vector(3 downto 0);
         CDS_RXALML              : out   std_logic_vector(3 downto 0);
         CDS_RXBLML              : out   std_logic_vector(3 downto 0);
         CDS_MCLK2               : out   std_logic_vector(3 downto 0);
         CDS_MCLK1               : out   std_logic_vector(3 downto 0);

         SPARE0                  : out   std_logic_vector(15 downto 0);
         SPARE1                  : out   std_logic_vector(15 downto 0);
         SPARE2                  : out   std_logic_vector(15 downto 0);
         SPARE3                  : out   std_logic_vector(15 downto 0)
      );
   end component acbufr;

   -- ----------------------------------------------------------------------------
   component txtspcfg is
      port (
         -- Address and location of this module
         -- Will be hard wired at the top level
         MADDRESS   : in    std_logic_vector(9 downto 0);
         MIMO_EN    : in    std_logic; -- MIMO enable, from TOP SPI

         -- Serial port IOs
         SDIN       : in    std_logic; -- Data in
         SCLK       : in    std_logic; -- Data clock
         SEN        : in    std_logic; -- Enable signal (active low)
         SDOUT      : out   std_logic; -- Data out

         -- Signals coming from the pins or top level serial interface
         LRESET     : in    std_logic; -- Logic reset signal, resets logic cells only
         MRESET     : in    std_logic; -- Memory reset signal, resets configuration memory only
         TXEN       : in    std_logic; -- Power down all modules when txen=0

         OEN        : out   std_logic;

         -- Control lines
         EN         : out   std_logic;
         STATEO     : out   std_logic_vector(5 downto 0);
         GCORRI     : out   std_logic_vector(10 downto 0);
         GCORRQ     : out   std_logic_vector(10 downto 0);
         IQCORR     : out   std_logic_vector(11 downto 0);
         DCCORRI    : out   std_logic_vector(7 downto 0);
         DCCORRQ    : out   std_logic_vector(7 downto 0);
         OVR        : out   std_logic_vector(2 downto 0);  -- HBI interpolation ratio
         GFIR1L     : out   std_logic_vector(2 downto 0);  -- Length of GPFIR1
         GFIR1N     : out   std_logic_vector(7 downto 0);  -- Clock division ratio of GPFIR1
         GFIR2L     : out   std_logic_vector(2 downto 0);  -- Length of GPFIR2
         GFIR2N     : out   std_logic_vector(7 downto 0);  -- Clock division ratio of GPFIR2
         GFIR3L     : out   std_logic_vector(2 downto 0);  -- Length of GPFIR3
         GFIR3N     : out   std_logic_vector(7 downto 0);  -- Clock division ratio of GPFIR3
         DC_REG     : out   std_logic_vector(15 downto 0); -- DC level to drive DACI
         INSEL      : out   std_logic;
         PH_BYP     : out   std_logic;
         GC_BYP     : out   std_logic;
         GFIR1_BYP  : out   std_logic;
         GFIR2_BYP  : out   std_logic;
         GFIR3_BYP  : out   std_logic;
         DC_BYP     : out   std_logic;
         ISINC_BYP  : out   std_logic;
         CMIX_SC    : out   std_logic;
         CMIX_BYP   : out   std_logic;
         CMIX_GAIN  : out   std_logic_vector(1 downto 0);

         BSTART     : out   std_logic;                     -- BIST start flag
         BSTATE     : in    std_logic;                     -- BIST state flag
         BSIGI      : in    std_logic_vector(22 downto 0); -- BIST signature, channel I
         BSIGQ      : in    std_logic_vector(22 downto 0); -- BIST signature, channel Q

         TSGFCW     : out   std_logic_vector(8 downto 7);
         TSGDCLDQ   : out   std_logic;
         TSGDCLDI   : out   std_logic;
         TSGSWAPIQ  : out   std_logic;
         TSGMODE    : out   std_logic;
         TSGFC      : out   std_logic
      );
   end component txtspcfg;

   -- ----------------------------------------------------------------------------
   component rxtspcfg is
      port (
         -- Address and location of this module
         -- These signals will be hard wired at the top level
         MADDRESS     : in    std_logic_vector(9 downto 0);
         MIMO_EN      : in    std_logic; -- MIMO enable, from TOP SPI

         -- Serial port A IOs
         SDIN         : in    std_logic; -- Data in
         SCLK         : in    std_logic; -- Data clock
         SEN          : in    std_logic; -- Enable signal (active low)
         SDOUT        : out   std_logic; -- Data out

         -- Signals coming from the pins or top level serial interface
         LRESET       : in    std_logic;                     -- Logic reset signal, resets logic cells only
         MRESET       : in    std_logic;                     -- Memory reset signal, resets configuration memory only
         RXEN         : in    std_logic;                     -- Power down all modules when rxen=0
         CAPD         : in    std_logic_vector(31 downto 0); -- Captured data

         OEN          : out   std_logic;

         EN           : buffer std_logic;
         STATEO       : out   std_logic_vector(5 downto 0);

         GCORRI       : out   std_logic_vector(10 downto 0);
         GCORRQ       : out   std_logic_vector(10 downto 0);
         IQCORR       : out   std_logic_vector(11 downto 0);
         DCCORR_AVG   : out   std_logic_vector(2 downto 0);
         OVR          : out   std_logic_vector(2 downto 0); -- HBD decimation ratio
         GFIR1L       : out   std_logic_vector(2 downto 0); -- Length of GPFIR1
         GFIR1N       : out   std_logic_vector(7 downto 0); -- Clock division ratio of GPFIR1
         GFIR2L       : out   std_logic_vector(2 downto 0); -- Length of GPFIR2
         GFIR2N       : out   std_logic_vector(7 downto 0); -- Clock division ratio of GPFIR2
         GFIR3L       : out   std_logic_vector(2 downto 0); -- Length of GPFIR3
         GFIR3N       : out   std_logic_vector(7 downto 0); -- Clock division ratio of GPFIR3
         INSEL        : out   std_logic;
         AGC_K        : out   std_logic_vector(17 downto 0);
         AGC_ADESIRED : out   std_logic_vector(11 downto 0);
         AGC_AVG      : out   std_logic_vector(11 downto 0);
         AGC_MODE     : out   std_logic_vector(1 downto 0);
         GC_BYP       : out   std_logic;
         PH_BYP       : out   std_logic;
         DC_BYP       : out   std_logic;
         AGC_BYP      : out   std_logic;
         GFIR1_BYP    : out   std_logic;
         GFIR2_BYP    : out   std_logic;
         GFIR3_BYP    : out   std_logic;
         CMIX_BYP     : out   std_logic;
         CMIX_SC      : out   std_logic;
         CMIX_GAIN    : out   std_logic_vector(1 downto 0);

         BSTART       : out   std_logic; -- BIST start flag
         CAPTURE      : out   std_logic;
         CAPSEL       : out   std_logic_vector(1 downto 0);

         TSGFCW       : out   std_logic_vector(8 downto 7);
         TSGDCLDQ     : out   std_logic;
         TSGDCLDI     : out   std_logic;
         TSGSWAPIQ    : out   std_logic;
         TSGMODE      : out   std_logic;
         TSGFC        : out   std_logic;
         DC_REG       : out   std_logic_vector(15 downto 0) -- DC level to drive DAC
      );
   end component rxtspcfg;

end package mcfg_components;


