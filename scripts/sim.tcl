# sim.tcl — run the self-checking testbench for the input synchronizer.
#
# Usage (from the repository root; `make sim` does this):
#   vivado -mode batch -source scripts/sim.tcl
#
# Builds a throw-away simulation project under build/sim/, runs
# projects/zion/tb/zion_gpio_sync_tb.v against
# projects/zion/rtl/zion_gpio_sync.v and fails the run when the testbench
# reports a mismatch ($fatal) or Vivado prints an error.
#
# The simulation project is separate from the board projects: it needs no board
# part, no IP and no bitstream, so it can run on any Vivado 2025.2 install.

set required_version "2025.2"
set part             "xck26-sfvc784-2LV-c"

if {[llength $argv] != 0} {
    puts stderr "ERROR: this script takes no arguments"
    exit 1
}

set script_dir  [file dirname [file normalize [info script]]]
set repo_root   [file dirname $script_dir]
set project_dir [file join $repo_root projects zion]

source [file join $script_dir vivado_common.tcl]
vz_require_version $required_version

set sim_dir  [file join $repo_root build sim]
set proj_dir [file join $sim_dir project]

file mkdir $sim_dir

create_project -force zion_sim $proj_dir -part $part
set_property target_language Verilog [current_project]

add_files -fileset sources_1 -norecurse [file join $project_dir rtl zion_gpio_sync.v]
add_files -fileset sim_1     -norecurse [file join $project_dir tb  zion_gpio_sync_tb.v]
set_property top zion_gpio_sync_tb [get_filesets sim_1]
update_compile_order -fileset sim_1

set err_before [vz_error_count]
if {[catch {launch_simulation} err]} {
    vz_die "launch_simulation failed: $err"
}
if {[catch {run all} err]} {
    vz_die "simulation failed: $err"
}
vz_assert_no_new_errors $err_before "simulation"

# A $fatal in the testbench ends the run without necessarily raising a Vivado
# error in every release, so check that the pass marker was printed.
set log [file join $proj_dir zion_sim.sim sim_1 behav xsim simulate.log]
set passed 0
if {[file exists $log]} {
    set fh [open $log r]
    set text [read $fh]
    close $fh
    set passed [expr {[string first "TEST PASSED" $text] >= 0}]
}
close_sim
close_project

if {!$passed} {
    vz_die "testbench did not report TEST PASSED (see $log)"
}
puts "INFO: TEST PASSED (see $log)"
