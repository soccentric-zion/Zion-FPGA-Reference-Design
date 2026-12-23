////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity iserdes_mux
// (ip/onsemi_vita_cam/hdl/sv_forge/serdes_crossbar.sv)

module iserdes_mux #(
    parameter int DATAWIDTH,
    parameter int NROF_CONN
) (
    input  logic CLOCK,
    input  logic RESET,

    input  logic CLKDIV,

    // select comes from the bitalign/wordalign statemachine and is aligned to CLOCK
    input  logic [15:0] SEL,

    // from/to ISERDES
    output logic [NROF_CONN-1:0] IODELAY_ISERDES_RESET,
    output logic [NROF_CONN-1:0] IODELAY_INC,
    output logic [NROF_CONN-1:0] IODELAY_CE,

    output logic [NROF_CONN-1:0] ISERDES_BITSLIP,

    input  logic [(DATAWIDTH*NROF_CONN)-1:0] ISERDES_DATA,
    // made as a one dimensional array, multidimensional arrays parameterisable with generics do not exist in VHDL

    //from/to sync

    input  logic SYNC_RESET,
    input  logic SYNC_INC,
    input  logic SYNC_CE,

    input  logic SYNC_BITSLIP,

    output logic [DATAWIDTH-1:0] SYNC_DATA
);

generate
    if (NROF_CONN > 1) begin : muxgen
        always_ff @(posedge CLKDIV or posedge RESET) begin : multiplexer
            integer index;
            if (RESET == 1'b1) begin
                IODELAY_ISERDES_RESET <= '0;
                IODELAY_INC <= '0;
                IODELAY_CE <= '0;

                ISERDES_BITSLIP <= '0;

                SYNC_DATA <= '0;
            end else if (CLKDIV == 1'b1) begin
                index = $unsigned(SEL);

                IODELAY_ISERDES_RESET[index] <= SYNC_RESET;
                IODELAY_INC[index] <= SYNC_INC;
                IODELAY_CE[index] <= SYNC_CE;

                SYNC_DATA <= ISERDES_DATA[(((index+1)*DATAWIDTH)-1) : (index*DATAWIDTH)];

                ISERDES_BITSLIP[index] <= SYNC_BITSLIP;
            end
        end
    end
endgenerate

generate
    if (NROF_CONN == 1) begin : nomuxgen
        always_ff @(posedge CLKDIV or posedge RESET) begin : multiplexer
            integer index;
            if (RESET == 1'b1) begin
                IODELAY_ISERDES_RESET <= '0;
                IODELAY_INC <= '0;
                IODELAY_CE <= '0;

                ISERDES_BITSLIP <= '0;

                SYNC_DATA <= '0;
            end else if (CLKDIV == 1'b1) begin
                IODELAY_ISERDES_RESET[0] <= SYNC_RESET;
                IODELAY_INC[0] <= SYNC_INC;
                IODELAY_CE[0] <= SYNC_CE;

                ISERDES_BITSLIP[0] <= SYNC_BITSLIP;

                SYNC_DATA <= ISERDES_DATA;
            end
        end
    end
endgenerate

endmodule
