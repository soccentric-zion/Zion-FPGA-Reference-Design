# create_generic_project.tcl — create any board/project from the template flow.
#
# Usage (from the repository root; `make project BOARD=<b> PROJECT=<p>` does this):
#   vivado -mode batch -source scripts/create_generic_project.tcl \
#       -tclargs <board> <project>
#
# The project directory is projects/<board>/<project>/ and contains:
#   project.meta    board/part/board_part/family metadata (see board_registry.py)
#   bd.tcl          block-design template (create_project_bd)
#   constraints.xdc project-local constraints
#   ip.list         catalog IP selection
#
# Output: build/<board>/<project>/project/<board>_<project>.xpr

set required_version "2025.2"

if {[llength $argv] != 2} {
    puts stderr "ERROR: expected arguments: <board> <project>"
    exit 1
}
set board   [string tolower [lindex $argv 0]]
set project [lindex $argv 1]

set script_dir  [file dirname [file normalize [info script]]]
set repo_root   [file dirname $script_dir]
set project_dir [file join $repo_root projects $board $project]
set meta_file   [file join $project_dir project.meta]

source [file join $script_dir vivado_common.tcl]
source [file join $script_dir ip_common.tcl]

if {![file isfile $meta_file]} {
    puts stderr "ERROR: project metadata not found: $meta_file"
    puts stderr "       create the project first: make new-project BOARD=$board PROJECT=$project"
    exit 1
}

# Read key=value metadata (comments start with #).
proc vz_read_meta {path} {
    array set meta {}
    set fh [open $path r]
    while {[gets $fh line] >= 0} {
        set line [string trim $line]
        if {$line eq "" || [string index $line 0] eq "#"} {
            continue
        }
        set idx [string first "=" $line]
        if {$idx < 1} {
            close $fh
            vz_die "malformed metadata line in $path: $line"
        }
        set key [string trim [string range $line 0 [expr {$idx - 1}]]]
        set val [string trim [string range $line [expr {$idx + 1}] end]]
        set meta($key) $val
    }
    close $fh
    return [array get meta]
}

array set meta [vz_read_meta $meta_file]
foreach key {board project part family} {
    if {![info exists meta($key)] || $meta($key) eq ""} {
        vz_die "$meta_file: missing required key '$key'"
    }
}
if {$meta(board) ne $board || $meta(project) ne $project} {
    vz_die "$meta_file describes $meta(board)/$meta(project), not $board/$project"
}

set part       $meta(part)
set family     $meta(family)
set design_name ${board}_${project}
regsub -all {[^A-Za-z0-9_]} $design_name "_" design_name

# Board definition files for the vendored Avnet/Tria boards.
set bdf_root [file join $repo_root bdf]
set needs_bdf [expr {[info exists meta(bdf_repo)] && $meta(bdf_repo) eq "1"}]
if {[string match "custom-tria:*" [expr {[info exists meta(board_part)] ? $meta(board_part) : ""}]]} {
    set needs_bdf 1
}
if {$needs_bdf && [file isdirectory $bdf_root]} {
    set repo_paths [list $bdf_root]
    if {![catch {get_param board.repoPaths} existing] && [llength $existing] > 0} {
        set repo_paths [concat $existing $repo_paths]
    }
    set_param board.repoPaths $repo_paths
    puts "INFO: board repository $bdf_root"
}

vz_require_version $required_version

# Numeric-safe board version key (same logic as scripts/create_project.tcl).
proc vz_board_version_key {ver} {
    set key 0
    foreach c [split $ver "."] {
        if {![string is integer -strict $c]} { return -1 }
        set key [expr {$key * 1000 + $c}]
    }
    return $key
}

proc vz_newest_board_part {pattern} {
    set parts [get_board_parts -quiet -latest_file_version $pattern]
    set best ""
    set best_key -2
    foreach p $parts {
        set fields [split $p ":"]
        if {[llength $fields] != 4} { continue }
        set key [vz_board_version_key [lindex $fields 3]]
        if {$key > $best_key} {
            set best $p
            set best_key $key
        }
    }
    return $best
}

