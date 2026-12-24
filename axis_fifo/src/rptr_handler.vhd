library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity rptr_handler is
   generic (
      g_PTR_WIDTH : positive := 3
   );
   port (
      RCLK        : in    std_logic;
      RRST_N      : in    std_logic;
      R_EN        : in    std_logic;
      G_WPTR_SYNC : in    std_logic_vector(g_PTR_WIDTH downto 0);
      B_RPTR      : out   std_logic_vector(g_PTR_WIDTH downto 0);
      G_RPTR      : out   std_logic_vector(g_PTR_WIDTH downto 0);
      USEDW       : out   std_logic_vector(g_PTR_WIDTH downto 0);
      EMPTY       : out   std_logic
   );
end entity rptr_handler;

architecture behavioral of rptr_handler is

   -- Internal signals
   signal b_rptr_next  : std_logic_vector(g_PTR_WIDTH downto 0);
   signal g_rptr_next  : std_logic_vector(g_PTR_WIDTH downto 0);
   signal b_wptr_sync  : std_logic_vector(g_PTR_WIDTH downto 0);
   signal rempty       : std_logic;
   signal add          : std_logic_vector(0 downto 0);

   -- Function gray2bin

   function gray2bin (
      gray : std_logic_vector(g_PTR_WIDTH downto 0)
   ) return std_logic_vector is
      variable bin : std_logic_vector(g_PTR_WIDTH downto 0);
   begin
      bin(g_PTR_WIDTH) := gray(g_PTR_WIDTH);
      for i in g_PTR_WIDTH - 1 downto 0 loop
         bin(i) := bin(i + 1) xor gray(i);
      end loop;
      return bin;
   end function gray2bin;

begin

   -- Concurrent assignments
   add(0)      <= R_EN and not EMPTY;
   b_rptr_next <= std_logic_vector(unsigned(B_RPTR) + unsigned(add));
   g_rptr_next <= std_logic_vector(shift_right(unsigned(b_rptr_next), 1) xor unsigned(b_rptr_next));
   rempty      <= '1' when (G_WPTR_SYNC = g_rptr_next) else
                  '0';
   USEDW       <= std_logic_vector(unsigned(b_wptr_sync) - unsigned(B_RPTR));

   -- Synchronous logic (processes)
   b_wptr_sync_proc : process (RCLK, RRST_N) is
   begin

      if RRST_N = '0' then
         b_wptr_sync <= (others => '0');
      elsif rising_edge(RCLK) then
         b_wptr_sync <= gray2bin(G_WPTR_SYNC);
      end if;

   end process b_wptr_sync_proc;

   b_rptr_proc : process (RCLK, RRST_N) is
   begin

      if RRST_N = '0' then
         B_RPTR <= (others => '0');
         G_RPTR <= (others => '0');
      elsif rising_edge(RCLK) then
         B_RPTR <= b_rptr_next;
         G_RPTR <= g_rptr_next;
      end if;

   end process b_rptr_proc;

   empty_proc : process (RCLK, RRST_N) is
   begin

      if RRST_N = '0' then
         EMPTY <= '1';  -- Note: Initial value is '1' in reset for empty
      elsif rising_edge(RCLK) then
         EMPTY <= rempty;
      end if;

   end process empty_proc;

end architecture behavioral;
