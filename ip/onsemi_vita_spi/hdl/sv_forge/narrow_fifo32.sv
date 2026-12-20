////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////
module afifo_32 #(
  parameter string C_FAMILY = "zynq"
) (
  input  logic        rst,

  input  logic        wr_clk,
  input  logic        wr_en,
  input  logic [31:0] din,

  input  logic        rd_clk,
  input  logic        rd_en,
  output logic [31:0] dout,

  output logic        empty,
  output logic        full
);

  // xpm_fifo_async: Asynchronous FIFO
  // Xilinx Parameterized Macro, Version 2016.4
  xpm_fifo_async #(
    .FIFO_MEMORY_TYPE    ("auto"),  // string; "auto", "block", or "distributed"
    .ECC_MODE            ("no_ecc"), // string; "no_ecc" or "en_ecc"
    .RELATED_CLOCKS      (0),       // positive integer; 0 or 1
    .FIFO_WRITE_DEPTH    (16),      // positive integer
    .WRITE_DATA_WIDTH    (32),      // positive integer
    .WR_DATA_COUNT_WIDTH (4),       // positive integer
    .PROG_FULL_THRESH    (8),       // positive integer
    .FULL_RESET_VALUE    (0),       // positive integer; 0 or 1
    .READ_MODE           ("fwft"),  // string; "std" or "fwft"
    .FIFO_READ_LATENCY   (1),       // positive integer
    .READ_DATA_WIDTH     (32),      // positive integer
    .RD_DATA_COUNT_WIDTH (4),       // positive integer
    .PROG_EMPTY_THRESH   (8),       // positive integer
    .DOUT_RESET_VALUE    ("0"),     // string
    .CDC_SYNC_STAGES     (2),       // positive integer
    .WAKEUP_TIME         (0)        // positive integer; 0 or 2
  ) afifo_64i_16o_l (
    .sleep         (1'b0),
    .rst           (rst),
    .wr_clk        (wr_clk),
    .wr_en         (wr_en),
    .din           (din),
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
