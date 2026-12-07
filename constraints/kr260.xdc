# kr260.xdc — Zion reference design pins for the KR260 carrier.
#
# Ports come from bd/zion_bd.tcl:
#   gpio_out[3:0]  AXI GPIO channel 1 (outputs)
#   gpio_in[3:0]   AXI GPIO channel 2 (inputs, interrupt on change)
# Both are routed to the PMOD1 header (TBD: confirm header designator).
#
# TBD: these pins ASSUME KR260 PMOD1 uses the same SOM240_1 signals as the
# KV260 PMOD. This has NOT been confirmed. VERIFY against the AMD KR260
# carrier XDC / schematic (UG1092) before driving anything.
#
# TBD: which index maps to which physical header pin (1..4 top row vs
# 7..10 bottom row) has not been checked on hardware. Do not connect
# anything that drives into gpio_out pins until this is confirmed.
#
# PMOD I/O on the K26 is a 3.3 V HD bank: LVCMOS33.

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
