-- ----------------------------------------------------------------------------
-- FILE:          vctcxo_tamercfg.vhd
-- DESCRIPTION:   SPI configuration registers
-- DATE:          2:58 PM Thursday, February 22, 2018
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.mem_package.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity vctcxo_tamercfg is
   port (
      -- Address and location of this module
      -- Will be hard wired at the top level
      MADDRESS          : in    std_logic_vector(9 downto 0);
      MIMO_EN           : in    std_logic;   -- MIMO enable, from TOP SPI (always 1)

      -- Serial port IOs
      SDIN              : in    std_logic;   -- Data in
      SCLK              : in    std_logic;   -- Data clock
      SEN               : in    std_logic;   -- Enable signal (active low)
      SDOUT             : out   std_logic;   -- Data out

      -- Signals coming from the pins or top level serial interface
      LRESET            : in    std_logic;   -- Logic reset signal, resets logic cells only  (use only one reset)
      MRESET            : in    std_logic;   -- Memory reset signal, resets configuration memory only (use only one reset)

      OEN               : out   std_logic;   -- nc
      STATEO            : out   std_logic_vector(5 downto 0);

      EN                : out   std_logic;
      ACCURACY          : in    std_logic_vector(3 downto 0);
      STATE             : in    std_logic_vector(3 downto 0);
      DAC_TUNED_VAL     : in    std_logic_vector(15 downto 0);
      PPS_1S_ERR_TOL    : out   std_logic_vector(31 downto 0);
      PPS_10S_ERR_TOL   : out   std_logic_vector(31 downto 0);
      PPS_100S_ERR_TOL  : out   std_logic_vector(31 downto 0);
      PPS_1S_ERR        : in    std_logic_vector(31 downto 0);
      PPS_10S_ERR       : in    std_logic_vector(31 downto 0);
      PPS_100S_ERR      : in    std_logic_vector(31 downto 0)
   );
