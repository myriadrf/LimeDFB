-- ----------------------------------------------------------------------------
-- FILE:   txiq_tst_ptrn.vhd
-- DESCRIPTION:  Creates test samples for tx IQ in DDR mode
-- DATE:  Jan 27, 2016
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity txiq_tst_ptrn is
   generic (
      g_DIQ_WIDTH   : integer := 12
   );
   port (
      CLK      : in    std_logic;
      RESET_N  : in    std_logic;
      FIDM     : in    std_logic; -- External Frame ID mode. Frame start at fsync = 0, when 0. Frame start at fsync = 1, when 1.
      PTRN_I   : in    std_logic_vector(15 downto 0);
      PTRN_Q   : in    std_logic_vector(15 downto 0);

      DIQ_H    : out   std_logic_vector(g_DIQ_WIDTH downto 0);
      DIQ_L    : out   std_logic_vector(g_DIQ_WIDTH downto 0)
   );
end entity txiq_tst_ptrn;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of txiq_tst_ptrn is

   -- declare signals,  components here
   signal fidm_sync   : std_logic;
   signal fsync_int   : std_logic;
   signal fsync_ext   : std_logic;
   signal ptrn_h      : std_logic_vector(15 downto 0);
   signal ptrn_l      : std_logic_vector(15 downto 0);
   signal ptrn_i_sync : std_logic_vector(15 downto 0);
   signal ptrn_q_sync : std_logic_vector(15 downto 0);

begin

   -- Synch registers
   inst_sync_reg0 : entity work.sync_reg
      port map (
         CLK      => CLK,
         RESET_N  => '1',
         ASYNC_IN => FIDM,
         SYNC_OUT => fidm_sync
      );

   inst_bus_sync_reg0 : entity work.bus_sync_reg
      generic map (
         g_BUS_WIDTH => 16
      )
      port map (
         CLK      => CLK,
         RESET_N  => '1',
         ASYNC_IN => PTRN_I,
         SYNC_OUT => ptrn_i_sync
      );

   inst_bus_sync_reg1 : entity work.bus_sync_reg
      generic map (
         g_BUS_WIDTH => 16
      )
      port map (
         CLK      => CLK,
         RESET_N  => '1',
         ASYNC_IN => PTRN_Q,
         SYNC_OUT => ptrn_q_sync
      );

   ----Test pattern
   -- ptrn_h <= x"AAAA"; --I
   -- ptrn_l <= X"5555"; --Q

   ptrn_h <= ptrn_i_sync; -- I
   ptrn_l <= ptrn_q_sync; -- Q

   fsync_gen : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         fsync_int <= '1';
      elsif (CLK'event and CLK = '1') then
         fsync_int <= not fsync_int;
      end if;

   end process fsync_gen;

   fsync_ext <= fsync_int when fidm_sync = '1' else
                NOT fsync_int;

   diq_h(g_DIQ_WIDTH) <= fsync_ext;
   diq_l(g_DIQ_WIDTH) <= fsync_ext;

   diq_h(g_DIQ_WIDTH - 1 downto 0) <= ptrn_h(g_DIQ_WIDTH - 1 downto 0);
   diq_l(g_DIQ_WIDTH - 1 downto 0) <= ptrn_l(g_DIQ_WIDTH - 1 downto 0);

end architecture arch;





