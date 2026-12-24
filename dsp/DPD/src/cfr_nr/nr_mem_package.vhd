-- ----------------------------------------------------------------------------
-- FILE:  nr_mem_package.vhd
-- DESCRIPTION:  Define subtypes and types used in constructing memory arrays.
-- DATE:
-- AUTHOR(s):
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

package nr_mem_package is

   subtype st_mword16 is STD_LOGIC_VECTOR(15 downto 0);

   subtype st_mword18 is STD_LOGIC_VECTOR(17 downto 0);

   subtype st_mword25 is STD_LOGIC_VECTOR(24 downto 0);

   subtype st_mword26 is STD_LOGIC_VECTOR(25 downto 0);

   subtype st_mword36 is STD_LOGIC_VECTOR(35 downto 0);

   type t_MARRAY32X25 is array (31 downto 0) of st_mword25;

   type t_MARRAY16X26 is array (15 downto 0) of st_mword26;

   type t_MARRAY8X26 is array (7 downto 0) of st_mword26;

   type t_MARRAY4X26 is array (3 downto 0) of st_mword26;

   type t_MARRAY2X26 is array (1 downto 0) of st_mword26;

   type t_MARRAY16X36 is array (15 downto 0) of st_mword36;

   type t_MARRAY16X18 is array (15 downto 0) of st_mword18;

   type t_MARRAY16X16 is array (15 downto 0) of st_mword16;

   type t_MARRAY32X16 is array (31 downto 0) of st_mword16;

end package nr_mem_package;

