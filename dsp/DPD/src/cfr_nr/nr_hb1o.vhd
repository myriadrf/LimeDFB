
-- ----------------------------------------------------------------------------
-- FILE:   hb1o.vhd
-- DESCRIPTION:  Odd part of HB1 filter. It is pure delay with the
--    following filtering function: H(z) = z^-14. 11 extra
--    delays are introduced in H(z) in order to compensate
--    for the delays used to pipeline CSE calculator, CSD multipliers,
--    tap adders and saturation logic. Therefore, final filter
--    implements H(z) = z^-25.
-- DATE:  July 26, 2001
-- AUTHOR(s):  Microelectronic Centre Design Team
--    MUMEC
--    Bounds Green Road
--    N11 2NQ London
-- REVISIONS:
-- ----------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity nr_hb1o is
   port (
      X     : in    std_logic_vector(24 downto 0); -- Input signal
      CLK   : in    std_logic;                     -- Clock and reset
      EN    : in    std_logic;
      RESET : in    std_logic;
      Y     : out   std_logic_vector(24 downto 0)  -- Output signal
   );
end entity nr_hb1o;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture hb1o_arch of nr_hb1o is

   -- Delayed input samples
   signal x1  : std_logic_vector(24 downto 0);
   signal x2  : std_logic_vector(24 downto 0);
   signal x3  : std_logic_vector(24 downto 0);
   signal x4  : std_logic_vector(24 downto 0);
   signal x5  : std_logic_vector(24 downto 0);
   signal x6  : std_logic_vector(24 downto 0);
   signal x7  : std_logic_vector(24 downto 0);
   signal x8  : std_logic_vector(24 downto 0);
   signal x9  : std_logic_vector(24 downto 0);
   signal x10 : std_logic_vector(24 downto 0);
   signal x11 : std_logic_vector(24 downto 0);
   signal x12 : std_logic_vector(24 downto 0);
   signal x13 : std_logic_vector(24 downto 0);
   signal x14 : std_logic_vector(24 downto 0);
   signal x15 : std_logic_vector(24 downto 0);
   signal x16 : std_logic_vector(24 downto 0);
   signal x17 : std_logic_vector(24 downto 0);
   signal x18 : std_logic_vector(24 downto 0);
   signal x19 : std_logic_vector(24 downto 0);
   signal x20 : std_logic_vector(24 downto 0);
   signal x21 : std_logic_vector(24 downto 0);
   signal x22 : std_logic_vector(24 downto 0);
   signal x23 : std_logic_vector(24 downto 0);
   signal x24 : std_logic_vector(24 downto 0);
   signal x25 : std_logic_vector(24 downto 0);
   signal x26 : std_logic_vector(24 downto 0);
   signal x27 : std_logic_vector(24 downto 0);
   signal x28 : std_logic_vector(24 downto 0);

begin

   -- Delay line
   delay : process (CLK) is  -- , reset
   begin

      --    IF reset = '0' THEN
      --      x1 <= (OTHERS => '0');
      --      x2 <= (OTHERS => '0');
      --      x3 <= (OTHERS => '0');
      --      x4 <= (OTHERS => '0');
      --      x5 <= (OTHERS => '0');
      --      x6 <= (OTHERS => '0');
      --      x7 <= (OTHERS => '0');
      --      x8 <= (OTHERS => '0');
      --      x9 <= (OTHERS => '0');
      --      x10 <= (OTHERS => '0');
      --      x11 <= (OTHERS => '0');
      --      x12 <= (OTHERS => '0');
      --      x13 <= (OTHERS => '0');
      --      x14 <= (OTHERS => '0');
      --      x15 <= (OTHERS => '0');
      --      x16 <= (OTHERS => '0');
      --      x17 <= (OTHERS => '0');
      --      x18 <= (OTHERS => '0');
      --      x19 <= (OTHERS => '0');
      --      x20 <= (OTHERS => '0');
      --      x21 <= (OTHERS => '0');
      --      x22 <= (OTHERS => '0');
      --      x23 <= (OTHERS => '0');
      --      x24 <= (OTHERS => '0');
      --      x21 <= (OTHERS => '0');
      --      x22 <= (OTHERS => '0');
      --      x23 <= (OTHERS => '0');
      --      x24 <= (OTHERS => '0');
      --      x25 <= (OTHERS => '0');
      --      x26 <= (OTHERS => '0');
      --      x27 <= (OTHERS => '0');
      --      x28 <= (OTHERS => '0');
      --      y <= (OTHERS => '0');
      --      els
      if CLK'event and CLK = '1' then
         if EN = '1' then
            x1  <= X;
            x2  <= x1;
            x3  <= x2;
            x4  <= x3;
            x5  <= x4;
            x6  <= x5;
            x7  <= x6;
            x8  <= x7;
            x9  <= x8;
            x10 <= x9;
            x11 <= x10;
            x12 <= x11;
            x13 <= x12;
            x14 <= x13;
            x15 <= x14;
            x16 <= x15;
            x17 <= x16;
            x18 <= x17;
            x19 <= x18;
            x20 <= x19;
            x21 <= x20;
            x22 <= x21;
            x23 <= x22;
            x24 <= x23;
            x25 <= x24;
            x26 <= x25;
            x27 <= x26;
            x28 <= x27;
            -- y <= x24;
            Y <= x28;
         end if;
      end if;

   end process delay;

end architecture hb1o_arch;
