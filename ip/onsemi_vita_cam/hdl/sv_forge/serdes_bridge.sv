////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity iserdes_interface
// (ip/onsemi_vita_cam/hdl/sv_forge/serdes_bridge.sv)

module iserdes_interface #(
    parameter int SIMULATION = 0,
    parameter int NROF_CONN = 4, //16 bits
    parameter int NROF_CONTR_CONN = 4,
    parameter int NROF_CLOCKCOMP = 1,
    parameter int DATAWIDTH = 10, // can be 4, 6, 8 or 10 for DDR, can be 2, 3, 4, 5, 6, 7, or 8 for SDR.
    parameter int RETRY_MAX = 32767, //16 bits, global
    parameter int STABLE_COUNT = 16,
    parameter int TAP_COUNT_MAX = 64,
    parameter string DATA_RATE = "DDR", // DDR/SDR
    parameter bit DIFF_TERM = 1'b1,
    parameter bit USE_FIFO = 1'b0,
    parameter bit USE_BLOCKRAMFIFO = 1'b1,
    parameter bit INVERT_OUTPUT = 1'b0,
    parameter bit INVERSE_BITORDER = 1'b0,
    parameter int CLKSPEED = 50, // APPCLK speed in MHz.
    parameter string C_FAMILY = "virtex6",
    parameter int NROF_DELAYCTRLS = 1,
    parameter int IDELAYCLK_MULT = 4,
    parameter int IDELAYCLK_DIV = 1,
    parameter bit GENIDELAYCLK = 1'b0,
    parameter bit USE_OUTPLL = 1'b1,
    parameter bit USE_INPLL = 1'b1,
    parameter bit USE_HS_EXT_CLK_IN = 1'b0,
    parameter bit USE_LS_EXT_CLK_IN = 1'b0,
    parameter bit USE_DIFF_HS_CLK_IN = 1'b0,
    parameter bit USE_DIFF_LS_CLK_IN = 1'b0,
    parameter bit USE_HS_REGIONAL_CLK = 1'b0,
    parameter bit USE_LS_REGIONAL_CLK = 1'b0,
    parameter bit USE_HS_EXT_CLK_OUT = 1'b0,
    parameter bit USE_LS_EXT_CLK_OUT = 1'b0,
    parameter bit USE_DIFF_HS_CLK_OUT = 1'b0,
    parameter bit USE_DIFF_LS_CLK_OUT = 1'b0,
    parameter bit USE_DATAPATH = 1'b1
) (
    input  logic CLOCK,
    input  logic RESET,

    output logic CLK_RDY,
    output wire [(16*NROF_CLOCKCOMP)-1:0] CLK_STATUS,

    input  logic CLK200, // optional 200MHz refclk

    // to sensor (external)
    output wire [NROF_CLOCKCOMP-1:0] LS_OUT_CLK,
    output wire [NROF_CLOCKCOMP-1:0] LS_OUT_CLKb, // only used in differential mode

    output wire [NROF_CLOCKCOMP-1:0] HS_OUT_CLK,
    output wire [NROF_CLOCKCOMP-1:0] HS_OUT_CLKb,

    // from sensor (only used when USED_EXT_CLK = YES)
    input  logic [NROF_CLOCKCOMP-1:0] LS_IN_CLK,
    input  logic [NROF_CLOCKCOMP-1:0] LS_IN_CLKb,

    input  logic [NROF_CLOCKCOMP-1:0] HS_IN_CLK,
    input  logic [NROF_CLOCKCOMP-1:0] HS_IN_CLKb,

    //serdes data, directly connected to bondpads
    input  logic [NROF_CONN-1:0] SDATAP,
    input  logic [NROF_CONN-1:0] SDATAN,

    // status info
    output wire [NROF_CONN-1:0] EDGE_DETECT,
    output wire [NROF_CONN-1:0] TRAINING_DETECT,
    output wire [NROF_CONN-1:0] STABLE_DETECT,
    output wire [NROF_CONN-1:0] FIRST_EDGE_FOUND,
    output wire [NROF_CONN-1:0] SECOND_EDGE_FOUND,
    output wire [(16*NROF_CONN)-1:0] NROF_RETRIES,
    output wire [(10*NROF_CONN)-1:0] TAP_SETTING,
    output wire [(10*NROF_CONN)-1:0] WINDOW_WIDTH,
    output wire [NROF_CONN-1:0] WORD_ALIGN,
    output wire [NROF_CONTR_CONN-1:0] TIMEOUTONACK,

    // control
    input  logic ALIGN_START,
    output logic ALIGN_BUSY,
    output logic ALIGNED,

    input  logic FIFO_EN,

    input  logic AUTOALIGN,

    input  logic [DATAWIDTH-1:0] TRAINING,
    input  logic [9:0] MANUAL_TAP,

    input  logic EN_LS_CLK_OUT,
    input  logic EN_HS_CLK_OUT,

    // parallel data out
    input  logic FIFO_RDEN,
    output logic FIFO_EMPTY,
    output wire [(NROF_CONN*DATAWIDTH)-1:0] FIFO_DATAOUT
);

