-- ----------------------------------------------------------------------------
-- FILE:   FT601_arb.vhd
-- DESCRIPTION:  FT601 arbitrator
-- DATE:  May 13, 2016
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity ft601_arb is
   generic (
      g_FT_DATA_WIDTH     : integer := 32;
      g_EP82_FIFO_RWIDTH  : integer := 10;
      g_EP82_WSIZE        : integer := 64;     -- packet size in bytes, has to be multiple of 4 bytes
      g_EP83_FIFO_RWIDTH  : integer := 10;
      g_EP83_WSIZE        : integer := 2048    -- packet size in bytes, has to be multiple of 4 bytes
   );
   port (
      -- input ports
      CLK               : in    std_logic;
      RESET_N           : in    std_logic;
      ENABLE            : in    std_logic;
      -- control EP PC->FPGA
      EP02_FIFO_DATA    : out   std_logic_vector(g_FT_DATA_WIDTH - 1 downto 0);
      EP02_FIFO_WR      : out   std_logic;
      EP02_FIFO_WREMPTY : in    std_logic;
      -- control EP FPGA->PC
      EP82_FIFO_DATA    : in    std_logic_vector(g_FT_DATA_WIDTH - 1 downto 0);
      EP82_FIFO_RD      : out   std_logic;
      EP82_FIFO_RDUSEDW : in    std_logic_vector(g_EP82_FIFO_RWIDTH - 1 downto 0);
      -- stream EP PC->FPGA
      EP03_FIFO_DATA    : out   std_logic_vector(g_FT_DATA_WIDTH - 1 downto 0);
      EP03_FIFO_WR      : out   std_logic;
      EP03_FIFO_WREMPTY : in    std_logic;
      -- stream EP FPGA->PC
      EP83_FIFO_DATA    : in    std_logic_vector(g_FT_DATA_WIDTH - 1 downto 0);
      EP83_FIFO_RD      : out   std_logic;
      EP83_FIFO_RDUSEDW : in    std_logic_vector(g_EP83_FIFO_RWIDTH - 1 downto 0);
      -- fsm controll signals
      FSM_EPGO          : out   std_logic;
      FSM_RDWR          : out   std_logic;                   -- 0- MASTER RD (PC->FPGA), 1-MASTER WR (FPGA->PC)
      FSM_CH            : out   std_logic_vector(3 downto 0);
      FSM_RDY           : in    std_logic;
      FSM_RDDATA_VALID  : in    std_logic;
      FSM_RDDATA        : in    std_logic_vector(g_FT_DATA_WIDTH - 1 downto 0);
      FSM_WRDATA_REQ    : in    std_logic;
      FSM_WRDATA        : out   std_logic_vector(g_FT_DATA_WIDTH - 1 downto 0);

      EP_STATUS         : in    std_logic_vector(7 downto 0) -- 0 - EP is ready
   );
end entity ft601_arb;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of ft601_arb is

   type t_STATE is (
      IDLE, CHECK_PRIORITY, CHECK_EP02, CHECK_EP82, CHECK_EP03, CHECK_EP83,
      GO_EP02, GO_EP82, GO_EP03, GO_EP83
   );

   signal current_state, next_state : t_STATE;

   signal en_ep02                   : std_logic;
   signal en_ep82                   : std_logic;
   signal en_ep03                   : std_logic;
   signal en_ep83                   : std_logic;

   signal ep_priority               : unsigned(1 downto 0);
   signal ep_checked                : std_logic;

   attribute syn_keep : boolean;
   attribute syn_keep of current_state, next_state : signal is true;

