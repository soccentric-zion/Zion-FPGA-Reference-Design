////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module convert_444_422 (
    input  logic       clk,
    // pixels and control signals in
    input  logic [7:0] r_in,
    input  logic [7:0] g_in,
    input  logic [7:0] b_in,
    input  logic       hsync_in,
    input  logic       vsync_in,
    input  logic       hblank_in,
    input  logic       vblank_in,
    input  logic       de_in,

    // two channels of output RGB + control signals
    output logic [8:0] r1_out,
    output logic [8:0] g1_out,
    output logic [8:0] b1_out,

    output logic [8:0] r2_out,
    output logic [8:0] g2_out,
    output logic [8:0] b2_out,
    output logic       pair_start_out,
    output logic       hsync_out,
    output logic       vsync_out,
    output logic       hblank_out,
    output logic       vblank_out,
    output logic       de_out
);

    logic [7:0] r_a;
    logic [7:0] g_a;
    logic [7:0] b_a;
    logic       h_a;
    logic       v_a;
    logic       h_b;
    logic       v_b;
    logic       d_a;
    logic       d_a_last;

    // flag is used to work out which pairs of pixels to sum.
    logic flag;

    always_ff @(posedge clk) begin
        // sync pairs to the de_in going high (if a scan line has odd pixel count)
        if ((d_a == 1'b1 && d_a_last == 1'b0) || flag == 1'b1) begin
            r2_out <= {1'b0, r_a} + {1'b0, r_in};
            g2_out <= {1'b0, g_a} + {1'b0, g_in};
            b2_out <= {1'b0, b_a} + {1'b0, b_in};
            flag   <= 1'b0;
            pair_start_out <= 1'b1;
        end else begin
            flag <= 1'b1;
            pair_start_out <= 1'b0;
        end

        r1_out    <= {r_a, 1'b0};
        b1_out    <= {b_a, 1'b0};
        g1_out    <= {g_a, 1'b0};
        hsync_out <= h_a;
        vsync_out <= v_a;
        hblank_out <= h_b;
        vblank_out <= v_b;
        de_out    <= d_a;
        d_a_last  <= d_a;

        r_a <= r_in;
        g_a <= g_in;
        b_a <= b_in;
        h_a <= hsync_in;
        v_a <= vsync_in;
        h_b <= hblank_in;
        v_b <= vblank_in;
        d_a <= de_in;
    end

endmodule
