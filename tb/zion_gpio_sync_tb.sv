// zion_gpio_sync_tb.sv — self-checking SystemVerilog testbench for rtl/zion_gpio_sync.sv.

`timescale 1ns / 1ps

module zion_gpio_sync_tb;

    localparam int WIDTH    = 4;
    localparam int CLK_HALF = 5; // 100 MHz

    logic             clk     = 1'b0;
    logic [WIDTH-1:0] async_i = '0;
    logic [WIDTH-1:0] sync_o;

    int errors = 0;

    zion_gpio_sync #(
        .WIDTH(WIDTH)
    ) dut (
        .clk_i  (clk),
        .async_i(async_i),
        .sync_o (sync_o)
    );

    always #CLK_HALF clk = ~clk;

    task automatic check_sync(input logic [WIDTH-1:0] expected, input string label);
        if (sync_o !== expected) begin
            $display("FAIL [%s] sync_o=%b expected=%b", label, sync_o, expected);
            errors++;
        end else begin
            $display("pass [%s] sync_o=%b", label, sync_o);
        end
    endtask

    initial begin
        #1;
        check_sync(4'b0000, "initial value");

        async_i = 4'b1010;
        @(posedge clk);
        #1;
        check_sync(4'b0000, "one edge: not visible yet");

        @(posedge clk);
        #1;
        check_sync(4'b1010, "two edges: visible");

        async_i = 4'b0101;
        @(posedge clk);
        #1;
        check_sync(4'b1010, "one edge: previous value held");

        @(posedge clk);
        #1;
        check_sync(4'b0101, "two edges: new value");

        if (errors == 0) begin
            $display("TEST PASSED: zion_gpio_sync");
            $finish;
        end else begin
            $fatal(1, "TEST FAILED: %0d mismatch(es)", errors);
        end
    end

endmodule
