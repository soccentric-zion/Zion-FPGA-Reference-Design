////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity synth_reg_w_init
// (ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/synthesizable_register_init.sv)

module synth_reg_w_init #(
    parameter integer width      = 8,
    parameter integer init_index = 0,
    parameter bit [width-1:0] init_value = 4'b0000,
    parameter integer latency    = 1
) (
    input  logic [width-1:0] i,
    input  logic             ce,
    input  logic             clr,
    input  logic             clk,
    output logic [width-1:0] o
);

    wire [(latency + 1) * width - 1:0] dly_i;
    wire dly_clr;

    generate
        if (latency == 0) begin : latency_eq_0
            assign o = i;
        end

        if (latency >= 1) begin : latency_gt_0
            assign #200ps dly_i[(latency + 1) * width - 1 -: width] = i;
            assign #200ps dly_clr = clr;

            for (genvar index = 1; index <= latency; index = index + 1) begin : fd_array
                single_reg_w_init #(
                    .width      (width),
                    .init_index (init_index),
                    .init_value (init_value)
                ) reg_comp (
                    .clk (clk),
                    .i   (dly_i[(index + 1) * width - 1 -: width]),
                    .o   (dly_i[index * width - 1 -: width]),
                    .ce  (ce),
                    .clr (dly_clr)
                );
            end

            assign o = dly_i[width-1:0];
        end
    endgenerate

endmodule