// constants

localparam int nrof_conn_per_controlblock = (NROF_CONN/NROF_CONTR_CONN);
localparam int nrof_clocks_per_controlblock = (NROF_CLOCKCOMP/NROF_CONTR_CONN);
localparam int nrof_controlblocks_per_clock = (NROF_CONTR_CONN/NROF_CLOCKCOMP);
localparam int nrof_conn_per_clock = (NROF_CONN/NROF_CLOCKCOMP);

// signals
// clock module signals
wire [NROF_CLOCKCOMP-1:0] CLK_c;
wire [NROF_CLOCKCOMP-1:0] CLKb_c;
wire [NROF_CLOCKCOMP-1:0] CLKDIV_c;

wire [NROF_CLOCKCOMP-1:0] CLK_RDY_i;

wire [NROF_CLOCKCOMP-1:0] FIFO_WREN_c;
wire [NROF_CLOCKCOMP-1:0] DELAY_WREN_c;

// data module signals
wire [NROF_CONTR_CONN-1:0] CLK_d;
wire [NROF_CONTR_CONN-1:0] CLKb_d;
wire [NROF_CONTR_CONN-1:0] CLKDIV_d;

wire [NROF_CONTR_CONN-1:0] FIFO_WREN_d;
wire [NROF_CONTR_CONN-1:0] DELAY_WREN_d;

wire [NROF_CONTR_CONN-1:0] ALIGN_BUSY_d;
wire [NROF_CONTR_CONN-1:0] ALIGNED_d;

wire [NROF_CONTR_CONN-1:0] FIFO_EMPTY_d;

wire [NROF_CONN-1:0] SAMPLEINFIRSTBIT;
wire [NROF_CONN-1:0] SAMPLEINLASTBIT;
wire [NROF_CONN-1:0] SAMPLEINOTHERBIT;

wire CLK_DIV_RESET;

// mapping, depends on used hardware

generate
    for (genvar i = 0; i < NROF_CLOCKCOMP; i++) begin : generate_data_clock_assignment
        assign FIFO_WREN_d[(i*nrof_controlblocks_per_clock+nrof_controlblocks_per_clock-1) : (i*nrof_controlblocks_per_clock)] = {nrof_controlblocks_per_clock{FIFO_WREN_c[i]}};
        assign DELAY_WREN_d[(i*nrof_controlblocks_per_clock+nrof_controlblocks_per_clock-1) : (i*nrof_controlblocks_per_clock)] = {nrof_controlblocks_per_clock{DELAY_WREN_c[i]}};
        assign CLK_d[(i*nrof_controlblocks_per_clock+nrof_controlblocks_per_clock-1) : (i*nrof_controlblocks_per_clock)] = {nrof_controlblocks_per_clock{CLK_c[i]}};
        assign CLKb_d[(i*nrof_controlblocks_per_clock+nrof_controlblocks_per_clock-1) : (i*nrof_controlblocks_per_clock)] = {nrof_controlblocks_per_clock{CLKb_c[i]}};
        assign CLKDIV_d[(i*nrof_controlblocks_per_clock+nrof_controlblocks_per_clock-1) : (i*nrof_controlblocks_per_clock)] = {nrof_controlblocks_per_clock{CLKDIV_c[i]}};
    end
endgenerate

always_comb begin : align_busy_comb
    logic TMP;
    TMP = 1'b0;
    for (int I = 0; I < NROF_CONTR_CONN; I++) begin
        TMP = TMP | ALIGN_BUSY_d[I];
    end
    ALIGN_BUSY = TMP;
end

always_comb begin : aligned_comb
    logic TMP;
    TMP = 1'b0;
    for (int I = 0; I < NROF_CONTR_CONN; I++) begin
        TMP = TMP & ALIGNED_d[I];
    end
    ALIGNED = TMP;
end

always_comb begin : fifo_empty_comb
    logic TMP;
    TMP = 1'b0;
    for (int I = 0; I < NROF_CONTR_CONN; I++) begin
        TMP = TMP | FIFO_EMPTY_d[I];
    end
    FIFO_EMPTY = TMP;
end

// end mapping

always_ff @(posedge CLOCK) begin : clk_rdy_proc
    logic tmp;
    tmp = 1'b1;
    for (int i = 0; i < NROF_CLOCKCOMP; i++) begin
        tmp = CLK_RDY_i[i] & tmp;
    end
    CLK_RDY <= tmp;
end

