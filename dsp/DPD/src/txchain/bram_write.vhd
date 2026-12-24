library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.std_logic_unsigned.all;

entity bram_write is
   generic (
      g_DATA_WIDTH : natural := 128; -- Data bus width
      g_ADDR_WIDTH : natural := 15   -- Address bus width (for 1024 locations)
   );
   port (
      CLK         : in    std_logic; -- 491.52 MHz
      RESET_N     : in    std_logic;
      START_WRITE : in    std_logic; -- start active high
      FULL        : out   std_logic;

      -- data ports
      XPI         : in    std_logic_vector(15 downto 0);
      XPQ         : in    std_logic_vector(15 downto 0);
      YPI         : in    std_logic_vector(15 downto 0);
      YPQ         : in    std_logic_vector(15 downto 0);
      XI          : in    std_logic_vector(15 downto 0);
      XQ          : in    std_logic_vector(15 downto 0);

      -- memory control ports
      WEB         : out   std_logic; -- Write enable
      ENB         : out   std_logic; -- Memory enable
      ADDRB       : out   std_logic_vector(g_ADDR_WIDTH - 1 downto 0);
      DOUTB       : out   std_logic_vector(g_DATA_WIDTH - 1 downto 0)
   );
end entity bram_write;

architecture behavioral of bram_write is

   constant c_ADDR_MAX                    : std_logic_vector(g_ADDR_WIDTH - 1 downto 0) := (others => '1');
   signal   start_write_f, start_write_ff : std_logic;
   signal   addrb_1                       : std_logic_vector(g_ADDR_WIDTH - 1 downto 0);

begin

   ADDRB <= addrb_1;

   addrb_1_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         addrb_1       <= (others => '0');
         start_write_f <= '0';
         WEB           <= '0';
         ENB           <= '0';
         FULL          <= '0';
      elsif CLK'event and CLK = '1' then
         start_write_f  <= START_WRITE;
         start_write_ff <= start_write_f;

         if ((start_write_f = '1') and (start_write_ff = '0')) then -- the rising edge
            addrb_1 <= (others => '0');
            WEB     <= '1';
            ENB     <= '1';
            FULL    <= '0';
         elsif (addrb_1 = c_ADDR_MAX) then                          -- the end
            WEB  <= '0';
            ENB  <= '0';
            FULL <= '1';
         else
            WEB     <= '1';
            ENB     <= '1';
            FULL    <= '0';
            addrb_1 <= addrb_1 + 1;
         end if;
      end if;

   end process addrb_1_proc;

   doutb_proc : process (CLK) is
   begin

      if CLK'event and CLK = '1' then
         DOUTB(15 downto 0)   <= XPI;
         DOUTB(31 downto 16)  <= XPQ;
         DOUTB(47 downto 32)  <= YPI;
         DOUTB(63 downto 48)  <= YPQ;
         DOUTB(79 downto 64)  <= XI;
         DOUTB(95 downto 80)  <= XQ;
         DOUTB(127 downto 96) <= (others => '0');
      end if;

   end process doutb_proc;

end architecture behavioral;

