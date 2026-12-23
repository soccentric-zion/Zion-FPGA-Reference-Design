////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL package PCK_CRC8_D8
// (ip/onsemi_vita_cam/hdl/sv_forge/crc8_d8_packetizer.sv)
//
// Purpose : synthesizable CRC function
//   * polynomial: (0 2 3 6 8)
//   * data width: 8
// convention: the first serial bit is D[7]

package PCK_CRC8_D8;

  // polynomial: (0 2 3 6 8)
  // data width: 8
  // convention: the first serial bit is D[7]
  function automatic logic [7:0] nextCRC8_D8(
      input logic [7:0] data,
      input logic [7:0] crc
  );
    logic [7:0] d;
    logic [7:0] c;
    logic [7:0] newcrc;
    begin
      d = data;
      c = crc;

      newcrc[0] = d[5] ^ d[4] ^ d[2] ^ d[0] ^ c[0] ^ c[2] ^
                  c[4] ^ c[5];

      newcrc[1] = d[6] ^ d[5] ^ d[3] ^ d[1] ^ c[1] ^ c[3] ^
                  c[5] ^ c[6];

      newcrc[2] = d[7] ^ d[6] ^ d[5] ^ d[0] ^ c[0] ^ c[5] ^
                  c[6] ^ c[7];

      newcrc[3] = d[7] ^ d[6] ^ d[5] ^ d[4] ^ d[2] ^ d[1] ^
                  d[0] ^ c[0] ^ c[1] ^ c[2] ^ c[4] ^ c[5] ^
                  c[6] ^ c[7];

      newcrc[4] = d[7] ^ d[6] ^ d[5] ^ d[3] ^ d[2] ^ d[1] ^
                  c[1] ^ c[2] ^ c[3] ^ c[5] ^ c[6] ^ c[7];

      newcrc[5] = d[7] ^ d[6] ^ d[4] ^ d[3] ^ d[2] ^ c[2] ^
                  c[3] ^ c[4] ^ c[6] ^ c[7];

      newcrc[6] = d[7] ^ d[3] ^ d[2] ^ d[0] ^ c[0] ^ c[2] ^
                  c[3] ^ c[7];

      newcrc[7] = d[4] ^ d[3] ^ d[1] ^ c[1] ^ c[3] ^ c[4];

      return newcrc;
    end
  endfunction

endpackage
