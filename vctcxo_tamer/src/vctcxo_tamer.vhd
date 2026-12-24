-- From Altera Solution ID rd05312011_49, need the following for Qsys to use VHDL 2008:
-- altera vhdl_input_version vhdl_2008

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

-- -----------------------------------------------------------------------------
-- Entity:      vctcxo_tamer
-- Standard:    VHDL-2008
-- Description:
--   Using a known reference (1PPS or 10 MHz), this module logs the number
--   of VCTCXO clock cycles that have occurred over the previous 1-second,
--   10-second, and 100-second intervals. The actual counts for each interval
--   are compared against the ideal to determine the error. If this error
--   exceeds the given tolerance, an interrupt is sent to the NIOS processor,
--   which reads the error and makes adjustments to the VCTCXO trim DAC as
--   necessary. For best results, all counters should be reset after changing
--   the trim DAC.
-- -----------------------------------------------------------------------------

entity vctcxo_tamer is
   port (
      -- Physical Interface
      TUNE_REF            : in    std_logic;
      VCTCXO_CLOCK        : in    std_logic;

      -- Wishbone Interface
      WB_CLK_I            : in    std_logic;
      WB_RST_I            : in    std_logic;
      WB_ADR_I            : in    std_logic_vector(7 downto 0);
      WB_DAT_I            : in    std_logic_vector(7 downto 0);
      WB_DAT_O            : out   std_logic_vector(7 downto 0);
      WB_WE_I             : in    std_logic;
      WB_STB_I            : in    std_logic;
      WB_ACK_O            : out   std_logic;
      WB_CYC_I            : in    std_logic;

      -- Wishbone Interrupt
      WB_INT_O            : out   std_logic := '0';

      PPS_1S_TARGET       : in    std_logic_vector(31 downto 0);
      PPS_1S_ERROR_TOL    : in    std_logic_vector(31 downto 0);
      PPS_10S_TARGET      : in    std_logic_vector(31 downto 0);
      PPS_10S_ERROR_TOL   : in    std_logic_vector(31 downto 0);
      PPS_100S_TARGET     : in    std_logic_vector(31 downto 0);
      PPS_100S_ERROR_TOL  : in    std_logic_vector(31 downto 0);

      -- Status registers
      -- pps_1s_error_v     :   out std_logic;
      PPS_1S_ERROR        : out   std_logic_vector(31 downto 0);
      -- pps_10s_error_v    :   out std_logic;
      PPS_10S_ERROR       : out   std_logic_vector(31 downto 0);
      -- pps_100s_error_v   :   out std_logic;
      PPS_100S_ERROR      : out   std_logic_vector(31 downto 0);
      ACCURACY            : out   std_logic_vector(3 downto 0);
      STATE               : out   std_logic_vector(3 downto 0);
      DAC_TUNED_VAL       : out   std_logic_vector(15 downto 0)
   -- pps_1s_count_v     :   out std_logic;
   -- pps_10s_count_v    :   out std_logic;
   -- pps_100s_count_v   :   out std_logic
   );
end entity vctcxo_tamer;

