-- ----------------------------------------------------------------------------
-- FILE:   FT601.vhd
-- DESCRIPTION:  FT601 fsm module
-- DATE:  May 11, 2016
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------
-- ----------------------------------------------------------------------------
-- Notes:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity ft601 is
   generic (
      g_FT_DATA_WIDTH  : integer := 32;     -- 32 and 16 valid option
      g_FT_BE_WIDTH    : integer := 4;      -- 4 and 2 valid options
      g_EP82_WSIZE     : integer := 64;     -- packet size in bytes, has to be multiple of 4 bytes
      g_EP83_WSIZE     : integer := 2048    -- packet size in bytes, has to be multiple of 4 bytes
   );
   port (
      -- input ports
      CLK            : in    std_logic;
      RESET_N        : in    std_logic;
      TRNSF_EN       : in    std_logic;
      READY          : out   std_logic;
      RD_WR          : in    std_logic;                                      -- 0- MASTER RD (PC->FPGA), 1-MASTER WR (FPGA->PC)
      CH_N           : in    std_logic_vector(3 downto 0);
      RD_DATA_VALID  : out   std_logic;
      RD_DATA        : out   std_logic_vector(g_FT_DATA_WIDTH - 1 downto 0);
      WR_DATA_REQ    : out   std_logic;
      WR_DATA        : in    std_logic_vector(g_FT_DATA_WIDTH - 1 downto 0); -- should be 2 cycle latency after WR_data_req
      WR_N           : out   std_logic;
      RXF_N          : in    std_logic;
      DATA_I         : in    std_logic_vector(g_FT_DATA_WIDTH - 1 downto 0);
      DATA_O         : out   std_logic_vector(g_FT_DATA_WIDTH - 1 downto 0);
      DATA_OE        : out   std_logic_vector(2 downto 0);
      BE_I           : in    std_logic_vector(g_FT_BE_WIDTH - 1 downto 0);
      BE_O           : out   std_logic_vector(g_FT_BE_WIDTH - 1 downto 0);
      BE_OE          : out   std_logic;
      TXE_N          : in    std_logic
   );
end entity ft601;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of ft601 is

   -- declare signals,  components here

   signal wr_en_sig                 : std_logic;

   type t_STATE is (IDLE, PREP_CMD, CMD, BUS_TURN0, BUS_TURN1, DATA_TRNSF);

   signal current_state, next_state : t_STATE;

   signal term_cnt                  : unsigned(15 downto 0);
   signal wr_data_req_cnt           : unsigned(15 downto 0);
   signal wr_data_req_int           : std_logic;

   signal grant_int                 : std_logic;
   signal rd_wr_int                 : std_logic;

   signal rd_wr_reg                 : std_logic;
   signal ch_n_reg                  : std_logic_vector(3 downto 0);
   signal trnsf_en_reg              : std_logic;
   signal rd_data_valid_int         : std_logic;
   signal ep82_trnsf_end            : std_logic;
   signal ep83_trnsf_end            : std_logic;
   signal ep82_wrdata_req_end       : std_logic;
   signal ep83_wrdata_req_end       : std_logic;

