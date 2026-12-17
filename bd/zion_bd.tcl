# zion_bd.tcl — Zion reference block design for the AMD Kria K26 SOM.
#
# Sourced by scripts/create_project.tcl after the project and board part
# are set. Defines one procedure, create_zion_bd, that builds the block
# design "zion_bd" and its HDL wrapper.
#
# Contents:
#   zynq_ultra_ps_e_0   Zynq UltraScale+ PS, K26 board preset applied
#                       M_AXI_HPM0_FPD (32-bit) master, pl_clk0 = 100 MHz,
#                       pl_ps_irq0 enabled
#   rst_ps8_0_100M      proc_sys_reset on pl_clk0 / pl_resetn0
#   axi_smc             AXI SmartConnect, 1 SI -> 4 MI
#   zion_pl_core_0      rtl/zion_pl_core.v, Zion-HAL deterministic I/O core:
#                         s_axi_ctrl @ 0xA000_0000 (ZION regs, watchdog, PWM, capture, handshake)
#                         s_axi_dma  @ 0xA001_0000 (4 KiB dual-port DMA BRAM window)
#   axi_gpio_0          AXI GPIO, dual channel
#                         ch1: 4-bit output  -> zion_pl_core_0 mux -> gpio_out[3:0]
#                         ch2: 4-bit input   <- zion_gpio_sync_0 (gpio_in[3:0])
#                         interrupt enabled
#   axi_intc_0          AXI Interrupt Controller, level-sensitive output
#   xlconcat_irq        combines axi_gpio_0 (intr[0]) and zion_pl_core_0 (intr[1])
#   xlconst_gpio_zero   ties the unused gpio_io_i of the output-only ch1
#   zion_gpio_sync_0    rtl/zion_gpio_sync.v, 2-FF sync of the async PMOD inputs
#
# Address map (see docs/address-map.md, keep both in sync):
#   zion_pl_core_0 (s_axi_ctrl)  0xA000_0000  64 KiB  (Zion-HAL /dev/uio0)
#   zion_pl_core_0 (s_axi_dma)   0xA001_0000  64 KiB  (Zion-HAL /dev/uio1)
#   axi_gpio_0                   0xA002_0000  64 KiB
#   axi_intc_0                   0xA003_0000  64 KiB
#
# Interrupt routing (see docs/address-map.md):
#   axi_gpio_0/ip2intc_irpt -> xlconcat_irq/In0 -> axi_intc_0/intr[0]
#   zion_pl_core_0/irq_o    -> xlconcat_irq/In1 -> axi_intc_0/intr[1]
#   axi_intc_0/irq          -> zynq_ultra_ps_e_0/pl_ps_irq0[0]
#                              = SPI 89 = GIC ID 121, seen by BOTH the APU
#                                GIC-400 and the RPU GIC-390. Exactly one side
#                                (Linux on the APU, or the R5 firmware) must
#                                own it at a time.
#
# NOTE: not yet run through Vivado 2025.2. PS property names follow the
# zynq_ultra_ps_e v3.x IP; re-check them if Vivado reports unknown CONFIG.*.

