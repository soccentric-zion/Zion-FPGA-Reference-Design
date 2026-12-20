////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity crc_calc
// (ip/onsemi_vita_cam/hdl/sv_forge/crc_oracle_calc.sv)

module crc_calc #(
    parameter int DATAWIDTH,
    parameter logic [10:0] POLYNOMIAL = 11'b11001001111,
    parameter bit USE_CRC_TOOL = 1'b1
) (
    // System
    input  logic                   INITVALUE,
    input  logic                   CLOCK,
    input  logic                   RESET,
    // Data input
    input  logic                   INIT,
    input  logic [DATAWIDTH-1:0]   DATA_IN,
    output logic [DATAWIDTH-1:0]   CRC_OUT
);

  import PCK_CRC10_D10::*;
  import PCK_CRC8_D8::*;

  typedef logic [DATAWIDTH:0] temptp_t [0:DATAWIDTH];

  logic [DATAWIDTH-1:0] CRC_own;
  logic [DATAWIDTH-1:0] CRC_tool;

  temptp_t tmparray;

  assign CRC_OUT = (USE_CRC_TOOL == 1'b1) ? CRC_tool : CRC_own;

  always_ff @(posedge CLOCK or posedge RESET) begin : CRCModule
    logic [DATAWIDTH:0] CRC_own_i;
    logic [DATAWIDTH:0] temp;

    if (RESET == 1'b1) begin
      CRC_own_i = { (DATAWIDTH+1){1'b1} };

      CRC_tool  <= {DATAWIDTH{1'b1}};
      CRC_own   <= {DATAWIDTH{1'b1}};
    end else begin
      if ((INIT == 1'b1) && (INITVALUE == 1'b0)) begin
        CRC_tool  <= {DATAWIDTH{1'b1}};
        CRC_own   <= {DATAWIDTH{1'b1}};
        CRC_own_i = { (DATAWIDTH+1){1'b1} };
      end else if ((INIT == 1'b1) && (INITVALUE == 1'b1)) begin
        CRC_tool  <= {DATAWIDTH{1'b0}};
        CRC_own   <= {DATAWIDTH{1'b0}};
        CRC_own_i = { (DATAWIDTH+1){1'b0} };
      end else begin
        CRC_own_i[DATAWIDTH-1:0] = DATA_IN ^ CRC_own_i[DATAWIDTH:1];
        CRC_own_i[DATAWIDTH]     = 1'b0;

        for (int i = DATAWIDTH; i >= 0; i--) begin
          if (CRC_own_i[DATAWIDTH] == 1'b1) begin
            temp       = CRC_own_i ^ POLYNOMIAL;
            CRC_own_i  = {temp[DATAWIDTH-1:0], 1'b0};

            tmparray[DATAWIDTH-i] <= temp;
          end else begin
            CRC_own_i  = {CRC_own_i[DATAWIDTH-1:0], 1'b0};
          end
        end

        if (DATAWIDTH == 10) begin
          CRC_tool <= nextCRC10_D10(DATA_IN, CRC_tool);
        end else begin
          CRC_tool <= nextCRC8_D8(DATA_IN, CRC_tool);
        end

        CRC_own <= CRC_own_i[DATAWIDTH:1];
      end
    end
  end

endmodule
