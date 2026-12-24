-- ----------------------------------------------------------------------------
-- FILE:  mcfg32wm_fsm.vhd
-- DESCRIPTION:  Finite State Machine for serial interface
--              addresses 32 words, with MIMO enable.
-- DATE:  Mar 22, 2013
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity mcfg32wm_fsm is
   port (
      ADDRESS      : in    std_logic_vector(9 downto 0);   -- Hardware address
      MIMO_EN      : in    std_logic;
      INST_REG     : in    std_logic_vector(15 downto 0);  -- Instruction register (read only here)
      SCLK         : in    std_logic;                      -- Serial clock
      SEN          : in    std_logic;                      -- Serial enable
      RESET        : in    std_logic;                      -- Reset
      INST_REG_EN  : out   std_logic;                      -- Instruction register enable
      DIN_REG_EN   : out   std_logic;                      -- Data in register enable
      DOUT_REG_SEN : out   std_logic;                      -- Data out register shift enable
      DOUT_REG_LEN : out   std_logic;                      -- Data out register load enable
      MEM_WE       : out   std_logic;                      -- Memory write enable
      OE           : out   std_logic;                      -- Output enable
      STATEO       : out   std_logic_vector(5 downto 0)
   );
end entity mcfg32wm_fsm;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture mcfg32wm_fsm_arch of mcfg32wm_fsm is

   -- State codes
   constant c_S0            : std_logic_vector(5 downto 0) := "000000"; -- Reset state
   constant c_S1            : std_logic_vector(5 downto 0) := "000001";
   constant c_S2            : std_logic_vector(5 downto 0) := "000010";
   constant c_S3            : std_logic_vector(5 downto 0) := "000011";
   constant c_S4            : std_logic_vector(5 downto 0) := "000100";
   constant c_S5            : std_logic_vector(5 downto 0) := "000101";
   constant c_S6            : std_logic_vector(5 downto 0) := "000110";
   constant c_S7            : std_logic_vector(5 downto 0) := "000111";
   constant c_S8            : std_logic_vector(5 downto 0) := "001000";
   constant c_S9            : std_logic_vector(5 downto 0) := "001001";
   constant c_S10           : std_logic_vector(5 downto 0) := "001010";
   constant c_S11           : std_logic_vector(5 downto 0) := "001011";
   constant c_S12           : std_logic_vector(5 downto 0) := "001100";
   constant c_S13           : std_logic_vector(5 downto 0) := "001101";
   constant c_S14           : std_logic_vector(5 downto 0) := "001110";
   constant c_S15           : std_logic_vector(5 downto 0) := "001111";
   constant c_S16           : std_logic_vector(5 downto 0) := "010000";

   constant c_S17           : std_logic_vector(5 downto 0) := "010001";
   constant c_S18           : std_logic_vector(5 downto 0) := "010010";
   constant c_S19           : std_logic_vector(5 downto 0) := "010011";
   constant c_S20           : std_logic_vector(5 downto 0) := "010100";
   constant c_S21           : std_logic_vector(5 downto 0) := "010101";
   constant c_S22           : std_logic_vector(5 downto 0) := "010110";
   constant c_S23           : std_logic_vector(5 downto 0) := "010111";
   constant c_S24           : std_logic_vector(5 downto 0) := "011000";
   constant c_S25           : std_logic_vector(5 downto 0) := "011001";
   constant c_S26           : std_logic_vector(5 downto 0) := "011010";
   constant c_S27           : std_logic_vector(5 downto 0) := "011011";
   constant c_S28           : std_logic_vector(5 downto 0) := "011100";
   constant c_S29           : std_logic_vector(5 downto 0) := "011101";
   constant c_S30           : std_logic_vector(5 downto 0) := "011110";
   constant c_S31           : std_logic_vector(5 downto 0) := "011111";
   constant c_S32           : std_logic_vector(5 downto 0) := "100000";

   signal state, next_state : std_logic_vector(5 downto 0);

