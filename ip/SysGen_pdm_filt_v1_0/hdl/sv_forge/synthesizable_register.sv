////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity synth_reg
// (ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/synthesizable_register.sv)

module synth_reg #(
    parameter integer width   = 8,
    parameter integer latency = 1
) (
    input  logic [width-1:0] i,
    input  logic             ce,
    input  logic             clr,
    input  logic             clk,
    output logic [width-1:0] o
);

    function automatic integer calc_num_srlc33es(input integer latency_in);
        integer remaining_latency;
        integer result;
        begin
            result = latency_in / 33;
            remaining_latency = latency_in - (result * 33);
            if (remaining_latency != 0) begin
                result = result + 1;
            end
            return result;
        end
    endfunction

    localparam integer complete_num_srlc33es = latency / 33;
    localparam integer num_srlc33es = calc_num_srlc33es(latency);
    localparam integer remaining_latency = latency - (complete_num_srlc33es * 33);

    wire [width-1:0] z [0:num_srlc33es];

    assign z[0] = i;

    generate
        if (complete_num_srlc33es > 0) begin : complete_ones
            for (genvar idx = 0; idx <= complete_num_srlc33es - 1; idx = idx + 1) begin : srlc33e_array
                srlc33e #(
                    .width   (width),
                    .latency (33)
                ) delay_comp (
                    .clk (clk),
                    .ce  (ce),
                    .d   (z[idx]),
                    .q   (z[idx+1])
                );
            end
        end

        if (remaining_latency > 0) begin : partial_one
            srlc33e #(
                .width   (width),
                .latency (remaining_latency)
            ) last_srlc33e (
                .clk (clk),
                .ce  (ce),
                .d   (z[num_srlc33es-1]),
                .q   (z[num_srlc33es])
            );
        end
    endgenerate

    assign o = z[num_srlc33es];

endmodule
