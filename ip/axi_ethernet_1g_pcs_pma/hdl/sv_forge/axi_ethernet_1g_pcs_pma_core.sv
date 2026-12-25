////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////
// Module Name: axi_ethernet_1g_pcs_pma
// Description: AXI 1G/2.5G Ethernet Subsystem + PCS/PMA (SGMII/1000BASE-X)
// Status:      scaffold placeholder added to the catalog (see ip/README.md).
//              Wrap the corresponding AMD LogiCORE from the Vivado IP catalog and expose the AXI4-Stream/AXI4-Lite ports.
////////////////////////////////////////////////////////////////////////////////

module axi_ethernet_1g_pcs_pma (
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
