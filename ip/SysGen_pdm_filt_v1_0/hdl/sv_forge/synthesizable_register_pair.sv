////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity synth_reg_reg
// (ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/synthesizable_register_pair.sv)

module synth_reg_reg #(
    parameter integer width   = 8,
    parameter integer latency = 1
) (
    input  logic [width-1:0] i,
    input  logic             ce,
    input  logic             clr,
    input  logic             clk,
    output logic [width-1:0] o
);

    logic [width-1:0] reg_bank [0:latency] = '{default: '0};
    logic [width-1:0] reg_bank_in [0:latency] = '{default: '0};

    generate
        if (latency == 0) begin : latency_eq_0
            assign o = i;
        end

        if (latency >= 1) begin : latency_gt_0
            assign o = reg_bank[latency];
            assign reg_bank[0] = i;

            always_ff @(posedge clk) begin : sync_proc
                for (int sync_idx = 1; sync_idx <= latency; sync_idx++) begin
                    if (clr == 1'b1) begin
                        reg_bank[sync_idx] <= '0;
                    end else if (ce == 1'b1) begin
                        reg_bank[sync_idx] <= reg_bank[sync_idx-1];
                    end
                end
            end
        end
    endgenerate

endmodule
