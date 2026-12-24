-- ----------------------------------------------------------------------------
-- FILE:    csdm26x4.vhd
-- DESCRIPTION: 26-bit, 4-term conditional-signed adder (refactored)
--   Functionally equivalent to legacy csdm26x4; improved readability and
--   encourages arithmetic inference. Slices of sout update over 4 pipeline
--   stages to preserve original timing: [7:0] at stage B, [15:8] at C,
--   [23:16] at D, [25:24] at E. Active-low reset; en is clock enable.
-- ----------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity csdm26x4 is
   port (
      X0    : in    std_logic_vector(25 downto 0);
      X1    : in    std_logic_vector(25 downto 0);
      X2    : in    std_logic_vector(25 downto 0);
      X3    : in    std_logic_vector(25 downto 0);
      D1    : in    std_logic; -- if '1' then x1 is negated (two's complement)
      D2    : in    std_logic; -- if '1' then x2 is negated
      D3    : in    std_logic; -- if '1' then x3 is negated
      CLK   : in    std_logic;
      EN    : in    std_logic;
      RESET : in    std_logic; -- active-low
      SOUT  : out   std_logic_vector(25 downto 0)
   );
end entity csdm26x4;

architecture csdm26x4_arch of csdm26x4 is

   -- Extend to 28 bits during accumulation to avoid overflow; final result is modulo 2^26

   subtype st_u26 is unsigned(25 downto 0);

   subtype st_u28 is unsigned(27 downto 0);

   signal x0u      : st_u26;
   signal x1u      : st_u26;
   signal x2u      : st_u26;
   signal x3u      : st_u26;
   signal x1eff    : st_u26;
   signal x2eff    : st_u26;
   signal x3eff    : st_u26; -- two's complement if corresponding dN='1'

   signal sum_abcd : st_u28;
   signal sum_01   : st_u28;
   signal sum_23   : st_u28;

   -- Pipeline registers carrying the complete 26-bit result to preserve per-slice timing
   signal ra       : std_logic_vector(25 downto 0);
   signal rb       : std_logic_vector(25 downto 0);
   signal rc       : std_logic_vector(25 downto 0);
   signal rd       : std_logic_vector(25 downto 0);
   -- Prevent the synthesiser from optimising these registers away
   attribute dont_touch : string;
   attribute dont_touch of rA : signal is "TRUE";
   attribute dont_touch of rB : signal is "TRUE";
   attribute dont_touch of rC : signal is "TRUE";
   attribute dont_touch of rD : signal is "TRUE";

begin

   -- Cast inputs
   x0u <= unsigned(X0);
   x1u <= unsigned(X1);
   x2u <= unsigned(X2);
   x3u <= unsigned(X3);

   -- Conditional two's complement (negation) per original sign bits behavior
   x1eff <= x1u when D1 = '0' else
            (not x1u) + 1; -- (~x1)+1
   x2eff <= x2u when D2 = '0' else
            (not x2u) + 1;
   x3eff <= x3u when D3 = '0' else
            (not x3u) + 1;

   -- These two additions happen IN PARALLEL
   sum_01 <= st_u28("00" & x0u)   + st_u28("00" & x1eff);
   sum_23 <= st_u28("00" & x2eff) + st_u28("00" & x3eff);
   -- This is the final add.
   sum_abcd <= sum_01 + sum_23;

   -- LATCH A: capture full result for staged byte updates (preserves original pipeline depth)
   latcha : process (CLK, RESET) is
   begin

      if RESET = '0' then
         ra <= (others => '0');
      elsif rising_edge(CLK) then
         if EN = '1' then
            ra <= std_logic_vector(sum_abcd(25 downto 0));
         end if;
      end if;

   end process latcha;

   -- LATCH B: write lower byte, advance pipeline
   latchb : process (CLK, RESET) is
   begin

      if RESET = '0' then
         rb               <= (others => '0');
         SOUT(7 downto 0) <= (others => '0');
      elsif rising_edge(CLK) then
         if EN = '1' then
            rb               <= ra;
            SOUT(7 downto 0) <= ra(7 downto 0);
         end if;
      end if;

   end process latchb;

   -- LATCH C: write next byte, advance pipeline
   latchc : process (CLK, RESET) is
   begin

      if RESET = '0' then
         rc                <= (others => '0');
         SOUT(15 downto 8) <= (others => '0');
      elsif rising_edge(CLK) then
         if EN = '1' then
            rc                <= rb;
            SOUT(15 downto 8) <= rb(15 downto 8);
         end if;
      end if;

   end process latchc;

   -- LATCH D: write next byte, advance pipeline
   latchd : process (CLK, RESET) is
   begin

      if RESET = '0' then
         rd                 <= (others => '0');
         SOUT(23 downto 16) <= (others => '0');
      elsif rising_edge(CLK) then
         if EN = '1' then
            rd                 <= rc;
            SOUT(23 downto 16) <= rc(23 downto 16);
         end if;
      end if;

   end process latchd;

   -- LATCH E: write final two bits
   latche : process (CLK, RESET) is
   begin

      if RESET = '0' then
         SOUT(25 downto 24) <= (others => '0');
      elsif rising_edge(CLK) then
         if EN = '1' then
            SOUT(25 downto 24) <= rd(25 downto 24);
         end if;
      end if;

   end process latche;

end architecture csdm26x4_arch;
