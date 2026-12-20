////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity crc_comp
// (ip/onsemi_vita_cam/hdl/sv_forge/crc_oracle_compare.sv)

module crc_comp #(
    parameter int DATAWIDTH = 8
) (
    // System
    input  logic                  CLOCK,
    input  logic                  RESET,
    // Data input
    input  logic                  en_decoder,
    input  logic                  VALID,

    input  logic [DATAWIDTH-1:0]  SENS_CRC_IN,
    input  logic [DATAWIDTH-1:0]  CALC_CRC_IN,

    output logic                  STATUS
);

  typedef enum logic [1:0] {
    Idle               = 2'd0,
    LookForFirstValid  = 2'd1,
    LookForNextValid   = 2'd2,
    Error              = 2'd3
  } CompareStatetp;

  CompareStatetp CompareState;

  // CRC detector
  // status 0 = OK, status 1 = ERROR
  //
  // An error is generated either when:
  // 1. the system has not run yet (after reset)
  // 2. a CRC is detected but not equal to the calculated crc
  // 3. no CRC is detected while looking for one (when sync pattern is not decoded correctly, ie when no sensor is inserted)

  always_ff @(posedge CLOCK or posedge RESET) begin
    if (RESET == 1'b1) begin
      STATUS       <= 1'b1;
      CompareState <= Idle;
    end else begin
      //if (en_decoder = '1') then
      case (CompareState)
        Idle: begin
          if (en_decoder == 1'b1) begin
            CompareState <= LookForFirstValid;
          end
        end

        LookForFirstValid: begin
          if (en_decoder == 1'b1) begin
            if (VALID == 1'b1) begin
              if (SENS_CRC_IN == CALC_CRC_IN) begin
                STATUS       <= 1'b0;
                CompareState <= LookForNextValid;
              end else begin
                STATUS       <= 1'b1;
                CompareState <= Error;
              end
            end
          end else begin
            STATUS       <= 1'b1;
            CompareState <= Idle;
          end
        end

        LookForNextValid: begin
          if (en_decoder == 1'b1) begin
            if (VALID == 1'b1) begin
              if (SENS_CRC_IN == CALC_CRC_IN) begin
                STATUS <= 1'b0;
              end else begin
                STATUS <= 1'b1;
                // Keep updating current CRC STATUS
                // (for ChipScope debugging only !)
                // CompareState <= Error;
              end
            end
          end else begin
            CompareState <= Idle;
          end
        end

        Error: begin
          if (en_decoder == 1'b0) begin
            CompareState <= Idle;
          end
        end

        default: begin
          CompareState <= Idle;
        end
      endcase
      //else
      //   CompareState <= Idle;
      //end if;
    end
  end

endmodule
