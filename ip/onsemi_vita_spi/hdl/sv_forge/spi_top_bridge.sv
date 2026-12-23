////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module spi_top #(
    parameter integer gSIMULATION      = 0,
    parameter integer gSysClkSpeed     = 50,
    parameter integer gSpiClkSpeed     = 1000,
    parameter integer gUseFixedSpeed   = 1,
    parameter integer gDATA_WIDTH      = 26,
    parameter integer gTxMSB_FIRST     = 1,
    parameter integer gRxMSB_FIRST     = 1,
    parameter logic   gSCLK_POLARITY   = 1'b0,
    parameter logic   gCS_POLARITY     = 1'b1,
    parameter logic   gEN_POLARITY     = 1'b0,
    parameter logic   gMOSI_POLARITY   = 1'b0,
    parameter logic   gMISO_POLARITY   = 1'b0,
    parameter logic   gMISO_SAMPLE     = 1'b1,
    parameter logic   gMOSI_CLK        = 1'b0,
    parameter integer gSyncTriggerWidth,
    parameter integer gRWbitposition   = 0
) (
    input  logic                              CLOCK,
    input  logic                              RESET,
    input  logic [15:0]                       TIMING,
    output logic                              BUSY,
    input  logic [gSyncTriggerWidth-1:0]      synctriggers,
    input  logic [3:0]                        sync1_select,
    input  logic [3:0]                        sync2_select,
    output logic                              APP_RDFIFO_CLK,
    output logic                              APP_RDFIFO_EN,
    input  logic [31:0]                       APP_RDFIFO_DATA_OUT,
    input  logic                              APP_RDFIFO_EMPTY,
    output logic                              APP_WRFIFO_CLK,
    output logic                              APP_WRFIFO_EN,
    output logic [31:0]                       APP_WRFIFO_DATA_IN,
    input  logic                              APP_WRFIFO_FULL,
    output logic                              ERROR,
    output logic                              SCLK,
    output logic                              MOSI,
    input  logic                              MISO,
    output logic                              CS,
    output logic                              EN
);

    logic                             SPI_START;
    logic                             SPI_BUSY;
    logic [gDATA_WIDTH-1:0]           SPI_DATA_TX;
    logic [gDATA_WIDTH-1:0]           SPI_DATA_RX;

    spi_seq #(
        .gSIMULATION       (gSIMULATION),
        .gSysClkSpeed      (gSysClkSpeed),
        .gDATA_WIDTH       (gDATA_WIDTH),
        .gSyncTriggerWidth (gSyncTriggerWidth),
        .gRWbitposition    (gRWbitposition)
    ) the_spi_seq (
        .CLK                 (CLOCK),
        .RESET               (RESET),
        .BUSY                (BUSY),
        .synctriggers        (synctriggers),
        .sync1_select        (sync1_select),
        .sync2_select        (sync2_select),
        .APP_RDFIFO_CLK      (APP_RDFIFO_CLK),
        .APP_RDFIFO_EN       (APP_RDFIFO_EN),
        .APP_RDFIFO_DATA_OUT (APP_RDFIFO_DATA_OUT),
        .APP_RDFIFO_EMPTY    (APP_RDFIFO_EMPTY),
        .APP_WRFIFO_CLK      (APP_WRFIFO_CLK),
        .APP_WRFIFO_EN       (APP_WRFIFO_EN),
        .APP_WRFIFO_DATA_IN  (APP_WRFIFO_DATA_IN),
        .APP_WRFIFO_FULL     (APP_WRFIFO_FULL),
        .ERROR               (ERROR),
        .SPI_START           (SPI_START),
        .SPI_BUSY            (SPI_BUSY),
        .SPI_DATA_TX         (SPI_DATA_TX),
        .SPI_DATA_RX         (SPI_DATA_RX)
    );

    spi_lowlevel #(
        .gSIMULATION    (gSIMULATION),
        .gSysClkSpeed   (gSysClkSpeed),
        .gSpiClkSpeed   (1000),
        .gUseFixedSpeed (0),
        .gDATA_WIDTH    (26),
        .gTxMSB_FIRST   (1),
        .gRxMSB_FIRST   (1),
        .gSCLK_POLARITY (1'b0),
        .gCS_POLARITY   (1'b1),
        .gEN_POLARITY   (1'b0),
        .gMOSI_POLARITY (1'b0),
        .gMISO_POLARITY (1'b0),
        .gMISO_SAMPLE   (1'b0),
        .gMOSI_CLK      (1'b0)
    ) the_spi_lowlevel (
        .CLK         (CLOCK),
        .RESET       (RESET),
        .START       (SPI_START),
        .BUSY        (SPI_BUSY),
        .SPI_DATA_TX (SPI_DATA_TX),
        .SPI_DATA_RX (SPI_DATA_RX),
        .TIMING      (TIMING),
        .SCLK        (SCLK),
        .MOSI        (MOSI),
        .MISO        (MISO),
        .CS          (CS),
        .EN          (EN)
    );

endmodule
