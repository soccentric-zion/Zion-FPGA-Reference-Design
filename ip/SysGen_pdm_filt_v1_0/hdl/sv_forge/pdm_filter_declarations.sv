////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of
// ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/pdm_filter_declarations.sv

import conv_pkg::*;

//////////////////////////////////////////////////////////////////////
// pdm_filt_xlceprobe
//////////////////////////////////////////////////////////////////////
module pdm_filt_xlceprobe #(
    parameter int d_width = 8,
    parameter int q_width = 1
) (
    input  logic [d_width-1:0] d,
    input  logic               ce,
    input  logic               clk,
    output logic [q_width-1:0] q
);

    logic [0:0] ce_vec;

    // buf_comp : buf port map(i => ce, o => ce_vec(0));
    buf buf_comp (ce_vec[0], ce);

    // use the clock enable signal to drive the output port
    assign q = ce_vec;

endmodule

//////////////////////////////////////////////////////////////////////
// sub_entity_pdm_filt_xlrequantize
//////////////////////////////////////////////////////////////////////
module sub_entity_pdm_filt_xlrequantize #(
    parameter int old_width    = 16,            // Width of input
    parameter int old_bin_pt   = 4,             // Binary point of input
    parameter int old_arith    = xlUnsigned,    // Type of arith of input
    parameter int new_width    = 8,             // Width of output
    parameter int new_bin_pt   = 2,             // Binary point of output
    parameter int new_arith    = xlUnsigned,    // Type of arith of output
    parameter int en_width     = 1,
    parameter int en_bin_pt    = 0,
    parameter int en_arith     = xlUnsigned,
    parameter int quantization = xlTruncate,    // xlRound or xlTruncate
    parameter int overflow     = xlWrap,        // xlSaturate or xlWrap
    parameter int latency      = 3
) (
    input  logic [old_width-1:0] din,
    input  logic [en_width-1:0]  en,
    input  logic                 ce,
    input  logic                 clr,
    input  logic                 clk,
    output logic [new_width-1:0] result
);

    localparam int fp_width = old_width + 2;
    localparam int fp_bin_pt = old_bin_pt;
    localparam int fp_arith = old_arith;
    localparam int q_width = (old_width + 2) + (new_bin_pt - old_bin_pt);
    localparam int q_bin_pt = new_bin_pt;
    localparam int q_arith = old_arith;

    logic [fp_width-1:0]  full_precision_result_in, full_precision_result_out;
    logic [q_width-1:0]   quantized_result_in, quantized_result_out;
    logic [new_width-1:0] result_in = {new_width{1'b0}};
    logic                 internal_ce;

    assign internal_ce = ce && en[0];

    // fp_result : process (din)
    assign full_precision_result_in = cast_w(din, old_width, old_bin_pt,
                                             fp_width, fp_bin_pt, fp_arith);

    generate
        if (latency > 2) begin : latency_fpr
            synth_reg #(
                .width   (fp_width),
                .latency (1)
            ) reg_fpr (
                .i   (full_precision_result_in),
                .ce  (internal_ce),
                .clr (clr),
                .clk (clk),
                .o   (full_precision_result_out)
            );
        end

        if (latency < 3) begin : no_latency_fpr
            assign full_precision_result_out = full_precision_result_in;
        end

        if (quantization == xlRound) begin : xlround_generate
            // xlround_result : process (full_precision_result_out)
            assign quantized_result_in = round_towards_inf(full_precision_result_out,
                                                           fp_width, fp_bin_pt,
                                                           fp_arith, q_width, q_bin_pt,
                                                           q_arith);
        end

        if (latency > 1) begin : latency_qr
            synth_reg #(
                .width   (q_width),
                .latency (1)
            ) reg_qr (
                .i   (quantized_result_in),
                .ce  (internal_ce),
                .clr (clr),
                .clk (clk),
                .o   (quantized_result_out)
            );
        end

        if (latency < 2) begin : no_latency_qr
            assign quantized_result_out = quantized_result_in;
        end

        if (overflow == xlSaturate) begin : xlsaturate_generate
            // xlsaturate_result : process (quantized_result_out)
            assign result_in = saturation_arith(quantized_result_out, q_width, q_bin_pt,
                                                q_arith, new_width, new_bin_pt, new_arith);
        end

        if (latency > 3) begin : latency_gt_3
            synth_reg #(
                .width   (new_width),
                .latency (latency - 2)
            ) reg_out (
                .i   (result_in),
                .ce  (internal_ce),
                .clr (clr),
                .clk (clk),
                .o   (result)
            );
        end

        if ((latency < 4) && (latency > 0)) begin : latency_lt_4
            synth_reg #(
                .width   (new_width),
                .latency (1)
            ) reg_out (
                .i   (result_in),
                .ce  (internal_ce),
                .clr (clr),
                .clk (clk),
                .o   (result)
            );
        end

        if (latency == 0) begin : latency0
            assign result = result_in;
        end
    endgenerate

