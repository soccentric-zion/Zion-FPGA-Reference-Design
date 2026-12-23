////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity iserdes_interface_s6
// (ip/onsemi_vita_cam/hdl/sv_forge/serdes_bridge_spartan6.sv)

module iserdes_interface_s6 (
    input  logic CLOCK,
    input  logic RESET,

    // serdes clock, directly connected to bondpads
    input  logic SCLKP,
    input  logic SCLKN,

    // serdes data, directly connected to bondpads
    input  logic [4:0] SDATAP,
    input  logic [4:0] SDATAN,

    // control
    input  logic ALIGN_START,
    input  logic FIFO_EN,
    input  logic [9:0] TRAINING,
    input  logic [9:0] MANUAL_TAP,

    // status
    output wire PLL_LOCKED,
    output logic ALIGN_BUSY,
    output logic ALIGNED,

    // parallel data out
    input  logic FIFO_RDEN,
    output logic FIFO_EMPTY,
    output wire [49:0] FIFO_DATAOUT
);

wire RXCLKINT;
wire RXCLK;

wire PLL_CLKFBOUT;
wire PLL_CLKOUT0;
wire PLL_CLKOUT1;
wire PLL_CLKOUT2;
wire PLL_LOCKED_i;

wire PCLK01x;
wire PCLK02x;
wire PCLK10x;
wire BUFPLL_LOCKED;

wire SERDES_STROBE;
wire SERDES_RESET;

wire [4:0] ALIGN_BUSY_i;
wire [4:0] ALIGNED_i;

wire [4:0] FIFO_EMPTY_i;

// Signal Assignment
assign PLL_LOCKED = PLL_LOCKED_i;
assign SERDES_RESET = ~BUFPLL_LOCKED;

// Electrical I/O Interface
IBUFDS #(
    .IOSTANDARD("TMDS_33"),
    .DIFF_TERM("FALSE")
) IBUFDS_RXCLK (
    .I(SCLKP),
    .IB(SCLKN),
    .O(RXCLKINT)
);

BUFIO2 #(
    .DIVIDE_BYPASS("TRUE"),
    .DIVIDE(1)
) BUFIO2_RXCLK (
    .I(RXCLKINT),
    .SERDESSTROBE(),
    .IOCLK(),
    .DIVCLK(RXCLK)
);

// PLL
PLL_BASE #(
    .CLKIN_PERIOD(5.0),
    .CLKFBOUT_MULT(2),         // DDR CLK
    .CLKOUT0_DIVIDE(1),        // 2x DDR CLK 10x CLKIN
    .CLKOUT1_DIVIDE(10),       // 5/ DDR CLK 1x CLKIN
    .CLKOUT2_DIVIDE(5),        // 2.5/ DDR CLK 2x CLKIN
    .COMPENSATION("INTERNAL")
) PLL_BASE_ISERDES (
    .CLKFBOUT(PLL_CLKFBOUT),
    .CLKOUT0(PLL_CLKOUT0),
    .CLKOUT1(PLL_CLKOUT1),
    .CLKOUT2(PLL_CLKOUT2),
    .CLKOUT3(),
    .CLKOUT4(),
    .CLKOUT5(),
    .LOCKED(PLL_LOCKED_i),
    .CLKFBIN(PLL_CLKFBOUT),
    .CLKIN(RXCLK),
    .RST(RESET)
);

// Clock Buffers
BUFG BUFG_PCLK01x (
    .I(PLL_CLKOUT1),
    .O(PCLK01x)
);

BUFG BUFG_PCLK02x (
    .I(PLL_CLKOUT2),
    .O(PCLK02x)
);

BUFPLL #(
    .DIVIDE(5)
) BUFPLL_PCLK10x (
    .PLLIN(PLL_CLKOUT0),
    .GCLK(PCLK02x),
    .LOCKED(PLL_LOCKED_i),
    .IOCLK(PCLK10x),
    .SERDESSTROBE(SERDES_STROBE),
    .LOCK(BUFPLL_LOCKED)
);

generate
    for (genvar i = 0; i < 5; i++) begin : SERDESPATHGEN
        iserdes_datadeser_s6 ISERDES_DATADESER_PATH (
            .RESET(SERDES_RESET),
            .CLOCK(CLOCK),

            .PCLK01x(PCLK01x),
            .PCLK02x(PCLK02x),
            .PCLK10x(PCLK10x),
            .STROBE(SERDES_STROBE),

            .SDATAP(SDATAP[i]),
            .SDATAN(SDATAN[i]),

            .ALIGN_START(ALIGN_START),
            .FIFO_EN(FIFO_EN),
            .TRAINING(TRAINING),
            .MANUAL_TAP(MANUAL_TAP),

            .ALIGN_BUSY(ALIGN_BUSY_i[i]),
            .ALIGNED(ALIGNED_i[i]),

            .FIFO_RDEN(FIFO_RDEN),
            .FIFO_EMPTY(FIFO_EMPTY_i[i]),
            .FIFO_DATAOUT(FIFO_DATAOUT[((i * 10) + 9) : (i * 10)])
        );
    end
endgenerate

always_comb begin : align_busy_comb
    logic TEMP;
    TEMP = 1'b0;
    for (int i = 0; i < 5; i++) begin
        TEMP = TEMP | ALIGN_BUSY_i[i];
    end
    ALIGN_BUSY = TEMP;
end

always_comb begin : aligned_comb
    logic TEMP;
    TEMP = 1'b1;
    for (int i = 0; i < 5; i++) begin
        TEMP = TEMP & ALIGNED_i[i];
    end
    ALIGNED = TEMP;
end

always_comb begin : fifo_empty_comb
    logic TEMP;
    TEMP = 1'b0;
    for (int i = 0; i < 5; i++) begin
        TEMP = TEMP | FIFO_EMPTY_i[i];
    end
    FIFO_EMPTY = TEMP;
end

endmodule
