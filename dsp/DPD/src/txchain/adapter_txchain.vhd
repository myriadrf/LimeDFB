library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity adapter_txchain is
   port (
      CLK1          : in    std_logic;                      -- 245.76 MHz
      CLK2          : in    std_logic;                      -- 491.52 MHz
      RESET_N       : in    std_logic;                      -- active 0
      -- tx_sync_reset : in  std_logic;                      -- active 1
      SEL_CH_TX     : in    std_logic_vector(1 downto 0);
      DATA_IN       : in    std_logic_vector(255 downto 0); -- 245.76 MS/s
      DATA_OUT      : out   std_logic_vector(255 downto 0); -- 491.52 MS/s

      -- control interface to BRAM
      MEM_WEB       : out   std_logic;                      -- Write enable
      MEM_ENB       : out   std_logic;                      -- Memory enable
      MEM_ADDRB     : out   std_logic_vector(14 downto 0);
      MEM_DOUTB     : out   std_logic_vector(127 downto 0);

      -- monitoring path capture
      MONI          : in    std_logic_vector(15 downto 0);
      MONQ          : in    std_logic_vector(15 downto 0);

      -- SPI interface
      SDIN          : in    std_logic;                      -- Data in
      SCLK          : in    std_logic;                      -- Data clock
      SEN           : in    std_logic;                      -- Enable signal (active low)
      SDOUT         : out   std_logic                       -- Data out
   );
end entity adapter_txchain;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture adapter_txchain_arch of adapter_txchain is

   component txchain is
      generic (
         g_TXCHAINCFG_START_ADDR : integer := 0;
         g_CFR0CFG_START_ADDR    : integer := 64;
         g_CFR1CFG_START_ADDR    : integer := 128;
         g_FIR0CFG_START_ADDR    : integer := 192;
         g_FIR1CFG_START_ADDR    : integer := 256
      );
      port (
         CLK1       : in    std_logic;                                           -- 245.76 MHz
         CLK2       : in    std_logic;                                           -- 491.52 MHz

         RESET_N    : in    std_logic;                                           -- active 0

         -- block inputs, outputs
         XI         : in    std_logic_vector(15 downto 0);
         XQ         : in    std_logic_vector(15 downto 0);
         YI         : out   std_logic_vector(15 downto 0);
         YQ         : out   std_logic_vector(15 downto 0);

         -- SPI interface
         SDIN       : in    std_logic;                                           -- Data in
         SCLK       : in    std_logic;                                           -- Data clock
         SEN        : in    std_logic;                                           -- Enable signal (active low)
         SDOUT      : out   std_logic;                                           -- Data out

         -- control interface to BRAM
         MEM_WEB    : out   std_logic;                                           -- Write enable
         MEM_ENB    : out   std_logic;                                           -- Memory enable
         MEM_ADDRB  : out   std_logic_vector(14 downto 0);
         MEM_DOUTB  : out   std_logic_vector(127 downto 0);

         -- monitoring path capture
         MONI       : in    std_logic_vector(15 downto 0);
         MONQ       : in    std_logic_vector(15 downto 0)
      );
   end component txchain;

   signal cnt                                  : std_logic;
   signal cnt2                                 : std_logic;

   signal chd_q1                               : std_logic_vector(15 downto 0);
   signal chd_q0                               : std_logic_vector(15 downto 0);
   signal chd_i1                               : std_logic_vector(15 downto 0);
   signal chd_i0                               : std_logic_vector(15 downto 0);
   signal chc_q1                               : std_logic_vector(15 downto 0);
   signal chc_q0                               : std_logic_vector(15 downto 0);
   signal chc_i1                               : std_logic_vector(15 downto 0);
   signal chc_i0                               : std_logic_vector(15 downto 0);
   signal chb_q1                               : std_logic_vector(15 downto 0);
   signal chb_q0                               : std_logic_vector(15 downto 0);
   signal chb_i1                               : std_logic_vector(15 downto 0);
   signal chb_i0                               : std_logic_vector(15 downto 0);
   signal cha_q1                               : std_logic_vector(15 downto 0);
   signal cha_q0                               : std_logic_vector(15 downto 0);
   signal cha_i1                               : std_logic_vector(15 downto 0);
   signal cha_i0                               : std_logic_vector(15 downto 0);

   signal xi1                                  : std_logic_vector(15 downto 0);
   signal xq1                                  : std_logic_vector(15 downto 0);
   signal xi1prim                              : std_logic_vector(15 downto 0);
   signal xq1prim                              : std_logic_vector(15 downto 0);
   signal yi1,           yq1                   : std_logic_vector(15 downto 0);

   signal xi1_a                                : std_logic_vector(15 downto 0);
   signal xq1_a                                : std_logic_vector(15 downto 0);
   signal xi1_b                                : std_logic_vector(15 downto 0);
   signal xq1_b                                : std_logic_vector(15 downto 0);
   signal xi1_c                                : std_logic_vector(15 downto 0);
   signal xq1_c                                : std_logic_vector(15 downto 0);
   signal xi1_d                                : std_logic_vector(15 downto 0);
   signal xq1_d                                : std_logic_vector(15 downto 0);

   signal xen                                  : std_logic;

   signal chd_q1_2                             : std_logic_vector(15 downto 0);
   signal chd_q0_2                             : std_logic_vector(15 downto 0);
   signal chd_i1_2                             : std_logic_vector(15 downto 0);
   signal chd_i0_2                             : std_logic_vector(15 downto 0);
   signal chc_q1_2                             : std_logic_vector(15 downto 0);
   signal chc_q0_2                             : std_logic_vector(15 downto 0);
   signal chc_i1_2                             : std_logic_vector(15 downto 0);
   signal chc_i0_2                             : std_logic_vector(15 downto 0);
   signal chb_q1_2                             : std_logic_vector(15 downto 0);
   signal chb_q0_2                             : std_logic_vector(15 downto 0);
   signal chb_i1_2                             : std_logic_vector(15 downto 0);
   signal chb_i0_2                             : std_logic_vector(15 downto 0);
   signal cha_q1_2                             : std_logic_vector(15 downto 0);
   signal cha_q0_2                             : std_logic_vector(15 downto 0);
   signal cha_i1_2                             : std_logic_vector(15 downto 0);
   signal cha_i0_2                             : std_logic_vector(15 downto 0);

   signal data_out_prim, data_out_sec          : std_logic_vector(255 downto 0); -- 491.52 MS/s
   signal i0_2                                 : std_logic_vector(15 downto 0);
   signal q0_2                                 : std_logic_vector(15 downto 0);
   signal i1_2                                 : std_logic_vector(15 downto 0);
   signal q1_2                                 : std_logic_vector(15 downto 0);
   signal data_out1                            : std_logic_vector(63 downto 0);

   attribute mark_debug : string;

