////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity srlc33e
// (ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/shift_register_33.sv)

module srlc33e #(
    parameter integer width   = 16,
    parameter integer latency = 8
) (
    input  logic             clk,
    input  logic             ce,
    input  logic [width-1:0] d,
    output logic [width-1:0] q
);

    localparam logic [4:0] a = 5'(latency - 2);

    wire [width-1:0] d_delayed;
    wire [width-1:0] srlc32_out;
    wire [width-1:0] q_int;

    assign #200ps d_delayed = d;

    generate
        for (genvar i = 0; i < width; i = i + 1) begin : reg_array
            if (latency > 1) begin : srlc32_used
                SRLC32E u1 (
                    .D   (d_delayed[i]),
                    .CE  (ce),
                    .CLK (clk),
                    .A   (a),
                    .Q   (srlc32_out[i])
                );
            end
            if (latency <= 1) begin : srlc32_not_used
                assign srlc32_out[i] = d_delayed[i];
            end
            if (latency != 0) begin : fde_used
                FDE u2 (
                    .C  (clk),
                    .D  (srlc32_out[i]),
                    .Q  (q_int[i]),
                    .CE (ce)
                );
            end
            if (latency == 0) begin : fde_not_used
                assign q_int[i] = srlc32_out[i];
            end
        end
    endgenerate

    assign q = q_int;

endmodule
