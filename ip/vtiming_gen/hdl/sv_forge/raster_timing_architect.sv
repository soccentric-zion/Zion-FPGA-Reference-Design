////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module vtiming_gen #(
    parameter int    C_VIDEO_RESOLUTION = 1,
    parameter string C_FAMILY           = "zynq"
) (
    input  logic       resetn,
    input  logic       clk,
    input  logic       enable,
    // VTIMING bus signals
    output logic       vsync_out,
    output logic       hsync_out,
    output logic       vblank_out,
    output logic       hblank_out,
    output logic       active_video_out,
    output logic [7:0] debug
);

    // Timing Configuration
    logic        hvsync_polarity;

    logic [10:0] tc_hsblnk;
    logic [10:0] tc_hssync;
    logic [10:0] tc_hesync;
    logic [10:0] tc_heblnk;

    logic [10:0] tc_vsblnk;
    logic [10:0] tc_vssync;
    logic [10:0] tc_vesync;
    logic [10:0] tc_veblnk;

    // Timing Generator
    logic        restart;

    logic        timing_vsync;
    logic        timing_vblank;
    logic        timing_hsync;
    logic        timing_hblank;

    logic        active_video;

    // Timing Configuration
    generate
        if (C_VIDEO_RESOLUTION == 0) begin : VGA_VTIMING_GEN
            // VGA
            //   pixel rate = 25 MHz
            //   resolution = 640x480@60HZ
            assign hvsync_polarity = 1'b1;
            //                                            HPIXELS HFNPRCH HSYNCPW HBKPRCH
            assign tc_hsblnk = 11'd639;
            assign tc_hssync = 11'd655;
            assign tc_hesync = 11'd751;
            assign tc_heblnk = 11'd799;
            //                                            VLINES  VFNPRCH VSYNCPW VBKPRCH
            assign tc_vsblnk = 11'd479;
            assign tc_vssync = 11'd490;
            assign tc_vesync = 11'd492;
            assign tc_veblnk = 11'd523;
        end

        if (C_VIDEO_RESOLUTION == 1) begin : WVGA_VTIMING_GEN
            // WVGA
            //   pixel rate = 33.33 MHz
            //   resolution = 800x480@60HZ
            assign hvsync_polarity = 1'b0;
            //                                            HPIXELS HFNPRCH HSYNCPW HBKPRCH
            assign tc_hsblnk = 11'd799;
            assign tc_hssync = 11'd839;
            assign tc_hesync = 11'd967;
            assign tc_heblnk = 11'd1055;
            //                                            VLINES  VFNPRCH VSYNCPW VBKPRCH
            assign tc_vsblnk = 11'd479;
            assign tc_vssync = 11'd487;
            assign tc_vesync = 11'd489;
            assign tc_veblnk = 11'd524;
        end

        if (C_VIDEO_RESOLUTION == 2) begin : SVGA_VTIMING_GEN
            // SVGA
            //   pixel rate = 40 MHz
            //   resolution = 800x600@60HZ
            assign hvsync_polarity = 1'b0;
            //                                            HPIXELS HFNPRCH HSYNCPW HBKPRCH
            assign tc_hsblnk = 11'd799;
            assign tc_hssync = 11'd839;
            assign tc_hesync = 11'd967;
            assign tc_heblnk = 11'd1055;
            //                                            VLINES  VFNPRCH VSYNCPW VBKPRCH
            assign tc_vsblnk = 11'd599;
            assign tc_vssync = 11'd600;
            assign tc_vesync = 11'd604;
            assign tc_veblnk = 11'd627;
        end

        if (C_VIDEO_RESOLUTION == 3) begin : XGA_VTIMING_GEN
            // XGA
            //   pixel rate = 65 MHz
            //   resolution = 1024x768@60HZ
            assign hvsync_polarity = 1'b1;
            //                                            HPIXELS HFNPRCH HSYNCPW HBKPRCH
            assign tc_hsblnk = 11'd1023;
            assign tc_hssync = 11'd1047;
            assign tc_hesync = 11'd1183;
            assign tc_heblnk = 11'd1343;
            //                                            VLINES  VFNPRCH VSYNCPW VBKPRCH
            assign tc_vsblnk = 11'd767;
            assign tc_vssync = 11'd770;
            assign tc_vesync = 11'd776;
            assign tc_veblnk = 11'd805;
        end

        if (C_VIDEO_RESOLUTION == 4) begin : HD720P_VTIMING_GEN
            // 720P60
            //   pixel rate = 74.25 MHz
            //   resolution = 1280x720@60HZ
            assign hvsync_polarity = 1'b0;
            //                                            HPIXELS HFNPRCH HSYNCPW HBKPRCH
            assign tc_hsblnk = 11'd1279;
            assign tc_hssync = 11'd1351;
            assign tc_hesync = 11'd1431;
            assign tc_heblnk = 11'd1647;
            //                                            VLINES  VFNPRCH VSYNCPW VBKPRCH
            assign tc_vsblnk = 11'd719;
            assign tc_vssync = 11'd722;
            assign tc_vesync = 11'd727;
            assign tc_veblnk = 11'd749;
        end

        if (C_VIDEO_RESOLUTION == 5) begin : SXGA_VTIMING_GEN
            // SXGA
            //   pixel rate = 108 MHz
            //   resolution = 1280x1024@60HZ
            assign hvsync_polarity = 1'b0;
            //                                            HPIXELS HFNPRCH HSYNCPW HBKPRCH
            assign tc_hsblnk = 11'd1279;
            assign tc_hssync = 11'd1327;
            assign tc_hesync = 11'd1439;
            assign tc_heblnk = 11'd1687;
            //                                            VLINES  VFNPRCH VSYNCPW VBKPRCH
            assign tc_vsblnk = 11'd1023;
            assign tc_vssync = 11'd1024;
            assign tc_vesync = 11'd1027;
            assign tc_veblnk = 11'd1065;
        end

        if (C_VIDEO_RESOLUTION == 6) begin : WSVGA_VTIMING_GEN
            // WSVGA
            //   pixel rate = 50 MHz
            //   resolution = 1024x600@60HZ
            assign hvsync_polarity = 1'b0;
            //                                            HPIXELS HFNPRCH HSYNCPW HBKPRCH
            assign tc_hsblnk = 11'd1023;
            assign tc_hssync = 11'd1071;
            assign tc_hesync = 11'd1103;
            assign tc_heblnk = 11'd1343;
            //                                            VLINES  VFNPRCH VSYNCPW VBKPRCH
            assign tc_vsblnk = 11'd599;
            assign tc_vssync = 11'd602;
            assign tc_vesync = 11'd612;
            assign tc_veblnk = 11'd624;
        end

        if (C_VIDEO_RESOLUTION == 7) begin : WXGA_VTIMING_GEN
            // SXGA
            //   pixel rate = 71.1 MHz
            //   resolution = 1280x800@60HZ
            assign hvsync_polarity = 1'b0;
            //                                            HPIXELS HFNPRCH HSYNCPW HBKPRCH
            assign tc_hsblnk = 11'd1279;
            assign tc_hssync = 11'd1339;
            assign tc_hesync = 11'd1389;
            assign tc_heblnk = 11'd1439;
            //                                            VLINES  VFNPRCH VSYNCPW VBKPRCH
            assign tc_vsblnk = 11'd799;
            assign tc_vssync = 11'd805;
            assign tc_vesync = 11'd808;
            assign tc_veblnk = 11'd822;
        end
    endgenerate

    // Timing Generator
    assign restart = (~resetn) | (~enable);

    timing timing_l (
        .clk       (clk),
        .restart   (restart),

        .tc_hsblnk (tc_hsblnk),
        .tc_hssync (tc_hssync),
        .tc_hesync (tc_hesync),
        .tc_heblnk (tc_heblnk),

        .hcount    (),
        .hsync     (timing_hsync),
        .hblnk     (timing_hblank),

        .tc_vsblnk (tc_vsblnk),
        .tc_vssync (tc_vssync),
        .tc_vesync (tc_vesync),
        .tc_veblnk (tc_veblnk),

        .vcount    (),
        .vsync     (timing_vsync),
        .vblnk     (timing_vblank)
    );

    assign active_video = (~timing_hblank) & (~timing_vblank);

    always_ff @(posedge clk) begin
        hsync_out        <= timing_hsync ^ hvsync_polarity;
        vsync_out        <= timing_vsync ^ hvsync_polarity;
        hblank_out       <= timing_hblank;
        vblank_out       <= timing_vblank;
        active_video_out <= active_video;
    end

    always_ff @(posedge clk) begin
        debug[7] <= timing_vsync;
        debug[6] <= timing_vblank;
        debug[5] <= timing_hsync;
        debug[4] <= timing_hblank;
        debug[3] <= hvsync_polarity;
        debug[2] <= timing_vsync ^ hvsync_polarity;
        debug[1] <= timing_hsync ^ hvsync_polarity;
        debug[0] <= active_video;
    end

endmodule