-- ATTRIBUTE MARK_DEBUG OF xi1 : SIGNAL IS "TRUE";
-- ATTRIBUTE MARK_DEBUG OF xq1 : SIGNAL IS "TRUE";
-- ATTRIBUTE MARK_DEBUG OF yi1 : SIGNAL IS "TRUE";
-- ATTRIBUTE MARK_DEBUG OF yq1 : SIGNAL IS "TRUE";
--  attribute MARK_DEBUG of chD_Q1_2 : signal is "TRUE";
--  attribute MARK_DEBUG of chD_Q0_2 : signal is "TRUE";
--  attribute MARK_DEBUG of chD_I1_2 : signal is "TRUE";
--  attribute MARK_DEBUG of chD_I0_2 : signal is "TRUE";

-- signal data_out1 : std_logic_vector(255 downto 0);
-- ATTRIBUTE MARK_DEBUG OF data_out1 : SIGNAL IS "TRUE";

begin

   -- at a rate of 122.88MHz, 256-bit data is made available at data_in
   chd_q1_proc : process (CLK1) is -- 245.76 MHz
   begin

      if CLK1'event and CLK1 = '1' then --- 245.76 MHz
         if cnt = '1' then
            chd_q1 <= DATA_IN(255 downto 240);
            chd_q0 <= DATA_IN(239 downto 224);
            chd_i1 <= DATA_IN(223 downto 208);
            chd_i0 <= DATA_IN(207 downto 192);
            chc_q1 <= DATA_IN(191 downto 176);
            chc_q0 <= DATA_IN(175 downto 160);
            chc_i1 <= DATA_IN(159 downto 144);
            chc_i0 <= DATA_IN(143 downto 128);
            chb_q1 <= DATA_IN(127 downto 112);
            chb_q0 <= DATA_IN(111 downto 96);
            chb_i1 <= DATA_IN(95 downto 80);
            chb_i0 <= DATA_IN(79 downto 64);
            cha_q1 <= DATA_IN(63 downto 48);
            cha_q0 <= DATA_IN(47 downto 32);
            cha_i1 <= DATA_IN(31 downto 16);
            cha_i0 <= DATA_IN(15 downto 0);
         end if;
      end if;

   end process chd_q1_proc;

   cnt_proc : process (CLK1, RESET_N) is -- 245.76 MHz
   begin

      if RESET_N = '0' then
         cnt <= '0';
      elsif CLK1'event and CLK1 = '1' then --- 245.76 MHz
         cnt <= not cnt;
         -- end if;
         if cnt = '1' then
            xi1_a <= cha_i1(15 downto 0);
            xq1_a <= cha_q1(15 downto 0);
            xi1_b <= chb_i1(15 downto 0);
            xq1_b <= chb_q1(15 downto 0);
            xi1_c <= chc_i1(15 downto 0);
            xq1_c <= chc_q1(15 downto 0);
            xi1_d <= chd_i1(15 downto 0);
            xq1_d <= chd_q1(15 downto 0);
         else
            xi1_a <= cha_i0(15 downto 0);
            xq1_a <= cha_q0(15 downto 0);
            xi1_b <= chb_i0(15 downto 0);
            xq1_b <= chb_q0(15 downto 0);
            xi1_c <= chc_i0(15 downto 0);
            xq1_c <= chc_q0(15 downto 0);
            xi1_d <= chd_i0(15 downto 0);
            xq1_d <= chd_q0(15 downto 0);
         end if;
      end if;

   end process cnt_proc;

   xi1prim_proc : process (CLK1) is -- 245.76 MHz
   begin

      if CLK1'event and CLK1 = '1' then

         case SEL_CH_TX is

            when "00" =>
               xi1prim <= xi1_a;
               xq1prim <= xq1_a;

            when "01" =>
               xi1prim <= xi1_b;
               xq1prim <= xq1_b;

            when "10" =>
               xi1prim <= xi1_c;
               xq1prim <= xq1_c;

            when others =>
               xi1prim <= xi1_d;
               xq1prim <= xq1_d;

         end case;

      end if;

   end process xi1prim_proc;

   xi1 <= xi1prim;
   xq1 <= xq1prim;

   inst_0 : txchain
      port map (
         CLK1    => CLK1,    -- 245.76 MHz
         CLK2    => CLK2,    -- 491.52 MHz
         RESET_N => RESET_N, -- active 0
         XI      => xi1,     -- input
         XQ      => xq1,
         YI      => yi1,
         YQ      => yq1,     -- output
         -- SPI interface
         SDIN  => SDIN,  -- Data in
         SCLK  => SCLK,  -- Data clock
         SEN   => SEN,   -- Enable signal (active low)
         SDOUT => SDOUT, -- Data out

         -- control interface to BRAM
         MEM_WEB   => MEM_WEB,
         MEM_ENB   => MEM_ENB,
         MEM_ADDRB => MEM_ADDRB,
         MEM_DOUTB => MEM_DOUTB,

         -- monitoring path capture
         MONI => MONI,
         MONQ => MONQ
      );

   -- yi1, yq1, 491.52 MHz

   cnt2_proc : process (CLK2, RESET_N) is --  491.52 MHz
   begin

      if RESET_N = '0' then
         cnt2 <= '0';
      elsif CLK2'event and CLK2 = '1' then
         cnt2 <= not cnt2;
         if cnt2 = '1' then
            i1_2(15 downto 0) <= yi1(15 downto 0); --  I1
            q1_2(15 downto 0) <= yq1(15 downto 0);
         else
            i0_2(15 downto 0) <= yi1(15 downto 0); --  I0
            q0_2(15 downto 0) <= yq1(15 downto 0);

            data_out1(63 downto 48) <= q1_2;
            data_out1(47 downto 32) <= q0_2;
            data_out1(31 downto 16) <= i1_2;
            data_out1(15 downto 0)  <= i0_2;
         end if;
      end if;

   end process cnt2_proc;

   data_out_prim_proc : process (CLK2) is
   begin

      if CLK2'event and CLK2 = '1' then
         if cnt2 = '1' then
            data_out_prim <= (others => '0');

            case SEL_CH_TX is

               when "00" =>
                  data_out_prim(63 downto 0) <= data_out1;

               when "01" =>
                  data_out_prim(127 downto 64) <= data_out1;

               when "10" =>
                  data_out_prim(191 downto 128) <= data_out1;

               when others =>
                  data_out_prim(255 downto 192) <= data_out1;

            end case;

         end if;
      end if;

   end process data_out_prim_proc;

   DATA_OUT <= data_out_prim;
-- at a rate of 245.76MHz, 256-bit data is made available at data_out

end architecture adapter_txchain_arch;

