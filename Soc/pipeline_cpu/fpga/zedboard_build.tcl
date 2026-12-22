# Build or program the pipeline CPU on an Avnet ZedBoard.
#
# Build:
#   vivado -mode batch -source fpga/zedboard_build.tcl
# Program:
#   vivado -mode batch -source fpga/zedboard_build.tcl -tclargs program

set action "build"
if {$argc == 1} {
    set action [string tolower [lindex $argv 0]]
} elseif {$argc > 1} {
    error "Usage: vivado -mode batch -source fpga/zedboard_build.tcl ?-tclargs build|program?"
}
if {$action ni {build program}} {
    error "Action must be build or program"
}

set script_dir [file dirname [file normalize [info script]]]
set cpu_dir [file normalize [file join $script_dir ..]]
set part "xc7z020clg484-1"
set xdc_file [file join $script_dir zedboard_cpu.xdc]
set program_file [file join $script_dir memory program.mem]
set build_dir [file join $cpu_dir build zedboard]
set bit_file [file join $build_dir cpu.bit]

set sources [list \
    [file join $cpu_dir cpu_pkg.sv] \
    [file join $cpu_dir p_cpu.sv] \
    [file join $cpu_dir pipeline.sv] \
    [file join $cpu_dir HAZARDS hazard.sv] \
    [file join $cpu_dir FORWARD forward.sv] \
    [file join $cpu_dir FORWARD forward_network.sv] \
    [file join $cpu_dir REGISTERS pc.sv] \
    [file join $cpu_dir REGISTERS register_file.sv] \
    [file join $cpu_dir MEMORY p_memory.sv] \
    [file join $cpu_dir LOAD_STORE LSU.sv] \
    [file join $cpu_dir EXECUTION alu.sv] \
    [file join $cpu_dir EXECUTION agu.sv] \
    [file join $cpu_dir RST rst.sv]]

foreach required [concat $sources [list $xdc_file $program_file]] {
    if {![file exists $required]} {
        error "Required file not found: $required"
    }
}

file mkdir $build_dir
create_project -in_memory -part $part
read_verilog -sv $sources
add_files -norecurse $program_file
set_property file_type {Memory Initialization Files} [get_files $program_file]
read_xdc $xdc_file

synth_design -top cpu -part $part -flatten_hierarchy rebuilt \
    -generic [list "PROGRAM_FILE=$program_file"]

set brams [get_cells -quiet -hierarchical -filter {REF_NAME =~ RAMB*}]
puts "Block RAM primitives after synthesis: [llength $brams]"
if {[llength $brams] == 0} {
    error "No block RAM was inferred"
}

write_checkpoint -force [file join $build_dir post_synth.dcp]
report_utilization -file [file join $build_dir post_synth_utilization.rpt]
report_timing_summary -delay_type min_max -report_unconstrained \
    -file [file join $build_dir post_synth_timing.rpt]

opt_design
place_design
phys_opt_design
route_design

write_checkpoint -force [file join $build_dir post_route.dcp]
report_utilization -file [file join $build_dir post_route_utilization.rpt]
report_timing_summary -delay_type min_max -report_unconstrained \
    -file [file join $build_dir post_route_timing.rpt]
report_drc -file [file join $build_dir post_route_drc.rpt]

set setup_path [get_timing_paths -quiet -delay_type max -max_paths 1]
set hold_path [get_timing_paths -quiet -delay_type min -max_paths 1]
if {[llength $setup_path] == 0 || [llength $hold_path] == 0} {
    error "No constrained setup/hold timing path was found"
}
set setup_slack [get_property SLACK [lindex $setup_path 0]]
set hold_slack [get_property SLACK [lindex $hold_path 0]]
puts "Post-route setup WNS: $setup_slack ns"
puts "Post-route hold WNS:  $hold_slack ns"
if {$setup_slack < 0.0 || $hold_slack < 0.0} {
    error "Timing failed; see $build_dir/post_route_timing.rpt"
}

write_bitstream -force $bit_file
puts "Bitstream created: $bit_file"

if {$action eq "program"} {
    open_hw_manager
    connect_hw_server
    open_hw_target
    set devices [get_hw_devices -quiet]
    if {[llength $devices] == 0} {
        error "No JTAG device found; check ZedBoard power, USB cable, and drivers"
    }
    set device [lindex $devices 0]
    current_hw_device $device
    refresh_hw_device $device
    set_property PROGRAM.FILE $bit_file $device
    program_hw_devices $device
    puts "Programmed: $device"
    close_hw_target
    disconnect_hw_server
    close_hw_manager
}

puts "Done"
