// zion_gpio_sync_tb.v — self-checking testbench for rtl/zion_gpio_sync.v.
//
// Run with `make sim` (Vivado XSim). The testbench calls $fatal on any mismatch,
// so a failing run also fails the batch script.
//
// Checked behaviour:
//   - the synchronizer starts at zero;
//   - a pattern applied to async_i is NOT visible after one clock edge and IS
//     visible after two (that is the whole point of the module);
//   - a second, different pattern propagates the same way.

`timescale 1ns / 1ps

module zion_gpio_sync_tb;

    localparam integer WIDTH      = 4;
    localparam integer CLK_HALF   = 5;   // 10 ns period = 100 MHz

    reg              clk     = 1'b0;
    reg  [WIDTH-1:0] async_i = {WIDTH{1'b0}};
    wire [WIDTH-1:0] sync_o;

    integer errors = 0;

    zion_gpio_sync #(
        .WIDTH(WIDTH)
    ) dut (
        .clk_i  (clk),
        .async_i(async_i),
        .sync_o (sync_o)
    );

    always #CLK_HALF clk = ~clk;

    task check_sync;
        input [WIDTH-1:0] expected;
        input [255:0]     label;
        begin
            if (sync_o !== expected) begin
                $display("FAIL [%0s] sync_o=%b expected=%b", label, sync_o, expected);
                errors = errors + 1;
            end else begin
                $display("pass [%0s] sync_o=%b", label, sync_o);
            end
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