endmodule

//////////////////////////////////////////////////////////////////////
// pdm_filt_xlrequantize
//////////////////////////////////////////////////////////////////////
module pdm_filt_xlrequantize #(
    parameter int din_width     = 16,            // Width of input
    parameter int din_bin_pt    = 4,             // Binary point of input
    parameter int din_arith     = xlUnsigned,    // Type of arith of input
    parameter int dout_width    = 8,             // Width of output
    parameter int dout_bin_pt   = 2,             // Binary point of output
    parameter int dout_arith    = xlUnsigned,    // Type of arith of output
    parameter int en_width      = 1,
    parameter int en_bin_pt     = 0,
    parameter int en_arith      = xlUnsigned,
    parameter int bool_conversion = 0,           // if one, convert ufix_1_0 to bool
    parameter int latency       = 3,             // Output delay clk cycles
    parameter int quantization  = xlRound,       // xlRound or xlTruncate
    parameter int overflow      = xlSaturate     // xlSaturate or xlWrap
) (
    input  logic [din_width-1:0]  din,
    input  logic [en_width-1:0]   en,
    input  logic                  ce,
    input  logic                  clr,
    input  logic                  clk,
    output logic [dout_width-1:0] dout
);

    sub_entity_pdm_filt_xlrequantize #(
        .old_width    (din_width),
        .old_bin_pt   (din_bin_pt),
        .old_arith    (din_arith),
        .new_width    (dout_width),
        .new_bin_pt   (dout_bin_pt),
        .new_arith    (dout_arith),
        .en_width     (en_width),
        .en_bin_pt    (en_bin_pt),
        .en_arith     (en_arith),
        .quantization (quantization),
        .overflow     (overflow),
        .latency      (latency)
    ) convert (
        .din    (din),
        .en     (en),
        .ce     (ce),
        .clr    (clr),
        .clk    (clk),
        .result (dout)
    );

endmodule

