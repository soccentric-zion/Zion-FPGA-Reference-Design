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
#
# ---- Mapping and sources ------------------------------------------------------
# KV260 PMOD J2, verified against AMD's published KV260 constraints
# (Xilinx/Kria-PYNQ kv260/base/vivado/constraints/base.xdc), the MathWorks
# KV260 board plugin and litex-boards' xilinx_kv260.py — all three agree on the
# same eight bank-45 pins:
#
#   index  package pin  SOM240_1 signal      this design
#   -----  -----------  -------------------  -------------------
#   0      H12          a17  IO_L4N_AD12N     gpio_out[0]
#   1      E10          d20  IO_L7P_HDGC      gpio_out[1]
#   2      D10          d21  IO_L7N_HDGC      gpio_out[2]
#   3      C11          d22  IO_L9P_AD11P     gpio_out[3]
#   4      B10          b20  IO_L9N_AD11N     gpio_in[0]
#   5      E12          b21  IO_L8P_HDGC      gpio_in[1]
#   6      D11          b22  IO_L8N_HDGC      gpio_in[2]
#   7      B11          c22  IO_L10P_AD10P    gpio_in[3]
#
# STILL TBD: which index is physical PMOD pin 1 (top row 1..4 vs bottom row
# 7..10) has not been checked on hardware. The pin set itself is verified.
# KR260: the same assignment is an unverified assumption, see kr260.xdc.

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
# Keep unconnected inputs at a defined level. The property is PULLTYPE
# (values PULLUP/PULLDOWN/KEEP/NONE); "PULLDOWN TRUE" is not a valid Vivado
# property and would silently leave the inputs floating.
set_property PULLTYPE PULLDOWN [get_ports {gpio_in[*]}]

# ---- Timing -------------------------------------------------------------------
# GPIO is slow, asynchronous I/O sampled by the AXI GPIO; no I/O timing
# relationship to pl_clk0 is required. gpio_in is synchronized into pl_clk0 by
# rtl/zion_gpio_sync.v, but the pins stay asynchronous to that clock, so the
# false paths below remain the correct constraint.
set_false_path -to   [get_ports {gpio_out[*]}]
set_false_path -from [get_ports {gpio_in[*]}]
