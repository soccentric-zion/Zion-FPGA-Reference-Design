# bd.tcl — baseline block design for the generated template project.
#
# Defines create_project_bd {design_name family}; sourced by
# scripts/create_generic_project.tcl. The design contains the board's PS with
# its board preset applied, a processor system reset, and one instance of every
# catalog IP listed in the project's ip.list (packaged IP via its IP-XML VLNV,
# plain RTL via its module reference). AXI4-Lite slave IP is connected through a
# SmartConnect with an automatic address assignment; clock/reset pins are
# connected to the PS clock/reset domain; remaining scalar inputs are tied to
# a constant (the template has no board pin map) and non-AXI bus interfaces are
# exposed as top-level BD ports.

proc vz_tpl_read_text {path} {
    set fh [open $path r]
    set text [read $fh]
    close $fh
    return $text
}

# Return {vlnv has_axi_slave} for a packaged component.xml, or {} if absent.
proc vz_tpl_component_info {component_xml} {
    if {![file isfile $component_xml]} {
        return {}
    }
    set text [vz_tpl_read_text $component_xml]
    set vals {}
    foreach tag {vendor library name version} {
        if {![regexp "<spirit:${tag}>\\s*(\[^<\\s\]+)\\s*</spirit:${tag}>" $text -> val]} {
            error "cannot parse spirit:${tag} in $component_xml"
        }
        lappend vals $val
    }
    set vlnv [join $vals ":"]
    set has_axi [expr {[string first {name="aximm"} $text] >= 0}]
    return [list $vlnv $has_axi]
}

# Best-effort top-module name for a plain-RTL catalog IP.
proc vz_tpl_plain_top {ip_name ip_dir} {
    set tcl [file join $ip_dir ${ip_name}.tcl]
    if {[file isfile $tcl]} {
        set text [vz_tpl_read_text $tcl]
        set top ""
        if {[regexp {set_property[ \t]+"top"[ \t]+"([^"]+)"} $text -> top]} {
            set top [string map [list "\$ip_name" $ip_name] $top]
        } elseif {[regexp {set_property[ \t]+"top"[ \t]+([^\s]+)} $text -> top]} {
            set top [string map [list "\$ip_name" $ip_name] $top]
        }
        if {$top ne ""} {
            return $top
        }
    }
    set modules {}
    foreach file [vz_hdl_files_under $ip_dir] {
        set text [vz_tpl_read_text $file]
        foreach {full name} [regexp -all -line -inline {^\s*module\s+([A-Za-z_][A-Za-z0-9_]*)\b} $text] {
            if {[lsearch -exact $modules $name] < 0} {
                lappend modules $name
            }
        }
    }
    if {[llength $modules] == 0} {
        return ""
    }
    if {[lsearch -exact $modules $ip_name] >= 0} {
        return $ip_name
    }
    set flat [string map {- _ . _} $ip_name]
    if {[lsearch -exact $modules $flat] >= 0} {
        return $flat
    }
    return [lindex $modules 0]
}

proc vz_tpl_sanitize {name} {
    regsub -all {[^A-Za-z0-9_]} $name "_" name
    return $name
}

proc vz_tpl_pin_connected {pin} {
    if {[catch {get_bd_nets -quiet -of_objects $pin} nets]} {
        return 0
    }
    return [expr {[llength $nets] > 0}]
}

proc vz_tpl_tie_input {pin inst_name pin_name} {
    # Generic template has no board pin map, so tie unconnected scalar inputs
    # to a constant instead of creating unconstrained top-level ports. Edit
    # bd.tcl/constraints.xdc to wire them to real board pins.
    set left [get_property -quiet LEFT $pin]
    set width 1
    if {$left ne ""} {
        set width [expr {$left + 1}]
    }
    set const_name [vz_tpl_sanitize "tie_${inst_name}_${pin_name}"]
    set const [create_bd_cell -type ip -vlnv xilinx.com:ip:xlconstant $const_name]
    set_property -dict [list CONFIG.CONST_WIDTH [expr {$width > 1 ? $width : 1}] CONFIG.CONST_VAL {0}] $const
    connect_bd_net $pin [get_bd_pins ${const_name}/dout]
}