//////////////////////////////////////////////////////////////////////
// sysgen_concat_f28f7ae7b2
//////////////////////////////////////////////////////////////////////
module sysgen_concat_f28f7ae7b2 (
    input  logic [0:0] in0,
    input  logic [0:0] in1,
    output logic [1:0] y,
    input  logic       clk,
    input  logic       ce,
    input  logic       clr
);

    logic       in0_1_23;
    logic       in1_1_27;
    logic [1:0] y_2_1_concat;

    assign in0_1_23 = (in0 == 1'b1);
    assign in1_1_27 = (in1 == 1'b1);
    assign y_2_1_concat = std_logic_vector_to_unsigned({boolean_to_vector(in0_1_23), boolean_to_vector(in1_1_27)});
    assign y = unsigned_to_std_logic_vector(y_2_1_concat);

endmodule

//////////////////////////////////////////////////////////////////////
// sysgen_constant_8e7d267405
//////////////////////////////////////////////////////////////////////
module sysgen_constant_8e7d267405 (
    output logic [0:0] op,
    input  logic       clk,
    input  logic       ce,
    input  logic       clr
);

    assign op = 1'b1;

endmodule

//////////////////////////////////////////////////////////////////////
// convert_func_call_pdm_filt_xlconvert
//////////////////////////////////////////////////////////////////////
module convert_func_call_pdm_filt_xlconvert #(
    parameter int din_width    = 16,            // Width of input
    parameter int din_bin_pt   = 4,             // Binary point of input
    parameter int din_arith    = xlUnsigned,    // Type of arith of input
    parameter int dout_width   = 8,             // Width of output
    parameter int dout_bin_pt  = 2,             // Binary point of output
    parameter int dout_arith   = xlUnsigned,    // Type of arith of output
    parameter int quantization = xlTruncate,    // xlRound or xlTruncate
    parameter int overflow     = xlWrap         // xlSaturate or xlWrap
) (
    input  logic [din_width-1:0]  din,
    output logic [dout_width-1:0] result
);

    // Convert to output type and do saturation arith.
    assign result = convert_type(din, din_width, din_bin_pt, din_arith,
                                 dout_width, dout_bin_pt, dout_arith,
                                 quantization, overflow);

endmodule

//////////////////////////////////////////////////////////////////////
// pdm_filt_xlconvert
//////////////////////////////////////////////////////////////////////
module pdm_filt_xlconvert #(
    parameter int din_width     = 16,            // Width of input
    parameter int din_bin_pt    = 4,             // Binary point of input
    parameter int din_arith     = xlUnsigned,    // Type of arith of input
    parameter int dout_width    = 8,             // Width of output
    parameter int dout_bin_pt   = 2,             // Binary point of output
    parameter int dout_arith    = xlUnsigned,    // Type of arith of output
    parameter int en_width      = 1,
    parameter int en_bin_pt     = 0,
    parameter int en_arith      = xlUnsigned,
    parameter int bool_conversion = 0,           // if one, convert ufix_1_0 to bool
    parameter int latency       = 0,             // Output delay clk cycles
    parameter int quantization  = xlTruncate,    // xlRound or xlTruncate
    parameter int overflow      = xlWrap         // xlSaturate or xlWrap
) (
    input  logic [din_width-1:0]  din,
    input  logic [en_width-1:0]   en,
    input  logic                  ce,
    input  logic                  clr,
    input  logic                  clk,
    output logic [dout_width-1:0] dout
);

    logic [dout_width-1:0] result;
    logic                  internal_ce;

    assign internal_ce = ce && en[0];

    generate
        if (bool_conversion == 1) begin : bool_conversion_generate
            assign result = din;
        end

        if (bool_conversion == 0) begin : std_conversion_generate
            // Workaround for XST bug
            convert_func_call_pdm_filt_xlconvert #(
                .din_width    (din_width),
                .din_bin_pt   (din_bin_pt),
                .din_arith    (din_arith),
                .dout_width   (dout_width),
                .dout_bin_pt  (dout_bin_pt),
                .dout_arith   (dout_arith),
                .quantization (quantization),
                .overflow     (overflow)
            ) convert (
                .din    (din),
                .result (result)
            );
        end

        if (latency > 0) begin : latency_test
            synth_reg #(
                .width   (dout_width),
                .latency (latency)
            ) u_reg (
                .i   (result),
                .ce  (internal_ce),
                .clr (clr),
                .clk (clk),
                .o   (dout)
            );
        end

        if (latency == 0) begin : latency0
            assign dout = result;
        end
    endgenerate

endmodule