architecture arch of vctcxo_tamer is

   -- Register Addresses
   constant c_CONTROL_ADDR                        : natural := 16#00#;
   constant c_PPS_ERR_STATUS                      : natural := 16#01#;
   -- Reserved: 0x02 - 0x03
   constant c_PPS_ERR_1S_ADDR0                    : natural := 16#04#;
   constant c_PPS_ERR_1S_ADDR1                    : natural := 16#05#;
   constant c_PPS_ERR_1S_ADDR2                    : natural := 16#06#;
   constant c_PPS_ERR_1S_ADDR3                    : natural := 16#07#;
   -- Reserved: 0x08 - 0x0B
   constant c_PPS_ERR_10S_ADDR0                   : natural := 16#0C#;
   constant c_PPS_ERR_10S_ADDR1                   : natural := 16#0D#;
   constant c_PPS_ERR_10S_ADDR2                   : natural := 16#0E#;
   constant c_PPS_ERR_10S_ADDR3                   : natural := 16#0F#;
   -- Reserved: 0x10 - 0x13
   constant c_PPS_ERR_100S_ADDR0                  : natural := 16#14#;
   constant c_PPS_ERR_100S_ADDR1                  : natural := 16#15#;
   constant c_PPS_ERR_100S_ADDR2                  : natural := 16#16#;
   constant c_PPS_ERR_100S_ADDR3                  : natural := 16#17#;
   -- Reserved: 0x18 - 0x1B
   constant c_TUNE_STATE_ADDR0                    : natural := 16#1C#;
   -- Reserved: 0x1D - 0x1F
   constant c_DAC_TUNED_VAL_ADDR0                 : natural := 16#20#;
   constant c_DAC_TUNED_VAL_ADDR1                 : natural := 16#21#;

   -- Error tolerance on each clock count, calculated for a goal of < 10 PPB
   --   err_counts = (seconds * nominal_vctcxo_freq) * (10 * 1e-9)
   --    constant PPS_1S_ERROR_TOL   : signed(31 downto 0) := to_signed(1  , 32);
   --    constant PPS_10S_ERROR_TOL  : signed(31 downto 0) := to_signed(4  , 32);
   --    constant PPS_100S_ERROR_TOL : signed(31 downto 0) := to_signed(38 , 32);

   --    constant PPS_1S_ERROR_TOL   : signed(31 downto 0) := to_signed(3  , 32);
   --    constant PPS_10S_ERROR_TOL  : signed(31 downto 0) := to_signed(34  , 32);
   --    constant PPS_100S_ERROR_TOL : signed(31 downto 0) := to_signed(356 , 32);

   type t_TUNE_MODE is (DISABLED, PPS, TUNE_10MHZ);

   function unpack (
      x : std_logic_vector(1 downto 0)
   ) return t_TUNE_MODE is
      variable rv : t_TUNE_MODE := DISABLED;
   begin

      case (x) is

         when "01" =>
            rv := PPS;

         when "10" =>
            rv := TUNE_10MHZ;

         when others =>
            rv := DISABLED;

      end case;

      return rv;
   end function unpack;

   -- Counter data

   type t_COUNT is record
      target  : signed(31 downto 0);
      count   : signed(31 downto 0);
      error   : signed(31 downto 0);
      error_v : std_logic;
      count_v : std_logic;
   end record t_COUNT;

   signal pps_1s                                  : t_COUNT :=
   (
      target  => x"01D4_C000", -- 3072e4
      count   => (others => '0'),
      error   => (others => '0'),
      error_v => '0',
      count_v => '0'
   );

   signal pps_10s                                 : t_COUNT :=
   (
      target  => x"124F_8000", -- 3072e5
      count   => (others => '0'),
      error   => (others => '0'),
      error_v => '0',
      count_v => '0'
   );

   signal pps_100s                                : t_COUNT :=
   (
      target  => x"B71B_0000", -- 3072e6
      count   => (others => '0'),
      error   => (others => '0'),
      error_v => '0',
      count_v => '0'
   );

   -- Asynchronous
   signal ref_1pps                                : std_logic := '0';

   -- Tune_ref-synchronous signals
   signal tune_ref_reset                          : std_logic   := '1';
   signal ref_10mhz_pps                           : std_logic   := '0';
   signal tune_ref_mode_update_req                : std_logic   := '0';
   signal tune_ref_mode_update_ack                : std_logic   := '0';
   signal tune_ref_mode                           : t_TUNE_MODE := DISABLED;
   signal tune_ref_mode_hs                        : t_TUNE_MODE := DISABLED;
   signal tune_ref_mode_packed                    : std_logic_vector(1 downto 0);

   -- VCTCXO-synchronous signals
   signal ref_1pps_sync                           : std_logic := '0';
   signal ref_1pps_pulse                          : std_logic := '0';
   signal vctcxo_reset                            : std_logic := '1';

   -- System-synchronous signals
   signal mm_control_reg                          : std_logic_vector(7 downto 0) := x"21";
   alias  mm_tune_mode                            : std_logic_vector(1 downto 0) is mm_control_reg(7 downto 6);
   alias  mm_pps_irq_clear                        : std_logic is mm_control_reg(5);
   alias  mm_pps_irq_enable                       : std_logic is mm_control_reg(4);
   alias  mm_vctcxo_reset                         : std_logic is mm_control_reg(0);

   signal mm_tune_state_reg                       : std_logic_vector(3 downto 0)  := x"0";
   signal mm_dac_tuned_val                        : std_logic_vector(15 downto 0) := x"0000";

   signal mm_accuracy_reg_reset                   : std_logic;
   signal mm_accuracy_reg                         : std_logic_vector(3 downto 0) := x"0";

-- attribute KEEP : string;
-- attribute KEEP of pps_1s: signal is "TRUE";
-- attribute KEEP of pps_10s: signal is "TRUE";
-- attribute KEEP of pps_100s: signal is "TRUE";

