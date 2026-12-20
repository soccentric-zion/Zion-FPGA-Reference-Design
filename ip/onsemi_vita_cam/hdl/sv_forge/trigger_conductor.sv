////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity triggergenerator
// (ip/onsemi_vita_cam/hdl/sv_forge/trigger_conductor.sv)

module triggergenerator (
    // Control signals
    input  logic        csi_clockreset_clk,
    input  logic        csi_clockreset_reset_n,

    input  logic        coe_external_trigger_in,
    input  logic        readouttrigger,

    input  logic [2:0]  ENABLETRIGGER,
    input  logic [2:0]  SYNCTOREADOUT_OR_EXT,
    input  logic [31:0] DEFAULTFREQ,
    input  logic [31:0] TRIGGERLENGTHLOW0,
    input  logic [31:0] TRIGGERLENGTHHIGH0,
    input  logic [31:0] TRIGGERLENGTHLOW1,
    input  logic [31:0] TRIGGERLENGTHHIGH1,
    input  logic [31:0] TRIGGERLENGTHLOW2,
    input  logic [31:0] TRIGGERLENGTHHIGH2,

    input  logic [31:0] EXTERNAL_TRIGGER_DEB,
    input  logic        EXTERNAL_TRIGGER_POL,
    output logic [2:0]  coe_vita_TRIGGER
);

    logic trigger_0;
    logic trigger_1;
    logic trigger_2;

    logic [32:0] TriggerCntr;

    logic [32:0] FPScounter;
    logic starttrigger;

    logic ext_trigger_deb;
    logic coe_external_trigger_in_d;
    logic [32:0] DebCntr;

    typedef enum logic [2:0] {
        Idle     = 3'd0,
        Trig0High = 3'd1,
        Trig0Low  = 3'd2,
        Trig1High = 3'd3,
        Trig1Low  = 3'd4,
        Trig2High = 3'd5,
        Trig2Low  = 3'd6
    } TriggerStatetp;

    TriggerStatetp TriggerState = Idle;

    assign coe_vita_TRIGGER[0] = trigger_0;
    assign coe_vita_TRIGGER[1] = trigger_1;
    assign coe_vita_TRIGGER[2] = trigger_2;

    // Debounce external trigger: trigger is accepted if input signal does not change
    // for EXTERNAL_TRIGGER_DEB and has right polarity
    always_ff @(posedge csi_clockreset_clk or negedge csi_clockreset_reset_n) begin : debounce
        if (!csi_clockreset_reset_n) begin
            coe_external_trigger_in_d <= 1'b0;
            ext_trigger_deb           <= 1'b0;
            DebCntr                   <= 33'h1FFFFFFFF;
        end else begin
            coe_external_trigger_in_d <= coe_external_trigger_in;

            if ((coe_external_trigger_in ^ coe_external_trigger_in_d) == 1'b1) begin // if change restart
                DebCntr <= {1'b0, EXTERNAL_TRIGGER_DEB};
            end else if (DebCntr[32] == 1'b0) begin
                DebCntr <= DebCntr - 33'd1;
            end

            ext_trigger_deb <= 1'b0;
            if ((DebCntr == 33'd0) && (coe_external_trigger_in_d == EXTERNAL_TRIGGER_POL)) begin // trigger when change is stable and correct pol
                ext_trigger_deb <= 1'b1;
            end
        end
    end

    // Start trigger generation depending on SYNCTOREADOUT_OR_EXT, input triggers and DEFAULT PERIOD/FREQ
    always_ff @(posedge csi_clockreset_clk or negedge csi_clockreset_reset_n) begin : fpsgenerator
        if (!csi_clockreset_reset_n) begin
            starttrigger <= 1'b0;
            FPScounter   <= 33'h1FFFFFFFF;
        end else begin
            starttrigger <= 1'b0;
            if (readouttrigger == 1'b1 && SYNCTOREADOUT_OR_EXT[1] == 1'b1) begin
                starttrigger <= 1'b1;
                FPScounter   <= {1'b0, DEFAULTFREQ};
            end else if (ext_trigger_deb == 1'b1 && SYNCTOREADOUT_OR_EXT[2] == 1'b1) begin
                starttrigger <= 1'b1;
                FPScounter   <= {1'b0, DEFAULTFREQ};
            end else if (FPScounter[32] == 1'b1) begin // default frequency
                starttrigger <= SYNCTOREADOUT_OR_EXT[0];
                FPScounter   <= {1'b0, DEFAULTFREQ};
            end else begin
                FPScounter <= FPScounter - 33'd1;
            end
        end
    end

    // On starttrigger start player (once)
    always_ff @(posedge csi_clockreset_clk or negedge csi_clockreset_reset_n) begin : triggerprocess
        if (!csi_clockreset_reset_n) begin
            trigger_0  <= 1'b0;
            trigger_1  <= 1'b0;
            trigger_2  <= 1'b0;

            TriggerCntr <= 33'h1FFFFFFFF;

            TriggerState <= Idle;
        end else begin
            case (TriggerState)
                Idle : begin // holdoff system Trigger is only accepted when system was idle
                    if (starttrigger == 1'b1 && ENABLETRIGGER[0] == 1'b1) begin
                        trigger_0   <= 1'b1;
                        TriggerCntr <= {1'b0, TRIGGERLENGTHHIGH0};
                        TriggerState <= Trig0High;
                    end
                end

                Trig0High : begin
                    if (TriggerCntr[32] == 1'b1) begin
                        TriggerCntr <= {1'b0, TRIGGERLENGTHLOW0};
                        trigger_0   <= 1'b0;
                        TriggerState <= Trig0Low;
                    end else begin
                        TriggerCntr <= TriggerCntr - 33'd1;
                    end
                end

                Trig0Low : begin
                    if (TriggerCntr[32] == 1'b1) begin
                        if (ENABLETRIGGER[1] == 1'b1) begin
                            trigger_1   <= 1'b1;
                            TriggerCntr <= {1'b0, TRIGGERLENGTHHIGH1};
                            TriggerState <= Trig1High;
                        end else begin
                            TriggerState <= Idle;
                        end
                    end else begin
                        TriggerCntr <= TriggerCntr - 33'd1;
                    end
                end

                Trig1High : begin
                    if (TriggerCntr[32] == 1'b1) begin
                        TriggerCntr <= {1'b0, TRIGGERLENGTHLOW1};
                        trigger_1   <= 1'b0;
                        TriggerState <= Trig1Low;
                    end else begin
                        TriggerCntr <= TriggerCntr - 33'd1;
                    end
                end

                Trig1Low : begin
                    if (TriggerCntr[32] == 1'b1) begin
                        if (ENABLETRIGGER[2] == 1'b1) begin
                            trigger_2   <= 1'b1;
                            TriggerCntr <= {1'b0, TRIGGERLENGTHHIGH2};
                            TriggerState <= Trig2High;
                        end else begin
                            TriggerState <= Idle;
                        end
                    end else begin
                        TriggerCntr <= TriggerCntr - 33'd1;
                    end
                end

                Trig2High : begin
                    if (TriggerCntr[32] == 1'b1) begin
                        TriggerCntr <= {1'b0, TRIGGERLENGTHLOW2};
                        trigger_2   <= 1'b0;
                        TriggerState <= Trig2Low;
                    end else begin
                        TriggerCntr <= TriggerCntr - 33'd1;
                    end
                end

                Trig2Low : begin
                    if (TriggerCntr[32] == 1'b1) begin
                        TriggerState <= Idle;
                    end else begin
                        TriggerCntr <= TriggerCntr - 33'd1;
                    end
                end

                default : begin
                    TriggerState <= Idle;
                end
            endcase
        end
    end

endmodule
