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

library std;
use std.env.all;

entity mm_driver is
   port (
      MM_CLOCK        : in    std_logic;
      MM_RESET        : in    std_logic;
      MM_RD_REQ       : out   std_logic;
      MM_WR_REQ       : out   std_logic;
      MM_ADDR         : out   std_logic_vector(7 downto 0);
      MM_WR_DATA      : out   std_logic_vector(7 downto 0);
      MM_RD_DATA      : in    std_logic_vector(7 downto 0);
      MM_RD_DATAV     : in    std_logic;
      MM_WAIT_REQ     : in    std_logic;

      MM_IRQ          : in    std_logic;

      DAC_COUNT       : out   unsigned(15 downto 0);
      TCXO_CLOCK      : out   std_logic
   );
end entity mm_driver;

architecture arch of mm_driver is

   function half_clk_per (
      freq : real
   ) return time is
   begin
      return ((0.5 sec) / real(freq));
   end function half_clk_per;

   constant c_TCXO_START_FREQ    : real := 20.4e6;
   constant c_TCXO_TARGET_FREQ   : real := 38.4e6;
   constant c_TCXO_INCR_FREQ     : real := 1.0e6;

   -- constant PPS_1S_TARGET      : signed(63 downto 0) := to_signed(7, 64);
   -- constant PPS_10S_TARGET     : signed(63 downto 0) := to_signed(77, 64);
   -- constant PPS_100S_TARGET    : signed(63 downto 0) := to_signed(768, 64);
   --
   -- constant PPS_1S_MAX_ERROR   : signed(63 downto 0) := to_signed(1, 64);
   -- constant PPS_10S_MAX_ERROR  : signed(63 downto 0) := to_signed(5, 64);
   -- constant PPS_100S_MAX_ERROR : signed(63 downto 0) := to_signed(10, 64);

   constant c_PPS_1S_TARGET      : signed(63 downto 0) := x"0000_0000_0000_9600"; -- 12_2C00";
   constant c_PPS_10S_TARGET     : signed(63 downto 0) := x"0000_0000_0005_DC00"; -- B_B800";
   constant c_PPS_100S_TARGET    : signed(63 downto 0) := x"0000_0000_003A_9800"; -- 75_3000";

   constant c_PPS_1S_MAX_ERROR   : signed(63 downto 0) := to_signed(1, 64);
   constant c_PPS_10S_MAX_ERROR  : signed(63 downto 0) := to_signed(3, 64);
   constant c_PPS_100S_MAX_ERROR : signed(63 downto 0) := to_signed(38, 64);

   -- FSM States

   type t_FSM is (
      RESET_COUNTERS,
      START_COUNTERS,
      ENABLE_IRQS,
      WAIT_FOR_IRQ,
      READ_COUNTS,
      FREQ_ADJUST,
      HOLDOFF,
      TERMINATE_SIMULATION
   );

   type t_ERROR is record
      error : signed(63 downto 0);
   end record t_ERROR;

   -- State of internal signals

   type t_STATE is record
      state          : t_FSM;
      holdoff_count  : natural;
      pps_1s_count   : std_logic_vector(63 downto 0);
      pps_10s_count  : std_logic_vector(63 downto 0);
      pps_100s_count : std_logic_vector(63 downto 0);
      tcxo_half_per  : time;
      tcxo_freq      : real;
      pid_1s         : t_ERROR;
      pid_10s        : t_ERROR;
      pid_100s       : t_ERROR;
      dac            : unsigned(dac_count'range);
   end record t_STATE;

   constant c_RESET_VALUE        : t_STATE :=
   (
      state          => RESET_COUNTERS,
      holdoff_count  => 0,
      pps_1s_count   => (others => '-'),
      pps_10s_count  => (others => '-'),
      pps_100s_count => (others => '-'),
      tcxo_half_per  => half_clk_per(c_TCXO_START_FREQ),
      tcxo_freq      => c_TCXO_START_FREQ,
      pid_1s         => (error => (others => '0')),
      pid_10s        => (error => (others => '0')),
      pid_100s       => (error => (others => '0')),
      dac            => x"7FFF"
   );

   constant c_RESET_TIME         : natural := 50;
   constant c_DEAD_TIME          : natural := 1000;
   constant c_IRQ_TIMEOUT        : natural := 2 ** 30;                            -- 40000;

   constant c_PPS_CNT_1S_ADDR    : natural := 0 * 8;
   constant c_PPS_CNT_10S_ADDR   : natural := 1 * 8;
   constant c_PPS_CNT_100S_ADDR  : natural := 2 * 8;
   constant c_CONTROL_ADDR       : natural := 4 * 8;
   constant c_INTERRUPT_ADDR     : natural := 5 * 8;

   signal tcxo_clock_i           : std_logic := '1';

   signal current                : t_STATE := c_RESET_VALUE;
   signal future                 : t_STATE := c_RESET_VALUE;

begin

   tcxo_clock_i <= not tcxo_clock_i after current.tcxo_half_per;
   TCXO_CLOCK   <= tcxo_clock_i;

   sync_proc : process (MM_CLOCK, MM_RESET) is
   begin

      if (MM_RESET = '1') then
         current <= c_RESET_VALUE;
      elsif (rising_edge(MM_CLOCK)) then
         current <= future;
      end if;

   end process sync_proc;

   comb_proc : process (all) is

      variable pps_1s_error   : signed(63 downto 0) := (others => '0');
      variable pps_10s_error  : signed(63 downto 0) := (others => '0');
      variable pps_100s_error : signed(63 downto 0) := (others => '0');

   begin

      MM_RD_REQ  <= '0';
      MM_WR_REQ  <= '0';
      MM_ADDR    <= (others => '0');
      MM_WR_DATA <= (others => '0');

      DAC_COUNT <= current.dac;

      case (current.state) is

         when RESET_COUNTERS =>
            MM_WR_REQ            <= '1';
            MM_WR_DATA           <= x"07";
            MM_ADDR              <= std_logic_vector(to_unsigned(c_CONTROL_ADDR, MM_ADDR'length));
            future.holdoff_count <= 0;
            future.state         <= START_COUNTERS;

         when START_COUNTERS =>
            future.holdoff_count <= current.holdoff_count + 1;

            if (current.holdoff_count = c_RESET_TIME) then
               future.holdoff_count <= 0;
               MM_WR_REQ            <= '1';
               MM_WR_DATA           <= x"00";
               MM_ADDR              <= std_logic_vector(to_unsigned(c_CONTROL_ADDR, MM_ADDR'length));
               future.state         <= HOLDOFF;
            end if;

         when ENABLE_IRQS =>
            MM_WR_REQ    <= '1';
            MM_WR_DATA   <= x"01";
            MM_ADDR      <= std_logic_vector(to_unsigned(c_INTERRUPT_ADDR, MM_ADDR'length));
            future.state <= WAIT_FOR_IRQ;

         when WAIT_FOR_IRQ =>

            if (MM_IRQ = '1') then
               future.holdoff_count <= 0;
               MM_WR_REQ            <= '1';
               MM_WR_DATA           <= x"11"; -- clear the interrupt
               MM_ADDR              <= std_logic_vector(to_unsigned(c_INTERRUPT_ADDR, MM_ADDR'length));
               future.state         <= READ_COUNTS;
            else
               future.holdoff_count <= current.holdoff_count + 1;
               if (current.holdoff_count = c_IRQ_TIMEOUT) then
                  future.holdoff_count <= 0;
                  future.state         <= TERMINATE_SIMULATION;
               end if;
            end if;

         when READ_COUNTS =>
            future.holdoff_count <= current.holdoff_count + 1;
            MM_RD_REQ            <= '1';

            if (current.holdoff_count < 8) then
               MM_ADDR             <= std_logic_vector(to_unsigned(c_PPS_CNT_1S_ADDR + (current.holdoff_count mod 8), MM_ADDR'length));
               future.pps_1s_count <= MM_RD_DATA &
                                      current.pps_1s_count(current.pps_1s_count'left downto
                                                            current.pps_1s_count'right + MM_RD_DATA'length);
            elsif (current.holdoff_count < 16) then
               -- Need to shift in the last byte of data from previous count
               if (current.holdoff_count = 8) then
                  future.pps_1s_count <= MM_RD_DATA &
                                         current.pps_1s_count(current.pps_1s_count'left downto
                                                               current.pps_1s_count'right + MM_RD_DATA'length);
               end if;
               -- Also start capturing the next counter value
               MM_ADDR              <= std_logic_vector(to_unsigned(c_PPS_CNT_10S_ADDR + (current.holdoff_count mod 8), MM_ADDR'length));
               future.pps_10s_count <= MM_RD_DATA &
                                       current.pps_10s_count(current.pps_10s_count'left downto
                                                              current.pps_10s_count'right + MM_RD_DATA'length);
            elsif (current.holdoff_count < 24) then
               -- Need to shift in the last byte of data from previous count
               if (current.holdoff_count = 16) then
                  future.pps_10s_count <= MM_RD_DATA &
                                          current.pps_10s_count(current.pps_10s_count'left downto
                                                                 current.pps_10s_count'right + MM_RD_DATA'length);
               end if;
               -- Also start capturing the next counter value
               MM_ADDR               <= std_logic_vector(to_unsigned(c_PPS_CNT_100S_ADDR + (current.holdoff_count mod 8), MM_ADDR'length));
               future.pps_100s_count <= MM_RD_DATA &
                                        current.pps_100s_count(current.pps_100s_count'left downto
                                                                current.pps_100s_count'right + MM_RD_DATA'length);
            else
               -- Need to shift in the last byte of data from previous count
               if (current.holdoff_count = 24) then
                  future.pps_100s_count <= MM_RD_DATA &
                                           current.pps_100s_count(current.pps_100s_count'left downto
                                                                   current.pps_100s_count'right + MM_RD_DATA'length);
               end if;
               MM_RD_REQ            <= '0';
               future.holdoff_count <= 0;
               future.state         <= FREQ_ADJUST;
            end if;

         when FREQ_ADJUST =>

            -- Current error (only valid if the count is > 0)
            if (unsigned(current.pps_1s_count) /= to_unsigned(0, current.pps_1s_count'length)) then
               pps_1s_error := signed(current.pps_1s_count) - c_PPS_1S_TARGET;
            end if;

            if (unsigned(current.pps_10s_count) /= to_unsigned(0, current.pps_10s_count'length)) then
               pps_10s_error := signed(current.pps_10s_count) - c_PPS_10S_TARGET;
            end if;

            if (unsigned(current.pps_100s_count) /= to_unsigned(0, current.pps_100s_count'length)) then
               pps_100s_error := signed(current.pps_100s_count) - c_PPS_100S_TARGET;
            end if;

            -- Save current error off for next time "previous error"
            future.pid_1s.error   <= pps_1s_error;
            future.pid_10s.error  <= pps_10s_error;
            future.pid_100s.error <= pps_100s_error;

            if (abs(pps_1s_error) > c_PPS_1S_MAX_ERROR) then
               if (pps_1s_error < 0) then     -- too slow, increase DAC
                  future.dac <= current.dac + to_unsigned(1024, current.dac'length);
               else                           -- too fast, lower the DAC
                  future.dac <= current.dac - to_unsigned(1024, current.dac'length);
               end if;
            elsif (abs(pps_10s_error) > c_PPS_10S_MAX_ERROR) then
               if (pps_10s_error < 0) then    -- too slow, increase DAC
                  future.dac <= current.dac + to_unsigned(512, current.dac'length);
               else                           -- too fast, lower the DAC
                  future.dac <= current.dac - to_unsigned(512, current.dac'length);
               end if;
            elsif (abs(pps_100s_error) > c_PPS_100S_MAX_ERROR) then
               if (pps_100s_error < 0) then   -- too slow, increase DAC
                  future.dac <= current.dac + to_unsigned(128, current.dac'length);
               else                           -- too fast, lower the DAC
                  future.dac <= current.dac - to_unsigned(128, current.dac'length);
               end if;
            end if;

            future.tcxo_half_per <= half_clk_per(current.tcxo_freq + c_TCXO_INCR_FREQ);
            future.tcxo_freq     <= current.tcxo_freq + c_TCXO_INCR_FREQ;
            future.state         <= HOLDOFF;

         when HOLDOFF =>
            future.holdoff_count <= current.holdoff_count + 1;

            if (current.holdoff_count = c_DEAD_TIME) then
               future.holdoff_count <= 0;
               future.state         <= ENABLE_IRQS;
            end if;

         when TERMINATE_SIMULATION =>
            stop(0);
            null;

      end case;

   end process comb_proc;

end architecture arch;
