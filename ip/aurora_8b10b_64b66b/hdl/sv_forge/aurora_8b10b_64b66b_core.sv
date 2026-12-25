////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////
// Module Name: aurora_8b10b_64b66b
// Description: Aurora 8B/10B / 64B/66B high-speed serial link (licensed)
// Status:      scaffold placeholder added to the catalog (see ip/README.md).
//              Wrap the licensed AMD IP from the Vivado IP catalog; verify the license requirement before enabling it in a project.
////////////////////////////////////////////////////////////////////////////////

module aurora_8b10b_64b66b (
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
