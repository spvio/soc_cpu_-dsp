# Build a CPU or DSP bitstream, and optionally program a connected FPGA.
#
# Usage:
#   vivado -mode batch -source scripts/vivado_build.tcl \
#     -tclargs <cpu|dsp> <fpga_part> <constraints.xdc> ?build|program?
#
# Examples:
#   vivado -mode batch -source scripts/vivado_build.tcl \
#     -tclargs cpu xc7a35tcpg236-1 constraints/basys3_cpu.xdc build
#
#   vivado -mode batch -source scripts/vivado_build.tcl \
#     -tclargs cpu xc7a35tcpg236-1 constraints/basys3_cpu.xdc program

proc fail_with_usage {message} {
    puts stderr "ERROR: $message"
    puts stderr "Usage: vivado -mode batch -source scripts/vivado_build.tcl -tclargs <cpu|dsp> <fpga_part> <constraints.xdc> ?build|program?"
    exit 1
}

proc worst_slack {delay_type} {
    set path [get_timing_paths -quiet -delay_type $delay_type -max_paths 1 -nworst 1]
    if {[llength $path] == 0} {
        error "No $delay_type timing path was found. Check that the design has a constrained clock."
    }
    return [get_property SLACK [lindex $path 0]]
}

proc count_primitives {filter_expression} {
    return [llength [get_cells -quiet -hierarchical -filter $filter_expression]]
}

proc write_path_summary {handle delay_type label} {
    set paths [get_timing_paths -quiet -delay_type $delay_type -max_paths 1 -nworst 1]
    if {[llength $paths] == 0} {
        puts $handle "$label: no constrained timing path found"
        return
    }

    set path [lindex $paths 0]
    puts $handle "$label"
    foreach property {SLACK REQUIREMENT DATAPATH_DELAY LOGIC_LEVELS STARTPOINT_PIN ENDPOINT_PIN} {
        if {![catch {get_property $property $path} value]} {
            puts $handle "  $property: $value"
        }
    }
}

if {$argc < 3 || $argc > 4} {
    fail_with_usage "expected 3 or 4 arguments"
}

set target [string tolower [lindex $argv 0]]
set fpga_part [lindex $argv 1]
set xdc_arg [lindex $argv 2]
set action build
if {$argc == 4} {
    set action [string tolower [lindex $argv 3]]
}

if {$target ni {cpu dsp}} {
    fail_with_usage "target must be 'cpu' or 'dsp'"
}
if {$action ni {build program}} {
    fail_with_usage "action must be 'build' or 'program'"
}

set script_dir [file dirname [file normalize [info script]]]
set repo_root [file normalize [file join $script_dir ..]]
set soc_dir [file join $repo_root Soc]

# Resolve relative XDC paths from the repository root, regardless of the
# directory from which Vivado was launched.
if {[file pathtype $xdc_arg] eq "relative"} {
    set xdc_file [file normalize [file join $repo_root $xdc_arg]]
} else {
    set xdc_file [file normalize $xdc_arg]
}
if {![file exists $xdc_file]} {
    fail_with_usage "constraint file not found: $xdc_file"
}

if {$target eq "cpu"} {
    set top cpu
    set sources [list \
        [file join $soc_dir pipeline_cpu p_cpu.sv] \
        [file join $soc_dir pipeline_cpu pipeline.sv] \
        [file join $soc_dir pipeline_cpu ALU alu.sv] \
        [file join $soc_dir pipeline_cpu MEMORY p_memory.sv] \
        [file join $soc_dir pipeline_cpu REGISTERS p_registers.sv] \
        [file join $soc_dir pipeline_cpu RST rst.sv]]
} else {
    set top dsp_synth_top
    set sources [list \
        [file join $soc_dir DSP_UNIT i2s_fifo.sv] \
        [file join $soc_dir DSP_UNIT fourier.sv] \
        [file join $soc_dir DSP_UNIT dsp_unit.sv] \
        [file join $soc_dir DSP_UNIT dsp_synth_top.sv]]
    set sin_lut [file normalize [file join $soc_dir DSP_UNIT sin_lut.txt]]
    set cos_lut [file normalize [file join $soc_dir DSP_UNIT cos_lut.txt]]
}

foreach source $sources {
    if {![file exists $source]} {
        error "RTL source not found: $source"
    }
}

set build_dir [file join $repo_root build vivado $target]
file mkdir $build_dir
set bit_file [file join $build_dir ${target}.bit]

puts "Target:      $target"
puts "Top module:  $top"
puts "FPGA part:   $fpga_part"
puts "Constraints: $xdc_file"
puts "Output:      $bit_file"

create_project -in_memory -part $fpga_part
# Select synthesis-specific vendor primitives such as the XPM block RAM while
# keeping portable behavioral models available to standalone simulators.
set_property is_compile_unit_mode 1 [current_fileset]
read_verilog -sv -define {SYNTHESIS} $sources
read_xdc $xdc_file

if {$target eq "dsp"} {
    synth_design -top $top -part $fpga_part -flatten_hierarchy rebuilt \
        -generic [list "SIN_LUT_FILE=$sin_lut" "COS_LUT_FILE=$cos_lut"]
} else {
    synth_design -top $top -part $fpga_part -flatten_hierarchy rebuilt
}

