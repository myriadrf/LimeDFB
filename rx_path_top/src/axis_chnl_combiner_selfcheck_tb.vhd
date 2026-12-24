-- ----------------------------------------------------------------------------
-- FILE:          axis_chnl_combiner_selfcheck_tb.vhd
-- DESCRIPTION:   Check 4 x 32-bit channel packing and AXI Stream handshakes.
--                Run with ../sim/run_combiner.sh using GHDL and VHDL-2008.
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity axis_chnl_combiner_selfcheck_tb is
   generic (
      g_FIXED_MASK   : integer range -1 to 15 := -1; -- -1 selects random masks
      g_TEST_CYCLES  : positive               := 20000;
      g_RANDOM_SEED  : positive               := 294;
      g_BACKPRESSURE : boolean                := true
   );
end entity axis_chnl_combiner_selfcheck_tb;

architecture sim of axis_chnl_combiner_selfcheck_tb is

   constant c_CLK_PERIOD   : time     := 8 ns;
   constant c_DRAIN_CYCLES : positive := 50;
   constant c_CAPACITY     : positive := 16; -- 32-bit samples

   signal clk              : std_logic                      := '0';
   signal reset_n          : std_logic                      := '0';
   signal s_axis_tdata     : std_logic_vector(127 downto 0) := (others => '0');
   signal s_axis_tuser     : std_logic_vector(3 downto 0)   := (others => '0');
   signal s_axis_tvalid    : std_logic                      := '0';
   signal s_axis_tready    : std_logic;
   signal m_axis_tdata     : std_logic_vector(127 downto 0);
   signal m_axis_tvalid    : std_logic;
   signal m_axis_tready    : std_logic                      := '0';
   signal stimulus_done    : boolean                        := false;

