////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module upcnt5 (
    input  logic       cnt_en,    // Count enable -- Load line enable
    input  logic       clr,       // Active high clear
    input  logic       clk,       // Clock
    inout  wire  [4:0] qout       // Counter output
);

    logic [4:0] q_int;

    always_ff @(posedge clk or posedge clr) begin
        // Clear output register
        if (clr == 1'b1) begin
            q_int <= 5'b0;
        // On rising edge of clock count
        end else begin
            if (cnt_en == 1'b1) begin
                q_int <= q_int + 5'd1;
            end
        end
    end

    assign qout = q_int;

endmodule
