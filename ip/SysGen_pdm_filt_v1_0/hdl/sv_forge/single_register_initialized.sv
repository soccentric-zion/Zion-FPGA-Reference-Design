////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity single_reg_w_init
// (ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/single_register_initialized.sv)

module single_reg_w_init #(
    parameter integer width      = 8,
    parameter integer init_index = 0,
    parameter bit [width-1:0] init_value = 4'b0000
) (
    input  logic [width-1:0] i,
    input  logic             ce,
    input  logic             clr,
    input  logic             clk,
    output logic [width-1:0] o
);

    function automatic logic [width-1:0] build_init_const(
        input integer init_index_i,
        input logic [width-1:0] init_value_i
    );
        logic [width-1:0] result;
        begin
            if (init_index_i == 0) begin
                result = '0;
            end else if (init_index_i == 1) begin
                result = '0;
                result[0] = 1'b1;
            end else begin
                result = init_value_i;
            end
            return result;
        end
    endfunction

    localparam logic [width-1:0] init_const =
        build_init_const(init_index, init_value);

    wire [width-1:0] o_int;

    generate
        for (genvar index = 0; index < width; index = index + 1) begin : fd_prim_array
            if (init_const[index] == 1'b0) begin : bit_is_0
                FDRE fdre_comp (
                    .C  (clk),
                    .D  (i[index]),
                    .Q  (o_int[index]),
                    .CE (ce),
                    .R  (clr)
                );
            end
            if (init_const[index] == 1'b1) begin : bit_is_1
                FDSE fdse_comp (
                    .C  (clk),
                    .D  (i[index]),
                    .Q  (o_int[index]),
                    .CE (ce),
                    .S  (clr)
                );
            end
        end
    endgenerate

    assign o = o_int;

endmodule
