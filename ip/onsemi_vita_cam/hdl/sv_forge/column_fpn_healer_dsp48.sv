////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity correct_column_fpn_prnu_dsp48e
// (ip/onsemi_vita_cam/hdl/sv_forge/column_fpn_healer_dsp48.sv)
//
// Column fixed-pattern-noise / photo-response-non-uniformity (FPN/PRNU)
// correction using DSP48E / DSP48A1 primitives.

module correct_column_fpn_prnu_dsp48e #(
    parameter int    NROF_DATACONN,
    parameter int    DATAWIDTH,
    parameter bit    ENABLECORRECT,
    parameter string C_FAMILY      = "virtex6"
) (
    // Control signals
    input  logic                                   CLOCK,
    input  logic                                   RESET,
    input  logic [((NROF_DATACONN*4*16)-1):0]      CorrectValues,

    input  logic [((NROF_DATACONN*DATAWIDTH)-1):0] WR_DATA_in,
    input  logic                                   WR_NEXT_in,
    input  logic                                   WR_FRAME_in,
    input  logic                                   WR_LINE_in,
    input  logic                                   WR_WINDOW_in,

    output logic [((NROF_DATACONN*DATAWIDTH)-1):0] WR_DATA_out,
    output logic                                   WR_NEXT_out,
    output logic                                   WR_FRAME_out,
    output logic                                   WR_LINE_out,
    output logic                                   WR_WINDOW_out,

    input  logic [4:0]                             VIDEO_SYNC_IN,
    output logic [4:0]                             VIDEO_SYNC_OUT
);

  // --------------------------------------------------------------------------
  // Constants
  // --------------------------------------------------------------------------
  localparam logic        zero            = 1'b0;
  localparam logic        one             = 1'b1;
  localparam logic [47:0] zeros           = 48'h000000000000;
  localparam logic [47:0] ones            = 48'hFFFFFFFFFFFF;
  localparam logic [3:0]  ALUMODE         = 4'b0001;
  localparam logic [6:0]  OPMODE          = 7'b0110101;
  localparam int          RST_SYNC_NUM    = 16;

  // --------------------------------------------------------------------------
  // Signals
  // --------------------------------------------------------------------------
  logic [7:0]  CorrectBlockOffset [NROF_DATACONN-1:0];
  logic [7:0]  CorrectBlockGain   [NROF_DATACONN-1:0];

  logic [15:0] RegArray           [(NROF_DATACONN*4)-1:0];

  logic [8:0]  DelayPipe          [3:0];

  logic [2:0]  index;

  logic [29:0] A                  [0:NROF_DATACONN-1];
  logic [17:0] B                  [0:NROF_DATACONN-1];
  logic [47:0] C                  [0:NROF_DATACONN-1];
  logic [47:0] P                  [0:NROF_DATACONN-1];

  logic [NROF_DATACONN-1:0] overflow;
  logic [NROF_DATACONN-1:0] underflow;

  logic [RST_SYNC_NUM-1:0] rstdsp_sync_r;
  logic                    rst_dsp;

  // --------------------------------------------------------------------------
  // No-correction passthrough
  // --------------------------------------------------------------------------
  generate
    if (ENABLECORRECT == 1'b0) begin : gen_no_correction

      assign WR_DATA_out   = WR_DATA_in;
      assign WR_NEXT_out   = WR_NEXT_in;
      assign WR_FRAME_out  = WR_FRAME_in;
      assign WR_LINE_out   = WR_LINE_in;
      assign WR_WINDOW_out = WR_WINDOW_in;

      assign VIDEO_SYNC_OUT = VIDEO_SYNC_IN;

    end

    // ------------------------------------------------------------------------
    // Correction datapath
    // ------------------------------------------------------------------------
    if (ENABLECORRECT == 1'b1) begin : gen_correction

      genvar i;
      genvar j;

      // Make register array more easily addressable
      for (i = 0; i <= ((NROF_DATACONN*4)-1); i = i + 1) begin : gen_array
        assign RegArray[i] = CorrectValues[(((i+1)*16)-1):(i*16)];
      end

      // implementing (A*B)+C
      for (i = 0; i <= (NROF_DATACONN-1); i = i + 1) begin : gen_correct_blocks

        // placed in low/LSB bits
        // A(i)(29 downto 0) <= "00000" & "000000000000000" & '0' & '1' &
        //                      CorrectBlockGain(i)(7 downto 0)
        // -- 30 bits total of which 25 LSB bits go to multiplier
        assign A[i] = {5'b00000, 15'b000000000000000, 1'b0, 1'b1,
                       CorrectBlockGain[i][7:0]};

        // B(i)(17 downto 0) <= zeros((16-DATAWIDTH) downto 0) & '0' &
        //                      WR_DATA_in((i*DATAWIDTH)+(DATAWIDTH-1) downto (i*DATAWIDTH))
        // -- 18 bits total, 1 bit sign, 10 bits padded with 7 0s
        assign B[i] = {zeros[(16-DATAWIDTH):0], 1'b0,
                       WR_DATA_in[((i*DATAWIDTH)+(DATAWIDTH-1)):(i*DATAWIDTH)]};

        // 48 bits total, 1 bit sign, 10 bits padded with 37 0s
        // C(i)(47) <= CorrectBlockOffset(i)(7); --sign bit
        assign C[i][47] = CorrectBlockOffset[i][7];

        for (j = (26-DATAWIDTH); j <= 46; j = j + 1) begin : gen_high_c_bits
          assign C[i][j] = CorrectBlockOffset[i][7]; // unused bits high
        end

        // C(i)(25-DATAWIDTH downto 18-DATAWIDTH) <= CorrectBlockOffset(i)(7 downto 0)
        assign C[i][(25-DATAWIDTH):(18-DATAWIDTH)] = CorrectBlockOffset[i][7:0];

        // C(i)(17-DATAWIDTH downto 0) <= zeros(17-DATAWIDTH downto 0)
        assign C[i][(17-DATAWIDTH):0] = zeros[(17-DATAWIDTH):0];

        // overflow/underflow detection and output extraction
        always_ff @(posedge CLOCK or posedge RESET) begin
          if (RESET == 1'b1) begin
            // no reset
          end else begin
            if (P[i][47] == 1'b1) begin // negative (= underflow)
              WR_DATA_out[((i*DATAWIDTH)+(DATAWIDTH-1)):(i*DATAWIDTH)]
                  <= {(DATAWIDTH){1'b0}};
            end else if (P[i][18] == 1'b1) begin // positive (= overflow)
              WR_DATA_out[((i*DATAWIDTH)+(DATAWIDTH-1)):(i*DATAWIDTH)]
                  <= {(DATAWIDTH){1'b1}};
            end else begin
              WR_DATA_out[((i*DATAWIDTH)+(DATAWIDTH-1)):(i*DATAWIDTH)]
                  <= P[i][17:(18-DATAWIDTH)];
            end
          end
        end

        // --------------------------------------------------------------------
        // Spartan-6 DSP48A1 primitive
        // --------------------------------------------------------------------
        if (C_FAMILY == "spartan6") begin : gen_correct_blocks_s6

          DSP48A1 #(
              .A0REG      (1),
              .A1REG      (1),
              .B0REG      (1),
              .B1REG      (1),
              .CARRYINREG (1),
              .CARRYINSEL ("OPMODE5"),
              .CARRYOUTREG(1),
              .CREG       (1),
              .DREG       (1),
              .MREG       (1),
              .OPMODEREG  (1),
              .PREG       (1),
              .RSTTYPE    ("SYNC")
          ) the_correct_block (
              .BCOUT     (),
              .CARRYOUT  (),
              .CARRYOUTF (),
              .M         (),
              .P         (P[i]),
              .PCOUT     (),

              .A         (A[i][17:0]),
              .B         (B[i]),
              .C         (C[i]),
              .CARRYIN   (zero),
              .CEA       (one),
              .CEB       (one),
              .CEC       (one),
              .CECARRYIN (one),
              .CED       (one),
              .CEM       (one),
              .CEOPMODE  (one),
              .CEP       (one),
              .CLK       (CLOCK),
              .D         (zeros[17:0]),
              .OPMODE    (8'h2D),
              .PCIN      (zeros[47:0]),
              .RSTA      (rst_dsp),
              .RSTB      (rst_dsp),
              .RSTC      (rst_dsp),
              .RSTCARRYIN(rst_dsp),
              .RSTD      (rst_dsp),
              .RSTM      (rst_dsp),
              .RSTOPMODE (rst_dsp),
              .RSTP      (rst_dsp)
          );

        end

        // --------------------------------------------------------------------
        // Virtex-5 / Virtex-6 DSP48E primitive
        // --------------------------------------------------------------------
        if (!(C_FAMILY == "spartan6")) begin : gen_correct_blocks_v5

          DSP48E #(
              .ACASCREG                        (0),
              .ALUMODEREG                      (0),
              .AREG                            (0),
              .AUTORESET_PATTERN_DETECT        ("FALSE"),
              .AUTORESET_PATTERN_DETECT_OPTINV ("MATCH"),
              .A_INPUT                         ("DIRECT"),
              .BCASCREG                        (2),
              .BREG                            (2),
              .B_INPUT                         ("DIRECT"),
              .CARRYINREG                      (1),
              .CARRYINSELREG                   (1),
              .CREG                            (1),
              .MASK                            (48'h3FFFFFFFFFFF),
              .MREG                            (1),
              .MULTCARRYINREG                  (0),
              .OPMODEREG                       (1),
              .PATTERN                         (48'h000000000000),
              .PREG                            (1),
              .SIM_MODE                        ("SAFE"),
              .SEL_MASK                        ("MASK"),
              .SEL_PATTERN                     ("PATTERN"),
              .SEL_ROUNDING_MASK               ("SEL_MASK"),
              .USE_MULT                        ("MULT_S"),
              .USE_PATTERN_DETECT              ("PATDET"),
              .USE_SIMD                        ("ONE48")
          ) the_correct_block (
              .ACOUT         (),              // 30-bit A port cascade output
              .BCOUT         (),              // 18-bit B port cascade output
              .CARRYCASCOUT  (),              // 1-bit cascade carry output
              .CARRYOUT      (),              // 4-bit carry output
              .MULTSIGNOUT   (),              // 1-bit multiplier sign cascade output
              .OVERFLOW      (overflow[i]),   // 1-bit overflow in add/acc output
              .P             (P[i]),          // 48-bit output
              .PATTERNBDETECT(),              // 1-bit active high pattern bar detect output
              .PATTERNDETECT (),              // 1-bit active high pattern detect output
              .PCOUT         (),              // 48-bit cascade output
              .UNDERFLOW     (underflow[i]),  // 1-bit active high underflow in add/acc output
              .A             (A[i]),          // 30-bit A data input
              .ACIN          (zeros[29:0]),   // 30-bit A cascade data input
              .ALUMODE       (ALUMODE),       // 4-bit ALU control input
              .B             (B[i]),          // 18-bit B data input
              .BCIN          (zeros[17:0]),   // 18-bit B cascade input
              .C             (C[i]),          // 48-bit C data input
              .CARRYCASCIN   (zero),          // 1-bit cascade carry input
              .CARRYIN       (ALUMODE[0]),    // 1-bit carry input signal
              .CARRYINSEL    (zeros[2:0]),    // 3-bit carry select input
              .CEA1          (one),           // 1-bit active high clock enable input for 1st stage A registers
              .CEA2          (one),           // 1-bit active high clock enable input for 2nd stage A registers
              .CEALUMODE     (one),           // 1-bit active high clock enable input for ALUMODE registers
              .CEB1          (one),           // 1-bit active high clock enable input for 1st stage B registers
              .CEB2          (one),           // 1-bit active high clock enable input for 2nd stage B registers
              .CEC           (one),           // 1-bit active high clock enable input for C registers
              .CECARRYIN     (one),           // 1-bit active high clock enable input for CARRYIN register
              .CECTRL        (one),           // 1-bit active high clock enable input for OPMODE and carry registers
              .CEM           (one),           // 1-bit active high clock enable input for multiplier registers
              .CEMULTCARRYIN (one),           // 1-bit active high clock enable for multiplier carry in register
              .CEP           (one),           // 1-bit active high clock enable input for P registers
              .CLK           (CLOCK),         // Clock input
              .MULTSIGNIN    (zero),          // 1-bit multiplier sign input
              .OPMODE        (OPMODE),        // 7-bit operation mode input
              .PCIN          (zeros[47:0]),   // 48-bit P cascade input
              .RSTA          (rst_dsp),       // 1-bit reset input for A pipeline registers
              .RSTALLCARRYIN (rst_dsp),       // 1-bit reset input for carry pipeline registers
              .RSTALUMODE    (rst_dsp),       // 1-bit reset input for ALUMODE pipeline registers
              .RSTB          (rst_dsp),       // 1-bit reset input for B pipeline registers
              .RSTC          (rst_dsp),       // 1-bit reset input for C pipeline registers
              .RSTCTRL       (rst_dsp),       // 1-bit reset input for OPMODE pipeline registers
              .RSTM          (rst_dsp),       // 1-bit reset input for multiplier registers
              .RSTP          (rst_dsp)        // 1-bit reset input for P pipeline registers
          );

        end

      end

      // ----------------------------------------------------------------------
      // Correction coefficient multiplexer / index generator
      // ----------------------------------------------------------------------
      integer idx_i;
      always_ff @(posedge CLOCK or posedge RESET) begin
        if (RESET == 1'b1) begin
          index <= 3'd3;

          for (idx_i = 0; idx_i <= (NROF_DATACONN-1); idx_i = idx_i + 1) begin
            CorrectBlockGain[idx_i]   <= 8'h00;
            CorrectBlockOffset[idx_i] <= 8'h00;
          end

        end else begin
          for (idx_i = 0; idx_i <= (NROF_DATACONN-1); idx_i = idx_i + 1) begin
            CorrectBlockGain[idx_i]   <= RegArray[idx_i+(index*NROF_DATACONN)][7:0];
            CorrectBlockOffset[idx_i] <= RegArray[idx_i+(index*NROF_DATACONN)][15:8];
          end

          if (WR_NEXT_in == 1'b1) begin
            if (WR_LINE_in == 1'b1) begin // start line, reset correction
              index <= 3'd0;
            end else begin
              if (index == 3'd3) begin
                index <= 3'd0;
              end else begin
                index <= index + 3'd1;
              end
            end
          end else begin
            // do nothing
          end
        end
      end

      // ----------------------------------------------------------------------
      // Valid / sideband delay pipeline
      // ----------------------------------------------------------------------
      integer dp_i;
      always_ff @(posedge CLOCK or posedge RESET) begin
        if (RESET == 1'b1) begin

          DelayPipe[0] <= 9'd0;
          DelayPipe[1] <= 9'd0;
          DelayPipe[2] <= 9'd0;
          DelayPipe[3] <= 9'd0;

          WR_NEXT_out   <= 1'b0;
          WR_FRAME_out  <= 1'b0;
          WR_LINE_out   <= 1'b0;
          WR_WINDOW_out <= 1'b0;

          VIDEO_SYNC_OUT <= 5'b00000;

        end else begin

          DelayPipe[0][0] <= WR_NEXT_in;
          DelayPipe[0][1] <= WR_FRAME_in;
          DelayPipe[0][2] <= WR_LINE_in;
          DelayPipe[0][3] <= WR_WINDOW_in;

          DelayPipe[0][8:4] <= VIDEO_SYNC_IN;

          for (dp_i = 0; dp_i <= 2; dp_i = dp_i + 1) begin
            DelayPipe[dp_i+1] <= DelayPipe[dp_i];
          end

          WR_NEXT_out   <= DelayPipe[3][0];
          WR_FRAME_out  <= DelayPipe[3][1];
          WR_LINE_out   <= DelayPipe[3][2];
          WR_WINDOW_out <= DelayPipe[3][3];

          VIDEO_SYNC_OUT <= DelayPipe[3][8:4];
        end
      end

    end
  endgenerate

  // --------------------------------------------------------------------------
  // DSP reset synchroniser (always active)
  // --------------------------------------------------------------------------
  always_ff @(posedge CLOCK or posedge RESET) begin
    if (RESET == 1'b1) begin
      rstdsp_sync_r <= {(RST_SYNC_NUM){1'b1}};
    end else begin
      rstdsp_sync_r <= {rstdsp_sync_r[(RST_SYNC_NUM-2):0], 1'b0};
    end
  end

  assign rst_dsp = rstdsp_sync_r[RST_SYNC_NUM-1];

endmodule
