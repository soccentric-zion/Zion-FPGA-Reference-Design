////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module signal_duplicator #(
    parameter integer BUS_WIDTH = 1
) (
    input  logic [BUS_WIDTH-1:0] INPUT,
    output logic [BUS_WIDTH-1:0] OUTPUT1,
    output logic [BUS_WIDTH-1:0] OUTPUT2
);

    logic clk;

    assign OUTPUT1[BUS_WIDTH-1:0] = INPUT[BUS_WIDTH-1:0];
    assign OUTPUT2[BUS_WIDTH-1:0] = INPUT[BUS_WIDTH-1:0];

endmodule