begin

   rd_data_valid_int <= '1' when current_state = DATA_TRNSF and RXF_N = '0' and rd_wr_reg = '0' else
                        '0';

   ep82_trnsf_end <= '1' when (term_cnt = g_EP82_WSIZE / (g_FT_DATA_WIDTH / 8) - 2 and rd_wr_reg = '1' and ch_n_reg = x"1") else
                     '0';
   ep83_trnsf_end <= '1' when (term_cnt = g_EP83_WSIZE / (g_FT_DATA_WIDTH / 8) - 2 and rd_wr_reg = '1' and ch_n_reg = x"2") else
                     '0';

   ep82_wrdata_req_end <= '1' when (term_cnt = g_EP82_WSIZE / (g_FT_DATA_WIDTH / 8) - 3 and rd_wr_reg = '1' and ch_n_reg = x"1") else
                          '0';
   ep83_wrdata_req_end <= '1' when (term_cnt = g_EP83_WSIZE / (g_FT_DATA_WIDTH / 8) - 3 and rd_wr_reg = '1' and ch_n_reg = x"2") else
                          '0';

   -- ----------------------------------------------------------------------------
   -- counter to determine when to stop transfer
   -- ----------------------------------------------------------------------------
   term_cnt_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         term_cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if current_state = DATA_TRNSF then
            term_cnt <= term_cnt + 1;
         else
            term_cnt <= (others => '0');
         end if;
      end if;

   end process term_cnt_proc;

   -- ----------------------------------------------------------------------------
   -- counter to determine when to stop reading wr data buffer
   -- ----------------------------------------------------------------------------
   wr_data_req_cnt_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         wr_data_req_cnt <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if wr_data_req_int = '1' then
            wr_data_req_cnt <= wr_data_req_cnt + 1;
         else
            wr_data_req_cnt <= (others => '0');
         end if;
      end if;

   end process wr_data_req_cnt_proc;

   -- ----------------------------------------------------------------------------
   -- to latch values on enable signal
   -- ----------------------------------------------------------------------------
   rd_wr_reg_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         rd_wr_reg    <= '0';
         ch_n_reg     <= (others => '0');
         trnsf_en_reg <= '0';
      elsif (CLK'event and CLK = '1') then
         trnsf_en_reg <= TRNSF_EN;
         if TRNSF_EN = '1' then
            rd_wr_reg <= RD_WR;
            ch_n_reg  <= CH_N;
         end if;
      end if;

   end process rd_wr_reg_proc;

   -- ----------------------------------------------------------------------------
   -- fsm ready indication
   -- ----------------------------------------------------------------------------
   ready_proc : process (CLK) is
   begin

      if (CLK'event and CLK = '1') then
         if current_state = IDLE and TXE_N = '0' then
            READY <= '1';
         else
            READY <= '0';
         end if;
      end if;

   end process ready_proc;

   -- ----------------------------------------------------------------------------
   -- data bus control
   -- ----------------------------------------------------------------------------
   data_o_proc : process (CLK) is
   begin

      if (CLK'event and CLK = '1') then

         case current_state is

            when IDLE =>
               DATA_O  <= (others => '1');
               DATA_OE <= "101";
               WR_N    <= '1';
               BE_O    <= (others => '1');
               BE_OE   <= '1';

            when PREP_CMD =>
               DATA_O(g_FT_DATA_WIDTH - 1 downto 8) <= (others => '1');
               DATA_O(7 downto 0)                   <= "0000" & ch_n_reg;
               DATA_OE                              <= "101";
               WR_N                                 <= '0';
               BE_O                                 <= (g_FT_BE_WIDTH - 1 downto 1 => '0') & rd_wr_reg;
               BE_OE                                <= '1';

            when CMD =>
               if rd_wr_reg = '1' then
                  DATA_O(g_FT_DATA_WIDTH - 1 downto 8) <= (others => '1');
                  DATA_O(7 downto 0)                   <= "0000" & ch_n_reg;
                  DATA_OE                              <= "101";
                  WR_N                                 <= '0';
                  BE_O                                 <= (g_FT_BE_WIDTH - 1 downto 1 => '0') & rd_wr_reg;
                  BE_OE                                <= '1';
               else
                  DATA_OE <= "000";
                  WR_N    <= '0';
                  BE_OE   <= '0';
               end if;

            when BUS_TURN0 =>
               if rd_wr_reg = '1' then
                  DATA_O  <= WR_DATA;
                  DATA_OE <= "111";
                  WR_N    <= '0';
                  BE_O    <= (others => '1');
                  BE_OE   <= '1';
               else
                  DATA_OE <= "000";
                  WR_N    <= '0';
                  BE_OE   <= '0';
               end if;

            when BUS_TURN1 =>
               if rd_wr_reg = '1' then
                  DATA_O  <= WR_DATA;
                  DATA_OE <= "111";
                  WR_N    <= '0';
                  BE_O    <= (others => '1');
                  BE_OE   <= '1';
               else
                  DATA_OE <= "000";
                  WR_N    <= '0';
                  BE_OE   <= '0';
               end if;

            when DATA_TRNSF =>
               if rd_wr_reg = '1' then
                  DATA_O  <= WR_DATA;
                  DATA_OE <= "111";
                  WR_N    <= RXF_N;
                  BE_O    <= (others => '1');
                  BE_OE   <= '1';
               else
                  DATA_OE <= "000";
                  WR_N    <= RXF_N;
                  BE_OE   <= '0';
               end if;

            when others =>
               DATA_OE <= "000";
               WR_N    <= '1';
               BE_OE   <= '0';

         end case;

      end if;

   end process data_o_proc;

   -- ----------------------------------------------------------------------------
   -- WR_data_req signal
   -- ----------------------------------------------------------------------------
   wr_data_req_int_proc : process (CLK, RESET_N) is
   begin

      if RESET_N = '0' then
         wr_data_req_int <= '0';
      elsif (CLK'event and CLK = '1') then
         if current_state = PREP_CMD and rd_wr_reg = '1' then
            wr_data_req_int <= '1';
         elsif (ep82_wrdata_req_end = '1' or ep83_wrdata_req_end = '1') or (RXF_N = '1' and current_state = DATA_TRNSF) then
            wr_data_req_int <= '0';
         end if;
      end if;

   end process wr_data_req_int_proc;

   WR_DATA_REQ <= wr_data_req_int;

   -- ----------------------------------------------------------------------------
   -- state machine
   -- ----------------------------------------------------------------------------
   fsm_f : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         current_state <= IDLE;
      elsif (CLK'event and CLK = '1') then
         current_state <= next_state;
      end if;

   end process fsm_f;

   -- ----------------------------------------------------------------------------
   -- state machine combo
   -- ----------------------------------------------------------------------------
   fsm : process (current_state, trnsf_en_reg, rd_wr_reg, RXF_N, ep82_trnsf_end, ep83_trnsf_end) is
   begin

      next_state <= current_state;

      case current_state is

         when IDLE =>                       -- idle state

            if trnsf_en_reg = '1' then      -- if access is granted go to read or write command
               next_state <= PREP_CMD;
            end if;

         when PREP_CMD =>
            next_state <= CMD;

         when CMD =>                        -- command state, determine bus turn around length

            if rd_wr_reg = '0' then
               next_state <= BUS_TURN0;
            else
               next_state <= BUS_TURN1;
            end if;

         when BUS_TURN0 =>                  -- bus turn around state
            next_state <= BUS_TURN1;

         when BUS_TURN1 =>                  -- bus turn around state
            next_state <= DATA_TRNSF;

         when DATA_TRNSF =>                 -- data transfer state

            if RXF_N = '1' or ep82_trnsf_end = '1' or ep83_trnsf_end = '1' then
               next_state <= IDLE;
            end if;

         when others =>
            next_state <= IDLE;

      end case;

   end process fsm;

   -- ----------------------------------------------------------------------------
   -- Output registers
   -- ----------------------------------------------------------------------------
   rd_data_valid_proc : process (CLK) is
   begin

      if (CLK'event and CLK = '1') then
         RD_DATA_VALID <= rd_data_valid_int;
         RD_DATA       <= DATA_I;
      end if;

   end process rd_data_valid_proc;

end architecture arch;





