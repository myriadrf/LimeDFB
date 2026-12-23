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
   $script_path/src/pct2data_buf_rd.vhd    \
   $script_path/src/pct2data_buf_wr.vhd    \
   $script_path/src/sample_unpack.vhd      \
   $script_path/src/sample_padder.vhd      \
]


##################################################################
# Simulation files
##################################################################
set SIM_SRC [list \
   $script_path/../tools/sim/vhdl/limedfb_tb_pkg.vhd \
   $script_path/tb/sample_padder_tb.vhd    \
   $script_path/tb/sample_unpack_tb.vhd    \
]


##################################################################
# IP cores
##################################################################
set IP [list \
]

