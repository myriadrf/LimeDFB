-- ----------------------------------------------------------------------------
-- FILE:  fpgacfg.vhd
-- DESCRIPTION:  Serial configuration interface to control TX modules
-- DATE:  June 07, 2007
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.nr_mem_package.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity txchaincfg is
   port (
      MADDRESS          : in    std_logic_vector(9 downto 0);
      MIMO_EN           : in    std_logic;                     -- ???
      SDIN              : in    std_logic;
      SCLK              : in    std_logic;
      SEN               : in    std_logic;
      SDOUT             : out   std_logic;
      LRESET            : in    std_logic;
      MRESET            : in    std_logic;
      OEN               : out   std_logic;
      STATEO            : out   std_logic_vector(5 downto 0);  -- ???

      MEM_RESET_N       : out   std_logic;

      CFR_SLEEP         : out   std_logic;
      CFR_BYPASS        : out   std_logic;
      CFR_ODD           : out   std_logic;
      CFR_THRESHOLD     : out   std_logic_vector(15 downto 0);

      GAIN_CORR_BYPASS  : out   std_logic;
      GAIN_CORR_GAIN    : out   std_logic_vector(15 downto 0);

      FIR_SLEEP         : out   std_logic;
      FIR_BYPASS        : out   std_logic;
      FIR_ODD           : out   std_logic;

      ADPD_CTRL_REG     : out   std_logic_vector(15 downto 0);
      ADPD_DATA_REG     : out   std_logic_vector(15 downto 0);
      MEM_START_WRITE   : out   std_logic;                     -- mem(0)(1);                -- start active high
      MEM_FULL          : in    std_logic;                     -- mem(1)(0);
      SEL_BUFFER_SOURCE : out   std_logic_vector(1 downto 0);
      HB1_DELAY         : out   std_logic;
      SEL_MONI_SOURCE   : out   std_logic_vector(1 downto 0)
   );
end entity txchaincfg;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture txchaincfg_arch of txchaincfg is

   signal inst_reg                   : std_logic_vector(15 downto 0); -- Instruction register
   signal inst_reg_en                : std_logic;

   signal din_reg                    : std_logic_vector(15 downto 0); -- Data in register
   signal din_reg_en                 : std_logic;

   signal dout_reg                   : std_logic_vector(15 downto 0); -- Data out register
   signal dout_reg_sen, dout_reg_len : std_logic;

   signal mem                        : t_marray32x16;                 -- Config memory
   signal mem_we                     : std_logic;

   signal oe                         : std_logic;                     -- Tri state buffers control

   -- Components
   use work.mcfg_components.mcfg32wm_fsm;
  for all: mcfg32wm_fsm use entity work.mcfg32wm_fsm(mcfg32wm_fsm_arch);

   signal cfr_order                  : std_logic_vector(7 downto 0);

