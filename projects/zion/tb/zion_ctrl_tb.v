// zion_ctrl_tb.v — self-checking testbench for rtl/zion_ctrl.v.
//
// Run with `make sim` (Vivado XSim). Checks the ZION v1.0 identification
// registers, scratch read/write and byte strobes, IRQ enable/status semantics,
// and default responses for unmapped offsets.

`timescale 1ns / 1ps

module zion_ctrl_tb;

    localparam integer CLK_HALF = 5; // 10 ns period = 100 MHz

    reg         clk     = 1'b0;
    reg         resetn  = 1'b0;

    reg  [11:0] awaddr  = 12'h0;
    reg  [2:0]  awprot  = 3'h0;
    reg         awvalid = 1'b0;
    wire        awready;
    reg  [31:0] wdata   = 32'h0;
    reg  [3:0]  wstrb   = 4'h0;
    reg         wvalid  = 1'b0;
    wire        wready;
    wire [1:0]  bresp;
    wire        bvalid;
    reg         bready  = 1'b1;
    reg  [11:0] araddr  = 12'h0;
    reg  [2:0]  arprot  = 3'h0;
    reg         arvalid = 1'b0;
    wire        arready;
    wire [31:0] rdata;
    wire [1:0]  rresp;
    wire        rvalid;
    reg         rready  = 1'b1;

    integer errors = 0;

    zion_ctrl dut (
        .clk          (clk),
        .resetn       (resetn),
        .s_axi_awaddr (awaddr),
        .s_axi_awprot (awprot),
        .s_axi_awvalid(awvalid),
        .s_axi_awready(awready),
        .s_axi_wdata  (wdata),
        .s_axi_wstrb  (wstrb),
        .s_axi_wvalid (wvalid),
        .s_axi_wready (wready),
        .s_axi_bresp  (bresp),
        .s_axi_bvalid (bvalid),
        .s_axi_bready (bready),
        .s_axi_araddr (araddr),
        .s_axi_arprot (arprot),
        .s_axi_arvalid(arvalid),
        .s_axi_arready(arready),
        .s_axi_rdata  (rdata),
        .s_axi_rresp  (rresp),
        .s_axi_rvalid (rvalid),
        .s_axi_rready (rready)
    );

    always #CLK_HALF clk = ~clk;

    task check32;
        input [31:0] actual;
        input [31:0] expected;
        input [255:0] label;
        begin
            if (actual !== expected) begin
                $display("FAIL [%0s] got=0x%08h expected=0x%08h", label, actual, expected);
                errors = errors + 1;
            end else begin
                $display("pass [%0s] 0x%08h", label, actual);
            end
        end
    endtask

    task axi_write;
        input [11:0] addr;
        input [31:0] data;
        input [3:0]  strb;
        begin
            @(negedge clk);
            awaddr  = addr;
            awvalid = 1'b1;
            wdata   = data;
            wstrb   = strb;
            wvalid  = 1'b1;
            bready  = 1'b1;
            fork
                begin
                    @(posedge clk);
                    while (!(awready && awvalid)) @(posedge clk);
                    awvalid = 1'b0;
                end
                begin
                    @(posedge clk);
                    while (!(wready && wvalid)) @(posedge clk);
                    wvalid = 1'b0;
                end
            join
            while (!bvalid) @(posedge clk);
            if (bresp !== 2'b00) begin
                $display("FAIL [bresp] addr=0x%03h bresp=%b", addr, bresp);
                errors = errors + 1;
            end
            @(posedge clk);
        end
    endtask

    task axi_read;
        input  [11:0] addr;
        output [31:0] data;
        begin
            @(negedge clk);
            araddr  = addr;
            arvalid = 1'b1;
            rready  = 1'b1;
            @(posedge clk);
            while (!(arready && arvalid)) @(posedge clk);
            arvalid = 1'b0;
            while (!rvalid) @(posedge clk);
            data = rdata;
            if (rresp !== 2'b00) begin
                $display("FAIL [rresp] addr=0x%03h rresp=%b", addr, rresp);
                errors = errors + 1;
            end
            @(posedge clk);
        end
    endtask

    reg [31:0] rd;

    initial begin
        repeat (3) @(posedge clk);
        resetn = 1'b1;
        repeat (2) @(posedge clk);

        axi_read(12'h000, rd); check32(rd, 32'h5A49_4F4E, "MAGIC");
        axi_read(12'h004, rd); check32(rd, 32'h0001_0000, "VERSION");
        axi_read(12'h00C, rd); check32(rd, 32'h0000_0001, "CAPS");
        axi_read(12'h008, rd); check32(rd, 32'h0000_0000, "SCRATCH reset");

        axi_write(12'h008, 32'h1122_3344, 4'hF);
        axi_read(12'h008, rd); check32(rd, 32'h1122_3344, "SCRATCH full write");

        axi_write(12'h008, 32'hAABB_CCDD, 4'b0001);
        axi_read(12'h008, rd); check32(rd, 32'h1122_33DD, "SCRATCH byte strobe 0");

        axi_write(12'h008, 32'hAABB_CCDD, 4'b0100);
        axi_read(12'h008, rd); check32(rd, 32'h11BB_33DD, "SCRATCH byte strobe 2");

        axi_write(12'h014, 32'h0000_00F0, 4'hF);
        axi_read(12'h014, rd); check32(rd, 32'h0000_00F0, "IRQ_ENABLE");

        axi_write(12'h010, 32'hFFFF_FFFF, 4'hF);
        axi_read(12'h010, rd); check32(rd, 32'h0000_0000, "IRQ_STATUS W1C");

        axi_read(12'h020, rd); check32(rd, 32'h0000_0000, "unmapped offset");

        if (errors == 0) begin
            $display("TEST PASSED: zion_ctrl");
            $finish;
        end else begin
            $fatal(1, "TEST FAILED: %0d mismatch(es)", errors);
        end
    end

endmodule
