////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module hdmi_ddr_output (
    input  logic        clk,
    input  logic        clk90,
    input  logic [7:0]  y,
    input  logic [7:0]  c,
    input  logic        hsync_in,
    input  logic        vsync_in,
    input  logic        de_in,

    output logic        hdmi_clk,
    output logic        hdmi_hsync,
    output logic        hdmi_vsync,
    output logic [15:0] hdmi_d,
    output logic        hdmi_de
);

    logic       hdmi_clk_i;
    logic       hdmi_de_i;
    logic [7:0] hdmi_d_lo_i;

    always_ff @(posedge clk) begin
        hdmi_vsync <= vsync_in;
        hdmi_hsync <= hsync_in;
    end

    ODDR #(
        .DDR_CLK_EDGE("SAME_EDGE"),
        .INIT(1'b0),
        .SRTYPE("SYNC")
    ) ODDR_hdmi_clk (
        .C(clk90),
        .Q(hdmi_clk_i),
        .D1(1'b1),
        .D2(1'b0),
        .CE(1'b1),
        .R(1'b0),
        .S(1'b0)
    );

    ODDR #(
        .DDR_CLK_EDGE("SAME_EDGE"),
        .INIT(1'b0),
        .SRTYPE("SYNC")
    ) ODDR_hdmi_de (
        .C(clk),
        .Q(hdmi_de_i),
        .D1(de_in),
        .D2(de_in),
        .CE(1'b1),
        .R(1'b0),
        .S(1'b0)
    );

    genvar i;
    generate
        for (i = 0; i <= 7; i = i + 1) begin : ddr_gen
            ODDR #(
                .DDR_CLK_EDGE("SAME_EDGE"),
                .INIT(1'b0),
                .SRTYPE("SYNC")
            ) ODDR_hdmi_d (
                .C(clk),
                .Q(hdmi_d_lo_i[i]),
                .D1(c[i]),
                .D2(y[i]),
                .CE(1'b1),
                .R(1'b0),
                .S(1'b0)
            );
        end
    endgenerate

    assign hdmi_clk = hdmi_clk_i;
    assign hdmi_de  = hdmi_de_i;
    assign hdmi_d   = {8'b00000000, hdmi_d_lo_i};

endmodule
