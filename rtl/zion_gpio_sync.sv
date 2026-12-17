// zion_gpio_sync.sv — two-flop synchronizer for the asynchronous PMOD inputs.
//
// gpio_in[WIDTH-1:0] arrive straight from package pins (see constraints/) and
// are asynchronous to pl_clk0. The AXI GPIO and input capture sample them, so
// they are retimed here first: two flops per bit, marked ASYNC_REG so the
// placer keeps the pair close together and does not retime across them.

`timescale 1ns / 1ps

module zion_gpio_sync #(
    parameter int WIDTH = 4
) (
    input  logic             clk_i,    // pl_clk0, 100 MHz
    input  logic [WIDTH-1:0] async_i,  // raw package-pin inputs
    output logic [WIDTH-1:0] sync_o    // synchronized to clk_i
);

    (* ASYNC_REG = "TRUE" *) logic [WIDTH-1:0] meta_q = '0;
    (* ASYNC_REG = "TRUE" *) logic [WIDTH-1:0] sync_q = '0;

    always_ff @(posedge clk_i) begin
        meta_q <= async_i;
        sync_q <= meta_q;
    end

    assign sync_o = sync_q;

endmodule
