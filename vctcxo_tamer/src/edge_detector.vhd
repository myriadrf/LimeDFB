-- Copyright (c) 2017 Nuand LLC
--
-- This program is free software: you can redistribute it and/or modify
-- it under the terms of the GNU Affero General Public License as
-- published by the Free Software Foundation, either version 3 of the
-- License, or (at your option) any later version.
--
-- This program is distributed in the hope that it will be useful,
-- but WITHOUT ANY WARRANTY; without even the implied warranty of
-- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
-- GNU Affero General Public License for more details.
--
-- You should have received a copy of the GNU Affero General Public License
-- along with this program.  If not, see <http://www.gnu.org/licenses/>.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity edge_detector is
   generic (
      g_EDGE_RISE  : std_logic;
      g_EDGE_FALL  : std_logic;
      g_NUM_PULSES : positive range 1 to 1023 := 2
   );
   port (
      CLOCK      : in    std_logic;
      RESET      : in    std_logic;
      SYNC_IN    : in    std_logic;
      PULSE_OUT  : out   std_logic
   );
end entity edge_detector;

architecture arch of edge_detector is

   signal pulses : std_logic_vector(g_NUM_PULSES - 1 downto 0);

begin

   pulses_proc : process (CLOCK) is
   begin

      if (rising_edge(CLOCK)) then
         if (RESET = '1') then
            pulses    <= (others => SYNC_IN);
            PULSE_OUT <= '0';
         else
            pulses <= SYNC_IN & pulses(g_NUM_PULSES - 1 downto 1);

            if (g_EDGE_RISE = '1' and pulses(1 downto 0) = "10") then
               PULSE_OUT <= '1';
            elsif (g_EDGE_FALL = '1' and pulses(1 downto 0) = "01") then
               PULSE_OUT <= '1';
            else
               PULSE_OUT <= '0';
            end if;
         end if;
      end if;

   end process pulses_proc;

end architecture arch;
