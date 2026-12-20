////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity iserdes_sync
// (ip/onsemi_vita_cam/hdl/sv_forge/serdes_word_aligner.sv)

module iserdes_sync #(
    parameter int DATAWIDTH,
    parameter int NROF_CONN
) (
    input  logic CLOCK,
    input  logic RESET,

    input  logic CLK,
    input  logic CLKDIV,

    input  logic REQ,
    output logic ACK,

    // to ISERDES

    input  logic CLK_DIV_RESET,

    output logic [15:0] ISERDES_SEL,

    output logic IODELAY_ISERDES_RESET,
    output logic IODELAY_INC,
    output logic IODELAY_CE,

    output logic ISERDES_BITSLIP,

    input  logic [DATAWIDTH-1:0] ISERDES_DATA,

    output logic FIFO_RESET,
    output logic [NROF_CONN-1:0] FIFO_WREN,

    //from control
    input  logic [15:0] CTRL_SEL,

    input  logic CTRL_RESET,
    input  logic CTRL_INC,
    input  logic CTRL_CE,

    input  logic CTRL_BITSLIP,

    input  logic [NROF_CONN-1:0] CTRL_SAMPLEINFIRSTBIT,
    input  logic [NROF_CONN-1:0] CTRL_SAMPLEINLASTBIT,
    input  logic [NROF_CONN-1:0] CTRL_SAMPLEINOTHERBIT,

    output logic [DATAWIDTH-1:0] CTRL_DATA,

    input  logic CTRL_FIFO_RESET,

    //from compare
    input  logic CTRL_FIFO_WREN,
    input  logic CTRL_DELAY_WREN
);

typedef enum logic [1:0] {
    Idle          = 2'd0,
    WaitDataValid = 2'd1,
    WaitReqLow    = 2'd2
} syncstatetp;

syncstatetp syncstate;
syncstatetp syncdatastate;

logic [1:0] ReqPipe;
logic [1:0] AckPipe;

logic Ack_int;

typedef logic [DATAWIDTH-1:0] datapipetp [0:1];
datapipetp datapipe;

logic [2:0] WaitCntr;

logic FIFO_RESET_r;
logic FIFO_WREN_r;

logic FIRSTBIT_OR;
logic LASTBIT_OR;
logic OTHERBIT_OR;

logic SKEW_ERROR;

always_ff @(posedge CLKDIV or posedge CLK_DIV_RESET) begin : metastabilityavoid
    if (CLK_DIV_RESET == 1'b1) begin
        ReqPipe <= '0;
    end else if (CLKDIV == 1'b1) begin
        ReqPipe[0] <= REQ;
        for (int i = 0; i < 1; i++) begin
            ReqPipe[i+1] <= ReqPipe[i];
        end
    end
end

always_ff @(posedge CLKDIV or posedge CLK_DIV_RESET) begin : synctoclkdiv
    if (CLK_DIV_RESET == 1'b1) begin
        IODELAY_ISERDES_RESET <= 1'b1;
        IODELAY_INC <= 1'b0;
        IODELAY_CE <= 1'b0;

        ISERDES_BITSLIP <= 1'b0;

        ISERDES_SEL <= '0;

        FIFO_RESET <= 1'b1;
        FIFO_WREN <= '0;
        FIFO_WREN_r <= 1'b0;

        FIFO_RESET_r <= 1'b1;

        Ack_int <= 1'b0;

        WaitCntr <= '0;

        syncstate <= Idle;
    end else if (CLKDIV == 1'b1) begin
        //defaults
        IODELAY_INC <= 1'b0;
        IODELAY_CE <= 1'b0;

        ISERDES_BITSLIP <= 1'b0;

        FIFO_RESET_r <= CTRL_FIFO_RESET;

        FIFO_RESET <= FIFO_RESET_r;
        FIFO_WREN_r <= CTRL_FIFO_WREN;

        // wr_en ctrl
        if (CTRL_DELAY_WREN == 1'b1) begin //special case
            for (int i = 0; i < NROF_CONN; i++) begin
                if (CTRL_SAMPLEINFIRSTBIT[i] == 1'b1) begin // delay wr extra
                    FIFO_WREN[i] <= FIFO_WREN_r;
                end else begin // no extra delay
                    FIFO_WREN[i] <= CTRL_FIFO_WREN;
                end
            end
        end else begin
            FIFO_WREN <= {NROF_CONN{CTRL_FIFO_WREN}};
        end

        case (syncstate)
            Idle: begin
                if (ReqPipe[1] == 1'b1) begin //synchronised request
                    IODELAY_ISERDES_RESET <= CTRL_RESET;
                    IODELAY_INC <= CTRL_INC;
                    IODELAY_CE <= CTRL_CE;
                    ISERDES_BITSLIP <= CTRL_BITSLIP;
                    ISERDES_SEL <= CTRL_SEL;
                    WaitCntr <= 3'b011; //tune to save time
                    syncstate <= WaitDataValid;
                end
            end

            WaitDataValid: begin
                if (WaitCntr[2] == 1'b1) begin
                    Ack_int <= 1'b1;
                    syncstate <= WaitReqLow;
                end else begin
                    WaitCntr <= WaitCntr - 3'd1;
                end
            end

            WaitReqLow: begin
                if (ReqPipe[1] == 1'b0) begin //synchronised request
                    Ack_int <= 1'b0;
                    syncstate <= Idle;
                end
            end

            default: begin
                syncstate <= Idle;
            end
        endcase
    end
end

always_ff @(posedge CLOCK or posedge RESET) begin : syncfromclkdiv
    if (RESET == 1'b1) begin
        CTRL_DATA <= '0;
        ACK <= 1'b0;
        AckPipe <= '0;
        syncdatastate <= Idle;
    end else if (CLOCK == 1'b1) begin
        datapipe[0] <= ISERDES_DATA;
        AckPipe[0] <= Ack_int;

        for (int i = 0; i < 1; i++) begin
            datapipe[i+1] <= datapipe[i];
            AckPipe[i+1] <= AckPipe[i];
        end

        ACK <= AckPipe[1];

        case (syncdatastate)
            Idle: begin
                if (REQ == 1'b1) begin // request
                    syncdatastate <= WaitReqLow;
                end
            end

            WaitReqLow: begin
                if (REQ == 1'b0) begin //synchronised request
                    CTRL_DATA <= datapipe[1];
                    syncdatastate <= Idle;
                end
            end

            default: begin
                syncdatastate <= Idle;
            end
        endcase
    end
end

endmodule
