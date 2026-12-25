# bd.tcl — baseline block design for the generated template project.
#
# Defines create_project_bd {design_name family}; sourced by
# scripts/create_generic_project.tcl. The design contains the board's PS with
# its board preset applied and a processor system reset. Catalog IP selected in
# ip.list is available to the project (IP repository or plain RTL) and can be
# instantiated here or from the Vivado IP Integrator.
proc create_project_bd {design_name family} {
    if {![llength [info procs vz_error_count]]} {
        error "bd.tcl needs scripts/vivado_common.tcl to be sourced first"
    }

    create_bd_design $design_name
    current_bd_design $design_name

    if {$family eq "processing_system7"} {
        set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 ps7_0]
        apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 \
            -config {make_external "FIXED_IO, DDR" apply_board_preset "1" \
                     Master "Disable" Slave "Disable"} $ps
        set_property -dict [list \
            CONFIG.PCW_USE_M_AXI_GP0 {0} \
            CONFIG.PCW_USE_M_AXI_GP1 {0} \
            CONFIG.PCW_USE_FABRIC_INTERRUPT {0} \
        ] $ps
        set ps_clk [get_bd_pins ps7_0/FCLK_CLK0]
        set ps_rstn [get_bd_pins ps7_0/FCLK_RESET0_N]
    } else {
        set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.5 zynq_ultra_ps_e_0]
        apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e \
            -config {apply_board_preset "1"} $ps
        set_property -dict [list \
            CONFIG.PSU__USE__M_AXI_GP0 {0} \
            CONFIG.PSU__USE__M_AXI_GP1 {0} \
            CONFIG.PSU__USE__M_AXI_GP2 {0} \
            CONFIG.PSU__USE__IRQ0 {0} \
            CONFIG.PSU__USE__IRQ1 {0} \
            CONFIG.PSU__FPGA_PL0_ENABLE {1} \
            CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100} \
        ] $ps
        set ps_clk [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]
        set ps_rstn [get_bd_pins zynq_ultra_ps_e_0/pl_resetn0]
    }

    set rst [create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0]
    connect_bd_net $ps_clk [get_bd_pins proc_sys_reset_0/slowest_sync_clk]
    connect_bd_net $ps_rstn [get_bd_pins proc_sys_reset_0/ext_reset_in]

    regenerate_bd_layout
    save_bd_design

    set err_before [vz_error_count]
    if {[catch {validate_bd_design} err]} {
        error "validate_bd_design failed: $err"
    }
    vz_assert_no_new_errors $err_before "validate_bd_design"
    save_bd_design

    set bd_file [get_files ${design_name}.bd]
    set err_before [vz_error_count]
    if {[catch {generate_target all $bd_file} err]} {
        error "generate_target failed for $bd_file: $err"
    }
    vz_assert_no_new_errors $err_before "generate_target"
    set err_before [vz_error_count]
    if {[catch {make_wrapper -files $bd_file -top} wrapper] || $wrapper eq ""} {
        error "make_wrapper failed for $bd_file: $wrapper"
    }
    vz_assert_no_new_errors $err_before "make_wrapper"
    add_files -norecurse $wrapper
    set_property top ${design_name}_wrapper [current_fileset]
    update_compile_order -fileset sources_1
}
