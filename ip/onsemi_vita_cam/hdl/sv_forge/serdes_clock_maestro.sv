////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity iserdes_clocks
// (ip/onsemi_vita_cam/hdl/sv_forge/serdes_clock_maestro.sv)

module iserdes_clocks #(
    parameter integer SIMULATION           = 0,
    parameter integer DATAWIDTH            = 10,
    parameter string  DATA_RATE            = "DDR",
    parameter integer CLKSPEED             = 50,
    parameter string  C_FAMILY             = "virtex5",
    parameter bit     DIFF_TERM            = 1'b1,
    parameter bit     USE_INPLL            = 1'b1,
    parameter bit     USE_OUTPLL           = 1'b1,
    parameter bit     USE_HS_EXT_CLK_IN    = 1'b0,
    parameter bit     USE_LS_EXT_CLK_IN    = 1'b0,
    parameter bit     USE_DIFF_HS_CLK_IN   = 1'b0,
    parameter bit     USE_DIFF_LS_CLK_IN   = 1'b0,
    parameter bit     USE_HS_REGIONAL_CLK  = 1'b0,
    parameter bit     USE_LS_REGIONAL_CLK  = 1'b0,
    parameter bit     USE_HS_EXT_CLK_OUT   = 1'b0,
    parameter bit     USE_LS_EXT_CLK_OUT   = 1'b0,
    parameter bit     USE_DIFF_HS_CLK_OUT  = 1'b0,
    parameter bit     USE_DIFF_LS_CLK_OUT  = 1'b0
) (
    input  logic        CLOCK,
    input  logic        RESET,

    output logic        CLK_RDY,
    output logic [15:0] CLK_STATUS,
    input  logic        EN_LS_CLK_OUT,
    input  logic        EN_HS_CLK_OUT,

    output logic        CLK_DIV_RESET,

    output logic        CLK,
    output logic        CLKb,
    output logic        CLKDIV,

    output logic        LS_OUT_CLK,
    output logic        LS_OUT_CLKb,

    output logic        HS_OUT_CLK,
    output logic        HS_OUT_CLKb,

    input  logic        LS_IN_CLK,
    input  logic        LS_IN_CLKb,

    input  logic        HS_IN_CLK,
    input  logic        HS_IN_CLKb
);

  // --------------------------------------------------------------------------
  // Functions
  // --------------------------------------------------------------------------
  function automatic integer calcoutplldivider(
      input integer DATAWIDTH,
      input string  DATA_RATE,
      input integer CLKSPEED
  );
    integer res;
    integer a;
    begin
      res = 1;
      a   = 1;
      a   = 1000 / CLKSPEED;

      if (DATA_RATE == "SDR") begin
        res = a / DATAWIDTH;
      end else begin
        res = a / (DATAWIDTH / 2);
      end

      return res;
    end
  endfunction

  function automatic integer calcoutpllmultiplier(
      input integer DATAWIDTH,
      input string  DATA_RATE,
      input integer CLKSPEED
  );
    integer res;
    begin
      res = 1;
      res = 1000 / CLKSPEED;

      if (DATA_RATE == "SDR") begin
        res = res / DATAWIDTH;
      end else begin
        res = res / (DATAWIDTH / 2);
      end

      if (DATA_RATE == "SDR") begin
        res = res * DATAWIDTH;
      end else begin
        res = res * (DATAWIDTH / 2);
      end

      return res;
    end
  endfunction

  function automatic integer calcclockmultiplier(
      input integer DATAWIDTH,
      input string  DATA_RATE,
      input integer CLKSPEED
  );
    integer res;
    begin
      res = 0;

      if (DATA_RATE == "SDR") begin
        res = DATAWIDTH;
      end else begin
        res = DATAWIDTH / 2;
      end

      return res;
    end
  endfunction

  function automatic bit checkBUFRdividable(
      input integer clockmultiplier
  );
    bit res;
    begin
      res = 1'b0;

      if ((clockmultiplier == 2) ||
          (clockmultiplier == 3) ||
          (clockmultiplier == 4) ||
          (clockmultiplier == 5) ||
          (clockmultiplier == 6) ||
          (clockmultiplier == 7) ||
          (clockmultiplier == 8)) begin
        res = 1'b1;
      end else begin
        res = 1'b0;
      end

      return res;
    end
  endfunction

  function automatic real calcperiod(
      input integer CLKSPEED,
      input integer MULTIPLIER
  );
    real res;
    begin
      res = 0.0;
      res = 1000.0 / real'(CLKSPEED * MULTIPLIER);
      return res;
    end
  endfunction

  function automatic logic [23:0] setlocktime(
      input bit     USECLKFX,
      input bit     USEPLL,
      input integer SIMULATION,
      input integer CLKSPEED
  );
    logic [23:0] res;
    begin
      res = 24'h000000;

      if (SIMULATION > 0) begin
        res = 24'h000080;
      end else begin
        if (USEPLL == 1'b1) begin
          res = 24'(CLKSPEED * 100);
        end else if (USECLKFX == 1'b1) begin
          res = 24'(CLKSPEED * 10000);
        end else begin
          res = 24'(150000);
        end
      end

      return res;
    end
  endfunction

  function automatic integer calcinpllmultiplier(
      input integer CLKSPEED
  );
    integer res;
    begin
      res = 1;

      if (CLKSPEED > 500) begin
        res = 1;
      end else if (CLKSPEED > 250) begin
        res = 2;
      end else if (CLKSPEED > 125) begin
        res = 4;
      end else begin
        res = 8;
      end

      return res;
    end
  endfunction

  // --------------------------------------------------------------------------
  // Constants
  // --------------------------------------------------------------------------
  localparam integer clockmultiplier  = calcclockmultiplier(DATAWIDTH, DATA_RATE, CLKSPEED);
  localparam bit     BUFR_dividable   = checkBUFRdividable(clockmultiplier);
  localparam integer inpllmultiplier  = calcinpllmultiplier(CLKSPEED * clockmultiplier);
  localparam integer outpllmultiplier = calcoutpllmultiplier(DATAWIDTH, DATA_RATE, CLKSPEED);
  localparam integer outplldivider    = calcoutplldivider(DATAWIDTH, DATA_RATE, CLKSPEED);

  localparam logic        zero         = 1'b0;
  localparam logic        one          = 1'b1;
  localparam logic [31:0] zeros        = 32'h00000000;
  localparam logic [31:0] ones         = 32'hFFFFFFFF;
  localparam logic [23:0] LockTimeMULT = setlocktime(1'b1, USE_OUTPLL, SIMULATION, CLKSPEED);
  localparam logic [23:0] LockTimeDIV  = setlocktime(1'b0, USE_INPLL,  SIMULATION, CLKSPEED);
  localparam logic [23:0] ResetTime    = 24'h000100;

  // --------------------------------------------------------------------------
  // Signals
  // --------------------------------------------------------------------------
  typedef enum logic [3:0] {
    Idle         = 4'd0,
    AssertReset1 = 4'd1,
    WaitLocked1  = 4'd2,
    CheckLocked1 = 4'd3,
    AssertReset2 = 4'd4,
    WaitLocked2  = 4'd5,
    CheckLocked2 = 4'd6,
    AssertReset3 = 4'd7,
    WaitLocked3  = 4'd8,
    CheckLocked3 = 4'd9
  } lockedmonitorstatetp;

  lockedmonitorstatetp lockedmonitorstate;

  logic [23:0] Cntr;

  logic dcm_mult_gen = 1'b0;
  logic dcm_div_gen  = 1'b0;

  wire lsoutclk;
  wire lsoddroutclk;

  wire hsinclk;
  wire lsinclk;

  wire lsdcmmultclk;
  wire hsdcmmultclk;
  wire hsoddroutclk;

  wire clk_tmp;

  wire        MULT_CLK0;
  wire        MULT_CLK180;
  wire        MULT_CLK270;
  wire        MULT_CLK2X;
  wire        MULT_CLK2X180;
  wire        MULT_CLK90;
  wire        MULT_CLKDV;
  wire        MULT_CLKFX;
  wire        MULT_CLKFX180;
  wire        MULT_LOCKED;
  wire        MULT_CLKFB;
  wire        MULT_CLKIN;
  logic       MULT_RST;
  wire [15:0] MULT_DO;

  wire        DIV_CLK0;
  wire        DIV_CLK180;
  wire        DIV_CLK270;
  wire        DIV_CLK2X;
  wire        DIV_CLK2X180;
  wire        DIV_CLK90;
  wire        DIV_CLKDV;
  wire        DIV_CLKFX;
  wire        DIV_CLKFX180;
  wire        DIV_LOCKED;
  wire        DIV_CLKFB;
  wire        DIV_CLKIN;
  logic       DIV_RST;
  wire [15:0] DIV_DO;
  // only for PLL
  wire        DIV_PLLFBI;
  wire        DIV_PLLFBO;

  logic LOCKED;

  logic dividable_s = BUFR_dividable;
  wire  CLK_LOW;

  // lock signals AND'ed with DRP DO(1)
  wire multiplier_lock;
  wire divider_lock;

  (* equivalent_register_removal = "no", syn_preserve = 1, shreg_extract = "no" *)
  logic divider_lock_r;
  (* equivalent_register_removal = "no", syn_preserve = 1, shreg_extract = "no" *)
  logic divider_lock_r2;

  // outputs of reset sequencer
  logic multiplier_status;
  logic divider_status;

  // --------------------------------------------------------------------------
  // Status assignment
  // --------------------------------------------------------------------------
  assign CLK_STATUS[7]    = 1'b0;
  assign CLK_STATUS[6]    = multiplier_lock;
  assign CLK_STATUS[5]    = MULT_LOCKED;
  assign CLK_STATUS[4:1]  = MULT_DO[3:0];
  assign CLK_STATUS[0]    = multiplier_status;

  assign CLK_STATUS[15]   = 1'b0;
  assign CLK_STATUS[14]   = divider_lock;
  assign CLK_STATUS[13]   = DIV_LOCKED;
  assign CLK_STATUS[12:9] = DIV_DO[3:0];
  assign CLK_STATUS[8]    = divider_status;

  // --------------------------------------------------------------------------
  // Multiplier clock generation
  // --------------------------------------------------------------------------
  if (USE_HS_EXT_CLK_OUT == 1'b1 || USE_HS_EXT_CLK_IN == 1'b0) begin

    if (C_FAMILY == "virtex5") begin

      if (USE_OUTPLL == 1'b0) begin

        DCM_ADV #(
            .CLKDV_DIVIDE        (2.0),
            .CLKFX_DIVIDE        (1),
            .CLKFX_MULTIPLY      (clockmultiplier),
            .CLKIN_DIVIDE_BY_2   ("FALSE"),
            .CLKIN_PERIOD        (calcperiod(CLKSPEED, 1)),
            .CLKOUT_PHASE_SHIFT  ("NONE"),
            .CLK_FEEDBACK        ("1X"),
            .DCM_AUTOCALIBRATION ("TRUE"),
            .DCM_PERFORMANCE_MODE("MAX_SPEED"),
            .DESKEW_ADJUST       ("SYSTEM_SYNCHRONOUS"),
            .DFS_FREQUENCY_MODE  ("HIGH"),
            .DLL_FREQUENCY_MODE  ("LOW"),
            .DUTY_CYCLE_CORRECTION("TRUE"),
            .FACTORY_JF          (16'hF0F0),
            .PHASE_SHIFT         (0),
            .SIM_DEVICE          (C_FAMILY),
            .STARTUP_WAIT        ("FALSE")
        ) DCM_ADV_inst (
            .CLK0    (MULT_CLK0),
            .CLK180  (MULT_CLK180),
            .CLK270  (MULT_CLK270),
            .CLK2X   (MULT_CLK2X),
            .CLK2X180(MULT_CLK2X180),
            .CLK90   (MULT_CLK90),
            .CLKDV   (MULT_CLKDV),
            .CLKFX   (MULT_CLKFX),
            .CLKFX180(MULT_CLKFX180),
            .DO      (MULT_DO),
            .DRDY    (),
            .LOCKED  (MULT_LOCKED),
            .PSDONE  (),
            .CLKFB   (MULT_CLKFB),
            .CLKIN   (MULT_CLKIN),
            .DADDR   (zeros[6:0]),
            .DCLK    (CLOCK),
            .DEN     (zero),
            .DI      (zeros[15:0]),
            .DWE     (zero),
            .PSCLK   (zero),
            .PSEN    (zero),
            .PSINCDEC(zero),
            .RST     (MULT_RST)
        );

        assign multiplier_lock = MULT_LOCKED & ~MULT_DO[1];

      end

      if (USE_OUTPLL == 1'b1) begin

        PLL_ADV #(
            .BANDWIDTH          ("OPTIMIZED"),
            .CLKIN1_PERIOD      (calcperiod(CLKSPEED, 1)),
            .CLKIN2_PERIOD      (10.000),
            .CLKOUT0_DIVIDE     (outplldivider),
            .CLKOUT0_PHASE      (0.000),
            .CLKOUT0_DUTY_CYCLE (0.500),
            .COMPENSATION       ("SYSTEM_SYNCHRONOUS"),
            .DIVCLK_DIVIDE      (1),
            .CLKFBOUT_MULT      (outpllmultiplier),
            .CLKFBOUT_PHASE     (0.0),
            .REF_JITTER         (0.005000)
        ) PLL_ADV_INST (
            .CLKFBIN   (MULT_CLKFB),
            .CLKINSEL  (one),
            .CLKIN1    (MULT_CLKIN),
            .CLKIN2    (zero),
            .DADDR     (zeros[4:0]),
            .DCLK      (CLOCK),
            .DEN       (zero),
            .DI        (zeros[15:0]),
            .DWE       (zero),
            .REL       (zero),
            .RST       (MULT_RST),
            .CLKFBDCM  (),
            .CLKFBOUT  (MULT_CLK0),
            .CLKOUTDCM0(),
            .CLKOUTDCM1(),
            .CLKOUTDCM2(),
            .CLKOUTDCM3(),
            .CLKOUTDCM4(),
            .CLKOUTDCM5(),
            .CLKOUT0   (MULT_CLKFX),
            .CLKOUT1   (),
            .CLKOUT2   (),
            .CLKOUT3   (),
            .CLKOUT4   (),
            .CLKOUT5   (),
            .DO        (MULT_DO),
            .DRDY      (),
            .LOCKED    (MULT_LOCKED)
        );

        assign MULT_CLK180   = 1'b0;
        assign MULT_CLK270   = 1'b0;
        assign MULT_CLK2X    = 1'b0;
        assign MULT_CLK2X180 = 1'b0;
        assign MULT_CLK90    = 1'b0;
        assign MULT_CLKDV    = 1'b0;
        assign MULT_CLKFX180 = 1'b0;

        assign multiplier_lock = MULT_LOCKED;

      end

    end

    if ((C_FAMILY == "virtex6") || (C_FAMILY == "kintex7") ||
                                    (C_FAMILY == "zynq")    || (C_FAMILY == "artix7")  ||
                                    (C_FAMILY == "virtex7")) begin

      MMCM_ADV #(
          .BANDWIDTH           ("OPTIMIZED"),
          .CLKOUT4_CASCADE     ("FALSE"),
          .CLOCK_HOLD          ("FALSE"),
          .COMPENSATION        ("ZHOLD"),
          .STARTUP_WAIT        ("FALSE"),
          .DIVCLK_DIVIDE       (1),
          .CLKFBOUT_MULT_F     (10.000),
          .CLKFBOUT_PHASE      (0.000),
          .CLKFBOUT_USE_FINE_PS("FALSE"),
          .CLKOUT0_DIVIDE_F    (1.000),
          .CLKOUT0_PHASE       (0.000),
          .CLKOUT0_DUTY_CYCLE  (0.500),
          .CLKOUT0_USE_FINE_PS ("FALSE"),
          .CLKIN1_PERIOD       (calcperiod(CLKSPEED, 1)),
          .REF_JITTER1         (0.005000)
      ) mmcm_adv_inst (
          .CLKFBOUT     (MULT_CLK0),
          .CLKFBOUTB    (),
          .CLKOUT0      (MULT_CLKFX),
          .CLKOUT0B     (),
          .CLKOUT1      (),
          .CLKOUT1B     (),
          .CLKOUT2      (),
          .CLKOUT2B     (),
          .CLKOUT3      (),
          .CLKOUT3B     (),
          .CLKOUT4      (),
          .CLKOUT5      (),
          .CLKOUT6      (),
          .CLKFBIN      (MULT_CLKFB),
          .CLKIN1       (MULT_CLKIN),
          .CLKIN2       (1'b0),
          .CLKINSEL     (1'b1),
          .DADDR        (7'h00),
          .DCLK         (1'b0),
          .DEN          (1'b0),
          .DI           (16'h0000),
          .DO           (),
          .DRDY         (),
          .DWE          (1'b0),
          .PSCLK        (1'b0),
          .PSEN         (1'b0),
          .PSINCDEC     (1'b0),
          .PSDONE       (),
          .LOCKED       (MULT_LOCKED),
          .CLKINSTOPPED (),
          .CLKFBSTOPPED (),
          .PWRDWN       (1'b0),
          .RST          (MULT_RST)
      );

      assign MULT_CLK180   = 1'b0;
      assign MULT_CLK270   = 1'b0;
      assign MULT_CLK2X    = 1'b0;
      assign MULT_CLK2X180 = 1'b0;
      assign MULT_CLK90    = 1'b0;
      assign MULT_CLKDV    = 1'b0;
      assign MULT_CLKFX180 = 1'b0;

      assign multiplier_lock = MULT_LOCKED;

    end

    // necessary BUFG instantiations
    BUFG mult_feedback_BUFG_inst (
        .O(MULT_CLKFB),
        .I(MULT_CLK0)
    );

    BUFGMUX_CTRL LSoutput_BUFGMUX_inst (
        .O (lsdcmmultclk),
        .I0(MULT_CLK0),
        .I1(CLK_LOW),
        .S (EN_LS_CLK_OUT)
    );

    BUFGMUX_CTRL HSoutput_BUFGMUX_inst (
        .O (hsdcmmultclk),
        .I0(MULT_CLKFX),
        .I1(CLK_LOW),
        .S (EN_HS_CLK_OUT)
    );

    assign lsoutclk   = lsdcmmultclk;
    assign MULT_CLKIN = CLOCK;
    assign CLK_LOW    = 1'b0;

  end

  if (USE_HS_EXT_CLK_OUT == 1'b0) begin

    BUFGMUX_CTRL LSoutput_BUFGMUX_inst (
        .O (lsoutclk),
        .I0(CLOCK),
        .I1(CLK_LOW),
        .S (EN_LS_CLK_OUT)
    );

    assign CLK_LOW        = 1'b0;
    assign lsdcmmultclk   = 1'b0;
    assign hsdcmmultclk   = 1'b0;
    assign multiplier_lock = 1'b1;
    assign MULT_LOCKED    = 1'b1;
    assign MULT_DO        = 16'h0000;

  end

  // --------------------------------------------------------------------------
  // Divider clock generation
  // --------------------------------------------------------------------------
  if (((USE_HS_EXT_CLK_IN == 1'b1) && (USE_HS_REGIONAL_CLK == 1'b0)) ||
                            ((BUFR_dividable == 1'b0) && (USE_HS_EXT_CLK_IN == 1'b1) &&
                             (USE_HS_REGIONAL_CLK == 1'b1))) begin

    if (C_FAMILY == "virtex5") begin

      if (USE_INPLL == 1'b1) begin

        PLL_ADV #(
            .BANDWIDTH          ("OPTIMIZED"),
            .CLKIN1_PERIOD      (calcperiod(CLKSPEED, clockmultiplier)),
            .CLKIN2_PERIOD      (10.000),
            .CLKOUT0_DIVIDE     (clockmultiplier * inpllmultiplier),
            .CLKOUT0_PHASE      (0.000),
            .CLKOUT0_DUTY_CYCLE (0.500),
            .CLKOUT1_DIVIDE     (inpllmultiplier),
            .CLKOUT1_PHASE      (0.000),
            .CLKOUT1_DUTY_CYCLE (0.500),
            .COMPENSATION       ("SOURCE_SYNCHRONOUS"),
            .DIVCLK_DIVIDE      (1),
            .CLKFBOUT_MULT      (inpllmultiplier),
            .CLKFBOUT_PHASE     (0.0),
            .REF_JITTER         (0.005000)
        ) PLL_ADV_INST (
            .CLKFBIN   (DIV_PLLFBO),
            .CLKINSEL  (one),
            .CLKIN1    (DIV_CLKIN),
            .CLKIN2    (zero),
            .DADDR     (zeros[4:0]),
            .DCLK      (CLOCK),
            .DEN       (zero),
            .DI        (zeros[15:0]),
            .DWE       (zero),
            .REL       (zero),
            .RST       (DIV_RST),
            .CLKFBDCM  (),
            .CLKFBOUT  (DIV_PLLFBI),
            .CLKOUTDCM0(),
            .CLKOUTDCM1(),
            .CLKOUTDCM2(),
            .CLKOUTDCM3(),
            .CLKOUTDCM4(),
            .CLKOUTDCM5(),
            .CLKOUT0   (DIV_CLKDV),
            .CLKOUT1   (DIV_CLK0),
            .CLKOUT2   (),
            .CLKOUT3   (),
            .CLKOUT4   (),
            .CLKOUT5   (),
            .DO        (DIV_DO),
            .DRDY      (),
            .LOCKED    (DIV_LOCKED)
        );

        assign DIV_CLKIN     = hsinclk;
        assign divider_lock  = DIV_LOCKED;
        assign CLK_DIV_RESET = ~DIV_LOCKED;

        BUFG div_PLLfeedback_BUFG_inst (
            .O(DIV_PLLFBO),
            .I(DIV_PLLFBI)
        );

      end

      if (USE_INPLL == 1'b0) begin

        DCM_ADV #(
            .CLKDV_DIVIDE        (real'(clockmultiplier)),
            .CLKFX_DIVIDE        (1),
            .CLKFX_MULTIPLY      (2),
            .CLKIN_DIVIDE_BY_2   ("FALSE"),
            .CLKIN_PERIOD        (calcperiod(CLKSPEED, clockmultiplier)),
            .CLKOUT_PHASE_SHIFT  ("NONE"),
            .CLK_FEEDBACK        ("1X"),
            .DCM_AUTOCALIBRATION ("TRUE"),
            .DCM_PERFORMANCE_MODE("MAX_SPEED"),
            .DESKEW_ADJUST       ("SOURCE_SYNCHRONOUS"),
            .DFS_FREQUENCY_MODE  ("HIGH"),
            .DLL_FREQUENCY_MODE  ("HIGH"),
            .DUTY_CYCLE_CORRECTION("TRUE"),
            .FACTORY_JF          (16'hF0F0),
            .PHASE_SHIFT         (0),
            .SIM_DEVICE          (C_FAMILY),
            .STARTUP_WAIT        ("FALSE")
        ) DCM_ADV_inst (
            .CLK0    (DIV_CLK0),
            .CLK180  (DIV_CLK180),
            .CLK270  (DIV_CLK270),
            .CLK2X   (DIV_CLK2X),
            .CLK2X180(DIV_CLK2X180),
            .CLK90   (DIV_CLK90),
            .CLKDV   (DIV_CLKDV),
            .CLKFX   (DIV_CLKFX),
            .CLKFX180(DIV_CLKFX180),
            .DO      (DIV_DO),
            .DRDY    (),
            .LOCKED  (DIV_LOCKED),
            .PSDONE  (),
            .CLKFB   (DIV_CLKFB),
            .CLKIN   (DIV_CLKIN),
            .DADDR   (zeros[6:0]),
            .DCLK    (CLOCK),
            .DEN     (zero),
            .DI      (zeros[15:0]),
            .DWE     (zero),
            .PSCLK   (zero),
            .PSEN    (zero),
            .PSINCDEC(zero),
            .RST     (DIV_RST)
        );

        assign DIV_CLKIN     = hsinclk;
        assign divider_lock  = DIV_LOCKED & ~DIV_DO[1];
        assign CLK_DIV_RESET = ~DIV_LOCKED & DIV_DO[1];

      end

    end

    if ((C_FAMILY == "virtex6") || (C_FAMILY == "kintex7") ||
                                 (C_FAMILY == "zynq")    || (C_FAMILY == "artix7")  ||
                                 (C_FAMILY == "virtex7")) begin

      MMCM_ADV #(
          .BANDWIDTH           ("OPTIMIZED"),
          .CLKOUT4_CASCADE     ("FALSE"),
          .CLOCK_HOLD          ("FALSE"),
          .COMPENSATION        ("ZHOLD"),
          .STARTUP_WAIT        ("FALSE"),
          .DIVCLK_DIVIDE       (5),
          .CLKFBOUT_MULT_F     (5.0 * real'(inpllmultiplier)),
          .CLKFBOUT_PHASE      (0.000),
          .CLKFBOUT_USE_FINE_PS("FALSE"),
          .CLKOUT0_DIVIDE_F    (real'(clockmultiplier) * real'(inpllmultiplier)),
          .CLKOUT0_PHASE       (0.000),
          .CLKOUT0_DUTY_CYCLE  (0.500),
          .CLKOUT0_USE_FINE_PS ("FALSE"),
          .CLKOUT1_DIVIDE      (inpllmultiplier),
          .CLKOUT1_PHASE       (0.000),
          .CLKOUT1_DUTY_CYCLE  (0.500),
          .CLKOUT1_USE_FINE_PS ("FALSE"),
          .CLKIN1_PERIOD       (calcperiod(CLKSPEED, clockmultiplier)),
          .REF_JITTER1         (0.005000),
          .CLKIN2_PERIOD       (calcperiod(CLKSPEED, clockmultiplier)),
          .REF_JITTER2         (0.005000)
      ) mmcm_adv_inst (
          .CLKFBOUT     (DIV_PLLFBI),
          .CLKFBOUTB    (),
          .CLKOUT0      (DIV_CLKDV),
          .CLKOUT0B     (),
          .CLKOUT1      (DIV_CLK0),
          .CLKOUT1B     (),
          .CLKOUT2      (),
          .CLKOUT2B     (),
          .CLKOUT3      (),
          .CLKOUT3B     (),
          .CLKOUT4      (),
          .CLKOUT5      (),
          .CLKOUT6      (),
          .CLKFBIN      (DIV_PLLFBO),
          .CLKIN1       (DIV_CLKIN),
          .CLKIN2       (DIV_CLKIN),
          .CLKINSEL     (1'b1),
          .DADDR        (7'h00),
          .DCLK         (CLOCK),
          .DEN          (1'b0),
          .DI           (16'h0000),
          .DO           (DIV_DO),
          .DRDY         (),
          .DWE          (1'b0),
          .PSCLK        (1'b0),
          .PSEN         (1'b0),
          .PSINCDEC     (1'b0),
          .PSDONE       (),
          .LOCKED       (DIV_LOCKED),
          .CLKINSTOPPED (),
          .CLKFBSTOPPED (),
          .PWRDWN       (1'b0),
          .RST          (DIV_RST)
      );

      assign DIV_CLKIN     = hsinclk;
      assign divider_lock  = DIV_LOCKED;
      assign CLK_DIV_RESET = ~DIV_LOCKED;

      BUFG div_PLLfeedback_BUFG_inst (
          .O(DIV_PLLFBO),
          .I(DIV_PLLFBI)
      );

    end

    BUFG div_feedback_BUFG_inst (
        .O(DIV_CLKFB),
        .I(DIV_CLK0)
    );

    BUFG LS_Input_BUFG_inst (
        .O(lsinclk),
        .I(DIV_CLKDV)
    );

  end

  if ((USE_HS_EXT_CLK_IN == 1'b0) ||
                                   (USE_LS_EXT_CLK_IN == 1'b1) ||
                                   ((BUFR_dividable == 1'b1) && (USE_LS_REGIONAL_CLK == 1'b1)) ||
                                   ((USE_HS_REGIONAL_CLK == 1'b1) && (BUFR_dividable == 1'b1))) begin

    assign DIV_LOCKED    = 1'b1;
    assign divider_lock  = 1'b1;
    assign DIV_DO        = 16'h0000;
    assign CLK_DIV_RESET = RESET;

  end

  // --------------------------------------------------------------------------
  // Clocks out
  // --------------------------------------------------------------------------
  if (USE_HS_EXT_CLK_OUT == 1'b1) begin

    ODDR #(
        .DDR_CLK_EDGE("OPPOSITE_EDGE"),
        .INIT        (1'b0),
        .SRTYPE      ("SYNC")
    ) DataSampleClk (
        .Q (hsoddroutclk),
        .C (hsdcmmultclk),
        .CE(1'b1),
        .D1(1'b1),
        .D2(1'b0),
        .R (1'b0),
        .S (1'b0)
    );

    if (USE_DIFF_HS_CLK_OUT == 1'b1) begin
      OBUFDS #(
          .IOSTANDARD("DEFAULT")
      ) hs_clk_out_obufds (
          .O (HS_OUT_CLK),
          .OB(HS_OUT_CLKb),
          .I (hsoddroutclk)
      );
    end

    if (USE_DIFF_HS_CLK_OUT == 1'b0) begin
      assign HS_OUT_CLK  = hsoddroutclk;
      assign HS_OUT_CLKb = 1'b0;
    end

  end

  if (USE_HS_EXT_CLK_OUT == 1'b0) begin
    assign HS_OUT_CLK  = 1'b0;
    assign HS_OUT_CLKb = 1'b0;
  end

  if (USE_LS_EXT_CLK_OUT == 1'b1) begin

    ODDR #(
        .DDR_CLK_EDGE("OPPOSITE_EDGE"),
        .INIT        (1'b0),
        .SRTYPE      ("SYNC")
    ) DataSampleClk (
        .Q (lsoddroutclk),
        .C (lsoutclk),
        .CE(1'b1),
        .D1(1'b1),
        .D2(1'b0),
        .R (1'b0),
        .S (1'b0)
    );

    if (USE_DIFF_LS_CLK_OUT == 1'b1) begin
      OBUFDS #(
          .IOSTANDARD("DEFAULT")
      ) ls_clk_out_obufds (
          .O (LS_OUT_CLK),
          .OB(LS_OUT_CLKb),
          .I (lsoddroutclk)
      );
    end

    if (USE_DIFF_LS_CLK_OUT == 1'b0) begin
      assign LS_OUT_CLK  = lsoddroutclk;
      assign LS_OUT_CLKb = 1'b0;
    end

  end

  if (USE_LS_EXT_CLK_OUT == 1'b0) begin
    assign LS_OUT_CLK  = 1'b0;
    assign LS_OUT_CLKb = 1'b0;
  end

  // --------------------------------------------------------------------------
  // Clocks in
  // --------------------------------------------------------------------------
  if (USE_HS_EXT_CLK_IN == 1'b1) begin

    if (USE_DIFF_HS_CLK_IN == 1'b1) begin
      IBUFDS #(
          .CAPACITANCE     ("DONT_CARE"),
          .DIFF_TERM       (DIFF_TERM ? "TRUE" : "FALSE"),
          .IBUF_DELAY_VALUE("0"),
          .IFD_DELAY_VALUE ("AUTO"),
          .IOSTANDARD      ("DEFAULT")
      ) IBUFDS_inst (
          .O (hsinclk),
          .I (HS_IN_CLK),
          .IB(HS_IN_CLKb)
      );
    end

    if (USE_DIFF_HS_CLK_IN == 1'b0) begin
      assign hsinclk = HS_IN_CLK;
    end

    if (USE_HS_REGIONAL_CLK == 1'b1) begin
      BUFIO BUFIO_regional_hs_clk_in (
          .O(clk_tmp),
          .I(hsinclk)
      );

      assign CLK  = clk_tmp;
      assign CLKb = clk_tmp;
    end

    if ((USE_LS_EXT_CLK_IN == 1'b0) && (USE_HS_REGIONAL_CLK == 1'b0)) begin
      assign CLK  = DIV_CLKFB;
      assign CLKb = DIV_CLKFB;
    end

  end

  if (USE_HS_EXT_CLK_IN == 1'b0) begin
    assign CLK     = hsdcmmultclk;
    assign CLKb    = ~hsdcmmultclk;
    assign hsinclk = hsdcmmultclk;
  end

  if (USE_LS_EXT_CLK_IN == 1'b1) begin

    if (USE_DIFF_LS_CLK_IN == 1'b1) begin
      IBUFDS #(
          .CAPACITANCE     ("DONT_CARE"),
          .DIFF_TERM       (DIFF_TERM ? "TRUE" : "FALSE"),
          .IBUF_DELAY_VALUE("0"),
          .IFD_DELAY_VALUE ("AUTO"),
          .IOSTANDARD      ("DEFAULT")
      ) IBUFDS_inst (
          .O (lsinclk),
          .I (LS_IN_CLK),
          .IB(LS_IN_CLKb)
      );
    end

    if (USE_DIFF_LS_CLK_IN == 1'b0) begin
      assign lsinclk = LS_IN_CLK;
    end

    if (USE_LS_REGIONAL_CLK == 1'b1) begin
      BUFR #(
          .BUFR_DIVIDE("BYPASS"),
          .SIM_DEVICE (C_FAMILY)
      ) BUFR_regional_hs_clk_in (
          .O (CLKDIV),
          .CE(one),
          .CLR(zero),
          .I (lsinclk)
      );
    end

    if (USE_LS_REGIONAL_CLK == 1'b0) begin
      BUFG BUFG_regional_hs_clk_in (
          .O(CLKDIV),
          .I(lsinclk)
      );
    end

  end

  if (USE_LS_EXT_CLK_IN == 1'b0) begin

    if (USE_HS_REGIONAL_CLK == 1'b1) begin

      if (clockmultiplier == 2) begin
        BUFR #(
            .BUFR_DIVIDE("2"),
            .SIM_DEVICE ("7series")
        ) BUFR_regional_hs_clk_in (
            .O (CLKDIV),
            .CE(one),
            .CLR(zero),
            .I (hsinclk)
        );
      end

      if (clockmultiplier == 3) begin
        BUFR #(
            .BUFR_DIVIDE("3"),
            .SIM_DEVICE ("7series")
        ) BUFR_regional_hs_clk_in (
            .O (CLKDIV),
            .CE(one),
            .CLR(zero),
            .I (hsinclk)
        );
      end

      if (clockmultiplier == 4) begin
        BUFR #(
            .BUFR_DIVIDE("4"),
            .SIM_DEVICE ("7series")
        ) BUFR_regional_hs_clk_in (
            .O (CLKDIV),
            .CE(one),
            .CLR(zero),
            .I (hsinclk)
        );
      end

      if (clockmultiplier == 5) begin
        BUFR #(
            .BUFR_DIVIDE("5"),
            .SIM_DEVICE ("7series")
        ) BUFR_regional_hs_clk_in (
            .O (CLKDIV),
            .CE(one),
            .CLR(zero),
            .I (hsinclk)
        );
      end

      if (clockmultiplier == 6) begin
        BUFR #(
            .BUFR_DIVIDE("6"),
            .SIM_DEVICE ("7series")
        ) BUFR_regional_hs_clk_in (
            .O (CLKDIV),
            .CE(one),
            .CLR(zero),
            .I (hsinclk)
        );
      end

      if (clockmultiplier == 7) begin
        BUFR #(
            .BUFR_DIVIDE("7"),
            .SIM_DEVICE ("7series")
        ) BUFR_regional_hs_clk_in (
            .O (CLKDIV),
            .CE(one),
            .CLR(zero),
            .I (hsinclk)
        );
      end

      if (clockmultiplier == 8) begin
        BUFR #(
            .BUFR_DIVIDE("8"),
            .SIM_DEVICE ("7series")
        ) BUFR_regional_hs_clk_in (
            .O (CLKDIV),
            .CE(one),
            .CLR(zero),
            .I (hsinclk)
        );
      end

      if (BUFR_dividable == 1'b0) begin
        assign CLKDIV = lsinclk;
      end

    end

    if (USE_HS_REGIONAL_CLK == 1'b0) begin
      assign CLKDIV = lsinclk;
    end

  end

  // --------------------------------------------------------------------------
  // Register process for divider lock
  // --------------------------------------------------------------------------
  always_ff @(posedge CLOCK or posedge RESET) begin
    if (RESET == 1'b1) begin
      divider_lock_r  <= 1'b0;
      divider_lock_r2 <= 1'b0;
    end else begin
      divider_lock_r  <= divider_lock;
      divider_lock_r2 <= divider_lock_r;
    end
  end

  // --------------------------------------------------------------------------
  // Locked monitor FSM
  // --------------------------------------------------------------------------
  always_ff @(posedge CLOCK or posedge RESET) begin
    if (RESET == 1'b1) begin
      MULT_RST           <= 1'b1;
      DIV_RST            <= 1'b1;
      LOCKED             <= 1'b0;
      multiplier_status  <= 1'b0;
      divider_status     <= 1'b0;
      CLK_RDY            <= 1'b0;
      Cntr               <= 24'hFFFFFF;
      lockedmonitorstate <= Idle;
    end else begin
      LOCKED  <= multiplier_status && divider_status;
      CLK_RDY <= LOCKED;

      case (lockedmonitorstate)
        Idle: begin
          Cntr <= ResetTime;
          if (multiplier_lock == 1'b0) begin
            multiplier_status  <= 1'b0;
            divider_status     <= 1'b0;
            MULT_RST           <= 1'b1;
            DIV_RST            <= 1'b1;
            lockedmonitorstate <= AssertReset1;
          end else if (divider_lock_r2 == 1'b0) begin
            divider_status     <= 1'b0;
            MULT_RST           <= 1'b0;
            DIV_RST            <= 1'b1;
            lockedmonitorstate <= AssertReset2;
          end else begin
            multiplier_status  <= 1'b1;
            divider_status     <= 1'b1;
            MULT_RST           <= 1'b0;
            DIV_RST            <= 1'b0;
          end
        end

        AssertReset1: begin
          if (Cntr[23] == 1'b1) begin
            MULT_RST           <= 1'b0;
            DIV_RST            <= 1'b1;
            Cntr               <= LockTimeMULT;
            lockedmonitorstate <= WaitLocked1;
          end else begin
            Cntr <= Cntr - 24'd1;
          end
        end

        WaitLocked1: begin
          if (Cntr[23] == 1'b1) begin
            MULT_RST           <= 1'b0;
            DIV_RST            <= 1'b1;
            lockedmonitorstate <= CheckLocked1;
          end else begin
            Cntr <= Cntr - 24'd1;
          end
        end

        CheckLocked1: begin
          if (multiplier_lock == 1'b1) begin
            multiplier_status  <= 1'b1;
            MULT_RST           <= 1'b0;
            DIV_RST            <= 1'b1;
            Cntr               <= ResetTime;
            lockedmonitorstate <= AssertReset2;
          end else begin
            MULT_RST           <= 1'b1;
            DIV_RST            <= 1'b1;
            Cntr               <= ResetTime;
            lockedmonitorstate <= AssertReset1;
          end
        end

        AssertReset2: begin
          if (Cntr[23] == 1'b1) begin
            MULT_RST           <= 1'b0;
            DIV_RST            <= 1'b0;
            Cntr               <= LockTimeDIV;
            lockedmonitorstate <= WaitLocked2;
          end else begin
            Cntr <= Cntr - 24'd1;
          end
        end

        WaitLocked2: begin
          if (Cntr[23] == 1'b1) begin
            MULT_RST           <= 1'b0;
            DIV_RST            <= 1'b0;
            lockedmonitorstate <= CheckLocked2;
          end else begin
            Cntr <= Cntr - 24'd1;
          end
        end

        CheckLocked2: begin
          if (divider_lock_r2 == 1'b1) begin
            DIV_RST            <= 1'b1;
            Cntr               <= ResetTime;
            lockedmonitorstate <= AssertReset3;
          end else begin
            if (multiplier_lock == 1'b0) begin
              multiplier_status  <= 1'b0;
              MULT_RST           <= 1'b1;
              DIV_RST            <= 1'b1;
              Cntr               <= ResetTime;
              lockedmonitorstate <= AssertReset1;
            end else begin
              MULT_RST           <= 1'b0;
              DIV_RST            <= 1'b1;
              Cntr               <= ResetTime;
              lockedmonitorstate <= AssertReset2;
            end
          end
        end

        AssertReset3: begin
          if (Cntr[23] == 1'b1) begin
            MULT_RST           <= 1'b0;
            DIV_RST            <= 1'b0;
            Cntr               <= LockTimeDIV;
            lockedmonitorstate <= WaitLocked3;
          end else begin
            Cntr <= Cntr - 24'd1;
          end
        end

        WaitLocked3: begin
          if (Cntr[23] == 1'b1) begin
            MULT_RST           <= 1'b0;
            DIV_RST            <= 1'b0;
            lockedmonitorstate <= CheckLocked3;
          end else begin
            Cntr <= Cntr - 24'd1;
          end
        end

        CheckLocked3: begin
          if (divider_lock_r2 == 1'b1) begin
            divider_status     <= 1'b1;
            lockedmonitorstate <= Idle;
          end else begin
            if (multiplier_lock == 1'b0) begin
              multiplier_status  <= 1'b0;
              MULT_RST           <= 1'b1;
              DIV_RST            <= 1'b1;
              Cntr               <= ResetTime;
              lockedmonitorstate <= AssertReset1;
            end else begin
              MULT_RST           <= 1'b0;
              DIV_RST            <= 1'b1;
              Cntr               <= ResetTime;
              lockedmonitorstate <= AssertReset2;
            end
          end
        end

        default: begin
          lockedmonitorstate <= Idle;
        end
      endcase
    end
  end

endmodule
