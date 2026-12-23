////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity iserdes_idelayctrl
// (ip/onsemi_vita_cam/hdl/sv_forge/serdes_delay_calibrator.sv)

module iserdes_idelayctrl #(
    parameter int NROF_DELAYCTRLS,
    parameter int IDELAYCLK_MULT,
    parameter int IDELAYCLK_DIV,
    parameter bit GENIDELAYCLK
) (
    input  logic CLOCK,
    input  logic RESET,
    input  logic CLK200,
    output logic idelay_ctrl_rdy
);

  localparam logic [NROF_DELAYCTRLS-1:0] ONES  = {NROF_DELAYCTRLS{1'b1}};
  localparam logic [15:0]                zeros = 16'h0000;
  localparam logic                       zero  = 1'b0;

  logic [NROF_DELAYCTRLS-1:0] idelay_ctrl_rdy_i;

  logic REF_CLK0;
  logic REF_CLK180;
  logic REF_CLK270;
  logic REF_CLK2X;
  logic REF_CLK2X180;
  logic REF_CLK90;
  logic REF_CLKDV;
  logic REF_CLKFX;
  logic REF_CLKFX180;

  logic REF_LOCKED;
  logic REF_CLKFB;
  logic REF_CLKIN;

  logic RESET_DELAYCTRL;

  logic REF_CLK;

  generate
    if (GENIDELAYCLK == 1'b1) begin : gen_own_clk
      // needs bufg on feedback & output
      BUFG ref_feedback_BUFG_inst (
          .O (REF_CLKFB),  // Clock buffer output
          .I (REF_CLK0)    // Clock buffer input
      );

      BUFG ref_out_BUFG_inst (
          .O (REF_CLK),  // Clock buffer output
          .I (REF_CLKFX) // Clock buffer input
      );

      assign REF_CLKIN = CLOCK;

      DCM_ADV #(
          .CLKDV_DIVIDE        (2.0),
          .CLKFX_DIVIDE        (IDELAYCLK_DIV),
          .CLKFX_MULTIPLY      (IDELAYCLK_MULT),
          .CLKIN_DIVIDE_BY_2   ("FALSE"),
          .CLKIN_PERIOD        (10.0),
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
          .SIM_DEVICE          ("VIRTEX5"),
          .STARTUP_WAIT        ("FALSE")
      ) DCM_ADV_inst (
          .CLK0    (REF_CLK0),             // 0 degree DCM CLK output
          .CLK180  (REF_CLK180),           // 180 degree DCM CLK output
          .CLK270  (REF_CLK270),           // 270 degree DCM CLK output
          .CLK2X   (REF_CLK2X),            // 2X DCM CLK output
          .CLK2X180(REF_CLK2X180),         // 2X, 180 degree DCM CLK out
          .CLK90   (REF_CLK90),            // 90 degree DCM CLK output
          .CLKDV   (REF_CLKDV),            // Divided DCM CLK out (CLKDV_DIVIDE)
          .CLKFX   (REF_CLKFX),            // DCM CLK synthesis out (M/D)
          .CLKFX180(REF_CLKFX180),         // 180 degree CLK synthesis out
          .DO      (),                     // 16-bit data output for Dynamic Reconfiguration Port (DRP)
          .DRDY    (),                     // Ready output signal from the DRP
          .LOCKED  (REF_LOCKED),           // DCM LOCK status output
          .PSDONE  (),                     // Dynamic phase adjust done output
          .CLKFB   (REF_CLKFB),            // DCM clock feedback
          .CLKIN   (REF_CLKIN),            // Clock input (from IBUFG, BUFG or DCM)
          .DADDR   (zeros[6:0]),           // 7-bit address for the DRP
          .DCLK    (zero),                 // Clock for the DRP
          .DEN     (zero),                 // Enable input for the DRP
          .DI      (zeros[15:0]),          // 16-bit data input for the DRP
          .DWE     (zero),                 // Active high allows for writing configuration memory
          .PSCLK   (zero),                 // Dynamic phase adjust clock input
          .PSEN    (zero),                 // Dynamic phase adjust enable input
          .PSINCDEC(zero),                 // Dynamic phase adjust increment/decrement
          .RST     (RESET)                 // DCM asynchronous reset input
      );

      assign RESET_DELAYCTRL = ~REF_LOCKED;
    end

    if (GENIDELAYCLK == 1'b0) begin : use_ext_clk
      assign RESET_DELAYCTRL = RESET;
      assign REF_CLK         = CLK200;
    end
  endgenerate

  genvar bnk_i;
  generate
    for (bnk_i = 0; bnk_i < NROF_DELAYCTRLS; bnk_i = bnk_i + 1) begin : IDELAYCTRL_INST
      IDELAYCTRL u_idelayctrl (
          .RDY    (idelay_ctrl_rdy_i[bnk_i]),
          .REFCLK (REF_CLK),
          .RST    (RESET_DELAYCTRL)
      );
    end
  endgenerate

  assign idelay_ctrl_rdy = (idelay_ctrl_rdy_i == ONES) ? 1'b1 : 1'b0;

endmodule
