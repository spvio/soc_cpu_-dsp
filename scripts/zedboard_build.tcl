# One-command build/program flow for the Avnet ZedBoard (XC7Z020-1CLG484).
#
# Build and verify timing:
#   vivado -mode batch -source scripts/zedboard_build.tcl
#
# Build, verify timing, and program a powered board connected over JTAG:
#   vivado -mode batch -source scripts/zedboard_build.tcl -tclargs program

if {$argc > 1} {
    puts stderr "Usage: vivado -mode batch -source scripts/zedboard_build.tcl ?-tclargs build|program?"
    exit 1
}

set action build
if {$argc == 1} {
    set action [string tolower [lindex $argv 0]]
}
if {$action ni {build program}} {
    puts stderr "ERROR: action must be 'build' or 'program'"
    exit 1
}

set wrapper_dir [file dirname [file normalize [info script]]]
set build_script [file join $wrapper_dir vivado_build.tcl]
set constraint_file [file normalize [file join $wrapper_dir .. constraints zedboard_cpu.xdc]]

# vivado_build.tcl intentionally accepts generic arguments; this wrapper pins
# them to the ZedBoard CPU configuration to avoid part/XDC mismatches.
set argv [list cpu xc7z020clg484-1 $constraint_file $action]
set argc [llength $argv]
source $build_script
