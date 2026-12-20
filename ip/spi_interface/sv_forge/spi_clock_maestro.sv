////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module sck_logic (
    // clock and reset
    input  logic       reset,         // active high reset
    input  logic       clk,           // clock

    // internal interface signals
    input  logic [1:0] clkdiv,        // sets the clock divisor for sck clock
    input  logic       cpol,          // sets clock polarity for output sck clock
    input  logic       cpha,          // sets clock phase for output sck clock

    // internal spi interface signals
    input  logic       clkph0_mask,   // clock mask for sck when cpha=0
    input  logic       clkph1_mask,   // clock mask for sck when cpha=1
    output logic       sck_ph1,       // internal sck created from dividing system clock
    output logic       sck_int_re,    // rising edge of internal sck
    output logic       sck_int_fe,    // falling edge of internal sck
    output logic       sck_re,        // rising edge of external sck
    output logic       sck_fe,        // falling edge of external sck

    // external spi interface signals
    output logic       sck            // sck as determined by cpha, cpol, and clkdiv
);

    //**************************** Signals ***************************************
    wire [4:0] clk_cnt;               // clock divider output
    logic      clk_cnt_en;            // count enable for clock divider
    logic      clk_cnt_rst;           // clock count reset

    logic sck_int_d1;                 // sck_int delayed one clock for edge detection
    logic sck_int;                    // version of sck when CPHA=1
    logic sck_ph0;                    // version of sck when CPHA=0
    logic sck_out;                    // sck to be output
    logic sck_d1;                     // output sck delayed one clock for edge detection
    logic i_sck_ph1;                  // output sck delayed one clock for edge detection

    //************************** Clock Divider Instantiation ********************************
    upcnt5 CLK_DIVDR (
        .cnt_en (clk_cnt_en),
        .clr    (clk_cnt_rst),
        .clk    (clk),
        .qout   (clk_cnt)
    );

    // This counter is always enabled, can't instantiate the counter with a literal
    assign clk_cnt_en  = 1'b1;
    assign clk_cnt_rst = reset;

    //************************** Internal SCK Generation ***************************************
    // SCK when CPHA=1 is simply the output of the clock divider determined by the CLK_DIV bits
    // SCK_INT is based off the CPHA=1 waveforms and is used as the internal SCK
    // SCK_INT is used to clock the SPI shift register, therefore, it runs before and after SS_N
    // is asserted
    // sck_ph1 is SCK_INT when clkph1_mask = 1. The clock mask blocks SCK_INT edges that are before
    // and after SS_N
    always_ff @(posedge clk or posedge reset) begin
        if (reset == 1'b1) begin
            sck_int <= 1'b0;
        end else begin
            // determine clock divider output based on control register
            case (clkdiv)
                2'b00:   sck_int <= clk_cnt[1];
                2'b01:   sck_int <= clk_cnt[2];
                2'b10:   sck_int <= clk_cnt[3];
                2'b11:   sck_int <= clk_cnt[4];
                default: sck_int <= 1'b0;  // error in register
            endcase
        end
    end

    assign i_sck_ph1 = sck_int & clkph1_mask;
    assign sck_ph1   = i_sck_ph1;

    // Detect rising and falling edges of sck_ph1 to use as state transition
    always_ff @(posedge clk or posedge reset) begin
        if (reset == 1'b1) begin
            sck_int_d1 <= 1'b0;
        end else begin
            sck_int_d1 <= sck_int;
        end
    end

    assign sck_int_re = (sck_int == 1'b1 && sck_int_d1 == 1'b0) ? 1'b1 : 1'b0;
    assign sck_int_fe = (sck_int == 1'b0 && sck_int_d1 == 1'b1) ? 1'b1 : 1'b0;

    // SCK when CPHA=0 is out of phase with internal SCK - therefore its toggle needs to be delayed
    // by the signal clk_mask and then its simply an inversion of the counter bit
    always_ff @(posedge clk or posedge reset) begin
        if (reset == 1'b1) begin
            sck_ph0 <= 1'b0;
        end else begin
            if (clkph0_mask == 1'b0) begin
                sck_ph0 <= 1'b0;
            end else begin
                case (clkdiv)
                    2'b00:   sck_ph0 <= ~clk_cnt[1];
                    2'b01:   sck_ph0 <= ~clk_cnt[2];
                    2'b10:   sck_ph0 <= ~clk_cnt[3];
                    2'b11:   sck_ph0 <= ~clk_cnt[4];
                    default: sck_ph0 <= 1'b0;  // error in register
                endcase
            end
        end
    end

    //************************** External SCK Generation **********************************
    // This process outputs SCK based on the CPHA and CPOL parameters set in the control register
    always_ff @(posedge clk or posedge reset) begin
        if (reset == 1'b1) begin
            sck_out <= 1'b0;
        end else begin
            case ({cpol, cpha})
                2'b00: begin
                    // polarity = 0, phase = 0
                    // sck = sck_ph0
                    sck_out <= sck_ph0;
                end
                2'b01: begin
                    // polarity = 0, phase = 1
                    // sck = sck_ph1
                    sck_out <= i_sck_ph1;
                end
                2'b10: begin
                    // polarity = 1, phase = 0
                    // sck = not(sck_ph0)
                    sck_out <= ~sck_ph0;
                end
                2'b11: begin
                    // polarity = 1, phase = 1
                    // sck = not(sck_ph1)
                    sck_out <= ~i_sck_ph1;
                end
                default: begin  // default to sck_ph0
                    sck_out <= sck_ph0;
                end
            endcase
        end
    end

    assign sck = sck_out;

    // Detect rising and falling edges of SCK_OUT to use to end cycle correctly
    // and to keep RCV_LOAD signal 1 system clock in width
    always_ff @(posedge clk or posedge reset) begin
        if (reset == 1'b1) begin
            sck_d1 <= 1'b0;
        end else begin
            sck_d1 <= sck_out;
        end
    end

    assign sck_re = (sck_out == 1'b1 && sck_d1 == 1'b0) ? 1'b1 : 1'b0;
    assign sck_fe = (sck_out == 1'b0 && sck_d1 == 1'b1) ? 1'b1 : 1'b0;

endmodule
