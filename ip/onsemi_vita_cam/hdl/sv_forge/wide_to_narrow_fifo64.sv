////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity afifo_64i_16o
// (ip/onsemi_vita_cam/hdl/sv_forge/wide_to_narrow_fifo64.sv)

module afifo_64i_16o #(
    parameter string C_FAMILY = "zynq"
) (
    input  logic        rst,

    input  logic        wr_clk,
    input  logic        wr_en,
    input  logic [63:0] din,

    input  logic        rd_clk,
    input  logic        rd_en,
    output logic [15:0] dout,

    output logic        empty,
    output logic        full
);

  logic [63:0] demux_din;

  // need to re-order input vector for proper order at output
  assign demux_din[63:48] = din[15:0];
  assign demux_din[47:32] = din[31:16];
  assign demux_din[31:16] = din[47:32];
  assign demux_din[15:0]  = din[63:48];

  // xpm_fifo_async: Asynchronous FIFO
  // Xilinx Parameterized Macro, Version 2016.4
  xpm_fifo_async #(
      .FIFO_MEMORY_TYPE    ("block"),  //string; "auto", "block", or "distributed";
      .ECC_MODE            ("no_ecc"), //string; "no_ecc" or "en_ecc";
      .RELATED_CLOCKS      (0),        //positive integer; 0 or 1
      .FIFO_WRITE_DEPTH    (4096),     //positive integer
      .WRITE_DATA_WIDTH    (64),       //positive integer
      .WR_DATA_COUNT_WIDTH (10),       //positive integer
      .PROG_FULL_THRESH    (2048),     //positive integer
      .FULL_RESET_VALUE    (0),        //positive integer; 0 or 1;
      .READ_MODE           ("fwft"),   //string; "std" (standard) or "fwft" (first-word-fall-through);
      .FIFO_READ_LATENCY   (1),        //positive integer;
      .READ_DATA_WIDTH     (16),       //positive integer
      .RD_DATA_COUNT_WIDTH (10),       //positive integer
      .PROG_EMPTY_THRESH   (2048),     //positive integer
      .DOUT_RESET_VALUE    ("0"),      //string
      .CDC_SYNC_STAGES     (2),        //positive integer
      .WAKEUP_TIME         (0)         //positive integer; 0 or 2;
  ) afifo_64i_16o_l (
      .sleep         (1'b0),
      .rst           (rst),
      .wr_clk        (wr_clk),
      .wr_en         (wr_en),
      .din           (demux_din),
      .full          (full),
      .overflow      (),
      .wr_rst_busy   (),
      .rd_clk        (rd_clk),
      .rd_en         (rd_en),
      .dout          (dout),
      .empty         (empty),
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

endmodule
