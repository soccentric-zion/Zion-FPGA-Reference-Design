////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity VideoSyncGen
// (ip/onsemi_vita_cam/hdl/sv_forge/video_sync_architect.sv)

module VideoSyncGen #(
    parameter int HWidth_g = 16,
    parameter int VWidth_g = 16
) (
    // Global Reset
    input  logic                  i_Clk_p,
    input  logic                  i_Reset_p,

    input  logic                  i_Restart_p,

    // Video Configuration
    input  logic [15:0]           iv16_VidHActive_p,
    input  logic [15:0]           iv16_VidHFPorch_p,
    input  logic [15:0]           iv16_VidHSync_p,
    input  logic [15:0]           iv16_VidHBPorch_p,

    input  logic [15:0]           iv16_VidVActive_p,
    input  logic [15:0]           iv16_VidVFPorch_p,
    input  logic [15:0]           iv16_VidVSync_p,
    input  logic [15:0]           iv16_VidVBPorch_p,

    // Video Synchronization Signals
    output logic                  o_HSync_p,
    output logic                  o_VSync_p,
    output logic                  o_De_p,
    output logic                  o_HBlank_p,
    output logic                  o_VBlank_p,

    // Data Request strobe (1 cycle in advance of synchronization signals)
    output logic [HWidth_g-1:0]   ov_HCount_p,
    output logic [VWidth_g-1:0]   ov_VCount_p,
    output logic                  o_PixelRequest_p
);

    // Video Synchronization Signals
    logic HSync_s;
    logic VSync_s;
    logic De_s;
    logic HBlank_s;
    logic VBlank_s;

    // Data Request strobe (1 cycle in advance of synchronization signals)
    logic [HWidth_g-1:0] v_HCount_s;
    logic [VWidth_g-1:0] v_VCount_s;
    logic PixelRequest_s;

    // Sync State Machines
    typedef enum logic [1:0] {
        FrontPorch_c  = 2'd0,
        SyncPulse_c   = 2'd1,
        BackPorch_c   = 2'd2,
        ActiveVideo_c = 2'd3
    } SyncState_t;

    SyncState_t HSyncState_s   = FrontPorch_c;
    SyncState_t VSyncState_s   = FrontPorch_c;
    SyncState_t VSyncStateD1_s = FrontPorch_c;

    logic [HWidth_g+1:0] v_HSyncCount_s;
    logic [VWidth_g+1:0] v_VSyncCount_s;

    logic HSyncDone_s;
    logic VSyncDone_s;

    logic HSyncA1_s;
    logic VSyncA1_s;
    logic DeA1_s;
    logic HBlankA1_s;
    logic VBlankA1_s;

    logic [15:0] VidHFPorch_m1;
    logic [14:0] VidHSync_m1;
    logic [15:0] VidHBPorch_m1;
    logic [15:0] VidHActive_m1;
    logic [15:0] VidVFPorch_m1;
    logic [14:0] VidVSync_m1;
    logic [15:0] VidVActive_m1;

    assign VidHFPorch_m1 = iv16_VidHFPorch_p - 16'd1;
    assign VidHSync_m1   = iv16_VidHSync_p[14:0] - 15'd1;
    assign VidHBPorch_m1 = iv16_VidHBPorch_p - 16'd1;
    assign VidHActive_m1 = iv16_VidHActive_p - 16'd1;
    assign VidVFPorch_m1 = iv16_VidVFPorch_p - 16'd1;
    assign VidVSync_m1   = iv16_VidVSync_p[14:0] - 15'd1;
    assign VidVActive_m1 = iv16_VidVActive_p - 16'd1;

    // Output port assignments
    assign o_VSync_p        = VSync_s;
    assign o_HSync_p        = HSync_s;
    assign o_De_p           = De_s;
    assign o_HBlank_p       = HBlank_s;
    assign o_VBlank_p       = VBlank_s;

    assign ov_HCount_p      = v_HCount_s;
    assign ov_VCount_p      = v_VCount_s;
    assign o_PixelRequest_p = PixelRequest_s;

    // Pixel Request is advanced version of DE
    assign PixelRequest_s = DeA1_s;

    // HSync State Machine
    always_ff @(posedge i_Clk_p or posedge i_Reset_p) begin : HSyncFsm_l
        if (i_Reset_p) begin
            HSyncState_s   <= FrontPorch_c;
            v_HSyncCount_s <= '0;
            HSyncA1_s      <= 1'b0;
            DeA1_s         <= 1'b0;
            HBlankA1_s     <= 1'b0;
            HSync_s        <= 1'b0;
            De_s           <= 1'b0;
            HBlank_s       <= 1'b0;
            v_HCount_s     <= '0;
            HSyncDone_s    <= 1'b0;
        end else begin
            if (i_Restart_p) begin
                // Start at Active Video
                v_HSyncCount_s <= '0;
                HSyncState_s   <= ActiveVideo_c;
                v_HCount_s     <= '0;
                DeA1_s         <= 1'b1;
                HBlankA1_s     <= 1'b0;
            end else begin
                // Default values
                HSyncDone_s <= 1'b0;

                // HSync Counter
                v_HSyncCount_s <= v_HSyncCount_s + 1'b1;

                // HSync State Machine
                case (HSyncState_s)
                    FrontPorch_c : begin
                        if (v_HSyncCount_s >= VidHFPorch_m1) begin
                            v_HSyncCount_s <= '0;
                            HSyncDone_s    <= 1'b1;
                            HSyncState_s   <= SyncPulse_c;
                            if (iv16_VidHSync_p[15] == 1'b1) begin
                                HSyncA1_s <= 1'b1; // Active High sync pulse
                            end else begin
                                HSyncA1_s <= 1'b0; // Active Low sync pulse
                            end
                        end
                    end

                    SyncPulse_c : begin
                        if (v_HSyncCount_s >= VidHSync_m1) begin
                            v_HSyncCount_s <= '0;
                            HSyncState_s   <= BackPorch_c;
                            if (iv16_VidHSync_p[15] == 1'b1) begin
                                HSyncA1_s <= 1'b0; // Active High sync pulse
                            end else begin
                                HSyncA1_s <= 1'b1; // Active Low sync pulse
                            end
                        end
                    end

                    BackPorch_c : begin
                        if (v_HSyncCount_s >= VidHBPorch_m1) begin
                            v_HSyncCount_s <= '0;
                            HSyncState_s   <= ActiveVideo_c;
                            v_HCount_s     <= '0;
                            if (VSyncState_s == ActiveVideo_c) begin
                                DeA1_s <= 1'b1;
                            end
                            HBlankA1_s <= 1'b0;
                        end
                    end

                    ActiveVideo_c : begin
                        v_HCount_s <= v_HCount_s + 1'b1;
                        if (v_HSyncCount_s >= VidHActive_m1) begin
                            v_HSyncCount_s <= '0;
                            HSyncState_s   <= FrontPorch_c;
                            DeA1_s         <= 1'b0;
                            HBlankA1_s     <= 1'b1;
                        end
                    end

                    default : begin
                        HSyncState_s   <= ActiveVideo_c;
                        v_HSyncCount_s <= '0;
                        HSyncDone_s    <= 1'b0;
                    end
                endcase

                // non-advanced versions of synchronization signals (ie. delayed by 1 clock cycle)
                HSync_s  <= HSyncA1_s;
                De_s     <= DeA1_s;
                HBlank_s <= HBlankA1_s;
            end
        end
    end

    // VSync State Machine
    always_ff @(posedge i_Clk_p or posedge i_Reset_p) begin : VSyncFsm_l
        if (i_Reset_p) begin
            VSyncState_s   <= FrontPorch_c;
            VSyncStateD1_s <= FrontPorch_c;
            v_VSyncCount_s <= '0;
            VSyncA1_s      <= 1'b0;
            VBlankA1_s     <= 1'b0;
            VSync_s        <= 1'b0;
            VBlank_s       <= 1'b0;
            v_VCount_s     <= '0;
            VSyncDone_s    <= 1'b0;
        end else begin
            if (i_Restart_p) begin
                // Start at Active Video
                v_VSyncCount_s <= '0;
                VSyncState_s   <= ActiveVideo_c;
                v_VCount_s     <= '0;
                VSyncDone_s    <= 1'b1;
                VBlankA1_s     <= 1'b0;
                VBlank_s       <= 1'b0;
                if (iv16_VidVSync_p[15] == 1'b1) begin
                    VSyncA1_s <= 1'b0; // Active High sync pulse
                    VSync_s   <= 1'b0;
                end else begin
                    VSyncA1_s <= 1'b1; // Active Low sync pulse
                    VSync_s   <= 1'b1;
                end
            end else begin
                // Default values
                VSyncDone_s <= 1'b0;

                if (HSyncDone_s == 1'b1) begin
                    // VSync Counter
                    v_VSyncCount_s <= v_VSyncCount_s + 1'b1;

                    // VSync State Machine
                    case (VSyncState_s)
                        FrontPorch_c : begin
                            if (v_VSyncCount_s >= VidVFPorch_m1) begin
                                v_VSyncCount_s <= '0;
                                VSyncState_s   <= SyncPulse_c;
                                if (iv16_VidVSync_p[15] == 1'b1) begin
                                    VSyncA1_s <= 1'b1; // Active High sync pulse
                                end else begin
                                    VSyncA1_s <= 1'b0; // Active Low sync pulse
                                end
                            end
                        end

                        SyncPulse_c : begin
                            if (v_VSyncCount_s >= VidVSync_m1) begin
                                v_VSyncCount_s <= '0;
                                VSyncState_s   <= BackPorch_c;
                                if (iv16_VidVSync_p[15] == 1'b1) begin
                                    VSyncA1_s <= 1'b0; // Active High sync pulse
                                end else begin
                                    VSyncA1_s <= 1'b1; // Active Low sync pulse
                                end
                            end
                        end

                        BackPorch_c : begin
                            // Remain in this state until next i_Restart_p
                            VSyncState_s <= BackPorch_c;
                        end

                        ActiveVideo_c : begin
                            v_VCount_s <= v_VSyncCount_s[VWidth_g-1:0] + 1'b1;
                            if (v_VSyncCount_s >= VidVActive_m1) begin
                                v_VSyncCount_s <= '0;
                                VSyncState_s   <= FrontPorch_c;
                                VBlankA1_s     <= 1'b1;
                            end
                        end

                        default : begin
                            VSyncState_s   <= ActiveVideo_c;
                            v_VSyncCount_s <= '0;
                            VSyncDone_s    <= 1'b0;
                        end
                    endcase

                    // non-advanced versions of synchronization signals (ie. delayed by 1 line)
                    VSync_s        <= VSyncA1_s;
                    VBlank_s       <= VBlankA1_s;

                    // delayed version of VSyncState
                    VSyncStateD1_s <= VSyncState_s;
                end
            end
        end
    end

endmodule
