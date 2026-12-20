////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity iserdes_compare
// (ip/onsemi_vita_cam/hdl/sv_forge/serdes_eye_judge.sv)

module iserdes_compare #(
    parameter int NROF_CONN
) (
    input  logic                    CLOCK,
    input  logic                    CLKDIV,

    input  logic                    RESET,
    input  logic                    FIFO_EN,

    input  logic [NROF_CONN-1:0]    SAMPLEINFIRSTBIT,
    input  logic [NROF_CONN-1:0]    SAMPLEINLASTBIT,
    input  logic [NROF_CONN-1:0]    SAMPLEINOTHERBIT,

    output logic                    SKEW_ERROR,

    output logic                    FIFO_WREN,
    output logic                    DELAY_WREN
);

  logic FIRSTBIT_OR;
  logic LASTBIT_OR;
  logic OTHERBIT_OR;

  logic DELAY_WREN_r;
  logic DELAY_WREN_r2;

  logic FIFO_WREN_r2;

  // OR'ed status
  assign FIRSTBIT_OR = |SAMPLEINFIRSTBIT;
  assign LASTBIT_OR  = |SAMPLEINLASTBIT;
  assign OTHERBIT_OR = |SAMPLEINOTHERBIT;

  // delayselector
  always_ff @(posedge CLOCK or posedge RESET) begin
    if (RESET == 1'b1) begin
      SKEW_ERROR   <= 1'b0;
      DELAY_WREN_r <= 1'b0;
    end else begin
      case ({OTHERBIT_OR, LASTBIT_OR, FIRSTBIT_OR})
        3'b000: begin  // not yet trained             0
          SKEW_ERROR   <= 1'b0;
          DELAY_WREN_r <= 1'b0;
        end
        3'b001: begin  // all samples in first bit    1
          SKEW_ERROR   <= 1'b0;
          DELAY_WREN_r <= 1'b0;
        end
        3'b010: begin  // all samples in last bit     2
          SKEW_ERROR   <= 1'b0;
          DELAY_WREN_r <= 1'b0;
        end
        3'b100: begin  // all samples in other bit    4
          SKEW_ERROR   <= 1'b0;
          DELAY_WREN_r <= 1'b0;
        end
        3'b101: begin  // samples in first & other    5
          SKEW_ERROR   <= 1'b0;
          DELAY_WREN_r <= 1'b0;
        end
        3'b110: begin  // samples in lastt & other    6
          SKEW_ERROR   <= 1'b0;
          DELAY_WREN_r <= 1'b0;
        end
        3'b011: begin  // samples in first & last     3
          // use special fifo enable to compensate word skew
          SKEW_ERROR   <= 1'b0;
          DELAY_WREN_r <= 1'b1;
        end
        3'b111: begin  // unsupported, too much skew  7
          SKEW_ERROR   <= 1'b1;
          DELAY_WREN_r <= 1'b0;
        end
        default: begin
          SKEW_ERROR   <= 1'b0;
          DELAY_WREN_r <= 1'b0;
        end
      endcase
    end
  end

  // clockdomaincrossing
  always_ff @(posedge CLKDIV or posedge RESET) begin
    if (RESET == 1'b1) begin
      DELAY_WREN_r2 <= 1'b0;
      DELAY_WREN    <= 1'b0;

      FIFO_WREN     <= 1'b0;
      FIFO_WREN_r2  <= 1'b0;
    end else begin
      DELAY_WREN_r2 <= DELAY_WREN_r;
      DELAY_WREN    <= DELAY_WREN_r2;

      FIFO_WREN_r2  <= FIFO_EN;
      FIFO_WREN     <= FIFO_WREN_r2;
    end
  end

endmodule
