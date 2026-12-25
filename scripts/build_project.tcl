# build_project.tcl — synthesize/implement/export any template project.
#
# Usage:
#   vivado -mode batch -source scripts/build_project.tcl -tclargs <board> <project> [jobs]
#
# Needs build/<board>/<project>/project/<board>_<project>.xpr from
# scripts/create_generic_project.tcl. Produces under build/<board>/<project>/:
#   <board>_<project>.bit
#   <board>_<project>.bit.bin
#   <board>_<project>.xsa

set required_version "2025.2"

if {[llength $argv] < 2 || [llength $argv] > 3} {
    puts stderr "ERROR: expected arguments: <board> <project> \[jobs\]"
    exit 1
}
set board   [string tolower [lindex $argv 0]]
set project [lindex $argv 1]
set jobs 4
if {[llength $argv] == 3} {
    set jobs [lindex $argv 2]
    if {![string is integer -strict $jobs] || $jobs < 1} {
        puts stderr "ERROR: jobs must be a positive integer, got '$jobs'"
        exit 1
    }
}

set script_dir [file dirname [file normalize [info script]]]
set repo_root  [file dirname $script_dir]
source [file join $script_dir vivado_common.tcl]
vz_require_version $required_version

set build_dir  [file join $repo_root build $board $project]
set proj_name  [string map {- _ . _} ${board}_${project}]
regsub -all {[^A-Za-z0-9_]} $proj_name "_" proj_name
set xpr        [file join $build_dir project ${proj_name}.xpr]
set bit_out    [file join $build_dir ${proj_name}.bit]
set bin_out    [file join $build_dir ${proj_name}.bit.bin]
set xsa_out    [file join $build_dir ${proj_name}.xsa]

if {![file exists $xpr]} {
    puts stderr "ERROR: $xpr not found; run: make project BOARD=$board PROJECT=$project"
    exit 1
}

open_project $xpr

if {[catch {set_property STEPS.WRITE_BITSTREAM.ARGS.BIN_FILE true [get_runs impl_1]} err]} {
    vz_die "cannot enable BIN_FILE on impl_1: $err"
}

proc vz_check_run {run step} {
    set progress [get_property PROGRESS [get_runs $run]]
    set status   [get_property STATUS   [get_runs $run]]
    puts "INFO: $run: $status ($progress)"
    if {$progress ne "100%"} {
        vz_die "$run did not complete (status: $status, progress: $progress)"
    }
    if {![string match "*${step} Complete*" $status]} {
        vz_die "$run stopped at '$status' instead of '$step Complete'"
    }
    if {![catch {get_property STATS.ERRORS [get_runs $run]} errors]} {
        if {$errors ne "" && $errors > 0} {
            vz_die "$run reported $errors error(s) (status: $status)"
        }
    }
}

reset_run synth_1
launch_runs synth_1 -jobs $jobs
wait_on_run synth_1
vz_check_run synth_1 "synth_design"

reset_run impl_1
launch_runs impl_1 -to_step write_bitstream -jobs $jobs
wait_on_run impl_1
vz_check_run impl_1 "write_bitstream"

open_run impl_1

set wns ""
if {[catch {get_timing_paths -max_paths 1 -nworst 1 -setup} paths]} {
    puts "WARNING: timing paths unavailable: $paths"
} elseif {[llength $paths] > 0} {
    set wns [get_property SLACK [lindex $paths 0]]
}
if {$wns eq ""} {
    puts "WARNING: no timed paths to check, skipping the WNS gate"
} else {
    puts "INFO: worst setup slack (WNS) = $wns ns"
    if {$wns < 0} {
        vz_die "timing not met (WNS = $wns ns)"
    }
}

set run_dir [get_property DIRECTORY [get_runs impl_1]]
set bit_files [glob -nocomplain -directory $run_dir *.bit]
if {[llength $bit_files] != 1} {
    vz_die "expected one .bit in $run_dir, found: $bit_files"
}
file copy -force [lindex $bit_files 0] $bit_out

set bin_files [glob -nocomplain -directory $run_dir *.bin]
if {[llength $bin_files] != 1} {
    vz_die "expected one .bin in $run_dir, found: $bin_files"
}
file copy -force [lindex $bin_files 0] $bin_out

set err_before [vz_error_count]
write_hw_platform -fixed -include_bit -force -file $xsa_out
vz_assert_no_new_errors $err_before "write_hw_platform"
if {![file exists $xsa_out]} {
    vz_die "write_hw_platform did not produce $xsa_out"
}

puts "INFO: wrote $bit_out"
puts "INFO: wrote $bin_out"
puts "INFO: wrote $xsa_out"
close_project
