////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////
module spi_lowlevel #(
  parameter integer gSIMULATION    = 0,

  parameter integer gSysClkSpeed   = 50,    // Clock Speed in MHz
  parameter integer gSpiClkSpeed   = 1000,  // SPI Clock Speed in kHz
  parameter integer gUseFixedSpeed = 1,     // 0: use timing input 1: use SysClkSpeed/SpiClkSpeed generics

  parameter integer gDATA_WIDTH    = 16,
  parameter integer gTxMSB_FIRST   = 1,
  parameter integer gRxMSB_FIRST   = 1,

  parameter logic gSCLK_POLARITY   = 1'b0, // '0': idle low, '1': idle high
  parameter logic gCS_POLARITY     = 1'b1, // '0': active high, '1': active low
  parameter logic gEN_POLARITY     = 1'b0, // '0': normal, '1': invert
  parameter logic gMOSI_POLARITY   = 1'b0, // '0': normal, '1': invert
  parameter logic gMISO_POLARITY   = 1'b0, // '0': normal, '1': invert

  parameter logic gMISO_SAMPLE     = 1'b0, // '0': sample on rising edge, '1': sample on falling edge
  parameter logic gMOSI_CLK        = 1'b0  // '0': clock out on rising edge, '1': clock out on falling edge
) (
  // Control signals
  input  logic                    CLK,
  input  logic                    RESET,

  input  logic                    START,
  output logic                    BUSY,

  input  logic [gDATA_WIDTH-1:0]  SPI_DATA_TX,
  output logic [gDATA_WIDTH-1:0]  SPI_DATA_RX,

  input  logic [15:0]             TIMING,

  // SPI
  output logic                    SCLK,
  output logic                    MOSI,
  input  logic                    MISO,
  output logic                    CS,
  output logic                    EN
);

  // Types and signals for SPI control
  typedef enum logic [2:0] {
    Idle,
    Bridge,
    CS_Active,
    First_Clk_Low,
    Clk_High,
    Clk_Low,
    Enable_Active
  } clockstateTP;

  clockstateTP clockstate;

  integer TxIndex;
  integer RxIndex;

  logic [gDATA_WIDTH-1:0] TxWord;
  logic [gDATA_WIDTH-1:0] RxWord;

  logic [16:0] TimerCnt;
  logic [16:0] Counter;

  logic [15:0] ClockCounter;

  logic ClockOut;
  logic SampleIn;

  // Timing selection
  generate
    if (gUseFixedSpeed == 0) begin : variable_timing
      assign TimerCnt = {1'b0, TIMING[15:0]};
    end else if (gUseFixedSpeed > 0) begin : fixed_timing
      localparam integer TimerDiv =
          $rtoi(($itor(gSysClkSpeed * 1000) / $itor(gSpiClkSpeed)) + 0.5) - 2;
      localparam logic [16:0] TimerFixed = TimerDiv;
      assign TimerCnt = TimerFixed;
    end
  endgenerate

  // CNTR process
  always_ff @(posedge CLK or posedge RESET) begin
    if (RESET == 1'b1) begin
      Counter <= 17'h10000;
    end else begin
      if (Counter[16] == 1'b1) begin
        Counter <= TimerCnt;
      end else begin
        Counter <= Counter - 17'd1;
      end
    end
  end

  // CLOCK process
  always_ff @(posedge CLK or posedge RESET) begin
    if (RESET == 1'b1) begin
      BUSY         <= 1'b0;

      SCLK         <= gSCLK_POLARITY;
      CS           <= gCS_POLARITY;
      EN           <= gEN_POLARITY;

      ClockOut     <= 1'b0;
      SampleIn     <= 1'b0;

      ClockCounter <= 16'd0;

      clockstate   <= Idle;
    end else begin
      ClockOut <= 1'b0;
      SampleIn <= 1'b0;

      case (clockstate)
        Idle: begin
          BUSY <= 1'b0;
          if (START == 1'b1) begin
            ClockCounter <= gDATA_WIDTH - 2;
            BUSY         <= 1'b1;
            clockstate   <= Bridge;
          end
        end

        Bridge: begin
          if (Counter[16] == 1'b1) begin
            CS         <= ~gCS_POLARITY;
            clockstate <= CS_Active;
          end
        end

        CS_Active: begin
          if (Counter[16] == 1'b1) begin
            ClockOut   <= ~gMOSI_CLK;
            SCLK       <= gSCLK_POLARITY;
            clockstate <= First_Clk_Low;
          end
        end

        First_Clk_Low: begin
          if (Counter[16] == 1'b1) begin
            ClockOut   <= gMOSI_CLK;
            SCLK       <= ~gSCLK_POLARITY;
            clockstate <= Clk_High;
          end
        end

        Clk_Low: begin
          if (Counter[16] == 1'b1) begin
            ClockOut   <= gMOSI_CLK;
            SampleIn   <= gMISO_SAMPLE;
            SCLK       <= ~gSCLK_POLARITY;
            clockstate <= Clk_High;
          end
        end

        Clk_High: begin
          if (Counter[16] == 1'b1) begin
            if (ClockCounter[15] == 1'b1) begin
              SCLK       <= gSCLK_POLARITY;
              EN         <= ~gEN_POLARITY;
              SampleIn   <= ~gMISO_SAMPLE;
              clockstate <= Enable_Active;
            end else begin
              ClockCounter <= ClockCounter - 16'd1;
              ClockOut     <= ~gMOSI_CLK;
              SampleIn     <= ~gMISO_SAMPLE;
              SCLK         <= gSCLK_POLARITY;
              clockstate   <= Clk_Low;
            end
          end
        end

        Enable_Active: begin
          if (Counter[16] == 1'b1) begin
            EN         <= gEN_POLARITY;
            CS         <= gCS_POLARITY;
            SampleIn   <= gMISO_SAMPLE;
            clockstate <= Idle;
          end
        end

        default: begin
        end
      endcase
    end
  end

  // Tx bit ordering
  generate
    if (gTxMSB_FIRST > 0) begin : TxMSBFirstGen
      for (genvar i = 0; i <= (gDATA_WIDTH-1); i = i + 1) begin : genloop
        assign TxWord[i] = SPI_DATA_TX[(gDATA_WIDTH-1)-i];
      end
    end else if (gTxMSB_FIRST == 0) begin : TxMSBLastGen
      assign TxWord = SPI_DATA_TX;
    end
  endgenerate

  // Rx bit ordering
  generate
    if (gRxMSB_FIRST > 0) begin : RxMSBFirstGen
      for (genvar i = 0; i <= (gDATA_WIDTH-1); i = i + 1) begin : genloop
        assign SPI_DATA_RX[i] = RxWord[(gDATA_WIDTH-1)-i];
      end
    end else if (gRxMSB_FIRST == 0) begin : RxMSBLasttGen
      assign SPI_DATA_RX = RxWord;
    end
  endgenerate

  // Data transfer process
  always_ff @(posedge CLK or posedge RESET) begin
    if (RESET == 1'b1) begin
      RxWord  <= '0;

      TxIndex <= 0;
      RxIndex <= 0;

      MOSI    <= 1'b0;
    end else begin
      if (START == 1'b1) begin
        TxIndex <= 0;
      end else if (ClockOut == 1'b1) begin
        if (gMOSI_POLARITY == 1'b0) begin
          MOSI <= TxWord[TxIndex];
        end else begin
          MOSI <= ~TxWord[TxIndex];
        end
        TxIndex <= TxIndex + 1;
      end

      if (START == 1'b1) begin
        RxIndex <= 0;
      end else if (SampleIn == 1'b1) begin
        if (gMISO_POLARITY == 1'b0) begin
          RxWord[RxIndex] <= MISO;
        end else begin
          RxWord[RxIndex] <= ~MISO;
        end
        RxIndex <= RxIndex + 1;
      end
    end
  end

endmodule
