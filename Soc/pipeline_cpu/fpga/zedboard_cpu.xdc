# Avnet ZedBoard XC7Z020-1CLG484 constraints for module `cpu`.

#Targetting 100MGHZ clk
set_property PACKAGE_PIN Y9 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]
create_clock -name sys_clk -period 10.000 -waveform {0.000 5.000} [get_ports clk]


# SW0 starts a short synchronized reset pulse when switched high.
set_property PACKAGE_PIN F22 [get_ports sw]
set_property IOSTANDARD LVCMOS18 [get_ports sw]
set_false_path -from [get_ports sw]

# LD0-LD7 display x31[7:0]. LD0 is bit 0.
set_property PACKAGE_PIN T22 [get_ports {debug_led[0]}]
set_property PACKAGE_PIN T21 [get_ports {debug_led[1]}]
set_property PACKAGE_PIN U22 [get_ports {debug_led[2]}]
set_property PACKAGE_PIN U21 [get_ports {debug_led[3]}]
set_property PACKAGE_PIN V22 [get_ports {debug_led[4]}]
set_property PACKAGE_PIN W22 [get_ports {debug_led[5]}]
set_property PACKAGE_PIN U19 [get_ports {debug_led[6]}]
set_property PACKAGE_PIN U14 [get_ports {debug_led[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {debug_led[*]}]
set_false_path -to [get_ports {debug_led[*]}]
