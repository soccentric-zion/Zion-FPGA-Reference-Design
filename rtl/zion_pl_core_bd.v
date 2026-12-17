// zion_pl_core_bd.v — thin Verilog-2001 wrapper for Vivado IP Integrator.
//
// Vivado IP Integrator (`create_bd_cell -type module -reference`) does not
// accept SystemVerilog (.sv) files as top-level module references (UG994).
// All RTL logic lives in rtl/zion_pl_core.sv and its SystemVerilog submodules.

`timescale 1ns / 1ps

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

endmodule
