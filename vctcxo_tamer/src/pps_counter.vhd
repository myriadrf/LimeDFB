-- From Altera Solution ID rd05312011_49, need the following for Qsys to use VHDL 2008:
-- altera vhdl_input_version vhdl_2008

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- -----------------------------------------------------------------------------
-- Entity:      pps_counter
-- Standard:    VHDL-2008
-- Description: Counts number of VCTCXO clock cycles that have occurred between
--              the specified number of 1PPS pulses. The count is output
--              in the system clock domain along with a valid signal.
-- -----------------------------------------------------------------------------

entity pps_counter is
   generic (
      g_COUNT_WIDTH  : positive := 64;
      g_PPS_PULSES   : positive range 1 to 1023
   );
   port (
      -- System-synchronous signals
      SYS_CLOCK    : in    std_logic;
      SYS_RESET    : in    std_logic;
      SYS_COUNT    : out   signed(g_COUNT_WIDTH - 1 downto 0);
      SYS_COUNT_V  : out   std_logic;

      -- Measurement signals
      VCTCXO_CLOCK : in    std_logic;
      VCTCXO_RESET : in    std_logic;
      VCTCXO_PPS   : in    std_logic
   );
end entity pps_counter;

architecture arch of pps_counter is

   -- FSM States

   type t_FSM is (
      IDLE,
      INCREMENT,
      HANDSHAKE_REQ
   );

   -- State of internal signals

   type t_STATE is record
      state        : t_FSM;
      pps_count    : natural range 0 to 1023;
      handshake_d  : signed(g_COUNT_WIDTH - 1 downto 0);
      handshake_dv : std_logic;
   end record t_STATE;

   constant c_RESET_VALUE    : t_STATE :=
   (
      state        => IDLE,
      pps_count    => 0,
      handshake_d  => (others => '-'),
      handshake_dv => '0'
   );

   signal current            : t_STATE;
   signal future             : t_STATE;

   -- System clock domain
   signal sys_hs_req         : std_logic := '0';
   signal sys_hs_ack         : std_logic := '0';

   -- VCTCXO clock domain
   signal vctcxo_reset_hold  : std_logic := '1';
   signal vctcxo_hs_ack      : std_logic := '0';

begin

   -- Counter reset control process. When the counter is reset, it may have
   -- been because of a trim DAC retune. Need to keep the counter FSM in reset
   -- for a period of time to allow the trim DAC to settle into its new value.
   -- A retune takes about 800 us for a full swing transition. Using the VCTCXO
   -- clock here because it's slower (easier to meet timing, fewer counter
   -- bits), and the change in precision during a retune doesn't matter here.
   reset_proc : process (VCTCXO_CLOCK, VCTCXO_RESET) is

      -- Number of VCTCXO clock cycles before releasing the counter reset.
      -- A 15-bit counter starting at 0x7FFF will take ~850 us at 38.4 MHz.
      variable rst_cnt_v : unsigned(14 downto 0) := (others => '1');

   begin

      if (VCTCXO_RESET = '1') then
         rst_cnt_v         := (others => '1');
         vctcxo_reset_hold <= '1';
      elsif (rising_edge(VCTCXO_CLOCK)) then
         if (rst_cnt_v /= 0) then
            rst_cnt_v         := rst_cnt_v - 1;
            vctcxo_reset_hold <= '1';
         else
            vctcxo_reset_hold <= '0';
         end if;
      end if;

   end process reset_proc;

   sync_proc : process (VCTCXO_CLOCK, vctcxo_reset_hold) is
   begin

      if (vctcxo_reset_hold = '1') then
         current <= c_RESET_VALUE;
      elsif (rising_edge(VCTCXO_CLOCK)) then
         current <= future;
      end if;

   end process sync_proc;

   comb_proc : process (all) is
   begin

      -- Next state defaults
      future              <= current;
      future.handshake_dv <= '0';

      case (current.state) is

         when IDLE =>
            future.handshake_d <= (others => '0');
            future.pps_count   <= 0;

            if (VCTCXO_PPS = '1') then
               future.state <= INCREMENT;
            end if;

         when INCREMENT =>

            if (VCTCXO_PPS = '1') then
               future.pps_count <= current.pps_count + 1;
            end if;

            if (current.pps_count < g_PPS_PULSES) then
               future.handshake_d <= current.handshake_d + 1;
            else
               future.handshake_dv <= '1';
               future.state        <= HANDSHAKE_REQ;
            end if;

         when HANDSHAKE_REQ =>
            future.handshake_dv <= '1';

            if (vctcxo_hs_ack = '1') then
               future.handshake_dv <= '0';
               future.state        <= IDLE;
            end if;

      end case;

   end process comb_proc;

   -- Bring the handshake ack into VCTCXO clock domain
   inst_sync_hs_ack : entity work.synchronizer
      generic map (
         g_RESET_LEVEL => '0'
      )
      port map (
         RESET => VCTCXO_RESET,
         CLOCK => VCTCXO_CLOCK,
         ASYNC => sys_hs_ack,
         SYNC  => vctcxo_hs_ack
      );

   -- Bring the handshake req into System clock domain
   inst_sync_hs_req : entity work.synchronizer
      generic map (
         g_RESET_LEVEL => '0'
      )
      port map (
         RESET => SYS_RESET,
         CLOCK => SYS_CLOCK,
         ASYNC => current.handshake_dv,
         SYNC  => sys_hs_req
      );

   -- Use handshaking to get the clock count value into the system clock domain
   inst_handshake : entity work.handshake
      generic map (
         g_DATA_WIDTH => g_COUNT_WIDTH
      )
      port map (
         SOURCE_RESET      => vctcxo_reset_hold,
         SOURCE_CLOCK      => VCTCXO_CLOCK,
         SOURCE_DATA       => std_logic_vector(current.handshake_d),
         DEST_RESET        => SYS_RESET,
         DEST_CLOCK        => SYS_CLOCK,
         SIGNED(dest_data) => SYS_COUNT,
         DEST_REQ          => sys_hs_req,
         DEST_ACK          => sys_hs_ack
      );

   -- Generate a single-cycle 'count valid' pulse
   inst_edge_detector_count_v : entity work.edge_detector
      generic map (
         g_EDGE_RISE => '1',
         g_EDGE_FALL => '0'
      )
      port map (
         CLOCK     => SYS_CLOCK,
         RESET     => SYS_RESET,
         SYNC_IN   => sys_hs_ack,
         PULSE_OUT => SYS_COUNT_V
      );

end architecture arch;