proc create_project_bd {design_name family} {
    if {![llength [info procs vz_error_count]]} {
        error "bd.tcl needs scripts/vivado_common.tcl to be sourced first"
    }
    if {![info exists ::vz_project_dir] || ![info exists ::vz_repo_root]} {
        error "bd.tcl needs ::vz_project_dir and ::vz_repo_root (set by create_generic_project.tcl)"
    }

    set ip_list_file [file join $::vz_project_dir ip.list]
    set ip_names [vz_read_ip_list $ip_list_file]

    # Scan the selected packaged IP before creating the PS so the PS AXI master
    # can be enabled only when at least one AXI4-Lite slave is instantiated.
    set ip_specs {}
    set has_axi 0
    foreach name $ip_names {
        if {$name eq "interfaces"} {
            continue
        }
        set ip_dir [file join $::vz_repo_root ip $name]
        if {![file isdirectory $ip_dir]} {
            error "ip.list references unknown IP '$name'"
        }
        set component_xml [file join $ip_dir component.xml]
        if {[file isfile $component_xml]} {
            lassign [vz_tpl_component_info $component_xml] vlnv ip_has_axi
            lappend ip_specs [list packaged $name $vlnv $ip_has_axi]
            if {$ip_has_axi} {
                set has_axi 1
            }
        } else {
            set top [vz_tpl_plain_top $name $ip_dir]
            if {$top eq ""} {
                error "plain-RTL IP '$name' has no identifiable top module"
            }
            lappend ip_specs [list plain $name $top 0]
        }
    }

    create_bd_design $design_name
    current_bd_design $design_name

    if {$family eq "processing_system7"} {
        set ps_name ps7_0
        set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 $ps_name]
        apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 \
            -config {make_external "FIXED_IO, DDR" apply_board_preset "1" \
                     Master "Disable" Slave "Disable"} $ps
        set_property -dict [list \
            CONFIG.PCW_USE_M_AXI_GP0 [expr {$has_axi ? 1 : 0}] \
            CONFIG.PCW_USE_M_AXI_GP1 {0} \
            CONFIG.PCW_USE_FABRIC_INTERRUPT {0} \
        ] $ps
        set ps_clk [get_bd_pins ${ps_name}/FCLK_CLK0]
        set ps_rstn [get_bd_pins ${ps_name}/FCLK_RESET0_N]
        set ps_master "${ps_name}/M_AXI_GP0"
        if {$has_axi} {
            set aclk [get_bd_pins -quiet ${ps_name}/M_AXI_GP0_ACLK]
            if {$aclk ne ""} {
                connect_bd_net $ps_clk $aclk
            }
        }
    } else {
        set ps_name zynq_ultra_ps_e_0
        set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.5 $ps_name]
        apply_bd_automation -rule xilinx.com:bd_rule:zynq_ultra_ps_e \
            -config {apply_board_preset "1"} $ps
        set_property -dict [list \
            CONFIG.PSU__USE__M_AXI_GP0 [expr {$has_axi ? 1 : 0}] \
            CONFIG.PSU__USE__M_AXI_GP1 {0} \
            CONFIG.PSU__USE__M_AXI_GP2 {0} \
            CONFIG.PSU__USE__IRQ0 {0} \
            CONFIG.PSU__USE__IRQ1 {0} \
            CONFIG.PSU__FPGA_PL0_ENABLE {1} \
            CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100} \
        ] $ps
        set ps_clk [get_bd_pins ${ps_name}/pl_clk0]
        set ps_rstn [get_bd_pins ${ps_name}/pl_resetn0]
        set ps_master "${ps_name}/M_AXI_HPM0_FPD"
        if {$has_axi} {
            set aclk [get_bd_pins -quiet ${ps_name}/maxihpm0_fpd_aclk]
            if {$aclk ne ""} {
                connect_bd_net $ps_clk $aclk
            }
        }
    }

    set rst [create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0]
    connect_bd_net $ps_clk [get_bd_pins proc_sys_reset_0/slowest_sync_clk]
    connect_bd_net $ps_rstn [get_bd_pins proc_sys_reset_0/ext_reset_in]
    set periph_rstn [get_bd_pins proc_sys_reset_0/peripheral_aresetn]
    set intr_rstn [get_bd_pins proc_sys_reset_0/interconnect_aresetn]

    # Instantiate the selected catalog IP.
    set axi_slaves {}
    foreach spec $ip_specs {
        lassign $spec kind name target has_ip_axi
        set inst [vz_tpl_sanitize "${name}_0"]
        if {$kind eq "packaged"} {
            set cell [create_bd_cell -type ip -vlnv $target $inst]
        } else {
            set cell [create_bd_cell -type module -reference $target $inst]
        }
        puts "INFO: instantiated IP $name as $cell"

        # Interfaces: AXI4-Lite slaves go through the SmartConnect; every other
        # bus interface is exposed as a top-level interface port.
        set intf_names {}
        foreach intf [get_bd_intf_pins -quiet -of_objects $cell] {
            set iname [lindex [split $intf "/"] end]
            lappend intf_names $iname
            set mode [get_property -quiet MODE $intf]
            set vlnv [get_property -quiet VLNV $intf]
            if {[string match "*aximm*" $vlnv] && $mode eq "Slave"} {
                lappend axi_slaves [list $cell $intf $iname]
            } else {
                set port_name [vz_tpl_sanitize "${inst}_${iname}"]
                set port [create_bd_intf_port -mode $mode -vlnv $vlnv $port_name]
                connect_bd_intf_net $port $intf
            }
        }

        # Scalar pins: clock/reset to the PS domain, everything else exposed.
        foreach pin [get_bd_pins -quiet -of_objects $cell] {
            set pname [lindex [split $pin "/"] end]
            set dir [get_property -quiet DIR $pin]
            if {[regexp -nocase {^(s[0-9]+_axi_aclk|.*_aclk|aclk|clk|clk_in|clock)$} $pname] && $dir eq "I"} {
                if {![vz_tpl_pin_connected $pin]} {
                    connect_bd_net $pin $ps_clk
                }
                continue
            }
            if {[regexp -nocase {^(s[0-9]+_axi_aresetn|.*_aresetn|.*_resetn|resetn)$} $pname] && $dir eq "I"} {
                if {![vz_tpl_pin_connected $pin]} {
                    connect_bd_net $pin $periph_rstn
                }
                continue
            }
            set skip 0
            foreach iname $intf_names {
                if {[string match "${iname}_*" $pname]} {
                    set skip 1
                    break
                }
            }
            if {$skip} {
                continue
            }
            if {![vz_tpl_pin_connected $pin]} {
                if {$dir eq "I"} {
                    vz_tpl_tie_input $pin $inst $pname
                }
                # Unconnected outputs are allowed by Vivado; they stay available
                # for project-specific wiring in bd.tcl.
            }
        }
    }

    # AXI4-Lite interconnect for all selected slave IP.
    if {[llength $axi_slaves] > 0} {
        set smc [create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect axi_smc]
        set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI [llength $axi_slaves]] $smc
        connect_bd_intf_net [get_bd_intf_pins $ps_master] [get_bd_intf_pins axi_smc/S00_AXI]
        connect_bd_net $ps_clk [get_bd_pins axi_smc/aclk]
        connect_bd_net $intr_rstn [get_bd_pins axi_smc/aresetn]
        set ps_space [get_bd_addr_spaces ${ps_name}/Data]
        set idx 0
        foreach item $axi_slaves {
            lassign $item cell intf iname
            set mi [format "M%02d_AXI" $idx]
            connect_bd_intf_net [get_bd_intf_pins axi_smc/$mi] \
                [get_bd_intf_pins $intf]
            set segs [get_bd_addr_segs -quiet -of_objects [get_bd_intf_pins $intf]]
            if {[llength $segs] == 0} {
                error "AXI slave $cell/$iname has no address segment"
            }
            assign_bd_address -target_address_space $ps_space [lindex $segs 0] -force
            incr idx
        }
    }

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