end entity vctcxo_tamercfg;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of vctcxo_tamercfg is

   signal inst_reg                   : std_logic_vector(15 downto 0);          -- Instruction register
   signal inst_reg_en                : std_logic;

   signal din_reg                    : std_logic_vector(15 downto 0);          -- Data in register
   signal din_reg_en                 : std_logic;

   signal dout_reg                   : std_logic_vector(15 downto 0);          -- Data out register
   signal dout_reg_sen, dout_reg_len : std_logic;

   signal mem                        : marray32x16;                            -- Config memory
   signal mem_we                     : std_logic;

   signal oe                         : std_logic;                              -- Tri state buffers control
   signal spi_config_data_rev        : std_logic_vector(143 downto 0);

   -- Components
   use work.mcfg_components.mcfg32wm_fsm;
   for all: mcfg32wm_fsm use entity work.mcfg32wm_fsm(mcfg32wm_fsm_arch);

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

               -- inst_reg=1
               when "00001" =>
                  dout_reg <= "00000000" & ACCURACY & STATE;

               -- inst_reg=2
               when "00010" =>
                  dout_reg <= DAC_TUNED_VAL;

               -- inst_reg=9;
               when "01001" =>
                  dout_reg <= PPS_1S_ERR(15 downto 0);

               -- inst_reg=10;
               when "01010" =>
                  dout_reg <= PPS_1S_ERR(31 downto 16);

               -- inst_reg=11;
               when "01011" =>
                  dout_reg <= PPS_10S_ERR(15 downto 0);

               -- inst_reg=12;
               when "01100" =>
                  dout_reg <= PPS_10S_ERR(31 downto 16);

               -- inst_reg=13;
               when "01101" =>
                  dout_reg <= PPS_100S_ERR(15 downto 0);

               -- inst_reg=14;
               when "01110" =>
                  dout_reg <= PPS_100S_ERR(31 downto 16);

               when others =>
                  dout_reg <= mem(to_integer(unsigned(inst_reg(4 downto 0))));

            end case;

         end if;
      end if;

   end process dout_reg_proc;

   -- Tri state buffer to connect multiple serial interfaces in parallel
   -- sdout <= dout_reg(7) when oe = '1' else 'Z';

   -- sdout <= dout_reg(7);
   -- oen <= oe;

   SDOUT <= dout_reg(15) and oe;
   OEN   <= oe;
   -- ---------------------------------------------------------------------------------------------
   -- Configuration memory
   -- ---------------------------------------------------------------------------------------------
   ram : process (SCLK, MRESET) is
   begin

      -- Defaults
      if MRESET = '0' then
         mem(0)  <= "0000000000000001"; --  0 free, EN
         mem(1)  <= "0000000000000000"; --  0 free, ACCURACY[3:0], STATE[3:0]
         mem(2)  <= "0000000000000000"; --  0 free, DAC_TUNED_VAL[15:0]
         mem(3)  <= "0000000000000001"; --  0 free, PPS_1S_ERR_TOL_L[15:0]=1
         mem(4)  <= "0000000000000000"; --  0 free, PPS_1S_ERR_TOL_H[15:0]
         mem(5)  <= "0000000000000011"; --  0 free, PPS_10S_ERR_TOL_L[15:0]=3
         mem(6)  <= "0000000000000000"; --  0 free, PPS_10S_ERR_TOL_H[15:0]
         mem(7)  <= "0000000000011111"; --  0 free, PPS_100S_ERR_TOL_L[15:0]=31
         mem(8)  <= "0000000000000000"; --  0 free, PPS_100S_ERR_TOL_H[15:0]
         mem(9)  <= "0000000000000000"; --  0 free, PPS_1S_ERR_L[15:0]
         mem(10) <= "0000000000000000"; --  0 free, PPS_1S_ERR_H[15:0]
         mem(11) <= "0000000000000000"; --  0 free, PPS_10S_ERR_L[15:0]
         mem(12) <= "0000000000000000"; --  0 free, PPS_10S_ERR_H[15:0]
         mem(13) <= "0000000000000000"; --  0 free, PPS_100S_ERR_L[15:0]
         mem(14) <= "0000000000000000"; --  0 free, PPS_100S_ERR_H[15:0]
         mem(15) <= "0000000000000000"; --  0 free, Reserved
         mem(16) <= "0000000000000000"; --  0 free, Reserved
         mem(17) <= "0000000000000000"; --  0 free, Reserved
         mem(18) <= "0000000000000000"; --  0 free, Reserved
         mem(19) <= "0000000000000000"; --  0 free, Reserved
         mem(20) <= "0000000000000000"; --  0 free, Reserved
         mem(21) <= "0000000000000000"; --  0 free, Reserved
         mem(22) <= "0000000000000000"; --  0 free, Reserved
         mem(23) <= "0000000000000000"; --  0 free, Reserved
         mem(24) <= "0000000000000000"; --  0 free, Reserved
         mem(25) <= "0000000000000000"; --  0 free, Reserved
         mem(26) <= "0000000000000000"; --  0 free, Reserved
         mem(27) <= "0000000000000000"; --  0 free, Reserved
         mem(28) <= "0000000000000000"; --  0 free, Reserved
         mem(29) <= "0000000000000000"; --  0 free, Reserved
         mem(30) <= "0000000000000000"; --  0 free, Reserved
         mem(31) <= "0000000000000000"; --  0 free, Reserved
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
   EN               <= mem( 0) (0);
   PPS_1S_ERR_TOL   <= mem( 4) (15 downto 0) & mem( 3) (15 downto 0);
   PPS_10S_ERR_TOL  <= mem( 6) (15 downto 0) & mem( 5) (15 downto 0);
   PPS_100S_ERR_TOL <= mem( 8) (15 downto 0) & mem( 7) (15 downto 0);

end architecture arch;
