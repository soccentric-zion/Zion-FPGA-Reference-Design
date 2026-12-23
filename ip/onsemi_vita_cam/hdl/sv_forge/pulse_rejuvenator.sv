////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity pulse_regen
// (ip/onsemi_vita_cam/hdl/sv_forge/pulse_rejuvenator.sv)

module pulse_regen #(
    parameter string C_FAMILY = "zynq"
) (
    input  logic rst,

    input  logic clk1,
    input  logic pulse1,

    input  logic clk2,
    output logic pulse2
);

  logic rd_empty;

  // xpm_fifo_async: Asynchronous FIFO
  // Xilinx Parameterized Macro, Version 2016.4
  xpm_fifo_async #(
      .FIFO_MEMORY_TYPE    ("auto"),   //string; "auto", "block", or "distributed";
      .ECC_MODE            ("no_ecc"), //string; "no_ecc" or "en_ecc";
      .RELATED_CLOCKS      (0),        //positive integer; 0 or 1
      .FIFO_WRITE_DEPTH    (16),       //positive integer
      .WRITE_DATA_WIDTH    (1),        //positive integer
      .WR_DATA_COUNT_WIDTH (4),        //positive integer
      .PROG_FULL_THRESH    (8),        //positive integer
      .FULL_RESET_VALUE    (0),        //positive integer; 0 or 1;
      .READ_MODE           ("fwft"),   //string; "std" (standard) or "fwft" (first-word-fall-through);
      .FIFO_READ_LATENCY   (1),        //positive integer;
      .READ_DATA_WIDTH     (1),        //positive integer
      .RD_DATA_COUNT_WIDTH (4),        //positive integer
      .PROG_EMPTY_THRESH   (8),        //positive integer
      .DOUT_RESET_VALUE    ("0"),      //string
      .CDC_SYNC_STAGES     (2),        //positive integer
      .WAKEUP_TIME         (0)         //positive integer; 0 or 2;
  ) pulse_regen_l (
      .sleep         (1'b0),
      .rst           (rst),
      .wr_clk        (clk1),
      .wr_en         (pulse1),
      .din           (1'b1),
      .full          (),
      .overflow      (),
      .wr_rst_busy   (),
      .rd_clk        (clk2),
      .rd_en         (1'b1),
      .dout          (),
      .empty         (rd_empty),
      .underflow     (),
      .rd_rst_busy   (),
      .prog_full     (),
      .wr_data_count (),
      .prog_empty    (),
      .rd_data_count (),
      .injectsbiterr (1'b0),
      .injectdbiterr (1'b0),
      .sbiterr       (),
      .dbiterr       ()
  );

  assign pulse2 = ~rd_empty;

endmodule
