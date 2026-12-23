# ----------------------------------------------------------------------------
# FILE:          read_file_list.tcl
# DESCRIPTION:   Print the file lists of a module's file_list.tcl
# ----------------------------------------------------------------------------
# Usage: tclsh read_file_list.tcl <module>/file_list.tcl
#
# Sources file_list.tcl exactly as add_module.tcl does for Vivado, then prints
# one line per entry, after a marker line (file_list.tcl may print its own
# messages first):
#   LIMEDFB_FILE_LIST
#   SYNTH_SRC<TAB>/abs/path/src/a.vhd
#   SIM_SRC<TAB>/abs/path/tb/a_tb.vhd
#   DEP_MODULES<TAB>cdc
#   DEP_FILES<TAB>/abs/path/../spicfg/src/fpgacfg_pkg.vhd
#   IP<TAB>ip/my_ip.tcl
# Read by tools/sim/limedfb_sim.py.
# ----------------------------------------------------------------------------

if {$argc != 1} {
   puts stderr "usage: tclsh read_file_list.tcl <file_list.tcl>"
   exit 2
}

source [file normalize [lindex $argv 0]]

puts "LIMEDFB_FILE_LIST"
foreach var {SYNTH_SRC SIM_SRC DEP_MODULES DEP_FILES IP} {
   if {[info exists $var]} {
      foreach entry [set $var] {
         puts "$var\t$entry"
      }
   }
}
