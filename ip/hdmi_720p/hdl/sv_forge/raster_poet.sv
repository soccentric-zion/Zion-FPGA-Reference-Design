////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module video_generator (
    input  logic       clk,
    output logic [7:0] r,
    output logic [7:0] g,
    output logic [7:0] b,
    output logic       de     = 1'b0,
    output logic       vsync  = 1'b0,
    output logic       hsync  = 1'b0,
    output logic       vblank = 1'b0,
    output logic       hblank = 1'b0
);

    logic [23:0] colour_pattern;
    logic [23:0] colour;

    logic [11:0] hcounter = 12'd0;
    logic [11:0] vcounter = 12'd0;

    localparam logic [11:0] ZERO = 12'd0;

    logic [11:0] hVisible;
    logic [11:0] hStartSync;
    logic [11:0] hEndSync;
    logic [11:0] hMax;
    logic        hSyncActive;

    logic [11:0] vVisible;
    logic [11:0] vStartSync;
    logic [11:0] vEndSync;
    logic [11:0] vMax;
    logic        vSyncActive;

    // Colours converted using The RGB -> YCbCr converter app found on Google Gadgets
                                                                          //  Y   Cb  Cr
    localparam logic [23:0] C_BLACK  = 24'h000000;  //  16 128 128
    localparam logic [23:0] C_RED    = 24'hFF0000;  //  81  90 240
    localparam logic [23:0] C_GREEN  = 24'h00FF00;  // 172  42  27
    localparam logic [23:0] C_BLUE   = 24'h0000FF;  //  32 240 118
    localparam logic [23:0] C_WHITE  = 24'hFFFFFF;  // 234 128 128
    localparam logic [23:0] C_YELLOW = 24'hFFFF00;  // 235  24 152
    localparam logic [23:0] C_CYAN   = 24'h00FFFF;  // 191 232   8
    localparam logic [23:0] C_PURPLE = 24'hFF00FF;  //  60 232 200

    // Set the video mode to 1280x720x60Hz (75MHz pixel clock needed)
    assign hSyncActive = 1'b1;
    assign hStartSync  = ZERO + 12'd72 - 12'd1;
    assign hEndSync    = ZERO + 12'd72 + 12'd80 - 12'd1;
    assign hVisible    = ZERO + 12'd72 + 12'd80 + 12'd216 - 12'd1;
    assign hMax        = ZERO + 12'd72 + 12'd80 + 12'd216 + 12'd1280 - 12'd1;

    assign vSyncActive = 1'b1;
    assign vStartSync  = ZERO + 12'd3 - 12'd1;
    assign vEndSync    = ZERO + 12'd3 + 12'd5 - 12'd1;
    assign vVisible    = ZERO + 12'd3 + 12'd5 + 12'd22 - 12'd1;
    assign vMax        = ZERO + 12'd3 + 12'd5 + 12'd22 + 12'd720 - 12'd1;

    always_comb begin
        // -------------------------
        // Cool Color Pattern
        // -------------------------
        colour_pattern[23:16] = hcounter[7:0];
        colour_pattern[15:8]  = vcounter[7:0];
        colour_pattern[7:0]   = hcounter[7:0] + vcounter[7:0];
    end

    assign colour = colour_pattern;

    always_ff @(posedge clk) begin
        if ((vcounter <= vVisible) || (hcounter < hVisible) || (hcounter == hMax)) begin
            r  <= 8'h00;
            g  <= 8'h00;
            b  <= 8'h00;
            de <= 1'b0;
        end else begin
            r  <= colour[23:16];
            g  <= colour[15:8];
            b  <= colour[7:0];
            de <= 1'b1;
        end

        // Generate the sync Pulses
        if ((vcounter == vStartSync) && (hcounter == hMax)) begin
            vsync <= vSyncActive;
        end else if ((vcounter == vEndSync) && (hcounter == hMax)) begin
            vsync <= ~vSyncActive;
        end

        if (hcounter == hStartSync) begin
            hsync <= hSyncActive;
        end else if (hcounter == hEndSync) begin
            hsync <= ~hSyncActive;
        end

        // Generate the Blanking Signals
        if ((vcounter == vMax) && (hcounter == hMax)) begin
            vblank <= 1'b1;
        end else if ((vcounter == vVisible) && (hcounter == hMax)) begin
            vblank <= 1'b0;
        end

        if (hcounter == hMax) begin
            hblank <= 1'b1;
        end else if (hcounter == hVisible) begin
            hblank <= 1'b0;
        end

        // Advance the position counters
        if (hcounter == hMax) begin
            // starting a new line
            hcounter <= 12'd0;
            if (vcounter == vMax) begin
                vcounter <= 12'd0;
            end else begin
                vcounter <= vcounter + 12'd1;
            end
        end else begin
            hcounter <= hcounter + 12'd1;
        end
    end

endmodule
