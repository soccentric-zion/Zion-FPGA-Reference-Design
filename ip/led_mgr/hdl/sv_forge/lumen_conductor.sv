////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////
// Module Name: led_mgr (lumen_conductor)
// Description: Faithful SystemVerilog translation of lumen_conductor.sv
////////////////////////////////////////////////////////////////////////////////

module led_mgr (
    input  logic        clk_in,
    input  logic        resetn_in,
    // AXI GPIO interface from Zynq:
    input  logic [7:0]  GPIO_from_Zynq,
    output logic [7:0]  GPIO_to_Zynq,
    input  logic [7:0]  GPIO_dir,
    input  logic [0:0]  CPU_PL_LED_G,
    input  logic [0:0]  CPU_PL_LED_R,

    output logic        USER_TRIGGER,
    output logic        PL_LED_G,
    output logic        PL_LED_R,
    input  logic [15:0] AUDIO_RAW
);

    logic [7:0] counter;

    // Free-running counter process (asynchronous reset, rising clock edge)
    always_ff @(posedge clk_in or negedge resetn_in) begin
        logic [7:0] vCount;
        if (resetn_in == 1'b0) begin
            vCount = '0;
        end else begin
            vCount = vCount + 8'd1;
            counter <= vCount;
        end
    end

    // Assign the outputs:
    assign GPIO_to_Zynq = 8'bZZZZ_ZZZZ;

    assign USER_TRIGGER = GPIO_from_Zynq[0];

    // Combinational audio-level LED decode process
    always_comb begin
        logic signed [15:0] vAudio;
        logic               mic_led_g;
        logic               mic_led_r;
        vAudio = $signed(AUDIO_RAW);
        if (vAudio > 1000) begin
            // LED = Red
            mic_led_g = 1'b0;
            mic_led_r = 1'b1;
        end else if (vAudio > 500) begin
            // LED = Yellow
            mic_led_g = 1'b1;
            mic_led_r = 1'b1;
        end else if (vAudio > 50) begin
            // LED = Green
            mic_led_g = 1'b1;
            mic_led_r = 1'b0;
        end else begin
            // LED = Off
            mic_led_g = 1'b0;
            mic_led_r = 1'b0;
        end

        if (GPIO_from_Zynq[1] == 1'b0) begin
            PL_LED_G = mic_led_g;
            PL_LED_R = mic_led_r;
        end else begin
            PL_LED_G = CPU_PL_LED_G[0];
            PL_LED_R = CPU_PL_LED_R[0];
        end
    end

endmodule
