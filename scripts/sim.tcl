# sim.tcl — run all self-checking RTL testbenches in Vivado XSim.
#
# Usage (from the repository root; `make sim` does this):
#   vivado -mode batch -source scripts/sim.tcl
#
# Builds a throw-away simulation project under build/sim/, runs each testbench
# (zion_gpio_sync_tb and zion_pl_core_tb) and fails when any testbench reports a
# mismatch ($fatal) or Vivado prints an error.

set required_version "2025.2"
set part             "xck26-sfvc784-2LV-c"

if {[llength $argv] != 0} {
    puts stderr "ERROR: this script takes no arguments"
    exit 1
}

set script_dir [file dirname [file normalize [info script]]]
set repo_root  [file dirname $script_dir]

source [file join $script_dir vivado_common.tcl]
vz_require_version $required_version

set sim_dir  [file join $repo_root build sim]
set proj_dir [file join $sim_dir project]

file mkdir $sim_dir

create_project -force zion_sim $proj_dir -part $part
set_property target_language Verilog [current_project]

add_files -fileset sources_1 -norecurse [list \
    [file join $repo_root rtl zion_gpio_sync.sv] \
    [file join $repo_root rtl zion_pwm.sv] \
    [file join $repo_root rtl zion_input_capture.sv] \
    [file join $repo_root rtl zion_dma_engine.sv] \
    [file join $repo_root rtl zion_pl_core.sv] \
    [file join $repo_root rtl zion_gpio_sync_bd.v] \
    [file join $repo_root rtl zion_pl_core_bd.v] \
]
add_files -fileset sim_1 -norecurse [list \
    [file join $repo_root tb zion_gpio_sync_tb.sv] \
    [file join $repo_root tb zion_pl_core_tb.sv] \
]

proc run_tb {proj_dir tb_name pass_marker} {
    puts "INFO: running testbench $tb_name"
    set_property top $tb_name [get_filesets sim_1]
    update_compile_order -fileset sim_1

    set err_before [vz_error_count]
    if {[catch {launch_simulation} err]} {
        vz_die "$tb_name: launch_simulation failed: $err"
    }
    if {[catch {run all} err]} {
        vz_die "$tb_name: simulation failed: $err"
    }
    vz_assert_no_new_errors $err_before "simulation ($tb_name)"

    set log [file join $proj_dir zion_sim.sim sim_1 behav xsim simulate.log]
    set passed 0
    if {[file exists $log]} {
        set fh [open $log r]
        set text [read $fh]
        close $fh
        set passed [expr {[string first $pass_marker $text] >= 0}]
    }
    close_sim

    if {!$passed} {
        vz_die "$tb_name did not report '$pass_marker' (see $log)"
    }
    puts "INFO: $pass_marker (see $log)"
}

run_tb $proj_dir zion_gpio_sync_tb "TEST PASSED: zion_gpio_sync"
run_tb $proj_dir zion_pl_core_tb   "TEST PASSED: zion_pl_core"

close_project
