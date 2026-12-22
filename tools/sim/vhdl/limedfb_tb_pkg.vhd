-- ----------------------------------------------------------------------------
-- FILE:          limedfb_tb_pkg.vhd
-- DESCRIPTION:   Common checking helpers for LimeDFB self-checking testbenches
-- DATE:          2026-12-22
-- AUTHOR(s):     Lime Microsystems
-- REVISIONS:
-- ----------------------------------------------------------------------------

-- ----------------------------------------------------------------------------
-- NOTES:
-- Plain VHDL-2008, no framework dependency, so testbenches also run in
-- Vivado xsim, NVC or Questa.
--
-- Contract with tools/sim/limedfb_sim.py:
--   * Every failed check is reported with severity error and counted.
--   * tb_finish prints "LIMEDFB_TB: PASSED" or "LIMEDFB_TB: FAILED" and stops
--     the simulation with status 0 or 1.
--   * The runner treats a test as passed only if the simulator exits with 0,
--     the PASSED marker is present and no error/failure was reported.
--     A testbench that never calls tb_finish (hang, stop-time reached) fails.
-- ----------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package limedfb_tb_pkg is

   -- Print an informational message with simulation time.
   procedure tb_info (msg : string);

   -- Generic checks. Failures are counted and reported, simulation continues.
   procedure check (cond : boolean; msg : string := "check failed");

   procedure check_equal (got, exp : std_logic_vector; msg : string := "");
   procedure check_equal (got, exp : unsigned; msg : string := "");
   procedure check_equal (got, exp : signed; msg : string := "");
   procedure check_equal (got, exp : std_logic; msg : string := "");
   procedure check_equal (got, exp : integer; msg : string := "");
   procedure check_equal (got, exp : boolean; msg : string := "");

   -- Number of failed checks so far.
   impure function tb_error_count return natural;

   -- Number of checks executed so far (passed and failed).
   impure function tb_check_count return natural;

   -- Print summary and end simulation. Call once from the main test process.
   procedure tb_finish;

   -- Wait for n rising edges of clk.
   procedure wait_clk (signal clk : in std_logic; n : positive := 1);

end package limedfb_tb_pkg;

package body limedfb_tb_pkg is

   type t_COUNTER is protected
      procedure pass;
      procedure fail;
      impure function errors return natural;
      impure function checks return natural;
   end protected t_COUNTER;

   type t_COUNTER is protected body
      variable n_checks : natural := 0;
      variable n_errors : natural := 0;
      procedure pass is
      begin
         n_checks := n_checks + 1;
      end procedure;
      procedure fail is
      begin
         n_checks := n_checks + 1;
         n_errors := n_errors + 1;
      end procedure;
      impure function errors return natural is
      begin
         return n_errors;
      end function;
      impure function checks return natural is
      begin
         return n_checks;
      end function;
   end protected body t_COUNTER;

   shared variable counter : t_COUNTER;

   function prefix (msg : string) return string is
   begin
      if msg'length = 0 then
         return "";
      end if;
      return msg & ": ";
   end function;

   procedure tb_info (msg : string) is
   begin
      report msg severity note;
   end procedure;

   procedure check (cond : boolean; msg : string := "check failed") is
   begin
      if cond then
         counter.pass;
      else
         counter.fail;
         report msg severity error;
      end if;
   end procedure;

   procedure check_equal (got, exp : std_logic_vector; msg : string := "") is
   begin
      -- Element-wise by position; "-" in exp is a don't-care, X/U in got fails.
      if got'length = exp'length and std_match(got, exp) and not is_x(got) then
         counter.pass;
      else
         counter.fail;
         report prefix(msg) & "got 0x" & to_hstring(got) & ", expected 0x" & to_hstring(exp)
            severity error;
      end if;
   end procedure;

   procedure check_equal (got, exp : unsigned; msg : string := "") is
   begin
      check_equal(std_logic_vector(got), std_logic_vector(exp), msg);
   end procedure;

   procedure check_equal (got, exp : signed; msg : string := "") is
   begin
      check_equal(std_logic_vector(got), std_logic_vector(exp), msg);
   end procedure;

   procedure check_equal (got, exp : std_logic; msg : string := "") is
   begin
      if got = exp then
         counter.pass;
      else
         counter.fail;
         report prefix(msg) & "got '" & std_logic'image(got) & "', expected '"
            & std_logic'image(exp) & "'" severity error;
      end if;
   end procedure;

   procedure check_equal (got, exp : integer; msg : string := "") is
   begin
      if got = exp then
         counter.pass;
      else
         counter.fail;
         report prefix(msg) & "got " & integer'image(got) & ", expected "
            & integer'image(exp) severity error;
      end if;
   end procedure;

   procedure check_equal (got, exp : boolean; msg : string := "") is
   begin
      if got = exp then
         counter.pass;
      else
         counter.fail;
         report prefix(msg) & "got " & boolean'image(got) & ", expected "
            & boolean'image(exp) severity error;
      end if;
   end procedure;

   impure function tb_error_count return natural is
   begin
      return counter.errors;
   end function;

   impure function tb_check_count return natural is
   begin
      return counter.checks;
   end function;

   procedure tb_finish is
   begin
      if counter.errors = 0 and counter.checks > 0 then
         report "LIMEDFB_TB: PASSED (" & integer'image(counter.checks) & " checks)"
            severity note;
         std.env.stop(0);
      elsif counter.checks = 0 then
         -- A testbench that checks nothing is not a passing testbench.
         report "LIMEDFB_TB: FAILED (no checks executed)" severity note;
         std.env.stop(1);
      else
         report "LIMEDFB_TB: FAILED (" & integer'image(counter.errors) & " of "
            & integer'image(counter.checks) & " checks failed)" severity note;
         std.env.stop(1);
      end if;
      wait;
   end procedure;

   procedure wait_clk (signal clk : in std_logic; n : positive := 1) is
   begin
      for i in 1 to n loop
         wait until rising_edge(clk);
      end loop;
   end procedure;

end package body limedfb_tb_pkg;
