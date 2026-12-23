////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module spi_rcv_shift_reg (
    input  logic       reset,        // reset
    input  logic       sclk,         // clock

    // shift control and data
    input  logic       miso,         // Serial data in
    input  logic       shift_en,     // Active high shift enable

    // parallel data out
    output logic [7:0] data_out,     // Shifted data
    output logic       rcv_load,     // load signal to uC register

    // rising edge and falling SCK edges
    input  logic       sck_re,       // rising edge of SCK
    input  logic       sck_fe,       // falling edge of SCK

    // uC configuration for receive clock polarity
    input  logic [1:0] cpol_cpha     // spi clock polarity/spi phase
);

    //******************************** Signals ***********************
    logic [7:0] data_int;
    logic       shift_in;       // data to be shifted in
    logic       miso_neg;       // data clocked on neg SCK
    logic       miso_pos;       // data clocked on pos SCK

    logic [2:0] rcv_bitcnt_int; // internal bit count
    logic [2:0] rcv_bitcnt;     // bit count

    //******************************** SPI Receive Shift Register ***********************
    // This shift register is clocked on the SCK output from the FPGA
    always_ff @(posedge sclk or posedge reset) begin
        // Clear output register
        if (reset == 1'b1) begin
            data_int <= 8'b0;
        // On rising edge of spi clock, shift in data
        end else begin
            // If shift enable is high
            if (shift_en == 1'b1) begin
                // Shift the data
                data_int <= {data_int[6:0], shift_in};
            end
        end
    end

    //******************************** MISO Input Registers ***********************
    // The MISO signal is clocked on both the rising and falling edges of SCK. The output
    // of both these registers is then multiplexed with the chpa control bit choosing
    // which data is the valid data for the system. This data is then the input to the
    // shift register.

    // SCK rising edge register
    always_ff @(posedge sclk or posedge reset) begin
        if (reset == 1'b1) begin
            miso_pos <= 1'b0;
        end else begin
            miso_pos <= miso;
        end
    end

    // SCK falling edge register
    always_ff @(negedge sclk or posedge reset) begin
        if (reset == 1'b1) begin
            miso_neg <= 1'b0;
        end else begin
            miso_neg <= miso;
        end
    end

    // multiplexor to determine shift in data
    // Mode   CPOL  CPHA
    // 0      0     0
    // 1      0     1
    // 2      1     0
    // 3      1     1
    always_comb begin
        if (cpol_cpha == 2'b00) begin
            shift_in = miso_pos;
        end else if (cpol_cpha == 2'b01) begin
            shift_in = miso_neg;
        end else if (cpol_cpha == 2'b10) begin
            shift_in = miso_neg;
        end else if (cpol_cpha == 2'b11) begin
            shift_in = miso_pos;
        end
    end

    //******************************** Parallel Data Out ***********************
    assign data_out = {data_int[6:0], shift_in};

    //******************************** Receive Bit Counter ***********************
    // Count bits loading into the SPI receive shift register based on SCK
    // assert RCV_LOAD when bit count is 0
    always_ff @(posedge sclk or posedge reset or negedge shift_en) begin
        if (reset == 1'b1 || shift_en == 1'b0) begin
            rcv_bitcnt_int <= 3'b0;
        end else begin
            rcv_bitcnt_int <= rcv_bitcnt_int + 3'd1;
        end
    end

    assign rcv_bitcnt = rcv_bitcnt_int;

    //******************************** Receive Load ***********************
    // If RCV_CPOL = '0', want to assert RCV_LOAD with falling edge of SCK
    // If RCV_CPOL = '1', want to assert RCV_LOAD with rising edge of SCK
    // only want RCV_LOAD to be 1 system clock pulse in width
    assign rcv_load = (shift_en == 1'b1 &&
                       ((rcv_bitcnt == 3'b000 && cpol_cpha == 2'b01 && sck_re == 1'b1) ||
                        (rcv_bitcnt == 3'b000 && cpol_cpha == 2'b11 && sck_re == 1'b1) ||
                        (rcv_bitcnt == 3'b000 && cpol_cpha == 2'b00 && sck_fe == 1'b1) ||
                        (rcv_bitcnt == 3'b111 && cpol_cpha == 2'b10 && sck_fe == 1'b1)))
                      ? 1'b1 : 1'b0;

endmodule
