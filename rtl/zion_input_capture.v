// zion_input_capture.v — 4-channel debounced edge capture and timestamp unit.
//
// Consumes synchronized inputs (from zion_gpio_sync), applies a programmable
// glitch filter (debounce_cycles_i == 0 bypasses filtering), detects rising or
// falling edges per channel, counts events, latches sticky edge flags, and
// records the 32-bit monotonic timestamp of the latest edge on each channel.

`timescale 1ns / 1ps

module zion_input_capture #(
    parameter integer NUM_CH = 4
) (
    input  wire                   clk_i,
    input  wire                   rst_n_i,
    input  wire [NUM_CH-1:0]      sync_i,
    input  wire [NUM_CH-1:0]      ch_en_i,
    input  wire [NUM_CH-1:0]      edge_falling_i,
    input  wire                   clear_counters_i,
    input  wire [31:0]            debounce_cycles_i,
    input  wire [31:0]            time_lo_i,
    input  wire [NUM_CH-1:0]      flag_clear_i,
    output wire [NUM_CH-1:0]      debounced_o,
    output wire [NUM_CH-1:0]      edge_flags_o,
    output wire [NUM_CH-1:0]      edge_pulse_o,
    output wire [NUM_CH*32-1:0]   counts_flat_o,
    output wire [NUM_CH*32-1:0]   ts_flat_o
);

    reg [NUM_CH-1:0] debounced_q;
    reg [NUM_CH-1:0] prev_q;
    reg [NUM_CH-1:0] edge_flags_q;
    reg [NUM_CH-1:0] edge_pulse_q;
    reg [31:0]       db_cnt_q [0:NUM_CH-1];
    reg [31:0]       count_q  [0:NUM_CH-1];
    reg [31:0]       ts_q     [0:NUM_CH-1];

    integer i;
    reg rising;
    reg falling;
    reg hit;

    always @(posedge clk_i) begin
        if (!rst_n_i) begin
            debounced_q  <= {NUM_CH{1'b0}};
            prev_q       <= {NUM_CH{1'b0}};
            edge_flags_q <= {NUM_CH{1'b0}};
            edge_pulse_q <= {NUM_CH{1'b0}};
            for (i = 0; i < NUM_CH; i = i + 1) begin
                db_cnt_q[i] <= 32'd0;
                count_q[i]  <= 32'd0;
                ts_q[i]     <= 32'd0;
            end
        end else begin
            prev_q       <= debounced_q;
            edge_pulse_q <= {NUM_CH{1'b0}};

            for (i = 0; i < NUM_CH; i = i + 1) begin
                // Programmable debounce filter.
                if (debounce_cycles_i == 32'd0) begin
                    debounced_q[i] <= sync_i[i];
                    db_cnt_q[i]    <= 32'd0;
                end else if (sync_i[i] == debounced_q[i]) begin
                    db_cnt_q[i] <= 32'd0;
                end else if (db_cnt_q[i] + 32'd1 >= debounce_cycles_i) begin
                    debounced_q[i] <= sync_i[i];
                    db_cnt_q[i]    <= 32'd0;
                end else begin
                    db_cnt_q[i] <= db_cnt_q[i] + 32'd1;
                end

                // Edge detection on the debounced signal.
                rising  = debounced_q[i] & ~prev_q[i];
                falling = ~debounced_q[i] & prev_q[i];
                hit     = ch_en_i[i] && (edge_falling_i[i] ? falling : rising);

                if (clear_counters_i) begin
                    count_q[i] <= 32'd0;
                    ts_q[i]    <= 32'd0;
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

    genvar g;
    generate
        for (g = 0; g < NUM_CH; g = g + 1) begin : gen_out
            assign counts_flat_o[g*32 +: 32] = count_q[g];
            assign ts_flat_o[g*32 +: 32]     = ts_q[g];
        end
    endgenerate

endmodule
