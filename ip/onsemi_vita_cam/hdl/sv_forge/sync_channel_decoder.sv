////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity syncchanneldecoder
// (ip/onsemi_vita_cam/hdl/sv_forge/sync_channel_decoder.sv)

module syncchanneldecoder #(
    parameter int NROF_CONN,
    parameter int DATAWIDTH,
    parameter int NROF_WINDOWS,
    parameter int C_INCLUDE_MONITOR
) (
    // Control signals
    input  logic                                         CLOCK,
    input  logic                                         RESET,

    // Internal signaling
    input  logic                                         en_decoder,

    output logic                                         PAR_DATA_RDEN,
    input  logic                                         PAR_DATA_EMPTY,
    input  logic [(NROF_CONN*DATAWIDTH)-1:0]             PAR_DATAIN,

    output logic [DATAWIDTH-1:0]                         PAR_SYNCOUT,
    output logic [((NROF_CONN-1)*DATAWIDTH)-1:0]         PAR_DATAOUT,
    output logic                                         PAR_DATA_IMGVALID,
    output logic                                         PAR_DATA_BLACKVALID,
    output logic                                         PAR_DATA_LINE,
    output logic                                         PAR_DATA_FRAME,
    output logic                                         KERNEL_ODD_EVEN,
    output logic                                         START_KERNEL,

    input  logic [31:0]                                  StartOddEven,

    input  logic [9:0]                                   LS_value,
    input  logic [9:0]                                   LE_value,
    input  logic [9:0]                                   FS_value,
    input  logic [9:0]                                   FE_value,
    input  logic [9:0]                                   BL_value,
    input  logic [9:0]                                   IMG_value,
    input  logic [9:0]                                   TR_value,
    input  logic [9:0]                                   CRC_value,

    // synchro signals
    output logic                                         framestart,

    output logic                                         windowstart,
    output logic                                         windowend,

    output logic                                         linestart,
    output logic                                         lineend,

    output logic                                         blacklinestart,
    output logic                                         blacklineend,

    output logic                                         imagelinestart,
    output logic                                         imagelineend,

    output logic                                         validcrc,

    // counters
    output logic [31:0]                                  FramesCnt,

    // lines/frame counter
    output logic [31:0]                                  BlackLinesCnt,
    output logic [31:0]                                  ImgLinesCnt,

    // pixels/frame counter
    output logic [31:0]                                  BlackPixelCnt,
    output logic [31:0]                                  ImgPixelCnt,

    // windows/frame counter
    output logic [31:0]                                  WindowsCnt,

    // clocks/frame counter -> fps
    output logic [31:0]                                  ClocksCnt,

    output logic [31:0]                                  StartLineCnt,
    output logic [31:0]                                  EndLineCnt,

    // monitors
    input  logic [1:0]                                   MONITOR,

    output logic [31:0]                                  Monitor0HighCnt,
    output logic [31:0]                                  Monitor0LowCnt,
    output logic [31:0]                                  Monitor1HighCnt,
    output logic [31:0]                                  Monitor1LowCnt
);

    logic [DATAWIDTH-1:0] SyncChannel;
    logic [((NROF_CONN-1)*DATAWIDTH)-1:0] DataChannels;

    logic [DATAWIDTH-1:0] DataChannel0;
    logic [DATAWIDTH-1:0] DataChannel1;
    logic [DATAWIDTH-1:0] DataChannel2;
    logic [DATAWIDTH-1:0] DataChannel3;

    logic [DATAWIDTH-1:0] ParOutChannel0;
    logic [DATAWIDTH-1:0] ParOutChannel1;
    logic [DATAWIDTH-1:0] ParOutChannel2;
    logic [DATAWIDTH-1:0] ParOutChannel3;

    logic [DATAWIDTH-1:0] SyncDelayPipe [0:5];
    logic [((NROF_CONN-1)*DATAWIDTH)-1:0] DataDelayPipe [0:5];
    logic [5:0] DataValidPipe;

    localparam logic [DATAWIDTH-1:0] zeros = '0;

    logic startframe;

    logic startwindow;
    logic endwindow;

    logic [1023:0] startwindowid;
    logic [1023:0] endwindowid;

    logic [DATAWIDTH-1:0] windowid;

    logic startline;
    logic endline;

    logic startblackline;
    logic endblackline;

    logic startimageline;
    logic endimageline;

    logic blackdatavalid;
    logic imgdatavalid;
    logic datavalid;

    logic crcvalid;

    logic en_valid;

    logic [31:0] StartLineCntr;
    logic [31:0] EndLineCntr;

    logic rst_cntrs;
    logic decode;
    logic [15:0] enpipe;
    logic syncvalid;
    logic syncvalid_r;

    // framescounter
    logic [31:0] FramesCntr;

    // lines/frame counter
    logic [31:0] BlackLinesCntr;
    logic [31:0] ImgLinesCntr;

    // pixels/frame counter
    logic [31:0] BlackPixelCntr;
    logic [31:0] ImgPixelCntr;

    // windows/frame counter
    logic [31:0] WindowsCntr;

    // clocks/frame counter -> fps
    logic [31:0] ClocksCntr;

    typedef enum logic [1:0] {
        DataState_Idle  = 2'd0,
        DataState_Valid = 2'd1
    } DataStatetp;

    DataStatetp BlackDataState = DataState_Idle;
    DataStatetp ImgDataState   = DataState_Idle;

    typedef enum logic [1:0] {
        DecoderState_Idle               = 2'd0,
        DecoderState_DetectEnableStart  = 2'd1,
        DecoderState_Enabled            = 2'd2
    } DecoderEnablerStatetp;

    DecoderEnablerStatetp DecoderEnablerState = DecoderState_Idle;

    typedef enum logic [0:0] {
        BlackLineState_WaitFirstBlackLine = 1'b0,
        BlackLineState_CountBlackLines    = 1'b1
    } blacklinecntstatetp;

    blacklinecntstatetp blacklinecntstate;

    logic [31:0] Monitor0HighCntr;
    logic [31:0] Monitor0LowCntr;
    logic [31:0] Monitor1HighCntr;
    logic [31:0] Monitor1LowCntr;

    logic [1:0] monitor_rising;
    logic [1:0] monitor_falling;

    logic [1:0] Monitor_sync [2:0];

    assign SyncChannel = PAR_DATAIN[DATAWIDTH-1:0];
    assign DataChannels = PAR_DATAIN[((NROF_CONN*DATAWIDTH)-1):DATAWIDTH];

    assign DataChannel0 = PAR_DATAIN[((DATAWIDTH-1)+1*DATAWIDTH):(1*DATAWIDTH)];
    assign DataChannel1 = PAR_DATAIN[((DATAWIDTH-1)+2*DATAWIDTH):(2*DATAWIDTH)];
    assign DataChannel2 = PAR_DATAIN[((DATAWIDTH-1)+3*DATAWIDTH):(3*DATAWIDTH)];
    assign DataChannel3 = PAR_DATAIN[((DATAWIDTH-1)+4*DATAWIDTH):(4*DATAWIDTH)];

    assign ParOutChannel0 = PAR_DATAOUT[((DATAWIDTH-1)+0*DATAWIDTH):(0*DATAWIDTH)];
    assign ParOutChannel1 = PAR_DATAOUT[((DATAWIDTH-1)+1*DATAWIDTH):(1*DATAWIDTH)];
    assign ParOutChannel2 = PAR_DATAOUT[((DATAWIDTH-1)+2*DATAWIDTH):(2*DATAWIDTH)];
    assign ParOutChannel3 = PAR_DATAOUT[((DATAWIDTH-1)+3*DATAWIDTH):(3*DATAWIDTH)];

    assign PAR_DATA_RDEN = enpipe[4];
    assign en_valid      = enpipe[15] & en_decoder;
    assign syncvalid     = ~PAR_DATA_EMPTY;
    assign syncvalid_r   = DataValidPipe[0];

    always_ff @(posedge CLOCK or posedge RESET) begin : EnPipePr
        if (RESET) begin
            enpipe <= 16'b0000000000000000;
        end else begin
            enpipe[0] <= en_decoder;
            for (int i = 0; i <= 14; i++) begin
                enpipe[i+1] <= enpipe[i];
            end
        end
    end

    always_ff @(posedge CLOCK or posedge RESET) begin : DataPipe
        if (RESET) begin
            for (int i = 0; i <= 5; i++) begin
                SyncDelayPipe[i] <= '0;
            end
            PAR_SYNCOUT     <= '0;
            DataValidPipe   <= 6'b000000;

            PAR_DATA_LINE   <= 1'b0;
            PAR_DATA_FRAME  <= 1'b0;
        end else begin
            PAR_DATA_LINE  <= (startimageline | startblackline) & syncvalid_r;
            PAR_DATA_FRAME <= startframe & syncvalid_r;

            if (PAR_DATA_EMPTY == 1'b0) begin
                SyncDelayPipe[0] <= SyncChannel;
                DataDelayPipe[0] <= DataChannels;
                for (int i = 0; i <= 4; i++) begin
                    SyncDelayPipe[i+1] <= SyncDelayPipe[i];
                    DataDelayPipe[i+1] <= DataDelayPipe[i];
                end
            end

            PAR_DATAOUT <= DataDelayPipe[3];
            PAR_SYNCOUT <= SyncDelayPipe[3];

            for (int i = 0; i <= 4; i++) begin
                DataValidPipe[i+1] <= DataValidPipe[i];
            end

            DataValidPipe[0] <= ~PAR_DATA_EMPTY;
        end
    end

    assign PAR_DATA_IMGVALID   = imgdatavalid & DataValidPipe[1];
    assign PAR_DATA_BLACKVALID = blackdatavalid & DataValidPipe[1];

    assign framestart    = startframe;

    assign windowstart   = startwindow;
    assign windowend     = endwindow;

    assign linestart     = startline;
    assign lineend       = endline;

    assign blacklinestart = startblackline;
    assign blacklineend   = endblackline;

    assign imagelinestart = startimageline;
    assign imagelineend   = endimageline;

    assign validcrc      = crcvalid & DataValidPipe[1];

    // counters
    assign FramesCnt     = FramesCntr;

    // lines/frame count
    assign BlackLinesCnt = BlackLinesCntr;
    assign ImgLinesCnt   = ImgLinesCntr;

    // pixels/frame count
    assign BlackPixelCnt = BlackPixelCntr;
    assign ImgPixelCnt   = ImgPixelCntr;

    // windows/frame count
    assign WindowsCnt    = WindowsCntr;

    assign StartLineCnt  = StartLineCntr;
    assign EndLineCnt    = EndLineCntr;

    always_ff @(posedge CLOCK or posedge RESET) begin : Decoder
        if (RESET) begin
            startframe          <= 1'b0;
            startwindow         <= 1'b0;
            endwindow           <= 1'b0;
            startline           <= 1'b0;
            startblackline      <= 1'b0;
            startimageline      <= 1'b0;
            endline             <= 1'b0;
            endblackline        <= 1'b0;
            endimageline        <= 1'b0;

            datavalid           <= 1'b0;
            blackdatavalid      <= 1'b0;
            imgdatavalid        <= 1'b0;

            crcvalid            <= 1'b0;

            BlackDataState      <= DataState_Idle;

            windowid            <= '0;
            startwindowid       <= '0;
            endwindowid         <= '0;

            decode              <= 1'b0;
        end else begin
            if (en_valid) begin
                case (DecoderEnablerState)
                    DecoderState_Idle : begin
                        decode <= 1'b0;
                        if (SyncDelayPipe[2] == LS_value[9 -: DATAWIDTH] && SyncDelayPipe[0] == BL_value[9 -: DATAWIDTH]) begin
                            DecoderEnablerState <= DecoderState_DetectEnableStart;
                        end
                    end

                    DecoderState_DetectEnableStart : begin
                        if (SyncDelayPipe[0] == FS_value[9 -: DATAWIDTH]) begin
                            decode              <= 1'b1;
                            DecoderEnablerState <= DecoderState_Enabled;
                        end
                    end

                    DecoderState_Enabled : begin
                        decode <= 1'b1;
                    end

                    default : begin
                        DecoderEnablerState <= DecoderState_Idle;
                    end
                endcase
            end else begin
                decode              <= 1'b0;
                DecoderEnablerState <= DecoderState_Idle;
            end

            if (decode) begin
                startframe <= 1'b0;
                if (SyncDelayPipe[2] == FS_value[9 -: DATAWIDTH] && SyncDelayPipe[1] == zeros[9 -: DATAWIDTH]) begin
                    startframe <= 1'b1;
                end
            end else begin
                startframe <= 1'b0;
            end

            // start window detection
            if (decode) begin
                startwindow   <= 1'b0;
                startwindowid <= '0;
                if (SyncDelayPipe[2] == FS_value[9 -: DATAWIDTH]) begin
                    startwindow       <= 1'b1;
                    startwindowid     <= (1024'b1 << SyncDelayPipe[1]);
                    windowid          <= SyncDelayPipe[1];
                end
            end else begin
                startwindow   <= 1'b0;
                startwindowid <= '0;
            end

            // end window detection
            if (decode) begin
                endwindow   <= 1'b0;
                endwindowid <= '0;
                if (SyncDelayPipe[4] == FE_value[9 -: DATAWIDTH]) begin
                    endwindow   <= 1'b1;
                    endwindowid <= (1024'b1 << SyncDelayPipe[3]);
                end
            end else begin
                endwindowid <= '0;
                endwindow   <= 1'b0;
            end

            // start line pulse generation
            if (decode) begin
                startline <= 1'b0;
                if (SyncDelayPipe[2] == LS_value[9 -: DATAWIDTH]) begin
                    startline <= 1'b1;
                end
            end else begin
                startline <= 1'b0;
            end

            if (decode) begin
                startblackline <= 1'b0;
                if (SyncDelayPipe[2] == LS_value[9 -: DATAWIDTH] && SyncDelayPipe[0] == BL_value[9 -: DATAWIDTH]) begin
                    startblackline <= 1'b1;
                end
            end else begin
                startblackline <= 1'b0;
            end

            if (decode) begin
                startimageline <= 1'b0;
                if ((SyncDelayPipe[2][DATAWIDTH-2:0] == LS_value[(10-DATAWIDTH) +: (DATAWIDTH-1)] && SyncDelayPipe[0] == IMG_value[9 -: DATAWIDTH]) ||
                    (SyncDelayPipe[2][DATAWIDTH-2:0] == LS_value[(10-DATAWIDTH) +: (DATAWIDTH-1)] && SyncDelayPipe[1][DATAWIDTH-2:0] == LS_value[(10-DATAWIDTH) +: (DATAWIDTH-1)]) ||
                    (SyncDelayPipe[2][DATAWIDTH-2:0] == LS_value[(10-DATAWIDTH) +: (DATAWIDTH-1)] && SyncDelayPipe[0][DATAWIDTH-2:0] == LS_value[(10-DATAWIDTH) +: (DATAWIDTH-1)])
                    ) begin
                    startimageline <= 1'b1;
                end
            end else begin
                startimageline <= 1'b0;
            end

            // end line pulse generation
            if (decode) begin
                endline <= 1'b0;
                if (SyncDelayPipe[4] == LE_value[9 -: DATAWIDTH]) begin
                    endline <= 1'b1;
                end
            end else begin
                endline <= 1'b0;
            end

            if (decode) begin
                endblackline <= 1'b0;
                if (SyncDelayPipe[5] == BL_value[9 -: DATAWIDTH] && SyncDelayPipe[4] == LE_value[9 -: DATAWIDTH]) begin
                    endblackline <= 1'b1;
                end
            end else begin
                endblackline <= 1'b0;
            end

            if (decode) begin
                endimageline <= 1'b0;
                if ((SyncDelayPipe[5] == IMG_value[9 -: DATAWIDTH] && SyncDelayPipe[4][DATAWIDTH-2:0] == LE_value[(10-DATAWIDTH) +: (DATAWIDTH-1)]) ||
                    (SyncDelayPipe[5][DATAWIDTH-2:0] == LE_value[(10-DATAWIDTH) +: (DATAWIDTH-1)] && SyncDelayPipe[4][DATAWIDTH-2:0] == LE_value[(10-DATAWIDTH) +: (DATAWIDTH-1)])
                    ) begin
                    endimageline <= 1'b1;
                end
            end else begin
                endimageline <= 1'b0;
            end

            // data valid generation
            datavalid <= 1'b0;
            if (decode) begin
                if (SyncDelayPipe[3] == TR_value[9 -: DATAWIDTH] ||
                    SyncDelayPipe[3] == CRC_value[9 -: DATAWIDTH]
                    ) begin
                    datavalid <= 1'b0;
                end else begin
                    datavalid <= 1'b1;
                end
            end

            // black data valid
            if (decode) begin
                case (BlackDataState)
                    DataState_Idle : begin
                        if (startblackline && syncvalid_r) begin
                            blackdatavalid <= 1'b1;
                            BlackDataState <= DataState_Valid;
                        end else begin
                            blackdatavalid <= 1'b0;
                        end
                    end

                    DataState_Valid : begin
                        if (endblackline && syncvalid_r) begin
                            blackdatavalid <= 1'b0;
                            BlackDataState <= DataState_Idle;
                        end else begin
                            blackdatavalid <= 1'b1;
                        end
                    end

                    default : begin
                        blackdatavalid <= 1'b0;
                        BlackDataState <= DataState_Idle;
                    end
                endcase
            end else begin
                blackdatavalid <= 1'b0;
                BlackDataState <= DataState_Idle;
            end

            // image data valid
            if (decode) begin
                case (ImgDataState)
                    DataState_Idle : begin
                        if (startimageline && syncvalid_r) begin
                            imgdatavalid <= 1'b1;
                            ImgDataState <= DataState_Valid;
                        end else begin
                            imgdatavalid <= 1'b0;
                        end
                    end

                    DataState_Valid : begin
                        if (endimageline && !startimageline && syncvalid_r) begin
                            imgdatavalid <= 1'b0;
                            ImgDataState <= DataState_Idle;
                        end else begin
                            imgdatavalid <= 1'b1;
                        end
                    end

                    default : begin
                        imgdatavalid <= 1'b0;
                        ImgDataState <= DataState_Idle;
                    end
                endcase
            end else begin
                imgdatavalid <= 1'b0;
                ImgDataState <= DataState_Idle;
            end

            // CRC
            if (decode) begin
                crcvalid <= 1'b0;
                if (SyncDelayPipe[3] == CRC_value[9 -: DATAWIDTH]) begin
                    crcvalid <= 1'b1;
                end
            end else begin
                crcvalid <= 1'b0;
            end
        end
    end

    always_ff @(posedge CLOCK or posedge RESET) begin : Counters
        if (RESET) begin
            StartLineCntr  <= 32'd0;
            EndLineCntr    <= 32'd0;

            rst_cntrs      <= 1'b0;

            FramesCntr     <= 32'd0;
            BlackLinesCntr <= 32'd0;
            ImgLinesCntr   <= 32'd0;
            BlackPixelCntr <= 32'd0;
            ImgPixelCntr   <= 32'd0;

            WindowsCntr    <= 32'd0;
            ClocksCntr     <= 32'd0;
            ClocksCnt      <= 32'd0;
        end else begin
            // counter rst logic
            if (enpipe[0] == 1'b1 && enpipe[1] == 1'b0) begin
                rst_cntrs <= 1'b1;
            end else begin
                rst_cntrs <= 1'b0;
            end

            // startlinecounter (/readout) (including black lines)
            if (rst_cntrs) begin
                StartLineCntr <= 32'd0;
                EndLineCntr   <= 32'd0;
            end else begin
                if (syncvalid_r) begin
                    if (startline && decode) begin
                        StartLineCntr <= StartLineCntr + 32'd1;
                    end
                    if (endline && decode) begin
                        EndLineCntr <= EndLineCntr + 32'd1;
                    end
                end
            end

            // framescounter
            if (rst_cntrs) begin
                FramesCntr <= 32'd0;
            end else begin
                if (syncvalid_r) begin
                    if (startframe && decode) begin
                        FramesCntr <= FramesCntr + 32'd1;
                    end
                end
            end

            // lines/frame counter
            if (rst_cntrs) begin
                BlackLinesCntr      <= 32'd0;
                blacklinecntstate   <= BlackLineState_WaitFirstBlackLine;
            end else begin
                if (syncvalid_r) begin
                    case (blacklinecntstate)
                        BlackLineState_WaitFirstBlackLine : begin
                            if (startblackline) begin
                                BlackLinesCntr    <= 32'h00000001;
                                blacklinecntstate <= BlackLineState_CountBlackLines;
                            end
                        end

                        BlackLineState_CountBlackLines : begin
                            if (startblackline) begin
                                BlackLinesCntr <= BlackLinesCntr + 32'd1;
                            end else if (startimageline) begin
                                blacklinecntstate <= BlackLineState_WaitFirstBlackLine;
                            end
                        end

                        default : begin
                            blacklinecntstate <= BlackLineState_WaitFirstBlackLine;
                        end
                    endcase
                end
            end

            if (rst_cntrs || (startframe && decode)) begin
                ImgLinesCntr <= 32'd0;
            end else begin
                if (syncvalid_r && decode) begin
                    if (startimageline) begin
                        ImgLinesCntr <= ImgLinesCntr + 32'd1;
                    end
                end
            end

            // pixels/frame counter
            if (rst_cntrs || startblackline) begin
                BlackPixelCntr <= 32'd0;
            end else begin
                if (syncvalid_r) begin
                    if (blackdatavalid) begin
                        BlackPixelCntr <= BlackPixelCntr + 32'd1;
                    end
                end
            end

            if (rst_cntrs || (startimageline && decode)) begin
                ImgPixelCntr <= 32'd0;
            end else begin
                if (syncvalid_r && decode) begin
                    if (imgdatavalid) begin
                        ImgPixelCntr <= ImgPixelCntr + 32'd1;
                    end
                end
            end

            // windows/frame counter
            if (rst_cntrs) begin
                WindowsCntr <= 32'd0;
            end else if (startframe && decode) begin
                WindowsCntr <= 32'h00000001;
            end else begin
                if (syncvalid_r && decode) begin
                    if (startwindow) begin
                        WindowsCntr <= WindowsCntr + 32'd1;
                    end
                end
            end

            // clocks/frame counter -> fps
            if (startframe && syncvalid_r) begin
                ClocksCntr <= 32'd0;
                ClocksCnt  <= ClocksCntr;
            end else begin
                ClocksCntr <= ClocksCntr + 32'd1;
            end
        end
    end

    always_ff @(posedge CLOCK or posedge RESET) begin : Odd_Even_indication
        if (RESET) begin
            KERNEL_ODD_EVEN <= 1'b0;
            START_KERNEL    <= 1'b0;
        end else begin
            START_KERNEL <= 1'b0;
            if (startwindow) begin
                KERNEL_ODD_EVEN <= StartOddEven[windowid[4:0]];
                START_KERNEL    <= 1'b1;
            end
        end
    end

    generate
        if (C_INCLUDE_MONITOR == 1) begin : WITH_MONITOR_PARSER

            // monitor parser
            // also used for lightsource triggering
            always_ff @(posedge CLOCK or posedge RESET) begin : monitor_parser
                if (RESET) begin
                    Monitor0HighCntr <= 32'd0;
                    Monitor0LowCntr  <= 32'd0;
                    Monitor1HighCntr <= 32'd0;
                    Monitor1LowCntr  <= 32'd0;

                    Monitor0HighCnt  <= 32'd0;
                    Monitor0LowCnt   <= 32'd0;
                    Monitor1HighCnt  <= 32'd0;
                    Monitor1LowCnt   <= 32'd0;

                    monitor_rising   <= 2'b00;
                    monitor_falling  <= 2'b00;

                    for (int i = 0; i <= 2; i++) begin
                        Monitor_sync[i] <= 2'b00;
                    end
                end else begin
                    // defaults
                    Monitor_sync[0][0] <= MONITOR[0];
                    Monitor_sync[0][1] <= MONITOR[1];

                    for (int i = 0; i <= 1; i++) begin
                        Monitor_sync[i+1] <= Monitor_sync[i];
                    end

                    // monitor counters
                    for (int i = 0; i <= 1; i++) begin
                        monitor_rising[i]  <= 1'b0;
                        monitor_falling[i] <= 1'b0;
                        if (decode) begin
                            if (Monitor_sync[2][i] == 1'b0 && Monitor_sync[1][i] == 1'b1) begin // rising edge
                                monitor_rising[i] <= 1'b1;
                            end else if (Monitor_sync[2][0] == 1'b1 && Monitor_sync[1][i] == 1'b0) begin // falling edge
                                monitor_falling[i] <= 1'b1;
                            end
                        end
                    end

                    if (decode) begin
                        if (monitor_rising[0]) begin
                            Monitor0HighCnt  <= Monitor0HighCntr;
                            Monitor0HighCntr <= 32'd0;
                        end else if (Monitor_sync[2][0]) begin
                            Monitor0HighCntr <= Monitor0HighCntr + 32'd1;
                        end

                        if (monitor_falling[0]) begin
                            Monitor0LowCnt  <= Monitor0LowCntr;
                            Monitor0LowCntr <= 32'd0;
                        end else if (Monitor_sync[2][0] == 1'b0) begin
                            Monitor0LowCntr <= Monitor0LowCntr + 32'd1;
                        end

                        if (monitor_rising[1]) begin
                            Monitor1HighCnt  <= Monitor1HighCntr;
                            Monitor1HighCntr <= 32'd0;
                        end else if (Monitor_sync[2][1]) begin
                            Monitor1HighCntr <= Monitor1HighCntr + 32'd1;
                        end

                        if (monitor_falling[1]) begin
                            Monitor1LowCnt  <= Monitor1LowCntr;
                            Monitor1LowCntr <= 32'd0;
                        end else if (Monitor_sync[2][1] == 1'b0) begin
                            Monitor1LowCntr <= Monitor1LowCntr + 32'd1;
                        end
                    end
                end
            end

        end
    endgenerate

endmodule
