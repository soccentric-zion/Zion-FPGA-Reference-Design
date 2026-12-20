////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of
// ip/SysGen_pdm_filt_v1_0/hdl/sv_forge/pdm_filter_core.sv

import conv_pkg::*;

//////////////////////////////////////////////////////////////////////
// Generated from Simulink block dspsdadc_sg_LL03/PDM_Filt/unipolar_to_bipolar
//////////////////////////////////////////////////////////////////////
module pdm_filt_unipolar_to_bipolar (
    input  logic [0:0] in1,
    input  logic       clk_64,
    input  logic       ce_64,
    output logic [1:0] out1
);

    logic       clk_net;
    logic       ce_net;
    logic [1:0] concat_y_net;
    logic [0:0] inverter_op_net;
    logic [0:0] constant_op_net;
    logic [1:0] convert_dout_net;
    logic [0:0] pdm_in_net;

    assign out1 = convert_dout_net;
    assign pdm_in_net = in1;
    assign clk_net = clk_64;
    assign ce_net = ce_64;

    sysgen_concat_f28f7ae7b2 concat (
        .clk (1'b0),
        .ce  (1'b0),
        .clr (1'b0),
        .in0 (inverter_op_net),
        .in1 (constant_op_net),
        .y   (concat_y_net)
    );

    sysgen_constant_8e7d267405 constant_x0 (
        .clk (1'b0),
        .ce  (1'b0),
        .clr (1'b0),
        .op  (constant_op_net)
    );

    pdm_filt_xlconvert #(
        .bool_conversion (0),
        .din_arith       (1),
        .din_bin_pt      (0),
        .din_width       (2),
        .dout_arith      (2),
        .dout_bin_pt     (0),
        .dout_width      (2),
        .latency         (1),
        .overflow        (xlWrap),
        .quantization    (xlTruncate)
    ) convert (
        .clr  (1'b0),
        .en   (1'b1),
        .din  (concat_y_net),
        .clk  (clk_net),
        .ce   (ce_net),
        .dout (convert_dout_net)
    );

    sysgen_inverter_6d666fb85e inverter (
        .clr (1'b0),
        .ip  (pdm_in_net),
        .clk (clk_net),
        .ce  (ce_net),
        .op  (inverter_op_net)
    );

endmodule

//////////////////////////////////////////////////////////////////////
// Generated from Simulink block dspsdadc_sg_LL03/PDM_Filt_struct
//////////////////////////////////////////////////////////////////////
module pdm_filt_struct (
    input  logic [0:0]  pdm_in,
    input  logic        clk_1,
    input  logic        ce_1,
    input  logic        clk_64,
    input  logic        ce_64,
    input  logic        clk_4096,
    input  logic        ce_4096,
    output logic [0:0]  audio_ce,
    output logic [15:0] audio_out
);

    logic        fir_7_2_s_axis_data_tready_net;
    logic        fir_7_2_m_axis_data_tvalid_net;
    logic [20:0] fir_7_2_m_axis_data_tdata_real_net;
    logic        fir_7_2_1_s_axis_data_tready_net;
    logic        fir_7_2_1_m_axis_data_tvalid_net;
    logic [15:0] fir_7_2_1_m_axis_data_tdata_real_net;
    logic [13:0] requantize_dout_net;
    logic [0:0]  clock_enable_probe_q_net;
    logic [15:0] requantize1_dout_net;
    logic [0:0]  pdm_in_net;
    logic        clk_net;
    logic        ce_net;
    logic        clk_net_x1;
    logic        ce_net_x1;
    logic        clk_net_x0;
    logic        ce_net_x0;
    logic [1:0]  convert_dout_net;

    assign audio_ce = clock_enable_probe_q_net;
    assign audio_out = requantize1_dout_net;
    assign pdm_in_net = pdm_in;
    assign clk_net = clk_1;
    assign ce_net = ce_1;
    assign clk_net_x1 = clk_64;
    assign ce_net_x1 = ce_64;
    assign clk_net_x0 = clk_4096;
    assign ce_net_x0 = ce_4096;

    pdm_filt_unipolar_to_bipolar unipolar_to_bipolar (
        .in1    (pdm_in_net),
        .clk_64 (clk_net_x1),
        .ce_64  (ce_net_x1),
        .out1   (convert_dout_net)
    );

    pdm_filt_xlceprobe #(
        .d_width (16),
        .q_width (1)
    ) clock_enable_probe (
        .d   (requantize1_dout_net),
        .clk (clk_net_x0),
        .ce  (ce_net_x0),
        .q   (clock_enable_probe_q_net)
    );

    xlfir_compiler_8e0b665c0fbdaa5012b8b3a78d0f3ea2 fir_7_2 (
        .s_axis_data_tdata_real  (convert_dout_net),
        .src_clk                 (clk_net_x1),
        .src_ce                  (ce_net_x1),
        .clk                     (clk_net),
        .ce                      (ce_net),
        .clk_64                  (clk_net_x1),
        .ce_64                   (ce_net_x1),
        .clk_4096                (clk_net_x0),
        .ce_4096                 (ce_net_x0),
        .clk_logic_64            (clk_net_x1),
        .ce_logic_64             (ce_net_x1),
        .s_axis_data_tready      (fir_7_2_s_axis_data_tready_net),
        .m_axis_data_tvalid      (fir_7_2_m_axis_data_tvalid_net),
        .m_axis_data_tdata_real  (fir_7_2_m_axis_data_tdata_real_net)
    );

    xlfir_compiler_010a411783fc1134e3d7952b43113c76 fir_7_2_1 (
        .s_axis_data_tdata_real  (requantize_dout_net),
        .src_clk                 (clk_net_x0),
        .src_ce                  (ce_net_x0),
        .clk                     (clk_net),
        .ce                      (ce_net),
        .clk_4096                (clk_net_x0),
        .ce_4096                 (ce_net_x0),
        .clk_logic_4096          (clk_net_x0),
        .ce_logic_4096           (ce_net_x0),
        .s_axis_data_tready      (fir_7_2_1_s_axis_data_tready_net),
        .m_axis_data_tvalid      (fir_7_2_1_m_axis_data_tvalid_net),
        .m_axis_data_tdata_real  (fir_7_2_1_m_axis_data_tdata_real_net)
    );

    pdm_filt_xlrequantize #(
        .din_arith  (2),
        .din_bin_pt (11),
        .din_width  (21),
        .dout_arith (2),
        .dout_bin_pt (11),
        .dout_width (14),
        .latency    (3)
    ) requantize (
        .en   (1'b1),
        .clr  (1'b0),
        .din  (fir_7_2_m_axis_data_tdata_real_net),
        .clk  (clk_net_x0),
        .ce   (ce_net_x0),
        .dout (requantize_dout_net)
    );

    pdm_filt_xlrequantize #(
        .din_arith  (2),
        .din_bin_pt (11),
        .din_width  (16),
        .dout_arith (2),
        .dout_bin_pt (13),
        .dout_width (16),
        .latency    (3)
    ) requantize1 (
        .en   (1'b1),
        .clr  (1'b0),
        .din  (fir_7_2_1_m_axis_data_tdata_real_net),
        .clk  (clk_net_x0),
        .ce   (ce_net_x0),
        .dout (requantize1_dout_net)
    );

endmodule

//////////////////////////////////////////////////////////////////////
// Generated from Simulink block
//////////////////////////////////////////////////////////////////////
module pdm_filt_default_clock_driver (
    input  logic pdm_filt_sysclk,
    input  logic pdm_filt_sysce,
    input  logic pdm_filt_sysclr,
    output logic pdm_filt_clk1,
    output logic pdm_filt_ce1,
    output logic pdm_filt_clk64,
    output logic pdm_filt_ce64,
    output logic pdm_filt_clk4096,
    output logic pdm_filt_ce4096
);

    xlclockdriver #(
        .period       (1),
        .log_2_period (1)
    ) clockdriver_x1 (
        .sysclk (pdm_filt_sysclk),
        .sysce  (pdm_filt_sysce),
        .sysclr (pdm_filt_sysclr),
        .clk    (pdm_filt_clk1),
        .ce     (pdm_filt_ce1)
    );

    xlclockdriver #(
        .period       (64),
        .log_2_period (7)
    ) clockdriver_x0 (
        .sysclk (pdm_filt_sysclk),
        .sysce  (pdm_filt_sysce),
        .sysclr (pdm_filt_sysclr),
        .clk    (pdm_filt_clk64),
        .ce     (pdm_filt_ce64)
    );

    xlclockdriver #(
        .period       (4096),
        .log_2_period (13)
    ) clockdriver (
        .sysclk (pdm_filt_sysclk),
        .sysce  (pdm_filt_sysce),
        .sysclr (pdm_filt_sysclr),
        .clk    (pdm_filt_clk4096),
        .ce     (pdm_filt_ce4096)
    );

endmodule

//////////////////////////////////////////////////////////////////////
// Generated from Simulink block
//////////////////////////////////////////////////////////////////////
(* core_generation_info = "pdm_filt,sysgen_core_2017_1,{,compilation=IP Catalog,block_icon_display=Default,family=zynq,part=xc7z007s,speed=-1,package=clg225,synthesis_language=verilog,hdl_library=xil_defaultlib,synthesis_strategy=Vivado Synthesis Defaults,implementation_strategy=Vivado Implementation Defaults,testbench=0,interface_doc=0,ce_clr=0,clock_period=6.25,system_simulink_period=6.25e-09,waveform_viewer=0,axilite_interface=0,ip_catalog_plugin=0,hwcosim_burst_mode=0,simulation_time=0.523599,ceprobe=1,concat=1,constant=1,convert=1,fir_compiler_v7_2=2,inv=1,requantizer=2,}" *)
module pdm_filt (
    input  logic        pdm_in,
    input  logic        clk,
    output logic        audio_ce,
    output logic [15:0] audio_out
);

    logic clk_1_net;
    logic ce_1_net;
    logic clk_64_net;
    logic ce_64_net;
    logic clk_4096_net;
    logic ce_4096_net;

    pdm_filt_default_clock_driver pdm_filt_default_clock_driver (
        .pdm_filt_sysclk  (clk),
        .pdm_filt_sysce   (1'b1),
        .pdm_filt_sysclr  (1'b0),
        .pdm_filt_clk1    (clk_1_net),
        .pdm_filt_ce1     (ce_1_net),
        .pdm_filt_clk64   (clk_64_net),
        .pdm_filt_ce64    (ce_64_net),
        .pdm_filt_clk4096 (clk_4096_net),
        .pdm_filt_ce4096  (ce_4096_net)
    );

    pdm_filt_struct pdm_filt_struct (
        .pdm_in    (pdm_in),
        .clk_1     (clk_1_net),
        .ce_1      (ce_1_net),
        .clk_64    (clk_64_net),
        .ce_64     (ce_64_net),
        .clk_4096  (clk_4096_net),
        .ce_4096   (ce_4096_net),
        .audio_ce  (audio_ce),
        .audio_out (audio_out)
    );

endmodule
