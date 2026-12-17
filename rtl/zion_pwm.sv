// zion_pwm.sv — 4-channel glitch-free, double-buffered hardware PWM generator.
//
// Period and duty-cycle registers are shadowed and only reloaded on reset or at
// the start of a new PWM cycle (counter wrap), preventing mid-cycle glitches.
// Setting period_i to 0 or clearing core_en_i holds the counter at 0.

`timescale 1ns / 1ps

module zion_pwm #(
    parameter int NUM_CH = 4
) (
    input  logic                 clk_i,
    input  logic                 rst_n_i,
    input  logic                 core_en_i,
    input  logic [NUM_CH-1:0]    ch_en_i,
    input  logic [NUM_CH-1:0]    ch_inv_i,
    input  logic [31:0]          period_i,
    input  logic [NUM_CH-1:0][31:0] duty_i,
    output logic [NUM_CH-1:0]    pwm_o
);

    logic [31:0] cnt_q;
    logic [31:0] period_shadow_q;
    logic [31:0] duty_shadow_q [0:NUM_CH-1];

    always_ff @(posedge clk_i) begin
        if (!rst_n_i) begin
            cnt_q           <= '0;
            period_shadow_q <= '0;
            for (int i = 0; i < NUM_CH; i++) begin
                duty_shadow_q[i] <= '0;
            end
        end else if (!core_en_i || (period_i == 32'd0 && period_shadow_q == 32'd0)) begin
            cnt_q           <= '0;
            period_shadow_q <= period_i;
            for (int i = 0; i < NUM_CH; i++) begin
                duty_shadow_q[i] <= duty_i[i];
            end
        end else if (period_shadow_q == 32'd0 || cnt_q + 32'd1 >= period_shadow_q) begin
            cnt_q           <= '0;
            period_shadow_q <= period_i;
            for (int i = 0; i < NUM_CH; i++) begin
                duty_shadow_q[i] <= duty_i[i];
            end
        end else begin
            cnt_q <= cnt_q + 32'd1;
        end
    end

    always_comb begin
        for (int g = 0; g < NUM_CH; g++) begin
            logic active_high;
            active_high = core_en_i && ch_en_i[g] && (period_shadow_q != 32'd0) &&
                          (cnt_q < duty_shadow_q[g]);
            pwm_o[g]    = active_high ^ ch_inv_i[g];
        end
    end

endmodule