begin

   -- endpoint ready signals, indicates when transfer can occur
   en_ep02 <= '1' when EP02_FIFO_WREMPTY = '1'                     and EP_STATUS(4) = '0'  and FSM_RDY = '1' else
              '0';
   en_ep82 <= '1' when unsigned(EP82_FIFO_RDUSEDW) >= g_EP82_WSIZE / (g_FT_DATA_WIDTH / 8) and EP_STATUS(0) = '0'  and FSM_RDY = '1' else
              '0';
   en_ep03 <= '1' when EP03_FIFO_WREMPTY = '1'                     and EP_STATUS(5) = '0'  and FSM_RDY = '1' else
              '0';
   en_ep83 <= '1' when unsigned(EP83_FIFO_RDUSEDW) >= g_EP83_WSIZE / (g_FT_DATA_WIDTH / 8) and EP_STATUS(1) = '0'  and FSM_RDY = '1' else
              '0';

   -- indicates when endpoint status was checked
   ep_checked <= '1' when current_state = CHECK_EP02 or current_state = CHECK_EP82 or
                          current_state = CHECK_EP03 or current_state = CHECK_EP83 else
                 '0';

   -- endpoint fifo signals
   EP02_FIFO_WR   <= FSM_RDDATA_VALID when ep_priority = 1 else
                     '0';
   EP02_FIFO_DATA <= FSM_RDDATA;

   EP82_FIFO_RD <= FSM_WRDATA_REQ when ep_priority = 2 else
                   '0';

   EP03_FIFO_WR   <= FSM_RDDATA_VALID when ep_priority = 3 else
                     '0';
   EP03_FIFO_DATA <= FSM_RDDATA;

   EP83_FIFO_RD <= FSM_WRDATA_REQ when ep_priority = 0 else
                   '0';

   -- fsm_wrdata     <=EP82_fifo_data when ep_priority=2 else
   --            EP83_fifo_data when ep_priority=0 else (others=>'0');

   FSM_WRDATA <= EP82_FIFO_DATA when ep_priority = 2 else
                 EP83_FIFO_DATA;

   -- process(clk)
   -- begin
   -- if (clk'event AND clk = '1') then
   -- if ep_priority=2 then
   -- fsm_wrdata <= EP82_fifo_data;
   -- else
   -- fsm_wrdata <= EP83_fifo_data;
   -- end if;
   -- end if;
   -- end process;

   -- ----------------------------------------------------------------------------
   -- Transfer start signal to FTDI FSM
   -- ----------------------------------------------------------------------------
   fsm_epgo_proc : process (current_state) is
   begin

      if current_state = GO_EP02 or current_state = GO_EP82 or
         current_state = GO_EP03 or current_state = GO_EP83 then
         FSM_EPGO <= '1';
      else
         FSM_EPGO <= '0';
      end if;

   end process fsm_epgo_proc;

   -- ----------------------------------------------------------------------------
   -- Direction control signal
   -- ----------------------------------------------------------------------------
   fsm_rdwr_proc : process (current_state) is
   begin

      if current_state = GO_EP02 or current_state = GO_EP03 then
         FSM_RDWR <= '0';
      else
         FSM_RDWR <= '1';
      end if;

   end process fsm_rdwr_proc;

   -- ----------------------------------------------------------------------------
   -- Channel control signal
   -- ----------------------------------------------------------------------------
   fsm_ch_proc : process (current_state) is
   begin

      if current_state = GO_EP02 or current_state = GO_EP82 then
         FSM_CH <= x"1";
      else
         FSM_CH <= x"2";
      end if;

   end process fsm_ch_proc;

   -- ----------------------------------------------------------------------------
   -- Endpoint priority counter
   -- ----------------------------------------------------------------------------
   ep_priority_proc : process (CLK, RESET_N) is
   begin

      if (RESET_N = '0') then
         ep_priority <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if ep_checked = '1' then
            ep_priority <= ep_priority + 1;
         else
            ep_priority <= ep_priority;
         end if;
      end if;

   end process ep_priority_proc;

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
   fsm : process (current_state, ENABLE, FSM_RDY, en_ep02, en_ep82, en_ep03, en_ep83, ep_priority) is
   begin

      next_state <= current_state;

      case current_state is

         when IDLE =>                -- idle state, wait for enable

            if ENABLE = '1' then
               next_state <= CHECK_PRIORITY;
            else
               next_state <= IDLE;
            end if;

         when CHECK_PRIORITY =>      -- if FTDI fsm is ready check endpoint status

            if FSM_RDY = '1' then
               if  ep_priority = 0 then
                  next_state <= CHECK_EP02;
               elsif ep_priority = 1 then
                  next_state <= CHECK_EP82;
               elsif ep_priority = 2 then
                  next_state <= CHECK_EP03;
               else
                  next_state <= CHECK_EP83;
               end if;
            else
               next_state <= CHECK_PRIORITY;
            end if;

         when CHECK_EP02 =>          -- check EP02 status

            if en_ep02 = '1' then
               next_state <= GO_EP02;
            else
               next_state <= CHECK_PRIORITY;
            end if;

         when CHECK_EP82 =>          -- check EP82 status

            if en_ep82 = '1' then
               next_state <= GO_EP82;
            else
               next_state <= CHECK_PRIORITY;
            end if;

         when CHECK_EP03 =>          -- check EP03 status

            if en_ep03 = '1' then
               next_state <= GO_EP03;
            else
               next_state <= CHECK_PRIORITY;
            end if;

         when CHECK_EP83 =>          -- check EP83 status

            if en_ep83 = '1' then
               next_state <= GO_EP83;
            else
               if ENABLE = '1' then
                  next_state <= CHECK_PRIORITY;
               else
                  next_state <= IDLE;
               end if;
            end if;

         when GO_EP02 =>             -- start transfer from EP02

            if FSM_RDY = '0' then
               next_state <= CHECK_PRIORITY;
            else
               next_state <= GO_EP02;
            end if;

         when GO_EP82 =>             -- start transfer to EP82

            if FSM_RDY = '0' then
               next_state <= CHECK_PRIORITY;
            else
               next_state <= GO_EP82;
            end if;

         when GO_EP03 =>             -- start transfer from EP03

            if FSM_RDY = '0' then
               next_state <= CHECK_PRIORITY;
            else
               next_state <= GO_EP03;
            end if;

         when GO_EP83 =>             -- start transfer from EP83

            if FSM_RDY = '0' then
               next_state <= CHECK_PRIORITY;
            else
               next_state <= GO_EP83;
            end if;

         when others =>
            next_state <= IDLE;

      end case;

   end process fsm;

end architecture arch;





