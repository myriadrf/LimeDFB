-- Copyright (c) 2015 Nuand LLC
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
--
-- The above copyright notice and this permission notice shall be included in
-- all copies or substantial portions of the Software.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
-- THE SOFTWARE.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity dac161s055_model is
   generic (
      -- Defaults chosen to match bladerf.pdf
      g_DAC_WIDTH       : positive := 16;
      g_VREF            : real     := 2.5;
      g_MZB             : boolean  := true; -- power on mid-scale?
      g_DIRECT_CONTROL  : boolean  := true
   );
   port (
      -- SPI Control interface
      -- sclk            : in  std_logic;
      -- sen             : in  std_logic;
      -- sdi             : in  std_logic;
      -- sdo             : out std_logic;

      -- Direct control interface
      DAC_COUNT       : in    unsigned(g_DAC_WIDTH - 1 downto 0);
      LDACB           : in    std_logic := '0';

      -- Analog output
      VOUT            : out   real
   );
end entity dac161s055_model;

architecture arch of dac161s055_model is

   constant c_DAC_MID_SCALE   : unsigned(g_DAC_WIDTH - 1 downto 0) :=
                                                                      to_unsigned(((2 ** (g_DAC_WIDTH)) / 2) - 1, g_DAC_WIDTH);

   constant c_DAC_LSB_VOLTAGE : real := ((g_VREF) / real(2 ** g_DAC_WIDTH));

   -- Given a DAC value, get the analog output voltage

   function get_voltage (
      dac : unsigned
   ) return real is
   begin
      return (real(to_integer(dac)) * c_DAC_LSB_VOLTAGE);
   end function get_voltage;

   -- FSM States
   -- type fsm_t is (     );

   -- State of internal signals
   -- type state_t is record
   --    state           : fsm_t;
   -- end record;

   -- constant RESET_VALUE : state_t := (
   --    state           => RESET_COUNTERS,
   -- );

   -- signal   current           : state_t := RESET_VALUE;
   -- signal   future            : state_t := RESET_VALUE;

   signal powered_up          : boolean := false;

begin

   dac_guts : if(g_DIRECT_CONTROL = true) generate

      comb_proc : process (all) is
      begin

         if (powered_up = false) then
            -- Power-up voltage output
            if (g_MZB) then
               VOUT <= get_voltage(c_DAC_MID_SCALE);
            else
               VOUT <= 0.0;
            end if;
            powered_up <= true;
         end if;

         if (LDACB = '0') then
            VOUT <= get_voltage(DAC_COUNT);
         end if;

      end process comb_proc;

   end generate dac_guts;

end architecture arch;
