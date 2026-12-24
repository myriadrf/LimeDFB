-- ----------------------------------------------------------------------------
-- FILE:   file_name.vhd
-- DESCRIPTION:  describe
-- DATE:  Feb 13, 2014
-- AUTHOR(s):  Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ----------------------------------------------------------------------------
-- Entity declaration
-- ----------------------------------------------------------------------------

entity test_data_dd is
   port (
      -- input ports
      CLK         : in    std_logic;
      RESET_N     : in    std_logic;
      FR_START    : in    std_logic;
      MIMO_EN     : in    std_logic;

      DATA_H      : out   std_logic_vector(12 downto 0);
      DATA_L      : out   std_logic_vector(12 downto 0)

   -- output ports
   );
end entity test_data_dd;

-- ----------------------------------------------------------------------------
-- Architecture
-- ----------------------------------------------------------------------------

architecture arch of test_data_dd is

   -- declare signals,  components here
   signal cnt_h       : unsigned (11 downto 0);
   signal cnt_l       : unsigned (11 downto 0);

   signal iq_sel      : std_logic;
   signal iq_sel_out  : std_logic;

begin

   iq_sel_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         iq_sel <= '0';
      elsif (CLK'event and CLK = '1') then
         iq_sel <= not iq_sel;
      end if;

   end process iq_sel_proc;

   cnt_h_proc : process (RESET_N, CLK) is
   begin

      if RESET_N = '0' then
         cnt_h <= "000000000001";
         cnt_l <= (others => '0');
      elsif (CLK'event and CLK = '1') then
         if iq_sel = '0' then
            cnt_h <= cnt_h + 2;
            cnt_l <= cnt_l + 2;
         else
            cnt_h <= cnt_h;
            cnt_l <= cnt_l;
         end if;
      end if;

   end process cnt_h_proc;

   iq_sel_out <= iq_sel when FR_START = '0' else
                 not iq_sel;

   DATA_L <= iq_sel_out & std_logic_vector(cnt_l);
   DATA_H <= iq_sel_out & std_logic_vector(cnt_h);

end architecture arch;




