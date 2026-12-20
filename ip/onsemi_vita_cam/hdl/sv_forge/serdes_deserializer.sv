////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity iserdes_datadeser
// (ip/onsemi_vita_cam/hdl/sv_forge/serdes_deserializer.sv)

module iserdes_datadeser #(
    parameter int    NROF_CONN,
    parameter int    DATAWIDTH,
    parameter int    RETRY_MAX,
    parameter int    STABLE_COUNT,
    parameter int    TAP_COUNT_MAX,
    parameter string DATA_RATE        = "DDR",
    parameter bit    DIFF_TERM        = 1'b1,
    parameter bit    USE_FIFO         = 1'b0,
    parameter bit    USE_BLOCKRAMFIFO = 1'b1,
    parameter bit    INVERT_OUTPUT    = 1'b0,
    parameter bit    INVERSE_BITORDER = 1'b0,
    parameter string C_FAMILY         = "virtex6"
) (
    input  logic                                    CLOCK,
    input  logic                                    RESET,

    // serdes clocks, from clocking module(s)
    input  logic                                    CLK,
    input  logic                                    CLKb,

    input  logic                                    CLKDIV,

    // serdes data, directly connected to bondpads
    input  logic [NROF_CONN-1:0]                    SDATAP,
    input  logic [NROF_CONN-1:0]                    SDATAN,

    // status info
    output logic [NROF_CONN-1:0]                    EDGE_DETECT,
    output logic [NROF_CONN-1:0]                    TRAINING_DETECT,
    output logic [NROF_CONN-1:0]                    STABLE_DETECT,
    output logic [NROF_CONN-1:0]                    FIRST_EDGE_FOUND,
    output logic [NROF_CONN-1:0]                    SECOND_EDGE_FOUND,
    output logic [(16*NROF_CONN)-1:0]               NROF_RETRIES,
    output logic [(10*NROF_CONN)-1:0]               TAP_SETTING,
    output logic [(10*NROF_CONN)-1:0]               WINDOW_WIDTH,
    output logic [NROF_CONN-1:0]                    WORD_ALIGN,
    output logic                                    TIMEOUTONACK,

    input  logic                                    CLK_DIV_RESET,

    // control
    // sync to clock
    input  logic                                    ALIGN_START,
    output logic                                    ALIGN_BUSY,
    output logic                                    ALIGNED,

    output logic [NROF_CONN-1:0]                    SAMPLEINFIRSTBIT,
    output logic [NROF_CONN-1:0]                    SAMPLEINLASTBIT,
    output logic [NROF_CONN-1:0]                    SAMPLEINOTHERBIT,

    input  logic                                    AUTOALIGN,

    input  logic [DATAWIDTH-1:0]                    TRAINING,
    input  logic [9:0]                              MANUAL_TAP,

    // sync to clockdiv
    input  logic                                    FIFO_WREN,
    input  logic                                    DELAY_WREN,

    // parallel data out
    input  logic                                    FIFO_RDEN,
    output logic                                    FIFO_EMPTY,
    output logic [(NROF_CONN*DATAWIDTH)-1:0]        FIFO_DATAOUT
);

  // signals
  logic                                           REQ;
  logic                                           ACK;

  logic [15:0]                                    CTRL_SEL;
  logic                                           CTRL_RESET;
  logic                                           CTRL_INC;
  logic                                           CTRL_CE;

  logic                                           CTRL_BITSLIP;

  logic [DATAWIDTH-1:0]                           CTRL_DATA;

  logic                                           CTRL_FIFO_RESET;

  logic [15:0]                                    SEL;

  logic                                           SYNC_RESET;
  logic                                           SYNC_INC;
  logic                                           SYNC_CE;

  logic                                           SYNC_BITSLIP;

  logic [DATAWIDTH-1:0]                           SYNC_DATA;

  logic [NROF_CONN-1:0]                           IODELAY_ISERDES_RESET;
  logic [NROF_CONN-1:0]                           IODELAY_INC;
  logic [NROF_CONN-1:0]                           IODELAY_CE;

  logic [NROF_CONN-1:0]                           ISERDES_BITSLIP;

  logic [(DATAWIDTH*NROF_CONN)-1:0]               ISERDES_DATA;

  logic [NROF_CONN-1:0]                           fifo_empty_i;

  logic                                           FIFO_RESET;
  logic [NROF_CONN-1:0]                           FIFO_WREN_SYNC;

  logic [NROF_CONN-1:0]                           CTRL_SAMPLEINFIRSTBIT;
  logic [NROF_CONN-1:0]                           CTRL_SAMPLEINLASTBIT;
  logic [NROF_CONN-1:0]                           CTRL_SAMPLEINOTHERBIT;

  logic                                           fifo_empty_tmp;
  integer                                         fifo_empty_i_idx;

  assign SAMPLEINFIRSTBIT = CTRL_SAMPLEINFIRSTBIT;
  assign SAMPLEINLASTBIT  = CTRL_SAMPLEINLASTBIT;
  assign SAMPLEINOTHERBIT = CTRL_SAMPLEINOTHERBIT;

  iserdes_control #(
      .NROF_CONN        (NROF_CONN),
      .DATAWIDTH        (DATAWIDTH),
      .RETRY_MAX        (RETRY_MAX),
      .STABLE_COUNT     (STABLE_COUNT),
      .TAP_COUNT_MAX    (TAP_COUNT_MAX),
      .INVERSE_BITORDER (INVERSE_BITORDER)
  ) cb (
      .CLOCK              (CLOCK),
      .RESET              (RESET),

      .ALIGN_START        (ALIGN_START),
      .ALIGN_BUSY         (ALIGN_BUSY),
      .ALIGNED            (ALIGNED),

      .AUTOALIGN          (AUTOALIGN),

      .TRAINING           (TRAINING),
      .MANUAL_TAP         (MANUAL_TAP),

      // status info
      .EDGE_DETECT        (EDGE_DETECT),
      .TRAINING_DETECT    (TRAINING_DETECT),
      .STABLE_DETECT      (STABLE_DETECT),
      .FIRST_EDGE_FOUND   (FIRST_EDGE_FOUND),
      .SECOND_EDGE_FOUND  (SECOND_EDGE_FOUND),
      .NROF_RETRIES       (NROF_RETRIES),
      .TAP_SETTING        (TAP_SETTING),
      .WINDOW_WIDTH       (WINDOW_WIDTH),
      .WORD_ALIGN         (WORD_ALIGN),
      .TIMEOUTONACK       (TIMEOUTONACK),

      // to sync
      .REQ                (REQ),
      .ACK                (ACK),

      .CTRL_SEL           (CTRL_SEL),

      .CTRL_RESET         (CTRL_RESET),
      .CTRL_INC           (CTRL_INC),
      .CTRL_CE            (CTRL_CE),

      .CTRL_BITSLIP       (CTRL_BITSLIP),

      .CTRL_SAMPLEINFIRSTBIT (CTRL_SAMPLEINFIRSTBIT),
      .CTRL_SAMPLEINLASTBIT  (CTRL_SAMPLEINLASTBIT),
      .CTRL_SAMPLEINOTHERBIT (CTRL_SAMPLEINOTHERBIT),

      .CTRL_DATA          (CTRL_DATA),

      .CTRL_FIFO_RESET    (CTRL_FIFO_RESET)
  );

  iserdes_sync #(
      .DATAWIDTH (DATAWIDTH),
      .NROF_CONN (NROF_CONN)
  ) ss (
      .CLOCK                (CLOCK),
      .RESET                (RESET),

      .CLK                  (CLK),
      .CLKDIV               (CLKDIV),

      .REQ                  (REQ),
      .ACK                  (ACK),

      .CLK_DIV_RESET        (CLK_DIV_RESET),

      // to ISERDES mux
      .ISERDES_SEL          (SEL),

      .IODELAY_ISERDES_RESET (SYNC_RESET),
      .IODELAY_INC          (SYNC_INC),
      .IODELAY_CE           (SYNC_CE),

      .ISERDES_BITSLIP      (SYNC_BITSLIP),

      .ISERDES_DATA         (SYNC_DATA),

      .FIFO_RESET           (FIFO_RESET),
      .FIFO_WREN            (FIFO_WREN_SYNC),

      // from control
      .CTRL_SEL             (CTRL_SEL),

      .CTRL_RESET           (CTRL_RESET),
      .CTRL_INC             (CTRL_INC),
      .CTRL_CE              (CTRL_CE),

      .CTRL_SAMPLEINFIRSTBIT  (CTRL_SAMPLEINFIRSTBIT),
      .CTRL_SAMPLEINLASTBIT   (CTRL_SAMPLEINLASTBIT),
      .CTRL_SAMPLEINOTHERBIT  (CTRL_SAMPLEINOTHERBIT),

      .CTRL_BITSLIP         (CTRL_BITSLIP),

      .CTRL_DATA            (CTRL_DATA),

      .CTRL_FIFO_RESET      (CTRL_FIFO_RESET),

      .CTRL_DELAY_WREN      (DELAY_WREN),
      .CTRL_FIFO_WREN       (FIFO_WREN)
  );

  iserdes_mux #(
      .DATAWIDTH (DATAWIDTH),
      .NROF_CONN (NROF_CONN)
  ) im (
      .CLOCK                 (CLOCK),
      .RESET                 (RESET),

      .CLKDIV                (CLKDIV),

      // select comes from the bitalign/wordalign statemachine and is aligned to CLOCK
      .SEL                   (SEL),

      // from/to ISERDES
      .IODELAY_ISERDES_RESET (IODELAY_ISERDES_RESET),
      .IODELAY_INC           (IODELAY_INC),
      .IODELAY_CE            (IODELAY_CE),

      .ISERDES_BITSLIP       (ISERDES_BITSLIP),

      .ISERDES_DATA          (ISERDES_DATA),

      // from/to sync
      .SYNC_RESET            (SYNC_RESET),
      .SYNC_INC              (SYNC_INC),
      .SYNC_CE               (SYNC_CE),

      .SYNC_BITSLIP          (SYNC_BITSLIP),

      .SYNC_DATA             (SYNC_DATA)
  );

  always_comb begin
    fifo_empty_tmp = 1'b0;
    for (fifo_empty_i_idx = 0; fifo_empty_i_idx <= NROF_CONN-1; fifo_empty_i_idx = fifo_empty_i_idx + 1) begin
      fifo_empty_tmp = fifo_empty_tmp | fifo_empty_i[0];
    end
    FIFO_EMPTY = fifo_empty_tmp;
  end

  genvar i;
  generate
    for (i = 0; i < NROF_CONN; i = i + 1) begin : iserdesgen
      iserdes_core #(
          .DATAWIDTH        (DATAWIDTH),
          .DATA_RATE        (DATA_RATE),
          .DIFF_TERM        (DIFF_TERM),
          .USE_FIFO         (USE_FIFO),
          .USE_BLOCKRAMFIFO (USE_BLOCKRAMFIFO),
          .INVERT_OUTPUT    (INVERT_OUTPUT),
          .INVERSE_BITORDER (INVERSE_BITORDER),
          .C_FAMILY         (C_FAMILY)
      ) ic (
          .CLOCK                 (CLOCK),
          .RESET                 (RESET),

          // Data IO
          // clk src can be internal or external
          .CLK                   (CLK),
          .CLKb                  (CLKb),

          .CLKDIV                (CLKDIV),

          // differential data input -> from outside, necessary buffer is present in this file
          .SDATAP                (SDATAP[i]),
          .SDATAN                (SDATAN[i]),

          // Ctrl IO, all controls should run on CLKDIV/parallelclk
          .IODELAY_ISERDES_RESET (IODELAY_ISERDES_RESET[i]),

          // iodelay control
          .IODELAY_INC           (IODELAY_INC[i]),
          .IODELAY_CE            (IODELAY_CE[i]),

          // iserdes_nodelay control
          .ISERDES_BITSLIP       (ISERDES_BITSLIP[i]),
          .ISERDES_DATAOUT       (ISERDES_DATA[((i+1)*DATAWIDTH)-1 : i*DATAWIDTH]),

          // fifo control
          .FIFO_RESET            (FIFO_RESET),
          // write side, sync to clkdiv
          .FIFO_WREN             (FIFO_WREN_SYNC[i]),
          // readside
          .FIFO_RDEN             (FIFO_RDEN),
          .FIFO_EMPTY            (fifo_empty_i[i]),
          .FIFO_DATAOUT          (FIFO_DATAOUT[((i+1)*DATAWIDTH)-1 : i*DATAWIDTH])
      );
    end
  endgenerate

endmodule
