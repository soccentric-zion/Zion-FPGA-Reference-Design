////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module zed_hdmi_out #(
    parameter integer C_DATA_WIDTH = 16,
    parameter string  C_FAMILY     = "virtex6"
) (
    input  logic                      clk,
    input  logic                      reset,
    // Audio Input Port
    input  logic                      audio_spdif,
    // Video Ports
    input  logic                      video_vsync,
    input  logic                      video_hsync,
    input  logic                      video_de,
    input  logic [C_DATA_WIDTH-1:0]   video_data,
    // I/O pins
    output logic                      io_hdmio_spdif,
    output logic [15:0]               io_hdmio_video,
    output logic                      io_hdmio_vsync,
    output logic                      io_hdmio_hsync,
    output logic                      io_hdmio_de,
    output logic                      io_hdmio_clk
);

    logic        clk_n;

    logic        net0;
    logic        net1;

    logic        oe;
    logic        oe_n;

    // Audio Port
    logic        spdif_r;

    // Video Port
    logic [15:0] video_r;
    logic        vsync_r;
    logic        hsync_r;
    logic        de_r;

    // IOB Registers
    (* IOB = "TRUE" *) logic        hdmi_spdif_o;
    (* IOB = "TRUE" *) logic [15:0] hdmi_video_o;
    (* IOB = "TRUE" *) logic        hdmi_vsync_o;
    (* IOB = "TRUE" *) logic        hdmi_hsync_o;
    (* IOB = "TRUE" *) logic        hdmi_de_o;
    (* IOB = "TRUE" *) logic        hdmi_clk_o;

    logic        hdmi_spdif_t;
    logic [15:0] hdmi_video_t;
    logic        hdmi_vsync_t;
    logic        hdmi_hsync_t;
    logic        hdmi_de_t;
    logic        hdmi_clk_t;

    assign clk_n = ~clk;

    assign oe   = 1'b1;
    assign oe_n = ~oe;

    assign net0 = 1'b0;
    assign net1 = 1'b1;

    // Audio Port
    assign spdif_r = audio_spdif;

    // Video Ports
    generate
        if (C_DATA_WIDTH == 16) begin : VIDEO_PORTS_16BIT_GEN
            always_ff @(posedge clk) begin
                video_r <= video_data[15:0];
                vsync_r <= video_vsync;
                hsync_r <= video_hsync;
                de_r    <= video_de;
            end
        end else begin : VIDEO_PORTS_UNSUPPORTED_GEN
            always_ff @(posedge clk) begin
                video_r <= 16'h0;
                vsync_r <= 1'b0;
                hsync_r <= 1'b0;
                de_r    <= 1'b0;
            end
        end
    endgenerate

    // IOB Registers
    always_ff @(posedge clk) begin
        hdmi_spdif_o <= spdif_r;
        hdmi_video_o <= video_r;
        hdmi_vsync_o <= vsync_r;
        hdmi_hsync_o <= hsync_r;
        hdmi_de_o    <= de_r;
        //
        hdmi_spdif_t <= oe_n;
        hdmi_video_t <= {16{oe_n}};
        hdmi_vsync_t <= oe_n;
        hdmi_hsync_t <= oe_n;
        hdmi_de_t    <= oe_n;
    end

    generate
        if (C_FAMILY == "spartan3adsp") begin : S3ADSP_GEN
            ODDR2 #(
                .DDR_ALIGNMENT("NONE"), // "NONE", "C0" or "C1"
                .INIT         (1'b1),   // Sets initial state of Q
                .SRTYPE       ("ASYNC") // Reset type
            ) ODDR_hdmi_clk_o (
                .Q (hdmi_clk_o),
                .C0(clk),
                .C1(clk_n),
                .CE(net1),
                .D0(net0),
                .D1(net1),
                .R (net0),
                .S (net0)
            );

            ODDR2 #(
                .DDR_ALIGNMENT("NONE"), // "NONE", "C0" or "C1"
                .INIT         (1'b1),   // Sets initial state of Q
                .SRTYPE       ("ASYNC") // Reset type
            ) ODDR_hdmi_clk_t (
                .Q (hdmi_clk_t),
                .C0(clk),
                .C1(clk_n),
                .CE(net1),
                .D0(oe_n),
                .D1(oe_n),
                .R (net0),
                .S (net0)
            );
        end

        if (C_FAMILY == "spartan6") begin : S6_GEN
            ODDR2 #(
                .DDR_ALIGNMENT("C0"),   // "NONE", "C0" or "C1"
                .INIT         (1'b1),   // Sets initial state of Q
                .SRTYPE       ("ASYNC") // Reset type
            ) ODDR_hdmi_clk_o (
                .Q (hdmi_clk_o),
                .C0(clk),
                .C1(clk_n),
                .CE(net1),
                .D0(net0),
                .D1(net1),
                .R (net0),
                .S (net0)
            );

            ODDR2 #(
                .DDR_ALIGNMENT("C0"),   // "NONE", "C0" or "C1"
                .INIT         (1'b1),   // Sets initial state of Q
                .SRTYPE       ("ASYNC") // Reset type
            ) ODDR_hdmi_clk_t (
                .Q (hdmi_clk_t),
                .C0(clk),
                .C1(clk_n),
                .CE(net1),
                .D0(oe_n),
                .D1(oe_n),
                .R (net0),
                .S (net0)
            );
        end

        if ((C_FAMILY == "virtex6") || (C_FAMILY == "zynq") || (C_FAMILY == "kintex7") || (C_FAMILY == "artix7") || (C_FAMILY == "virtex7")) begin : V6_GEN
            ODDR #(
                .DDR_CLK_EDGE("SAME_EDGE"), // "OPPOSITE_EDGE" or "SAME_EDGE"
                .INIT        (1'b1),        // Sets initial state of Q
                .SRTYPE      ("ASYNC")      // Reset type
            ) ODDR_hdmi_clk_o (
                .Q (hdmi_clk_o),
                .C (clk),
                .CE(net1),
                .D1(net0),
                .D2(net1),
                .R (net0),
                .S (net0)
            );

            ODDR #(
                .DDR_CLK_EDGE("SAME_EDGE"), // "OPPOSITE_EDGE" or "SAME_EDGE"
                .INIT        (1'b1),        // Sets initial state of Q
                .SRTYPE      ("ASYNC")      // Reset type
            ) ODDR_hdmi_clk_t (
                .Q (hdmi_clk_t),
                .C (clk),
                .CE(net1),
                .D1(oe_n),
                .D2(oe_n),
                .R (net0),
                .S (net0)
            );
        end
    endgenerate

    // Tri-stateable outputs
    //    Can be used to disable outputs to FMC connector
    //    until FMC module is correctly identified.
    OBUFT OBUFT_hdmio_spdif (
        .O(io_hdmio_spdif),
        .I(hdmi_spdif_o),
        .T(hdmi_spdif_t)
    );

    generate
        for (genvar I = 0; I <= 15; I = I + 1) begin : IO1
            OBUFT OBUFT_hdmio_video (
                .O(io_hdmio_video[I]),
                .I(hdmi_video_o[I]),
                .T(hdmi_video_t[I])
            );
        end
    endgenerate

    OBUFT OBUFT_hdmio_vsync (
        .O(io_hdmio_vsync),
        .I(hdmi_vsync_o),
        .T(hdmi_vsync_t)
    );

    OBUFT OBUFT_hdmio_hsync (
        .O(io_hdmio_hsync),
        .I(hdmi_hsync_o),
        .T(hdmi_hsync_t)
    );

    OBUFT OBUFT_hdmio_de (
        .O(io_hdmio_de),
        .I(hdmi_de_o),
        .T(hdmi_de_t)
    );

    OBUFT OBUFT_hdmio_clk (
        .O(io_hdmio_clk),
        .I(hdmi_clk_o),
        .T(hdmi_clk_t)
    );

endmodule
