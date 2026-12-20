////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module onsemi_vita_spi_core #(
    parameter string C_FAMILY = "zynq"
) (
    input  logic        oe,
    input  logic        host_spi_clk,
    input  logic        host_spi_reset,
    input  logic [15:0] host_spi_timing,
    output logic        host_spi_status_busy,
    output logic        host_spi_status_error,
    input  logic        host_spi_txfifo_clk,
    input  logic        host_spi_txfifo_wen,
    input  logic [31:0] host_spi_txfifo_din,
    output logic        host_spi_txfifo_full,
    input  logic        host_spi_rxfifo_clk,
    input  logic        host_spi_rxfifo_ren,
    output logic [31:0] host_spi_rxfifo_dout,
    output logic        host_spi_rxfifo_empty,
    output logic        io_vita_spi_sclk,
    output logic        io_vita_spi_ssel_n,
    output logic        io_vita_spi_mosi,
    input  logic        io_vita_spi_miso,
    output logic [95:0] debug_spi_o
);

    logic        vita_spi_status_busy;
    logic        vita_spi_status_error;

    logic        vita_spi_txfifo_clk;
    logic        vita_spi_txfifo_ren;
    logic [31:0] vita_spi_txfifo_dout;
    logic        vita_spi_txfifo_empty;

    logic        vita_spi_rxfifo_clk;
    logic        vita_spi_rxfifo_wen;
    logic [31:0] vita_spi_rxfifo_din;
    logic        vita_spi_rxfifo_full;

    logic        oe_n;

    logic        vita_spi_sclk_o;
    logic        vita_spi_ssel_n_o;
    logic        vita_spi_mosi_o;

    logic        vita_spi_sclk_t;
    logic        vita_spi_ssel_n_t;
    logic        vita_spi_mosi_t;

    spi_top #(
        .gSIMULATION       (0),
        .gSysClkSpeed      (50),
        .gSpiClkSpeed      (1000),
        .gUseFixedSpeed    (0),
        .gDATA_WIDTH       (26),
        .gTxMSB_FIRST      (1),
        .gRxMSB_FIRST      (1),
        .gSCLK_POLARITY    (1'b0),
        .gCS_POLARITY      (1'b1),
        .gEN_POLARITY      (1'b0),
        .gMOSI_POLARITY    (1'b0),
        .gMISO_POLARITY    (1'b0),
        .gMISO_SAMPLE      (1'b0),
        .gMOSI_CLK         (1'b0),
        .gSyncTriggerWidth (10),
        .gRWbitposition    (16)
    ) vita_spi (
        .CLOCK                 (host_spi_clk),
        .RESET                 (host_spi_reset),
        .TIMING                (host_spi_timing),
        .BUSY                  (vita_spi_status_busy),
        .synctriggers          (10'b0000000000),
        .sync1_select          (4'b0000),
        .sync2_select          (4'b0000),
        .APP_RDFIFO_CLK        (vita_spi_txfifo_clk),
        .APP_RDFIFO_EN         (vita_spi_txfifo_ren),
        .APP_RDFIFO_DATA_OUT   (vita_spi_txfifo_dout),
        .APP_RDFIFO_EMPTY      (vita_spi_txfifo_empty),
        .APP_WRFIFO_CLK        (vita_spi_rxfifo_clk),
        .APP_WRFIFO_EN         (vita_spi_rxfifo_wen),
        .APP_WRFIFO_DATA_IN    (vita_spi_rxfifo_din),
        .APP_WRFIFO_FULL       (vita_spi_rxfifo_full),
        .ERROR                 (vita_spi_status_error),
        .SCLK                  (vita_spi_sclk_o),
        .MOSI                  (vita_spi_mosi_o),
        .MISO                  (io_vita_spi_miso),
        .CS                    (vita_spi_ssel_n_o),
        .EN                    ()
    );

    assign host_spi_status_busy  = vita_spi_status_busy;
    assign host_spi_status_error = vita_spi_status_error;

    afifo_32 #(
        .C_FAMILY (C_FAMILY)
    ) vita_spi_txfifo_l (
        .rst   (host_spi_reset),
        .wr_clk(host_spi_txfifo_clk),
        .wr_en (host_spi_txfifo_wen),
        .din   (host_spi_txfifo_din),
        .rd_clk(vita_spi_txfifo_clk),
        .rd_en (vita_spi_txfifo_ren),
        .dout  (vita_spi_txfifo_dout),
        .empty (vita_spi_txfifo_empty),
        .full  (host_spi_txfifo_full)
    );

    afifo_32 #(
        .C_FAMILY (C_FAMILY)
    ) vita_spi_rxfifo_l (
        .rst   (host_spi_reset),
        .wr_clk(vita_spi_rxfifo_clk),
        .wr_en (vita_spi_rxfifo_wen),
        .din   (vita_spi_rxfifo_din),
        .rd_clk(host_spi_rxfifo_clk),
        .rd_en (host_spi_rxfifo_ren),
        .dout  (host_spi_rxfifo_dout),
        .empty (host_spi_rxfifo_empty),
        .full  (vita_spi_rxfifo_full)
    );

    assign oe_n = ~oe;

    assign vita_spi_sclk_t   = oe_n;
    assign vita_spi_ssel_n_t = oe_n;
    assign vita_spi_mosi_t   = oe_n;

    OBUFT OBUFT_vita_spi_sclk (
        .O (io_vita_spi_sclk),
        .I (vita_spi_sclk_o),
        .T (vita_spi_sclk_t)
    );

    OBUFT OBUFT_vita_spi_ssel_n (
        .O (io_vita_spi_ssel_n),
        .I (vita_spi_ssel_n_o),
        .T (vita_spi_ssel_n_t)
    );

    OBUFT OBUFT_vita_spi_mosi (
        .O (io_vita_spi_mosi),
        .I (vita_spi_mosi_o),
        .T (vita_spi_mosi_t)
    );

    always_ff @(posedge host_spi_clk) begin
        debug_spi_o[15:0]  <= host_spi_timing;
        debug_spi_o[16]    <= vita_spi_sclk_o;
        debug_spi_o[17]    <= vita_spi_ssel_n_o;
        debug_spi_o[18]    <= vita_spi_mosi_o;
        debug_spi_o[19]    <= io_vita_spi_miso;
        debug_spi_o[20]    <= 1'b0;
        debug_spi_o[21]    <= host_spi_txfifo_wen;
        debug_spi_o[22]    <= host_spi_rxfifo_ren;
        debug_spi_o[23]    <= 1'b0;
        debug_spi_o[24]    <= 1'b0;
        debug_spi_o[25]    <= host_spi_reset;
        debug_spi_o[26]    <= vita_spi_status_busy;
        debug_spi_o[27]    <= vita_spi_status_error;
        debug_spi_o[28]    <= vita_spi_rxfifo_wen;
        debug_spi_o[29]    <= vita_spi_txfifo_ren;
        debug_spi_o[30]    <= vita_spi_rxfifo_full;
        debug_spi_o[31]    <= vita_spi_txfifo_empty;
        debug_spi_o[63:32] <= vita_spi_rxfifo_din;
        debug_spi_o[95:64] <= vita_spi_txfifo_dout;
    end

endmodule