set inferred_brams [get_cells -quiet -hierarchical -filter {REF_NAME =~ RAMB*}]
puts "Inferred block-RAM primitives after synthesis: [llength $inferred_brams]"
if {$target eq "cpu" && [llength $inferred_brams] == 0} {
    error "CPU synthesis inferred no RAMB18/RAMB36 primitives. Check the memory inference messages before continuing."
}

write_checkpoint -force [file join $build_dir post_synth.dcp]
report_utilization -file [file join $build_dir post_synth_utilization.rpt]
report_timing_summary -delay_type min_max -report_unconstrained -max_paths 10 \
    -file [file join $build_dir post_synth_timing_summary.rpt]
report_methodology -file [file join $build_dir post_synth_methodology.rpt]

opt_design
place_design
phys_opt_design
route_design

write_checkpoint -force [file join $build_dir post_route.dcp]
report_utilization -file [file join $build_dir post_route_utilization.rpt]
report_timing_summary -delay_type min_max -report_unconstrained -max_paths 10 \
    -file [file join $build_dir post_route_timing_summary.rpt]
report_timing -delay_type max -sort_by group -max_paths 10 -nworst 1 \
    -path_type full_clock -input_pins \
    -file [file join $build_dir worst_setup_paths.rpt]
report_timing -delay_type min -sort_by group -max_paths 10 -nworst 1 \
    -path_type full_clock -input_pins \
    -file [file join $build_dir worst_hold_paths.rpt]
report_clock_utilization -file [file join $build_dir clock_utilization.rpt]
report_methodology -file [file join $build_dir post_route_methodology.rpt]
report_drc -file [file join $build_dir post_route_drc.rpt]

# Vivado can complete routing even when timing fails. Make timing closure an
# explicit build requirement so a successful exit is meaningful.
set setup_wns [worst_slack max]
set hold_wns [worst_slack min]
set clocks [get_clocks -quiet]
if {[llength $clocks] == 0} {
    error "No clocks are constrained after implementation."
}

set primary_clock [lindex $clocks 0]
set clock_period [get_property PERIOD $primary_clock]
set estimated_period [expr {$clock_period - $setup_wns}]
set estimated_fmax 0.0
if {$estimated_period > 0.0} {
    set estimated_fmax [expr {1000.0 / $estimated_period}]
}

set metrics_file [file join $build_dir resume_metrics.txt]
set metrics [open $metrics_file w]
puts $metrics "Target: $target"
puts $metrics "Part: $fpga_part"
puts $metrics "Clock: [get_property NAME $primary_clock]"
puts $metrics [format "Requested clock: %.2f MHz (%.3f ns)" \
    [expr {1000.0 / $clock_period}] $clock_period]
puts $metrics [format "Post-route setup WNS: %.3f ns" $setup_wns]
puts $metrics [format "Post-route hold WNS: %.3f ns" $hold_wns]
puts $metrics [format "Approximate post-route Fmax: %.2f MHz" $estimated_fmax]
puts $metrics "LUT primitives: [count_primitives {PRIMITIVE_GROUP == LUT}]"
puts $metrics "Register/latch primitives: [count_primitives {PRIMITIVE_GROUP == FLOP_LATCH}]"
puts $metrics "Block RAM primitives: [count_primitives {REF_NAME =~ RAMB*}]"
puts $metrics "DSP primitives: [count_primitives {PRIMITIVE_GROUP == DSP}]"
puts $metrics "Authoritative utilization: post_route_utilization.rpt"
puts $metrics "Authoritative timing: post_route_timing_summary.rpt"
puts $metrics "Detailed setup paths: worst_setup_paths.rpt"
close $metrics

set path_summary_file [file join $build_dir critical_path_summary.txt]
set path_summary [open $path_summary_file w]
puts $path_summary "Part: $fpga_part"
puts $path_summary "Clock: [get_property NAME $primary_clock] ($clock_period ns)"
write_path_summary $path_summary max "Worst setup path"
write_path_summary $path_summary min "Worst hold path"
close $path_summary

puts [format "Post-route timing: setup WNS %.3f ns, hold WNS %.3f ns" \
    $setup_wns $hold_wns]
puts [format "Approximate Fmax: %.2f MHz" $estimated_fmax]
puts "Resume metrics: $metrics_file"
puts "Critical-path summary: $path_summary_file"

if {$setup_wns < 0.0 || $hold_wns < 0.0} {
    error [format "Timing failed: setup WNS %.3f ns, hold WNS %.3f ns. See %s" \
        $setup_wns $hold_wns [file join $build_dir post_route_timing_summary.rpt]]
}

# write_bitstream runs the implementation DRCs and refuses unsafe or missing
# pin assignments instead of silently producing a questionable image.
write_bitstream -force $bit_file
puts "Bitstream created: $bit_file"

if {$action eq "program"} {
    puts "Opening the Vivado hardware manager..."
    open_hw_manager
    connect_hw_server
    open_hw_target

    set devices [get_hw_devices -quiet]
    if {[llength $devices] == 0} {
        error "No FPGA was found. Check board power, the JTAG/USB cable, and drivers. The bitstream is still available at $bit_file"
    }
    if {[llength $devices] > 1} {
        puts "WARNING: Multiple JTAG devices found; programming the first device: [lindex $devices 0]"
    }

    set device [lindex $devices 0]
    current_hw_device $device
    refresh_hw_device $device
    set_property PROGRAM.FILE $bit_file $device
    program_hw_devices $device
    puts "Programmed device: $device"

    close_hw_target
    disconnect_hw_server
    close_hw_manager
}

puts "Done."