begin

   state_register : process (SCLK, RESET, SEN) is
   begin

      if RESET = '0' then  -- Async reset
         state <= c_S0;
      -- Go back to initial state when sen goes high even if
      -- read/write cycle is not finished by user's mistake
      elsif SEN = '1' then
         state <= c_S0;
      elsif SCLK'event and SCLK = '1' then
         state <= next_state;
      end if;

   end process state_register;

   STATEO <= state;

   state_machine : process (state, SEN, INST_REG, ADDRESS, MIMO_EN) is
   begin

      case state is

         when c_S0 =>
            INST_REG_EN  <= not SEN;
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';                                                                -- 0
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';                                                                -- 0
            next_state   <= c_S1;

         when c_S1 =>
            -- 1 instruction bit is in
            INST_REG_EN  <= '1';
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';
            next_state   <= c_S2;

         when c_S2 =>
            -- 2 instruction bits are in
            INST_REG_EN  <= '1';
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';
            next_state   <= c_S3;

         when c_S3 =>
            -- 3 instruction bits are in
            INST_REG_EN  <= '1';
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';
            next_state   <= c_S4;

         when c_S4 =>
            -- 4 instruction bits are in
            INST_REG_EN  <= '1';
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';
            next_state   <= c_S5;

         when c_S5 =>
            -- 5 instruction bits are in
            INST_REG_EN  <= '1';
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';
            next_state   <= c_S6;

         when c_S6 =>
            -- 6 instruction bits are in
            INST_REG_EN  <= '1';
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';
            next_state   <= c_S7;

         when c_S7 =>
            -- 7 instruction bits are in
            INST_REG_EN  <= '1';
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';
            next_state   <= c_S8;

         when c_S8 =>
            -- 8 instruction bits are in
            INST_REG_EN  <= '1';
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';
            next_state   <= c_S9;

         when c_S9 =>
            -- 9 instruction bits are in
            INST_REG_EN  <= '1';
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';
            next_state   <= c_S10;

         when c_S10 =>
            -- 10 instruction bits are in
            INST_REG_EN  <= '1';
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';
            next_state   <= c_S11;

         when c_S11 =>
            -- 11 instruction bits are in
            INST_REG_EN  <= '1';
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';
            next_state   <= c_S12;

         when c_S12 =>
            -- 12 instruction bits are in
            INST_REG_EN  <= '1';
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';
            next_state   <= c_S13;

         when c_S13 =>
            -- 13 instruction bits are in
            INST_REG_EN  <= '1';
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';
            next_state   <= c_S14;

         when c_S14 =>
            -- 14 instruction bits are in
            INST_REG_EN  <= '1';
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';
            next_state   <= c_S15;

         when c_S15 =>
            -- 15 instruction bits are in
            INST_REG_EN  <= '1';
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';
            next_state   <= c_S16;

         when c_S16 =>
            -- Instruction register loaded
            INST_REG_EN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               DIN_REG_EN   <= '1';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '1';
               MEM_WE       <= '0';
               OE           <= '1';
            else                                                                                -- Ignore the next 8 cycles, this is not for us
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S17;

         when c_S17 =>
            -- 1 data bit in/out
            INST_REG_EN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               DIN_REG_EN   <= '1';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '1';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '1';
            else
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S18;

         when c_S18 =>
            -- 2 data bits in/out
            INST_REG_EN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               DIN_REG_EN   <= '1';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '1';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '1';
            else
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S19;

         when c_S19 =>
            -- 3 data bits in/out
            INST_REG_EN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               DIN_REG_EN   <= '1';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '1';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '1';
            else
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S20;

         when c_S20 =>
            -- 4 data bits in/out
            INST_REG_EN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               DIN_REG_EN   <= '1';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '1';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '1';
            else
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S21;

         when c_S21 =>
            -- 5 data bits in/out
            INST_REG_EN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               DIN_REG_EN   <= '1';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '1';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '1';
            else
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S22;

         when c_S22 =>
            -- 6 data bits in/out
            INST_REG_EN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               DIN_REG_EN   <= '1';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '1';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '1';
            else
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S23;

         when c_S23 =>
            -- 7 data bits in/out
            INST_REG_EN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               DIN_REG_EN   <= '1';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '1';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '1';
            else
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S24;

         when c_S24 =>
            -- 8 data bits in/out
            INST_REG_EN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               DIN_REG_EN   <= '1';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '1';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '1';
            else
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S25;

         when c_S25 =>
            -- 9 data bits in/out
            INST_REG_EN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               DIN_REG_EN   <= '1';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '1';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '1';
            else
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S26;

         when c_S26 =>
            -- 10 data bits in/out
            INST_REG_EN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               DIN_REG_EN   <= '1';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '1';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '1';
            else
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S27;

         when c_S27 =>
            -- 11 data bits in/out
            INST_REG_EN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               DIN_REG_EN   <= '1';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '1';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '1';
            else
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S28;

         when c_S28 =>
            -- 12 data bits in/out
            INST_REG_EN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               DIN_REG_EN   <= '1';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '1';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '1';
            else
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S29;

         when c_S29 =>
            -- 13 data bits in/out
            INST_REG_EN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               DIN_REG_EN   <= '1';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '1';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '1';
            else
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S30;

         when c_S30 =>
            -- 14 data bits in/out
            INST_REG_EN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               DIN_REG_EN   <= '1';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '1';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '1';
            else
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S31;

         when c_S31 =>
            -- 15 data bits in/out
            INST_REG_EN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               DIN_REG_EN   <= '1';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '1';                                                             -- //--buvo 0
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '1';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '1';
            else
               DIN_REG_EN   <= '0';
               DOUT_REG_SEN <= '0';
               DOUT_REG_LEN <= '0';
               MEM_WE       <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S32;

         -- next_state <= s0;
         when c_S32 =>
            -- 16 data bits in/out
            INST_REG_EN  <= not SEN;                                                            -- '1';
            DIN_REG_EN   <= '0';
            DOUT_REG_LEN <= '0';

            if    INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '1' and MIMO_EN = '1' then -- Write cycle
               MEM_WE       <= '0';                                                             -- //--buvo 1
               DOUT_REG_SEN <= '0';
               OE           <= '0';
            elsif INST_REG(14 downto 5) = ADDRESS and INST_REG(15) = '0' and MIMO_EN = '1' then -- Read cycle
               MEM_WE       <= '0';
               DOUT_REG_SEN <= '0';                                                             -- 0
               OE           <= '1';
            else
               MEM_WE       <= '0';
               DOUT_REG_SEN <= '0';
               OE           <= '0';
            end if;

            next_state <= c_S1;

         when others =>
            -- This will never happen, just to avoid inferred latches in synthesis
            INST_REG_EN  <= '0';
            DIN_REG_EN   <= '0';
            DOUT_REG_SEN <= '0';
            DOUT_REG_LEN <= '0';
            MEM_WE       <= '0';
            OE           <= '0';
            next_state   <= c_S0;

      end case;

   end process state_machine;

end architecture mcfg32wm_fsm_arch;
