proc custom_create_project {project projects_folder scriptdir} {

   create_project $project $projects_folder -part xck24-ubva530-2LV-c -force
}

proc custom_import_constraints {boards_folder board project} {

   # bdf_root is set by scripts/create_hdl_project.tcl; keep a fallback for direct use.
   if {[info exists bdf_root]} { set bdf_path $bdf_root } else { set bdf_path [file normalize [pwd]/../../bdf] }
   import_files -fileset constrs_1 -norecurse ${boards_folder}/${board}/${project}/${board}_${project}.xdc
}

proc custom_add_ps_preset {project projects_folder scriptdir} {

   # add selection for customization depending on board choice (or none)
   create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.5 zynq_ultra_ps_e_0
   apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e -config { \
      apply_board_preset "1" } [get_bd_cells zynq_ultra_ps_e_0]
   set zynq_ultra_ps_e_0 [get_bd_cells zynq_ultra_ps_e_0]

   save_bd_design
}

proc custom_add_user_io_preset {project projects_folder scriptdir} {

   # Add PL LEDs and RGB LED
   create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio:2.0 axi_gpio_0
   apply_board_connection -board_interface "som_connectors_pl_led_2bits" -ip_intf "axi_gpio_0/GPIO" -diagram "${project}"
   apply_board_connection -board_interface "som_connectors_pl_rgb_3bits" -ip_intf "axi_gpio_0/GPIO2" -diagram "${project}"
   apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { \
      Clk_master {Auto} \
      Clk_slave {Auto} \
      Clk_xbar {Auto} \
      Master {/zynq_ultra_ps_e_0/M_AXI_HPM0_FPD} \
      Slave {/axi_gpio_0/S_AXI} \
      ddr_seg {Auto} \
      intc_ip {New AXI Interconnect} \
      master_apm {0}} [get_bd_intf_pins axi_gpio_0/S_AXI]

   apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { \
      Clk_master {Auto} \
      Clk_slave {/zynq_ultra_ps_e_0/pl_clk0 (99 MHz)} \
      Clk_xbar {/zynq_ultra_ps_e_0/pl_clk0 (99 MHz)} \
      Master {/zynq_ultra_ps_e_0/M_AXI_HPM1_FPD} \
      Slave {/axi_gpio_0/S_AXI} \
      ddr_seg {Auto} \
      intc_ip {/ps8_0_axi_periph} \
      master_apm {0}} [get_bd_intf_pins zynq_ultra_ps_e_0/M_AXI_HPM1_FPD]

   # Add PL Push Buttons
   create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio:2.0 axi_gpio_1
   apply_board_connection -board_interface "som_connectors_pl_pb_2bits" -ip_intf "axi_gpio_1/GPIO" -diagram "${project}"
   apply_bd_automation -rule xilinx.com:bd_rule:axi4 -config { \
      Clk_master {/zynq_ultra_ps_e_0/pl_clk0 (99 MHz)} \
      Clk_slave {Auto} \
      Clk_xbar {/zynq_ultra_ps_e_0/pl_clk0 (99 MHz)} \
      Master {/zynq_ultra_ps_e_0/M_AXI_HPM0_FPD} \
      Slave {/axi_gpio_1/S_AXI} \
      ddr_seg {Auto} \
      intc_ip {/ps8_0_axi_periph} \
      master_apm {0}} [get_bd_intf_pins axi_gpio_1/S_AXI]

   regenerate_bd_layout
   save_bd_design
}

proc custom_assign_addresses {project projects_folder scriptdir} {
   # Unassign all address segments
   delete_bd_objs [get_bd_addr_segs]
   delete_bd_objs [get_bd_addr_segs -excluded]

   # Hard-code specific address segments (used in device-tree or applications)
   # axi_gpio_0
   assign_bd_address -offset 0xA0000000 -range 0x00010000 -target_address_space [get_bd_addr_spaces zynq_ultra_ps_e_0/Data] [get_bd_addr_segs axi_gpio_0/S_AXI/Reg] -force

   # axi_gpio_1
   assign_bd_address -offset 0xA0010000 -range 0x00010000 -target_address_space [get_bd_addr_spaces zynq_ultra_ps_e_0/Data] [get_bd_addr_segs axi_gpio_1/S_AXI/Reg] -force

   assign_bd_address
}

proc custom_add_vitis_directives {project projects_folder scriptdir} {
   set design_name ${project}

   set_property platform.vendor                        "custom.com" [current_project]
   set_property platform.board_id                      ${project} [current_project]
   set_property platform.name                          ${design_name} [current_project]
   set_property platform.version                       "1.0" [current_project]
   set_property platform.platform_state                "pre_synth" [current_project]
   set_property platform.ip_cache_dir                  [get_property ip_output_repo [current_project]] [current_project]
}
