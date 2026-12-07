# build.tcl — synthesize, implement and export one board's design.
#
# Usage (from the repository root; `make bitstream BOARD=kr260` does this):
#   vivado -mode batch -source scripts/build.tcl -tclargs kr260|kv260 [jobs]
#
# Needs the project from scripts/create_project.tcl. Produces:
#   build/<board>/zion_<board>.bit
#   build/<board>/zion_<board>.xsa   (fixed platform, bitstream included)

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

set have_version [version -short]
if {$have_version ne $required_version} {
    puts stderr "ERROR: Vivado $required_version required, found $have_version"
    exit 1
}

set script_dir [file dirname [file normalize [info script]]]
set repo_root  [file dirname $script_dir]
set build_dir  [file join $repo_root build $board]
set proj_name  "zion_${board}"
set xpr        [file join $build_dir project ${proj_name}.xpr]
set bit_out    [file join $build_dir ${proj_name}.bit]
set xsa_out    [file join $build_dir ${proj_name}.xsa]

if {![file exists $xpr]} {
    puts stderr "ERROR: $xpr not found; run: make project BOARD=$board"
    exit 1
}

open_project $xpr

proc check_run {run} {
    set progress [get_property PROGRESS [get_runs $run]]
    set status   [get_property STATUS   [get_runs $run]]
    if {$progress ne "100%"} {
        puts stderr "ERROR: $run did not complete (status: $status)"
        exit 1
    }
    puts "INFO: $run: $status"
}

# ---- Synthesis ----------------------------------------------------------------
reset_run synth_1
launch_runs synth_1 -jobs $jobs
wait_on_run synth_1
check_run synth_1

# ---- Implementation + bitstream -----------------------------------------------
launch_runs impl_1 -to_step write_bitstream -jobs $jobs
wait_on_run impl_1
check_run impl_1

open_run impl_1
set wns [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -setup]]
puts "INFO: worst setup slack (WNS) = $wns ns"
if {$wns ne "" && $wns < 0} {
    puts stderr "ERROR: timing not met (WNS = $wns ns)"
    exit 1
}

# ---- Outputs ------------------------------------------------------------------
set run_dir [get_property DIRECTORY [get_runs impl_1]]
set bit_files [glob -nocomplain -directory $run_dir *.bit]
if {[llength $bit_files] != 1} {
    puts stderr "ERROR: expected one .bit in $run_dir, found: $bit_files"
    exit 1
}
file copy -force [lindex $bit_files 0] $bit_out

write_hw_platform -fixed -include_bit -force -file $xsa_out

puts "INFO: wrote $bit_out"
puts "INFO: wrote $xsa_out"
close_project
