////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module onsemi_vita_spi_v3_1_S00_AXI #(
    parameter string  C_FAMILY             = "zynq",
    parameter integer C_S_AXI_DATA_WIDTH   = 32,
    parameter integer C_S_AXI_ADDR_WIDTH   = 8
) (
    input  logic                                   clk,
    input  logic                                   reset,
    input  logic                                   oe,
    output logic                                   io_vita_spi_sclk,
    output logic                                   io_vita_spi_ssel_n,
    output logic                                   io_vita_spi_mosi,
    input  logic                                   io_vita_spi_miso,
    output logic [95:0]                            debug_spi_o,
    input  logic                                   S_AXI_ACLK,
    input  logic                                   S_AXI_ARESETN,
    input  logic [C_S_AXI_ADDR_WIDTH-1:0]          S_AXI_AWADDR,
    input  logic [2:0]                             S_AXI_AWPROT,
    input  logic                                   S_AXI_AWVALID,
    output logic                                   S_AXI_AWREADY,
    input  logic [C_S_AXI_DATA_WIDTH-1:0]          S_AXI_WDATA,
    input  logic [(C_S_AXI_DATA_WIDTH/8)-1:0]      S_AXI_WSTRB,
    input  logic                                   S_AXI_WVALID,
    output logic                                   S_AXI_WREADY,
    output logic [1:0]                             S_AXI_BRESP,
    output logic                                   S_AXI_BVALID,
    input  logic                                   S_AXI_BREADY,
    input  logic [C_S_AXI_ADDR_WIDTH-1:0]          S_AXI_ARADDR,
    input  logic [2:0]                             S_AXI_ARPROT,
    input  logic                                   S_AXI_ARVALID,
    output logic                                   S_AXI_ARREADY,
    output logic [C_S_AXI_DATA_WIDTH-1:0]          S_AXI_RDATA,
    output logic [1:0]                             S_AXI_RRESP,
    output logic                                   S_AXI_RVALID,
    input  logic                                   S_AXI_RREADY
);

    logic [C_S_AXI_ADDR_WIDTH-1:0] axi_awaddr;
    logic                          axi_awready;
    logic                          axi_wready;
    logic [1:0]                    axi_bresp;
    logic                          axi_bvalid;
    logic [C_S_AXI_ADDR_WIDTH-1:0] axi_araddr;
    logic                          axi_arready;
    logic [C_S_AXI_DATA_WIDTH-1:0] axi_rdata;
    logic [1:0]                    axi_rresp;
    logic                          axi_rvalid;

    localparam integer ADDR_LSB          = (C_S_AXI_DATA_WIDTH/32) + 1;
    localparam integer OPT_MEM_ADDR_BITS = 5;

    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg4;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg5;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg6;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg7;
    logic                          slv_reg_rden;
    logic                          slv_reg_wren;
    logic [C_S_AXI_DATA_WIDTH-1:0] reg_data_out;
    integer                        byte_index;

    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg4_r1;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg7_r1;

    logic                          host_spi_clk;
    logic                          host_spi_reset;
    logic [15:0]                   host_spi_timing;
    logic                          host_spi_status_busy;
    logic                          host_spi_status_error;
    logic                          host_spi_txfifo_clk;
    logic                          host_spi_txfifo_wen_a1;
    logic                          host_spi_txfifo_wen;
    logic [31:0]                   host_spi_txfifo_din;
    logic                          host_spi_txfifo_full;
    logic                          host_spi_rxfifo_clk;
    logic                          host_spi_rxfifo_ren;
    logic [31:0]                   host_spi_rxfifo_dout;
    logic                          host_spi_rxfifo_empty;

    localparam logic [31:0] CORE_VERSION = 32'h03030000;
    localparam logic [31:0] CORE_ID      = 32'h4F4E5653;

    assign S_AXI_AWREADY = axi_awready;
    assign S_AXI_WREADY  = axi_wready;
    assign S_AXI_BRESP   = axi_bresp;
    assign S_AXI_BVALID  = axi_bvalid;
    assign S_AXI_ARREADY = axi_arready;
    assign S_AXI_RDATA   = axi_rdata;
    assign S_AXI_RRESP   = axi_rresp;
    assign S_AXI_RVALID  = axi_rvalid;

    always_ff @(posedge S_AXI_ACLK) begin
        if (S_AXI_ARESETN == 1'b0) begin
            axi_awready <= 1'b0;
        end else begin
            if ((axi_awready == 1'b0) && (S_AXI_AWVALID == 1'b1) && (S_AXI_WVALID == 1'b1)) begin
                axi_awready <= 1'b1;
            end else begin
                axi_awready <= 1'b0;
            end
        end
    end

    always_ff @(posedge S_AXI_ACLK) begin
        if (S_AXI_ARESETN == 1'b0) begin
            axi_awaddr <= {C_S_AXI_ADDR_WIDTH{1'b0}};
        end else begin
            if ((axi_awready == 1'b0) && (S_AXI_AWVALID == 1'b1) && (S_AXI_WVALID == 1'b1)) begin
                axi_awaddr <= S_AXI_AWADDR;
            end
        end
    end

    always_ff @(posedge S_AXI_ACLK) begin
        if (S_AXI_ARESETN == 1'b0) begin
            axi_wready <= 1'b0;
        end else begin
            if ((axi_wready == 1'b0) && (S_AXI_WVALID == 1'b1) && (S_AXI_AWVALID == 1'b1)) begin
                axi_wready <= 1'b1;
            end else begin
                axi_wready <= 1'b0;
            end
        end
    end

    assign slv_reg_wren = axi_wready & S_AXI_WVALID & axi_awready & S_AXI_AWVALID;

    always_ff @(posedge S_AXI_ACLK) begin : slv_reg_write_proc
        logic [OPT_MEM_ADDR_BITS:0] loc_addr;
        if (S_AXI_ARESETN == 1'b0) begin
            slv_reg4 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg5 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg6 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg7 <= {C_S_AXI_DATA_WIDTH{1'b0}};
        end else begin
            loc_addr = axi_awaddr[ADDR_LSB + OPT_MEM_ADDR_BITS : ADDR_LSB];
            if (slv_reg_wren == 1'b1) begin
                case (loc_addr)
                    6'b000100: begin
                        for (int i = 0; i < (C_S_AXI_DATA_WIDTH/8); i++) begin
                            if (S_AXI_WSTRB[i] == 1'b1) begin
                                slv_reg4[i*8 +: 8] <= S_AXI_WDATA[i*8 +: 8];
                            end
                        end
                    end
                    6'b000101: begin
                        for (int i = 0; i < (C_S_AXI_DATA_WIDTH/8); i++) begin
                            if (S_AXI_WSTRB[i] == 1'b1) begin
                                slv_reg5[i*8 +: 8] <= S_AXI_WDATA[i*8 +: 8];
                            end
                        end
                    end
                    6'b000110: begin
                        for (int i = 0; i < (C_S_AXI_DATA_WIDTH/8); i++) begin
                            if (S_AXI_WSTRB[i] == 1'b1) begin
                                slv_reg6[i*8 +: 8] <= S_AXI_WDATA[i*8 +: 8];
                            end
                        end
                    end
                    6'b000111: begin
                        for (int i = 0; i < (C_S_AXI_DATA_WIDTH/8); i++) begin
                            if (S_AXI_WSTRB[i] == 1'b1) begin
                                slv_reg7[i*8 +: 8] <= S_AXI_WDATA[i*8 +: 8];
                            end
                        end
                    end
                    default: begin
                        slv_reg4 <= slv_reg4;
                        slv_reg5 <= slv_reg5;
                        slv_reg6 <= slv_reg6;
                        slv_reg7 <= slv_reg7;
                    end
                endcase
            end
        end
    end

    always_ff @(posedge S_AXI_ACLK) begin
        if (S_AXI_ARESETN == 1'b0) begin
            axi_bvalid <= 1'b0;
            axi_bresp  <= 2'b00;
        end else begin
            if ((axi_awready == 1'b1) && (S_AXI_AWVALID == 1'b1) && (axi_wready == 1'b1) && (S_AXI_WVALID == 1'b1) && (axi_bvalid == 1'b0)) begin
                axi_bvalid <= 1'b1;
                axi_bresp  <= 2'b00;
            end else if ((S_AXI_BREADY == 1'b1) && (axi_bvalid == 1'b1)) begin
                axi_bvalid <= 1'b0;
            end
        end
    end

    always_ff @(posedge S_AXI_ACLK) begin
        if (S_AXI_ARESETN == 1'b0) begin
            axi_arready <= 1'b0;
            axi_araddr  <= {C_S_AXI_ADDR_WIDTH{1'b1}};
        end else begin
            if ((axi_arready == 1'b0) && (S_AXI_ARVALID == 1'b1)) begin
                axi_arready <= 1'b1;
                axi_araddr  <= S_AXI_ARADDR;
            end else begin
                axi_arready <= 1'b0;
            end
        end
    end

    always_ff @(posedge S_AXI_ACLK) begin
        if (S_AXI_ARESETN == 1'b0) begin
            axi_rvalid <= 1'b0;
            axi_rresp  <= 2'b00;
        end else begin
            if ((axi_arready == 1'b1) && (S_AXI_ARVALID == 1'b1) && (axi_rvalid == 1'b0)) begin
                axi_rvalid <= 1'b1;
                axi_rresp  <= 2'b00;
            end else if ((axi_rvalid == 1'b1) && (S_AXI_RREADY == 1'b1)) begin
                axi_rvalid <= 1'b0;
            end
        end
    end

    assign slv_reg_rden = axi_arready & S_AXI_ARVALID & (~axi_rvalid);

    always_comb begin : slv_reg_read_mux
        logic [OPT_MEM_ADDR_BITS:0] loc_addr;
        if (S_AXI_ARESETN == 1'b0) begin
            reg_data_out = {C_S_AXI_DATA_WIDTH{1'b1}};
        end else begin
            loc_addr = axi_araddr[ADDR_LSB + OPT_MEM_ADDR_BITS : ADDR_LSB];
            case (loc_addr)
                6'b000000: reg_data_out = CORE_VERSION;
                6'b000001: reg_data_out = CORE_ID;
                6'b000100: reg_data_out = slv_reg4_r1;
                6'b000101: reg_data_out = slv_reg5;
                6'b000110: reg_data_out = slv_reg6;
                6'b000111: reg_data_out = slv_reg7_r1;
                default:   reg_data_out = {C_S_AXI_DATA_WIDTH{1'b0}};
            endcase
        end
    end

    always_ff @(posedge S_AXI_ACLK) begin
        if (S_AXI_ARESETN == 1'b0) begin
            axi_rdata <= {C_S_AXI_DATA_WIDTH{1'b0}};
        end else begin
            if (slv_reg_rden == 1'b1) begin
                axi_rdata <= reg_data_out;
            end
        end
    end

    assign host_spi_clk        = S_AXI_ACLK;
    assign host_spi_txfifo_clk = S_AXI_ACLK;
    assign host_spi_rxfifo_clk = S_AXI_ACLK;

    always_ff @(posedge S_AXI_ACLK) begin : host_spi_process
        logic [OPT_MEM_ADDR_BITS:0] loc_addr;
        if (S_AXI_ARESETN == 1'b0) begin
            host_spi_reset         <= 1'b0;
            host_spi_timing        <= 16'b0;
            host_spi_txfifo_wen_a1 <= 1'b0;
            host_spi_txfifo_wen    <= 1'b0;
            host_spi_txfifo_din    <= 32'b0;
            host_spi_rxfifo_ren    <= 1'b0;
            slv_reg4_r1            <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg7_r1            <= {C_S_AXI_DATA_WIDTH{1'b0}};
        end else begin
            loc_addr = axi_awaddr[ADDR_LSB + OPT_MEM_ADDR_BITS : ADDR_LSB];

            host_spi_reset <= slv_reg4[1];
            slv_reg4_r1 <= {7'b0000000, host_spi_rxfifo_empty,
                            7'b0000000, host_spi_txfifo_full,
                            6'b000000, host_spi_status_error, host_spi_status_busy,
                            6'b000000, host_spi_reset, 1'b0};

            host_spi_timing <= slv_reg5[15:0];

            if ((slv_reg_wren == 1'b1) && (loc_addr == 6'b000110)) begin
                host_spi_txfifo_wen_a1 <= 1'b1;
            end else begin
                host_spi_txfifo_wen_a1 <= 1'b0;
            end
            host_spi_txfifo_wen <= host_spi_txfifo_wen_a1;
            host_spi_txfifo_din <= slv_reg6;

            if ((slv_reg_wren == 1'b1) && (loc_addr == 6'b000111)) begin
                host_spi_rxfifo_ren <= 1'b1;
            end else begin
                host_spi_rxfifo_ren <= 1'b0;
            end

            slv_reg7_r1 <= host_spi_rxfifo_dout;
        end
    end

    onsemi_vita_spi_core #(
        .C_FAMILY (C_FAMILY)
    ) onsemi_vita_spicore_inst (
        .oe                   (oe),
        .host_spi_clk         (host_spi_clk),
        .host_spi_reset       (host_spi_reset),
        .host_spi_timing      (host_spi_timing),
        .host_spi_status_busy (host_spi_status_busy),
        .host_spi_status_error(host_spi_status_error),
        .host_spi_txfifo_clk  (host_spi_txfifo_clk),
        .host_spi_txfifo_wen  (host_spi_txfifo_wen),
        .host_spi_txfifo_din  (host_spi_txfifo_din),
        .host_spi_txfifo_full (host_spi_txfifo_full),
        .host_spi_rxfifo_clk  (host_spi_rxfifo_clk),
        .host_spi_rxfifo_ren  (host_spi_rxfifo_ren),
        .host_spi_rxfifo_dout (host_spi_rxfifo_dout),
        .host_spi_rxfifo_empty(host_spi_rxfifo_empty),
        .io_vita_spi_sclk     (io_vita_spi_sclk),
        .io_vita_spi_ssel_n   (io_vita_spi_ssel_n),
        .io_vita_spi_mosi     (io_vita_spi_mosi),
        .io_vita_spi_miso     (io_vita_spi_miso),
        .debug_spi_o          (debug_spi_o)
    );

endmodule