begin

   -- ---------------------------------------------------------------------------------------------
   -- Finite state machines
   -- ---------------------------------------------------------------------------------------------
   inst_fsm : mcfg32wm_fsm
      port map (
         ADDRESS      => MADDRESS,
         MIMO_EN      => MIMO_EN,
         INST_REG     => inst_reg,
         SCLK         => SCLK,
         SEN          => SEN,
         RESET        => LRESET,
         INST_REG_EN  => inst_reg_en,
         DIN_REG_EN   => din_reg_en,
         DOUT_REG_SEN => dout_reg_sen,
         DOUT_REG_LEN => dout_reg_len,
         MEM_WE       => mem_we,
         OE           => oe,
         STATEO       => STATEO
      );

   -- ---------------------------------------------------------------------------------------------
   -- Instruction register
   -- ---------------------------------------------------------------------------------------------
   inst_reg_proc : process (SCLK, LRESET) is

      variable i : integer;

   begin

      if LRESET = '0' then
         inst_reg <= (others => '0');
      elsif SCLK'event and SCLK = '1' then
         if inst_reg_en = '1' then
            for i in 15 downto 1 loop
               inst_reg(i) <= inst_reg(i - 1);
            end loop;
            inst_reg(0) <= SDIN;
         end if;
      end if;

   end process inst_reg_proc;

   -- ---------------------------------------------------------------------------------------------
   -- Data input register
   -- ---------------------------------------------------------------------------------------------
   din_reg_proc : process (SCLK, LRESET) is

      variable i : integer;

   begin

      if LRESET = '0' then
         din_reg <= (others => '0');
      elsif SCLK'event and SCLK = '1' then
         if din_reg_en = '1' then
            for i in 15 downto 1 loop
               din_reg(i) <= din_reg(i - 1);
            end loop;
            din_reg(0) <= SDIN;
         end if;
      end if;

   end process din_reg_proc;

   -- ---------------------------------------------------------------------------------------------
   -- Data output register
   -- ---------------------------------------------------------------------------------------------
   dout_reg_proc : process (SCLK, LRESET) is

      variable i : integer;

   begin

      if LRESET = '0' then
         dout_reg <= (others => '0');
      elsif SCLK'event and SCLK = '0' then
         -- Shift operation
         if dout_reg_sen = '1' then
            for i in 15 downto 1 loop
               dout_reg(i) <= dout_reg(i - 1);
            end loop;
            dout_reg(0) <= dout_reg(15);
         -- Load operation
         elsif dout_reg_len = '1' then

            case inst_reg(4 downto 0) is -- mux read-only outputs

               when "00001" =>
                  dout_reg <= "000000000000000" & MEM_FULL;

               when others =>
                  dout_reg <= mem(to_integer(unsigned(inst_reg(4 downto 0))));

            end case;

         end if;
      end if;

   end process dout_reg_proc;

   -- Tri state buffer to connect multiple serial interfaces in parallel
   SDOUT <= dout_reg(15) and oe;
   OEN   <= oe;
   -- ---------------------------------------------------------------------------------------------
   -- Configuration memory
   -- ---------------------------------------------------------------------------------------------
   ram : process (SCLK, MRESET) is -- (remap)
   begin

      -- Defaults
      if MRESET = '0' then
         -- Read only registers
         mem(0)  <= "0000000001111101"; -- sel_moni_source, hb1_delay, sel_buffer_source, mem_start_write, mem_reset_n,
         mem(1)  <= "0000000000000000"; -- 15 free, mem_full
         mem(2)  <= "0000000000000010"; -- cfr_odd, cfr_bypass, cfr_sleep,
         mem(3)  <= "1111111111111111"; -- cfr_threshold,
         mem(4)  <= "0000000000000001"; -- gain_corr_bypass,
         mem(5)  <= "0010000000000000"; -- gain_corr_gain,
         mem(6)  <= "0000000000000010"; -- fir_odd, fir_bypass, fir_sleep,
         mem(7)  <= "0000000000000000"; -- adpd_ctrl_reg,
         mem(8)  <= "0000000000000000"; -- adpd_data_reg,
         mem(9)  <= "0000000000000000"; -- 16 free,
         mem(10) <= "0000000000000000"; -- 16 free,
         mem(11) <= "0000000000000000"; -- 16 free,
         mem(12) <= "0000000000000000"; -- 16 free,
         mem(13) <= "0000000000000000"; -- 16 free,
         mem(14) <= "0000000000000000"; -- 16 free,
         mem(15) <= "0000000000000000"; -- 16 free,
         mem(16) <= "0000000000000000"; -- 16 free,
         mem(17) <= "0000000000000000"; -- 16 free,
         mem(18) <= "0000000000000000"; -- 16 free,
         mem(19) <= "0000000000000000"; -- 16 free,
         mem(20) <= "0000000000000000"; -- 16 free,
         mem(21) <= "0000000000000000"; -- 16 free,
         mem(22) <= "0000000000000000"; -- 16 free,
         mem(23) <= "0000000000000000"; -- 16 free,
      elsif SCLK'event and SCLK = '1' then
         if mem_we = '1' then
            mem(to_integer(unsigned(inst_reg(4 downto 0)))) <= din_reg(14 downto 0) & SDIN;
         end if;

         if dout_reg_len = '0' then
         end if;
      end if;

   end process ram;

   -- ---------------------------------------------------------------------------------------------
   -- Decoding logic
   -- ---------------------------------------------------------------------------------------------
   MEM_RESET_N       <= mem(0)(0);           -- default 1
   MEM_START_WRITE   <= mem(0)(1);           -- default 0
   SEL_BUFFER_SOURCE <= mem(0)(3 downto 2);  -- default 3

   HB1_DELAY <= mem(0)(4); -- default 1 (workarround)

   SEL_MONI_SOURCE <= mem(0)(6 downto 5); -- default 3

   CFR_SLEEP  <= mem(2)(0); -- default 0
   CFR_BYPASS <= mem(2)(1); -- default 1
   CFR_ODD    <= mem(2)(2); -- default 1

   cfr_order <= mem(2)(10 downto 3); -- ???, mozda ne treba

   CFR_THRESHOLD <= mem(3)(15 downto 0); -- "1111111111111111"

   GAIN_CORR_BYPASS <= mem(4)(0);           -- default 1
   GAIN_CORR_GAIN   <= mem(5)(15 downto 0); -- "0010000000000000"

   FIR_SLEEP  <= mem(6)(0); -- default 0
   FIR_BYPASS <= mem(6)(1); -- default 1
   FIR_ODD    <= mem(6)(2); -- default 1

   ADPD_CTRL_REG <= mem(7)(15 downto 0);
   ADPD_DATA_REG <= mem(8)(15 downto 0);

end architecture txchaincfg_arch;
