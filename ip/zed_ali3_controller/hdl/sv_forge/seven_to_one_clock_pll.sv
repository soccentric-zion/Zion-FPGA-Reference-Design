////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module clock_generator_pll_7_to_1_diff_sdr #(
    parameter string  TX_CLOCK            = "BUFIO",  // Parameter to set transmission clock buffer type, BUFIO, BUF_H, BUF_G
    parameter string  PIXEL_CLOCK         = "BUF_R",  // Parameter to set final clock buffer type, BUF_R, BUF_H, BUF_G
    parameter integer PIXEL_CLOCK_D       = 1,        // Divider used to synthesize pixel clock from clock input
    parameter integer PIXEL_CLOCK_M       = 1,        // Multiplier used to synthesize pixel clock from clock input
    parameter real    PIXEL_CLOCK_D_REAL  = 1.000,    // Divider used to synthesize pixel clock from clock input
    parameter real    PIXEL_CLOCK_M_REAL  = 1.000,    // Multiplier used to synthesize pixel clock from clock input
    parameter bit     USE_PLL             = 1'b0,     // Parameter to enable PLL use rather than MMCM use, note, PLL does not support BUFIO and BUFR
    parameter real    CLKIN_PERIOD        = 6.000,    // clock period (ns) of input clock on clkin
    parameter bit     DIFF_TERM           = 1'b1      // Enable or disable internal differential termination
) (
    input  logic reset,     // reset (active high)
    input  logic clkin,     // single ended clock input
    output logic txclk,     // CLK for serdes
    output logic txclk_div, // CLKDIV for serdes, and gearbox output = pixel clock / 2
    output logic mmcm_lckd  // Locked output from MMCM
);

    logic clkint;
    logic dummy;
    logic mmcmout_x7;
    logic mmcmout_x1;

    assign clkint = clkin;

    generate
        if (USE_PLL == 1'b0) begin : loop8  // use an MMCM
            MMCM_ADV #(
                .BANDWIDTH         ("OPTIMIZED"),                  // "high", "low" or "optimized"
                .CLKFBOUT_MULT_F   (7.000 * PIXEL_CLOCK_M_REAL),   // multiplication factor for all output clocks
                .CLKFBOUT_PHASE    (0.0),                          // phase shift (degrees) of all output clocks
                .CLKIN1_PERIOD     (CLKIN_PERIOD),                 // clock period (ns) of input clock on clkin1
                .CLKIN2_PERIOD     (CLKIN_PERIOD),                 // clock period (ns) of input clock on clkin2
                .CLKOUT0_DIVIDE_F  (1.000 * PIXEL_CLOCK_D_REAL),   // division factor for clkout0 (1 to 128)
                .CLKOUT0_DUTY_CYCLE(0.5),                          // duty cycle for clkout0 (0.01 to 0.99)
                .CLKOUT0_PHASE     (0.0),                          // phase shift (degrees) for clkout0 (0.0 to 360.0)
                .CLKOUT1_DIVIDE    (7 * PIXEL_CLOCK_D),            // division factor for clkout1 (1 to 128)
                .CLKOUT1_DUTY_CYCLE(0.5),                          // duty cycle for clkout1 (0.01 to 0.99)
                .CLKOUT1_PHASE     (0.0),                          // phase shift (degrees) for clkout1 (0.0 to 360.0)
                .CLKOUT2_DIVIDE    (7 * PIXEL_CLOCK_D),            // division factor for clkout2 (1 to 128)
                .CLKOUT2_DUTY_CYCLE(0.5),                          // duty cycle for clkout2 (0.01 to 0.99)
                .CLKOUT2_PHASE     (0.0),                          // phase shift (degrees) for clkout2 (0.0 to 360.0)
                .CLKOUT3_DIVIDE    (8),                            // division factor for clkout3 (1 to 128)
                .CLKOUT3_DUTY_CYCLE(0.5),                          // duty cycle for clkout3 (0.01 to 0.99)
                .CLKOUT3_PHASE     (0.0),                          // phase shift (degrees) for clkout3 (0.0 to 360.0)
                .CLKOUT4_DIVIDE    (8),                            // division factor for clkout4 (1 to 128)
                .CLKOUT4_DUTY_CYCLE(0.5),                          // duty cycle for clkout4 (0.01 to 0.99)
                .CLKOUT4_PHASE     (0.0),                          // phase shift (degrees) for clkout4 (0.0 to 360.0)
                .CLKOUT5_DIVIDE    (8),                            // division factor for clkout5 (1 to 128)
                .CLKOUT5_DUTY_CYCLE(0.5),                          // duty cycle for clkout5 (0.01 to 0.99)
                .CLKOUT5_PHASE     (0.0),                          // phase shift (degrees) for clkout5 (0.0 to 360.0)
                .COMPENSATION      ("ZHOLD"),                      // "SYSTEM_SYNCHRONOUS", "SOURCE_SYNCHRONOUS", "INTERNAL", "EXTERNAL", "DCM2MMCM", "MMCM2DCM"
                .DIVCLK_DIVIDE     (1)                             // division factor for all clocks (1 to 52)
            ) tx_mmcm_adv_inst (
                .CLKFBOUT    (dummy),              // general output feedback signal
                .CLKFBOUTB   (),
                .CLKFBSTOPPED(),
                .CLKINSTOPPED(),
                .CLKOUT0     (mmcmout_x7),         // x7 clock for transmitter
                .CLKOUT0B    (),
                .CLKOUT1     (),
                .CLKOUT1B    (),
                .CLKOUT2     (mmcmout_x1),         // x1 clock for BUFG
                .CLKOUT2B    (),
                .CLKOUT3     (),                   // x2 clock for BUFG
                .CLKOUT3B    (),
                .CLKOUT4     (),                   // one of six general clock output signals
                .CLKOUT5     (),                   // one of six general clock output signals
                .DO          (),                   // dynamic reconfig data output (16-bits)
                .DRDY        (),                   // dynamic reconfig ready output
                .PSDONE      (),
                .PSCLK       (1'b0),
                .PSEN        (1'b0),
                .PSINCDEC    (1'b0),
                .PWRDWN      (1'b0),
                .LOCKED      (mmcm_lckd),          // active high mmcm lock signal
                .CLKFBIN     (dummy),              // clock feedback input
                .CLKIN1      (clkint),             // primary clock input
                .CLKIN2      (1'b0),               // secondary clock input
                .CLKINSEL    (1'b1),               // selects '1' = clkin1, '0' = clkin2
                .DADDR       (7'b0000000),         // dynamic reconfig address input (7-bits)
                .DCLK        (1'b0),               // dynamic reconfig clock input
                .DEN         (1'b0),               // dynamic reconfig enable input
                .DI          (16'b0000000000000000), // dynamic reconfig data input (16-bits)
                .DWE         (1'b0),               // dynamic reconfig write enable input
                .RST         (reset)               // asynchronous mmcm reset
            );

            if (PIXEL_CLOCK == "BUF_G") begin : loop6
                BUFG bufg_mmcm_x1 (
                    .I(mmcmout_x1),
                    .O(txclk_div)
                );
            end

            if (PIXEL_CLOCK == "BUF_R") begin : loop6a
                BUFR #(
                    .BUFR_DIVIDE("1"),
                    .SIM_DEVICE ("7SERIES")
                ) bufr_mmcm_x1 (
                    .I  (mmcmout_x1),
                    .CE (1'b1),
                    .O  (txclk_div),
                    .CLR(1'b0)
                );
            end

            if (PIXEL_CLOCK == "BUF_H") begin : loop6b
                BUFH bufh_mmcm_x1 (
                    .I(mmcmout_x1),
                    .O(txclk_div)
                );
            end

            if (TX_CLOCK == "BUF_G") begin : loop9
                BUFG bufg_mmcm_xn (
                    .I(mmcmout_x7),
                    .O(txclk)
                );
            end

            if (TX_CLOCK == "BUFIO") begin : loop9a
                BUFIO bufio_mmcm_xn (
                    .I(mmcmout_x7),
                    .O(txclk)
                );
            end

            if (TX_CLOCK == "BUF_H") begin : loop9b
                BUFH bufh_mmcm_xn (
                    .I(mmcmout_x7),
                    .O(txclk)
                );
            end
        end

        if (USE_PLL == 1'b1) begin : loop2  // use an MMCM
            PLLE2_ADV #(
                .BANDWIDTH         ("OPTIMIZED"),
                .CLKFBOUT_MULT     (7 * PIXEL_CLOCK_M),
                .CLKFBOUT_PHASE    (0.0),
                .CLKIN1_PERIOD     (CLKIN_PERIOD),
                .CLKIN2_PERIOD     (CLKIN_PERIOD),
                .CLKOUT0_DIVIDE    (1 * PIXEL_CLOCK_D),
                .CLKOUT0_DUTY_CYCLE(0.5),
                .CLKOUT0_PHASE     (0.0),
                .CLKOUT1_DIVIDE    (7 * PIXEL_CLOCK_D),
                .CLKOUT1_DUTY_CYCLE(0.5),
                .CLKOUT1_PHASE     (0.0),
                .CLKOUT2_DIVIDE    (7 * PIXEL_CLOCK_D),
                .CLKOUT2_DUTY_CYCLE(0.5),
                .CLKOUT2_PHASE     (0.0),
                .CLKOUT3_DIVIDE    (7),
                .CLKOUT3_DUTY_CYCLE(0.5),
                .CLKOUT3_PHASE     (0.0),
                .CLKOUT4_DIVIDE    (7),
                .CLKOUT4_DUTY_CYCLE(0.5),
                .CLKOUT4_PHASE     (0.0),
                .CLKOUT5_DIVIDE    (7),
                .CLKOUT5_DUTY_CYCLE(0.5),
                .CLKOUT5_PHASE     (0.0),
                .COMPENSATION      ("ZHOLD"),
                .DIVCLK_DIVIDE     (1),
                .REF_JITTER1       (0.100)
            ) rx_mmcm_adv_inst (
                .CLKFBOUT(dummy),
                .CLKOUT0 (mmcmout_x7),
                .CLKOUT1 (),
                .CLKOUT2 (mmcmout_x1),
                .CLKOUT3 (),
                .CLKOUT4 (),
                .CLKOUT5 (),
                .DO      (),
                .DRDY    (),
                .PWRDWN  (1'b0),
                .LOCKED  (mmcm_lckd),
                .CLKFBIN (dummy),
                .CLKIN1  (clkint),
                .CLKIN2  (1'b0),
                .CLKINSEL(1'b1),
                .DADDR   (7'b0000000),
                .DCLK    (1'b0),
                .DEN     (1'b0),
                .DI      (16'h0000),
                .DWE     (1'b0),
                .RST     (reset)
            );

            if (PIXEL_CLOCK == "BUF_G") begin : loop4
                BUFG bufg_pll_x1 (
                    .I(mmcmout_x1),
                    .O(txclk_div)
                );
            end

            if (PIXEL_CLOCK == "BUF_R") begin : loop4a
                BUFR #(
                    .BUFR_DIVIDE("1"),
                    .SIM_DEVICE ("7SERIES")
                ) bufr_pll_x1 (
                    .I  (mmcmout_x1),
                    .CE (1'b1),
                    .O  (txclk_div),
                    .CLR(1'b0)
                );
            end

            if (PIXEL_CLOCK == "BUF_H") begin : loop4b
                BUFH bufh_pll_x1 (
                    .I(mmcmout_x1),
                    .O(txclk_div)
                );
            end

            if (TX_CLOCK == "BUF_G") begin : loop10
                BUFG bufg_pll_xn (
                    .I(mmcmout_x7),
                    .O(txclk)
                );
            end

            if (TX_CLOCK == "BUFIO") begin : loop10a
                BUFIO bufio_pll_xn (
                    .I(mmcmout_x7),
                    .O(txclk)
                );
            end

            if (TX_CLOCK == "BUF_H") begin : loop10b
                BUFH bufh_pll_xn (
                    .I(mmcmout_x7),
                    .O(txclk)
                );
            end
        end
    endgenerate

endmodule
