----------------------------------------------------------------------------------
-- Company:
-- Engineer:
--
-- Create Date: 08/19/2025 12:56:14 PM
-- Design Name:
-- Module Name: mipi_rffe_updater - Behavioral
-- Project Name:
-- Target Devices:
-- Tool Versions:
-- Description:
--
-- Dependencies:
--
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
--
----------------------------------------------------------------------------------

library IEEE;
use ieee.std_logic_1164.all;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
-- use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
-- library UNISIM;
-- use UNISIM.VComponents.all;

entity mipi_rffe_updater is
   generic (
      g_SLAVE_ADDR               : std_logic_vector(3 downto 0);          --! Slave device address
      g_TEST_ADDR                : std_logic_vector(4 downto 0);          --! Address of test register
      g_TEST_VAL                 : std_logic_vector(7 downto 0);          --! Expected value of test register
      g_TARGET_ADDR              : std_logic_vector(4 downto 0);          --! Where to write data_in
      g_DISABLE_TRIGGERS         : std_logic_vector(2 downto 0) := "000"; --! What triggers to mask (1- mask, 0-nomask)
      g_TRIGGER                  : std_logic_vector(2 downto 0) := "000"; --! What trigger to trigger after update (onehot)
      g_STATUS_REG_READBACK_ADDR : std_logic_vector(7 downto 0) := 8x"0";
      g_STATUS_READBACK_ENABLED  : std_logic                    := '0'
   );
   port (
      CLK          : in    std_logic;                     --! Clock signal, 100MHz expected
      RESET_N      : in    std_logic;                     --! Active low reset
      INTERFACE_OK : out   std_logic_vector(1 downto 0);  --! "11" when interface is ok, "01" - data error, "10" - parity error, "00" - data and parity error
      TEST_DONE    : out   std_logic;                     --! '1' when test is complete
      STATUS_REG   : out   std_logic_vector(7 downto 0);  --! Readback data from status register after update
      DATA_IN      : in    std_logic_vector (7 downto 0); --! Data to write. Written when changes are detected
      DATA_OUT     : out   std_logic_vector (7 downto 0); --! Data readback after writing
      -- Interface ports
      SCLK         : out   std_logic;                     --! Serial clock
      SDATA        : inout std_logic;                     --! Serial data
      DEBUG_SDATA  : out   std_logic
   );
end entity mipi_rffe_updater;

architecture behavioral of mipi_rffe_updater is

   signal mode,             mode_next             : std_logic_vector(2 downto 0);
   signal comm_frame,       comm_frame_next       : std_logic_vector(11 downto 0);
   signal data_frame,       data_frame_next       : std_logic_vector(15 downto 0);
   signal num_frames,       num_frames_next       : std_logic_vector(3 downto 0);
   signal status                                  : std_logic_vector(1 downto 0);
   signal recv_frame                              : std_logic_vector(31 downto 0);
   signal data_out_next                           : std_logic_vector(7 downto 0);
   signal status_reg_next                         : std_logic_vector(7 downto 0);

   signal interface_ok_reg, interface_ok_next     : std_logic_vector(1 downto 0);
   signal test_done_reg,    test_done_next        : std_logic;

   type t_STATE_UPD is (RESET_STATE, TEST, FAIL, WAIT_FOR_UPDATE, UPDATE, WAITING_FOR_CLEAR, READBACK, DISABLE_TRIGGERS, DISABLE_TRIGGERS_WAIT, TRIGGER, TRIGGER_WAIT, CHECK_STATUS_WAIT, CHECK_STATUS);

   signal current_state,    next_state            : t_STATE_UPD;

   signal data_in_reg                             : std_logic_vector(7 downto 0);
   signal data_in_changed                         : std_logic;
   signal data_in_changed_rst                     : std_logic;
   signal data_in_changed_rst_next                : std_logic;

   signal data_in_sync_reg                        : std_logic_vector (7 downto 0);

   constant c_STATUS_DONE                         : std_logic_vector(1 downto 0) := "10";   -- Done
   constant c_STATUS_FAIL                         : std_logic_vector(1 downto 0) := "11";   -- Error
   constant c_STATUS_IDLE                         : std_logic_vector(1 downto 0) := "00";   -- Idle

   constant c_MODE_READ                           : std_logic_vector(2 downto 0) := "010";
   constant c_MODE_WRITE                          : std_logic_vector(2 downto 0) := "001";
   constant c_MODE_WRITE_REG0                     : std_logic_vector(2 downto 0) := "000";
   constant c_MODE_IDLE                           : std_logic_vector(2 downto 0) := "011";
   constant c_MODE_EXT_WRITE                      : std_logic_vector(2 downto 0) := "100";
   constant c_MODE_EXT_READ                       : std_logic_vector(2 downto 0) := "101";

   constant c_TRIGGER_ADDR                        : std_logic_vector(4 downto 0) := 5x"1C"; -- Address of trigger register
   --    constant C_DISABLE_TRIGS    : std_logic_vector(7 downto 0) := 8x"38"; -- Trigger register value to disable all triggers

   attribute mark_debug : string;
   attribute mark_debug of current_state    : signal is "TRUE";
   attribute mark_debug of data_in_reg      : signal is "TRUE";
   attribute mark_debug of data_in_sync_reg : signal is "TRUE";
   attribute mark_debug of data_in_changed  : signal is "TRUE";
   attribute mark_debug of DATA_OUT         : signal is "TRUE";
   attribute mark_debug of STATUS_REG       : signal is "TRUE";
   attribute mark_debug of status           : signal is "TRUE";
   attribute mark_debug of mode             : signal is "TRUE";

