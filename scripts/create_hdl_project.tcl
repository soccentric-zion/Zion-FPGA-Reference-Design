# create_hdl_project.tcl — create and build one imported hdl reference project.
#
# Usage (from the repository root):
#   vivado -mode batch -source scripts/create_hdl_project.tcl -tclargs <board> <variant>
#
# Example:
#   vivado -mode batch -source scripts/create_hdl_project.tcl -tclargs u96v2_sbc base
#
# The project files live under projects/<board>/<variant>/ (migrated from the
# hdl tree). Only IP listed in that project's ip.list is added from the
# independent ip/ catalog.

set required_version "2025.2"

if {[llength $argv] != 2} {
    puts stderr "ERROR: expected arguments: <board> <variant>"
    puts stderr "       e.g. u96v2_sbc base"
    exit 1
}
set board   [lindex $argv 0]
set project [lindex $argv 1]

set script_dir [file dirname [file normalize [info script]]]
set repo_root  [file dirname $script_dir]

source [file join $script_dir vivado_common.tcl]
source [file join $script_dir ip_common.tcl]
vz_require_version $required_version

# Board definition files for the Avnet/Tria targets are vendored under bdf/, so
# the migrated projects do not need the boards copied into the Vivado install.
set bdf_root [file join $repo_root bdf]
if {[file isdirectory $bdf_root]} {
    set repo_paths [list $bdf_root]
    if {![catch {get_param board.repoPaths} existing] && [llength $existing] > 0} {
        set repo_paths [concat $existing $repo_paths]
    }
    set_param board.repoPaths $repo_paths
    puts "INFO: board repository $bdf_root"
} else {
    puts "WARNING: board repository $bdf_root not found; install the custom-tria board files in Vivado"
}

# Variables expected by the migrated hdl project scripts.
set clean           "no"
set scriptdir       $script_dir
set scripts_folder  $script_dir
set boards_folder   [file join $repo_root projects]
set projects_folder [file join $repo_root build hdl ${board}_${project}]
set numberOfCores   1
if {![catch {exec nproc} cores] && [string is integer -strict $cores] && $cores > 0} {
    set numberOfCores $cores
}

set project_script [file join $boards_folder $board $project create_project.tcl]
set bd_script      [file join $boards_folder $board $project ${board}_${project}.tcl]

if {![file exists $project_script]} {
    puts stderr "ERROR: project script not found: $project_script"
    puts stderr "       expected projects/<board>/<variant>/create_project.tcl"
    exit 1
}
if {![file exists $bd_script]} {
    puts stderr "ERROR: block-design script not found: $bd_script"
    exit 1
}

file mkdir $projects_folder
puts "INFO: hdl project $board/$project"
puts "INFO: output dir $projects_folder"
puts "INFO: ip.list    [file join $boards_folder $board $project ip.list]"

source $project_script -notrace
