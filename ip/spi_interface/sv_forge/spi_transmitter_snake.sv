////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module spi_xmit_shift_reg (
    input  logic       reset,        // reset
    input  logic       sys_clk,      // system clock
    input  logic       sclk,         // clock
    // two modes to load data parallel and serial
    input  logic       data_ld,      // Data load enable
    input  logic [7:0] data_in,      // Data to load in
    input  logic       shift_en,     // Shift enable   (Future - enables passthrough)
    input  logic       shift_in,     // Serial data in (Future - enables passthrough)

    output logic       mosi          // Shift serial data out
);

    //******************************** Signals ***********************
    logic [7:0] data_int;
    logic       mosi_int;

    //******************************** SPI Xmit Shift Register ***********************
    // This shift register is clocked on SCK_1
    always_ff @(posedge sclk or posedge reset) begin
        // Clear output register
        if (reset == 1'b1) begin
            data_int <= 8'b0;
        // On rising edge of spi clock, shift data
        end else begin
            // Load data
            if (data_ld == 1'b1) begin
                data_int <= data_in;
            // If shift enable is high (Future - enables passthrough)
            end else if (shift_en == 1'b1) begin
                // Shift the data
                data_int <= {data_int[6:0], shift_in};
            end else begin
                // added state to get rid of spurious bit twiddling
                data_int <= 8'b0;
            end
        end
    end

    //******************************** MOSI Output Register ***********************
    // This output register is clocked on the system clock and aligns the data from the
    // shift register with the outgoing SCK
    always_ff @(posedge sys_clk or posedge reset) begin
        if (reset == 1'b1) begin
            mosi_int <= 1'b0;
        end else begin
            mosi_int <= data_int[7];
        end
    end

    assign mosi = mosi_int;

endmodule
