-- ----------------------------------------------------------------------------
-- FILE:          axis_chnl_combiner.vhd
-- DESCRIPTION:   Combines separate channels into full word axi stream
-- DATE:          09:45 2025-07-14
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity axis_chnl_combiner is
   generic (
      g_DATA_WIDTH      : integer := 128;
      g_N_CHANNELS      : integer := 4;
      g_CHANNEL_WIDTH   : integer := 32
   );
   port (
      ACLK                 : in    std_logic;
      ARESETN              : in    std_logic;
      -- AXI Stream Write Interface
      S_AXIS_TDATA         : in    std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      S_AXIS_TKEEP         : in    std_logic_vector(g_DATA_WIDTH / 8 - 1 downto 0);
      S_AXIS_TUSER         : in    std_logic_vector(g_N_CHANNELS - 1 downto 0);
      S_AXIS_TLAST         : in    std_logic;
      S_AXIS_TVALID        : in    std_logic;
      S_AXIS_TREADY        : out   std_logic;
      -- AXI Stream Read Interface
      M_AXIS_TDATA         : out   std_logic_vector(g_DATA_WIDTH - 1 downto 0);
      M_AXIS_TKEEP         : out   std_logic_vector(g_DATA_WIDTH / 8 - 1 downto 0);
      M_AXIS_TLAST         : out   std_logic;
      M_AXIS_TVALID        : out   std_logic;
      M_AXIS_TREADY        : in    std_logic;
      -- Debug
      DEBUG_WRITE_POINTER  : out   std_logic_vector(4 downto 0);
      DEBUG_READ_POINTER   : out   std_logic_vector(4 downto 0);
      DEBUG_WRUSEDW        : out   std_logic_vector(4 downto 0);
      DEBUG_PIPELINE_EN    : out   std_logic_vector(2 downto 0)
   );