generate
    if (USE_DATAPATH == 1'b1) begin : generate_idelay
        // delay controllers
        iserdes_idelayctrl #(
            .NROF_DELAYCTRLS(NROF_DELAYCTRLS),
            .IDELAYCLK_MULT(IDELAYCLK_MULT),
            .IDELAYCLK_DIV(IDELAYCLK_DIV),
            .GENIDELAYCLK(GENIDELAYCLK)
        ) serdesidelayrefclk (
            .CLOCK(CLOCK),
            .RESET(RESET),
            .CLK200(CLK200),
            .idelay_ctrl_rdy()
        );
    end
endgenerate

generate
    for (genvar i = 0; i < NROF_CLOCKCOMP; i++) begin : serdesclockgen
        iserdes_compare #(
            .NROF_CONN(NROF_CONN)
        ) co (
            .CLOCK(CLOCK),
            .CLKDIV(CLKDIV_c[i]),

            .RESET(RESET),
            .FIFO_EN(FIFO_EN),

            .SAMPLEINFIRSTBIT(SAMPLEINFIRSTBIT[(i*nrof_conn_per_clock + nrof_conn_per_clock-1) : (i*nrof_conn_per_clock)]),
            .SAMPLEINLASTBIT(SAMPLEINLASTBIT[(i*nrof_conn_per_clock + nrof_conn_per_clock-1) : (i*nrof_conn_per_clock)]),
            .SAMPLEINOTHERBIT(SAMPLEINOTHERBIT[(i*nrof_conn_per_clock + nrof_conn_per_clock-1) : (i*nrof_conn_per_clock)]),

            .SKEW_ERROR(),

            .FIFO_WREN(FIFO_WREN_c[i]),
            .DELAY_WREN(DELAY_WREN_c[i])
        );

        iserdes_clocks #(
            .SIMULATION(SIMULATION),
            .DATAWIDTH(DATAWIDTH),
            .DATA_RATE(DATA_RATE),
            .CLKSPEED(CLKSPEED),
            .C_FAMILY(C_FAMILY),
            .DIFF_TERM(DIFF_TERM),
            .USE_OUTPLL(USE_OUTPLL),
            .USE_INPLL(USE_INPLL),
            .USE_HS_EXT_CLK_IN(USE_HS_EXT_CLK_IN),
            .USE_LS_EXT_CLK_IN(USE_LS_EXT_CLK_IN),
            .USE_DIFF_HS_CLK_IN(USE_DIFF_HS_CLK_IN),
            .USE_DIFF_LS_CLK_IN(USE_DIFF_LS_CLK_IN),
            .USE_HS_REGIONAL_CLK(USE_HS_REGIONAL_CLK),
            .USE_LS_REGIONAL_CLK(USE_LS_REGIONAL_CLK),
            .USE_HS_EXT_CLK_OUT(USE_HS_EXT_CLK_OUT),
            .USE_LS_EXT_CLK_OUT(USE_LS_EXT_CLK_OUT),

            .USE_DIFF_HS_CLK_OUT(USE_DIFF_HS_CLK_OUT),
            .USE_DIFF_LS_CLK_OUT(USE_DIFF_LS_CLK_OUT)
        ) ic (
            .CLOCK(CLOCK),
            .RESET(RESET),

            .CLK_RDY(CLK_RDY_i[i]),
            .CLK_STATUS(CLK_STATUS[((i*16)+15) : (i*16)]),

            // to iserdes
            .CLK(CLK_c[i]),
            .CLKb(CLKb_c[i]),
            .CLKDIV(CLKDIV_c[i]),

            .EN_LS_CLK_OUT(EN_LS_CLK_OUT),
            .EN_HS_CLK_OUT(EN_HS_CLK_OUT),

            //reset for synchronizer between clk_div and App_clk
            .CLK_DIV_RESET(CLK_DIV_RESET),

            // to sensor (external)
            .LS_OUT_CLK(LS_OUT_CLK[i]),
            .LS_OUT_CLKb(LS_OUT_CLKb[i]),

            .HS_OUT_CLK(HS_OUT_CLK[i]),
            .HS_OUT_CLKb(HS_OUT_CLKb[i]),

            // from sensor (only used when USED_EXT_CLK = YES)
            .LS_IN_CLK(LS_IN_CLK[i]),
            .LS_IN_CLKb(LS_IN_CLKb[i]),

            .HS_IN_CLK(HS_IN_CLK[i]),
            .HS_IN_CLKb(HS_IN_CLKb[i])
        );
    end
endgenerate

