-- ----------------------------------------------------------------------------
-- FILE:          delay_ctrl_fsm.vhd
-- DESCRIPTION:   FSM for delay control
-- DATE:          April 03, 2022
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
--NOTES:
-- ----------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------
entity delay_ctrl_fsm is
   port (
      clk               : in std_logic;
      reset_n           : in std_logic;
      
      delay_en          : in  std_logic;
      delay_sel         : in  std_logic_vector(1 downto 0); --0 FCLK1, 1 - TX_DIQ(not supported), 2 - FLCK2(not supported), 3 - RX_DIQ
      delay_dir         : in  std_logic;
      delay_mode        : in  std_logic;  -- 0 - manual, 1 - auto
      -- default tap (DEL_VALUE, 0 to 127) of the selected DELAYF: the tap a delay reset
      -- (LOADN) loads. The automatic search steps from it down to tap 0, sweeps up to tap 127
      -- and moves back to the middle of the window from it.
      delay_def         : in  std_logic_vector(7 downto 0);
      delay_done        : out std_logic;
      delay_error       : out std_logic;
      -- window of the last successful automatic search, in DELAYF taps (0 to 127): first and
      -- last passing tap, both inclusive. Updated when the search reports done without error,
      -- held otherwise.
      win_min           : out std_logic_vector(7 downto 0);
      win_max           : out std_logic_vector(7 downto 0);
      --signals from sample compare module (required for automatic phase searching)
      smpl_cmp_en       : out std_logic;
      smpl_cmp_done     : in  std_logic;
      smpl_cmp_error    : in  std_logic;
      smpl_cmp_cnt      : out std_logic_vector(15 downto 0);
      --
      delayf_ctrl_en    : out std_logic; -- rising edge triggers dynamic phase shift
      delayf_ctrl_busy  : in  std_logic;  -- 1 - busy, 0 - not busy
      delayf_ctrl_done  : in  std_logic;  -- 1 - busy, 0 - not busy      
      delayf_ctrl_ndelay: out std_logic_vector(7 downto 0);	-- phase value in steps (max=128, min=0 resets to default delay)
      delayf_ctrl_dir   : out std_logic  -- 1- Decrease, 0- Increase 
   );
end delay_ctrl_fsm;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------
architecture arch of delay_ctrl_fsm is
--declare signals,  components here

--type state_type is (idle, reset_delay, move_delay, check_state, check_samples, min_found, max_found, move_to_middle, error, done);
--signal current_state, next_state : state_type;

