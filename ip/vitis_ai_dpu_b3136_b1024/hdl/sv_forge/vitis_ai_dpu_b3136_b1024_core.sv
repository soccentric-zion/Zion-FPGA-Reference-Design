////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////
// Module Name: vitis_ai_dpu_b3136_b1024
// Description: Vitis AI DPU B3136/B1024 smaller/faster variants
// Status:      scaffold placeholder added to the catalog (see ip/README.md).
//              Wrap the corresponding AMD LogiCORE from the Vivado IP catalog and expose the AXI4-Stream/AXI4-Lite ports.
////////////////////////////////////////////////////////////////////////////////

module vitis_ai_dpu_b3136_b1024 (
  (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 clk CLK" *)
  (* X_INTERFACE_PARAMETER = "ASSOCIATED_RESET resetn" *)
  input  logic clk,
  (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 resetn RST" *)
  (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_LOW" *)
  input  logic resetn
);

  // TODO: replace this scaffold with the real block.
  logic unused_ok;
  assign unused_ok = &{1'b0, clk, resetn};

endmodule
