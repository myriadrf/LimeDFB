library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;  -- For unsigned/signed operations if needed, and shift

entity wptr_handler is
   generic (
      g_PTR_WIDTH : positive := 3 -- Parameter PTR_WIDTH with default 3
   );
   port (
      WCLK        : in    std_logic;
      WRST_N      : in    std_logic;
      W_EN        : in    std_logic;
      G_RPTR_SYNC : in    std_logic_vector(g_PTR_WIDTH downto 0);
      B_WPTR      : out   std_logic_vector(g_PTR_WIDTH downto 0);
      G_WPTR      : out   std_logic_vector(g_PTR_WIDTH downto 0);
      USEDW       : out   std_logic_vector(g_PTR_WIDTH downto 0);
      FULL        : out   std_logic
   );
end entity wptr_handler;

architecture behavioral of wptr_handler is

   -- Internal signals - similar to 'reg' declarations in SystemVerilog
   signal b_wptr_next  : std_logic_vector(g_PTR_WIDTH downto 0);
   signal g_wptr_next  : std_logic_vector(g_PTR_WIDTH downto 0);
   signal b_rptr_sync  : std_logic_vector(g_PTR_WIDTH downto 0);
   signal wrap_around  : std_logic; -- Although not directly used in final assign, kept for original intent. Can be removed if confirmed unused.
   signal wfull        : std_logic;
   signal add          : std_logic_vector(0 downto 0);

   -- Function gray2bin - VHDL function equivalent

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

   add(0) <= W_EN and not FULL;
   -- Concurrent assignments - equivalent to 'assign' statements
   b_wptr_next <= std_logic_vector(unsigned(B_WPTR) + unsigned(add));                                -- Addition needs type conversion
   g_wptr_next <= std_logic_vector(shift_right(unsigned(b_wptr_next), 1) xor unsigned(b_wptr_next)); -- Shift and XOR, type conversion for unsigned
   wfull       <= '1' when (g_wptr_next = std_logic_vector(not(unsigned(G_RPTR_SYNC(g_PTR_WIDTH downto g_PTR_WIDTH - 1))) & unsigned(G_RPTR_SYNC(g_PTR_WIDTH - 2 downto 0)))) else
                  '0';
   USEDW       <= std_logic_vector(unsigned(B_WPTR) - unsigned(b_rptr_sync));                        -- Subtraction needs type conversion

   -- Synchronous logic (processes) - equivalent to 'always' blocks
   b_rptr_sync_proc : process (WCLK, WRST_N) is
   begin

      if WRST_N = '0' then
         b_rptr_sync <= (others => '0'); -- Reset to 0
      elsif rising_edge(WCLK) then
         b_rptr_sync <= gray2bin(G_RPTR_SYNC);
      end if;

   end process b_rptr_sync_proc;

   b_wptr_proc : process (WCLK, WRST_N) is
   begin

      if WRST_N = '0' then
         B_WPTR <= (others => '0');
         G_WPTR <= (others => '0');
      elsif rising_edge(WCLK) then
         B_WPTR <= b_wptr_next;
         G_WPTR <= g_wptr_next;
      end if;

   end process b_wptr_proc;

   full_proc : process (WCLK, WRST_N) is
   begin

      if WRST_N = '0' then
         FULL <= '0';
      elsif rising_edge(WCLK) then
         FULL <= wfull;
      end if;

   end process full_proc;

end architecture behavioral;