signal delay_en_reg     : std_logic;
signal min_found_reg    : std_logic;
signal max_found_reg    : std_logic;
signal ndelay           : unsigned(delayf_ctrl_ndelay'length-1 downto 0);
signal ndelay_dir       : std_logic; -- direction of the delayf_ctrl request: 1 - decrease, 0 - increase
signal move_cnt         : unsigned(delayf_ctrl_ndelay'length-1 downto 0); -- current tap during the search (sweep from tap 0)

signal min_delay        : unsigned(delayf_ctrl_ndelay'length-1 downto 0);
signal delay_range      : unsigned(delayf_ctrl_ndelay'length-1 downto 0);
signal half_delay_range : unsigned(delayf_ctrl_ndelay'length-1 downto 0);
signal middle_delay     : unsigned(delayf_ctrl_ndelay'length-1 downto 0);

signal move_wait_cnt    : unsigned(3 downto 0);

signal last_pass        : unsigned(delayf_ctrl_ndelay'length-1 downto 0); -- last passing step of the window
signal win_min_reg      : std_logic_vector(delayf_ctrl_ndelay'length-1 downto 0);
signal win_max_reg      : std_logic_vector(delayf_ctrl_ndelay'length-1 downto 0);

signal smpl_cmp_done_reg :std_logic;

signal delayf_ctrl_en_reg : std_logic;
signal delayf_ctrl_done_reg : std_logic;

constant C_MAX_TAP : integer := 127; -- last DELAYF tap, the search sweeps taps 0 to C_MAX_TAP

--attribute syn_state_machine                  : boolean;
--attribute syn_state_machine of current_state : signal is true;
--attribute syn_encoding                    : string;
--attribute syn_encoding of current_state   : signal is "binary";
--attribute syn_encoding of next_state      : signal is "binary";

--attribute syn_enum_encoding : string;
--attribute syn_enum_encoding of state_type : type is "sequential"; 



--attribute enum_encoding: string;
--attribute enum_encoding of state_type: type is
--"0000 0001 0010 0011 0100 0101 0110 0111 1000 1001";
           




signal current_state, next_state, debug_curent_state : std_logic_vector(12 downto 0);

constant move_to_zero         : std_logic_vector(12 downto 0) := 13x"1000";
constant idle                 : std_logic_vector(12 downto 0) := 13x"0800";
constant reset_delay          : std_logic_vector(12 downto 0) := 13x"0400";
constant move_delay           : std_logic_vector(12 downto 0) := 13x"0200";
constant move_wait            : std_logic_vector(12 downto 0) := 13x"0100";
constant check_state          : std_logic_vector(12 downto 0) := 13x"0080";
constant check_smpl_cmp_done  : std_logic_vector(12 downto 0) := 13x"0040";
constant check_samples        : std_logic_vector(12 downto 0) := 13x"0020";
constant min_found            : std_logic_vector(12 downto 0) := 13x"0010";
constant max_found            : std_logic_vector(12 downto 0) := 13x"0008";
constant move_to_middle       : std_logic_vector(12 downto 0) := 13x"0004";
constant error                : std_logic_vector(12 downto 0) := 13x"0002";
constant done                 : std_logic_vector(12 downto 0) := 13x"0001";

attribute syn_encoding                    : string;
attribute syn_encoding of current_state   : signal is "safe,onehot";
attribute syn_encoding of next_state      : signal is "safe,onehot";

--attribute keep: boolean;
--attribute keep of debug_curent_state      : signal is true;


begin

-- ----------------------------------------------------------------------------
-- Input registers
-- ----------------------------------------------------------------------------
process(clk, reset_n)
begin
   if reset_n = '0' then 
      delay_en_reg         <= '0';
      smpl_cmp_done_reg    <= '0';
      delayf_ctrl_done_reg <= '0';
   elsif rising_edge(clk) then 
      delay_en_reg      <= delay_en;
      smpl_cmp_done_reg <= smpl_cmp_done;
      delayf_ctrl_done_reg <= delayf_ctrl_done;
   end if;
end process;

-- ----------------------------------------------------------------------------
-- State machine
-- ----------------------------------------------------------------------------
fsm_f : process(clk, reset_n)begin
	if(reset_n = '0')then
		current_state <= idle;
	elsif(clk'event and clk = '1')then 
		current_state <= next_state;
	end if;	
end process;


-- ----------------------------------------------------------------------------
-- State machine combo
-- ----------------------------------------------------------------------------
fsm : process(all) begin
	next_state <= current_state;
	case current_state is
	  
		when idle => 
         if delay_en_reg = '0' and delay_en = '1' then
            if delay_mode = '1' then 
               next_state <= reset_delay;
            else 
               next_state <= idle;
            end if;
         else 
            next_state <= idle;
         end if;
         
      when reset_delay =>
         if delayf_ctrl_done_reg ='0' AND delayf_ctrl_done = '1' then
            if min_found_reg = '1' AND max_found_reg ='1' then 
               next_state <= move_to_middle;
            else   
               next_state <= move_to_zero;
            end if;
         else
            next_state <= reset_delay;
         end if;
         
      -- The search starts at tap 0: step down from the default tap the reset loaded
      when move_to_zero =>
         if delayf_ctrl_done_reg ='0' AND delayf_ctrl_done = '1' then
            next_state <= check_smpl_cmp_done;
         else
            next_state <= move_to_zero;
         end if;

      when check_state =>
         if min_found_reg = '1' AND max_found_reg = '1' then 
            next_state <= reset_delay;
         else
            next_state <= check_smpl_cmp_done;
         end if;
         
      when check_smpl_cmp_done => 
         if smpl_cmp_done_reg = '1' OR smpl_cmp_done ='1' then
            next_state <= check_smpl_cmp_done;
         else 
            next_state <= check_samples;
         end if;
           
      when check_samples =>
         if smpl_cmp_done_reg = '0' AND smpl_cmp_done ='1' then
         
            if smpl_cmp_error = '0' AND min_found_reg = '0' AND max_found_reg = '0' then
               next_state <= min_found;
            elsif smpl_cmp_error = '0' AND min_found_reg = '1' AND max_found_reg = '1' then
               next_state <= done;
            elsif smpl_cmp_error = '1' AND min_found_reg = '1' AND max_found_reg = '0'then
               next_state <= max_found;
            elsif smpl_cmp_error = '1' AND min_found_reg = '1' AND max_found_reg = '1'then
               next_state <= error;
            else
               -- move_cnt is the tap just checked: stop at the last tap, the DELAYF does not
               -- move past it
               if move_cnt < C_MAX_TAP then
                  next_state <= move_delay;
               else
                  if min_found_reg = '1' then 
                     next_state <= max_found;
                  else 
                     next_state <= error;
                  end if;
               end if;
            end if;
            
         else 
            next_state <= check_samples;
         end if;
         
      when move_delay =>
         if delayf_ctrl_done_reg ='0' AND delayf_ctrl_done = '1' then 
            next_state <= move_wait;
         else 
            next_state <= move_delay;
         end if;
         
      when move_wait => 
         if unsigned(move_wait_cnt) > 0 then 
            next_state <= move_wait;
         else 
            next_state <= check_state;
         end if;
         
         
      when move_to_middle =>
         if delayf_ctrl_done_reg ='0' AND delayf_ctrl_done = '1' then 
            next_state <= check_smpl_cmp_done;
         else 
            next_state <= move_to_middle;
         end if;
         
      when min_found => 
         next_state <= check_state;
         
      when max_found => 
         next_state <= check_state;
         
      when done => 
         next_state <= idle;
      
      when error => 
         next_state <= idle;
           
      when others =>
         next_state <= idle;
      
   end case;
end process fsm;


-- Middle of the passing window (first to last passing tap), in taps
delay_range <= last_pass - min_delay;
half_delay_range <= '0' & delay_range(delay_range'length-1 downto 1);
middle_delay <= min_delay + half_delay_range;
-- ----------------------------------------------------------------------------
-- FSM dependant registers
-- ----------------------------------------------------------------------------
process(clk, reset_n)
begin
   if reset_n = '0' then 
      ndelay               <= (others=>'0');
      ndelay_dir           <= '0';
      delayf_ctrl_en_reg   <= '0';
      smpl_cmp_en          <= '0';
      min_found_reg        <= '0';
      max_found_reg        <= '0';
      move_cnt             <= (others=>'0');
      min_delay            <= (others=>'0');
      delay_done           <= '0';
      delay_error          <= '0';
      move_wait_cnt        <= (others=>'0');
   elsif rising_edge(clk) then 
      -- delayf_ctrl request: ndelay = 0 is a delay reset (LOADN, tap = delay_def), otherwise
      -- ndelay single-tap moves in the direction ndelay_dir
      if current_state = reset_delay then 
         ndelay     <= (others=>'0');
         ndelay_dir <= '0';
      elsif current_state = move_to_zero then
         -- delay_def = 0: a request of 0 reloads tap 0
         ndelay     <= unsigned(delay_def);
         ndelay_dir <= '1';
      elsif current_state = move_to_middle then 
         -- from the default tap to the middle; equal: a request of 0 reloads the default tap
         if middle_delay < unsigned(delay_def) then
            ndelay     <= unsigned(delay_def) - middle_delay;
            ndelay_dir <= '1';
         else
            ndelay     <= middle_delay - unsigned(delay_def);
            ndelay_dir <= '0';
         end if;
      else 
         ndelay     <= to_unsigned(1, ndelay'length);
         ndelay_dir <= '0';
      end if;
      
      if (current_state=move_delay OR current_state = reset_delay OR current_state = move_to_zero OR current_state = move_to_middle ) AND delayf_ctrl_en_reg ='0' then
         delayf_ctrl_en_reg <= '1';
      elsif (delayf_ctrl_done_reg = '0' AND delayf_ctrl_done = '1') OR current_state = idle then 
         delayf_ctrl_en_reg <= '0';
      else 
         delayf_ctrl_en_reg <= delayf_ctrl_en_reg;
      end if;
      
      if current_state = check_samples then 
         smpl_cmp_en <= '1';
      else 
         smpl_cmp_en <= '0';
      end if;
      
      if current_state = min_found then 
         min_found_reg <= '1';
      elsif current_state = idle then
         min_found_reg <= '0';
      else   
         min_found_reg <= min_found_reg;
      end if;
      
      if current_state = max_found then 
         max_found_reg <= '1';
      elsif current_state = idle then
         max_found_reg <= '0';
      else   
         max_found_reg <= max_found_reg;
      end if;
      
      
      if current_state = idle then 
         move_cnt <= (others=>'0');
      elsif current_state = move_delay AND delayf_ctrl_en_reg = '0' then 
         move_cnt <= move_cnt + 1;
      else 
         move_cnt <= move_cnt;
      end if;
      
      if current_state = min_found then 
         min_delay <= move_cnt;
      elsif current_state = idle then 
         min_delay <= (others=>'0');
      else 
         min_delay <= min_delay;
      end if;
      
      if current_state = done OR current_state = error then 
         delay_done <= '1';
      elsif delay_en_reg = '0' and delay_en = '1' then 
         delay_done <= '0';
      else 
         delay_done <= delay_done;
      end if;
      
      if current_state = done then 
         delay_error <= '0';
      elsif current_state = error then 
         delay_error <= '1';
      elsif delay_en_reg = '0' and delay_en = '1' then 
         delay_error <= '0';
      else 
         delay_error <= delay_error;
      end if;
      
      if current_state = move_wait then 
         move_wait_cnt <= move_wait_cnt - 1;
      else 
         move_wait_cnt <= (others=>'1');
      end if;
      
   end if;
end process;

-- ----------------------------------------------------------------------------
-- Last passing tap of the window (passing compares before max_found) and the search
-- window readback. The window ends at the first failing tap after it or at C_MAX_TAP.
-- ----------------------------------------------------------------------------
process(clk, reset_n)
begin
   if reset_n = '0' then
      last_pass   <= (others=>'0');
      win_min_reg <= (others=>'0');
      win_max_reg <= (others=>'0');
   elsif rising_edge(clk) then
      if current_state = check_samples AND smpl_cmp_done_reg = '0' AND smpl_cmp_done = '1' AND
         smpl_cmp_error = '0' AND max_found_reg = '0' then
         last_pass <= move_cnt;
      end if;

      if current_state = done then
         win_min_reg <= std_logic_vector(min_delay);
         win_max_reg <= std_logic_vector(last_pass);
      end if;
   end if;
end process;

win_min <= win_min_reg;
win_max <= win_max_reg;

-- ----------------------------------------------------------------------------
-- output ports
-- ----------------------------------------------------------------------------
delayf_ctrl_ndelay <= std_logic_vector(ndelay);

delayf_ctrl_en    <= delayf_ctrl_en_reg;
delayf_ctrl_dir   <= ndelay_dir;


  
end arch;   