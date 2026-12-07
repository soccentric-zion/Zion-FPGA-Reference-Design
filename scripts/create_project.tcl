# create_project.tcl — create the Zion Vivado project for one carrier board.
#
# Usage (from the repository root; `make project BOARD=kr260` does this):
#   vivado -mode batch -source scripts/create_project.tcl -tclargs kr260|kv260
#
# Result: build/<board>/project/zion_<board>.xpr with the block design from
# bd/zion_bd.tcl and constraints/<board>.xdc.
#
# Fails unless the running Vivado is exactly 2025.2 (matches meta-zion's
# AMD rel-v2025.2 layers, so the XSA lines up with the Yocto BSP).

set required_version "2025.2"
set part             "xck26-sfvc784-2LV-c"

# ---- Arguments ----------------------------------------------------------------
if {[llength $argv] != 1} {
    puts stderr "ERROR: expected one argument: kr260 | kv260"
    exit 1
}
set board [string tolower [lindex $argv 0]]
switch -- $board {
    kr260 {
        set carrier    "kr260_carrier"
        # KR260 uses both SOM240 connectors.
        set connectors {som240_1_connector som240_2_connector}
    }
    kv260 {
        set carrier    "kv260_carrier"
        set connectors {som240_1_connector}
    }
    default {
        puts stderr "ERROR: unknown board '$board' (expected kr260 or kv260)"
        exit 1
    }
}

# ---- Tool version -------------------------------------------------------------
set have_version [version -short]
if {$have_version ne $required_version} {
    puts stderr "ERROR: Vivado $required_version required, found $have_version"
    exit 1
}

# ---- Paths --------------------------------------------------------------------
set script_dir  [file dirname [file normalize [info script]]]
set repo_root   [file dirname $script_dir]
set build_dir   [file join $repo_root build $board]
set proj_dir    [file join $build_dir project]
set proj_name   "zion_${board}"

file mkdir $build_dir

# ---- Board parts --------------------------------------------------------------
# The K26 SOM and carrier board files ship with Vivado (or via the Xilinx
# board store). Pick the latest installed revision rather than pinning one.
proc latest_board_part {pattern} {
    set parts [get_board_parts -quiet -latest_file_version $pattern]
    if {[llength $parts] == 0} {
        puts stderr "ERROR: no board part matching '$pattern' is installed."
        puts stderr "       Install the Kria K26 / carrier board files (Vivado board store)."
        exit 1
    }
    return [lindex [lsort -dictionary $parts] end]
}

set som_part     [latest_board_part "*:k26c:*"]
set carrier_part [latest_board_part "*:${carrier}:*"]

# carrier_part looks like vendor:name:part0:version; connections reuse
# vendor, name and version with the connector name in place of part0.
lassign [split $carrier_part ":"] c_vendor c_name c_part c_rev
set board_connections {}
foreach conn $connectors {
    lappend board_connections $conn "${c_vendor}:${c_name}:${conn}:${c_rev}"
}

puts "INFO: board=$board part=$part"
puts "INFO: SOM board part     = $som_part"
puts "INFO: carrier board part = $carrier_part"
puts "INFO: board connections  = $board_connections"

# ---- Project ------------------------------------------------------------------
create_project -force $proj_name $proj_dir -part $part
set_property board_part $som_part [current_project]
set_property board_connections $board_connections [current_project]
set_property target_language Verilog [current_project]

# ---- Block design -------------------------------------------------------------
source [file join $repo_root bd zion_bd.tcl]
create_zion_bd

# ---- Constraints --------------------------------------------------------------
set xdc [file join $repo_root constraints ${board}.xdc]
add_files -fileset constrs_1 -norecurse $xdc

puts "INFO: project created: [file join $proj_dir ${proj_name}.xpr]"
close_project
