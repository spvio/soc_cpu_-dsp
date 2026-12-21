# Avnet ZedBoard (XC7Z020-1CLG484) constraints for the `cpu` top module.
# Pin locations are taken from Zedboard-Master_1.xdc.

# 100 MHz PL oscillator (GCLK)
set_property PACKAGE_PIN Y9 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]
create_clock -add -name sys_clk -period 10.000 -waveform {0.000 5.000} [get_ports clk]

# DIP switch SW0; asserting it resets the CPU.
# Bank 35 uses 1.8 V on the standard ZedBoard jumper configuration.
set_property PACKAGE_PIN F22 [get_ports sw]
set_property IOSTANDARD LVCMOS18 [get_ports sw]
# SW0 is asynchronous and is synchronized inside the reset block.
set_false_path -from [get_ports sw]

# User LEDs LD0 through LD7 display PC[27:20].
set_property PACKAGE_PIN T22 [get_ports {debug_pc[0]}]
set_property PACKAGE_PIN T21 [get_ports {debug_pc[1]}]
set_property PACKAGE_PIN U22 [get_ports {debug_pc[2]}]
set_property PACKAGE_PIN U21 [get_ports {debug_pc[3]}]
set_property PACKAGE_PIN V22 [get_ports {debug_pc[4]}]
set_property PACKAGE_PIN W22 [get_ports {debug_pc[5]}]
set_property PACKAGE_PIN U19 [get_ports {debug_pc[6]}]
set_property PACKAGE_PIN U14 [get_ports {debug_pc[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {debug_pc[*]}]
# LEDs are human-visible debug outputs with no external synchronous interface.
set_false_path -to [get_ports {debug_pc[*]}]