generate
    if (USE_DATAPATH == 1'b1) begin : generate_datagen
        for (genvar j = 0; j < NROF_CONTR_CONN; j++) begin : datagen
            iserdes_datadeser #(
                .NROF_CONN(nrof_conn_per_controlblock),
                .DATAWIDTH(DATAWIDTH),
                .RETRY_MAX(RETRY_MAX),
                .STABLE_COUNT(STABLE_COUNT),
                .TAP_COUNT_MAX(TAP_COUNT_MAX),
                .DATA_RATE(DATA_RATE),
                .DIFF_TERM(DIFF_TERM),
                .USE_FIFO(USE_FIFO),
                .USE_BLOCKRAMFIFO(USE_BLOCKRAMFIFO),
                .INVERT_OUTPUT(INVERT_OUTPUT),
                .INVERSE_BITORDER(INVERSE_BITORDER),
                .C_FAMILY(C_FAMILY)
            ) db (
                .CLOCK(CLOCK),
                .RESET(RESET),

                //serdes clocks, from clocking module(s)
                .CLK(CLK_d[j]),
                .CLKb(CLKb_d[j]),

                .CLKDIV(CLKDIV_d[j]),

                //serdes data, directly connected to bondpads
                .SDATAP(SDATAP[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)]),
                .SDATAN(SDATAN[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)]),

                // status info
                .EDGE_DETECT(EDGE_DETECT[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)]),
                .TRAINING_DETECT(TRAINING_DETECT[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)]),
                .STABLE_DETECT(STABLE_DETECT[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)]),
                .FIRST_EDGE_FOUND(FIRST_EDGE_FOUND[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)]),
                .SECOND_EDGE_FOUND(SECOND_EDGE_FOUND[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)]),
                .NROF_RETRIES(NROF_RETRIES[(((j+1)*nrof_conn_per_controlblock*16)-1) : (j*nrof_conn_per_controlblock*16)]),
                .TAP_SETTING(TAP_SETTING[(((j+1)*nrof_conn_per_controlblock*10)-1) : (j*nrof_conn_per_controlblock*10)]),
                .WINDOW_WIDTH(WINDOW_WIDTH[(((j+1)*nrof_conn_per_controlblock*10)-1) : (j*nrof_conn_per_controlblock*10)]),
                .WORD_ALIGN(WORD_ALIGN[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)]),
                .TIMEOUTONACK(TIMEOUTONACK[j]),

                //reset for synchronizer between clk_div and App_clk
                .CLK_DIV_RESET(CLK_DIV_RESET),

                // control
                .ALIGN_START(ALIGN_START),
                .ALIGN_BUSY(ALIGN_BUSY_d[j]),
                .ALIGNED(ALIGNED_d[j]),

                .SAMPLEINFIRSTBIT(SAMPLEINFIRSTBIT[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)]),
                .SAMPLEINLASTBIT(SAMPLEINLASTBIT[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)]),
                .SAMPLEINOTHERBIT(SAMPLEINOTHERBIT[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)]),

                .AUTOALIGN(AUTOALIGN),

                .TRAINING(TRAINING),
                .MANUAL_TAP(MANUAL_TAP),

                //sync to clockdiv
                .FIFO_WREN(FIFO_WREN_d[j]),
                .DELAY_WREN(DELAY_WREN_d[j]),

                // parallel data out
                .FIFO_RDEN(FIFO_RDEN),
                .FIFO_EMPTY(FIFO_EMPTY_d[j]),
                .FIFO_DATAOUT(FIFO_DATAOUT[(((j+1)*nrof_conn_per_controlblock*DATAWIDTH)-1) : (j*nrof_conn_per_controlblock*DATAWIDTH)])
            );
        end
    end
endgenerate

generate
    if (USE_DATAPATH == 1'b0) begin : generate_nodatagen
        for (genvar j = 0; j < NROF_CONTR_CONN; j++) begin : datagen
            assign EDGE_DETECT[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)] = '0;
            assign TRAINING_DETECT[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)] = '0;
            assign STABLE_DETECT[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)] = '0;
            assign FIRST_EDGE_FOUND[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)] = '0;
            assign SECOND_EDGE_FOUND[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)] = '0;
            assign NROF_RETRIES[(((j+1)*nrof_conn_per_controlblock*16)-1) : (j*nrof_conn_per_controlblock*16)] = '0;
            assign TAP_SETTING[(((j+1)*nrof_conn_per_controlblock*10)-1) : (j*nrof_conn_per_controlblock*10)] = '0;
            assign WINDOW_WIDTH[(((j+1)*nrof_conn_per_controlblock*10)-1) : (j*nrof_conn_per_controlblock*10)] = '0;
            assign WORD_ALIGN[(((j+1)*nrof_conn_per_controlblock)-1) : (j*nrof_conn_per_controlblock)] = '0;

            assign ALIGN_BUSY_d[j] = 1'b0;
            assign ALIGNED_d[j] = 1'b1;

            assign FIFO_EMPTY_d[j] = 1'b1;
            assign FIFO_DATAOUT[(((j+1)*nrof_conn_per_controlblock*DATAWIDTH)-1) : (j*nrof_conn_per_controlblock*DATAWIDTH)] = '0;
        end
    end
endgenerate

endmodule
