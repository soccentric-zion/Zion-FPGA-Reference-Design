# pmod_common.xdc — PMOD constraints shared by the KV260 and KR260 carriers.
#
# Added to constrs_1 by scripts/create_project.tcl *before* constraints/<board>.xdc,
# so a board file can override anything below (Vivado keeps the last value set).
# Keep board-specific pins out of this file; see constraints/kr260.xdc.
#
# Ports come from bd/zion_bd.tcl:
#   gpio_out[3:0]  AXI GPIO channel 1 (outputs)
#   gpio_in[3:0]   AXI GPIO channel 2 (inputs, interrupt on change)
#
# PMOD I/O on the K26 is a 3.3 V HD bank (bank 45): LVCMOS33.

# ---- Outputs ------------------------------------------------------------------
set_property PACKAGE_PIN H12 [get_ports {gpio_out[0]}]
set_property PACKAGE_PIN E10 [get_ports {gpio_out[1]}]
set_property PACKAGE_PIN D10 [get_ports {gpio_out[2]}]
set_property PACKAGE_PIN C11 [get_ports {gpio_out[3]}]

# ---- Inputs -------------------------------------------------------------------
set_property PACKAGE_PIN B10 [get_ports {gpio_in[0]}]
set_property PACKAGE_PIN E12 [get_ports {gpio_in[1]}]
set_property PACKAGE_PIN D11 [get_ports {gpio_in[2]}]
set_property PACKAGE_PIN B11 [get_ports {gpio_in[3]}]

# ---- Electrical ---------------------------------------------------------------
set_property IOSTANDARD LVCMOS33 [get_ports {gpio_out[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports {gpio_in[*]}]
set_property DRIVE 4 [get_ports {gpio_out[*]}]
set_property SLEW SLOW [get_ports {gpio_out[*]}]
# Keep unconnected inputs at a defined level.
set_property PULLDOWN TRUE [get_ports {gpio_in[*]}]

# ---- Timing -------------------------------------------------------------------
# GPIO is slow, asynchronous I/O sampled by the AXI GPIO; no I/O timing
# relationship to pl_clk0 is required.
set_false_path -to   [get_ports {gpio_out[*]}]
set_false_path -from [get_ports {gpio_in[*]}]
