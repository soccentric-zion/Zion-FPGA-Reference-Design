////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity crc_checker
// (ip/onsemi_vita_cam/hdl/sv_forge/crc_oracle_check.sv)

module crc_checker #(
    parameter int NROF_DATACONN,
    parameter int DATAWIDTH,
    parameter int NROF_WINDOWS,
    parameter logic [10:0] POLYNOMIAL
) (
    // Control signals
    input  logic                                   CLOCK,
    input  logic                                   RESET,
    input  logic                                   INITVALUE,

    input  logic                                   en_decoder,

    // Data input
    input  logic [DATAWIDTH-1:0]                   PAR_SYNC_IN,
    input  logic [(NROF_DATACONN*DATAWIDTH)-1:0]   PAR_DATA_IN,
    input  logic                                   PAR_DATA_IMGVALID_IN,
    input  logic                                   PAR_DATA_BLACKVALID_IN,
    input  logic                                   PAR_DATA_CRCVALID_IN,
    input  logic                                   PAR_DATA_LINE_IN,
    input  logic                                   PAR_DATA_FRAME_IN,
    input  logic                                   START_KERNEL_IN,
    input  logic                                   KERNEL_ODD_EVEN_IN,
    input  logic [4:0]                             VIDEO_SYNC_IN,

    // Data out
    output logic [DATAWIDTH-1:0]                   PAR_SYNC_OUT,
    output logic [(NROF_DATACONN*DATAWIDTH)-1:0]   PAR_DATA_OUT,
    output logic                                   PAR_DATA_IMGVALID_OUT,
    output logic                                   PAR_DATA_BLACKVALID_OUT,
    output logic                                   PAR_DATA_CRCVALID_OUT,
    output logic                                   PAR_DATA_LINE_OUT,
    output logic                                   PAR_DATA_FRAME_OUT,
    output logic                                   START_KERNEL_OUT,
    output logic                                   KERNEL_ODD_EVEN_OUT,
    output logic [4:0]                             VIDEO_SYNC_OUT,

    // status
    output logic [NROF_DATACONN-1:0]               CRC_STATUS
);

  typedef enum logic [0:0] {
    Idle  = 1'b0,
    Valid = 1'b1
  } CRCcheckstatetp;

  CRCcheckstatetp CRCcheckstate;

  logic init;

  logic [(NROF_DATACONN*DATAWIDTH)-1:0] calc_CRC;

  logic [(NROF_DATACONN*DATAWIDTH)-1:0] PAR_DATA_int;
  logic                                 PAR_DATA_IMGVALID_int;
  logic                                 PAR_DATA_BLACKVALID_int;
  logic                                 PAR_DATA_CRCVALID_int;
  logic                                 PAR_DATA_LINE_int;
  logic                                 PAR_DATA_FRAME_int;
  logic [DATAWIDTH-1:0]                 PAR_SYNC_int;
  logic                                 START_KERNEL_int;
  logic                                 KERNEL_ODD_EVEN_int;
  logic [4:0]                           VIDEO_SYNC_int;

  // generate parallel CRC checkers
  generate
    for (genvar i = 0; i < NROF_DATACONN; i++) begin : generate_CRC

      crc_calc #(
          .DATAWIDTH    (DATAWIDTH),
          .POLYNOMIAL   (POLYNOMIAL),
          .USE_CRC_TOOL (1'b1)
      ) the_crc_calc (
          .INITVALUE (INITVALUE),
          .CLOCK     (CLOCK),
          .RESET     (RESET),
          .INIT      (init),
          .DATA_IN   (PAR_DATA_int[(i*DATAWIDTH)+(DATAWIDTH-1):(i*DATAWIDTH)]),
          .CRC_OUT   (calc_CRC[(i*DATAWIDTH)+(DATAWIDTH-1):(i*DATAWIDTH)])
      );

      crc_comp #(
          .DATAWIDTH (DATAWIDTH)
      ) the_crc_comp (
          .CLOCK        (CLOCK),
          .RESET        (RESET),
          .en_decoder   (en_decoder),
          .VALID        (PAR_DATA_CRCVALID_int),
          .SENS_CRC_IN  (PAR_DATA_int[(i*DATAWIDTH)+(DATAWIDTH-1):(i*DATAWIDTH)]),
          .CALC_CRC_IN  (calc_CRC[(i*DATAWIDTH)+(DATAWIDTH-1):(i*DATAWIDTH)]),
          .STATUS       (CRC_STATUS[i])
      );

    end
  endgenerate

  always_ff @(posedge CLOCK or posedge RESET) begin : InitProcess
    if (RESET == 1'b1) begin
      init          <= 1'b1;
      CRCcheckstate <= Idle;
    end else begin
      if (en_decoder == 1'b1) begin
        case (CRCcheckstate)
          Idle: begin
            init <= 1'b1;
            if ((PAR_DATA_IMGVALID_IN == 1'b1) || (PAR_DATA_BLACKVALID_IN == 1'b1)) begin
              init          <= 1'b0;
              CRCcheckstate <= Valid;
            end
          end

          Valid: begin
            init <= 1'b0;
            if ((PAR_DATA_IMGVALID_IN == 1'b0) && (PAR_DATA_BLACKVALID_IN == 1'b0)) begin
              init          <= 1'b1;
              CRCcheckstate <= Idle;
            end
          end

          default: begin
            CRCcheckstate <= Idle;
          end
        endcase
      end else begin
        init          <= 1'b1;
        CRCcheckstate <= Idle;
      end
    end
  end

  always_ff @(posedge CLOCK or posedge RESET) begin : DataProcess
    if (RESET == 1'b1) begin
      PAR_DATA_IMGVALID_OUT    <= 1'b0;
      PAR_DATA_BLACKVALID_OUT  <= 1'b0;
      PAR_DATA_CRCVALID_OUT    <= 1'b0;

      PAR_DATA_IMGVALID_int    <= 1'b0;
      PAR_DATA_BLACKVALID_int  <= 1'b0;

      PAR_DATA_CRCVALID_int    <= 1'b0;

      PAR_DATA_LINE_int        <= 1'b0;
      PAR_DATA_FRAME_int       <= 1'b0;

      START_KERNEL_int         <= 1'b0;
      KERNEL_ODD_EVEN_int      <= 1'b0;
      VIDEO_SYNC_int           <= 5'b00000;

      START_KERNEL_OUT         <= 1'b0;
      KERNEL_ODD_EVEN_OUT      <= 1'b0;
      VIDEO_SYNC_OUT           <= 5'b00000;

      PAR_DATA_LINE_OUT        <= 1'b0;
      PAR_DATA_FRAME_OUT       <= 1'b0;

      PAR_SYNC_int             <= {DATAWIDTH{1'b0}};
      PAR_SYNC_OUT             <= {DATAWIDTH{1'b0}};
    end else begin
      PAR_DATA_int             <= PAR_DATA_IN;
      PAR_DATA_OUT             <= PAR_DATA_int;

      PAR_DATA_IMGVALID_int    <= PAR_DATA_IMGVALID_IN;
      PAR_DATA_BLACKVALID_int  <= PAR_DATA_BLACKVALID_IN;

      PAR_DATA_IMGVALID_OUT    <= PAR_DATA_IMGVALID_int;
      PAR_DATA_BLACKVALID_OUT  <= PAR_DATA_BLACKVALID_int;

      PAR_DATA_CRCVALID_int    <= PAR_DATA_CRCVALID_IN;

      PAR_DATA_CRCVALID_OUT    <= PAR_DATA_CRCVALID_int;

      PAR_DATA_LINE_int        <= PAR_DATA_LINE_IN;
      PAR_DATA_FRAME_int       <= PAR_DATA_FRAME_IN;

      PAR_DATA_LINE_OUT        <= PAR_DATA_LINE_int;
      PAR_DATA_FRAME_OUT       <= PAR_DATA_FRAME_int;

      PAR_SYNC_int             <= PAR_SYNC_IN;
      PAR_SYNC_OUT             <= PAR_SYNC_int;

      START_KERNEL_int         <= START_KERNEL_IN;
      KERNEL_ODD_EVEN_int      <= KERNEL_ODD_EVEN_IN;
      VIDEO_SYNC_int           <= VIDEO_SYNC_IN;

      START_KERNEL_OUT         <= START_KERNEL_int;
      KERNEL_ODD_EVEN_OUT      <= KERNEL_ODD_EVEN_int;
      VIDEO_SYNC_OUT           <= VIDEO_SYNC_int;
    end
  end

endmodule
