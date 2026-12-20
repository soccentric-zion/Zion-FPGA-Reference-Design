# build.tcl — synthesize, implement and export one board's design.
#
# Usage (from the repository root; `make bitstream BOARD=kr260` does this):
#   vivado -mode batch -source scripts/build.tcl -tclargs kr260|kv260 [jobs]
#
# Needs the project from scripts/create_project.tcl. Produces:
#   build/<board>/zion_<board>.bit
#   build/<board>/zion_<board>.bit.bin   (what fpga_manager/fpgautil load)
#   build/<board>/zion_<board>.xsa       (fixed platform, bitstream included)

set required_version "2025.2"

if {[llength $argv] < 1 || [llength $argv] > 2} {
    puts stderr "ERROR: expected arguments: kr260|kv260 \[jobs\]"
    exit 1
}
set board [string tolower [lindex $argv 0]]
if {$board ni {kr260 kv260}} {
    puts stderr "ERROR: unknown board '$board' (expected kr260 or kv260)"
    exit 1
}
set jobs 4
if {[llength $argv] == 2} {
    set jobs [lindex $argv 1]
    if {![string is integer -strict $jobs] || $jobs < 1} {
        puts stderr "ERROR: jobs must be a positive integer, got '$jobs'"
        exit 1
    }
}

set script_dir [file dirname [file normalize [info script]]]
set repo_root  [file dirname $script_dir]

source [file join $script_dir vivado_common.tcl]
vz_require_version $required_version

set build_dir  [file join $repo_root build $board]
set proj_name  "zion_${board}"
set xpr        [file join $build_dir project ${proj_name}.xpr]
set bit_out    [file join $build_dir ${proj_name}.bit]
set bin_out    [file join $build_dir ${proj_name}.bit.bin]
set xsa_out    [file join $build_dir ${proj_name}.xsa]

if {![file exists $xpr]} {
    puts stderr "ERROR: $xpr not found; run: make project BOARD=$board"
    exit 1
}

open_project $xpr

# The device loader and dfx-mgr want the raw bitstream binary, not the .bit
# container, so have write_bitstream emit both forms.
if {[catch {set_property STEPS.WRITE_BITSTREAM.ARGS.BIN_FILE true [get_runs impl_1]} err]} {
    vz_die "cannot enable BIN_FILE on impl_1: $err"
}

# A run counts as good only when it reached the step we care about with no
# errors; PROGRESS alone also reports 100% for a run that finished with
# failed DRCs or partially-written outputs. $step is the Vivado step name:
# the STATUS property reads "<step> Complete!" ("synth_design Complete!",
# "write_bitstream Complete!"), not "Synthesis Complete" (ISSUE-17).
proc check_run {run step} {
    set progress [get_property PROGRESS [get_runs $run]]
    set status   [get_property STATUS   [get_runs $run]]
    puts "INFO: $run: $status ($progress)"
    if {$progress ne "100%"} {
        vz_die "$run did not complete (status: $status, progress: $progress)"
    }
    if {![string match "*${step} Complete*" $status]} {
        vz_die "$run stopped at '$status' instead of '$step Complete'"
    }
    # Not every Vivado release exposes this run property; only fail when it is
    # available and non-zero.
    if {![catch {get_property STATS.ERRORS [get_runs $run]} errors]} {
        if {$errors ne "" && $errors > 0} {
            vz_die "$run reported $errors error(s) (status: $status)"
        }
    }
}

# ---- Synthesis ----------------------------------------------------------------
reset_run synth_1
launch_runs synth_1 -jobs $jobs
wait_on_run synth_1
check_run synth_1 "synth_design"

# ---- Implementation + bitstream -----------------------------------------------
# impl_1 is reset as well: synthesizing into a stale implementation is the main
# way this flow silently ships an old bitstream.
reset_run impl_1
launch_runs impl_1 -to_step write_bitstream -jobs $jobs
wait_on_run impl_1
check_run impl_1 "write_bitstream"

open_run impl_1

# Timing: report the worst setup slack, but do not assume a path exists (a design
# constraint that false-paths everything would make get_timing_paths throw).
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

# ---- Outputs ------------------------------------------------------------------
set run_dir [get_property DIRECTORY [get_runs impl_1]]
set bit_files [glob -nocomplain -directory $run_dir *.bit]
if {[llength $bit_files] != 1} {
    vz_die "expected one .bit in $run_dir, found: $bit_files"
}
file copy -force [lindex $bit_files 0] $bit_out

# Publish it under the name zion-fpga-loader expects (/lib/firmware/zion.bit.bin).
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