end entity axis_chnl_combiner;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture rtl of axis_chnl_combiner is

   -- Stage 0: input registers
   signal s_axis_tready_reg  : std_logic;
   signal s_axis_tdata_reg   : std_logic_vector(S_AXIS_TDATA'length - 1 downto 0);
   signal s_axis_tkeep_reg   : std_logic_vector(S_AXIS_TKEEP'length - 1 downto 0);
   signal s_axis_tuser_reg   : std_logic_vector(S_AXIS_TUSER'length - 1 downto 0);
   signal pipeline_en        : std_logic;

   -- Stage 1: samples of the enabled channels only

   type t_BYTE_ARRAY is array (0 to 3) of std_logic_vector(31 downto 0);

   signal byte_array         : t_BYTE_ARRAY;
   signal valid_byte_count   : unsigned(3 downto 0);
   signal pipeline_en_stage1 : std_logic;

   -- Stage 2: sample accumulator

   type t_BYTE_ACCUM is array (0 to 15) of std_logic_vector(31 downto 0);

   signal byte_accum         : t_BYTE_ACCUM;
   signal byte_accum_tkeep   : std_logic_vector(15 downto 0);
   signal pipeline_en_stage2 : std_logic;

   -- Accumulator pointers
   signal write_pointer      : unsigned(4 downto 0);
   signal wrptr              : unsigned(3 downto 0);
   signal read_pointer       : unsigned(4 downto 0);
   signal rdptr              : unsigned(3 downto 0);
   signal wrusedw            : unsigned(4 downto 0);

   -- Output
   signal m_axis_tdata_reg   : std_logic_vector(M_AXIS_TDATA'length - 1 downto 0);
   signal m_axis_tvalid_reg  : std_logic;

begin

   DEBUG_WRITE_POINTER <= std_logic_vector(write_pointer);
   DEBUG_READ_POINTER  <= std_logic_vector(read_pointer);
   DEBUG_WRUSEDW       <= std_logic_vector(wrusedw);

   DEBUG_PIPELINE_EN <= pipeline_en_stage2 & pipeline_en_stage1 & pipeline_en;

   -- ----------------------------------------------------------------------------
   -- Read pointer
   -- ----------------------------------------------------------------------------
   read_pointer_proc : process (ACLK, ARESETN) is
   begin

      if ARESETN = '0' then
         read_pointer <= (others => '0');
      elsif rising_edge(ACLK) then
         if M_AXIS_TREADY = '1' and m_axis_tvalid_reg = '1' then
            read_pointer <= read_pointer + 4;
         end if;
      end if;

   end process read_pointer_proc;

   rdptr <= read_pointer(read_pointer'left - 1 downto 0);
   wrptr <= write_pointer(write_pointer'left - 1 downto 0);

   -- ----------------------------------------------------------------------------
   -- Stage0: Input registers
   -- ----------------------------------------------------------------------------
   s_axis_tdata_reg_proc : process (ACLK, ARESETN) is
   begin

      if ARESETN = '0' then
         s_axis_tdata_reg <= (others => '0');
         s_axis_tkeep_reg <= (others => '0');
         s_axis_tuser_reg <= (others => '0');
         pipeline_en      <= '0';
      elsif rising_edge(ACLK) then
         if S_AXIS_TVALID = '1' and s_axis_tready_reg = '1' then
            s_axis_tdata_reg <= S_AXIS_TDATA;
            s_axis_tkeep_reg <= S_AXIS_TKEEP;
            s_axis_tuser_reg <= S_AXIS_TUSER;
         end if;

         if S_AXIS_TVALID = '1' and s_axis_tready_reg = '1' then
            pipeline_en <= '1';
         else
            pipeline_en <= '0';
         end if;
      end if;

   end process s_axis_tdata_reg_proc;

   -- ----------------------------------------------------------------------------
   -- Stage1: Capture only valid bytes
   -- ----------------------------------------------------------------------------
   pipeline_en_stage1_proc : process (ACLK, ARESETN) is

      variable count : integer range 0 to byte_array'length := 0;

   begin

      if ARESETN = '0' then
         pipeline_en_stage1 <= '0';
         valid_byte_count   <= (others => '0');
         byte_array         <= (others => (others => '0'));
      elsif rising_edge(ACLK) then
         count := 0;
         if pipeline_en = '1' then
            for i in 0 to s_axis_tuser_reg'length - 1 loop
               if s_axis_tuser_reg(i) = '1' then
                  byte_array(count) <= s_axis_tdata_reg(32 * i + 31 downto 32 * i);
                  count             := count + 1;
               end if;
            end loop;
            valid_byte_count   <= to_unsigned(count, valid_byte_count'length);
            pipeline_en_stage1 <= '1';
         else
            pipeline_en_stage1 <= '0';
         end if;
      end if;

   end process pipeline_en_stage1_proc;

   -- ----------------------------------------------------------------------------
   -- Stage2: Accumulate valid bytes
   -- ----------------------------------------------------------------------------
   pipeline_en_stage2_proc : process (ACLK, ARESETN) is

      constant c_COLUMNS : natural := byte_array'length;
      constant c_ROWS    : natural := (byte_accum'length / c_COLUMNS);

      variable target_row : integer range 0 to c_ROWS - 1        := 0;
      variable lane       : integer range 0 to byte_array'length := 0;

   begin

      if ARESETN = '0' then
         pipeline_en_stage2 <= '0';
         write_pointer      <= (others => '0');
         byte_accum         <= (others => (others => '0'));
         byte_accum_tkeep   <= (others => '0');
      elsif rising_edge(ACLK) then
         if pipeline_en_stage1 = '1' then
            byte_accum_tkeep <= (others => '0');
            -- Treat byte_accum as a 4x4 matrix of 32-bit words.
            -- Consecutive words always target distinct columns.
            -- Write all active columns in parallel to avoid priority logic.
            for column in 0 to c_COLUMNS - 1 loop
               target_row := to_integer(wrptr) / c_COLUMNS;
               -- Wrap to next row when current one overflows.
               if column < (to_integer(wrptr) mod c_COLUMNS) then
                  target_row := (target_row + 1) mod c_ROWS;
               end if;
               lane := (column - to_integer(wrptr)) mod c_COLUMNS;
               if lane < valid_byte_count then
                  -- Individual write enables for each row.
                  for row in 0 to c_ROWS - 1 loop
                     if target_row = row then
                        byte_accum(c_COLUMNS * row + column)       <= byte_array(lane);
                        byte_accum_tkeep(c_COLUMNS * row + column) <= '1';
                     end if;
                  end loop;
               end if;
            end loop;
            write_pointer      <= write_pointer + valid_byte_count;
            pipeline_en_stage2 <= '1';
         else
            pipeline_en_stage2 <= '0';
         end if;
      end if;

   end process pipeline_en_stage2_proc;

   -- ----------------------------------------------------------------------------
   -- Accumulator fill level
   -- ----------------------------------------------------------------------------
   wrusedw_proc : process (all) is
   begin

      wrusedw <= write_pointer - read_pointer;

   end process wrusedw_proc;

   m_axis_tvalid_reg_proc : process (all) is
   begin

      if wrusedw > 3 then
         m_axis_tvalid_reg <= '1';
      else
         m_axis_tvalid_reg <= '0';
      end if;

   end process m_axis_tvalid_reg_proc;

   m_axis_tdata_reg_proc : process (all) is
   begin

      m_axis_tdata_reg <= byte_accum(to_integer(rdptr + 3)) & byte_accum(to_integer(rdptr + 2)) &
                          byte_accum(to_integer(rdptr + 1)) & byte_accum(to_integer(rdptr));

   end process m_axis_tdata_reg_proc;

   -- Reserve space for both pipeline stages and the incoming transfer.
   -- With no output transfer, the wrusedw limit is 16 - 4 (stage 1) - 4 (stage 0) - 4 (input) = 4.
   -- A simultaneous output transfer frees 4 samples, raising the limit to 8.
   s_axis_tready_reg <= '1' when (ARESETN = '1' and
                                    ((M_AXIS_TREADY = '1' and wrusedw <= 8) or (wrusedw <= 4))) else
                        '0';

   -- ----------------------------------------------------------------------------
   -- Output ports
   -- ----------------------------------------------------------------------------
   S_AXIS_TREADY <= s_axis_tready_reg;

   M_AXIS_TVALID <= m_axis_tvalid_reg;
   M_AXIS_TDATA  <= m_axis_tdata_reg;
   M_AXIS_TKEEP  <= (others => '1');
   M_AXIS_TLAST  <= '1';

end architecture rtl;
