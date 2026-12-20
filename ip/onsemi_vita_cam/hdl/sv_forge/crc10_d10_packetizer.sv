////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL package PCK_CRC10_D10
// (ip/onsemi_vita_cam/hdl/sv_forge/crc10_d10_packetizer.sv)
//
// Purpose : synthesizable CRC function
//   * polynomial: (0 1 2 3 6 9 10)
//   * data width: 10
// convention: the first serial bit is D[9]

package PCK_CRC10_D10;

  // polynomial: (0 1 2 3 6 9 10)
  // data width: 10
  // convention: the first serial bit is D[9]
  function automatic logic [9:0] nextCRC10_D10(
      input logic [9:0] Data,
      input logic [9:0] crc
  );
    logic [9:0] d;
    logic [9:0] c;
    logic [9:0] newcrc;
    begin
      d = Data;
      c = crc;

      newcrc[0] = d[5] ^ d[3] ^ d[2] ^ d[1] ^ d[0] ^ c[0] ^ c[1] ^ c[2] ^ c[3] ^ c[5];
      newcrc[1] = d[6] ^ d[5] ^ d[4] ^ d[0] ^ c[0] ^ c[4] ^ c[5] ^ c[6];
      newcrc[2] = d[7] ^ d[6] ^ d[3] ^ d[2] ^ d[0] ^ c[0] ^ c[2] ^ c[3] ^ c[6] ^ c[7];
      newcrc[3] = d[8] ^ d[7] ^ d[5] ^ d[4] ^ d[2] ^ d[0] ^ c[0] ^ c[2] ^ c[4] ^ c[5] ^ c[7] ^ c[8];
      newcrc[4] = d[9] ^ d[8] ^ d[6] ^ d[5] ^ d[3] ^ d[1] ^ c[1] ^ c[3] ^ c[5] ^ c[6] ^ c[8] ^ c[9];
      newcrc[5] = d[9] ^ d[7] ^ d[6] ^ d[4] ^ d[2] ^ c[2] ^ c[4] ^ c[6] ^ c[7] ^ c[9];
      newcrc[6] = d[8] ^ d[7] ^ d[2] ^ d[1] ^ d[0] ^ c[0] ^ c[1] ^ c[2] ^ c[7] ^ c[8];
      newcrc[7] = d[9] ^ d[8] ^ d[3] ^ d[2] ^ d[1] ^ c[1] ^ c[2] ^ c[3] ^ c[8] ^ c[9];
      newcrc[8] = d[9] ^ d[4] ^ d[3] ^ d[2] ^ c[2] ^ c[3] ^ c[4] ^ c[9];
      newcrc[9] = d[4] ^ d[2] ^ d[1] ^ d[0] ^ c[0] ^ c[1] ^ c[2] ^ c[4];
      return newcrc;
    end
  endfunction

endpackage
