// zion_pl_core.v — Zion PL deterministic I/O core (AXI4-Lite control + DMA window).
//
// Implements the Zion-HAL PS-PL contract (platform_zynq.h) on s_axi_ctrl
// (0xA000_0000) and exposes a 4 KiB dual-port DMA BRAM window on s_axi_dma
// (0xA001_0000), plus hardware engines for:
//   - Deterministic word-copy BRAM DMA (zion_dma_engine)
//   - PS<->PL command/ack handshake FSM with configurable timeout
//   - Hardware watchdog timer kicked via REG_HEARTBEAT
//   - 64-bit monotonic cycle counter with atomic TIME_LO -> TIME_HI snapshot
//   - 4-channel glitch-free double-buffered PWM (zion_pwm), optionally muxed
//     onto gpio_out[3:0] via CONTROL.PWM_OUT_SEL
//   - 4-channel debounced edge capture + timestamping (zion_input_capture) on
//     synchronized gpio_in[3:0]

`timescale 1ns / 1ps

module zion_pl_core #(
    parameter integer NUM_IO         = 4,
    parameter integer DMA_MEM_WORDS  = 1024,
    parameter integer DMA_ADDR_BITS  = 10,
    parameter [31:0]  DEFAULT_WDG    = 32'd100000000,
    parameter [31:0]  DEFAULT_HS_TO  = 32'd10000000
) (
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 aclk CLK" *)
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axi_ctrl:s_axi_dma, ASSOCIATED_RESET aresetn, FREQ_HZ 100000000" *)
    input  wire                aclk,

    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 aresetn RST" *)
    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_LOW" *)
    input  wire                aresetn,

    // ---- AXI4-Lite Control Window (0xA000_0000) -----------------------------
    input  wire [11:0]         s_axi_ctrl_awaddr,
    input  wire [2:0]          s_axi_ctrl_awprot,
    input  wire                s_axi_ctrl_awvalid,
    output reg                 s_axi_ctrl_awready,
    input  wire [31:0]         s_axi_ctrl_wdata,
    input  wire [3:0]          s_axi_ctrl_wstrb,
    input  wire                s_axi_ctrl_wvalid,
    output reg                 s_axi_ctrl_wready,
    output wire [1:0]          s_axi_ctrl_bresp,
    output reg                 s_axi_ctrl_bvalid,
    input  wire                s_axi_ctrl_bready,
    input  wire [11:0]         s_axi_ctrl_araddr,
    input  wire [2:0]          s_axi_ctrl_arprot,
    input  wire                s_axi_ctrl_arvalid,
    output reg                 s_axi_ctrl_arready,
    output reg  [31:0]         s_axi_ctrl_rdata,
    output wire [1:0]          s_axi_ctrl_rresp,
    output reg                 s_axi_ctrl_rvalid,
    input  wire                s_axi_ctrl_rready,

    // ---- AXI4-Lite DMA BRAM Window (0xA001_0000) ----------------------------
    input  wire [11:0]         s_axi_dma_awaddr,
    input  wire [2:0]          s_axi_dma_awprot,
    input  wire                s_axi_dma_awvalid,
    output reg                 s_axi_dma_awready,
    input  wire [31:0]         s_axi_dma_wdata,
    input  wire [3:0]          s_axi_dma_wstrb,
    input  wire                s_axi_dma_wvalid,
    output reg                 s_axi_dma_wready,
    output wire [1:0]          s_axi_dma_bresp,
    output reg                 s_axi_dma_bvalid,
    input  wire                s_axi_dma_bready,
    input  wire [11:0]         s_axi_dma_araddr,
    input  wire [2:0]          s_axi_dma_arprot,
    input  wire                s_axi_dma_arvalid,
    output reg                 s_axi_dma_arready,
    output reg  [31:0]         s_axi_dma_rdata,
    output wire [1:0]          s_axi_dma_rresp,
    output reg                 s_axi_dma_rvalid,
    input  wire                s_axi_dma_rready,

    // ---- PL I/O and Interrupt -----------------------------------------------
    input  wire [NUM_IO-1:0]   gpio_sync_i,
    input  wire [NUM_IO-1:0]   gpio_o_i,
    output wire [NUM_IO-1:0]   gpio_out_o,

    (* X_INTERFACE_INFO = "xilinx.com:signal:interrupt:1.0 irq_o INTERRUPT" *)
    (* X_INTERFACE_PARAMETER = "SENSITIVITY LEVEL_HIGH" *)
    output wire                irq_o
);

    // ---- Contract constants (Zion-HAL src/platform_zynq.h) ------------------
    localparam [31:0] ZION_MAGIC          = 32'h5A494F4E; // "ZION"
    localparam [31:0] ZION_VERSION        = 32'h00000001;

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

    // Extended deterministic I/O registers
    localparam [11:0] REG_TIME_LO         = 12'h050;
    localparam [11:0] REG_TIME_HI         = 12'h054;
    localparam [11:0] REG_WDG_LOAD        = 12'h058;
    localparam [11:0] REG_WDG_COUNT       = 12'h05C;
    localparam [11:0] REG_HS_TIMEOUT_LOAD = 12'h060;
    localparam [11:0] REG_PWM_CTRL        = 12'h070;
    localparam [11:0] REG_PWM_PERIOD      = 12'h074;
    localparam [11:0] REG_PWM_DUTY0       = 12'h078;
    localparam [11:0] REG_PWM_DUTY1       = 12'h07C;
    localparam [11:0] REG_PWM_DUTY2       = 12'h080;
    localparam [11:0] REG_PWM_DUTY3       = 12'h084;
    localparam [11:0] REG_CAP_CTRL        = 12'h090;
    localparam [11:0] REG_CAP_DEBOUNCE    = 12'h094;
    localparam [11:0] REG_CAP_STATE       = 12'h098;
    localparam [11:0] REG_CAP_COUNT0      = 12'h0A0;
    localparam [11:0] REG_CAP_COUNT1      = 12'h0A4;
    localparam [11:0] REG_CAP_COUNT2      = 12'h0A8;
    localparam [11:0] REG_CAP_COUNT3      = 12'h0AC;
    localparam [11:0] REG_CAP_TS0         = 12'h0B0;
    localparam [11:0] REG_CAP_TS1         = 12'h0B4;
    localparam [11:0] REG_CAP_TS2         = 12'h0B8;
    localparam [11:0] REG_CAP_TS3         = 12'h0BC;

    // Hardware fault codes
    localparam [31:0] FAULT_DMA_DESC      = 32'h00000001;
    localparam [31:0] FAULT_HS_TIMEOUT    = 32'h00000002;
    localparam [31:0] FAULT_WATCHDOG      = 32'h00000003;

    assign s_axi_ctrl_bresp = 2'b00;
    assign s_axi_ctrl_rresp = 2'b00;
    assign s_axi_dma_bresp  = 2'b00;
    assign s_axi_dma_rresp  = 2'b00;

    // ---- Core control/status registers --------------------------------------
    reg [31:0] ctrl_q;
    reg [31:0] irq_ack_q;
    reg [31:0] fault_code_q;
    reg        fault_q;
    reg        irq_pending_q;

    // DMA registers
    reg [31:0] dma_src_q;
    reg [31:0] dma_dst_q;
    reg [31:0] dma_len_q;
    reg [31:0] dma_ctrl_q;
    reg        dma_start_pulse_q;
    reg        dma_clear_pulse_q;

    // Handshake registers
    reg [2:0]  hs_q;            // [0]=CMD_VALID, [1]=ACK_VALID, [2]=TIMEOUT
    reg [31:0] hs_to_load_q;
    reg [31:0] hs_to_cnt_q;

    // Heartbeat, timestamp, watchdog
    reg [31:0] heartbeat_q;
    reg [63:0] time_q;
    reg [31:0] time_hi_snap_q;
    reg [31:0] wdg_load_q;
    reg [31:0] wdg_cnt_q;
    reg        wdg_expired_q;

    // PWM registers
    reg [7:0]  pwm_ctrl_q;
    reg [31:0] pwm_period_q;
    reg [31:0] pwm_duty0_q;
    reg [31:0] pwm_duty1_q;
    reg [31:0] pwm_duty2_q;
    reg [31:0] pwm_duty3_q;

    // Input capture registers
    reg [7:0]  cap_ctrl_q;
    reg [31:0] cap_debounce_q;
    reg        cap_clear_pulse_q;
    reg [3:0]  cap_flag_clear_q;

    // Soft reset pulse (CONTROL[1] is self-clearing)
    reg        soft_rst_q;
    wire       engine_rst_n = aresetn & ~soft_rst_q;

    // ---- Submodule wires ----------------------------------------------------
    wire                dma_busy;
    wire                dma_done;
    wire                dma_error;
    wire                dma_done_pulse;
    wire                dma_error_pulse;
    wire                dma_mem_rd_en;
    wire [DMA_ADDR_BITS-1:0] dma_mem_rd_addr;
    reg  [31:0]         dma_mem_rd_data;
    wire                dma_mem_wr_en;
    wire [DMA_ADDR_BITS-1:0] dma_mem_wr_addr;
    wire [31:0]         dma_mem_wr_data;

    wire [NUM_IO-1:0]   pwm_out;
    wire [NUM_IO-1:0]   cap_debounced;
    wire [NUM_IO-1:0]   cap_edge_flags;
    wire [NUM_IO-1:0]   cap_edge_pulse;
    wire [NUM_IO*32-1:0] cap_counts_flat;
    wire [NUM_IO*32-1:0] cap_ts_flat;

    // ---- Dual-port DMA BRAM (4 KiB = 1024 x 32-bit) -------------------------
    reg [31:0] dma_mem [0:DMA_MEM_WORDS-1];

    // Port B: Hardware DMA engine
    always @(posedge aclk) begin
        if (dma_mem_wr_en) begin
            dma_mem[dma_mem_wr_addr] <= dma_mem_wr_data;
        end
        if (dma_mem_rd_en) begin
            dma_mem_rd_data <= dma_mem[dma_mem_rd_addr];
        end
    end

    // Port A: AXI4-Lite slave s_axi_dma
    wire dma_wr_fire = s_axi_dma_awvalid && s_axi_dma_wvalid && !s_axi_dma_bvalid;
    wire [DMA_ADDR_BITS-1:0] dma_axi_wr_idx = s_axi_dma_awaddr[DMA_ADDR_BITS+1:2];
    wire [DMA_ADDR_BITS-1:0] dma_axi_rd_idx = s_axi_dma_araddr[DMA_ADDR_BITS+1:2];

    always @(posedge aclk) begin
        if (!aresetn) begin
            s_axi_dma_awready <= 1'b0;
            s_axi_dma_wready  <= 1'b0;
            s_axi_dma_bvalid  <= 1'b0;
            s_axi_dma_arready <= 1'b0;
            s_axi_dma_rvalid  <= 1'b0;
            s_axi_dma_rdata   <= 32'd0;
        end else begin
            // Write channel
            s_axi_dma_awready <= 1'b0;
            s_axi_dma_wready  <= 1'b0;
            if (dma_wr_fire && !s_axi_dma_awready) begin
                s_axi_dma_awready <= 1'b1;
                s_axi_dma_wready  <= 1'b1;
                s_axi_dma_bvalid  <= 1'b1;
                if (s_axi_dma_wstrb[0]) dma_mem[dma_axi_wr_idx][7:0]   <= s_axi_dma_wdata[7:0];
                if (s_axi_dma_wstrb[1]) dma_mem[dma_axi_wr_idx][15:8]  <= s_axi_dma_wdata[15:8];
                if (s_axi_dma_wstrb[2]) dma_mem[dma_axi_wr_idx][23:16] <= s_axi_dma_wdata[23:16];
                if (s_axi_dma_wstrb[3]) dma_mem[dma_axi_wr_idx][31:24] <= s_axi_dma_wdata[31:24];
            end else if (s_axi_dma_bvalid && s_axi_dma_bready) begin
                s_axi_dma_bvalid <= 1'b0;
            end

            // Read channel
            s_axi_dma_arready <= 1'b0;
            if (s_axi_dma_arvalid && !s_axi_dma_rvalid && !s_axi_dma_arready) begin
                s_axi_dma_arready <= 1'b1;
                s_axi_dma_rvalid  <= 1'b1;
                s_axi_dma_rdata   <= dma_mem[dma_axi_rd_idx];
            end else if (s_axi_dma_rvalid && s_axi_dma_rready) begin
                s_axi_dma_rvalid <= 1'b0;
            end
        end
    end

    // ---- Submodule instantiations -------------------------------------------
    zion_dma_engine #(
        .MEM_WORDS(DMA_MEM_WORDS),
        .ADDR_BITS(DMA_ADDR_BITS)
    ) u_dma (
        .clk_i         (aclk),
        .rst_n_i       (engine_rst_n),
        .start_i       (dma_start_pulse_q),
        .clear_status_i(dma_clear_pulse_q),
        .src_addr_i    (dma_src_q),
        .dst_addr_i    (dma_dst_q),
        .len_bytes_i   (dma_len_q),
        .busy_o        (dma_busy),
        .done_o        (dma_done),
        .error_o       (dma_error),
        .done_pulse_o  (dma_done_pulse),
        .error_pulse_o (dma_error_pulse),
        .mem_rd_en_o   (dma_mem_rd_en),
        .mem_rd_addr_o (dma_mem_rd_addr),
        .mem_rd_data_i (dma_mem_rd_data),
        .mem_wr_en_o   (dma_mem_wr_en),
        .mem_wr_addr_o (dma_mem_wr_addr),
        .mem_wr_data_o (dma_mem_wr_data)
    );

    zion_pwm #(
        .NUM_CH(NUM_IO)
    ) u_pwm (
        .clk_i      (aclk),
        .rst_n_i    (engine_rst_n),
        .core_en_i  (ctrl_q[0]),
        .ch_en_i    (pwm_ctrl_q[3:0]),
        .ch_inv_i   (pwm_ctrl_q[7:4]),
        .period_i   (pwm_period_q),
        .duty_flat_i({pwm_duty3_q, pwm_duty2_q, pwm_duty1_q, pwm_duty0_q}),
        .pwm_o      (pwm_out)
    );

    zion_input_capture #(
        .NUM_CH(NUM_IO)
    ) u_cap (
        .clk_i            (aclk),
        .rst_n_i          (engine_rst_n),
        .sync_i           (gpio_sync_i),
        .ch_en_i          (cap_ctrl_q[3:0]),
        .edge_falling_i   (cap_ctrl_q[7:4]),
        .clear_counters_i (cap_clear_pulse_q),
        .debounce_cycles_i(cap_debounce_q),
        .time_lo_i        (time_q[31:0]),
        .flag_clear_i     (cap_flag_clear_q),
        .debounced_o      (cap_debounced),
        .edge_flags_o     (cap_edge_flags),
        .edge_pulse_o     (cap_edge_pulse),
        .counts_flat_o    (cap_counts_flat),
        .ts_flat_o        (cap_ts_flat)
    );

    // ---- Status and output mux ----------------------------------------------
    wire hs_busy    = hs_q[0] && !hs_q[1] && !hs_q[2];
    wire core_busy  = dma_busy || hs_busy;
    wire core_ready = !core_busy && !fault_q;

    wire [31:0] status_word = {
        26'd0,
        wdg_expired_q,
        irq_pending_q,
        dma_done,
        fault_q,
        core_busy,
        core_ready
    };

    wire [31:0] dma_status_word = {
        29'd0,
        dma_error,
        dma_done,
        dma_busy
    };

    // Output mux: CONTROL[5] == 0 selects AXI GPIO (default), 1 selects PWM.
    assign gpio_out_o = ctrl_q[5] ? pwm_out : gpio_o_i;

    // Level-high interrupt output when global IRQ_EN (CONTROL[3]) is enabled.
    assign irq_o = irq_pending_q && ctrl_q[3];

    // ---- AXI4-Lite Control Register File + Core FSMs ------------------------
    wire ctrl_wr_fire = s_axi_ctrl_awvalid && s_axi_ctrl_wvalid && !s_axi_ctrl_bvalid;
    wire [11:0] ctrl_wr_addr = {s_axi_ctrl_awaddr[11:2], 2'b00};
    wire [11:0] ctrl_rd_addr = {s_axi_ctrl_araddr[11:2], 2'b00};

    always @(posedge aclk) begin
        if (!aresetn) begin
            s_axi_ctrl_awready <= 1'b0;
            s_axi_ctrl_wready  <= 1'b0;
            s_axi_ctrl_bvalid  <= 1'b0;
            s_axi_ctrl_arready <= 1'b0;
            s_axi_ctrl_rvalid  <= 1'b0;
            s_axi_ctrl_rdata   <= 32'd0;

            ctrl_q             <= 32'd0;
            irq_ack_q          <= 32'd0;
            fault_code_q       <= 32'd0;
            fault_q            <= 1'b0;
            irq_pending_q      <= 1'b0;

            dma_src_q          <= 32'd0;
            dma_dst_q          <= 32'd0;
            dma_len_q          <= 32'd0;
            dma_ctrl_q         <= 32'd0;
            dma_start_pulse_q  <= 1'b0;
            dma_clear_pulse_q  <= 1'b0;

            hs_q               <= 3'b000;
            hs_to_load_q       <= DEFAULT_HS_TO;
            hs_to_cnt_q        <= 32'd0;

            heartbeat_q        <= 32'd0;
            time_q             <= 64'd0;
            time_hi_snap_q     <= 32'd0;
            wdg_load_q         <= DEFAULT_WDG;
            wdg_cnt_q          <= DEFAULT_WDG;
            wdg_expired_q      <= 1'b0;

            pwm_ctrl_q         <= 8'd0;
            pwm_period_q       <= 32'd0;
            pwm_duty0_q        <= 32'd0;
            pwm_duty1_q        <= 32'd0;
            pwm_duty2_q        <= 32'd0;
            pwm_duty3_q        <= 32'd0;

            cap_ctrl_q         <= 8'd0;
            cap_debounce_q     <= 32'd0;
            cap_clear_pulse_q  <= 1'b0;
            cap_flag_clear_q   <= 4'd0;

            soft_rst_q         <= 1'b0;
        end else begin
            // Clear 1-cycle pulses
            s_axi_ctrl_awready <= 1'b0;
            s_axi_ctrl_wready  <= 1'b0;
            s_axi_ctrl_arready <= 1'b0;
            dma_start_pulse_q  <= 1'b0;
            dma_clear_pulse_q  <= 1'b0;
            cap_clear_pulse_q  <= 1'b0;
            cap_flag_clear_q   <= 4'd0;
            soft_rst_q         <= 1'b0;

            // Free-running counters
            heartbeat_q <= heartbeat_q + 32'd1;
            time_q      <= time_q + 64'd1;

            // Hardware watchdog timer (active when CONTROL.ENABLE & CONTROL.WDG_EN)
            if (ctrl_q[0] && ctrl_q[4] && !wdg_expired_q) begin
                if (wdg_cnt_q <= 32'd1) begin
                    wdg_cnt_q     <= 32'd0;
                    wdg_expired_q <= 1'b1;
                    fault_q       <= 1'b1;
                    fault_code_q  <= FAULT_WATCHDOG;
                    irq_pending_q <= 1'b1;
                end else begin
                    wdg_cnt_q <= wdg_cnt_q - 32'd1;
                end
            end else if (!ctrl_q[4]) begin
                wdg_cnt_q <= wdg_load_q;
            end

            // Handshake timeout countdown while CMD_VALID && !ACK_VALID && !TIMEOUT
            if (hs_busy && hs_to_load_q != 32'd0) begin
                if (hs_to_cnt_q <= 32'd1) begin
                    hs_to_cnt_q   <= 32'd0;
                    hs_q          <= 3'b100; // TIMEOUT
                    fault_q       <= 1'b1;
                    fault_code_q  <= FAULT_HS_TIMEOUT;
                    irq_pending_q <= 1'b1;
                end else begin
                    hs_to_cnt_q <= hs_to_cnt_q - 32'd1;
                end
            end

            // Hardware DMA completion / error events
            if (dma_done_pulse && dma_ctrl_q[1]) begin
                irq_pending_q <= 1'b1;
            end
            if (dma_error_pulse) begin
                fault_q       <= 1'b1;
                fault_code_q  <= FAULT_DMA_DESC;
                irq_pending_q <= 1'b1;
            end

            // Input capture edge events
            if (|cap_edge_pulse) begin
                irq_pending_q <= 1'b1;
            end

            // ---- AXI4-Lite Control Write ------------------------------------
            if (ctrl_wr_fire && !s_axi_ctrl_awready) begin
                s_axi_ctrl_awready <= 1'b1;
                s_axi_ctrl_wready  <= 1'b1;
                s_axi_ctrl_bvalid  <= 1'b1;

                case (ctrl_wr_addr)
                    REG_CONTROL: begin
                        if (s_axi_ctrl_wdata[1]) begin
                            // Self-clearing soft reset
                            soft_rst_q        <= 1'b1;
                            ctrl_q            <= s_axi_ctrl_wdata & ~32'h00000002;
                            fault_q           <= 1'b0;
                            fault_code_q      <= 32'd0;
                            irq_pending_q     <= 1'b0;
                            hs_q              <= 3'b000;
                            hs_to_cnt_q       <= 32'd0;
                            wdg_expired_q     <= 1'b0;
                            wdg_cnt_q         <= wdg_load_q;
                            dma_clear_pulse_q <= 1'b1;
                        end else begin
                            ctrl_q <= s_axi_ctrl_wdata;
                        end
                    end

                    REG_IRQ_ACK: begin
                        irq_ack_q <= s_axi_ctrl_wdata;
                        if (s_axi_ctrl_wdata != 32'd0) begin
                            irq_pending_q     <= 1'b0;
                            dma_clear_pulse_q <= 1'b1;
                            if (hs_q[0] && !hs_q[2]) begin
                                hs_q <= 3'b011; // CMD_VALID | ACK_VALID
                            end
                        end
                    end

                    REG_FAULT_CODE: begin
                        fault_code_q <= s_axi_ctrl_wdata;
                        if (s_axi_ctrl_wdata == 32'd0) begin
                            fault_q       <= 1'b0;
                            wdg_expired_q <= 1'b0;
                            wdg_cnt_q     <= wdg_load_q;
                        end else begin
                            fault_q <= 1'b1;
                        end
                    end

                    REG_DMA_SRC_LO:    dma_src_q <= s_axi_ctrl_wdata;
                    REG_DMA_DST_LO:    dma_dst_q <= s_axi_ctrl_wdata;
                    REG_DMA_LEN_BYTES: dma_len_q <= s_axi_ctrl_wdata;

                    REG_DMA_CONTROL: begin
                        dma_ctrl_q <= s_axi_ctrl_wdata & ~32'h00000001;
                        if (s_axi_ctrl_wdata[0]) begin
                            dma_start_pulse_q <= 1'b1;
                        end
                    end

                    REG_HANDSHAKE: begin
                        if (s_axi_ctrl_wdata[1] && !hs_q[0] && !s_axi_ctrl_wdata[0]) begin
                            // Ack without an active command -> timeout flag (matches Zion-HAL)
                            hs_q <= 3'b100;
                        end else begin
                            hs_q <= s_axi_ctrl_wdata[2:0];
                            if (s_axi_ctrl_wdata[0] && !s_axi_ctrl_wdata[1] && !s_axi_ctrl_wdata[2]) begin
                                hs_to_cnt_q <= hs_to_load_q;
                            end
                        end
                    end

                    REG_HEARTBEAT: begin
                        // Writing any value kicks/reloads the hardware watchdog.
                        wdg_cnt_q <= wdg_load_q;
                    end

                    REG_WDG_LOAD: begin
                        wdg_load_q <= s_axi_ctrl_wdata;
                        wdg_cnt_q  <= s_axi_ctrl_wdata;
                    end

                    REG_HS_TIMEOUT_LOAD: hs_to_load_q <= s_axi_ctrl_wdata;

                    REG_PWM_CTRL:   pwm_ctrl_q   <= s_axi_ctrl_wdata[7:0];
                    REG_PWM_PERIOD: pwm_period_q <= s_axi_ctrl_wdata;
                    REG_PWM_DUTY0:  pwm_duty0_q  <= s_axi_ctrl_wdata;
                    REG_PWM_DUTY1:  pwm_duty1_q  <= s_axi_ctrl_wdata;
                    REG_PWM_DUTY2:  pwm_duty2_q  <= s_axi_ctrl_wdata;
                    REG_PWM_DUTY3:  pwm_duty3_q  <= s_axi_ctrl_wdata;

                    REG_CAP_CTRL: begin
                        cap_ctrl_q <= s_axi_ctrl_wdata[7:0];
                        if (s_axi_ctrl_wdata[8]) begin
                            cap_clear_pulse_q <= 1'b1;
                        end
                    end

                    REG_CAP_DEBOUNCE: cap_debounce_q   <= s_axi_ctrl_wdata;
                    REG_CAP_STATE:    cap_flag_clear_q <= s_axi_ctrl_wdata[7:4];

                    default: ;
                endcase
            end else if (s_axi_ctrl_bvalid && s_axi_ctrl_bready) begin
                s_axi_ctrl_bvalid <= 1'b0;
            end

            // ---- AXI4-Lite Control Read -------------------------------------
            if (s_axi_ctrl_arvalid && !s_axi_ctrl_rvalid && !s_axi_ctrl_arready) begin
                s_axi_ctrl_arready <= 1'b1;
                s_axi_ctrl_rvalid  <= 1'b1;

                case (ctrl_rd_addr)
                    REG_ID:              s_axi_ctrl_rdata <= ZION_MAGIC;
                    REG_VERSION:         s_axi_ctrl_rdata <= ZION_VERSION;
                    REG_CONTROL:         s_axi_ctrl_rdata <= ctrl_q;
                    REG_STATUS:          s_axi_ctrl_rdata <= status_word;
                    REG_IRQ_ACK:         s_axi_ctrl_rdata <= irq_ack_q;
                    REG_FAULT_CODE:      s_axi_ctrl_rdata <= fault_code_q;
                    REG_DMA_SRC_LO:      s_axi_ctrl_rdata <= dma_src_q;
                    REG_DMA_DST_LO:      s_axi_ctrl_rdata <= dma_dst_q;
                    REG_DMA_LEN_BYTES:   s_axi_ctrl_rdata <= dma_len_q;
                    REG_DMA_CONTROL:     s_axi_ctrl_rdata <= dma_ctrl_q;
                    REG_DMA_STATUS:      s_axi_ctrl_rdata <= dma_status_word;
                    REG_HANDSHAKE:       s_axi_ctrl_rdata <= {29'd0, hs_q};
                    REG_HEARTBEAT:       s_axi_ctrl_rdata <= heartbeat_q;

                    REG_TIME_LO: begin
                        s_axi_ctrl_rdata <= time_q[31:0];
                        time_hi_snap_q   <= time_q[63:32];
                    end
                    REG_TIME_HI:         s_axi_ctrl_rdata <= time_hi_snap_q;
                    REG_WDG_LOAD:        s_axi_ctrl_rdata <= wdg_load_q;
                    REG_WDG_COUNT:       s_axi_ctrl_rdata <= wdg_cnt_q;
                    REG_HS_TIMEOUT_LOAD: s_axi_ctrl_rdata <= hs_to_load_q;

                    REG_PWM_CTRL:        s_axi_ctrl_rdata <= {24'd0, pwm_ctrl_q};
                    REG_PWM_PERIOD:      s_axi_ctrl_rdata <= pwm_period_q;
                    REG_PWM_DUTY0:       s_axi_ctrl_rdata <= pwm_duty0_q;
                    REG_PWM_DUTY1:       s_axi_ctrl_rdata <= pwm_duty1_q;
                    REG_PWM_DUTY2:       s_axi_ctrl_rdata <= pwm_duty2_q;
                    REG_PWM_DUTY3:       s_axi_ctrl_rdata <= pwm_duty3_q;

                    REG_CAP_CTRL:        s_axi_ctrl_rdata <= {24'd0, cap_ctrl_q};
                    REG_CAP_DEBOUNCE:    s_axi_ctrl_rdata <= cap_debounce_q;
                    REG_CAP_STATE:       s_axi_ctrl_rdata <= {24'd0, cap_edge_flags, cap_debounced};
                    REG_CAP_COUNT0:      s_axi_ctrl_rdata <= cap_counts_flat[31:0];
                    REG_CAP_COUNT1:      s_axi_ctrl_rdata <= cap_counts_flat[63:32];
                    REG_CAP_COUNT2:      s_axi_ctrl_rdata <= cap_counts_flat[95:64];
                    REG_CAP_COUNT3:      s_axi_ctrl_rdata <= cap_counts_flat[127:96];
                    REG_CAP_TS0:         s_axi_ctrl_rdata <= cap_ts_flat[31:0];
                    REG_CAP_TS1:         s_axi_ctrl_rdata <= cap_ts_flat[63:32];
                    REG_CAP_TS2:         s_axi_ctrl_rdata <= cap_ts_flat[95:64];
                    REG_CAP_TS3:         s_axi_ctrl_rdata <= cap_ts_flat[127:96];

                    default:             s_axi_ctrl_rdata <= 32'd0;
                endcase
            end else if (s_axi_ctrl_rvalid && s_axi_ctrl_rready) begin
                s_axi_ctrl_rvalid <= 1'b0;
            end
        end
    end

endmodule
