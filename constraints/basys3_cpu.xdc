# Digilent Basys 3 (XC7A35T-1CPG236C) constraints for the `cpu` top module.
# The CPU uses the 100 MHz clock, one active-high reset switch, and eight LEDs
# to display PC[27:20].

# 100 MHz oscillator
set_property PACKAGE_PIN W5 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]
create_clock -add -name sys_clk -period 10.000 -waveform {0.000 5.000} [get_ports clk]

# Slide switch SW0; asserting it resets the CPU.
set_property PACKAGE_PIN V17 [get_ports sw]
set_property IOSTANDARD LVCMOS33 [get_ports sw]
# SW0 is asynchronous and is synchronized inside the reset block.
set_false_path -from [get_ports sw]

# LEDs LD0 through LD7
set_property PACKAGE_PIN U16 [get_ports {debug_pc[0]}]
set_property PACKAGE_PIN E19 [get_ports {debug_pc[1]}]
set_property PACKAGE_PIN U19 [get_ports {debug_pc[2]}]
set_property PACKAGE_PIN V19 [get_ports {debug_pc[3]}]
set_property PACKAGE_PIN W18 [get_ports {debug_pc[4]}]
set_property PACKAGE_PIN U15 [get_ports {debug_pc[5]}]
set_property PACKAGE_PIN U14 [get_ports {debug_pc[6]}]
set_property PACKAGE_PIN V14 [get_ports {debug_pc[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {debug_pc[*]}]
# LEDs are human-visible debug outputs with no external synchronous interface.
set_false_path -to [get_ports {debug_pc[*]}]
