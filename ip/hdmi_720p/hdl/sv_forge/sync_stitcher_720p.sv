////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module hdmi_720p_embed_syncs (
    input  logic       clk,
    // Video Input
    input  logic       vsync_i,
    input  logic       hsync_i,
    input  logic       vblank_i,
    input  logic       hblank_i,
    input  logic       active_video_i,
    input  logic [7:0] y_data_i,
    input  logic [7:0] c_data_i,
    // Video Output
    output logic       vsync_o,
    output logic       hsync_o,
    output logic [7:0] y_data_o,
    output logic [7:0] c_data_o,
    output logic       active_video_o
);

    //
    // Input Delay
    //

    logic [5:1] vsync_d;
    logic [5:1] hsync_d;
    logic [5:1] vblank_d;
    logic [5:1] hblank_d;
    logic [5:1] active_video_d;

    logic [7:0] y_data_d1;
    logic [7:0] y_data_d2;
    logic [7:0] y_data_d3;
    logic [7:0] y_data_d4;
    logic [7:0] y_data_d5;
    logic [7:0] y_data_d6;

    logic [7:0] c_data_d1;
    logic [7:0] c_data_d2;
    logic [7:0] c_data_d3;
    logic [7:0] c_data_d4;
    logic [7:0] c_data_d5;
    logic [7:0] c_data_d6;

    logic       vsync_df;
    logic       hsync_df;
    logic       vblank_df;
    logic       hblank_df;
    logic       active_video_df;
    logic [7:0] y_data_df;
    logic [7:0] c_data_df;

    //
    // SAV/EAV Codes
    //

    logic [7:0] sav;
    logic [7:0] eav;

    //
    // Input Delay
    //

    always_ff @(posedge clk) begin
        // vsync delay line
        vsync_d <= {vsync_d[5:1], vsync_i};

        // hsync delay line
        hsync_d <= {hsync_d[5:1], hsync_i};

        // vblank delay line
        vblank_d <= {vblank_d[5:1], vblank_i};

        // hblank delay line
        hblank_d <= {hblank_d[5:1], hblank_i};

        // active_video delay line
        active_video_d <= {active_video_d[5:1], active_video_i};

        // video_data delay line
        if (y_data_i == 8'h00) begin
            y_data_d1 <= 8'h01;
        end else if (y_data_i == 8'hFF) begin
            y_data_d1 <= 8'hFE;
        end else begin
            y_data_d1 <= y_data_i;
        end

        case (hblank_d[5:1])
            5'b00011: y_data_d2 <= eav;
            5'b00001: y_data_d2 <= 8'h00;
            default:  y_data_d2 <= y_data_d1;
        endcase

        y_data_d3 <= y_data_d2;
        y_data_d4 <= y_data_d3;
        y_data_d5 <= y_data_d4;
        y_data_d6 <= y_data_d5;

        if (c_data_i == 8'h00) begin
            c_data_d1 <= 8'h01;
        end else if (c_data_i == 8'hFF) begin
            c_data_d1 <= 8'hFE;
        end else begin
            c_data_d1 <= c_data_i;
        end

        case (hblank_d[5:1])
            5'b00011: c_data_d2 <= 8'h00;
            5'b00001: c_data_d2 <= 8'hFF;
            default:  c_data_d2 <= c_data_d1;
        endcase

        c_data_d3 <= c_data_d2;
        c_data_d4 <= c_data_d3;
        c_data_d5 <= c_data_d4;
        c_data_d6 <= c_data_d5;

        //
        vsync_df        <= vsync_d[6];
        hsync_df        <= hsync_d[6];
        vblank_df       <= vblank_d[6];
        hblank_df       <= hblank_d[6];
        active_video_df <= active_video_d[6];

        case (hblank_d[6:2])
            5'b10000: y_data_df <= sav;
            5'b11000: y_data_df <= 8'h00;
            default:  y_data_df <= y_data_d6;
        endcase

        case (hblank_d[6:2])
            5'b10000: c_data_df <= 8'h00;
            5'b11000: c_data_df <= 8'hFF;
            default:  c_data_df <= c_data_d6;
        endcase
    end

    assign y_data_o       = y_data_df;
    assign c_data_o       = c_data_df;
    assign active_video_o = active_video_df;
    assign vsync_o        = vsync_df;
    assign hsync_o        = hsync_df;

    //
    // SAV/EAV Codes
    //

    assign sav = (vblank_d[2] == 1'b0) ? 8'h80 : 8'hAB;
    assign eav = (vblank_d[2] == 1'b0) ? 8'h9D : 8'hB6;

endmodule
