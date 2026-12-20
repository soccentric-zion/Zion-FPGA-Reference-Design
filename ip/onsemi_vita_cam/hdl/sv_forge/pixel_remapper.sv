////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity remapper
// (ip/onsemi_vita_cam/hdl/sv_forge/pixel_remapper.sv)

module remapper #(
    parameter int NROF_DATACONN,
    parameter int DATAWIDTH,
    parameter int NROF_WINDOWS
) (
    // Control signals
    input  logic                                 CLOCK,
    input  logic                                 RESET,

    input  logic [2:0]                           WriteCfg,
    input  logic [2:0]                           RemapMode,

    // Data input
    input  logic [DATAWIDTH-1:0]                 PAR_SYNC,
    input  logic [(NROF_DATACONN*DATAWIDTH)-1:0] PAR_DATA,
    input  logic                                 PAR_DATA_IMGVALID,
    input  logic                                 PAR_DATA_BLACKVALID,
    input  logic                                 PAR_DATA_CRCVALID,
    input  logic                                 PAR_DATA_LINE,
    input  logic                                 PAR_DATA_FRAME,

    // kernel odd/even control
    input  logic                                 START_KERNEL,
    input  logic                                 KERNEL_ODD_EVEN,
    input  logic [4:0]                           VIDEO_SYNC_IN,
    output logic [4:0]                           VIDEO_SYNC_OUT,

    input  logic                                 en_decoder,

    // Data output
    output logic [(NROF_DATACONN*DATAWIDTH)-1:0] PAR_DATA_OUT,
    output logic                                 PAR_DATA_VALID_OUT,
    output logic                                 PAR_DATA_LINE_OUT,
    output logic                                 PAR_DATA_FRAME_OUT,
    output logic                                 PAR_DATA_WINDOW_OUT
);

    integer index;

    logic kernel;
    logic resetindex;

    logic [(NROF_DATACONN*DATAWIDTH*2)-1:0] DATA;
    logic [(NROF_DATACONN*DATAWIDTH*2)-1:0] DATA_r;
    logic VALID;
    logic VALID_r;
    logic LLINE;
    logic FRAME;
    logic WINDOW;
    logic [1:0] LLINE_r;
    logic [1:0] FRAME_r;
    logic [1:0] WINDOW_r;
    logic [1:0] LLINE_r2;
    logic [1:0] FRAME_r2;
    logic [1:0] WINDOW_r2;

    logic DATA_BUS_VALID;
    logic [(NROF_DATACONN*DATAWIDTH)-1:0] DATA_BUS;
    logic [DATAWIDTH-1:0] SYNC_BUS;

    logic [DATAWIDTH-1:0] Channel1In;
    logic [DATAWIDTH-1:0] Channel2In;
    logic [DATAWIDTH-1:0] Channel3In;
    logic [DATAWIDTH-1:0] Channel4In;

    logic [DATAWIDTH-1:0] Channel1Out;
    logic [DATAWIDTH-1:0] Channel2Out;
    logic [DATAWIDTH-1:0] Channel3Out;
    logic [DATAWIDTH-1:0] Channel4Out;

    logic [4:0] VIDEO_SYNC_r1;
    logic [4:0] VIDEO_SYNC_r2;
    logic [4:0] VIDEO_SYNC_r3;

    assign Channel1In = PAR_DATA[((DATAWIDTH*0)+(DATAWIDTH-1)):(DATAWIDTH*0)];
    assign Channel2In = PAR_DATA[((DATAWIDTH*1)+(DATAWIDTH-1)):(DATAWIDTH*1)];
    assign Channel3In = PAR_DATA[((DATAWIDTH*2)+(DATAWIDTH-1)):(DATAWIDTH*2)];
    assign Channel4In = PAR_DATA[((DATAWIDTH*3)+(DATAWIDTH-1)):(DATAWIDTH*3)];

    assign Channel1Out = PAR_DATA_OUT[((DATAWIDTH*0)+(DATAWIDTH-1)):(DATAWIDTH*0)];
    assign Channel2Out = PAR_DATA_OUT[((DATAWIDTH*1)+(DATAWIDTH-1)):(DATAWIDTH*1)];
    assign Channel3Out = PAR_DATA_OUT[((DATAWIDTH*2)+(DATAWIDTH-1)):(DATAWIDTH*2)];
    assign Channel4Out = PAR_DATA_OUT[((DATAWIDTH*3)+(DATAWIDTH-1)):(DATAWIDTH*3)];

    always_ff @(posedge CLOCK or posedge RESET) begin : RemapProcess
        if (RESET) begin
            VALID      <= 1'b0;
            index      <= 0;
            resetindex <= 1'b0;
            LLINE      <= 1'b0;
            FRAME      <= 1'b0;
            WINDOW     <= 1'b0;
            LLINE_r    <= 2'b00;
            FRAME_r    <= 2'b00;
            WINDOW_r   <= 2'b00;
        end else begin
            VALID    <= 1'b0;

            LLINE    <= PAR_DATA_LINE;
            FRAME    <= PAR_DATA_FRAME;
            WINDOW   <= 1'b0;

            LLINE_r[1]  <= 1'b0;
            FRAME_r[1]  <= 1'b0;
            WINDOW_r[1] <= 1'b0;

            // serial mode
            resetindex     <= ~en_decoder;
            SYNC_BUS       <= PAR_SYNC;
            DATA_BUS       <= PAR_DATA;
            DATA_BUS_VALID <= (PAR_DATA_IMGVALID & WriteCfg[0]) | (PAR_DATA_BLACKVALID & WriteCfg[1]);

            case (RemapMode[2:0])
                3'b000: begin // normal
                    if (kernel == 1'b0) begin // even kernel
                        if (resetindex) begin
                            index <= 0;
                        end else if (DATA_BUS_VALID) begin
                            for (int i = 0; i <= (NROF_DATACONN-1); i++) begin
                                if (DATAWIDTH == 10) begin // 10 bit mode
                                    DATA[((2*i*10)+index*10) +: 10] <= DATA_BUS[(i*10) +: 10];
                                end else begin // 8 bit mode
                                    DATA[((2*i*8)+index*8) +: 8] <= DATA_BUS[(i*8) +: 8];
                                end
                            end

                            if (index == 0) begin
                                LLINE_r[0]  <= LLINE;
                                FRAME_r[0]  <= FRAME;
                                WINDOW_r[0] <= WINDOW;
                            end

                            if (index == 1) begin
                                index <= 0;
                            end else begin
                                index <= index + 1;
                            end
                        end
                    end else begin // odd kernel
                        if (resetindex) begin
                            index <= 0;
                        end else if (DATA_BUS_VALID) begin
                            for (int i = 0; i <= (NROF_DATACONN-1); i++) begin
                                if (DATAWIDTH == 10) begin // 10 bit mode
                                    DATA[((2*i*10)+(1-index)*10) +: 10] <= DATA_BUS[((NROF_DATACONN-i-1)*10) +: 10];
                                end else begin // 8 bit mode
                                    DATA[((2*i*8)+(1-index)*8) +: 8] <= DATA_BUS[((NROF_DATACONN-i-1)*8) +: 8];
                                end
                            end

                            if (index == 0) begin
                                LLINE_r[0]  <= LLINE;
                                FRAME_r[0]  <= FRAME;
                                WINDOW_r[0] <= WINDOW;
                            end

                            if (index == 1) begin
                                index <= 0;
                            end else begin
                                index <= index + 1;
                            end
                        end
                    end
                end

                3'b001: begin // subsampling mono/binning
                    if (resetindex) begin
                        index <= 0;
                    end else if (DATA_BUS_VALID) begin
                        for (int i = 0; i <= (NROF_DATACONN-1); i++) begin
                            if (index == 0) begin // 0
                                if (DATAWIDTH == 10) begin // 10 bit mode
                                    DATA[(i*10) +: 10] <= DATA_BUS[(i*10) +: 10];
                                end else begin // 8 bit mode
                                    DATA[(i*8) +: 8] <= DATA_BUS[(i*8) +: 8];
                                end
                            end else begin // 1
                                if (DATAWIDTH == 10) begin // 10 bit mode
                                    DATA[((((NROF_DATACONN-1)-i)*10)+(NROF_DATACONN*DATAWIDTH)) +: 10] <= DATA_BUS[(i*10) +: 10];
                                end else begin // 8 bit mode
                                    DATA[((((NROF_DATACONN-1)-i)*8)+(NROF_DATACONN*DATAWIDTH)) +: 8] <= DATA_BUS[(i*8) +: 8];
                                end
                            end
                        end

                        if (index == 0) begin
                            LLINE_r[0]  <= LLINE;
                            FRAME_r[0]  <= FRAME;
                            WINDOW_r[0] <= WINDOW;
                        end

                        if (index == 1) begin
                            index <= 0;
                        end else begin
                            index <= index + 1;
                        end
                    end
                end

                3'b010: begin // subsampling color
                    if (resetindex) begin
                        index <= 0;
                    end else if (DATA_BUS_VALID) begin
                        if (index == 0) begin // 0
                            DATA[(DATAWIDTH*0) +: DATAWIDTH] <= DATA_BUS[(0*DATAWIDTH) +: DATAWIDTH];
                            DATA[(DATAWIDTH*7) +: DATAWIDTH] <= DATA_BUS[(1*DATAWIDTH) +: DATAWIDTH];
                            DATA[(DATAWIDTH*2) +: DATAWIDTH] <= DATA_BUS[(2*DATAWIDTH) +: DATAWIDTH];
                            DATA[(DATAWIDTH*5) +: DATAWIDTH] <= DATA_BUS[(3*DATAWIDTH) +: DATAWIDTH];
                        end else begin // 1
                            DATA[(DATAWIDTH*1) +: DATAWIDTH] <= DATA_BUS[(0*DATAWIDTH) +: DATAWIDTH];
                            DATA[(DATAWIDTH*6) +: DATAWIDTH] <= DATA_BUS[(1*DATAWIDTH) +: DATAWIDTH];
                            DATA[(DATAWIDTH*3) +: DATAWIDTH] <= DATA_BUS[(2*DATAWIDTH) +: DATAWIDTH];
                            DATA[(DATAWIDTH*4) +: DATAWIDTH] <= DATA_BUS[(3*DATAWIDTH) +: DATAWIDTH];
                        end

                        if (index == 0) begin
                            LLINE_r[0]  <= LLINE;
                            FRAME_r[0]  <= FRAME;
                            WINDOW_r[0] <= WINDOW;
                        end

                        if (index == 1) begin
                            index <= 0;
                        end else begin
                            index <= index + 1;
                        end
                    end
                end

                3'b011: begin // no remapping
                    if (resetindex) begin
                        index <= 0;
                    end else if (DATA_BUS_VALID) begin
                        for (int i = 0; i <= (NROF_DATACONN-1); i++) begin
                            if (DATAWIDTH == 10) begin // 10 bit mode
                                DATA[(index*(NROF_DATACONN*DATAWIDTH))+(i*10) +: 10] <= DATA_BUS[(i*10) +: 10];
                            end else begin // 8 bit mode
                                DATA[(index*(NROF_DATACONN*DATAWIDTH))+(i*8) +: 8] <= DATA_BUS[(i*8) +: 8];
                            end
                        end

                        if (index == 0) begin
                            LLINE_r[0]  <= LLINE;
                            FRAME_r[0]  <= FRAME;
                            WINDOW_r[0] <= WINDOW;
                        end

                        if (index == 1) begin
                            index <= 0;
                        end else begin
                            index <= index + 1;
                        end
                    end
                end

                3'b100: begin // synchro channel on all outputs
                    if (resetindex) begin
                        index <= 0;
                    end else if (DATA_BUS_VALID) begin
                        for (int i = 0; i <= (NROF_DATACONN-1); i++) begin
                            if (DATAWIDTH == 10) begin // 10 bit mode
                                DATA[(index*(NROF_DATACONN*DATAWIDTH))+(i*10) +: 10] <= SYNC_BUS[9:0];
                            end else begin // 8 bit mode
                                DATA[(index*(NROF_DATACONN*DATAWIDTH))+(i*8) +: 8] <= SYNC_BUS[7:0];
                            end
                        end

                        if (index == 0) begin
                            LLINE_r[0]  <= LLINE;
                            FRAME_r[0]  <= FRAME;
                            WINDOW_r[0] <= WINDOW;
                        end

                        if (index == 1) begin
                            index <= 0;
                        end else begin
                            index <= index + 1;
                        end
                    end
                end

                3'b101: begin // synchro channel on first output
                    if (resetindex) begin
                        index <= 0;
                    end else if (DATA_BUS_VALID) begin
                        for (int i = 0; i <= 0; i++) begin
                            if (DATAWIDTH == 10) begin // 10 bit mode
                                DATA[(index*(NROF_DATACONN*DATAWIDTH))+(i*10) +: 10] <= SYNC_BUS[9:0];
                            end else begin // 8 bit mode
                                DATA[(index*(NROF_DATACONN*DATAWIDTH))+(i*8) +: 8] <= SYNC_BUS[7:0];
                            end
                        end

                        for (int i = 1; i <= (NROF_DATACONN-1); i++) begin
                            if (DATAWIDTH == 10) begin // 10 bit mode
                                DATA[(index*(NROF_DATACONN*DATAWIDTH))+(i*10) +: 10] <= DATA_BUS[(i*10) +: 10];
                            end else begin // 8 bit mode
                                DATA[(index*(NROF_DATACONN*DATAWIDTH))+(i*8) +: 8] <= DATA_BUS[(i*8) +: 8];
                            end
                        end

                        if (index == 0) begin
                            LLINE_r[0]  <= LLINE;
                            FRAME_r[0]  <= FRAME;
                            WINDOW_r[0] <= WINDOW;
                        end

                        if (index == 1) begin
                            index <= 0;
                        end else begin
                            index <= index + 1;
                        end
                    end
                end

                default: begin
                end
            endcase

            if (index == 1 && DATA_BUS_VALID) begin
                VALID <= 1'b1;
            end else begin
                VALID <= 1'b0;
            end
        end
    end

    // kernel selector for normal mode
    always_ff @(posedge CLOCK or posedge RESET) begin : kernelselector
        if (RESET) begin
            kernel <= 1'b0;
        end else begin
            if (START_KERNEL) begin
                kernel <= KERNEL_ODD_EVEN;
            end else begin
                if (index == 1 && DATA_BUS_VALID) begin
                    kernel <= ~kernel;
                end
            end
        end
    end

    always_ff @(posedge CLOCK or posedge RESET) begin : mux
        if (RESET) begin
            VALID_r             <= 1'b0;
            PAR_DATA_OUT        <= '0;
            PAR_DATA_VALID_OUT  <= 1'b0;
            PAR_DATA_LINE_OUT   <= 1'b0;
            PAR_DATA_FRAME_OUT  <= 1'b0;
            PAR_DATA_WINDOW_OUT <= 1'b0;

            VIDEO_SYNC_r1       <= 5'b00000;
            VIDEO_SYNC_r2       <= 5'b00000;
            VIDEO_SYNC_r3       <= 5'b00000;
            VIDEO_SYNC_OUT      <= 5'b00000;
        end else begin
            VALID_r <= VALID;
            DATA_r  <= DATA;

            LLINE_r2  <= LLINE_r;
            FRAME_r2  <= FRAME_r;
            WINDOW_r2 <= WINDOW_r;

            if (VALID) begin // full word valid, write LSBs
                PAR_DATA_OUT        <= DATA[((NROF_DATACONN*DATAWIDTH)-1):0];
                PAR_DATA_LINE_OUT   <= LLINE_r[0];
                PAR_DATA_FRAME_OUT  <= FRAME_r[0];
                PAR_DATA_WINDOW_OUT <= WINDOW_r[0];
            end else if (VALID_r) begin
                PAR_DATA_OUT        <= DATA_r[((NROF_DATACONN*DATAWIDTH*2)-1):(NROF_DATACONN*DATAWIDTH)];
                PAR_DATA_LINE_OUT   <= LLINE_r2[1];
                PAR_DATA_FRAME_OUT  <= FRAME_r2[1];
                PAR_DATA_WINDOW_OUT <= WINDOW_r2[1];
            end

            PAR_DATA_VALID_OUT <= VALID | VALID_r;

            VIDEO_SYNC_r1  <= VIDEO_SYNC_IN;
            VIDEO_SYNC_r2  <= VIDEO_SYNC_r1;
            VIDEO_SYNC_r3  <= VIDEO_SYNC_r2;
            VIDEO_SYNC_OUT <= VIDEO_SYNC_r3;
        end
    end

endmodule