--    attribute MARK_DEBUG of INTERFACE_OK: signal is "TRUE";
--    attribute MARK_DEBUG of TEST_DONE: signal is "TRUE";
--    attribute MARK_DEBUG of RESET_N: signal is "TRUE";

begin

   sync_data_in_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         data_in_sync_reg <= (others => '0');
      elsif rising_edge(CLK) then
         data_in_sync_reg <= DATA_IN;
      end if;

   end process sync_data_in_proc;

   data_monitor_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         data_in_reg     <= (others => '0');
         data_in_changed <= '0';
      elsif (rising_edge(CLK)) then
         -- delay updating until we are actually waiting for updates
         if current_state = WAIT_FOR_UPDATE then
            data_in_reg <= data_in_sync_reg;
         end if;
         if data_in_changed_rst = '1' then
            data_in_changed <= '0';
         else
            if data_in_reg /= data_in_sync_reg then
               data_in_changed <= '1';
            end if;
         end if;
      end if;

   end process data_monitor_proc;

   inst_mipi_phy : entity work.mipi_rffe_master_phy
      port map (
         CLK_100       => CLK,
         RESET_N       => RESET_N,
         MODE          => mode,
         COMMAND_FRAME => comm_frame,
         DATA_FRAME    => 16x"0" & data_frame,
         NUM_FRAMES    => num_frames,
         -- Output signals
         STATUS              => status,
         RECEIVED_DATA_FRAME => recv_frame,
         -- Phy Ports
         SCLK        => SCLK,
         SDATA       => SDATA,
         DEBUG_SDATA => DEBUG_SDATA
      );

   reg_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         current_state       <= RESET_STATE;
         data_frame          <= (others => '0');
         comm_frame          <= (others => '0');
         mode                <= c_MODE_IDLE;
         interface_ok_reg    <= (others => '0');
         test_done_reg       <= '0';
         data_in_changed_rst <= '0';
         DATA_OUT            <= (others => '0');
         STATUS_REG          <= (others => '0');
         num_frames          <= (others => '0');
      elsif (rising_edge(CLK)) then
         current_state       <= next_state;
         data_frame          <= data_frame_next;
         comm_frame          <= comm_frame_next;
         mode                <= mode_next;
         interface_ok_reg    <= interface_ok_next;
         test_done_reg       <= test_done_next;
         data_in_changed_rst <= data_in_changed_rst_next;
         DATA_OUT            <= data_out_next;
         STATUS_REG          <= status_reg_next;
         num_frames          <= num_frames_next;
      end if;

   end process reg_proc;

   fsm_proc : process (all) is
   begin

      next_state               <= current_state;
      data_frame_next          <= data_frame;
      comm_frame_next          <= comm_frame;
      mode_next                <= mode;
      interface_ok_next        <= interface_ok_reg;
      test_done_next           <= test_done_reg;
      data_in_changed_rst_next <= data_in_changed_rst;
      data_out_next            <= DATA_OUT;
      status_reg_next          <= STATUS_REG;
      num_frames_next          <= num_frames;

      case current_state is

         when RESET_STATE =>
            comm_frame_next          <= (others => '0');
            data_frame_next          <= (others => '0');
            test_done_next           <= '0';
            interface_ok_next        <= "00";
            mode_next                <= c_MODE_IDLE;
            data_in_changed_rst_next <= '0';
            next_state               <= TEST;
            num_frames_next          <= "0000";         -- Only support 1 dframe writes/reads in extended modes

         --
         when TEST =>
            --                next_state    <= wait_for_update;
            -- Order a register read
            comm_frame_next <= g_SLAVE_ADDR & "011" & g_TEST_ADDR;
            mode_next       <= c_MODE_READ;

            if status = c_STATUS_DONE then
               test_done_next <= '1';
               if (recv_frame(7 downto 0) = g_TEST_VAL) then
                  interface_ok_next <= "11";            -- parity and data ok
                  if g_DISABLE_TRIGGERS = "000" then
                     next_state <= WAIT_FOR_UPDATE;
                  else
                     next_state <= DISABLE_TRIGGERS_WAIT;
                  end if;
                  mode_next <= c_MODE_IDLE;             -- set to idle
               else
                  interface_ok_next <= "01";            -- parity ok, data nok
                  next_state        <= FAIL;
                  mode_next         <= c_MODE_IDLE;     -- set to idle
               end if;
            elsif status = c_STATUS_FAIL then
               if (recv_frame(7 downto 0) = g_TEST_VAL) then
                  interface_ok_next <= "10";            -- parity nok, data ok
                  next_state        <= FAIL;
                  mode_next         <= c_MODE_IDLE;     -- set to idle
               else
                  interface_ok_next <= "00";            -- parity nok, data nnok
                  next_state        <= FAIL;
                  mode_next         <= c_MODE_IDLE;     -- set to idle
               end if;
            end if;

         when FAIL =>
            mode_next <= c_MODE_IDLE;                   -- set to idle
         -- Interface does not work, sit here, do nothing

         when WAIT_FOR_UPDATE =>
            data_in_changed_rst_next <= '0';

            if data_in_changed = '1' then
               -- wait for data to settle
               if data_in_reg = data_in_sync_reg then
                  next_state <= UPDATE;
               end if;
            end if;

         when UPDATE =>
            -- Order a register write
            comm_frame_next <= g_SLAVE_ADDR & "010" & g_TARGET_ADDR;
            data_frame_next <= 8x"0" & data_in_reg;
            mode_next       <= c_MODE_WRITE;
            -- Error state cannot be reached for write operations
            if status = c_STATUS_DONE or status = c_STATUS_FAIL then
               data_in_changed_rst_next <= '1';
               -- if G_TRIGGER = "000" then
               if g_STATUS_READBACK_ENABLED = '1' then
                  next_state <= CHECK_STATUS_WAIT;
               else
                  next_state <= WAITING_FOR_CLEAR;
               end if;
               mode_next <= c_MODE_IDLE;                -- set to idle
            end if;

         when WAITING_FOR_CLEAR =>

            if data_in_changed = '0' and status = c_STATUS_IDLE then
               data_in_changed_rst_next <= '0';
               next_state               <= READBACK;
               mode_next                <= c_MODE_IDLE; -- set to idle
            end if;

         --
         when READBACK =>
            -- Order a register read
            comm_frame_next <= g_SLAVE_ADDR & "011" & g_TARGET_ADDR;
            mode_next       <= c_MODE_READ;

            if status = c_STATUS_DONE or status = c_STATUS_FAIL   then
               data_out_next <= recv_frame(7 downto 0);
               next_state    <= WAIT_FOR_UPDATE;
               mode_next     <= c_MODE_IDLE;            -- set to idle
            end if;

         when DISABLE_TRIGGERS_WAIT =>

            if status = c_STATUS_IDLE then
               next_state <= DISABLE_TRIGGERS;
            end if;

         when DISABLE_TRIGGERS =>
            comm_frame_next <= g_SLAVE_ADDR & "010" & c_TRIGGER_ADDR;
            data_frame_next <= 8x"0" & "00" & g_DISABLE_TRIGGERS & "000";
            mode_next       <= c_MODE_WRITE;

            if status = c_STATUS_DONE or status = c_STATUS_FAIL  then
               next_state <= WAIT_FOR_UPDATE;
               mode_next  <= c_MODE_IDLE;               -- set to idle
            end if;

         when CHECK_STATUS_WAIT =>

            if status = c_STATUS_IDLE then
               next_state <= CHECK_STATUS;
            end if;

         when CHECK_STATUS =>                           -- 0010 is code for extended read
            comm_frame_next <= g_SLAVE_ADDR & "0010" & num_frames;
            data_frame_next <= 8x"0" & g_STATUS_REG_READBACK_ADDR;
            mode_next       <= c_MODE_EXT_READ;

            if status = c_STATUS_DONE or status = c_STATUS_FAIL  then
               status_reg_next <= recv_frame(7 downto 0);
               mode_next       <= c_MODE_IDLE;          -- set to idle
               if g_TRIGGER = "000" then
                  next_state <= WAITING_FOR_CLEAR;
               else
                  next_state <= TRIGGER_WAIT;
               end if;
            end if;

         when TRIGGER_WAIT =>

            if status = c_STATUS_IDLE then
               next_state <= TRIGGER;
            end if;

         when TRIGGER =>
            comm_frame_next <= g_SLAVE_ADDR & "010" & c_TRIGGER_ADDR;
            data_frame_next <= 8x"0" & "00000" & g_TRIGGER;
            mode_next       <= c_MODE_WRITE;

            if status = c_STATUS_DONE or status = c_STATUS_FAIL  then
               next_state <= WAITING_FOR_CLEAR;
               mode_next  <= c_MODE_IDLE;               -- set to idle
            end if;

         when others =>
            next_state <= RESET_STATE;

      end case;

   end process fsm_proc;

   INTERFACE_OK <= interface_ok_reg;
   TEST_DONE    <= test_done_reg;

end architecture behavioral;
