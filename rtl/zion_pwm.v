// zion_pwm.v — 4-channel glitch-free, double-buffered hardware PWM generator.
//
// Period and duty-cycle registers are shadowed and only reloaded on reset or at
// the start of a new PWM cycle (counter wrap), preventing mid-cycle glitches.
// Setting period_i to 0 or clearing core_en_i holds the counter at 0.

`timescale 1ns / 1ps

module zion_pwm #(
    parameter integer NUM_CH = 4
) (
    input  wire                   clk_i,
    input  wire                   rst_n_i,
    input  wire                   core_en_i,
    input  wire [NUM_CH-1:0]      ch_en_i,
    input  wire [NUM_CH-1:0]      ch_inv_i,
    input  wire [31:0]            period_i,
    input  wire [NUM_CH*32-1:0]   duty_flat_i,
    output wire [NUM_CH-1:0]      pwm_o
);

    reg [31:0] cnt_q;
    reg [31:0] period_shadow_q;
    reg [31:0] duty_shadow_q [0:NUM_CH-1];

    integer i;

    always @(posedge clk_i) begin
        if (!rst_n_i) begin
            cnt_q           <= 32'd0;
            period_shadow_q <= 32'd0;
            for (i = 0; i < NUM_CH; i = i + 1) begin
                duty_shadow_q[i] <= 32'd0;
            end
        end else if (!core_en_i || (period_i == 32'd0 && period_shadow_q == 32'd0)) begin
            cnt_q           <= 32'd0;
            period_shadow_q <= period_i;
            for (i = 0; i < NUM_CH; i = i + 1) begin
                duty_shadow_q[i] <= duty_flat_i[i*32 +: 32];
            end
        end else if (period_shadow_q == 32'd0 || cnt_q + 32'd1 >= period_shadow_q) begin
            cnt_q           <= 32'd0;
            period_shadow_q <= period_i;
            for (i = 0; i < NUM_CH; i = i + 1) begin
                duty_shadow_q[i] <= duty_flat_i[i*32 +: 32];
            end
        end else begin
            cnt_q <= cnt_q + 32'd1;
        end
    end

    genvar g;
    generate
        for (g = 0; g < NUM_CH; g = g + 1) begin : gen_ch
            wire active_high;
            assign active_high = core_en_i && ch_en_i[g] && (period_shadow_q != 32'd0) &&
                                 (cnt_q < duty_shadow_q[g]);
            assign pwm_o[g]    = active_high ^ ch_inv_i[g];
        end
    endgenerate

endmodule