-- attribute MARK_DEBUG : string;
--    attribute MARK_DEBUG of mm_rd_datav: signal is "TRUE";
--    attribute MARK_DEBUG of PPS_1S_ERROR_TOL: signal is "TRUE";
--    attribute MARK_DEBUG of PPS_10S_ERROR_TOL: signal is "TRUE";
--    attribute MARK_DEBUG of PPS_100S_ERROR_TOL: signal is "TRUE";
--    attribute MARK_DEBUG of pps_1s_error: signal is "TRUE";
--    attribute MARK_DEBUG of pps_10s_error: signal is "TRUE";
--    attribute MARK_DEBUG of pps_100s_error: signal is "TRUE";
-- attribute MARK_DEBUG of pps_1s: signal is "TRUE";
-- attribute MARK_DEBUG of pps_10s: signal is "TRUE";
-- attribute MARK_DEBUG of pps_100s: signal is "TRUE";

-- attribute MARK_DEBUG of mm_control_reg: signal is "TRUE";

begin

   -- Assigning pps targets from input ports
   pps_1s.target   <= signed(PPS_1S_TARGET);
   pps_10s.target  <= signed(PPS_10S_TARGET);
   pps_100s.target <= signed(PPS_100S_TARGET);

   -- If the input reference is 10 MHz, use it as a clock to increment a
   -- counter that will generate a single pulse every second.
   ref_10mhz_count_proc : process (TUNE_REF, tune_ref_reset) is

      constant c_REF_10MHZ_RESET_VAL      : natural range 0 to 2 ** 24 - 1 := 10e6;
      constant c_REF_10MHZ_PULSE_DURATION : natural range 0 to 2 ** 24 - 1 := 1e3;
      variable v_10mhz_count              : natural range 0 to 2 ** 24 - 1 := 10e6;
      variable v_tune_mode                : t_TUNE_MODE                    := DISABLED;

   begin

      if (tune_ref_reset = '1') then
         ref_10mhz_pps <= '0';
         v_10mhz_count := c_REF_10MHZ_RESET_VAL;
         v_tune_mode   := DISABLED;
      elsif (rising_edge(TUNE_REF)) then
         ref_10mhz_pps <= '0';
         if (v_tune_mode /= tune_ref_mode) then
            v_10mhz_count := c_REF_10MHZ_RESET_VAL;
         elsif (tune_ref_mode = TUNE_10MHZ) then
            v_10mhz_count := v_10mhz_count - 1;
            if (v_10mhz_count = 0) then
               v_10mhz_count := c_REF_10MHZ_RESET_VAL;
            end if;
            if (v_10mhz_count <= c_REF_10MHZ_PULSE_DURATION) then
               ref_10mhz_pps <= '1';
            end if;
         end if;
         v_tune_mode := tune_ref_mode;
      end if;

   end process ref_10mhz_count_proc;

   -- Tuning reference MUX
   ref_1pps <= TUNE_REF when (unpack(mm_tune_mode) = PPS) else
               ref_10mhz_pps when (unpack(mm_tune_mode) = TUNE_10MHZ) else
               '0';

   -- Bring the 1PPS into the VCTCXO clock domain
   inst_pps_sync : entity work.synchronizer
      generic map (
         g_RESET_LEVEL => '0'
      )
      port map (
         RESET => vctcxo_reset,
         CLOCK => VCTCXO_CLOCK,
         ASYNC => ref_1pps,
         SYNC  => ref_1pps_sync
      );

   -- Generate a single-cycle version of the 1PPS signal
   inst_edge_detector_pps : entity work.edge_detector
      generic map (
         g_EDGE_RISE => '1',
         g_EDGE_FALL => '0'
      )
      port map (
         CLOCK     => VCTCXO_CLOCK,
         RESET     => vctcxo_reset,
         SYNC_IN   => ref_1pps_sync,
         PULSE_OUT => ref_1pps_pulse
      );

   -- Count number of VCTCXO clock cycles in the last 1 second
   inst_pps_counter_1s : entity work.pps_counter
      generic map (
         g_COUNT_WIDTH => pps_1s.count'length,
         g_PPS_PULSES  => 1
      )
      port map (
         SYS_CLOCK    => WB_CLK_I,
         SYS_RESET    => WB_RST_I or mm_vctcxo_reset,
         SYS_COUNT    => pps_1s.count,
         SYS_COUNT_V  => pps_1s.count_v,
         VCTCXO_CLOCK => VCTCXO_CLOCK,
         VCTCXO_RESET => vctcxo_reset,
         VCTCXO_PPS   => ref_1pps_pulse
      );

   -- Count number of VCTCXO clock cycles in the last 10 seconds
   inst_pps_counter_10s : entity work.pps_counter
      generic map (
         g_COUNT_WIDTH => pps_10s.count'length,
         g_PPS_PULSES  => 10
      )
      port map (
         SYS_CLOCK    => WB_CLK_I,
         SYS_RESET    => WB_RST_I or mm_vctcxo_reset,
         SYS_COUNT    => pps_10s.count,
         SYS_COUNT_V  => pps_10s.count_v,
         VCTCXO_CLOCK => VCTCXO_CLOCK,
         VCTCXO_RESET => vctcxo_reset,
         VCTCXO_PPS   => ref_1pps_pulse
      );

   -- Count number of VCTCXO clock cycles in the last 100 seconds
   inst_pps_counter_100s : entity work.pps_counter
      generic map (
         g_COUNT_WIDTH => pps_100s.count'length,
         g_PPS_PULSES  => 100
      )
      port map (
         SYS_CLOCK    => WB_CLK_I,
         SYS_RESET    => WB_RST_I or mm_vctcxo_reset,
         SYS_COUNT    => pps_100s.count,
         SYS_COUNT_V  => pps_100s.count_v,
         VCTCXO_CLOCK => VCTCXO_CLOCK,
         VCTCXO_RESET => vctcxo_reset,
         VCTCXO_PPS   => ref_1pps_pulse
      );

   -- Interrupt Request
   int_req_proc : process (WB_CLK_I) is

      variable tmp_1s_err   : signed(PPS_1S_ERROR_TOL'range)   := (others => '0');
      variable tmp_10s_err  : signed(PPS_10S_ERROR_TOL'range)  := (others => '0');
      variable tmp_100s_err : signed(PPS_100S_ERROR_TOL'range) := (others => '0');

   begin

      if (rising_edge(WB_CLK_I)) then
         if ((pps_1s.count_v = '1') and (mm_pps_irq_enable = '1')) then
            tmp_1s_err   := resize((pps_1s.count - pps_1s.target), 32);
            pps_1s.error <= tmp_1s_err;
            if (abs(tmp_1s_err) > signed(PPS_1S_ERROR_TOL)) then
               pps_1s.error_v <= '1';
               WB_INT_O       <= '1';
            end if;
         end if;

         if ((pps_10s.count_v = '1') and (mm_pps_irq_enable = '1')) then
            tmp_10s_err   := resize((pps_10s.count - pps_10s.target), 32);
            pps_10s.error <= tmp_10s_err;
            if (abs(tmp_10s_err) > signed(PPS_10S_ERROR_TOL)) then
               pps_10s.error_v <= '1';
               WB_INT_O        <= '1';
            end if;
         end if;

         if ((pps_100s.count_v = '1') and (mm_pps_irq_enable = '1')) then
            tmp_100s_err   := resize((pps_100s.count - pps_100s.target), 32);
            pps_100s.error <= tmp_100s_err;
            if (abs(tmp_100s_err) > signed(PPS_100S_ERROR_TOL)) then
               pps_100s.error_v <= '1';
               WB_INT_O         <= '1';
            end if;
         end if;

         if (mm_pps_irq_clear = '1') then
            -- Don't need to clear out the error count
            -- because we are invalidating it here.
            pps_1s.error_v   <= '0';
            pps_10s.error_v  <= '0';
            pps_100s.error_v <= '0';
            WB_INT_O         <= '0';
         end if;
      end if;

   end process int_req_proc;

   mm_accuracy_reg_reset <= '1' when (unpack(mm_tune_mode) = DISABLED) else
                            '0';

   -- Accuracy registers
   -- If error is detected accuracy status is reduced one step backwards.
   -- If count valid is detected and there is no error accuracy status is increased
   accuracy_proc : process (mm_accuracy_reg_reset, WB_CLK_I) is

      variable tmp_1s_err   : signed(31 downto 0) := (others => '0');
      variable tmp_10s_err  : signed(31 downto 0) := (others => '0');
      variable tmp_100s_err : signed(31 downto 0) := (others => '0');

   begin

      if mm_accuracy_reg_reset = '1' then
         mm_accuracy_reg <= x"0";
      elsif (rising_edge(WB_CLK_I)) then
         if ((pps_1s.count_v = '1') and (mm_pps_irq_enable = '1')) then
            tmp_1s_err := resize((pps_1s.count - pps_1s.target), 32);
            if (abs(tmp_1s_err) > signed(PPS_1S_ERROR_TOL)) then
               mm_accuracy_reg <= x"0";
            elsif unsigned(mm_accuracy_reg) = 0 then
               mm_accuracy_reg <= x"1";
            else
               mm_accuracy_reg <= mm_accuracy_reg;
            end if;
         end if;

         if ((pps_10s.count_v = '1') and (mm_pps_irq_enable = '1')) then
            tmp_10s_err := resize((pps_10s.count - pps_10s.target), 32);
            if (abs(tmp_10s_err) > signed(PPS_10S_ERROR_TOL)) then
               mm_accuracy_reg <= x"1";
            elsif unsigned(mm_accuracy_reg) = 1 then
               mm_accuracy_reg <= x"2";
            else
               mm_accuracy_reg <= mm_accuracy_reg;
            end if;
         end if;

         if ((pps_100s.count_v = '1') and (mm_pps_irq_enable = '1')) then
            tmp_100s_err := resize((pps_100s.count - pps_100s.target), 32);
            if (abs(tmp_100s_err) > signed(PPS_100S_ERROR_TOL)) then
               mm_accuracy_reg <= x"2";
            elsif unsigned(mm_accuracy_reg) = 2 then
               mm_accuracy_reg <= x"3";
            else
               mm_accuracy_reg <= mm_accuracy_reg;
            end if;
         end if;
      end if;

   end process accuracy_proc;

   -- pps_1s_error_v   <= pps_1s.error_v;
   PPS_1S_ERROR <= std_logic_vector(pps_1s.error(31 downto 0));
   -- pps_10s_error_v  <= pps_10s.error_v;
   PPS_10S_ERROR <= std_logic_vector(pps_10s.error(31 downto 0));
   -- pps_100s_error_v <= pps_100s.error_v;
   PPS_100S_ERROR <= std_logic_vector(pps_100s.error(31 downto 0));

   -- Wishbone Process
   wb_proc : process (WB_CLK_I) is
   begin

      if (rising_edge(WB_CLK_I)) then
         mm_pps_irq_clear <= '0';
         WB_ACK_O         <= '0';
         if (WB_CYC_I = '1' and WB_STB_I = '1') then
            WB_ACK_O <= '1';
            if (WB_WE_I = '1') then

               case to_integer(unsigned(WB_ADR_I)) is

                  -- Control Register
                  when c_CONTROL_ADDR =>
                     mm_control_reg <= WB_DAT_I;

                  when c_TUNE_STATE_ADDR0 =>
                     mm_tune_state_reg(3 downto 0) <= WB_DAT_I(3 downto 0);

                  when c_DAC_TUNED_VAL_ADDR0 =>
                     mm_dac_tuned_val(7 downto 0) <= WB_DAT_I;

                  when c_DAC_TUNED_VAL_ADDR1 =>
                     mm_dac_tuned_val(15 downto 8) <= WB_DAT_I;

                  when others =>
                     null;

               end case;

            else

               case to_integer(unsigned(WB_ADR_I)) is

                  -- Control Register
                  when c_CONTROL_ADDR =>
                     WB_DAT_O <= mm_control_reg;

                  -- PPS Error Status
                  when c_PPS_ERR_STATUS =>
                     WB_DAT_O(7 downto 3) <= (others => '0');
                     WB_DAT_O(2)          <= pps_100s.error_v;
                     WB_DAT_O(1)          <= pps_10s.error_v;
                     WB_DAT_O(0)          <= pps_1s.error_v;

                  -- 1 Second Count Error
                  when c_PPS_ERR_1S_ADDR0 =>
                     WB_DAT_O <= std_logic_vector(pps_1s.error(7 downto 0));

                  when c_PPS_ERR_1S_ADDR1 =>
                     WB_DAT_O <= std_logic_vector(pps_1s.error(15 downto 8));

                  when c_PPS_ERR_1S_ADDR2 =>
                     WB_DAT_O <= std_logic_vector(pps_1s.error(23 downto 16));

                  when c_PPS_ERR_1S_ADDR3 =>
                     WB_DAT_O <= std_logic_vector(pps_1s.error(31 downto 24));

                  -- 10 Second Count Error
                  when c_PPS_ERR_10S_ADDR0 =>
                     WB_DAT_O <= std_logic_vector(pps_10s.error(7 downto 0));

                  when c_PPS_ERR_10S_ADDR1 =>
                     WB_DAT_O <= std_logic_vector(pps_10s.error(15 downto 8));

                  when c_PPS_ERR_10S_ADDR2 =>
                     WB_DAT_O <= std_logic_vector(pps_10s.error(23 downto 16));

                  when c_PPS_ERR_10S_ADDR3 =>
                     WB_DAT_O <= std_logic_vector(pps_10s.error(31 downto 24));

                  -- 100 Second Count Error
                  when c_PPS_ERR_100S_ADDR0 =>
                     WB_DAT_O <= std_logic_vector(pps_100s.error(7 downto 0));

                  when c_PPS_ERR_100S_ADDR1 =>
                     WB_DAT_O <= std_logic_vector(pps_100s.error(15 downto 8));

                  when c_PPS_ERR_100S_ADDR2 =>
                     WB_DAT_O <= std_logic_vector(pps_100s.error(23 downto 16));

                  when c_PPS_ERR_100S_ADDR3 =>
                     WB_DAT_O <= std_logic_vector(pps_100s.error(31 downto 24));

                  when c_DAC_TUNED_VAL_ADDR0 =>
                     WB_DAT_O <= mm_dac_tuned_val(7 downto 0);

                  when c_DAC_TUNED_VAL_ADDR1 =>
                     WB_DAT_O <= mm_dac_tuned_val(15 downto 8);

                  when others =>
                     null;

               end case;

            end if;
         end if;
      end if;

   end process wb_proc;

   -- Asynchronous reset, synchronous deassertion of reset
   inst_reset_sync_vctcxo : entity work.reset_synchronizer
      generic map (
         g_INPUT_LEVEL  => '1',
         g_OUTPUT_LEVEL => '1'
      )
      port map (
         CLOCK => VCTCXO_CLOCK,
         ASYNC => mm_vctcxo_reset or WB_RST_I,
         SYNC  => vctcxo_reset
      );

   -- Asynchronous reset, synchronous deassertion of reset
   inst_reset_sync_tune_ref : entity work.reset_synchronizer
      generic map (
         g_INPUT_LEVEL  => '1',
         g_OUTPUT_LEVEL => '1'
      )
      port map (
         CLOCK => TUNE_REF,
         ASYNC => mm_vctcxo_reset or WB_RST_I,
         SYNC  => tune_ref_reset
      );

   -- Tune Mode Updater: Keep requesting tune_mode updates
   tune_mode_updater_proc : process (TUNE_REF, tune_ref_reset) is
   begin

      if (tune_ref_reset = '1') then
         tune_ref_mode_update_req <= '0';
         tune_ref_mode            <= DISABLED;
      elsif (rising_edge(TUNE_REF)) then
         if (tune_ref_mode_update_ack = '1') then
            tune_ref_mode_update_req <= '0';
            tune_ref_mode            <= tune_ref_mode_hs;
         else
            tune_ref_mode_update_req <= '1';
         end if;
      end if;

   end process tune_mode_updater_proc;

   -- Get the tune mode into the tune_ref clock domain
   inst_handshake_tune_mode : entity work.handshake
      generic map (
         g_DATA_WIDTH => 2
      )
      port map (
         SOURCE_RESET => WB_RST_I or mm_vctcxo_reset,
         SOURCE_CLOCK => WB_CLK_I,
         SOURCE_DATA  => mm_tune_mode,
         DEST_RESET   => tune_ref_reset,
         DEST_CLOCK   => TUNE_REF,
         -- unpack(dest_data) => tune_ref_mode_hs,
         DEST_DATA => tune_ref_mode_packed,
         DEST_REQ  => tune_ref_mode_update_req,
         DEST_ACK  => tune_ref_mode_update_ack
      );

   -- Modification due to Vivado VHDL 2008 limitation in formal function conversion
   tune_ref_mode_hs <= unpack(tune_ref_mode_packed);

   -- mm registers to output ports
   ACCURACY      <= mm_accuracy_reg;
   STATE         <= mm_tune_state_reg(3 downto 0);
   DAC_TUNED_VAL <= mm_dac_tuned_val;

-- output ports
-- pps_1s_count_v     <= pps_1s.count_v;
-- pps_10s_count_v    <= pps_10s.count_v;
-- pps_100s_count_v   <= pps_100s.count_v;

end architecture arch;
