////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity iserdes_core
// (ip/onsemi_vita_cam/hdl/sv_forge/serdes_heart.sv)

module iserdes_core #(
    parameter int    DATAWIDTH        = 10,       // can be 4, 6, 8 or 10 for DDR, can be 2, 3, 4, 5, 6, 7, or 8 for SDR.
    parameter string DATA_RATE        = "DDR",    // DDR/SDR
    parameter bit    DIFF_TERM        = 1'b1,
    parameter bit    USE_FIFO         = 1'b0,
    parameter bit    USE_BLOCKRAMFIFO = 1'b1,
    parameter bit    INVERT_OUTPUT    = 1'b0,
    parameter bit    INVERSE_BITORDER = 1'b0,
    parameter string C_FAMILY         = "virtex6"
) (
    input  logic                  CLOCK,                  // system clock, sync to local clock
    input  logic                  RESET,

    // Data IO
    // clk src can be internal or external
    input  logic                  CLK,                    // high speed serial clock, either internal/external source
    input  logic                  CLKb,                   // can come from DCM/PLL, IBUF, BUFIO

    input  logic                  CLKDIV,                 // parallel clock, derived from CLK using DCM/PLL or BUFR

    // differential data input -> from outside, necessary buffer is present in this file
    input  logic                  SDATAP,
    input  logic                  SDATAN,

    // Ctrl IO, all controls should run on CLKDIV/parallelclk
    input  logic                  IODELAY_ISERDES_RESET,

    // iodelay control
    input  logic                  IODELAY_INC,
    input  logic                  IODELAY_CE,

    // iserdes_nodelay control
    input  logic                  ISERDES_BITSLIP,
    output logic [DATAWIDTH-1:0]  ISERDES_DATAOUT,        // iserdes data, sync to clkdiv. can be used when fifo is not used

    // fifo control
    input  logic                  FIFO_RESET,
    // write side, sync to clkdiv
    input  logic                  FIFO_WREN,
    // read side
    input  logic                  FIFO_RDEN,
    (* S = "yes", keep = "yes" *)
    output logic                  FIFO_EMPTY,
    output logic [DATAWIDTH-1:0]  FIFO_DATAOUT
);

  localparam logic        zero  = 1'b0;
  localparam logic        one   = 1'b1;
  localparam logic [31:0] zeros = 32'h00000000;
  localparam string       DIFF_TERM_VALUE = DIFF_TERM ? "TRUE" : "FALSE";

  logic        SerialIn;
  logic        SerialIoDelayOut;

  logic        SHIFT_FROM_SLAVE1;
  logic        SHIFT_FROM_SLAVE2;

  logic        SHIFT_TO_SLAVE1;
  logic        SHIFT_TO_SLAVE2;

  logic [7:0]  MASTER_DATA;
  logic [7:0]  SLAVE_DATA;

  logic [DATAWIDTH-1:0] ISERDES_DATA;

  logic [15:0] DI;
  logic [15:0] DO;

  logic        CLKb_inv;
  logic        CLKDIVb_inv;

  (* S = "yes", keep = "yes" *)
  logic        FIFO_FULL;

  logic [4:0]  CNTVALUEOUT;

  assign CLKb_inv = ~CLKb;

  // differential buffer
  IBUFDS #(
      .CAPACITANCE      ("DONT_CARE"),   // "LOW", "NORMAL", "DONT_CARE" (Virtex-4 only)
      .DIFF_TERM        (DIFF_TERM_VALUE), // Differential Termination (Virtex-4/5, Spartan-3E/3A)
      .IBUF_DELAY_VALUE ("0"),           // Specify the amount of added input delay for buffer, "0"-"16" (Spartan-3E/3A only)
      .IFD_DELAY_VALUE  ("AUTO"),        // Specify the amount of added delay for input register, "AUTO", "0"-"8" (Spartan-3E/3A only)
      .IOSTANDARD       ("DEFAULT")
  ) IBUFDS_inst (
      .O  (SerialIn),   // Clock buffer output
      .I  (SDATAP),     // Diff_p clock buffer input (connect directly to top-level port)
      .IB (SDATAN)      // Diff_n clock buffer input (connect directly to top-level port)
  );

  generate
    if (C_FAMILY == "virtex5") begin : IODELAY_V5_GEN
      // iodelay
      IODELAY #(
          .DELAY_SRC             ("I"),
          // Specify which input port to be used
          // "I"=IDATAIN, "O"=ODATAIN, "DATAIN"=DATAIN, "IO"=Bi-directional
          .HIGH_PERFORMANCE_MODE ("TRUE"),
          // TRUE specifies lower jitter
          // at expense of more power
          .IDELAY_TYPE           ("VARIABLE"),
          // "DEFAULT", "FIXED" or "VARIABLE"
          .IDELAY_VALUE          (0),
          // 0 to 63 tap values
          .ODELAY_VALUE          (0),
          // 0 to 63 tap values
          .REFCLK_FREQUENCY      (200.0),
          // Frequency used for IDELAYCTRL
          // 175.0 to 225.0
          .SIGNAL_PATTERN        ("DATA")
          // Input signal type, "CLOCK" or "DATA"
      ) IODELAY_inst (
          .DATAOUT (SerialIoDelayOut),    // 1-bit delayed data output
          .C       (CLKDIV),              // 1-bit clock input
          .CE      (IODELAY_CE),          // 1-bit clock enable input
          .DATAIN  (zero),                // 1-bit internal data input
          .IDATAIN (SerialIn),            // 1-bit input data input (connect to port)
          .INC     (IODELAY_INC),         // 1-bit increment/decrement input
          .ODATAIN (zero),                // 1-bit output data input
          .RST     (IODELAY_ISERDES_RESET), // 1-bit active high, synch reset input
          .T       (one)                  // 1-bit 3-state control input
      );
    end

    if (C_FAMILY == "virtex6") begin : IODELAY_V6_GEN
      // iodelay
      IODELAYE1 #(
          .DELAY_SRC             ("I"),
          // Specify which input port to be used
          // "I"=IDATAIN, "O"=ODATAIN, "DATAIN"=DATAIN, "IO"=Bi-directional
          .HIGH_PERFORMANCE_MODE ("TRUE"),
          // TRUE specifies lower jitter
          // at expense of more power
          .IDELAY_TYPE           ("VARIABLE"),
          // "DEFAULT", "FIXED" or "VARIABLE"
          .IDELAY_VALUE          (0),
          // 0 to 63 tap values
          .ODELAY_VALUE          (0),
          // 0 to 63 tap values
          .REFCLK_FREQUENCY      (200.0),
          // Frequency used for IDELAYCTRL
          // 175.0 to 225.0
          .SIGNAL_PATTERN        ("DATA")
          // Input signal type, "CLOCK" or "DATA"
      ) IODELAYE1_inst (
          .DATAOUT    (SerialIoDelayOut),    // 1-bit delayed data output
          .C          (CLKDIV),              // 1-bit clock input
          .CE         (IODELAY_CE),          // 1-bit clock enable input
          .DATAIN     (zero),                // 1-bit internal data input
          .IDATAIN    (SerialIn),            // 1-bit input data input (connect to port)
          .INC        (IODELAY_INC),         // 1-bit increment/decrement input
          .ODATAIN    (zero),                // 1-bit output data input
          .RST        (IODELAY_ISERDES_RESET), // 1-bit active high, synch reset input
          .T          (one),                 // 1-bit 3-state control input
          .CINVCTRL   (1'b0),                // 1-bit input: Dynamic clock inversion input
          .CLKIN      (1'b0),                // 1-bit input: Clock delay input
          .CNTVALUEIN (5'b00000),            // 5-bit input: Counter value input
          .CNTVALUEOUT(CNTVALUEOUT)          // 5-bit output: Counter value output
      );
    end

    if ((C_FAMILY == "kintex7") || (C_FAMILY == "zynq") || (C_FAMILY == "artix7") || (C_FAMILY == "virtex7")) begin : IDELAY_K7_GEN
      // iodelay
      IDELAYE2 #(
          .CINVCTRL_SEL          ("FALSE"), // Dynamic clock inversion
          .DELAY_SRC             ("IDATAIN"),
          // Specify which input port to be used
          // "I"=IDATAIN, "O"=ODATAIN, "DATAIN"=DATAIN, "IO"=Bi-directional
          .HIGH_PERFORMANCE_MODE ("TRUE"),
          // TRUE specifies lower jitter
          // at expense of more power
          .IDELAY_TYPE           ("VARIABLE"),
          // "DEFAULT", "FIXED" or "VARIABLE"
          .IDELAY_VALUE          (0),
          // 0 to 63 tap values
          .ODELAY_VALUE          (0),
          // 0 to 63 tap values
          .PIPE_SEL              ("FALSE"),
          .REFCLK_FREQUENCY      (200.0),
          // Frequency used for IDELAYCTRL
          // 175.0 to 225.0
          .SIGNAL_PATTERN        ("DATA")
          // Input signal type, "CLOCK" or "DATA"
      ) IDELAYE2_inst (
          .CNTVALUEOUT (CNTVALUEOUT),
          .CINVCTRL    (1'b0),
          .CNTVALUEIN  (5'b00000),
          .LD          (IODELAY_ISERDES_RESET), // 1-bit, In VAR_LOAD mode, it loads the value of CNTVALUEIN.
          .LDPIPEEN    (1'b0),
          .DATAOUT     (SerialIoDelayOut),      // 1-bit delayed data output
          .C           (CLKDIV),                // 1-bit clock input
          .CE          (IODELAY_CE),            // 1-bit clock enable input
          .DATAIN      (zero),                  // 1-bit internal data input
          .IDATAIN     (SerialIn),              // 1-bit input data input (connect to port)
          .INC         (IODELAY_INC),           // 1-bit increment/decrement input
          .REGRST      (1'b0)                   // 1-bit active high, Reset for the pipeline register. Only used in VAR_LOAD_PIPE mode.
      );
    end

    // iserdes

    // datawidth
    // can be 4, 6, 8 or 10 for DDR, can be 2, 3, 4, 5, 6, 7, or 8 for SDR.

    if (C_FAMILY == "virtex5") begin : MASTER_ISERDES_V5_GEN
      ISERDES_NODELAY #(
          .BITSLIP_ENABLE ("TRUE"),
          .DATA_RATE      (DATA_RATE),
          .DATA_WIDTH     (DATAWIDTH),
          .INIT_Q1        (1'b0),
          .INIT_Q2        (1'b0),
          .INIT_Q3        (1'b0),
          .INIT_Q4        (1'b0),
          .INTERFACE_TYPE ("NETWORKING"),
          .NUM_CE         (2),
          .SERDES_MODE    ("MASTER")
      ) Master_iserdes (
          .BITSLIP   (ISERDES_BITSLIP),
          .CE1       (one),
          .CE2       (one),
          .CLK       (CLK),
          .CLKB      (CLKb_inv),
          .CLKDIV    (CLKDIV),
          .D         (SerialIoDelayOut),
          .OCLK      (zero),
          .RST       (IODELAY_ISERDES_RESET),
          .SHIFTIN1  (zero),
          .SHIFTIN2  (zero),
          .Q1        (MASTER_DATA[0]),
          .Q2        (MASTER_DATA[1]),
          .Q3        (MASTER_DATA[2]),
          .Q4        (MASTER_DATA[3]),
          .Q5        (MASTER_DATA[4]),
          .Q6        (MASTER_DATA[5]),
          .SHIFTOUT1 (SHIFT_TO_SLAVE1),
          .SHIFTOUT2 (SHIFT_TO_SLAVE2)
      );
      assign MASTER_DATA[6] = 1'b0;
      assign MASTER_DATA[7] = 1'b0;
    end

    if (C_FAMILY == "virtex6") begin : MASTER_ISERDES_V6_GEN
      ISERDESE1 #(
          .DATA_RATE         (DATA_RATE),
          .DATA_WIDTH        (DATAWIDTH),
          .INIT_Q1           (1'b0),
          .INIT_Q2           (1'b0),
          .INIT_Q3           (1'b0),
          .INIT_Q4           (1'b0),
          .INTERFACE_TYPE    ("NETWORKING"),
          .NUM_CE            (2),
          .SERDES_MODE       ("MASTER"),
          //
          .DYN_CLKDIV_INV_EN ("FALSE"), // Enable DYNCLKDIVINVSEL inversion (FALSE, TRUE)
          .DYN_CLK_INV_EN    ("FALSE"), // Enable DYNCLKINVSEL inversion (FALSE, TRUE)
          .IOBDELAY          ("IFD"),
          .OFB_USED          ("FALSE"),
          .SRVAL_Q1          (1'b0),
          .SRVAL_Q2          (1'b0),
          .SRVAL_Q3          (1'b0),
          .SRVAL_Q4          (1'b0)
      ) Master_iserdes (
          .BITSLIP     (ISERDES_BITSLIP),
          .CE1         (one),
          .CE2         (one),
          .CLK         (CLK),
          .CLKB        (CLKb_inv),
          .CLKDIV      (CLKDIV),
          .DDLY        (SerialIoDelayOut), // 1-bit input: Serial data from IDELAYE2
          .OCLK        (zero),
          .RST         (IODELAY_ISERDES_RESET),
          .SHIFTIN1    (zero),
          .SHIFTIN2    (zero),
          .Q1          (MASTER_DATA[0]),
          .Q2          (MASTER_DATA[1]),
          .Q3          (MASTER_DATA[2]),
          .Q4          (MASTER_DATA[3]),
          .Q5          (MASTER_DATA[4]),
          .Q6          (MASTER_DATA[5]),
          .SHIFTOUT1   (SHIFT_TO_SLAVE1),
          .SHIFTOUT2   (SHIFT_TO_SLAVE2),
          //
          .D           (1'b0),
          .O           (),
          .OFB         (1'b0), // 1-bit input: Data feedback from OSERDESE2
          // Dynamic Clock Inversions: 1-bit (each) input: Dynamic clock inv pins to switch clk polarity
          .DYNCLKDIVSEL(1'b0), // 1-bit input: Dynamic CLKDIV inversion
          .DYNCLKSEL   (1'b0)  // 1-bit input: Dynamic CLK/CLKB inversion
      );
      assign MASTER_DATA[6] = 1'b0;
      assign MASTER_DATA[7] = 1'b0;
    end

    if ((C_FAMILY == "kintex7") || (C_FAMILY == "zynq") || (C_FAMILY == "artix7") || (C_FAMILY == "virtex7")) begin : MASTER_ISERDES_K7_GEN
      ISERDESE2 #(
          .DATA_RATE         (DATA_RATE),
          .DATA_WIDTH        (DATAWIDTH),
          .INIT_Q1           (1'b0),
          .INIT_Q2           (1'b0),
          .INIT_Q3           (1'b0),
          .INIT_Q4           (1'b0),
          .INTERFACE_TYPE    ("NETWORKING"),
          .NUM_CE            (2),
          .SERDES_MODE       ("MASTER"),
          //
          .DYN_CLKDIV_INV_EN ("FALSE"), // Enable DYNCLKDIVINVSEL inversion (FALSE, TRUE)
          .DYN_CLK_INV_EN    ("FALSE"), // Enable DYNCLKINVSEL inversion (FALSE, TRUE)
          .IOBDELAY          ("IFD"),
          .OFB_USED          ("FALSE"),
          .SRVAL_Q1          (1'b0),
          .SRVAL_Q2          (1'b0),
          .SRVAL_Q3          (1'b0),
          .SRVAL_Q4          (1'b0)
      ) Master_iserdes (
          .BITSLIP     (ISERDES_BITSLIP),
          .CE1         (one),
          .CE2         (one),
          .CLK         (CLK),
          .CLKB        (CLKb_inv),
          .CLKDIV      (CLKDIV),
          .DDLY        (SerialIoDelayOut), // 1-bit input: Serial data from IDELAYE2
          .OCLK        (zero),
          .RST         (IODELAY_ISERDES_RESET),
          .SHIFTIN1    (zero),
          .SHIFTIN2    (zero),
          .Q1          (MASTER_DATA[0]),
          .Q2          (MASTER_DATA[1]),
          .Q3          (MASTER_DATA[2]),
          .Q4          (MASTER_DATA[3]),
          .Q5          (MASTER_DATA[4]),
          .Q6          (MASTER_DATA[5]),
          .Q7          (MASTER_DATA[6]),
          .Q8          (MASTER_DATA[7]),
          .SHIFTOUT1   (SHIFT_TO_SLAVE1),
          .SHIFTOUT2   (SHIFT_TO_SLAVE2),
          //
          .D           (1'b0),
          .O           (),
          .CLKDIVP     (1'b0), // 1-bit input: TBD
          .OFB         (1'b0), // 1-bit input: Data feedback from OSERDESE2
          .OCLKB       (1'b0), // 1-bit input: High speed negative edge output clock
          // Dynamic Clock Inversions: 1-bit (each) input: Dynamic clock inv pins to switch clk polarity
          .DYNCLKDIVSEL(1'b0), // 1-bit input: Dynamic CLKDIV inversion
          .DYNCLKSEL   (1'b0)  // 1-bit input: Dynamic CLK/CLKB inversion
      );
    end

    // dual serdes modules needed for widths of 8 and 10 in DDR mode, and 7 and 8 in SDR mode

    if (DATAWIDTH > 6) begin : Slave_iserdes_gen

      if ((C_FAMILY == "virtex5") || (C_FAMILY == "virtex6")) begin : SLAVE_ISERDES_V5_V6_REORDER

        if (INVERT_OUTPUT == 1'b0) begin : Normal_Output
          if (INVERSE_BITORDER == 1'b0) begin : Normal_order
            assign ISERDES_DATA[5:0] = MASTER_DATA[5:0];
            assign ISERDES_DATA[DATAWIDTH-1:6] = SLAVE_DATA[DATAWIDTH-5:2];
          end

          if (INVERSE_BITORDER == 1'b1) begin : Inverse_order
            for (genvar i = 0; i <= 5; i++) begin : gen_inverse_master
              assign ISERDES_DATA[(DATAWIDTH-1)-i] = MASTER_DATA[i];
            end
            for (genvar i = 6; i <= DATAWIDTH-1; i++) begin : gen_inverse_slave
              assign ISERDES_DATA[(DATAWIDTH-1)-i] = SLAVE_DATA[i-4];
            end
          end
        end

        if (INVERT_OUTPUT == 1'b1) begin : Inverse_Output
          if (INVERSE_BITORDER == 1'b0) begin : Normal_order
            assign ISERDES_DATA[5:0] = ~MASTER_DATA[5:0];
            assign ISERDES_DATA[DATAWIDTH-1:6] = ~SLAVE_DATA[DATAWIDTH-5:2];
          end

          if (INVERSE_BITORDER == 1'b1) begin : Inverse_order
            for (genvar i = 0; i <= 5; i++) begin : gen_inverse_master
              assign ISERDES_DATA[(DATAWIDTH-1)-i] = ~MASTER_DATA[i];
            end
            for (genvar i = 6; i <= DATAWIDTH-1; i++) begin : gen_inverse_slave
              assign ISERDES_DATA[(DATAWIDTH-1)-i] = ~SLAVE_DATA[i-4];
            end
          end
        end

      end

      if ((C_FAMILY == "kintex7") || (C_FAMILY == "zynq") || (C_FAMILY == "artix7") || (C_FAMILY == "virtex7")) begin : SLAVE_ISERDES_K7_REORDER

        if (INVERT_OUTPUT == 1'b0) begin : Normal_Output
          if (INVERSE_BITORDER == 1'b0) begin : Normal_order
            assign ISERDES_DATA[7:0] = MASTER_DATA[7:0];
            assign ISERDES_DATA[DATAWIDTH-1:8] = SLAVE_DATA[DATAWIDTH-7:2];
          end

          if (INVERSE_BITORDER == 1'b1) begin : Inverse_order
            for (genvar i = 0; i <= 7; i++) begin : gen_inverse_master
              assign ISERDES_DATA[(DATAWIDTH-1)-i] = MASTER_DATA[i];
            end
            for (genvar i = 8; i <= DATAWIDTH-1; i++) begin : gen_inverse_slave
              assign ISERDES_DATA[(DATAWIDTH-1)-i] = SLAVE_DATA[i-6];
            end
          end
        end

        if (INVERT_OUTPUT == 1'b1) begin : Inverse_Output
          if (INVERSE_BITORDER == 1'b0) begin : Normal_order
            assign ISERDES_DATA[7:0] = ~MASTER_DATA[7:0];
            assign ISERDES_DATA[DATAWIDTH-1:8] = ~SLAVE_DATA[DATAWIDTH-7:2];
          end

          if (INVERSE_BITORDER == 1'b1) begin : Inverse_order
            for (genvar i = 0; i <= 7; i++) begin : gen_inverse_master
              assign ISERDES_DATA[(DATAWIDTH-1)-i] = ~MASTER_DATA[i];
            end
            for (genvar i = 8; i <= DATAWIDTH-1; i++) begin : gen_inverse_slave
              assign ISERDES_DATA[(DATAWIDTH-1)-i] = ~SLAVE_DATA[i-6];
            end
          end
        end

      end

      if (C_FAMILY == "virtex5") begin : SLAVE_ISERDES_V5_GEN
        ISERDES_NODELAY #(
            .BITSLIP_ENABLE ("TRUE"),
            .DATA_RATE      (DATA_RATE),
            .DATA_WIDTH     (DATAWIDTH),
            .INIT_Q1        (1'b0),
            .INIT_Q2        (1'b0),
            .INIT_Q3        (1'b0),
            .INIT_Q4        (1'b0),
            .INTERFACE_TYPE ("NETWORKING"),
            .NUM_CE         (2),
            .SERDES_MODE    ("SLAVE")
        ) Slave_iserdes (
            .BITSLIP   (ISERDES_BITSLIP),
            .CE1       (one),
            .CE2       (one),
            .CLK       (CLK),
            .CLKB      (CLKb_inv),
            .CLKDIV    (CLKDIV),
            .D         (zero),
            .OCLK      (zero),
            .RST       (IODELAY_ISERDES_RESET),
            .SHIFTIN1  (SHIFT_TO_SLAVE1),
            .SHIFTIN2  (SHIFT_TO_SLAVE2),
            .Q1        (SLAVE_DATA[0]),
            .Q2        (SLAVE_DATA[1]),
            .Q3        (SLAVE_DATA[2]),
            .Q4        (SLAVE_DATA[3]),
            .Q5        (SLAVE_DATA[4]),
            .Q6        (SLAVE_DATA[5]),
            .SHIFTOUT1 (SHIFT_FROM_SLAVE1),
            .SHIFTOUT2 (SHIFT_FROM_SLAVE2)
        );
        assign SLAVE_DATA[6] = 1'b0;
        assign SLAVE_DATA[7] = 1'b0;
      end

      if (C_FAMILY == "virtex6") begin : SLAVE_ISERDES_V6_GEN
        ISERDESE1 #(
            .DATA_RATE         (DATA_RATE),
            .DATA_WIDTH        (DATAWIDTH),
            .INIT_Q1           (1'b0),
            .INIT_Q2           (1'b0),
            .INIT_Q3           (1'b0),
            .INIT_Q4           (1'b0),
            .INTERFACE_TYPE    ("NETWORKING"),
            .NUM_CE            (2),
            .SERDES_MODE       ("SLAVE"),
            //
            .DYN_CLKDIV_INV_EN ("FALSE"), // Enable DYNCLKDIVINVSEL inversion (FALSE, TRUE)
            .DYN_CLK_INV_EN    ("FALSE"), // Enable DYNCLKINVSEL inversion (FALSE, TRUE)
            .IOBDELAY          ("NONE"),
            .OFB_USED          ("FALSE"),
            .SRVAL_Q1          (1'b0),
            .SRVAL_Q2          (1'b0),
            .SRVAL_Q3          (1'b0),
            .SRVAL_Q4          (1'b0)
        ) Slave_iserdes (
            .BITSLIP     (ISERDES_BITSLIP),
            .CE1         (one),
            .CE2         (one),
            .CLK         (CLK),
            .CLKB        (CLKb_inv),
            .CLKDIV      (CLKDIV),
            .DDLY        (zero), // 1-bit input: Serial data from IDELAYE2
            .OCLK        (zero),
            .RST         (IODELAY_ISERDES_RESET),
            .SHIFTIN1    (SHIFT_TO_SLAVE1),
            .SHIFTIN2    (SHIFT_TO_SLAVE2),
            .Q1          (SLAVE_DATA[0]),
            .Q2          (SLAVE_DATA[1]),
            .Q3          (SLAVE_DATA[2]),
            .Q4          (SLAVE_DATA[3]),
            .Q5          (SLAVE_DATA[4]),
            .Q6          (SLAVE_DATA[5]),
            .SHIFTOUT1   (SHIFT_FROM_SLAVE1),
            .SHIFTOUT2   (SHIFT_FROM_SLAVE2),
            //
            .D           (1'b0),
            .O           (),
            .OFB         (1'b0), // 1-bit input: Data feedback from OSERDESE2
            // Dynamic Clock Inversions: 1-bit (each) input: Dynamic clock inv pins to switch clk polarity
            .DYNCLKDIVSEL(1'b0), // 1-bit input: Dynamic CLKDIV inversion
            .DYNCLKSEL   (1'b0)  // 1-bit input: Dynamic CLK/CLKB inversion
        );
        assign SLAVE_DATA[6] = 1'b0;
        assign SLAVE_DATA[7] = 1'b0;
      end

      if ((C_FAMILY == "kintex7") || (C_FAMILY == "zynq") || (C_FAMILY == "artix7") || (C_FAMILY == "virtex7")) begin : SLAVE_ISERDES_K7_GEN
        ISERDESE2 #(
            .DATA_RATE         (DATA_RATE),
            .DATA_WIDTH        (DATAWIDTH),
            .INIT_Q1           (1'b0),
            .INIT_Q2           (1'b0),
            .INIT_Q3           (1'b0),
            .INIT_Q4           (1'b0),
            .INTERFACE_TYPE    ("NETWORKING"),
            .NUM_CE            (2),
            .SERDES_MODE       ("SLAVE"),
            //
            .DYN_CLKDIV_INV_EN ("FALSE"), // Enable DYNCLKDIVINVSEL inversion (FALSE, TRUE)
            .DYN_CLK_INV_EN    ("FALSE"), // Enable DYNCLKINVSEL inversion (FALSE, TRUE)
            .IOBDELAY          ("NONE"),
            .OFB_USED          ("FALSE"),
            .SRVAL_Q1          (1'b0),
            .SRVAL_Q2          (1'b0),
            .SRVAL_Q3          (1'b0),
            .SRVAL_Q4          (1'b0)
        ) Slave_iserdes (
            .BITSLIP     (ISERDES_BITSLIP),
            .CE1         (one),
            .CE2         (one),
            .CLK         (CLK),
            .CLKB        (CLKb_inv),
            .CLKDIV      (CLKDIV),
            .DDLY        (zero), // 1-bit input: Serial data from IDELAYE2
            .OCLK        (zero),
            .RST         (IODELAY_ISERDES_RESET),
            .SHIFTIN1    (SHIFT_TO_SLAVE1),
            .SHIFTIN2    (SHIFT_TO_SLAVE2),
            .Q1          (SLAVE_DATA[0]),
            .Q2          (SLAVE_DATA[1]),
            .Q3          (SLAVE_DATA[2]),
            .Q4          (SLAVE_DATA[3]),
            .Q5          (SLAVE_DATA[4]),
            .Q6          (SLAVE_DATA[5]),
            .Q7          (SLAVE_DATA[6]),
            .Q8          (SLAVE_DATA[7]),
            .SHIFTOUT1   (SHIFT_FROM_SLAVE1),
            .SHIFTOUT2   (SHIFT_FROM_SLAVE2),
            //
            .D           (1'b0),
            .O           (),
            .CLKDIVP     (1'b0),
            .OFB         (1'b0), // 1-bit input: Data feedback from OSERDESE2
            .OCLKB       (1'b0), // 1-bit input: High speed negative edge output clock
            // Dynamic Clock Inversions: 1-bit (each) input: Dynamic clock inv pins to switch clk polarity
            .DYNCLKDIVSEL(1'b0), // 1-bit input: Dynamic CLKDIV inversion
            .DYNCLKSEL   (1'b0)  // 1-bit input: Dynamic CLK/CLKB inversion
        );
      end

    end

    if (DATAWIDTH <= 6) begin : Noslave_iserdes_gen

      if (INVERT_OUTPUT == 1'b0) begin : Normal_Output
        if (INVERSE_BITORDER == 1'b0) begin : Normal_order
          assign ISERDES_DATA[DATAWIDTH-1:0] = MASTER_DATA[DATAWIDTH-1:0];
        end

        if (INVERSE_BITORDER == 1'b1) begin : Inverse_order
          for (genvar i = 0; i <= DATAWIDTH-1; i++) begin : gen_inverse_master
            assign ISERDES_DATA[(DATAWIDTH-1)-i] = MASTER_DATA[i];
          end
        end
      end

      if (INVERT_OUTPUT == 1'b1) begin : Inverse_Output
        if (INVERSE_BITORDER == 1'b0) begin : Normal_order
          assign ISERDES_DATA[DATAWIDTH-1:0] = ~MASTER_DATA[DATAWIDTH-1:0];
        end

        if (INVERSE_BITORDER == 1'b1) begin : Inverse_order
          for (genvar i = 0; i <= DATAWIDTH-1; i++) begin : gen_inverse_master
            assign ISERDES_DATA[(DATAWIDTH-1)-i] = ~MASTER_DATA[i];
          end
        end
      end

      assign SHIFT_FROM_SLAVE1 = 1'b0;
      assign SHIFT_FROM_SLAVE2 = 1'b0;

    end

    // fifo
    if (USE_FIFO == 1'b1) begin : fifogen
      if (USE_BLOCKRAMFIFO == 1'b1) begin : blockramgen

        FIFO18 #(
            .ALMOST_FULL_OFFSET     (13'h0080), // Sets almost full threshold
            .ALMOST_EMPTY_OFFSET    (13'h0080), // Sets the almost empty threshold
            .DATA_WIDTH             (18),       // Sets data width to 4, 9, or 18
            .DO_REG                 (1),        // Enable output register ( 0 or 1), Must be 1 if the EN_SYN = FALSE
            .EN_SYN                 ("FALSE"),  // Specified FIFO as Asynchronous (FALSE) or
                                                // Synchronous (TRUE)
            .FIRST_WORD_FALL_THROUGH("FALSE"),  // Sets the FIFO FWFT to TRUE or FALSE
            .SIM_MODE               ("SAFE")
                                                // Simulation: "SAFE" vs "FAST", see "Synthesis and Simulation
                                                // Design Guide" for details
        ) FIFO18_inst (
            .ALMOSTEMPTY( ),               // 1-bit almost empty output flag
            .ALMOSTFULL ( ),               // 1-bit almost full output flag
            .DO         (DO),              // 16-bit data output
            .DOP        ( ),               // 2-bit parity data output
            .EMPTY      (FIFO_EMPTY),      // 1-bit empty output flag
            .FULL       (FIFO_FULL),       // 1-bit full output flag
            .RDCOUNT    ( ),               // 12-bit read count output
            .RDERR      ( ),               // 1-bit read error output
            .WRCOUNT    ( ),               // 12-bit write count output
            .WRERR      ( ),               // 1-bit write error
            .DI         (DI),              // 16-bit data input
            .DIP        (zeros[1:0]),      // 2-bit parity input
            .RDCLK      (CLOCK),           // 1-bit read clock input
            .RDEN       (FIFO_RDEN),       // 1-bit read enable input
            .RST        (FIFO_RESET),      // 1-bit reset input
            .WRCLK      (CLKDIV),          // 1-bit write clock input
            .WREN       (FIFO_WREN)        // 1-bit write enable input
        );

        assign DI[15:DATAWIDTH] = '0;
        assign DI[DATAWIDTH-1:0] = ISERDES_DATA;
        assign FIFO_DATAOUT = DO[DATAWIDTH-1:0];
      end

      if (USE_BLOCKRAMFIFO == 1'b0) begin : distramgen
        if (DATAWIDTH == 10) begin : gen_10bit_fifo
          iserdes_fifo_10_bit fifo_10bit (
              .rst    (FIFO_RESET),          // 1-bit reset input
              .wr_clk (CLKDIV),              // 1-bit write clock input
              .rd_clk (CLOCK),               // 1-bit read clock input
              .din    (DI[9:0]),             // data input
              .wr_en  (FIFO_WREN),           // 1-bit write enable input
              .rd_en  (FIFO_RDEN),           // 1-bit read enable input
              .dout   (FIFO_DATAOUT),        // data output
              .full   (FIFO_FULL),
              .empty  (FIFO_EMPTY)           // 1-bit empty output flag
          );
        end

        if (DATAWIDTH == 8) begin : gen_8bit_fifo
          iserdes_fifo_8_bit fifo_8bit (
              .rst    (FIFO_RESET),          // 1-bit reset input
              .wr_clk (CLKDIV),              // 1-bit write clock input
              .rd_clk (CLOCK),               // 1-bit read clock input
              .din    (DI[7:0]),             // data input
              .wr_en  (FIFO_WREN),           // 1-bit write enable input
              .rd_en  (FIFO_RDEN),           // 1-bit read enable input
              .dout   (FIFO_DATAOUT),        // data output
              .full   (FIFO_FULL),
              .empty  (FIFO_EMPTY)           // 1-bit empty output flag
          );
        end

        if (DATAWIDTH == 6) begin : gen_6bit_fifo
          iserdes_fifo_6_bit fifo_6bit (
              .rst    (FIFO_RESET),          // 1-bit reset input
              .wr_clk (CLKDIV),              // 1-bit write clock input
              .rd_clk (CLOCK),               // 1-bit read clock input
              .din    (DI[5:0]),             // data input
              .wr_en  (FIFO_WREN),           // 1-bit write enable input
              .rd_en  (FIFO_RDEN),           // 1-bit read enable input
              .dout   (FIFO_DATAOUT),        // data output
              .full   (FIFO_FULL),
              .empty  (FIFO_EMPTY)           // 1-bit empty output flag
          );
        end

        assign DI[15:DATAWIDTH] = '0;
        assign DI[DATAWIDTH-1:0] = ISERDES_DATA;
      end
    end

    if (USE_FIFO == 1'b0) begin : nofifogen
      assign FIFO_DATAOUT = ISERDES_DATA;
      assign FIFO_EMPTY = 1'b0;
    end
  endgenerate

  assign ISERDES_DATAOUT = ISERDES_DATA;

endmodule