# Resolve the board part / connections. Kria carriers select the newest
# installed SOM part (falling back to generic k26c) and derive
# board_connections from the carrier part; vendored custom-tria boards use the
# exact board_part from project.meta.
set board_part ""
set board_connections {}
set kind [expr {[info exists meta(board_part_kind)] ? $meta(board_part_kind) : "fixed"}]
if {$kind eq "kria"} {
    set som_part ""
    foreach pattern $meta(som_patterns) {
        set som_part [vz_newest_board_part $pattern]
        if {$som_part ne ""} { break }
    }
    if {$som_part eq ""} {
        vz_die "no SOM board part matching '$meta(som_patterns)' is installed (need Kria K26 board files)"
    }
    set carrier_part ""
    foreach carrier $meta(carrier_candidates) {
        set carrier_part [vz_newest_board_part "*:${carrier}:*"]
        if {$carrier_part ne ""} { break }
    }
    if {$carrier_part ne ""} {
        lassign [split $carrier_part ":"] c_vendor c_name c_part c_rev
        foreach conn $meta(connectors) {
            lappend board_connections $conn "${c_vendor}:${c_name}:${conn}:${c_rev}"
        }
    } else {
        puts "WARNING: no carrier board part for $board is installed; using the SOM part without board_connections"
    }
    set board_part $som_part
    puts "INFO: Kria SOM board part     = $som_part"
    puts "INFO: Kria carrier board part = $carrier_part"
} elseif {[info exists meta(board_part)] && $meta(board_part) ne ""} {
    set board_part $meta(board_part)
}

set build_dir [file join $repo_root build $board $project]
set proj_dir  [file join $build_dir project]
set proj_name $design_name
file mkdir $build_dir

puts "INFO: board=$board project=$project part=$part family=$family"
puts "INFO: board_part=$board_part"

set err_before [vz_error_count]
create_project -force $proj_name $proj_dir -part $part
if {$board_part ne ""} {
    set_property board_part $board_part [current_project]
}
if {[llength $board_connections] == 0 && [info exists meta(board_connections)] && $meta(board_connections) ne ""} {
    set board_connections $meta(board_connections)
}
if {[llength $board_connections] > 0} {
    set_property board_connections $board_connections [current_project]
}
set_property target_language Verilog [current_project]

# Project-local RTL (if any) goes in before the block design.
set rtl_dir [file join $project_dir rtl]
if {[file isdirectory $rtl_dir]} {
    set rtl_files [concat [glob -nocomplain -directory $rtl_dir *.v] \
                          [glob -nocomplain -directory $rtl_dir *.sv]]
    if {[llength $rtl_files] > 0} {
        add_files -norecurse $rtl_files
        update_compile_order -fileset sources_1
    }
}

# Select catalog IP from ip.list (IP repository for packaged IP, RTL sources for
# plain-RTL cores, interface XML for ip/interfaces).
vz_apply_project_ips $repo_root [file join $project_dir ip.list]

# Add project-local constraints.
set xdc_files [glob -nocomplain -directory $project_dir *.xdc]
if {[llength $xdc_files] > 0} {
    add_files -fileset constrs_1 -norecurse $xdc_files
}

# Build the project block design from the project's bd.tcl template.
set ::vz_project_dir $project_dir
set ::vz_repo_root   $repo_root
source [file join $project_dir bd.tcl]
if {[llength [info procs create_project_bd]] == 0} {
    vz_die "$project_dir/bd.tcl does not define create_project_bd"
}
create_project_bd $design_name $family
vz_assert_no_new_errors $err_before "create_project_bd"

puts "INFO: project created: [file join $proj_dir ${proj_name}.xpr]"
close_project
