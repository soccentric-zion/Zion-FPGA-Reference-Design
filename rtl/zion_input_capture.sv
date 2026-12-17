// zion_input_capture.sv — 4-channel debounced edge capture and timestamp unit.
//
// Consumes synchronized inputs (from zion_gpio_sync), applies a programmable
// glitch filter (debounce_cycles_i == 0 bypasses filtering), detects rising or
// falling edges per channel, counts events, latches sticky edge flags, and
// records the 32-bit monotonic timestamp of the latest edge on each channel.

`timescale 1ns / 1ps

module zion_input_capture #(
    parameter int NUM_CH = 4
) (
    input  logic                    clk_i,
    input  logic                    rst_n_i,
    input  logic [NUM_CH-1:0]       sync_i,
    input  logic [NUM_CH-1:0]       ch_en_i,
    input  logic [NUM_CH-1:0]       edge_falling_i,
    input  logic                    clear_counters_i,
    input  logic [31:0]             debounce_cycles_i,
    input  logic [31:0]             time_lo_i,
    input  logic [NUM_CH-1:0]       flag_clear_i,
    output logic [NUM_CH-1:0]       debounced_o,
    output logic [NUM_CH-1:0]       edge_flags_o,
    output logic [NUM_CH-1:0]       edge_pulse_o,
    output logic [NUM_CH-1:0][31:0] counts_o,
    output logic [NUM_CH-1:0][31:0] ts_o
);

    logic [NUM_CH-1:0] debounced_q;
    logic [NUM_CH-1:0] prev_q;
    logic [NUM_CH-1:0] edge_flags_q;
    logic [NUM_CH-1:0] edge_pulse_q;
    logic [31:0]       db_cnt_q [0:NUM_CH-1];
    logic [31:0]       count_q  [0:NUM_CH-1];
    logic [31:0]       ts_q     [0:NUM_CH-1];

    always_ff @(posedge clk_i) begin
        if (!rst_n_i) begin
            debounced_q  <= '0;
            prev_q       <= '0;
            edge_flags_q <= '0;
            edge_pulse_q <= '0;
            for (int i = 0; i < NUM_CH; i++) begin
                db_cnt_q[i] <= '0;
                count_q[i]  <= '0;
                ts_q[i]     <= '0;
            end
        end else begin
            prev_q       <= debounced_q;
            edge_pulse_q <= '0;

            for (int i = 0; i < NUM_CH; i++) begin
                logic rising;
                logic falling;
                logic hit;

                if (debounce_cycles_i == 32'd0) begin
                    debounced_q[i] <= sync_i[i];
                    db_cnt_q[i]    <= '0;
                end else if (sync_i[i] == debounced_q[i]) begin
                    db_cnt_q[i] <= '0;
                end else if (db_cnt_q[i] + 32'd1 >= debounce_cycles_i) begin
                    debounced_q[i] <= sync_i[i];
                    db_cnt_q[i]    <= '0;
                end else begin
                    db_cnt_q[i] <= db_cnt_q[i] + 32'd1;
                end

                rising  = debounced_q[i] & ~prev_q[i];
                falling = ~debounced_q[i] & prev_q[i];
                hit     = ch_en_i[i] && (edge_falling_i[i] ? falling : rising);

                if (clear_counters_i) begin
                    count_q[i] <= '0;
                    ts_q[i]    <= '0;
                end else if (hit) begin
                    count_q[i] <= count_q[i] + 32'd1;
                    ts_q[i]    <= time_lo_i;
                end

                if (hit) begin
                    edge_flags_q[i] <= 1'b1;
                    edge_pulse_q[i] <= 1'b1;
                end else if (flag_clear_i[i] || clear_counters_i) begin
                    edge_flags_q[i] <= 1'b0;
                end
            end
        end
    end

    assign debounced_o  = debounced_q;
    assign edge_flags_o = edge_flags_q;
    assign edge_pulse_o = edge_pulse_q;

    always_comb begin
        for (int g = 0; g < NUM_CH; g++) begin
            counts_o[g] = count_q[g];
            ts_o[g]     = ts_q[g];
        end
    end

endmodule
