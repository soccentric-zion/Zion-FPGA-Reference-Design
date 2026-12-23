////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity onsemi_vita_cam_v3_1
// (ip/onsemi_vita_cam/hdl/sv_forge/vita_cam_top_v31.sv)

module onsemi_vita_cam_v3_1 #(
    parameter int    C_VIDEO_DATA_WIDTH     = 10,
    parameter int    C_VIDEO_DIRECT_OUTPUT  = 0,
    parameter int    C_IO_VITA_DATA_WIDTH   = 4,
    parameter int    C_INCLUDE_BLC          = 0,
    parameter int    C_INCLUDE_MONITOR      = 0,
    parameter string C_FAMILY               = "zynq",
    parameter int    C_S00_AXI_DATA_WIDTH   = 32,
    parameter int    C_S00_AXI_ADDR_WIDTH   = 8
) (
    input  logic                                    clk200,
    input  logic                                    clk,
    input  logic                                    reset,
    input  logic                                    oe,
    // I/O pins
    output logic                                    io_vita_clk_pll,
    output logic                                    io_vita_reset_n,
    output logic [2:0]                              io_vita_trigger,
    input  logic [1:0]                              io_vita_monitor,
    input  logic                                    io_vita_clk_out_p,
    input  logic                                    io_vita_clk_out_n,
    input  logic                                    io_vita_sync_p,
    input  logic                                    io_vita_sync_n,
    input  logic [C_IO_VITA_DATA_WIDTH-1:0]         io_vita_data_p,
    input  logic [C_IO_VITA_DATA_WIDTH-1:0]         io_vita_data_n,
    // Trigger Port
    input  logic                                    trigger1,
    // Frame Sync Port
    output logic                                    fsync,
    // Video Port
    output logic                                    video_vsync,
    output logic                                    video_hsync,
    output logic                                    video_vblank,
    output logic                                    video_hblank,
    output logic                                    video_active_video,
    output logic [C_VIDEO_DATA_WIDTH-1:0]           video_data,
    // Debug Ports
    output logic [229:0]                            debug_iserdes_o,
    output logic [186:0]                            debug_decoder_o,
    output logic [87:0]                             debug_crc_o,
    output logic [9:0]                              debug_triggen_o,
    output logic [37:0]                             debug_syncgen_o,
    output logic [31:0]                             debug_video_o,

    // Ports of Axi Slave Bus Interface S00_AXI
    input  logic                                    s00_axi_aclk,
    input  logic                                    s00_axi_aresetn,
    input  logic [C_S00_AXI_ADDR_WIDTH-1:0]         s00_axi_awaddr,
    input  logic [2:0]                              s00_axi_awprot,
    input  logic                                    s00_axi_awvalid,
    output logic                                    s00_axi_awready,
    input  logic [C_S00_AXI_DATA_WIDTH-1:0]         s00_axi_wdata,
    input  logic [((C_S00_AXI_DATA_WIDTH/8)-1):0]   s00_axi_wstrb,
    input  logic                                    s00_axi_wvalid,
    output logic                                    s00_axi_wready,
    output logic [1:0]                              s00_axi_bresp,
    output logic                                    s00_axi_bvalid,
    input  logic                                    s00_axi_bready,
    input  logic [C_S00_AXI_ADDR_WIDTH-1:0]         s00_axi_araddr,
    input  logic [2:0]                              s00_axi_arprot,
    input  logic                                    s00_axi_arvalid,
    output logic                                    s00_axi_arready,
    output logic [C_S00_AXI_DATA_WIDTH-1:0]         s00_axi_rdata,
    output logic [1:0]                              s00_axi_rresp,
    output logic                                    s00_axi_rvalid,
    input  logic                                    s00_axi_rready
);

    onsemi_vita_cam_v3_1_S00_AXI #(
        .C_VIDEO_DATA_WIDTH    (C_VIDEO_DATA_WIDTH),
        .C_VIDEO_DIRECT_OUTPUT (C_VIDEO_DIRECT_OUTPUT),
        .C_IO_VITA_DATA_WIDTH  (C_IO_VITA_DATA_WIDTH),
        .C_INCLUDE_BLC         (C_INCLUDE_BLC),
        .C_INCLUDE_MONITOR     (C_INCLUDE_MONITOR),
        .C_FAMILY              (C_FAMILY),
        .C_S_AXI_DATA_WIDTH    (C_S00_AXI_DATA_WIDTH),
        .C_S_AXI_ADDR_WIDTH    (C_S00_AXI_ADDR_WIDTH)
    ) onsemi_vita_cam_v3_1_S00_AXI_inst (
        .S_AXI_ACLK      (s00_axi_aclk),
        .S_AXI_ARESETN   (s00_axi_aresetn),
        .S_AXI_AWADDR    (s00_axi_awaddr),
        .S_AXI_AWPROT    (s00_axi_awprot),
        .S_AXI_AWVALID   (s00_axi_awvalid),
        .S_AXI_AWREADY   (s00_axi_awready),
        .S_AXI_WDATA     (s00_axi_wdata),
        .S_AXI_WSTRB     (s00_axi_wstrb),
        .S_AXI_WVALID    (s00_axi_wvalid),
        .S_AXI_WREADY    (s00_axi_wready),
        .S_AXI_BRESP     (s00_axi_bresp),
        .S_AXI_BVALID    (s00_axi_bvalid),
        .S_AXI_BREADY    (s00_axi_bready),
        .S_AXI_ARADDR    (s00_axi_araddr),
        .S_AXI_ARPROT    (s00_axi_arprot),
        .S_AXI_ARVALID   (s00_axi_arvalid),
        .S_AXI_ARREADY   (s00_axi_arready),
        .S_AXI_RDATA     (s00_axi_rdata),
        .S_AXI_RRESP     (s00_axi_rresp),
        .S_AXI_RVALID    (s00_axi_rvalid),
        .S_AXI_RREADY    (s00_axi_rready),

        .clk200          (clk200),
        .clk             (clk),
        .reset           (reset),
        .oe              (oe),
        // I/O pins
        .io_vita_clk_pll (io_vita_clk_pll),
        .io_vita_reset_n (io_vita_reset_n),
        .io_vita_trigger (io_vita_trigger),
        .io_vita_monitor (io_vita_monitor),
        .io_vita_clk_out_p (io_vita_clk_out_p),
        .io_vita_clk_out_n (io_vita_clk_out_n),
        .io_vita_sync_p  (io_vita_sync_p),
        .io_vita_sync_n  (io_vita_sync_n),
        .io_vita_data_p  (io_vita_data_p),
        .io_vita_data_n  (io_vita_data_n),
        // Trigger Port
        .trigger1        (trigger1),
        // Frame Sync Port
        .fsync           (fsync),
        // Video Port
        .video_vsync     (video_vsync),
        .video_hsync     (video_hsync),
        .video_vblank    (video_vblank),
        .video_hblank    (video_hblank),
        .video_active_video (video_active_video),
        .video_data      (video_data),
        // Debug Ports
        .debug_iserdes_o (debug_iserdes_o),
        .debug_decoder_o (debug_decoder_o),
        .debug_crc_o     (debug_crc_o),
        .debug_triggen_o (debug_triggen_o),
        .debug_syncgen_o (debug_syncgen_o),
        .debug_video_o   (debug_video_o)
    );

endmodule
