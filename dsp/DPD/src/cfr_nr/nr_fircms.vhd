-- ----------------------------------------------------------------------------
-- FILE:  nr_fircms
-- DESCRIPTION:  Serial configuration interface FIR Coeffitient Memory.
-- DATE:
-- AUTHOR(s):
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.nr_mem_package.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity nr_fircms is
   port (
      -- Address and location of this module
      -- These signals will be hard wired at the top level
      MADDRESS : in    std_logic_vector(8 downto 0);
      MIMO_EN  : in    std_logic;

      -- Serial port A IOs
      SDIN     : in    std_logic; -- Data in
      SCLK     : in    std_logic; -- Data clock
      SEN      : in    std_logic; -- Enable signal (active low)
      SDOUT    : out   std_logic; -- Data out

      -- Signals coming from the pins or top level serial interface
      HRESET   : in    std_logic; -- Hard reset signal, resets everything
      OEN      : out   std_logic;
      DI       : out   t_marray16x16
   );
end entity nr_fircms;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture nr_fircms_arch of nr_fircms is

   signal inst_reg                   : std_logic_vector(15 downto 0); -- Instruction register
   signal inst_reg_en                : std_logic;

   signal din_reg                    : std_logic_vector(15 downto 0); -- Data in register
   signal din_reg_en                 : std_logic;

   signal dout_reg                   : std_logic_vector(15 downto 0); -- Data out register
   signal dout_reg_sen, dout_reg_len : std_logic;

   signal mem                        : t_marray32x16;                 -- RAM memory
   signal mem_we                     : std_logic;

   signal oe                         : std_logic;                     -- Tri state buffers control
   use work.mcfg_components.mcfg64wm_fsm;
    FOR ALL : mcfg64wm_fsm USE ENTITY work.mcfg64wm_fsm(mcfg64wm_fsm_arch);

begin

   -- ---------------------------------------------------------------------------------------------
   -- Finite state machines
   -- ---------------------------------------------------------------------------------------------
   inst_fsm : mcfg64wm_fsm
      port map (
         ADDRESS      => MADDRESS,
         MIMO_EN      => MIMO_EN,
         INST_REG     => inst_reg,
         SCLK         => SCLK,
         SEN          => SEN,
         RESET        => HRESET,
         INST_REG_EN  => inst_reg_en,
         DIN_REG_EN   => din_reg_en,
         DOUT_REG_SEN => dout_reg_sen,
         DOUT_REG_LEN => dout_reg_len,
         MEM_WE       => mem_we,
         OE           => oe,
         STATEO       => OPEN
      );

   -- ---------------------------------------------------------------------------------------------
   -- Instruction register
   -- ---------------------------------------------------------------------------------------------
   inst_reg_proc : process (SCLK, HRESET) is

      variable i : integer;

   begin

      if HRESET = '0' then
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
   din_reg_proc : process (SCLK, HRESET) is

      variable i : integer;

   begin

      if HRESET = '0' then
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
   dout_reg_proc : process (SCLK, HRESET) is

      variable i : integer;

   begin

      if HRESET = '0' then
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
            dout_reg <= mem(to_integer(unsigned(inst_reg(4 downto 0))));
         end if;
      end if;

   end process dout_reg_proc;

   -- Tri state buffer to connect multiple serial interfaces in parallel
   SDOUT <= dout_reg(15) and oe;
   OEN   <= oe;

   -- ---------------------------------------------------------------------------------------------
   -- Configuration memory
   -- ---------------------------------------------------------------------------------------------
   ram : process (SCLK, HRESET) is
   begin

      if SCLK'event and SCLK = '1' then
         if mem_we = '1' then
            mem(to_integer(unsigned(inst_reg(4 DOWNTO 0)))) <= din_reg(14 downto 0) & SDIN;
         end if;
      end if;

   end process ram;

   -- Construct data outputs to the filter

   l0 : for i in 0 to 15 generate
      di(i) <= mem(i);
   end generate l0;

end architecture nr_fircms_arch;
