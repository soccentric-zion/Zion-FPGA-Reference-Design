// zion_gpio_sync.v — two-flop synchronizer for the asynchronous PMOD inputs.
//
// gpio_in[WIDTH-1:0] arrive straight from package pins (see constraints/) and
// are asynchronous to pl_clk0. The AXI GPIO samples them for its change-detect
// interrupt, so they are retimed here first: two flops per bit, marked ASYNC_REG
// so the placer keeps the pair close together and does not retime across them.
//
// Latency is two pl_clk0 cycles (20 ns at 100 MHz). Nothing in this reference
// design has a latency requirement on these inputs.
//
// The synchronizer removes metastability, not the asynchronous relationship, so
// the `set_false_path -from [get_ports gpio_in[*]]` constraint stays in place.

`timescale 1ns / 1ps

module zion_gpio_sync #(
    parameter integer WIDTH = 4
) (
    input  wire             clk_i,    // pl_clk0, 100 MHz
    input  wire [WIDTH-1:0] async_i,  // raw package-pin inputs
    output wire [WIDTH-1:0] sync_o    // synchronized to clk_i
);

    (* ASYNC_REG = "TRUE" *) reg [WIDTH-1:0] meta_q = {WIDTH{1'b0}};
    (* ASYNC_REG = "TRUE" *) reg [WIDTH-1:0] sync_q = {WIDTH{1'b0}};

    always @(posedge clk_i) begin
        meta_q <= async_i;
        sync_q <= meta_q;
    end

    assign sync_o = sync_q;

endmodule
