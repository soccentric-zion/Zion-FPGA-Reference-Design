////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module serdes_7_to_1_diff_sdr #(
    parameter integer D           = 8,             // Set the number of outputs
    parameter string  DATA_FORMAT = "PER_CLOCK"    // Used to determine method for mapping input parallel word to output serial words
) (
    input  logic             txclk,                 // IO Clock network
    input  logic             reset,                 // Reset line
    input  logic             txclk_div,             // 1/2 rate global clock output from BUFG for gearbox
    input  logic [D*7-1:0]   datain,                // Data for output
    input  logic [6:0]       clk_pattern,           // clock pattern for output
    output logic             clkout_p,              // output clock
    output logic             clkout_n,              // output clock
    output logic [D-1:0]     dataout_p,             // output data
    output logic [D-1:0]     dataout_n              // output data
);

    logic [D-1:0]   tx_data_out;
    logic [D*7-1:0] mdataina;
    logic           reset_int;
    logic           tx_clk_out;

    localparam logic [D-1:0] TX_SWAP_MASK = '0;  // pinswap mask for output bits (0 = no swap (default), 1 = swap). Allows outputs to be connected the 'wrong way round' to ease PCB routing.

    // Local reset
    always_ff @(posedge txclk_div or posedge reset) begin
        if (reset == 1'b1) begin
            reset_int <= 1'b1;
        end else begin
            reset_int <= 1'b0;
        end
    end

    generate
        for (genvar i = 0; i < D; i = i + 1) begin : loop0
            OBUFDS io_data_out (
                .O (dataout_p[i]),
                .OB(dataout_n[i]),
                .I (tx_data_out[i])
            );

            // re-arrange data bits for transmission and invert lines as given by the mask
            // NOTE If pin inversion is required (non-zero SWAP MASK) then inverters will occur in fabric, as there are no inverters in the OSERDESE2
            // This can be avoided by doing the inversion (if necessary) in the user logic
            for (genvar j = 0; j <= 6; j = j + 1) begin : loop1
                if (DATA_FORMAT == "PER_CLOCK") begin : loop1a
                    assign mdataina[(7*i)+j] = datain[i+(D*j)] ^ TX_SWAP_MASK[i];
                end
                if (DATA_FORMAT == "PER_CHANL") begin : loop1b
                    assign mdataina[(7*i)+j] = datain[(7*i)+j] ^ TX_SWAP_MASK[i];
                end
            end

            OSERDESE2 #(
                .DATA_WIDTH     (7),        // SERDES word width
                .TRISTATE_WIDTH (1),
                .DATA_RATE_OQ   ("SDR"),    // <SDR>, DDR
                .DATA_RATE_TQ   ("SDR"),    // <SDR>, DDR
                .SERDES_MODE    ("MASTER")  // <DEFAULT>, MASTER, SLAVE
            ) oserdes_m (
                .OQ       (tx_data_out[i]),
                .OCE      (1'b1),
                .CLK      (txclk),
                .RST      (reset_int),
                .CLKDIV   (txclk_div),
                .D8       (1'b0),
                .D7       (mdataina[(7*i)+6]),
                .D6       (mdataina[(7*i)+5]),
                .D5       (mdataina[(7*i)+4]),
                .D4       (mdataina[(7*i)+3]),
                .D3       (mdataina[(7*i)+2]),
                .D2       (mdataina[(7*i)+1]),
                .D1       (mdataina[(7*i)+0]),
                .TQ       (),
                .T1       (1'b0),
                .T2       (1'b0),
                .T3       (1'b0),
                .T4       (1'b0),
                .TCE      (1'b1),
                .TBYTEIN  (1'b0),
                .TBYTEOUT (),
                .OFB      (),
                .TFB      (),
                .SHIFTOUT1(),
                .SHIFTOUT2(),
                .SHIFTIN1 (1'b0),
                .SHIFTIN2 (1'b0)
            );
        end
    endgenerate

    OBUFDS io_clk_out (
        .O (clkout_p),
        .OB(clkout_n),
        .I (tx_clk_out)
    );

    OSERDESE2 #(
        .DATA_WIDTH     (7),        // SERDES word width
        .TRISTATE_WIDTH (1),
        .DATA_RATE_OQ   ("SDR"),    // <SDR>, DDR
        .DATA_RATE_TQ   ("SDR"),    // <SDR>, DDR
        .SERDES_MODE    ("MASTER")  // <DEFAULT>, MASTER, SLAVE
    ) oserdes_cm (
        .OQ       (tx_clk_out),
        .OCE      (1'b1),
        .CLK      (txclk),
        .RST      (reset_int),
        .CLKDIV   (txclk_div),
        .D8       (1'b0),
        .D7       (clk_pattern[6]),
        .D6       (clk_pattern[5]),
        .D5       (clk_pattern[4]),
        .D4       (clk_pattern[3]),
        .D3       (clk_pattern[2]),
        .D2       (clk_pattern[1]),
        .D1       (clk_pattern[0]),
        .TQ       (),
        .T1       (1'b0),
        .T2       (1'b0),
        .T3       (1'b0),
        .T4       (1'b0),
        .TCE      (1'b1),
        .TBYTEIN  (1'b0),
        .TBYTEOUT (),
        .OFB      (),
        .TFB      (),
        .SHIFTOUT1(),
        .SHIFTOUT2(),
        .SHIFTIN1 (1'b0),
        .SHIFTIN2 (1'b0)
    );

endmodule
