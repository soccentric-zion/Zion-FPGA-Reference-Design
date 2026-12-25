# sim.tcl — run the self-checking testbenches for the Zion RTL modules.
#
# Usage (from the repository root; `make sim` does this):
#   vivado -mode batch -source scripts/sim.tcl
#
# Builds a throw-away simulation project under build/sim/<tb>/ for each
# testbench in projects/zion/tb/ against its RTL source under
# projects/zion/rtl/, runs the generated XSim scripts in batch, and fails when
# the testbench reports a mismatch ($fatal) or Vivado prints an error.

set required_version "2025.2"
set part             "xck26-sfvc784-2LV-c"

if {[llength $argv] != 0} {
    puts stderr "ERROR: this script takes no arguments"
    exit 1
}

set script_dir  [file dirname [file normalize [info script]]]
set repo_root   [file dirname $script_dir]
set project_dir [file join $repo_root projects zion]
set sim_root    [file join $repo_root build sim]

source [file join $script_dir vivado_common.tcl]
vz_require_version $required_version

# {top_module {source files relative to projects/zion}}
set testbenches {
    {zion_gpio_sync_tb {rtl/zion_gpio_sync.v tb/zion_gpio_sync_tb.v}}
    {zion_ctrl_tb      {rtl/zion_ctrl.v      tb/zion_ctrl_tb.v}}
}

proc run_testbench {tb sources project_dir sim_root} {
    set sim_dir  [file join $sim_root $tb]
    set proj_dir [file join $sim_dir project]
    set proj_name "sim_${tb}"

    file mkdir $sim_dir
    create_project -force $proj_name $proj_dir -part $part
    set_property target_language Verilog [current_project]

    set files {}
    foreach rel $sources {
        lappend files [file join $project_dir $rel]
    }
    add_files -fileset sources_1 -norecurse $files
    add_files -fileset sim_1     -norecurse [file join $project_dir tb ${tb}.v]
    set_property top $tb [get_filesets sim_1]
    update_compile_order -fileset sim_1

    # Generate the XSim scripts and run them in batch ourselves. On this Vivado
    # build launch_simulation without -scripts_only starts xsim in GUI mode, which
    # does not exit after $finish: the simulator stayed alive and wrote a 100+ GB
    # WDB before it was killed. The generated scripts use `xsim ... -tclbatch`,
    # which stops at the end of the testbench.
    set err_before [vz_error_count]
    if {[catch {launch_simulation -scripts_only} err]} {
        vz_die "$tb: launch_simulation -scripts_only failed: $err"
    }
    set sim_run [file join $proj_dir "${proj_name}.sim" sim_1 behav xsim]
    if {![file isdirectory $sim_run]} {
        vz_die "$tb: simulation run directory not found: $sim_run"
    }
    set runner "cd [list $sim_run] && bash compile.sh && bash elaborate.sh && bash simulate.sh"
    if {[catch {exec bash -c $runner} err]} {
        vz_die "$tb: simulation failed: $err"
    }
    vz_assert_no_new_errors $err_before "$tb simulation"

    # A $fatal in the testbench ends the run without necessarily raising a Vivado
    # error in every release, so check that the pass marker was printed.
    set log [file join $sim_run simulate.log]
    set passed 0
    if {[file exists $log]} {
        set fh [open $log r]
        set text [read $fh]
        close $fh
        set passed [expr {[string first "TEST PASSED" $text] >= 0}]
    }
    close_project

    if {!$passed} {
        vz_die "$tb did not report TEST PASSED (see $log)"
    }
    puts "INFO: TEST PASSED: $tb (see $log)"
}

if {[llength [info procs vz_error_count]] == 0} {
    vz_die "vivado_common.tcl did not load"
}

foreach entry $testbenches {
    set tb      [lindex $entry 0]
    set sources [lindex $entry 1]
    puts "==> simulation $tb"
    run_testbench $tb $sources $project_dir $sim_root
}

puts "INFO: all simulation testbenches passed"
