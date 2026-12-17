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
set script_dir  [file dirname [file normalize [info script]]]
set repo_root   [file dirname $script_dir]
set build_dir   [file join $repo_root build $board]
set proj_dir    [file join $build_dir project]
set proj_name   "zion_${board}"

file mkdir $build_dir

# ---- Tool version -------------------------------------------------------------
source [file join $script_dir vivado_common.tcl]
vz_require_version $required_version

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

set carrier_part ""
foreach carrier_name $carrier_candidates {
    set carrier_part [newest_board_part "*:${carrier_name}:*"]
    if {$carrier_part ne ""} { break }
}
if {$carrier_part eq ""} {
    puts stderr "ERROR: no carrier board part matching [list $carrier_candidates] is installed."
    puts stderr "       Install the Kria ${board} carrier board files (Vivado board store)."
    exit 1
}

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

# The generic production K26 SOM part (k26c) carries the SOM MIO/DDR/clocks
# preset only; the carrier-dependent PS peripherals come from the carrier file
# and from the carrier-aware Kria SOM part (kv260_som / kr260_som). Falling
# back to k26c still builds, but the exported XSA then describes fewer PS
# peripherals than the BSP device tree enables.
if {[lindex [split $som_part ":"] 1] eq "k26c"} {
    puts "WARNING: falling back to the generic K26 SOM board part '$som_part'."
    puts "WARNING: carrier-specific PS presets (USB, GEM, SD, DP, I2C) are NOT applied;"
    puts "WARNING: install the Kria ${board}_som board files for a BSP-matching XSA."
}

# ---- Project ------------------------------------------------------------------
create_project -force $proj_name $proj_dir -part $part
set_property board_part $som_part [current_project]
set_property board_connections $board_connections [current_project]
set_property target_language Verilog [current_project]

# ---- RTL ---------------------------------------------------------------------
# All repository RTL is SystemVerilog (.sv). Vivado IP Integrator does not allow
# .sv files as direct top-level BD module references (UG994, filemgmt 56-195),
# so generate thin Verilog-2001 shims under build/<board>/bd_shims/ at project
# creation time.
set shim_dir [file join $build_dir bd_shims]
file mkdir $shim_dir

