////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////
// Module Name: zynqmp_ps_pcie
// Description: ZynqMP PS PCIe controller; hard PS IP, no PL wrapper needed
// Status:      scaffold placeholder added to the catalog (see ip/README.md).
//              Reference entry for the hard PS block; the scaffold module is only a documentation placeholder, no PL logic is required.
////////////////////////////////////////////////////////////////////////////////

module zynqmp_ps_pcie (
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
