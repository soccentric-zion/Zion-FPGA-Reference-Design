////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity iserdes_datadeser_s6
// (ip/onsemi_vita_cam/hdl/sv_forge/serdes_deserializer_spartan6.sv)

module iserdes_datadeser_s6 (
    input  logic        RESET,
    input  logic        CLOCK,

    input  logic        PCLK01x,
    input  logic        PCLK02x,
    input  logic        PCLK10x,
    input  logic        STROBE,

    input  logic        SDATAP,
    input  logic        SDATAN,

    input  logic        ALIGN_START,
    input  logic        FIFO_EN,
    input  logic [9:0]  TRAINING,
    input  logic [9:0]  MANUAL_TAP,

    output logic        ALIGN_BUSY,
    output logic        ALIGNED,

    input  logic        FIFO_RDEN,
    output logic        FIFO_EMPTY,
    output logic [9:0]  FIFO_DATAOUT
);

  logic        ALIGNED_o;
  logic [4:0]  RAWBYTE;
  logic [4:0]  RAWBYTE_q;
  logic [9:0]  RAWWORD;
  logic        RX_TOGGLE;
  logic        RX_TOGGLE_q;
  logic        BITSLIP;
  logic        BITSLIP_d;
  logic        BITSLIP_p;
  logic        FLIPGEAR;
  logic        FLIPGEAR_s;
  logic        FIFO_EN_d0;
  logic        FIFO_EN_d1;
  logic [15:0] FIFO_DI;
  logic [15:0] FIFO_DO;
  logic        FIFO_FULL;

  assign ALIGNED = ALIGNED_o;

  // Align Busy
  always_ff @(posedge CLOCK) begin
    if (RESET == 1'b1) begin
      ALIGN_BUSY <= 1'b0;
    end else begin
      if (ALIGN_START == 1'b1) begin
        ALIGN_BUSY <= 1'b1;
      end else if (ALIGNED_o == 1'b1) begin
        ALIGN_BUSY <= 1'b0;
      end
    end
  end

  // SerDes Core
  serdes_1_to_5_diff_data #(
      .DIFF_TERM      ("FALSE"),
      .BITSLIP_ENABLE ("TRUE")
  ) SERDES_CORE (
      .reset              (RESET),
      .gclk               (PCLK02x),

      .rxioclk            (PCLK10x),
      .rxserdesstrobe     (STROBE),
      .bitslip            (BITSLIP_p),
      .use_phase_detector (1'b1),

      .datain_p           (SDATAP),
      .datain_n           (SDATAN),

      .data_out           (RAWBYTE)
  );

  always_ff @(posedge PCLK02x) begin
    if (RESET == 1'b1) begin
      BITSLIP_d <= 1'b0;
    end else begin
      BITSLIP_d <= BITSLIP;
    end
  end

  always_ff @(posedge PCLK02x) begin
    if (RESET == 1'b1) begin
      BITSLIP_p <= 1'b0;
    end else begin
      BITSLIP_p <= (~BITSLIP_d) & BITSLIP;
    end
  end

  // BitSlip Control
  phsaligner BITSLIP_CTRL (
      .rst       (RESET),
      .clk       (PCLK01x),

      .training  (TRAINING),
      .sdata     (RAWWORD),

      .bitslip   (BITSLIP),
      .flipgear  (FLIPGEAR),
      .psaligned (ALIGNED_o)
  );

  // GearBox
  assign RX_TOGGLE = RX_TOGGLE_q ^ FLIPGEAR_s;

  always_ff @(posedge PCLK02x) begin
    if (RESET == 1'b1) begin
      FLIPGEAR_s <= 1'b0;
    end else begin
      FLIPGEAR_s <= FLIPGEAR;
    end
  end

  always_ff @(posedge PCLK02x) begin
    if (RESET == 1'b1) begin
      RX_TOGGLE_q <= 1'b0;
    end else begin
      RX_TOGGLE_q <= ~RX_TOGGLE_q;
    end
  end

  always_ff @(posedge PCLK02x) begin
    if (RESET == 1'b1) begin
      RAWBYTE_q <= 5'b00000;
    end else begin
      RAWBYTE_q <= RAWBYTE;
    end
  end

  always_ff @(posedge PCLK02x) begin
    if (RESET == 1'b1) begin
      RAWWORD <= 10'b0000000000;
    end else begin
      if (RX_TOGGLE == 1'b1) begin
        RAWWORD <= {RAWBYTE_q, RAWBYTE};
      end
    end
  end

  // FIFO18
  FIFO18_s6 blockramgen_s6 (
      .rst    (RESET),
      .wr_clk (PCLK01x),
      .rd_clk (CLOCK),
      .din    (FIFO_DI),
      .wr_en  (FIFO_EN_d1),
      .rd_en  (FIFO_RDEN),
      .dout   (FIFO_DO),
      .full   (FIFO_FULL),
      .empty  (FIFO_EMPTY)
  );

  assign FIFO_DI[15:10] = 6'b000000;
  assign FIFO_DI[9:0]   = RAWWORD;
  assign FIFO_DATAOUT   = FIFO_DO[9:0];

  always_ff @(posedge PCLK01x) begin
    if (RESET == 1'b1) begin
      FIFO_EN_d0 <= 1'b0;
      FIFO_EN_d1 <= 1'b0;
    end else begin
      FIFO_EN_d0 <= FIFO_EN;
      FIFO_EN_d1 <= FIFO_EN_d0;
    end
  end

endmodule
