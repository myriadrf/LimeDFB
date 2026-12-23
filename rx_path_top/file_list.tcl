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
   $script_path/src/axis_chnl_combiner.vhd    \
   $script_path/src/counter64.vhd             \
   $script_path/src/data2packets_fsm.vhd      \
   $script_path/src/iq_stream_combiner.vhd    \
   $script_path/src/rx_path_top.vhd           \
]


##################################################################
# Simulation files
##################################################################
set SIM_SRC [list \
   $script_path/../tools/sim/vhdl/limedfb_tb_pkg.vhd \
   $script_path/tb/axis_chnl_combiner_tb.vhd  \
   $script_path/tb/counter64_tb.vhd           \
   $script_path/tb/data2packets_fsm_tb.vhd    \
   $script_path/tb/iq_stream_combiner_tb.vhd  \
   $script_path/tb/rx_path_top_tb.vhd         \
]


##################################################################
# IP cores
##################################################################
set IP [list \
]