set sync_shim [file join $shim_dir zion_gpio_sync_bd.v]
set fh [open $sync_shim w]
puts $fh {`timescale 1ns / 1ps
module zion_gpio_sync_bd #(
    parameter integer WIDTH = 4
) (
    input  wire             clk_i,
    input  wire [WIDTH-1:0] async_i,
    output wire [WIDTH-1:0] sync_o
);
    zion_gpio_sync #(.WIDTH(WIDTH)) u_impl (
        .clk_i  (clk_i),
        .async_i(async_i),
        .sync_o (sync_o)
    );
endmodule}
close $fh

set core_shim [file join $shim_dir zion_pl_core_bd.v]
set fh [open $core_shim w]
puts $fh {`timescale 1ns / 1ps
module zion_pl_core_bd #(
    parameter integer NUM_IO        = 4,
    parameter integer DMA_MEM_WORDS = 1024,
    parameter integer DMA_ADDR_BITS = 10,
    parameter [31:0]  DEFAULT_WDG   = 32'd100000000,
    parameter [31:0]  DEFAULT_HS_TO = 32'd10000000
) (
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 aclk CLK" *)
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axi_ctrl:s_axi_dma, ASSOCIATED_RESET aresetn" *)
    input  wire              aclk,
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 aresetn RST" *)
    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_LOW" *)
    input  wire              aresetn,
    input  wire [11:0]       s_axi_ctrl_awaddr,
    input  wire [2:0]        s_axi_ctrl_awprot,
    input  wire              s_axi_ctrl_awvalid,
    output wire              s_axi_ctrl_awready,
    input  wire [31:0]       s_axi_ctrl_wdata,
    input  wire [3:0]        s_axi_ctrl_wstrb,
    input  wire              s_axi_ctrl_wvalid,
    output wire              s_axi_ctrl_wready,
    output wire [1:0]        s_axi_ctrl_bresp,
    output wire              s_axi_ctrl_bvalid,
    input  wire              s_axi_ctrl_bready,
    input  wire [11:0]       s_axi_ctrl_araddr,
    input  wire [2:0]        s_axi_ctrl_arprot,
    input  wire              s_axi_ctrl_arvalid,
    output wire              s_axi_ctrl_arready,
    output wire [31:0]       s_axi_ctrl_rdata,
    output wire [1:0]        s_axi_ctrl_rresp,
    output wire              s_axi_ctrl_rvalid,
    input  wire              s_axi_ctrl_rready,
    input  wire [11:0]       s_axi_dma_awaddr,
    input  wire [2:0]        s_axi_dma_awprot,
    input  wire              s_axi_dma_awvalid,
    output wire              s_axi_dma_awready,
    input  wire [31:0]       s_axi_dma_wdata,
    input  wire [3:0]        s_axi_dma_wstrb,
    input  wire              s_axi_dma_wvalid,
    output wire              s_axi_dma_wready,
    output wire [1:0]        s_axi_dma_bresp,
    output wire              s_axi_dma_bvalid,
    input  wire              s_axi_dma_bready,
    input  wire [11:0]       s_axi_dma_araddr,
    input  wire [2:0]        s_axi_dma_arprot,
    input  wire              s_axi_dma_arvalid,
    output wire              s_axi_dma_arready,
    output wire [31:0]       s_axi_dma_rdata,
    output wire [1:0]        s_axi_dma_rresp,
    output wire              s_axi_dma_rvalid,
    input  wire              s_axi_dma_rready,
    input  wire [NUM_IO-1:0] gpio_sync_i,
    input  wire [NUM_IO-1:0] gpio_o_i,
    output wire [NUM_IO-1:0] gpio_out_o,
    (* X_INTERFACE_INFO = "xilinx.com:signal:interrupt:1.0 irq_o INTERRUPT" *)
    (* X_INTERFACE_PARAMETER = "SENSITIVITY LEVEL_HIGH" *)
    output wire              irq_o
);
    zion_pl_core #(
        .NUM_IO       (NUM_IO),
        .DMA_MEM_WORDS(DMA_MEM_WORDS),
        .DMA_ADDR_BITS(DMA_ADDR_BITS),
        .DEFAULT_WDG  (DEFAULT_WDG),
        .DEFAULT_HS_TO(DEFAULT_HS_TO)
    ) u_impl (
        .aclk               (aclk),
        .aresetn            (aresetn),
        .s_axi_ctrl_awaddr  (s_axi_ctrl_awaddr),
        .s_axi_ctrl_awprot  (s_axi_ctrl_awprot),
        .s_axi_ctrl_awvalid (s_axi_ctrl_awvalid),
        .s_axi_ctrl_awready (s_axi_ctrl_awready),
        .s_axi_ctrl_wdata   (s_axi_ctrl_wdata),
        .s_axi_ctrl_wstrb   (s_axi_ctrl_wstrb),
        .s_axi_ctrl_wvalid  (s_axi_ctrl_wvalid),
        .s_axi_ctrl_wready  (s_axi_ctrl_wready),
        .s_axi_ctrl_bresp   (s_axi_ctrl_bresp),
        .s_axi_ctrl_bvalid  (s_axi_ctrl_bvalid),
        .s_axi_ctrl_bready  (s_axi_ctrl_bready),
        .s_axi_ctrl_araddr  (s_axi_ctrl_araddr),
        .s_axi_ctrl_arprot  (s_axi_ctrl_arprot),
        .s_axi_ctrl_arvalid (s_axi_ctrl_arvalid),
        .s_axi_ctrl_arready (s_axi_ctrl_arready),
        .s_axi_ctrl_rdata   (s_axi_ctrl_rdata),
        .s_axi_ctrl_rresp   (s_axi_ctrl_rresp),
        .s_axi_ctrl_rvalid  (s_axi_ctrl_rvalid),
        .s_axi_ctrl_rready  (s_axi_ctrl_rready),
        .s_axi_dma_awaddr   (s_axi_dma_awaddr),
        .s_axi_dma_awprot   (s_axi_dma_awprot),
        .s_axi_dma_awvalid  (s_axi_dma_awvalid),
        .s_axi_dma_awready  (s_axi_dma_awready),
        .s_axi_dma_wdata    (s_axi_dma_wdata),
        .s_axi_dma_wstrb    (s_axi_dma_wstrb),
        .s_axi_dma_wvalid   (s_axi_dma_wvalid),
        .s_axi_dma_wready   (s_axi_dma_wready),
        .s_axi_dma_bresp    (s_axi_dma_bresp),
        .s_axi_dma_bvalid   (s_axi_dma_bvalid),
        .s_axi_dma_bready   (s_axi_dma_bready),
        .s_axi_dma_araddr   (s_axi_dma_araddr),
        .s_axi_dma_arprot   (s_axi_dma_arprot),
        .s_axi_dma_arvalid  (s_axi_dma_arvalid),
        .s_axi_dma_arready  (s_axi_dma_arready),
        .s_axi_dma_rdata    (s_axi_dma_rdata),
        .s_axi_dma_rresp    (s_axi_dma_rresp),
        .s_axi_dma_rvalid   (s_axi_dma_rvalid),
        .s_axi_dma_rready   (s_axi_dma_rready),
        .gpio_sync_i        (gpio_sync_i),
        .gpio_o_i           (gpio_o_i),
        .gpio_out_o         (gpio_out_o),
        .irq_o              (irq_o)
    );
endmodule}
close $fh

add_files -norecurse [list \
    [file join $repo_root rtl zion_gpio_sync.sv] \
    [file join $repo_root rtl zion_pwm.sv] \
    [file join $repo_root rtl zion_input_capture.sv] \
    [file join $repo_root rtl zion_dma_engine.sv] \
    [file join $repo_root rtl zion_pl_core.sv] \
    $sync_shim \
    $core_shim \
]
update_compile_order -fileset sources_1

# ---- Block design -------------------------------------------------------------
source [file join $repo_root bd zion_bd.tcl]
create_zion_bd

# ---- Constraints --------------------------------------------------------------
# Shared PMOD constraints first, then the board file, which may override any
# assignment from the shared file (Vivado keeps the last value set).
set xdc_common [file join $repo_root constraints pmod_common.xdc]
set xdc_board  [file join $repo_root constraints ${board}.xdc]
add_files -fileset constrs_1 -norecurse $xdc_common
add_files -fileset constrs_1 -norecurse $xdc_board

puts "INFO: project created: [file join $proj_dir ${proj_name}.xpr]"
close_project
