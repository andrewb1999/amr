# Copyright (c) 2026 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#
# build.sh -bd-only: the hardware design's project and block design, without implementation.
#
# Run from the platform directory of the cloned amr_vivado_designs (where `make xsa` runs), with
# the same -tclargs as its main.tcl (-jobs N). This evaluates that main.tcl up to, not including,
# its implementation step: the project (part, board, segmented configuration, IP repository,
# constraints), the block design, its wrapper and its generated output products come from AMR's
# own script, and no run is launched. The project is left in ./project for a caller to open,
# extend and implement (RapidArray precompiles it as a placed-and-routed macro).

set main_tcl [file normalize ./scripts/main.tcl]
if {![file exists $main_tcl]} {
    error "hw_bd_only.tcl: no $main_tcl; run it from the platform directory (e.g. alveo_v80/platforms/v80_base)"
}
set fd [open $main_tcl r]
set main_text [read $fd]
close $fd

# main.tcl's implementation starts at its run strategy; everything before it builds the design.
set impl_marker "set_property strategy"
set cut [string first $impl_marker $main_text]
if {$cut < 0} {
    error "hw_bd_only.tcl: '$impl_marker' not found in $main_tcl; main.tcl changed, update the split"
}
set design_text [string range $main_text 0 [expr {$cut - 1}]]

# main.tcl imports the wrapper from the .srcs tree; Vivado 2026.1 writes it under .gen, so import it
# from wherever make_wrapper put it.
set wrapper_import {import_files -force -norecurse $proj_dir/${proj_name}.srcs/sources_1/bd/${proj_name}/hdl/${proj_name}_wrapper.v}
set wrapper_fix {
set bd_only_wrapper $proj_dir/${proj_name}.srcs/sources_1/bd/${proj_name}/hdl/${proj_name}_wrapper.v
if {![file exists $bd_only_wrapper]} {
    set bd_only_wrapper $proj_dir/${proj_name}.gen/sources_1/bd/${proj_name}/hdl/${proj_name}_wrapper.v
}
import_files -force -norecurse $bd_only_wrapper
}
set design_text [string map [list $wrapper_import $wrapper_fix] $design_text]

eval $design_text

puts "hw_bd_only.tcl: project [get_property DIRECTORY [current_project]]/[current_project].xpr, block design [get_property NAME [get_bd_designs]], top [get_property top [current_fileset]] (not implemented)"
close_project
exit