proc create_zion_bd {} {
    if {![llength [info procs vz_error_count]]} {
        error "zion_bd.tcl needs scripts/vivado_common.tcl to be sourced first"
    }

    set design_name zion_bd
    create_bd_design $design_name
    current_bd_design $design_name

    # ---- Zynq UltraScale+ PS ------------------------------------------------
    set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e zynq_ultra_ps_e_0]
    # The K26 SOM board part carries the PS preset (DDR, MIO, clocks).
    apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e \
        -config {apply_board_preset "1"} $ps

    # Only HPM0_FPD to the PL; disable the other masters the preset may enable.
    set_property -dict [list \
        CONFIG.PSU__USE__M_AXI_GP0 {1} \
        CONFIG.PSU__MAXIGP0__DATA_WIDTH {32} \
        CONFIG.PSU__USE__M_AXI_GP1 {0} \
        CONFIG.PSU__USE__M_AXI_GP2 {0} \
        CONFIG.PSU__USE__IRQ0 {1} \
        CONFIG.PSU__USE__IRQ1 {0} \
        CONFIG.PSU__FPGA_PL0_ENABLE {1} \
        CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100} \
    ] $ps

    # ---- Reset --------------------------------------------------------------
    set rst [create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset rst_ps8_0_100M]

    # ---- Interconnect -------------------------------------------------------
    set smc [create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect axi_smc]
    set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {4}] $smc

    # ---- Zion Deterministic I/O Core ----------------------------------------
    set zion_core [create_bd_cell -type module -reference zion_pl_core zion_pl_core_0]

    # ---- AXI GPIO -----------------------------------------------------------
    set gpio [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio axi_gpio_0]
    set_property -dict [list \
        CONFIG.C_GPIO_WIDTH {4} \
        CONFIG.C_ALL_OUTPUTS {1} \
        CONFIG.C_IS_DUAL {1} \
        CONFIG.C_GPIO2_WIDTH {4} \
        CONFIG.C_ALL_INPUTS_2 {1} \
        CONFIG.C_INTERRUPT_PRESENT {1} \
    ] $gpio

    # ---- Input synchronizer -------------------------------------------------
    # The PMOD inputs are asynchronous to pl_clk0; retime them before the AXI
    # GPIO change-detect logic and zion_pl_core input capture see them.
    set gpio_sync [create_bd_cell -type module -reference zion_gpio_sync zion_gpio_sync_0]
    set_property CONFIG.WIDTH {4} $gpio_sync

    # ---- AXI INTC + IRQ concat ----------------------------------------------
    set intc [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_intc axi_intc_0]
    # Level-sensitive single output (C_IRQ_CONNECTION 0 = single irq line,
    # not a fast-interrupt vector bus); active-high level for the GIC.
    set_property -dict [list \
        CONFIG.C_IRQ_CONNECTION {0} \
        CONFIG.C_IRQ_IS_LEVEL {1} \
    ] $intc

    set irq_concat [create_bd_cell -type ip -vlnv xilinx.com:ip:xlconcat xlconcat_irq]
    set_property CONFIG.NUM_PORTS {2} $irq_concat

    # Channel 1 is output-only, so its input port is unused; tie it off to keep
    # the design-rule checker quiet.
    set gpio_zero [create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant xlconst_gpio_zero]
    set_property -dict [list CONFIG.CONST_WIDTH {4} CONFIG.CONST_VAL {0}] $gpio_zero

    # ---- External ports -----------------------------------------------------
    set gpio_out [create_bd_port -dir O -from 3 -to 0 gpio_out]
    set gpio_in  [create_bd_port -dir I -from 3 -to 0 gpio_in]

    # ---- Clocks and resets --------------------------------------------------
    set clk [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
    connect_bd_net $clk \
        [get_bd_pins zynq_ultra_ps_e_0/maxihpm0_fpd_aclk] \
        [get_bd_pins rst_ps8_0_100M/slowest_sync_clk] \
        [get_bd_pins axi_smc/aclk] \
        [get_bd_pins zion_pl_core_0/aclk] \
        [get_bd_pins axi_gpio_0/s_axi_aclk] \
        [get_bd_pins axi_intc_0/s_axi_aclk] \
        [get_bd_pins zion_gpio_sync_0/clk_i]
    connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_resetn0] \
        [get_bd_pins rst_ps8_0_100M/ext_reset_in]
    connect_bd_net [get_bd_pins rst_ps8_0_100M/interconnect_aresetn] \
        [get_bd_pins axi_smc/aresetn]
    connect_bd_net [get_bd_pins rst_ps8_0_100M/peripheral_aresetn] \
        [get_bd_pins zion_pl_core_0/aresetn] \
        [get_bd_pins axi_gpio_0/s_axi_aresetn] \
        [get_bd_pins axi_intc_0/s_axi_aresetn]

    # ---- AXI ----------------------------------------------------------------
    connect_bd_intf_net [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM0_FPD] \
        [get_bd_intf_pins axi_smc/S00_AXI]
    connect_bd_intf_net [get_bd_intf_pins axi_smc/M00_AXI] \
        [get_bd_intf_pins zion_pl_core_0/s_axi_ctrl]
    connect_bd_intf_net [get_bd_intf_pins axi_smc/M01_AXI] \
        [get_bd_intf_pins zion_pl_core_0/s_axi_dma]
    connect_bd_intf_net [get_bd_intf_pins axi_smc/M02_AXI] \
        [get_bd_intf_pins axi_gpio_0/S_AXI]
    connect_bd_intf_net [get_bd_intf_pins axi_smc/M03_AXI] \
        [get_bd_intf_pins axi_intc_0/s_axi]

    # ---- GPIO pins ----------------------------------------------------------
    connect_bd_net [get_bd_pins axi_gpio_0/gpio_io_o] \
        [get_bd_pins zion_pl_core_0/gpio_o_i]
    connect_bd_net [get_bd_pins zion_pl_core_0/gpio_out_o] $gpio_out
    connect_bd_net [get_bd_pins axi_gpio_0/gpio_io_i] \
        [get_bd_pins xlconst_gpio_zero/dout]
    connect_bd_net $gpio_in [get_bd_pins zion_gpio_sync_0/async_i]
    connect_bd_net [get_bd_pins zion_gpio_sync_0/sync_o] \
        [get_bd_pins axi_gpio_0/gpio2_io_i] \
        [get_bd_pins zion_pl_core_0/gpio_sync_i]

    # ---- Interrupts ---------------------------------------------------------
    connect_bd_net [get_bd_pins axi_gpio_0/ip2intc_irpt] \
        [get_bd_pins xlconcat_irq/In0]
    connect_bd_net [get_bd_pins zion_pl_core_0/irq_o] \
        [get_bd_pins xlconcat_irq/In1]
    connect_bd_net [get_bd_pins xlconcat_irq/dout] \
        [get_bd_pins axi_intc_0/intr]
    connect_bd_net [get_bd_pins axi_intc_0/irq] \
        [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0]

    # ---- Address map --------------------------------------------------------
    set space [get_bd_addr_spaces zynq_ultra_ps_e_0/Data]
    assign_bd_address -offset 0xA0000000 -range 64K -target_address_space $space \
        [get_bd_addr_segs zion_pl_core_0/s_axi_ctrl/*] -force
    assign_bd_address -offset 0xA0010000 -range 64K -target_address_space $space \
        [get_bd_addr_segs zion_pl_core_0/s_axi_dma/*] -force
    assign_bd_address -offset 0xA0020000 -range 64K -target_address_space $space \
        [get_bd_addr_segs axi_gpio_0/S_AXI/Reg] -force
    assign_bd_address -offset 0xA0030000 -range 64K -target_address_space $space \
        [get_bd_addr_segs axi_intc_0/S_AXI/Reg] -force

    # ---- Validate -----------------------------------------------------------
    # validate_bd_design reports problems as messages instead of failing, so
    # gate on the ERROR counter rather than assuming it worked.
    set err_before [vz_error_count]
    if {[catch {validate_bd_design} err]} {
        error "validate_bd_design failed: $err"
    }
    vz_assert_no_new_errors $err_before "validate_bd_design"

    save_bd_design

    # ---- Outputs ------------------------------------------------------------
    set bd_file [get_files ${design_name}.bd]
    if {[catch {generate_target all $bd_file} err]} {
        error "generate_target failed for $bd_file: $err"
    }
    if {[catch {make_wrapper -files $bd_file -top} wrapper] || $wrapper eq ""} {
        error "make_wrapper failed for $bd_file: $wrapper"
    }
    add_files -norecurse $wrapper
    set_property top ${design_name}_wrapper [current_fileset]
    update_compile_order -fileset sources_1
}
