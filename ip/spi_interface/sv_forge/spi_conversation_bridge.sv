////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module spi_interface (
    input  logic       reset,          // Reset
    input  logic       clk,            // Input Clock
    input  logic [1:0] clkdiv,         // Clock Divider Sets 4,8,16,32

    // CONTROLS Latched PER transaction
    input  logic [1:0] tx_sel,         // Mode Bit (Future) & Transmit/Receive
                                       // Bit 1: (Future don't care for now)
                                       // When 1  Enables Mode Selection
                                       //   when bit 1 = 1 and bit 0 = 0 Full Duplex
                                       //   when bit 1 = 1 and bit 0 = 1 Bi-SPI (TX Line) (FUTURE)
                                       // When 0 : Half Duplex
                                       //   Bit 0: Tr (1)/Rx (0)
    input  logic [1:0] numb_bytes,     // Number of Bytes for this transaction (Zero-based numbering)
    input  logic [7:0] slave_sel,      // Slave Enable Mask Signals (Active High). (7 downto 1 Future for now X)
    input  logic       start,          // Start Transaction (Disabled when Done = '1')
    input  logic       done_ack,       // Done Ack, use to clear Done Bit
    output logic       done,           // Transaction Is Complete, must be cleared before next
                                       // Transaction
    input  logic [7:0] ss_polarity,    // Slave Select Polarity for ASSERTED State
    input  logic [1:0] cpol_cpha,      // Clock Polarity, Clock Phase
                                       // Mode   CPOL  CPHA
                                       // 0      0     0
                                       // 1      0     1
                                       // 2      1     0
                                       // 3      1     1
                                       // At CPOL=0 the base value of the clock is zero
                                       //   For CPHA=0, data are captured on the clock's rising edge
                                       //   For CPHA=1, data are captured on the clock's falling edge
                                       // At CPOL=1 the base value of the clock is one (inversion of CPOL=0)
                                       //   For CPHA=0, data are captured on clock's falling edge
                                       //   For CPHA=1, data are captured on clock's rising edge

    // TX (INTERNAL) Latched PER transaction
    input  logic [7:0] xmit_data1,     // Data To Load In
    input  logic [7:0] xmit_data2,     // Data To Load In
    input  logic [7:0] xmit_data3,     // Data To Load In
    input  logic [7:0] xmit_data4,     // Data To Load In

    // RX (INTERNAL) Held Until done_ack
    output logic [7:0] recv_data1,     // Data To Read Out
    output logic [7:0] recv_data2,     // Data To Read Out
    output logic [7:0] recv_data3,     // Data To Read Out
    output logic [7:0] recv_data4,     // Data To Read Out

    // INTERFACE
    output logic [7:0] ss_n,           // Slave Chip Select Signals (7 downto 1 Future, for now DNI)
    input  logic       miso,           // Master In Slave Out
    output logic       mosi,           // Master Out Slave In
    output logic       sck             // S Clock Out
);

    logic       i_sck;
    logic       sck_ph1;
    logic       sck_fe;
    logic       sck_int_fe;
    logic       sck_int_re;
    logic       sck_re;
    logic       xmit_load;
    logic [7:0] xmit_data;

    logic [1:0] i_tx_sel;
    logic [1:0] i_numb_bytes;
    logic [7:0] i_slave_sel;
    logic [1:0] i_cpol_cpha;
    logic [7:0] i_xmit_data1;
    logic [7:0] i_xmit_data2;
    logic [7:0] i_xmit_data3;
    logic [7:0] i_xmit_data4;
    logic [7:0] i_recv_data1;
    logic [7:0] i_recv_data2;
    logic [7:0] i_recv_data3;
    logic [7:0] i_recv_data4;
    logic [1:0] i_done_ack_ary;
    logic       i_done;

    typedef enum logic [3:0] {
        IDLE,
        ASSERT_SSN1,
        ASSERT_SSN2,
        UNMASK_SCK,
        XFER_DATA1,
        XFER_DATA2,
        XFER_DATA3,
        XFER_DATA4,
        ASSERT_DONE,
        HOLD_SSN1,
        HOLD_SSN2,
        NEGATE_SSN
    } SPI_STATE_TYPE;
    SPI_STATE_TYPE spi_state;

    logic i_clk0_mask;
    logic i_clk1_mask;

    logic [7:0] rcv_data;
    logic       rcv_load;
    logic       i_shift_en;
    logic       tx_data_shift_in;
    logic       tx_shift_en;

    sck_logic SCK_GEN (
        .clk         (clk),
        .reset       (reset),
        .clkdiv      (clkdiv),
        .cpol        (i_cpol_cpha[1]),
        .cpha        (i_cpol_cpha[0]),
        .clkph0_mask (i_clk0_mask),
        .clkph1_mask (i_clk1_mask),
        .sck_ph1     (sck_ph1),
        .sck_int_re  (sck_int_re),
        .sck_int_fe  (sck_int_fe),
        .sck_re      (sck_re),
        .sck_fe      (sck_fe),
        .sck         (i_sck)
    );

    assign sck = i_sck;

    spi_rcv_shift_reg rcv_shift_reg (
        .sclk      (i_sck),
        .reset     (reset),
        .miso      (miso),
        .shift_en  (i_shift_en),
        .data_out  (rcv_data),
        .rcv_load  (rcv_load),
        .sck_re    (sck_re),
        .sck_fe    (sck_fe),
        .cpol_cpha (i_cpol_cpha)
    );

    spi_xmit_shift_reg xmit_shift_reg (
        .reset    (reset),
        .sys_clk  (clk),
        .sclk     (sck_ph1),
        .data_ld  (xmit_load),
        .data_in  (xmit_data),
        .shift_en (tx_shift_en),
        .shift_in (tx_data_shift_in),
        .mosi     (mosi)
    );

    assign recv_data1 = i_recv_data1;
    assign recv_data2 = i_recv_data2;
    assign recv_data3 = i_recv_data3;
    assign recv_data4 = i_recv_data4;
    assign done       = i_done;

    always_ff @(posedge clk or posedge reset) begin
        if (reset == 1'b1) begin
            // set defaults
            ss_n             <= ~ss_polarity;
            i_xmit_data1     <= 8'b0;
            i_xmit_data2     <= 8'b0;
            i_xmit_data3     <= 8'b0;
            i_xmit_data4     <= 8'b0;
            i_recv_data1     <= 8'b0;
            i_recv_data2     <= 8'b0;
            i_recv_data3     <= 8'b0;
            i_recv_data4     <= 8'b0;
            i_cpol_cpha      <= 2'b0;
            spi_state        <= IDLE;
            i_done_ack_ary   <= 2'b0;
            i_done           <= 1'b0;
            i_shift_en       <= 1'b0;
            tx_data_shift_in <= 1'b0;
            tx_shift_en      <= 1'b0;
            i_clk0_mask      <= 1'b0;
            i_clk1_mask      <= 1'b0;
            xmit_load        <= 1'b0;
        end else begin
            // give done_ack hysteresis to force done ack PER transaction
            // prevents runaway looping!
            // Only transition the array when DONE is being ACKED, otherwise
            // IMMEDIATLY set to 0 to prevent having to wait for the array to clear
            if (done_ack == 1'b0) begin
                i_done_ack_ary <= 2'b0;
            end else begin
                i_done_ack_ary <= {i_done_ack_ary[0], done_ack};
            end

            case (spi_state)
                //********************* IDLE State *****************
                IDLE: begin
                    ss_n       <= ~ss_polarity;
                    xmit_load  <= 1'b0;
                    i_shift_en <= 1'b0;

                    // look for the transition from 0 to 1 acking the DONE
                    // however if done_ack is stale (bit 1 is a 1) do not continue
                    if (i_done_ack_ary[1] == 1'b0 && i_done_ack_ary[0] == 1'b1) begin
                        i_done <= 1'b0;
                    end

                    if (start == 1'b1 && i_done == 1'b0) begin
                        spi_state <= ASSERT_SSN1;
                    end
                end

                //********************* ASSERT_SSN1 State *****************
                ASSERT_SSN1: begin
                    // Register the world!
                    i_tx_sel     <= tx_sel;
                    i_numb_bytes <= numb_bytes;
                    i_slave_sel  <= slave_sel;
                    i_cpol_cpha  <= cpol_cpha;
                    i_xmit_data1 <= xmit_data1;
                    i_xmit_data2 <= xmit_data2;
                    i_xmit_data3 <= xmit_data3;
                    i_xmit_data4 <= xmit_data4;

                    // this state asserts SS_N and waits for first edge of SCK_INT
                    // SS_N must be asserted ~1 SCK before SCK is output from chip
                    if (sck_int_re == 1'b1) begin
                        // enable ss_n
                        // Future add all bits for i_slave_sel
                        // check if greater than 1 to ensure only one device being driven
                        ss_n      <= ~(i_slave_sel ^ ss_polarity);
                        spi_state <= ASSERT_SSN2;
                    end
                end

                //********************* ASSERT_SSN2 State *****************
                ASSERT_SSN2: begin
                    // this state asserts SS_N and waits for next edge of SCK_INT
                    // SS_N must be asserted ~1 SCK before SCK is output from chip
                    if (sck_int_fe == 1'b1) begin
                        spi_state <= UNMASK_SCK;
                    end
                end

                //********************* UNMASK_SCK State *****************
                UNMASK_SCK: begin
                    i_shift_en  <= 1'b1;  // enable bit counter
                    i_clk1_mask <= 1'b1;  // unmask sck_ph1
                    xmit_data   <= i_xmit_data1;

                    if (sck_int_re == 1'b1) begin
                        // first rising edge of CPHA=1 clock with SS_N asserted
                        // transition to XFER_BIT state and unmask CPHA=0 clk
                        spi_state <= XFER_DATA1;
                        xmit_load <= 1'b0;  // 1st byte loaded
                    end else begin
                        xmit_load <= 1'b1;  // load SPI shift register
                    end
                end

                //********************* XFER_DATA1 State *****************
                XFER_DATA1: begin
                    i_clk0_mask      <= 1'b1;  // unmask CPHA=0 clock
                    i_clk1_mask      <= 1'b1;  // unmask CPHA=1 clock
                    tx_data_shift_in <= i_xmit_data2[7];  // Preload next byte
                    tx_shift_en      <= 1'b1;

                    // start loading the next byte
                    if (sck_int_re == 1'b1) begin
                        i_xmit_data2 <= {i_xmit_data2[6:0], 1'b0};
                    end
                    i_recv_data1 <= rcv_data;
                    // all 8 bits have transferred
                    if (numb_bytes > 2'b00 && rcv_load == 1'b1) begin
                        spi_state <= XFER_DATA2;
                    end else if (rcv_load == 1'b1) begin
                        spi_state  <= ASSERT_DONE;
                        i_shift_en <= 1'b0;  // disable / reset bit counter
                    end else begin
                        i_shift_en <= 1'b1;  // enable bit counter
                    end
                end

                //********************* XFER_DATA2 State *****************
                XFER_DATA2: begin
                    i_clk0_mask      <= 1'b1;  // unmask CPHA=0 clock
                    i_clk1_mask      <= 1'b1;  // unmask CPHA=1 clock
                    tx_data_shift_in <= i_xmit_data3[7];  // Preload next byte
                    tx_shift_en      <= 1'b1;

                    // start loading the next byte
                    if (sck_int_re == 1'b1) begin
                        i_xmit_data3 <= {i_xmit_data3[6:0], 1'b0};
                    end
                    i_recv_data2 <= rcv_data;
                    // all 8 bits have transferred
                    if (numb_bytes > 2'b01 && rcv_load == 1'b1) begin
                        spi_state <= XFER_DATA3;
                    end else if (rcv_load == 1'b1) begin
                        spi_state  <= ASSERT_DONE;
                        i_shift_en <= 1'b0;  // disable / reset bit counter
                    end else begin
                        i_shift_en <= 1'b1;  // enable bit counter
                    end
                end

                //********************* XFER_DATA3 State *****************
                XFER_DATA3: begin
                    i_clk0_mask      <= 1'b1;  // unmask CPHA=0 clock
                    i_clk1_mask      <= 1'b1;  // unmask CPHA=1 clock
                    tx_data_shift_in <= i_xmit_data4[7];  // Preload next byte
                    tx_shift_en      <= 1'b1;

                    // start loading the next byte
                    if (sck_int_re == 1'b1) begin
                        i_xmit_data4 <= {i_xmit_data4[6:0], 1'b0};
                    end
                    i_recv_data3 <= rcv_data;
                    // all 8 bits have transferred
                    if (numb_bytes > 2'b10 && rcv_load == 1'b1) begin
                        spi_state <= XFER_DATA4;
                    end else if (rcv_load == 1'b1) begin
                        spi_state  <= ASSERT_DONE;
                        i_shift_en <= 1'b0;  // disable / reset bit counter
                    end else begin
                        i_shift_en <= 1'b1;  // enable bit counter
                    end
                end

                //********************* XFER_DATA4 State *****************
                XFER_DATA4: begin
                    i_clk0_mask      <= 1'b1;  // unmask CPHA=0 clock
                    i_clk1_mask      <= 1'b1;  // unmask CPHA=1 clock
                    tx_data_shift_in <= 1'b0;  // Preloaded shift in fodder
                    tx_shift_en      <= 1'b1;

                    i_recv_data4 <= rcv_data;
                    // all 8 bits have transferred
                    if (rcv_load == 1'b1) begin
                        spi_state  <= ASSERT_DONE;
                        i_shift_en <= 1'b0;  // disable / reset bit counter
                    end else begin
                        i_shift_en <= 1'b1;  // enable bit counter
                    end
                end

                //********************* ASSERT_DONE State *****************
                ASSERT_DONE: begin
                    // this state begins to assert done so that new data
                    // can be written into the transmit register or data
                    // can be read from the receive register
                    i_clk0_mask <= 1'b0;
                    i_clk1_mask <= 1'b0;
                    tx_shift_en <= 1'b0;

                    if (sck_int_fe == 1'b1) begin
                        spi_state <= HOLD_SSN1;
                    end
                end

                //********************* HOLD_SSN1 State *****************
                HOLD_SSN1: begin
                    // This state waits for another SCK edge
                    // to provide SS_N hold time
                    if (sck_int_fe == 1'b1) begin
                        spi_state <= HOLD_SSN2;
                    end
                end

                //********************* HOLD_SSN2 State *****************
                HOLD_SSN2: begin
                    // This state waits for another SCK edge
                    // to provide SS_N hold time
                    if (sck_int_fe == 1'b1) begin
                        i_done    <= 1'b1;
                        spi_state <= NEGATE_SSN;
                    end
                end

                //********************* NEGATE_SSN State *****************
                NEGATE_SSN: begin
                    // SS_N should negate for an entire SCK
                    // This state waits for an SCK edge
                    ss_n      <= ~ss_polarity;
                    spi_state <= IDLE;
                end

                //********************* Default State *****************
                default: begin
                    spi_state <= IDLE;
                end
            endcase
        end
    end

endmodule
