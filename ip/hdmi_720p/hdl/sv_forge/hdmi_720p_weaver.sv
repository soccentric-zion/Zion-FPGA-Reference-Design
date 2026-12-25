////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module hdmi (
    input  logic        clk_100,
    output logic        hdmi_clk,
    output logic        hdmi_hsync,
    output logic        hdmi_vsync,
    output logic [15:0] hdmi_d,
    output logic        hdmi_de
);

    // Clocking
    logic clk;
    logic clk0;
    logic clk90;
    logic clkfb;

    // Signals from the Video Generator
    logic [7:0] pattern_r;
    logic [7:0] pattern_g;
    logic [7:0] pattern_b;
    logic       pattern_hsync;
    logic       pattern_vsync;
    logic       pattern_hblank;
    logic       pattern_vblank;
    logic       pattern_de;

    // Signals from the pixel pair convertor
    logic [8:0] c422_r1;
    logic [8:0] c422_g1;
    logic [8:0] c422_b1;
    logic [8:0] c422_r2;
    logic [8:0] c422_g2;
    logic [8:0] c422_b2;
    logic       c422_pair_start;
    logic       c422_hsync;
    logic       c422_vsync;
    logic       c422_hblank;
    logic       c422_vblank;
    logic       c422_de;

    // Signals from the colour space convertor
    logic [7:0] csc_y;
    logic [7:0] csc_c;
    logic       csc_hsync;
    logic       csc_vsync;
    logic       csc_hblank;
    logic       csc_vblank;
    logic       csc_de;

    // signals from the output range clampler
    logic [7:0] clamper_c;
    logic [7:0] clamper_y;
    logic       clamper_hsync;
    logic       clamper_vsync;
    logic       clamper_de;

    video_generator i_video_generator (
        .clk    (clk),
        .r      (pattern_r),
        .g      (pattern_g),
        .b      (pattern_b),
        .de     (pattern_de),
        .vsync  (pattern_vsync),
        .hsync  (pattern_hsync),
        .vblank (pattern_vblank),
        .hblank (pattern_hblank)
    );

    convert_444_422 i_convert_444_422 (
        .clk            (clk),
        .r_in           (pattern_r),
        .g_in           (pattern_g),
        .b_in           (pattern_b),
        .hsync_in       (pattern_hsync),
        .vsync_in       (pattern_vsync),
        .hblank_in      (pattern_hblank),
        .vblank_in      (pattern_vblank),
        .de_in          (pattern_de),
        .r1_out         (c422_r1),
        .g1_out         (c422_g1),
        .b1_out         (c422_b1),
        .r2_out         (c422_r2),
        .g2_out         (c422_g2),
        .b2_out         (c422_b2),
        .pair_start_out (c422_pair_start),
        .hsync_out      (c422_hsync),
        .vsync_out      (c422_vsync),
        .hblank_out     (c422_hblank),
        .vblank_out     (c422_vblank),
        .de_out         (c422_de)
    );

    colour_space_conversion i_csc (
        .clk           (clk),
        .r1_in         (c422_r1),
        .g1_in         (c422_g1),
        .b1_in         (c422_b1),
        .r2_in         (c422_r2),
        .g2_in         (c422_g2),
        .b2_in         (c422_b2),
        .pair_start_in (c422_pair_start),
        .vsync_in      (c422_vsync),
        .hsync_in      (c422_hsync),
        .vblank_in     (c422_vblank),
        .hblank_in     (c422_hblank),
        .de_in         (c422_de),
        .y_out         (csc_y),
        .c_out         (csc_c),
        .hsync_out     (csc_hsync),
        .vsync_out     (csc_vsync),
        .de_out        (csc_de),
        .vblank_out    (csc_vblank),
        .hblank_out    (csc_hblank)
    );

    hdmi_720p_embed_syncs i_adv7511_embed_syncs (
        .clk            (clk),
        .vsync_i        (csc_vsync),
        .hsync_i        (csc_hsync),
        .vblank_i       (csc_vblank),
        .hblank_i       (csc_hblank),
        .active_video_i (csc_de),
        .y_data_i       (csc_y),
        .c_data_i       (csc_c),
        .vsync_o        (clamper_vsync),
        .hsync_o        (clamper_hsync),
        .y_data_o       (clamper_y),
        .c_data_o       (clamper_c),
        .active_video_o (clamper_de)
    );

    hdmi_ddr_output i_hdmi_ddr_output (
        .clk        (clk),
        .clk90      (clk90),
        .y          (clamper_y),
        .c          (clamper_c),
        .hsync_in   (clamper_hsync),
        .vsync_in   (clamper_vsync),
        .de_in      (clamper_de),
        .hdmi_clk   (hdmi_clk),
        .hdmi_hsync (hdmi_hsync),
        .hdmi_vsync (hdmi_vsync),
        .hdmi_d     (hdmi_d),
        .hdmi_de    (hdmi_de)
    );

    // Generate a 75MHz pixel clock and one with 90 degree phase shift from the 100MHz system clock.
    PLLE2_BASE PLLE2_BASE_inst (
        .BANDWIDTH        ("OPTIMIZED"),  // OPTIMIZED, HIGH, LOW
        .CLKFBOUT_MULT    (9),            // Multiply value for all CLKOUT, (2-64)
        .CLKFBOUT_PHASE   (0.0),          // Phase offset in degrees of CLKFB, (-360.000-360.000).
        .CLKIN1_PERIOD    (10.0),         // Input clock period in ns to ps resolution (i.e. 33.333 is 30 MHz).
        // CLKOUT0_DIVIDE - CLKOUT5_DIVIDE: Divide amount for each CLKOUT (1-128)
        .CLKOUT0_DIVIDE   (9),
        .CLKOUT1_DIVIDE   (12),
        .CLKOUT2_DIVIDE   (12),
        .CLKOUT3_DIVIDE   (1),
        .CLKOUT4_DIVIDE   (1),
        .CLKOUT5_DIVIDE   (1),
        // CLKOUT0_DUTY_CYCLE - CLKOUT5_DUTY_CYCLE: Duty cycle for each CLKOUT (0.001-0.999).
        .CLKOUT0_DUTY_CYCLE (0.5),
        .CLKOUT1_DUTY_CYCLE (0.5),
        .CLKOUT2_DUTY_CYCLE (0.5),
        .CLKOUT3_DUTY_CYCLE (0.5),
        .CLKOUT4_DUTY_CYCLE (0.5),
        .CLKOUT5_DUTY_CYCLE (0.5),
        // CLKOUT0_PHASE - CLKOUT5_PHASE: Phase offset for each CLKOUT (-360.000-360.000).
        .CLKOUT0_PHASE    (0.0),
        .CLKOUT1_PHASE    (0.0),
        .CLKOUT2_PHASE    (135.0),
        .CLKOUT3_PHASE    (0.0),
        .CLKOUT4_PHASE    (0.0),
        .CLKOUT5_PHASE    (0.0),
        .DIVCLK_DIVIDE    (1),            // Master division value, (1-56)
        .REF_JITTER1      (0.0),          // Reference input jitter in UI, (0.000-0.999).
        .STARTUP_WAIT     ("FALSE"),      // Delay DONE until PLL Locks, ("TRUE"/"FALSE")
        // Clock Outputs: 1-bit (each) output: User configurable clock outputs
        .CLKOUT0  (clk0),
        .CLKOUT1  (clk),
        .CLKOUT2  (clk90),
        .CLKOUT3  (),
        .CLKOUT4  (),
        .CLKOUT5  (),
        .CLKFBOUT (clkfb),   // 1-bit output: Feedback clock
        .LOCKED   (),        // 1-bit output: LOCK
        .CLKIN1   (clk_100), // 1-bit input: Input clock
        .PWRDWN   (1'b0),    // 1-bit input: Power-down
        .RST      (1'b0),    // 1-bit input: Reset
        .CLKFBIN  (clkfb)    // 1-bit input: Feedback clock
    );

endmodule