begin

   clk     <= not clk after c_CLK_PERIOD / 2;
   reset_n <= '1' after 3 * c_CLK_PERIOD;

   dut : entity work.axis_chnl_combiner
      port map (
         ACLK                => clk,
         ARESETN             => reset_n,
         S_AXIS_TDATA        => s_axis_tdata,
         S_AXIS_TKEEP        => x"FFFF",
         S_AXIS_TUSER        => s_axis_tuser,
         S_AXIS_TLAST        => '0',
         S_AXIS_TVALID       => s_axis_tvalid,
         S_AXIS_TREADY       => s_axis_tready,
         M_AXIS_TDATA        => m_axis_tdata,
         M_AXIS_TKEEP        => open,
         M_AXIS_TLAST        => open,
         M_AXIS_TVALID       => m_axis_tvalid,
         M_AXIS_TREADY       => m_axis_tready,
         DEBUG_WRITE_POINTER => open,
         DEBUG_READ_POINTER  => open,
         DEBUG_WRUSEDW       => open,
         DEBUG_PIPELINE_EN   => open
      );

   -- One random stream keeps the sequence of input gaps, masks and stalls
   -- reproducible for a given seed. Fixed masks exercise continuous input.
   stimulus_proc : process is

      variable seed1       : positive := g_RANDOM_SEED;
      variable seed2       : positive := g_RANDOM_SEED;
      variable random      : real;
      variable next_sample : positive := 1;

   begin

      wait until reset_n = '1';
      for cycle in 1 to g_TEST_CYCLES loop
         wait until rising_edge(clk);
         -- Hold both data and mask while the input is stalled.
         if s_axis_tvalid = '0' or s_axis_tready = '1' then
            uniform(seed1, seed2, random);
            if g_FIXED_MASK = -1 and random < 0.08 then
               s_axis_tvalid <= '0';
            else
               s_axis_tvalid <= '1';
               uniform(seed1, seed2, random);
               if g_FIXED_MASK = -1 then
                  s_axis_tuser <= std_logic_vector(to_unsigned(integer(floor(random * 16.0)), 4));
               else
                  s_axis_tuser <= std_logic_vector(to_unsigned(g_FIXED_MASK, 4));
               end if;
               for lane in 0 to 3 loop
                  s_axis_tdata(32 * lane + 31 downto 32 * lane) <= std_logic_vector(to_unsigned(next_sample, 32));
                  next_sample                                   := next_sample + 1;
               end loop;
            end if;
         end if;

         uniform(seed1, seed2, random);

         if g_BACKPRESSURE and random >= 0.49 then
            m_axis_tready <= '0';
         else
            m_axis_tready <= '1';
         end if;

      end loop;

      -- Accept the last pending input beat and let the output drain.
      m_axis_tready <= '1';
      wait until rising_edge(clk) and (s_axis_tvalid = '0' or s_axis_tready = '1');
      s_axis_tvalid <= '0';
      stimulus_done <= true;
      wait;

   end process stimulus_proc;

   -- Model the stream as a FIFO of enabled samples, independent of how the
   -- DUT rotates lanes, stores them or tracks its internal write pointer.
   scoreboard_proc : process is

      type t_FIFO is array (0 to c_CAPACITY - 1) of std_logic_vector(31 downto 0);

      variable fifo          : t_FIFO;
      variable written       : natural                       := 0;
      variable consumed      : natural                       := 0;
      variable accepted      : natural                       := 0;
      variable seen_masks    : std_logic_vector(15 downto 0) := (others => '0');
      variable stalled       : boolean                       := false;
      variable previous_data : std_logic_vector(127 downto 0);
      variable expected      : std_logic_vector(31 downto 0);
      variable actual        : std_logic_vector(31 downto 0);

   begin

      wait until reset_n = '1';
      for cycle in 0 to g_TEST_CYCLES + c_DRAIN_CYCLES loop
         wait until rising_edge(clk);

         if stalled then
            assert m_axis_tvalid = '1' and m_axis_tdata = previous_data
               report "Output changed during stall"
               severity failure;
         end if;

         stalled       := m_axis_tvalid = '1' and m_axis_tready = '0';
         previous_data := m_axis_tdata;

         -- A simultaneous output transfer frees space for the new input.
         if m_axis_tvalid = '1' then
            assert written - consumed >= 4
               report "Underflow: fewer than four samples available"
               severity failure;
            for lane in 0 to 3 loop
               expected := fifo((consumed + lane) mod c_CAPACITY);
               actual   := m_axis_tdata(32 * lane + 31 downto 32 * lane);
               assert actual = expected
                  report "Sample " & integer'image(consumed + lane) &
                         " expected " & to_hstring(expected) & " got " & to_hstring(actual)
                  severity failure;
            end loop;
            if m_axis_tready = '1' then
               consumed := consumed + 4;
            end if;
         end if;

         if s_axis_tvalid = '1' and s_axis_tready = '1' then
            accepted                                       := accepted + 1;
            seen_masks(to_integer(unsigned(s_axis_tuser))) := '1';
            for lane in 0 to 3 loop
               if s_axis_tuser(lane) = '1' then
                  assert written - consumed < c_CAPACITY
                     report "Overflow: more than 16 outstanding samples"
                     severity failure;
                  fifo(written mod c_CAPACITY) := s_axis_tdata(32 * lane + 31 downto 32 * lane);
                  written                      := written + 1;
               end if;
            end loop;
         end if;

      end loop;

      assert stimulus_done
         report "Timeout waiting for last input transfer"
         severity failure;
      assert written - consumed < 4
         report "Missed full output beat"
         severity failure;

      if g_FIXED_MASK = -1 then
         assert seen_masks = x"FFFF"
            report "Did not exercise all 16 masks"
            severity failure;
      elsif not g_BACKPRESSURE then
         assert accepted = g_TEST_CYCLES
            report "Unexpected input backpressure"
            severity failure;
      end if;

      report "PASS mask " & integer'image(g_FIXED_MASK) &
             ", backpressure " & boolean'image(g_BACKPRESSURE) &
             ", accepted beats " & integer'image(accepted) &
             ", checked samples " & integer'image(consumed) &
             ", partial samples " & integer'image(written - consumed);
      std.env.finish;

   end process scoreboard_proc;

end architecture sim;
