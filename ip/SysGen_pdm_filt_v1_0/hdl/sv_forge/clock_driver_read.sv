////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity xlclockdriver
// (ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/clock_driver_read.sv)

module xlclockdriver #(
    parameter integer period        = 2,
    parameter integer log_2_period  = 0,
    parameter integer pipeline_regs = 5,
    parameter integer use_bufg      = 0
) (
    input  logic sysclk,
    input  logic sysclr,
    input  logic sysce,
    output logic clk,
    output logic clr,
    output logic ce,
    output logic ce_logic
);

    function automatic integer size_of_uint(input integer inp, input bit power_of_2);
        logic [31:0] inp_vec;
        integer result;
        begin
            inp_vec = inp;
            result = 32;
            for (int i = 0; i <= 31; i++) begin
                if (inp_vec[i] == 1'b1) begin
                    result = i;
                end
            end
            if (power_of_2) begin
                return result;
            end else begin
                return result + 1;
            end
        end
    endfunction

    function automatic bit is_XorU(input logic [31:0] inp);
        bit result;
        begin
            result = 1'b0;
            for (int i = 0; i <= 31; i++) begin
                if (inp[i] === 1'bx) begin
                    result = 1'b1;
                end
            end
            return result;
        end
    endfunction

    function automatic bit is_power_of_2(input logic [31:0] inp);
        integer width;
        logic [31:0] vec;
        bit single_bit_set;
        bit more_than_one_bit_set;
        bit result;
        begin
            width = 32;
            vec = inp;
            single_bit_set = 1'b0;
            more_than_one_bit_set = 1'b0;

            if (is_XorU(vec)) begin
                return 1'b0;
            end

            if (width > 0) begin
                for (int i = 0; i <= width - 1; i++) begin
                    if (vec[i] == 1'b1) begin
                        if (single_bit_set) begin
                            more_than_one_bit_set = 1'b1;
                        end
                        single_bit_set = 1'b1;
                    end
                end
            end

            if (single_bit_set && !more_than_one_bit_set) begin
                result = 1'b1;
            end else begin
                result = 1'b0;
            end
            return result;
        end
    endfunction

    function automatic integer ce_reg_init_val(input integer index, input integer period_in);
        integer result;
        begin
            result = 0;
            if ((index % period_in) == 0) begin
                result = 1;
            end
            return result;
        end
    endfunction

    function automatic integer remaining_pipe_regs(input integer num_pipeline_regs,
                                                   input integer period_in);
        integer factor;
        integer result;
        begin
            factor = num_pipeline_regs / period_in;
            result = num_pipeline_regs - (period_in * factor) + 1;
            return result;
        end
    endfunction

    function automatic integer sg_min(input integer L, input integer R);
        begin
            if (L < R) begin
                return L;
            end else begin
                return R;
            end
        end
    endfunction

    function automatic integer max_int(input integer L, input integer R);
        begin
            if (L > R) begin
                return L;
            end else begin
                return R;
            end
        end
    endfunction

    localparam integer max_pipeline_regs = 8;
    localparam integer pipe_regs = 5;
    localparam integer num_pipeline_regs = sg_min(pipeline_regs, max_pipeline_regs);
    localparam integer rem_pipeline_regs =
        remaining_pipe_regs(num_pipeline_regs, period);

    localparam integer period_floor = max_int(2, period);
    localparam logic [31:0] period_floor_vec = 32'(period_floor);
    localparam bit power_of_2_counter = is_power_of_2(period_floor_vec);
    localparam integer cnt_width = size_of_uint(period_floor, power_of_2_counter);
    localparam logic [cnt_width-1:0] clk_for_ce_pulse_minus1 =
        cnt_width'(period_floor - 2);
    localparam logic [cnt_width-1:0] clk_for_ce_pulse_minus2 =
        cnt_width'(max_int(0, period - 3));
    localparam logic [cnt_width-1:0] clk_for_ce_pulse_minus_regs =
        cnt_width'(max_int(0, period - rem_pipeline_regs));

    logic [cnt_width-1:0] clk_num = '0;
    wire [num_pipeline_regs:0] ce_vec;
    wire [num_pipeline_regs:0] ce_vec_logic;
    wire [0:0] internal_ce;
    wire [0:0] internal_ce_logic;
    logic [0:0] cnt_clr;
    wire [0:0] cnt_clr_dly;

    assign clk = sysclk;
    assign clr = sysclr;

    always_ff @(posedge sysclk) begin : cntr_gen
        if (sysce == 1'b1) begin
            if ((cnt_clr_dly[0] == 1'b1) || (sysclr == 1'b1)) begin
                clk_num <= '0;
            end else begin
                clk_num <= clk_num + 1'b1;
            end
        end
    end

    always_comb begin : clr_gen
        if (power_of_2_counter) begin
            cnt_clr[0] = sysclr;
        end else begin
            if ((clk_num == clk_for_ce_pulse_minus1) || (sysclr == 1'b1)) begin
                cnt_clr[0] = 1'b1;
            end else begin
                cnt_clr[0] = 1'b0;
            end
        end
    end

    synth_reg_w_init #(
        .width      (1),
        .init_index (0),
        .init_value (4'b0000),
        .latency    (1)
    ) clr_reg (
        .i   (cnt_clr),
        .ce  (sysce),
        .clr (sysclr),
        .clk (sysclk),
        .o   (cnt_clr_dly)
    );

    generate
        if (period > 1) begin : pipelined_ce
            assign ce_vec[num_pipeline_regs] =
                (clk_num == clk_for_ce_pulse_minus_regs) ? 1'b1 : 1'b0;

            for (genvar index = 1; index <= num_pipeline_regs; index = index + 1) begin : ce_pipeline
                synth_reg_w_init #(
                    .width      (1),
                    .init_index (ce_reg_init_val(index, period)),
                    .init_value (4'b0000),
                    .latency    (1)
                ) ce_reg (
                    .i   (ce_vec[index]),
                    .ce  (sysce),
                    .clr (sysclr),
                    .clk (sysclk),
                    .o   (ce_vec[index-1])
                );
            end

            assign internal_ce = ce_vec[0:0];
        end

        if (period > 1) begin : pipelined_ce_logic
            assign ce_vec_logic[num_pipeline_regs] =
                (clk_num == clk_for_ce_pulse_minus_regs) ? 1'b1 : 1'b0;

            for (genvar index = 1; index <= num_pipeline_regs; index = index + 1) begin : ce_logic_pipeline
                synth_reg_w_init #(
                    .width      (1),
                    .init_index (ce_reg_init_val(index, period)),
                    .init_value (4'b0000),
                    .latency    (1)
                ) ce_logic_reg (
                    .i   (ce_vec_logic[index]),
                    .ce  (sysce),
                    .clr (sysclr),
                    .clk (sysclk),
                    .o   (ce_vec_logic[index-1])
                );
            end

            assign internal_ce_logic = ce_vec_logic[0:0];
        end

        if ((period > 1) && (use_bufg == 1)) begin : use_bufg_true
            BUFG ce_bufg_inst (
                .I (internal_ce[0]),
                .O (ce)
            );
            BUFG ce_bufg_inst_logic (
                .I (internal_ce_logic[0]),
                .O (ce_logic)
            );
        end

        if ((period > 1) && (use_bufg == 0)) begin : use_bufg_false
            assign ce = internal_ce[0] & sysce;
            assign ce_logic = internal_ce_logic[0] & sysce;
        end

        if (period == 1) begin : generate_system_clk
            assign ce = sysce;
            assign ce_logic = sysce;
        end
    endgenerate

endmodule
