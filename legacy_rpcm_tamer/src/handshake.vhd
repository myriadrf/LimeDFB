library ieee;
use ieee.std_logic_1164.all;

entity handshake is
   generic (
      g_DATA_WIDTH      : positive        := 32
   );
   port (
      SOURCE_RESET    : in    std_logic;
      SOURCE_CLOCK    : in    std_logic;
      SOURCE_DATA     : in    std_logic_vector(g_DATA_WIDTH - 1 downto 0);

      DEST_RESET      : in    std_logic;
      DEST_CLOCK      : in    std_logic;
      DEST_DATA       : out   std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      DEST_REQ        : in    std_logic;
      DEST_ACK        : out   std_logic
   );
end entity handshake;

architecture arch of handshake is

   -- Holding flops for bus at the request time
   signal source_holding   : std_logic_vector(SOURCE_DATA'range);

   -- Source req and ack signals
   signal source_req       : std_logic;
   signal source_ack       : std_logic;

   -- Synchronization signal for destination
   signal dest_ack_sync    : std_logic;

begin

   inst_sync_req : entity work.synchronizer
      generic map (
         g_RESET_LEVEL => '0'
      )
      port map (
         RESET => SOURCE_RESET,
         CLOCK => SOURCE_CLOCK,
         ASYNC => DEST_REQ,
         SYNC  => source_req
      );

   DEST_ACK <= dest_ack_sync;

   inst_sync_ack : entity work.synchronizer
      generic map (
         g_RESET_LEVEL => '0'
      )
      port map (
         RESET => DEST_RESET,
         CLOCK => DEST_CLOCK,
         ASYNC => source_ack,
         SYNC  => dest_ack_sync
      );

   DEST_DATA <= source_holding;

   grab_source : process (SOURCE_RESET, SOURCE_CLOCK) is

      variable prev_req : std_logic := '0';

   begin

      if (SOURCE_RESET = '1') then
         source_holding <= (others => '0');
         source_ack     <= '0';
         prev_req       := '0';
      elsif (rising_edge(SOURCE_CLOCK)) then
         if (prev_req = '0' and source_req = '1' and source_ack = '0') then
            source_holding <= SOURCE_DATA;
            source_ack     <= '1';
         elsif (source_req = '0' and source_ack = '1') then
            source_ack <= '0';
         end if;
         prev_req := source_req;
      end if;

   end process grab_source;

end architecture arch;

