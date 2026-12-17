// zion_pl_core_tb.v — self-checking AXI4-Lite testbench for rtl/zion_pl_core.v.
//
// Exercises the complete Zion-HAL contract (platform_zynq.h) and extended PL
// engines: ID/version, handshake + timeout, BRAM DMA copy + error handling,
// 64-bit monotonic timestamp, hardware watchdog + kick, 4-channel PWM + output
// mux, and 4-channel debounced input capture.

`timescale 1ns / 1ps

module zion_pl_core_tb;

    localparam integer CLK_HALF = 5; // 100 MHz

    // Register offsets
    localparam [11:0] REG_ID              = 12'h000;
    localparam [11:0] REG_VERSION         = 12'h004;
    localparam [11:0] REG_CONTROL         = 12'h008;
    localparam [11:0] REG_STATUS          = 12'h00C;
    localparam [11:0] REG_IRQ_ACK         = 12'h010;
    localparam [11:0] REG_FAULT_CODE      = 12'h014;
    localparam [11:0] REG_DMA_SRC_LO      = 12'h020;
    localparam [11:0] REG_DMA_DST_LO      = 12'h024;
    localparam [11:0] REG_DMA_LEN_BYTES   = 12'h028;
    localparam [11:0] REG_DMA_CONTROL     = 12'h02C;
    localparam [11:0] REG_DMA_STATUS      = 12'h030;
    localparam [11:0] REG_HANDSHAKE       = 12'h040;
    localparam [11:0] REG_HEARTBEAT       = 12'h044;
    localparam [11:0] REG_TIME_LO         = 12'h050;
    localparam [11:0] REG_TIME_HI         = 12'h054;
    localparam [11:0] REG_WDG_LOAD        = 12'h058;
    localparam [11:0] REG_WDG_COUNT       = 12'h05C;
    localparam [11:0] REG_HS_TIMEOUT_LOAD = 12'h060;
    localparam [11:0] REG_PWM_CTRL        = 12'h070;
    localparam [11:0] REG_PWM_PERIOD      = 12'h074;
    localparam [11:0] REG_PWM_DUTY0       = 12'h078;
    localparam [11:0] REG_PWM_DUTY1       = 12'h07C;
    localparam [11:0] REG_CAP_CTRL        = 12'h090;
    localparam [11:0] REG_CAP_DEBOUNCE    = 12'h094;
    localparam [11:0] REG_CAP_STATE       = 12'h098;
    localparam [11:0] REG_CAP_COUNT0      = 12'h0A0;
    localparam [11:0] REG_CAP_TS0         = 12'h0B0;

    reg         aclk    = 1'b0;
    reg         aresetn = 1'b0;

    // Control AXI4-Lite
    reg  [11:0] ctrl_awaddr  = 12'd0;
    reg         ctrl_awvalid = 1'b0;
    wire        ctrl_awready;
    reg  [31:0] ctrl_wdata   = 32'd0;
    reg  [3:0]  ctrl_wstrb   = 4'hF;
    reg         ctrl_wvalid  = 1'b0;
    wire        ctrl_wready;
    wire [1:0]  ctrl_bresp;
    wire        ctrl_bvalid;
    reg         ctrl_bready  = 1'b0;
    reg  [11:0] ctrl_araddr  = 12'd0;
    reg         ctrl_arvalid = 1'b0;
    wire        ctrl_arready;
    wire [31:0] ctrl_rdata;
    wire [1:0]  ctrl_rresp;
    wire        ctrl_rvalid;
    reg         ctrl_rready  = 1'b0;

    // DMA BRAM AXI4-Lite
    reg  [11:0] dma_awaddr  = 12'd0;
    reg         dma_awvalid = 1'b0;
    wire        dma_awready;
    reg  [31:0] dma_wdata   = 32'd0;
    reg  [3:0]  dma_wstrb   = 4'hF;
    reg         dma_wvalid  = 1'b0;
    wire        dma_wready;
    wire [1:0]  dma_bresp;
    wire        dma_bvalid;
    reg         dma_bready  = 1'b0;
    reg  [11:0] dma_araddr  = 12'd0;
    reg         dma_arvalid = 1'b0;
    wire        dma_arready;
    wire [31:0] dma_rdata;
    wire [1:0]  dma_rresp;
    wire        dma_rvalid;
    reg         dma_rready  = 1'b0;

    // I/O & IRQ
    reg  [3:0]  gpio_sync_i = 4'b0000;
    reg  [3:0]  gpio_o_i    = 4'b0000;
    wire [3:0]  gpio_out_o;
    wire        irq_o;

    integer     errors = 0;
    reg  [31:0] rd_val;
    reg  [31:0] t0, t1, hb0, hb1;
    integer     k, high_cnt0, high_cnt1;

    always #CLK_HALF aclk = ~aclk;

    zion_pl_core #(
        .NUM_IO        (4),
        .DMA_MEM_WORDS (1024),
        .DMA_ADDR_BITS (10),
        .DEFAULT_WDG   (32'd50),
        .DEFAULT_HS_TO (32'd20)
    ) dut (
        .aclk               (aclk),
        .aresetn            (aresetn),
        .s_axi_ctrl_awaddr  (ctrl_awaddr),
        .s_axi_ctrl_awprot  (3'b000),
        .s_axi_ctrl_awvalid (ctrl_awvalid),
        .s_axi_ctrl_awready (ctrl_awready),
        .s_axi_ctrl_wdata   (ctrl_wdata),
        .s_axi_ctrl_wstrb   (ctrl_wstrb),
        .s_axi_ctrl_wvalid  (ctrl_wvalid),
        .s_axi_ctrl_wready  (ctrl_wready),
        .s_axi_ctrl_bresp   (ctrl_bresp),
        .s_axi_ctrl_bvalid  (ctrl_bvalid),
        .s_axi_ctrl_bready  (ctrl_bready),
        .s_axi_ctrl_araddr  (ctrl_araddr),
        .s_axi_ctrl_arprot  (3'b000),
        .s_axi_ctrl_arvalid (ctrl_arvalid),
        .s_axi_ctrl_arready (ctrl_arready),
        .s_axi_ctrl_rdata   (ctrl_rdata),
        .s_axi_ctrl_rresp   (ctrl_rresp),
        .s_axi_ctrl_rvalid  (ctrl_rvalid),
        .s_axi_ctrl_rready  (ctrl_rready),
        .s_axi_dma_awaddr   (dma_awaddr),
        .s_axi_dma_awprot   (3'b000),
        .s_axi_dma_awvalid  (dma_awvalid),
        .s_axi_dma_awready  (dma_awready),
        .s_axi_dma_wdata    (dma_wdata),
        .s_axi_dma_wstrb    (dma_wstrb),
        .s_axi_dma_wvalid   (dma_wvalid),
        .s_axi_dma_wready   (dma_wready),
        .s_axi_dma_bresp    (dma_bresp),
        .s_axi_dma_bvalid   (dma_bvalid),
        .s_axi_dma_bready   (dma_bready),
        .s_axi_dma_araddr   (dma_araddr),
        .s_axi_dma_arprot   (3'b000),
        .s_axi_dma_arvalid  (dma_arvalid),
        .s_axi_dma_arready  (dma_arready),
        .s_axi_dma_rdata    (dma_rdata),
        .s_axi_dma_rresp    (dma_rresp),
        .s_axi_dma_rvalid   (dma_rvalid),
        .s_axi_dma_rready   (dma_rready),
        .gpio_sync_i        (gpio_sync_i),
        .gpio_o_i           (gpio_o_i),
        .gpio_out_o         (gpio_out_o),
        .irq_o              (irq_o)
    );

    task check_eq;
        input [31:0]  got;
        input [31:0]  exp;
        input [255:0] label;
        begin
            if (got !== exp) begin
                $display("FAIL [%0s] got=0x%08x exp=0x%08x", label, got, exp);
                errors = errors + 1;
            end else begin
                $display("pass [%0s] val=0x%08x", label, got);
            end
        end
    endtask

    task ctrl_write;
        input [11:0] addr;
        input [31:0] data;
        begin
            @(posedge aclk);
            ctrl_awaddr  <= addr;
            ctrl_awvalid <= 1'b1;
            ctrl_wdata   <= data;
            ctrl_wstrb   <= 4'hF;
            ctrl_wvalid  <= 1'b1;
            ctrl_bready  <= 1'b1;
            wait (ctrl_awready && ctrl_wready);
            @(posedge aclk);
            ctrl_awvalid <= 1'b0;
            ctrl_wvalid  <= 1'b0;
            wait (ctrl_bvalid);
            @(posedge aclk);
            ctrl_bready  <= 1'b0;
        end
    endtask

    task ctrl_read;
        input  [11:0] addr;
        output [31:0] data;
        begin
            @(posedge aclk);
            ctrl_araddr  <= addr;
            ctrl_arvalid <= 1'b1;
            ctrl_rready  <= 1'b1;
            wait (ctrl_arready);
            @(posedge aclk);
            ctrl_arvalid <= 1'b0;
            wait (ctrl_rvalid);
            data = ctrl_rdata;
            @(posedge aclk);
            ctrl_rready  <= 1'b0;
        end
    endtask

    task dma_write;
        input [11:0] addr;
        input [31:0] data;
        begin
            @(posedge aclk);
            dma_awaddr  <= addr;
            dma_awvalid <= 1'b1;
            dma_wdata   <= data;
            dma_wstrb   <= 4'hF;
            dma_wvalid  <= 1'b1;
            dma_bready  <= 1'b1;
            wait (dma_awready && dma_wready);
            @(posedge aclk);
            dma_awvalid <= 1'b0;
            dma_wvalid  <= 1'b0;
            wait (dma_bvalid);
            @(posedge aclk);
            dma_bready  <= 1'b0;
        end
    endtask

    task dma_read;
        input  [11:0] addr;
        output [31:0] data;
        begin
            @(posedge aclk);
            dma_araddr  <= addr;
            dma_arvalid <= 1'b1;
            dma_rready  <= 1'b1;
            wait (dma_arready);
            @(posedge aclk);
            dma_arvalid <= 1'b0;
            wait (dma_rvalid);
            data = dma_rdata;
            @(posedge aclk);
            dma_rready  <= 1'b0;
        end
    endtask

    initial begin
        // Reset
        repeat (5) @(posedge aclk);
        aresetn = 1'b1;
        repeat (2) @(posedge aclk);

        // 1. Magic ID, version, initial status
        ctrl_read(REG_ID, rd_val);
        check_eq(rd_val, 32'h5A494F4E, "REG_ID == ZION");
        ctrl_read(REG_VERSION, rd_val);
        check_eq(rd_val, 32'h00000001, "REG_VERSION == 1");
        ctrl_read(REG_STATUS, rd_val);
        check_eq(rd_val & 32'h0000000F, 32'h00000001, "initial STATUS == READY");

        // 2. Heartbeat & 64-bit monotonic timestamp
        ctrl_read(REG_HEARTBEAT, hb0);
        ctrl_read(REG_TIME_LO, t0);
        repeat (10) @(posedge aclk);
        ctrl_read(REG_HEARTBEAT, hb1);
        ctrl_read(REG_TIME_LO, t1);
        if (hb1 <= hb0 || t1 <= t0) begin
            $display("FAIL [counters] hb0=%0d hb1=%0d t0=%0d t1=%0d", hb0, hb1, t0, t1);
            errors = errors + 1;
        end else begin
            $display("pass [counters] hb delta=%0d time delta=%0d", hb1 - hb0, t1 - t0);
        end

        // Enable core + global IRQ_EN (CONTROL = ENABLE | IRQ_EN)
        ctrl_write(REG_CONTROL, 32'h00000009);

        // 3. PS<->PL Handshake: normal flow + timeout flow
        ctrl_write(REG_HANDSHAKE, 32'h00000001); // CMD_VALID
        ctrl_read(REG_STATUS, rd_val);
        check_eq(rd_val & 32'h00000003, 32'h00000002, "handshake BUSY");
        ctrl_write(REG_IRQ_ACK, 32'h00000001);
        ctrl_read(REG_HANDSHAKE, rd_val);
        check_eq(rd_val, 32'h00000003, "handshake CMD_VALID|ACK_VALID");
        ctrl_read(REG_STATUS, rd_val);
        check_eq(rd_val & 32'h00000003, 32'h00000001, "handshake back to READY");

        // Handshake timeout
        ctrl_write(REG_HS_TIMEOUT_LOAD, 32'd10);
        ctrl_write(REG_HANDSHAKE, 32'h00000001);
        repeat (15) @(posedge aclk);
        ctrl_read(REG_HANDSHAKE, rd_val);
        check_eq(rd_val, 32'h00000004, "handshake TIMEOUT");
        ctrl_read(REG_FAULT_CODE, rd_val);
        check_eq(rd_val, 32'h00000002, "handshake timeout FAULT_CODE==2");
        check_eq({31'd0, irq_o}, 32'd1, "handshake timeout irq_o==1");
        ctrl_write(REG_FAULT_CODE, 32'd0);
        ctrl_write(REG_IRQ_ACK, 32'd1);
        ctrl_write(REG_HANDSHAKE, 32'd0);
        check_eq({31'd0, irq_o}, 32'd0, "irq cleared after ack");

        // 4. Hardware BRAM DMA copy + IRQ + error handling
        dma_write(12'h000, 32'hCAFE_0001);
        dma_write(12'h004, 32'hCAFE_0002);
        dma_write(12'h008, 32'hCAFE_0003);
        dma_write(12'h00C, 32'hCAFE_0004);

        ctrl_write(REG_DMA_SRC_LO, 32'h00000000);
        ctrl_write(REG_DMA_DST_LO, 32'h00000100);
        ctrl_write(REG_DMA_LEN_BYTES, 32'd16);
        ctrl_write(REG_DMA_CONTROL, 32'h00000003); // START | IRQ_EN

        repeat (20) @(posedge aclk);
        ctrl_read(REG_DMA_STATUS, rd_val);
        check_eq(rd_val, 32'h00000002, "DMA_STATUS == DONE");
        check_eq({31'd0, irq_o}, 32'd1, "DMA completion irq_o==1");

        dma_read(12'h100, rd_val); check_eq(rd_val, 32'hCAFE_0001, "DMA word 0");
        dma_read(12'h104, rd_val); check_eq(rd_val, 32'hCAFE_0002, "DMA word 1");
        dma_read(12'h108, rd_val); check_eq(rd_val, 32'hCAFE_0003, "DMA word 2");
        dma_read(12'h10C, rd_val); check_eq(rd_val, 32'hCAFE_0004, "DMA word 3");
        ctrl_write(REG_IRQ_ACK, 32'd1);

        // DMA zero-length error
        ctrl_write(REG_DMA_LEN_BYTES, 32'd0);
        ctrl_write(REG_DMA_CONTROL, 32'h00000001);
        repeat (3) @(posedge aclk);
        ctrl_read(REG_DMA_STATUS, rd_val);
        check_eq(rd_val, 32'h00000004, "DMA zero-len ERROR");
        ctrl_read(REG_FAULT_CODE, rd_val);
        check_eq(rd_val, 32'h00000001, "DMA error FAULT_CODE==1");
        ctrl_write(REG_FAULT_CODE, 32'd0);
        ctrl_write(REG_IRQ_ACK, 32'd1);

        // 5. Watchdog timer: kick prevents fault, expiry raises FAULT_CODE==3
        ctrl_write(REG_WDG_LOAD, 32'd25);
        ctrl_write(REG_CONTROL, 32'h00000019); // ENABLE | IRQ_EN | WDG_EN
        repeat (10) @(posedge aclk);
        ctrl_write(REG_HEARTBEAT, 32'd1);      // kick
        repeat (10) @(posedge aclk);
        ctrl_read(REG_STATUS, rd_val);
        check_eq(rd_val & 32'h00000024, 32'd0, "watchdog kicked: no fault");
        repeat (30) @(posedge aclk);
        ctrl_read(REG_FAULT_CODE, rd_val);
        check_eq(rd_val, 32'h00000003, "watchdog expired FAULT_CODE==3");
        check_eq({31'd0, irq_o}, 32'd1, "watchdog expired irq_o==1");

        // Soft reset clears fault & disables WDG
        ctrl_write(REG_CONTROL, 32'h0000000B); // ENABLE | RESET | IRQ_EN
        ctrl_read(REG_STATUS, rd_val);
        check_eq(rd_val & 32'h0000002F, 32'h00000001, "soft reset restores READY");

        // 6. GPIO/PWM output mux + 4-channel PWM duty & polarity
        gpio_o_i = 4'b1010;
        @(posedge aclk);
        #1;
        check_eq({28'd0, gpio_out_o}, 32'hA, "PWM_OUT_SEL=0 passes gpio_o_i");

        ctrl_write(REG_PWM_PERIOD, 32'd10);
        ctrl_write(REG_PWM_DUTY0,  32'd4);  // 40% active high
        ctrl_write(REG_PWM_DUTY1,  32'd3);  // 30% active high -> inverted = 70% high
        ctrl_write(REG_PWM_CTRL,   32'h23); // ch0+ch1 enable, ch1 invert
        ctrl_write(REG_CONTROL,    32'h29); // ENABLE | IRQ_EN | PWM_OUT_SEL

        // Wait one full period for shadow reload, then sample 10 cycles
        repeat (12) @(posedge aclk);
        high_cnt0 = 0;
        high_cnt1 = 0;
        for (k = 0; k < 10; k = k + 1) begin
            @(posedge aclk);
            #1;
            if (gpio_out_o[0]) high_cnt0 = high_cnt0 + 1;
            if (gpio_out_o[1]) high_cnt1 = high_cnt1 + 1;
        end
        check_eq(high_cnt0, 32'd4, "PWM ch0 4/10 duty");
        check_eq(high_cnt1, 32'd7, "PWM ch1 inverted 7/10 duty");

        // 7. Input capture with debounce filter
        ctrl_write(REG_CAP_DEBOUNCE, 32'd3);
        ctrl_write(REG_CAP_CTRL,     32'h00000101); // ch0 enable, rising, clear counters
        repeat (2) @(posedge aclk);

        // 2-cycle glitch: must be ignored
        gpio_sync_i = 4'b0001;
        repeat (2) @(posedge aclk);
        gpio_sync_i = 4'b0000;
        repeat (4) @(posedge aclk);
        ctrl_read(REG_CAP_COUNT0, rd_val);
        check_eq(rd_val, 32'd0, "debounce rejected 2-cycle glitch");

        // 5-cycle valid pulse: must be captured
        gpio_sync_i = 4'b0001;
        repeat (5) @(posedge aclk);
        gpio_sync_i = 4'b0000;
        repeat (4) @(posedge aclk);
        ctrl_read(REG_CAP_COUNT0, rd_val);
        check_eq(rd_val, 32'd1, "debounce accepted 5-cycle pulse");
        ctrl_read(REG_CAP_STATE, rd_val);
        check_eq(rd_val & 32'h00000010, 32'h00000010, "capture sticky edge flag set");
        ctrl_read(REG_CAP_TS0, rd_val);
        if (rd_val == 32'd0) begin
            $display("FAIL [capture timestamp] expected non-zero timestamp");
            errors = errors + 1;
        end else begin
            $display("pass [capture timestamp] ts0=%0d", rd_val);
        end
        ctrl_write(REG_CAP_STATE, 32'h00000010); // W1C flag
        ctrl_read(REG_CAP_STATE, rd_val);
        check_eq(rd_val & 32'h00000010, 32'd0, "capture sticky flag cleared W1C");

        if (errors == 0) begin
            $display("TEST PASSED: zion_pl_core");
            $finish;
        end else begin
            $fatal(1, "TEST FAILED: %0d mismatch(es)", errors);
        end
    end

endmodule
