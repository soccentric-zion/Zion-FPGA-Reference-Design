// zion_gpio_sync_bd.v — thin Verilog-2001 wrapper for Vivado IP Integrator.
//
// Vivado IP Integrator (`create_bd_cell -type module -reference`) does not
// accept SystemVerilog (.sv) files as top-level module references (UG994).
// All RTL logic lives in rtl/zion_gpio_sync.sv.

`timescale 1ns / 1ps

module zion_gpio_sync_bd #(
    parameter integer WIDTH = 4
) (
    input  wire             clk_i,
    input  wire [WIDTH-1:0] async_i,
    output wire [WIDTH-1:0] sync_o
);

    zion_gpio_sync #(
        .WIDTH(WIDTH)
    ) u_impl (
        .clk_i  (clk_i),
        .async_i(async_i),
        .sync_o (sync_o)
    );

endmodule
