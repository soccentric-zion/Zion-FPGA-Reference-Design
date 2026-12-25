# create_project.tcl — create the Zion Vivado project for one carrier board.
#
# Usage (from the repository root; `make project BOARD=kr260` does this):
#   vivado -mode batch -source scripts/create_project.tcl -tclargs kr260|kv260
#
# Result: build/<board>/project/zion_<board>.xpr with the block design from
# projects/zion/bd/zion_bd.tcl and projects/zion/constraints/<board>.xdc.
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
        # Carrier board part name(s) to look for, most specific first. The
        # KR260 carrier connections are published as "kr260_carrier" in some
        # board-file generations; the 2024.1 board store only ships
        # "kr260_som", which carries the som240 connectors as well.
        set carrier_candidates {kr260_carrier kr260_som}
        # Carrier-aware Kria SOM board part first; the generic production K26
        # SOM part is the fallback (it carries no carrier PS presets).
        set som_patterns {*:kr260_som:* *:k26c:*}
        # KR260 uses both SOM240 connectors.
        set connectors   {som240_1_connector som240_2_connector}
    }
    kv260 {
        # The KV260 carrier is NOT published as "kv260_carrier"; depending on
        # the board-file generation it appears as "kv260" or "kv260_som".
        # Try the candidates in order and derive the connection strings from
        # whichever part is actually installed.
        set carrier_candidates {kv260 kv260_som kv260_carrier}
        set som_patterns {*:kv260_som:* *:k26c:*}
        set connectors   {som240_1_connector}
    }
    default {
        puts stderr "ERROR: unknown board '$board' (expected kr260 or kv260)"
        exit 1
    }
}

# ---- Paths --------------------------------------------------------------------
set script_dir   [file dirname [file normalize [info script]]]
set repo_root    [file dirname $script_dir]
set project_dir  [file join $repo_root projects zion]
set build_dir    [file join $repo_root build $board]
set proj_dir     [file join $build_dir project]
set proj_name    "zion_${board}"

file mkdir $build_dir

# ---- Tool version -------------------------------------------------------------
source [file join $script_dir vivado_common.tcl]
source [file join $script_dir ip_common.tcl]
vz_require_version $required_version
set err_before [vz_error_count]

# ---- Board parts --------------------------------------------------------------
# The K26 SOM and carrier board files ship with Vivado (or via the Xilinx
# board store). Board parts are named vendor:name:part0:version and several
# revisions may be installed, so pick the newest rather than pinning one.

# Numeric-sortable key for a board-file version such as "1.10".
proc board_version_key {ver} {
    set key 0
    foreach c [split $ver "."] {
        if {![string is integer -strict $c]} { return -1 }
        set key [expr {$key * 1000 + $c}]
    }
    return $key
}

# Newest installed board part matching $pattern, or "" when none matches.
proc newest_board_part {pattern} {
    set parts [get_board_parts -quiet -latest_file_version $pattern]
    set best     ""
    set best_key -2
    foreach part $parts {
        set fields [split $part ":"]
        if {[llength $fields] != 4} { continue }
        set key [board_version_key [lindex $fields 3]]
        if {$key > $best_key} {
            set best     $part
            set best_key $key
        }
    }
    return $best
}

set som_part ""
foreach pattern $som_patterns {
    set som_part [newest_board_part $pattern]
    if {$som_part ne ""} { break }
}
if {$som_part eq ""} {
    puts stderr "ERROR: no SOM board part matching '$som_patterns' is installed."
    puts stderr "       Install the Kria K26 SOM / carrier board files (Vivado board store)."
    exit 1
}

set som_is_generic [expr {[lindex [split $som_part ":"] 1] eq "k26c"}]

set carrier_part ""
foreach carrier_name $carrier_candidates {
    set carrier_part [newest_board_part "*:${carrier_name}:*"]
    if {$carrier_part ne ""} { break }
}
if {$carrier_part eq "" && !$som_is_generic} {
    puts stderr "ERROR: no carrier board part matching [list $carrier_candidates] is installed."
    puts stderr "       Install the Kria ${board} carrier board files (Vivado board store)."
    exit 1
}

# carrier_part looks like vendor:name:part0:version; connections reuse
# vendor, name and version with the connector name in place of part0.
set board_connections {}
if {$carrier_part ne ""} {
    lassign [split $carrier_part ":"] c_vendor c_name c_part c_rev
    foreach conn $connectors {
        lappend board_connections $conn "${c_vendor}:${c_name}:${conn}:${c_rev}"
    }
    if {$carrier_part eq $som_part} {
        puts "WARNING: carrier board part equals the SOM board part '$carrier_part';"
        puts "WARNING: board_connections will reference the SOM's own connectors. Verify in Vivado."
    }
} else {
    puts "WARNING: no ${board} carrier board part is installed; continuing with the generic"
    puts "WARNING: K26 SOM part and without board_connections (carrier PS presets unavailable)."
}

puts "INFO: board=$board part=$part"
puts "INFO: SOM board part     = $som_part"
puts "INFO: carrier board part = $carrier_part"
puts "INFO: board connections  = $board_connections"

# The generic production K26 SOM part (k26c) carries the SOM MIO/DDR/clocks
# preset only; the carrier-dependent PS peripherals come from the carrier file
# and from the carrier-aware Kria SOM part (kv260_som / kr260_som). Falling
# back to k26c still builds, but the exported XSA then describes fewer PS
# peripherals than the BSP device tree enables.
if {$som_is_generic} {
    puts "WARNING: falling back to the generic K26 SOM board part '$som_part'."
    puts "WARNING: carrier-specific PS presets (USB, GEM, SD, DP, I2C) are NOT applied;"
    puts "WARNING: install the Kria ${board}_som board files for a BSP-matching XSA."
}

# ---- Project ------------------------------------------------------------------
create_project -force $proj_name $proj_dir -part $part
set_property board_part $som_part [current_project]
if {[llength $board_connections] > 0} {
    set_property board_connections $board_connections [current_project]
}
set_property target_language Verilog [current_project]

# ---- RTL ---------------------------------------------------------------------
# The input synchronizer and ZION control block are referenced by the block
# design (create_bd_cell -type module -reference), so they have to be in the
# project first.
add_files -norecurse [file join $project_dir rtl zion_gpio_sync.v]
add_files -norecurse [file join $project_dir rtl zion_ctrl.v]
update_compile_order -fileset sources_1

# ---- IP catalog selection ------------------------------------------------------
# Only IP named in projects/zion/ip.list is added to this project.
vz_apply_project_ips $repo_root [file join $project_dir ip.list]

# ---- Block design -------------------------------------------------------------
source [file join $project_dir bd zion_bd.tcl]
create_zion_bd

# ---- Constraints --------------------------------------------------------------
# Shared PMOD constraints first, then the board file, which may override any
# assignment from the shared file (Vivado keeps the last value set).
set xdc_common [file join $project_dir constraints pmod_common.xdc]
set xdc_board  [file join $project_dir constraints ${board}.xdc]
add_files -fileset constrs_1 -norecurse $xdc_common
add_files -fileset constrs_1 -norecurse $xdc_board
vz_assert_no_new_errors $err_before "create_project"

puts "INFO: project created: [file join $proj_dir ${proj_name}.xpr]"
close_project
