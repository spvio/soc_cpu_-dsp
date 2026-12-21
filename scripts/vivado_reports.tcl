# Vivado batch synthesis/implementation report generator.
#
# Usage:
#   vivado -mode batch -source scripts/vivado_reports.tcl \
#     -tclargs <cpu|dsp> <fpga_part> ?system_period_ns? ?tx_period_ns?
#
# Example (Basys 3 device, 100 MHz CPU/system clock):
#   vivado -mode batch -source scripts/vivado_reports.tcl \
#     -tclargs cpu xc7a35tcpg236-1 10.0
#
# DSP example with a 100 MHz system clock and 3.429 MHz I2S bit clock:
#   vivado -mode batch -source scripts/vivado_reports.tcl \
#     -tclargs dsp xc7a35tcpg236-1 10.0 291.63

proc fail_with_usage {message} {
    puts stderr "ERROR: $message"
    puts stderr "Usage: vivado -mode batch -source scripts/vivado_reports.tcl -tclargs <cpu|dsp> <fpga_part> ?system_period_ns? ?tx_period_ns?"
    exit 1
}

proc require_positive_number {name value} {
    if {[catch {expr {double($value)}} parsed] || $parsed <= 0.0} {
        fail_with_usage "$name must be a positive number; received '$value'"
    }
    return $parsed
}

proc write_clock_estimate {handle clock_name requested_period} {
    set clock_object [get_clocks -quiet $clock_name]
    if {[llength $clock_object] == 0} {
        puts $handle "$clock_name: no clock object found"
        return
    }

    set worst_path [get_timing_paths -quiet -delay_type max \
        -from $clock_object -to $clock_object -max_paths 1]
    if {[llength $worst_path] == 0} {
        puts $handle "$clock_name: no same-clock timing path found"
        return
    }

    set slack [get_property SLACK [lindex $worst_path 0]]
    set estimated_period [expr {$requested_period - $slack}]
    if {$estimated_period > 0.0} {
        set estimated_fmax [expr {1000.0 / $estimated_period}]
        puts $handle [format "%s: WNS %.3f ns, approximate minimum period %.3f ns, approximate Fmax %.2f MHz" \
            $clock_name $slack $estimated_period $estimated_fmax]
    } else {
        puts $handle [format "%s: WNS %.3f ns; inspect the detailed timing report" \
            $clock_name $slack]
    }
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

if {$argc < 2 || $argc > 4} {
    fail_with_usage "expected between 2 and 4 arguments"
}

set target [string tolower [lindex $argv 0]]
if {$target ni {cpu dsp}} {
    fail_with_usage "target must be 'cpu' or 'dsp'"
}

set fpga_part [lindex $argv 1]
set system_period 10.0
set tx_period 291.63
if {$argc >= 3} {
    set system_period [require_positive_number "system_period_ns" [lindex $argv 2]]
}
if {$argc >= 4} {
    set tx_period [require_positive_number "tx_period_ns" [lindex $argv 3]]
}

set script_dir [file dirname [file normalize [info script]]]
set repo_root [file normalize [file join $script_dir ..]]
set soc_dir [file join $repo_root Soc]
set report_dir [file join $repo_root build vivado_reports $target]
file mkdir $report_dir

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

puts "Target: $target"
puts "Top module: $top"
puts "FPGA part: $fpga_part"
puts "System clock: $system_period ns ([format %.3f [expr {1000.0 / $system_period}]] MHz)"
if {$target eq "dsp"} {
    puts "I2S clock: $tx_period ns ([format %.3f [expr {1000.0 / $tx_period}]] MHz)"
}
puts "Reports: $report_dir"

create_project -in_memory -part $fpga_part
# Use the same synthesis-only vendor primitives as the bitstream flow.  Without
# this define the report flow and build flow could analyze different memories.
set_property is_compile_unit_mode 1 [current_fileset]
read_verilog -sv -define {SYNTHESIS} $sources

if {$target eq "dsp"} {
    synth_design -top $top -part $fpga_part -flatten_hierarchy rebuilt \
        -generic [list "SIN_LUT_FILE=$sin_lut" "COS_LUT_FILE=$cos_lut"]
} else {
    synth_design -top $top -part $fpga_part -flatten_hierarchy rebuilt
}

create_clock -name sys_clk -period $system_period [get_ports clk]
if {$target eq "dsp"} {
    create_clock -name tx_clk -period $tx_period [get_ports tx_clk]
    set_clock_groups -asynchronous \
        -group [get_clocks sys_clk] \
        -group [get_clocks tx_clk]
}

report_utilization -hierarchical -file [file join $report_dir post_synth_utilization.rpt]
report_timing_summary -delay_type min_max -report_unconstrained -max_paths 10 \
    -file [file join $report_dir post_synth_timing_summary.rpt]
report_methodology -file [file join $report_dir post_synth_methodology.rpt]

opt_design
place_design
phys_opt_design
route_design

report_utilization -hierarchical -file [file join $report_dir post_route_utilization.rpt]
report_timing_summary -delay_type min_max -report_unconstrained -max_paths 10 \
    -file [file join $report_dir post_route_timing_summary.rpt]
report_timing -delay_type max -sort_by group -max_paths 10 -nworst 1 \
    -path_type full_clock -input_pins \
    -file [file join $report_dir worst_setup_paths.rpt]
report_timing -delay_type min -sort_by group -max_paths 10 -nworst 1 \
    -path_type full_clock -input_pins \
    -file [file join $report_dir worst_hold_paths.rpt]
report_clock_utilization -file [file join $report_dir clock_utilization.rpt]
report_methodology -file [file join $report_dir methodology.rpt]
report_drc -file [file join $report_dir post_route_drc.rpt]
if {$target eq "dsp"} {
    report_cdc -details -file [file join $report_dir cdc.rpt]
}
write_checkpoint -force [file join $report_dir ${target}_routed.dcp]

set summary_path [file join $report_dir clock_estimate.txt]
set summary [open $summary_path w]
puts $summary "Part: $fpga_part"
puts $summary "Note: Fmax is an estimate from the routed worst same-clock path; use the timing summary as the authoritative result."
write_clock_estimate $summary sys_clk $system_period
if {$target eq "dsp"} {
    write_clock_estimate $summary tx_clk $tx_period
}
close $summary

set path_summary_path [file join $report_dir critical_path_summary.txt]
set path_summary [open $path_summary_path w]
puts $path_summary "Part: $fpga_part"
write_path_summary $path_summary max "Worst setup path"
write_path_summary $path_summary min "Worst hold path"
close $path_summary

puts "Done. Key files:"
puts "  [file join $report_dir post_route_utilization.rpt]"
puts "  [file join $report_dir post_route_timing_summary.rpt]"
puts "  [file join $report_dir worst_setup_paths.rpt]"
puts "  $path_summary_path"
puts "  $summary_path"
