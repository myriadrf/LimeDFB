-- ----------------------------------------------------------------------------
-- FILE:        bcla2.vhd
-- DESCRIPTION:  2 bit Binary Carry Look Ahead (BCLA) adder
-- DATE:        Feb 26, 2001
-- AUTHOR(s):   Microelectronic Centre Design Team
--              MUMEC
--              Bounds Green Road
--              N11 2NQ London
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

-- ----------------------------------------------------------------------------
-- Entity declaration:
-- ------------------------------------ ---------------------------------------

entity bcla2 is
   port (
      A    : in    std_logic_vector (1 downto 0);
      B    : in    std_logic_vector (1 downto 0);
      CIN  : in    std_logic;

      S    :    buffer std_logic_vector (1 downto 0);
      COUT : buffer std_logic
   );
end entity bcla2;

-- ----------------------------------------------------------------------------
-- Architecture definition:
-- ----------------------------------------------------------------------------

architecture bcla2_arch of bcla2 is

   signal g0       : std_logic;
   signal p0       : std_logic;
   signal g1       : std_logic;
   signal p1       : std_logic;
   signal g10, p10 : std_logic;
   signal c1       : std_logic;

begin

   -- Blocks fadder1b_gp:
   s(0) <= A(0) xor B(0) xor CIN;
   g0   <= A(0) and B(0);
   p0   <= A(0) or  B(0);

   s(1) <= A(1) xor B(1) xor c1;
   g1   <= A(1) and B(1);
   p1   <= A(1) or  B(1);

   -- BCLA block:
   c1  <= g0 or  (p0 and CIN);
   g10 <= g1 or  (p1 and g0);
   p10 <= p1 and p0;

   -- Carry out block:
   COUT <= g10 or (p10 and CIN);

end architecture bcla2_arch;
