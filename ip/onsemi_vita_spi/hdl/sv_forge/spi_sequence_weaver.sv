////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////
module spi_seq #(
  parameter integer gSIMULATION       = 0,
  parameter integer gSysClkSpeed      = 50,
  parameter integer gDATA_WIDTH       = 26,
  parameter integer gSyncTriggerWidth = 1,  // min 1, max 15
  parameter integer gRWbitposition    = 0,  // seen from LSB, when > 32
  parameter integer gRWbitpolarity    = 0   // '0': On SPI channel write = 1, read = 0. '1': inverse
) (
  // system
  input  logic                        CLK,
  input  logic                        RESET,

  output logic                        BUSY,

  // synchro signals
  input  logic [gSyncTriggerWidth-1:0] synctriggers,
  input  logic [3:0]                  sync1_select,
  input  logic [3:0]                  sync2_select,

  // Fifo signals
  // read fifo interface (SPI write path/SPI read address path)
  output logic                        APP_RDFIFO_CLK,
  output logic                        APP_RDFIFO_EN,
  input  logic [31:0]                 APP_RDFIFO_DATA_OUT,
  input  logic                        APP_RDFIFO_EMPTY,

  // write fifo interface (SPI read data path)
  output logic                        APP_WRFIFO_CLK,
  output logic                        APP_WRFIFO_EN,
  output logic [31:0]                 APP_WRFIFO_DATA_IN,
  input  logic                        APP_WRFIFO_FULL,

  output logic                        ERROR,

  output logic                        SPI_START,
  input  logic                        SPI_BUSY,
  output logic [gDATA_WIDTH-1:0]       SPI_DATA_TX,
  input  logic [gDATA_WIDTH-1:0]       SPI_DATA_RX
);

  typedef enum logic [3:0] {
    Idle,
    WaitSync1,
    WaitSync1First,
    WaitSync2,
    Check_Fifo_Empty,
    Read_En_Active,
    Read_En_Active2,
    GetFifoValue,
    DoSpiComm,
    Wait_spi_comm_busy,
    Wait_spi_comm_busy_off
  } spi_seqtp;

  spi_seqtp spi_seq;

  logic       SpiRw;       // '0' = write, '1' = read
  logic       Sync1_rising;
  logic       Sync2_rising;

  logic [gSyncTriggerWidth-1:0] synctriggers_prev;

  logic RWbit;
  logic [gDATA_WIDTH-1:0] spi_data_tx_new;

  assign APP_RDFIFO_CLK = CLK;
  assign APP_WRFIFO_CLK = CLK;

  // APP_RDFIFO_DATA_OUT bit assignments:
  // bit 31 sync 2
  // bit 30 sync 1
  // bit 29 NOP bit
  // bits 28 RW (W = 0, R = 1)
  // bits 27 dt 0: address + data

  assign RWbit = (gRWbitpolarity > 0) ? APP_RDFIFO_DATA_OUT[28]
                                      : ~APP_RDFIFO_DATA_OUT[28];

  generate
    if (gRWbitposition == 0) begin : gen_rwbit_pos_0
      assign spi_data_tx_new = {APP_RDFIFO_DATA_OUT[gDATA_WIDTH-2:0], RWbit};
    end else if (gRWbitposition == 27) begin : gen_rwbit_pos_27
      assign spi_data_tx_new = {RWbit, APP_RDFIFO_DATA_OUT[gDATA_WIDTH-2:0]};
    end else if (gRWbitposition > 32) begin : gen_rwbit_pos_gt_32
      assign spi_data_tx_new = APP_RDFIFO_DATA_OUT[gDATA_WIDTH-1:0];
    end else begin : gen_rwbit_pos_other
      assign spi_data_tx_new = {
        APP_RDFIFO_DATA_OUT[gDATA_WIDTH-2:gRWbitposition],
        RWbit,
        APP_RDFIFO_DATA_OUT[gRWbitposition-1:0]
      };
    end
  endgenerate

  always_ff @(posedge CLK or posedge RESET) begin
    if (RESET == 1'b1) begin
      BUSY               <= 1'b0;
      SPI_START          <= 1'b0;
      SPI_DATA_TX        <= '0;

      SpiRw              <= 1'b0;

      APP_RDFIFO_EN      <= 1'b0;

      APP_WRFIFO_EN      <= 1'b0;
      APP_WRFIFO_DATA_IN <= '0;

      ERROR              <= 1'b0;

      spi_seq            <= Idle;
    end else begin
      SPI_START     <= 1'b0;
      APP_RDFIFO_EN <= 1'b0;
      APP_WRFIFO_EN <= 1'b0;

      case (spi_seq)
        Idle: begin
          BUSY <= 1'b0;
          if (APP_RDFIFO_EMPTY == 1'b0) begin
            APP_RDFIFO_EN <= 1'b1;
            spi_seq       <= Read_En_Active;
          end
        end

        Check_Fifo_Empty: begin
          if (APP_RDFIFO_EMPTY == 1'b0) begin
            APP_RDFIFO_EN <= 1'b1;
            spi_seq       <= Read_En_Active;
          end else begin
            spi_seq       <= Idle;
          end
        end

        Read_En_Active: begin
          spi_seq <= Read_En_Active2;
        end

        Read_En_Active2: begin
          spi_seq <= GetFifoValue;
        end

        GetFifoValue: begin
          case (APP_RDFIFO_DATA_OUT[31:30])
            2'b00:   spi_seq <= DoSpiComm;       // Immediate
            2'b01:   spi_seq <= WaitSync1;        // Sync1
            2'b10:   spi_seq <= WaitSync2;        // Sync2
            2'b11:   spi_seq <= WaitSync1First;   // FirstSync1ThenSync2
            default: spi_seq <= DoSpiComm;
          endcase
        end

        WaitSync1: begin
          if (Sync1_rising == 1'b1) begin
            spi_seq <= DoSpiComm;
          end
        end

        WaitSync1First: begin
          if (Sync1_rising == 1'b1) begin
            spi_seq <= WaitSync2;
          end
        end

        WaitSync2: begin
          if (Sync2_rising == 1'b1) begin
            spi_seq <= DoSpiComm;
          end
        end

        DoSpiComm: begin
          if (APP_RDFIFO_DATA_OUT[29] == 1'b0) begin
            SpiRw     <= APP_RDFIFO_DATA_OUT[28];
            SPI_START <= 1'b1;

            SPI_DATA_TX <= spi_data_tx_new;
            spi_seq     <= Wait_spi_comm_busy;
          end else begin // NOP bit set
            spi_seq <= Check_Fifo_Empty;
          end
        end

        Wait_spi_comm_busy: begin
          if (SPI_BUSY == 1'b1) begin
            spi_seq <= Wait_spi_comm_busy_off;
          end
        end

        Wait_spi_comm_busy_off: begin
          if (SPI_BUSY == 1'b0) begin
            if (SpiRw == 1'b1) begin // a read was performed, so write the result to FIFO
              APP_WRFIFO_DATA_IN[31:gDATA_WIDTH]   <= '0;
              APP_WRFIFO_DATA_IN[gDATA_WIDTH-1:0]  <= SPI_DATA_RX;
              APP_WRFIFO_EN                        <= 1'b1;
              ERROR                                <= APP_WRFIFO_FULL;
            end
            spi_seq <= Check_Fifo_Empty;
          end
        end

        default: begin
          spi_seq <= Idle;
        end
      endcase
    end
  end

  always_ff @(posedge CLK or posedge RESET) begin
    if (RESET == 1'b1) begin
      Sync1_rising     <= 1'b0;
      Sync2_rising     <= 1'b0;

      synctriggers_prev <= '0;
    end else begin
      synctriggers_prev <= synctriggers;

      for (int i = 0; i < gSyncTriggerWidth; i = i + 1) begin
        if ($unsigned(sync1_select) == i) begin
          Sync1_rising <= synctriggers_prev[i] & ~synctriggers[i];
        end

        if ($unsigned(sync2_select) == i) begin
          Sync2_rising <= synctriggers_prev[i] & ~synctriggers[i];
        end
      end
    end
  end

endmodule
