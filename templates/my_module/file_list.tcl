puts file_list
set script_path [file dirname [file normalize [info script]]]
puts $script_path


##################################################################
# Dependencies
##################################################################
set DEP_MODULES [list \
]

set DEP_FILES [ list \
]


##################################################################
# Synthesis files
##################################################################
set SYNTH_SRC [list \
   $script_path/src/my_module.vhd       \
]


##################################################################
# Simulation files
##################################################################
set SIM_SRC [list \
   $script_path/../../tools/sim/vhdl/limedfb_tb_pkg.vhd \
   $script_path/tb/my_module_tb.vhd     \
]


##################################################################
# IP cores
##################################################################
set IP [list \
]
