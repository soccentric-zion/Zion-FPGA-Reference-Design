////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////
// Module Name: microphone_mgr (audio_sentinel)
// Description: Faithful SystemVerilog translation of audio_sentinel.sv
////////////////////////////////////////////////////////////////////////////////

module microphone_mgr (
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 clk_in CLK" *)
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_RESET resetn_in, FREQ_HZ 160000000" *)
    input  logic          clk_in,          // 160 MHz
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 resetn_in RST" *)
    input  logic          resetn_in,
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 AUDIO_CLK CLK" *)
    (* X_INTERFACE_PARAMETER = "FREQ_HZ 2500000" *)
    output logic          AUDIO_CLK,
    input  logic          AUDIO_DAT,
    output logic          AUDIO_PDM,

    output logic          audio_captureCE, // temporary for ILA verification only
    output logic [1023:0] audio_data_vector_OUT,
    output logic          PDM_vector_full_STROBE
);

    logic          audio_clock_sig;
    logic          audio_clock_sig_r;
    logic          audio_capture_CE;
    logic          audio_dat_r;

    // serial-to-parallel for efficient capture in ILA BRAM of PDM vector
    logic [1023:0] audio_data_vector;
    // counter to 4096 for efficient capture in ILA BRAM of PDM vector
    logic [9:0]    shift_count;
    logic          shift_count_msb_r;

    // Synchronous process on rising clock edge
    always_ff @(posedge clk_in) begin
        logic [5:0] audio_overclock_count;
        if (resetn_in == 1'b0) begin
            audio_overclock_count = '0;
            audio_clock_sig   <= 1'b0;
            audio_clock_sig_r <= 1'b0;

            shift_count       <= '0;
            shift_count_msb_r <= 1'b0;
        end else begin
            audio_overclock_count = audio_overclock_count + 6'd1;
            // drive clock to mic @ 160 / 64 = 2.5 MHz
            audio_clock_sig   <= audio_overclock_count[5];
            audio_clock_sig_r <= audio_clock_sig;
            if (audio_capture_CE == 1'b1) begin
                // register incoming mic PDM data
                audio_dat_r <= AUDIO_DAT;

                // serial to parallel of PDM data for efficient capture in ILA
                audio_data_vector[1023:1] <= audio_data_vector[1022:0];
                audio_data_vector[0]      <= AUDIO_DAT;
                shift_count <= shift_count + 10'd1;
            end
            shift_count_msb_r <= shift_count[9];
        end
    end

    assign audio_capture_CE = audio_clock_sig & ~audio_clock_sig_r;

    // Assign the outputs:
    assign AUDIO_CLK = audio_clock_sig;
    assign AUDIO_PDM = audio_dat_r;

    // temporary for ILA verification only
    assign audio_captureCE = audio_clock_sig & ~audio_clock_sig_r;

    assign audio_data_vector_OUT = audio_data_vector;
    assign PDM_vector_full_STROBE = ~shift_count[9] & shift_count_msb_r;

endmodule