//////////////////////////////////////////////////////////////////////
// sysgen_inverter_6d666fb85e
//////////////////////////////////////////////////////////////////////
module sysgen_inverter_6d666fb85e (
    input  logic [0:0] ip,
    output logic [0:0] op,
    input  logic       clk,
    input  logic       ce,
    input  logic       clr
);

    logic ip_1_26;
    logic op_mem_22_20 [0:0] = '{default: 1'b0};
    logic op_mem_22_20_front_din;
    logic op_mem_22_20_back;
    logic op_mem_22_20_push_front_pop_back_en;
    logic internal_ip_12_1_bitnot;

    assign ip_1_26 = (ip == 1'b1);
    assign op_mem_22_20_back = op_mem_22_20[0];

    // proc_op_mem_22_20: process (clk)
    always_ff @(posedge clk) begin
        if ((ce == 1'b1) && (op_mem_22_20_push_front_pop_back_en == 1'b1)) begin
            op_mem_22_20[0] <= op_mem_22_20_front_din;
        end
    end

    assign internal_ip_12_1_bitnot = ((~boolean_to_vector(ip_1_26)) == 1'b1);
    assign op_mem_22_20_front_din = internal_ip_12_1_bitnot;
    assign op_mem_22_20_push_front_pop_back_en = 1'b1;
    assign op = boolean_to_vector(op_mem_22_20_back);

endmodule

//////////////////////////////////////////////////////////////////////
// xlfir_compiler_8e0b665c0fbdaa5012b8b3a78d0f3ea2
//////////////////////////////////////////////////////////////////////
module xlfir_compiler_8e0b665c0fbdaa5012b8b3a78d0f3ea2 (
    input  logic        ce,
    input  logic        ce_4096,
    input  logic        ce_64,
    input  logic        ce_logic_64,
    input  logic        clk,
    input  logic        clk_4096,
    input  logic        clk_64,
    input  logic        clk_logic_64,
    output logic [20:0] m_axis_data_tdata_real,
    output logic        m_axis_data_tvalid,
    input  logic [1:0]  s_axis_data_tdata_real,
    output logic        s_axis_data_tready,
    input  logic        src_ce,
    input  logic        src_clk
);

    logic [23:0] m_axis_data_tdata_net;
    logic [20:0] m_axis_data_tdata_real_ps_net;
    logic        m_axis_data_tvalid_ps_net;
    logic        m_axis_data_tvalid_ps_net_captured;
    logic        m_axis_data_tvalid_ps_net_or_captured_net;
    logic [7:0]  s_axis_data_tdata_net;

    assign m_axis_data_tdata_real_ps_net = m_axis_data_tdata_net[20:0];
    assign s_axis_data_tdata_net[1:0] = s_axis_data_tdata_real;
    assign s_axis_data_tdata_net[7:2] = 6'b0;

    synth_reg_w_init #(
        .width      (21),
        .init_index (0),
        .init_value ("0"),
        .latency    (1)
    ) m_axis_data_tdata_real_ps_net_synchronizer (
        .i   (m_axis_data_tdata_real_ps_net),
        .ce  (ce_4096),
        .clr (1'b0),
        .clk (clk_4096),
        .o   (m_axis_data_tdata_real)
    );

    assign m_axis_data_tvalid_ps_net_or_captured_net = m_axis_data_tvalid_ps_net || m_axis_data_tvalid_ps_net_captured;

    synth_reg_w_init #(
        .width      (1),
        .init_index (0),
        .init_value ("0"),
        .latency    (1)
    ) m_axis_data_tvalid_ps_net_synchronizer_1 (
        .i   (m_axis_data_tvalid_ps_net_or_captured_net),
        .ce  (ce_4096),
        .clr (1'b0),
        .clk (clk_4096),
        .o   (m_axis_data_tvalid)
    );

    synth_reg_w_init #(
        .width      (1),
        .init_index (0),
        .init_value ("0"),
        .latency    (1)
    ) m_axis_data_tvalid_ps_net_synchronizer_2 (
        .i   (1'b1),
        .ce  (m_axis_data_tvalid_ps_net),
        .clr (1'b0),
        .clk (clk_4096),
        .o   (m_axis_data_tvalid_ps_net_captured)
    );

    pdm_filt_fir_compiler_v7_2_i0 pdm_filt_fir_compiler_v7_2_i0_instance (
        .aclk               (clk),
        .aclken             (ce),
        .m_axis_data_tdata  (m_axis_data_tdata_net),
        .m_axis_data_tvalid (m_axis_data_tvalid_ps_net),
        .s_axis_data_tdata  (s_axis_data_tdata_net),
        .s_axis_data_tready (s_axis_data_tready),
        .s_axis_data_tvalid (ce_logic_64)
    );

endmodule

//////////////////////////////////////////////////////////////////////
// xlfir_compiler_010a411783fc1134e3d7952b43113c76
//////////////////////////////////////////////////////////////////////
module xlfir_compiler_010a411783fc1134e3d7952b43113c76 (
    input  logic        ce,
    input  logic        ce_4096,
    input  logic        ce_logic_4096,
    input  logic        clk,
    input  logic        clk_4096,
    input  logic        clk_logic_4096,
    output logic [15:0] m_axis_data_tdata_real,
    output logic        m_axis_data_tvalid,
    input  logic [13:0] s_axis_data_tdata_real,
    output logic        s_axis_data_tready,
    input  logic        src_ce,
    input  logic        src_clk
);

    logic [15:0] m_axis_data_tdata_net;
    logic [15:0] m_axis_data_tdata_real_ps_net;
    logic        m_axis_data_tvalid_ps_net;
    logic        m_axis_data_tvalid_ps_net_captured;
    logic        m_axis_data_tvalid_ps_net_or_captured_net;
    logic [15:0] s_axis_data_tdata_net;

    assign m_axis_data_tdata_real_ps_net = m_axis_data_tdata_net[15:0];
    assign s_axis_data_tdata_net[13:0] = s_axis_data_tdata_real;
    assign s_axis_data_tdata_net[15:14] = 2'b0;

    synth_reg_w_init #(
        .width      (16),
        .init_index (0),
        .init_value ("0"),
        .latency    (1)
    ) m_axis_data_tdata_real_ps_net_synchronizer (
        .i   (m_axis_data_tdata_real_ps_net),
        .ce  (ce_4096),
        .clr (1'b0),
        .clk (clk_4096),
        .o   (m_axis_data_tdata_real)
    );

    assign m_axis_data_tvalid_ps_net_or_captured_net = m_axis_data_tvalid_ps_net || m_axis_data_tvalid_ps_net_captured;

    synth_reg_w_init #(
        .width      (1),
        .init_index (0),
        .init_value ("0"),
        .latency    (1)
    ) m_axis_data_tvalid_ps_net_synchronizer_1 (
        .i   (m_axis_data_tvalid_ps_net_or_captured_net),
        .ce  (ce_4096),
        .clr (1'b0),
        .clk (clk_4096),
        .o   (m_axis_data_tvalid)
    );

    synth_reg_w_init #(
        .width      (1),
        .init_index (0),
        .init_value ("0"),
        .latency    (1)
    ) m_axis_data_tvalid_ps_net_synchronizer_2 (
        .i   (1'b1),
        .ce  (m_axis_data_tvalid_ps_net),
        .clr (1'b0),
        .clk (clk_4096),
        .o   (m_axis_data_tvalid_ps_net_captured)
    );

    pdm_filt_fir_compiler_v7_2_i1 pdm_filt_fir_compiler_v7_2_i1_instance (
        .aclk               (clk),
        .aclken             (ce),
        .m_axis_data_tdata  (m_axis_data_tdata_net),
        .m_axis_data_tvalid (m_axis_data_tvalid_ps_net),
        .s_axis_data_tdata  (s_axis_data_tdata_net),
        .s_axis_data_tready (s_axis_data_tready),
        .s_axis_data_tvalid (ce_logic_4096)
    );

endmodule
