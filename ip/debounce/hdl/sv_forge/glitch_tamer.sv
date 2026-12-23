////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of ip/debounce/hdl/sv_forge/glitch_tamer.sv
// (VHDL entity: debounce). Module name kept identical to the VHDL entity name;
// file named glitch_tamer.sv as requested.
module debounce #(
  parameter int C_DEPTH_SELECT = 4   // 2-to-n number of clock cycles to debounce input signal
) (
  input  logic clk,        // Debounce clock should be around 10-100ns period.
  input  logic signal_in,  // Physical input signal.
  output logic signal_out  // Debounced output signal.
);

  localparam logic [C_DEPTH_SELECT:0] SHIFT_REG_EMPTY = '0; // When shift register is empty.
  localparam logic [C_DEPTH_SELECT:0] SHIFT_REG_FULL  = '1; // When shift register is full.

  logic [C_DEPTH_SELECT:0] signal_in_reg = '0; // Registered input signal samples.

  // Input signal debounce process.
  always_ff @(posedge clk) begin
    signal_in_reg <= {signal_in_reg[C_DEPTH_SELECT-1:0], signal_in};

    // Check to see if the input shift register has filled up with valid
    // input samples.
    if (signal_in_reg == SHIFT_REG_FULL) begin
      // A valid logic high is detected, set the debounced output high.
      signal_out <= 1'b1;
    end else begin
      // A valid logic high has not been detected yet, set the debounced
      // output low.
      signal_out <= 1'b0;
    end
  end

endmodule
