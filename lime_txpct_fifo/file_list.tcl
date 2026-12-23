puts file_list
set script_path [file dirname [file normalize [info script]]]
puts $script_path


##################################################################
# Dependencies
##################################################################
set DEP_MODULES [list \
]

set DEP_FILES [ list \
   $script_path/../simple_dual_port_ram/src/simple_dual_port_ram.vhd \
]


##################################################################
# Synthesis files
##################################################################
set SYNTH_SRC [list \
   $script_path/src/lime_txpct_fifo.vhd       \
]


##################################################################
# Simulation files
##################################################################
set SIM_SRC [list \
   $script_path/../tools/sim/vhdl/limedfb_tb_pkg.vhd \
   $script_path/tb/lime_txpct_fifo_tb.vhd        \
   $script_path/tb/lime_txpct_fifo_random_tb.vhd \
]


##################################################################
# IP cores
##################################################################
set IP [list \
]
