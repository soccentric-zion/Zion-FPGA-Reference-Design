// zion_ctrl.v — ZION v1.0 AXI4-Lite control/status register block.
//
// The Zion-HAL PS-PL contract reserves 0xA000_0000 for a "ZION" identification
// and control window. This module is the reference implementation of the
// control half of that contract; the 0xA001_0000 DMA window is intentionally
// not implemented yet (CAPS.DMA_PRESENT = 0).
//
// Register map (word offsets from the 0xA000_0000 base, see docs/address-map.md):
//   0x000  MAGIC       RO   0x5A494F4E ("ZION")
//   0x004  VERSION     RO   0x0001_0000 (v1.0)
//   0x008  SCRATCH     RW   free-running software scratch register
//   0x00C  CAPS        RO   bit 0 = control present, bit 1 = DMA present (0)
//   0x010  IRQ_STATUS  RW1C pending interrupt sources (no sources in v1)
//   0x014  IRQ_ENABLE  RW   interrupt source enables (no sources in v1)
//
// The AXI slave is deliberately small and synthesis-oriented: one outstanding
// write and one outstanding read, 32-bit data, 12-bit byte address.

`timescale 1ns / 1ps

module zion_ctrl #(
    parameter integer C_ADDR_WIDTH = 12
) (
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 clk CLK" *)
    (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME clk, ASSOCIATED_RESET resetn, ASSOCIATED_BUSIF s_axi, FREQ_HZ 100000000, PHASE 0.0" *)
    input  wire                      clk,
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 resetn RST" *)
    (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME resetn, POLARITY ACTIVE_LOW" *)
    input  wire                      resetn,

    (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME s_axi, PROTOCOL AXI4LITE, ADDR_WIDTH 12, DATA_WIDTH 32, FREQ_HZ 100000000, ID_WIDTH 0, NUM_READ_OUTSTANDING 1, NUM_WRITE_OUTSTANDING 1" *)
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWADDR" *)
    input  wire [C_ADDR_WIDTH-1:0]   s_axi_awaddr,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWPROT" *)
    input  wire [2:0]                s_axi_awprot,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWVALID" *)
    input  wire                      s_axi_awvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi AWREADY" *)
    output wire                      s_axi_awready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WDATA" *)
    input  wire [31:0]               s_axi_wdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WSTRB" *)
    input  wire [3:0]                s_axi_wstrb,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WVALID" *)
    input  wire                      s_axi_wvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi WREADY" *)
    output wire                      s_axi_wready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi BRESP" *)
    output wire [1:0]                s_axi_bresp,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi BVALID" *)
    output wire                      s_axi_bvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi BREADY" *)
    input  wire                      s_axi_bready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARADDR" *)
    input  wire [C_ADDR_WIDTH-1:0]   s_axi_araddr,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARPROT" *)
    input  wire [2:0]                s_axi_arprot,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARVALID" *)
    input  wire                      s_axi_arvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi ARREADY" *)
    output wire                      s_axi_arready,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RDATA" *)
    output wire [31:0]               s_axi_rdata,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RRESP" *)
    output wire [1:0]                s_axi_rresp,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RVALID" *)
    output wire                      s_axi_rvalid,
    (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 s_axi RREADY" *)
    input  wire                      s_axi_rready
);

    localparam [31:0] ZION_MAGIC   = 32'h5A49_4F4E; // "ZION"
    localparam [31:0] ZION_VERSION = 32'h0001_0000; // v1.0
    localparam [31:0] ZION_CAPS    = 32'h0000_0001; // control only, no DMA

    localparam [C_ADDR_WIDTH-3:0] A_MAGIC      = 0;
    localparam [C_ADDR_WIDTH-3:0] A_VERSION    = 1;
    localparam [C_ADDR_WIDTH-3:0] A_SCRATCH    = 2;
    localparam [C_ADDR_WIDTH-3:0] A_CAPS       = 3;
    localparam [C_ADDR_WIDTH-3:0] A_IRQ_STATUS = 4;
    localparam [C_ADDR_WIDTH-3:0] A_IRQ_ENABLE = 5;

    reg [31:0] scratch_q;
    reg [31:0] irq_status_q;
    reg [31:0] irq_enable_q;

    // ---- Write channel ------------------------------------------------------
    reg                        aw_full_q;
    reg                        w_full_q;
    reg [C_ADDR_WIDTH-1:0]     awaddr_q;
    reg [31:0]                 wdata_q;
    reg [3:0]                  wstrb_q;
    reg                        bvalid_q;
    reg [1:0]                  bresp_q;

    wire [C_ADDR_WIDTH-3:0] waddr_word = awaddr_q[C_ADDR_WIDTH-1:2];

    assign s_axi_awready = ~aw_full_q && ~bvalid_q;
    assign s_axi_wready  = ~w_full_q  && ~bvalid_q;
    assign s_axi_bvalid  = bvalid_q;
    assign s_axi_bresp   = bresp_q;

    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            aw_full_q    <= 1'b0;
            w_full_q     <= 1'b0;
            awaddr_q     <= {C_ADDR_WIDTH{1'b0}};
            wdata_q      <= 32'h0;
            wstrb_q      <= 4'h0;
            bvalid_q     <= 1'b0;
            bresp_q      <= 2'b00;
            scratch_q    <= 32'h0;
            irq_status_q <= 32'h0;
            irq_enable_q <= 32'h0;
        end else begin
            if (s_axi_awready && s_axi_awvalid) begin
                awaddr_q  <= s_axi_awaddr;
                aw_full_q <= 1'b1;
            end
            if (s_axi_wready && s_axi_wvalid) begin
                wdata_q  <= s_axi_wdata;
                wstrb_q  <= s_axi_wstrb;
                w_full_q <= 1'b1;
            end

            if (aw_full_q && w_full_q && !bvalid_q) begin
                case (waddr_word)
                    A_SCRATCH: begin
                        if (wstrb_q[0]) scratch_q[7:0]   <= wdata_q[7:0];
                        if (wstrb_q[1]) scratch_q[15:8]  <= wdata_q[15:8];
                        if (wstrb_q[2]) scratch_q[23:16] <= wdata_q[23:16];
                        if (wstrb_q[3]) scratch_q[31:24] <= wdata_q[31:24];
                    end
                    A_IRQ_STATUS: begin
                        // Write-one-to-clear pending source bits.
                        if (wstrb_q[0]) irq_status_q[7:0]   <= irq_status_q[7:0]   & ~wdata_q[7:0];
                        if (wstrb_q[1]) irq_status_q[15:8]  <= irq_status_q[15:8]  & ~wdata_q[15:8];
                        if (wstrb_q[2]) irq_status_q[23:16] <= irq_status_q[23:16] & ~wdata_q[23:16];
                        if (wstrb_q[3]) irq_status_q[31:24] <= irq_status_q[31:24] & ~wdata_q[31:24];
                    end
                    A_IRQ_ENABLE: begin
                        if (wstrb_q[0]) irq_enable_q[7:0]   <= wdata_q[7:0];
                        if (wstrb_q[1]) irq_enable_q[15:8]  <= wdata_q[15:8];
                        if (wstrb_q[2]) irq_enable_q[23:16] <= wdata_q[23:16];
                        if (wstrb_q[3]) irq_enable_q[31:24] <= wdata_q[31:24];
                    end
                    default: begin
                        // Reads of read-only registers and unmapped offsets complete
                        // with an OKAY response and no side effect.
                    end
                endcase
                bvalid_q  <= 1'b1;
                bresp_q   <= 2'b00;
                aw_full_q <= 1'b0;
                w_full_q  <= 1'b0;
            end else if (bvalid_q && s_axi_bready) begin
                bvalid_q <= 1'b0;
            end
        end
    end

    // ---- Read channel -------------------------------------------------------
    reg          rvalid_q;
    reg [31:0]   rdata_q;
    reg [1:0]    rresp_q;

    assign s_axi_arready = ~rvalid_q;
    assign s_axi_rvalid  = rvalid_q;
    assign s_axi_rdata   = rdata_q;
    assign s_axi_rresp   = rresp_q;

    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            rvalid_q <= 1'b0;
            rdata_q  <= 32'h0;
            rresp_q  <= 2'b00;
        end else begin
            if (s_axi_arready && s_axi_arvalid) begin
                rvalid_q <= 1'b1;
                rresp_q  <= 2'b00;
                case (s_axi_araddr[C_ADDR_WIDTH-1:2])
                    A_MAGIC:      rdata_q <= ZION_MAGIC;
                    A_VERSION:    rdata_q <= ZION_VERSION;
                    A_SCRATCH:    rdata_q <= scratch_q;
                    A_CAPS:       rdata_q <= ZION_CAPS;
                    A_IRQ_STATUS: rdata_q <= irq_status_q;
                    A_IRQ_ENABLE: rdata_q <= irq_enable_q;
                    default:      rdata_q <= 32'h0;
                endcase
            end else if (rvalid_q && s_axi_rready) begin
                rvalid_q <= 1'b0;
            end
        end
    end

    // Silence unused AXI protection-signal warnings: this register block has no
    // privilege/security decode in the reference design.
    wire _unused = &{1'b0, s_axi_awprot, s_axi_arprot};

endmodule
