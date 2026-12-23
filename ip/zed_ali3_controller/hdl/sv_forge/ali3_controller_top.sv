////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module zed_ali3_controller #(
    parameter integer C_PIXEL_CLOCK_RATE = 1,       // Default clock rate is 33.33MHz
    parameter string  C_FAMILY           = "zynq"
) (
    input  logic        reset_in,
    input  logic        clk_in,
    output logic        pll_locked,
    output logic        reset_out,
    output logic        clk_out,
    // 24 bit RGB Parallel Interface
    input  logic        video_de,
    input  logic        video_vsync,
    input  logic        video_hsync,
    input  logic [31:0] video_data,
    // I/O pins
    output logic        ALI_RST_N,
    output logic        ALI_CLK_N,
    output logic        ALI_CLK_P,
    output logic [3:0]  ALI_DATA_N,
    output logic [3:0]  ALI_DATA_P
);

    logic       clk;

    logic       de_r;
    logic       vsync_r;
    logic       hsync_r;
    logic [7:0] red_r;
    logic [7:0] green_r;
    logic [7:0] blue_r;

    always_ff @(posedge clk) begin
        de_r    <= video_de;
        vsync_r <= video_vsync;
        hsync_r <= video_hsync;
        red_r   <= video_data[23:16];
        green_r <= video_data[15:8];
        blue_r  <= video_data[7:0];
    end

    zed_ali3_controller_core #(
        .C_PIXEL_CLOCK_RATE(C_PIXEL_CLOCK_RATE)
    ) zed_ali3_controller_core_l (
        .reset_in   (reset_in),
        .clk_in     (clk_in),
        .pll_locked (pll_locked),
        .reset_out  (reset_out),
        .clk_out    (clk),
        .de         (de_r),
        .vsync      (vsync_r),
        .hsync      (hsync_r),
        .red        (red_r),
        .green      (green_r),
        .blue       (blue_r),
        .ALI_RST_N  (ALI_RST_N),
        .ALI_CLK_N  (ALI_CLK_N),
        .ALI_CLK_P  (ALI_CLK_P),
        .ALI_DATA_N (ALI_DATA_N),
        .ALI_DATA_P (ALI_DATA_P)
    );

    assign clk_out = clk;

endmodule
