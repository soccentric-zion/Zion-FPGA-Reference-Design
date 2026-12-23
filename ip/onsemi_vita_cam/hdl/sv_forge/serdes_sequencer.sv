////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity iserdes_control
// (ip/onsemi_vita_cam/hdl/sv_forge/serdes_sequencer.sv)

module iserdes_control #(
    parameter int NROF_CONN         = 1,        // 16 bits
    parameter int DATAWIDTH         = 1,
    parameter int RETRY_MAX         = 1,        // 16 bits, global
    parameter int STABLE_COUNT      = 1,        // x bits
    parameter int TAP_COUNT_MAX     = 1,
    parameter bit INVERSE_BITORDER  = 1'b0      // boolean
) (
    input  logic CLOCK,
    input  logic RESET,

    input  logic ALIGN_START,
    output logic ALIGN_BUSY,
    output logic ALIGNED,

    input  logic AUTOALIGN,
    input  logic [DATAWIDTH-1:0] TRAINING,
    input  logic [9:0] MANUAL_TAP,

    // status info
    output logic [NROF_CONN-1:0] EDGE_DETECT,
    output logic [NROF_CONN-1:0] TRAINING_DETECT,
    output logic [NROF_CONN-1:0] STABLE_DETECT,
    output logic [NROF_CONN-1:0] FIRST_EDGE_FOUND,
    output logic [NROF_CONN-1:0] SECOND_EDGE_FOUND,
    output logic [16*NROF_CONN-1:0] NROF_RETRIES,
    output logic [10*NROF_CONN-1:0] TAP_SETTING,
    output logic [10*NROF_CONN-1:0] BIT_WIDTH,
    output logic [10*NROF_CONN-1:0] WINDOW_WIDTH,
    output logic [NROF_CONN-1:0] WORD_ALIGN,
    output logic TIMEOUTONACK,

    // to sync
    output logic REQ,
    input  logic ACK,

    output logic [15:0] CTRL_SEL,

    output logic CTRL_RESET,
    output logic CTRL_INC,
    output logic CTRL_CE,

    output logic CTRL_BITSLIP,

    input  logic [DATAWIDTH-1:0] CTRL_DATA,

    output logic [NROF_CONN-1:0] CTRL_SAMPLEINFIRSTBIT,
    output logic [NROF_CONN-1:0] CTRL_SAMPLEINLASTBIT,
    output logic [NROF_CONN-1:0] CTRL_SAMPLEINOTHERBIT,

    output logic CTRL_FIFO_RESET
);

  // --------------------------------------------------------------------------
  // Types
  // --------------------------------------------------------------------------
  typedef enum logic [1:0] {
    HIdle       = 2'd0,
    WaitAckHigh = 2'd1,
    WaitAckLow  = 2'd2
  } handshakestatetp;

  typedef enum logic [2:0] {
    SeqIdle                   = 3'd0,
    TrainSerdes               = 3'd1,
    WaitTrainSerdesBusyOn     = 3'd2,
    WaitTrainSerdesBusyOff    = 3'd3
  } serdesseqstatetp;

  typedef enum logic [3:0] {
    AlignIdle                = 4'd0,
    Reset_Delay              = 4'd1,
    Wait_Reset_Delay         = 4'd2,
    Get_Edge                 = 4'd3,
    Check_Edge               = 4'd4,
    Wait_Sample_Stable       = 4'd5,
    Compare_Training         = 4'd6,
    Valid_Begin_Found        = 4'd7,
    CheckFirstEdgeChanged    = 4'd8,
    CheckFirstEdgeStable     = 4'd9,
    CheckSecondEdgeChanged   = 4'd10,
    WindowFound              = 4'd11,
    Reset_Delay_Man          = 4'd12,
    Start_Word_Align         = 4'd13,
    Do_Word_Align            = 4'd14,
    Alignment_Done           = 4'd15
  } alignstatetp;

  typedef logic [DATAWIDTH-1:0] comparetp_t [0:DATAWIDTH-1];

  // --------------------------------------------------------------------------
  // Signals
  // --------------------------------------------------------------------------
  handshakestatetp  handshakestate;
  serdesseqstatetp  serdesseqstate;
  alignstatetp      alignstate;

  logic [DATAWIDTH-1:0] edge_int;
  logic [DATAWIDTH-1:0] edge_init;
  logic [DATAWIDTH-1:0] data_init;
  logic                 edge_int_or;

  comparetp_t compare;

  logic [10:0] Maxcount;
  logic [9:0]  tapcount;
  logic [9:0]  windowcount;
  logic [9:0]  bitcount;

  logic start_align_i;
  logic done_align_i;
  logic busy_align_i;
  logic [15:0] SerdesCntr;
  logic [15:0] selector;

  logic CTRL_SAMPLEINFIRSTBIT_i;
  logic CTRL_SAMPLEINLASTBIT_i;
  logic CTRL_SAMPLEINOTHERBIT_i;

  logic start_handshake;
  logic end_handshake;

  logic [15:0] retrycntr;
  logic [15:0] retries;

  // RETRY_MAX is an integer generic: constant load = RETRY_MAX - 2 (16 bits)
  localparam logic [15:0] retry_count_load = 16'(RETRY_MAX - 2);

  logic [15:0] GenCntr;

  localparam logic [15:0] StableCntrLoad = 16'(STABLE_COUNT - 2);

  localparam logic [5:0] TimeOutCntrLd = 6'b011111;
  logic [5:0] TimeOutCntr;

  // Rotation helpers matching VHDL std_logic_signed "ROL"/"ROR" on unsigned
  // vectors (logical, modulo DATAWIDTH, left rotate by N).
  function automatic logic [DATAWIDTH-1:0] rotl(
      input logic [DATAWIDTH-1:0] v, input int unsigned n);
    logic [DATAWIDTH-1:0] tmp;
    int unsigned s;
    s   = n % DATAWIDTH;
    tmp = v;
    for (int unsigned k = 0; k < s; k++) begin
      tmp = {tmp[DATAWIDTH-2:0], tmp[DATAWIDTH-1]};
    end
    return tmp;
  endfunction

  function automatic logic [DATAWIDTH-1:0] rotr(
      input logic [DATAWIDTH-1:0] v, input int unsigned n);
    logic [DATAWIDTH-1:0] tmp;
    int unsigned s;
    s   = n % DATAWIDTH;
    tmp = v;
    for (int unsigned k = 0; k < s; k++) begin
      tmp = {tmp[0], tmp[DATAWIDTH-1:1]};
    end
    return tmp;
  endfunction

  // --------------------------------------------------------------------------
  // Edge detection
  // --------------------------------------------------------------------------
  genvar gi;
  generate
    for (gi = 0; gi <= (DATAWIDTH - 2); gi++) begin : gen_edge_detect
      assign edge_int[gi] = CTRL_DATA[gi] ^ CTRL_DATA[gi+1];
    end
  endgenerate
  assign edge_int[DATAWIDTH-1] = CTRL_DATA[0] ^ CTRL_DATA[DATAWIDTH-1];

  // --------------------------------------------------------------------------
  // Edge OR register
  // --------------------------------------------------------------------------
  logic edge_tmp;
  always_comb begin : edgeprocess_comb
    edge_tmp = 1'b0;
    for (int i = 0; i < DATAWIDTH; i++) begin
      edge_tmp = edge_tmp | edge_int[i];
    end
  end

  always_ff @(posedge CLOCK) begin : edgeprocess
    if (start_handshake == 1'b1) begin
      // edge_int_or is not updated when start_handshake is high (as in VHDL)
    end else begin
      edge_int_or <= edge_tmp;
    end
  end

  // --------------------------------------------------------------------------
  // Handshaker
  // --------------------------------------------------------------------------
  always_ff @(posedge CLOCK or posedge RESET) begin : handshaker
    if (RESET == 1'b1) begin
      REQ            <= 1'b0;
      end_handshake  <= 1'b0;
      handshakestate <= HIdle;
      TIMEOUTONACK   <= 1'b0;
      TimeOutCntr    <= TimeOutCntrLd;
    end else begin
      // defaults
      end_handshake <= 1'b0;

      case (handshakestate)
        HIdle: begin
          if (ALIGN_START == 1'b1) begin
            TIMEOUTONACK <= 1'b0;
            TimeOutCntr  <= TimeOutCntrLd;
          end

          if (start_handshake == 1'b1) begin
            REQ            <= 1'b1;
            handshakestate <= WaitAckHigh;
          end
        end

        WaitAckHigh: begin
          if (ACK == 1'b1) begin
            REQ            <= 1'b0;
            handshakestate <= WaitAckLow;
            TimeOutCntr    <= TimeOutCntrLd;
          end else if (TimeOutCntr[5] == 1'b1) begin
            TIMEOUTONACK   <= 1'b1;
            handshakestate <= HIdle;
            TimeOutCntr    <= TimeOutCntrLd;
            end_handshake  <= 1'b1;
          end else begin
            TimeOutCntr <= TimeOutCntr - 6'd1;
          end
        end

        WaitAckLow: begin
          if (ACK == 1'b0) begin
            end_handshake  <= 1'b1;
            handshakestate <= HIdle;
            TimeOutCntr    <= TimeOutCntrLd;
          end else if (TimeOutCntr[5] == 1'b1) begin
            TIMEOUTONACK   <= 1'b1;
            handshakestate <= HIdle;
            TimeOutCntr    <= TimeOutCntrLd;
            end_handshake  <= 1'b1;
          end else begin
            TimeOutCntr <= TimeOutCntr - 6'd1;
          end
        end

        default: begin
          handshakestate <= HIdle;
        end
      endcase
    end
  end

  assign CTRL_SEL = selector;

  // --------------------------------------------------------------------------
  // SERDES align sequencer
  // --------------------------------------------------------------------------
  always_ff @(posedge CLOCK or posedge RESET) begin : alignsequencer
    if (RESET == 1'b1) begin
      selector                <= '0;
      SerdesCntr              <= 16'(signed'(3));

      ALIGN_BUSY              <= 1'b0;
      ALIGNED                 <= 1'b0;

      start_align_i           <= 1'b0;

      CTRL_FIFO_RESET         <= 1'b1;
      CTRL_SAMPLEINFIRSTBIT   <= '0;
      CTRL_SAMPLEINLASTBIT    <= '0;
      CTRL_SAMPLEINOTHERBIT   <= '0;

      serdesseqstate          <= SeqIdle;
    end else begin
      start_align_i <= 1'b0;

      case (serdesseqstate)
        SeqIdle: begin
          // CTRL_FIFO_RESET <= 0
          if (ALIGN_START == 1'b1) begin
            CTRL_FIFO_RESET <= 1'b1;
            ALIGN_BUSY      <= 1'b1;
            start_align_i   <= 1'b1;
            SerdesCntr      <= 16'(signed'(NROF_CONN - 2));
            selector        <= '0;
            serdesseqstate  <= TrainSerdes;
          end
        end

        TrainSerdes: begin
          serdesseqstate <= WaitTrainSerdesBusyOn;
        end

        WaitTrainSerdesBusyOn: begin
          if (busy_align_i == 1'b1) begin
            serdesseqstate <= WaitTrainSerdesBusyOff;
          end
        end

        WaitTrainSerdesBusyOff: begin
          if (busy_align_i == 1'b0) begin
            CTRL_SAMPLEINFIRSTBIT[int'(selector)] <= CTRL_SAMPLEINFIRSTBIT_i;
            CTRL_SAMPLEINLASTBIT[int'(selector)]  <= CTRL_SAMPLEINLASTBIT_i;
            CTRL_SAMPLEINOTHERBIT[int'(selector)] <= CTRL_SAMPLEINOTHERBIT_i;
            if (SerdesCntr[15] == 1'b1) begin
              ALIGNED         <= 1'b1;
              ALIGN_BUSY      <= 1'b0;
              CTRL_FIFO_RESET <= 1'b0;
              serdesseqstate  <= SeqIdle;
            end else begin
              start_align_i   <= 1'b1;
              selector        <= selector + 16'd1;
              SerdesCntr      <= SerdesCntr - 16'd1;
              serdesseqstate  <= TrainSerdes;
            end
          end
        end

        default: begin
          serdesseqstate <= SeqIdle;
        end
      endcase
    end
  end

  // --------------------------------------------------------------------------
  // Aligning FSM
  // --------------------------------------------------------------------------
  always_ff @(posedge CLOCK or posedge RESET) begin : aligning
    int unsigned index;

    if (RESET == 1'b1) begin
      done_align_i            <= 1'b0;
      busy_align_i            <= 1'b0;

      CTRL_RESET              <= 1'b1;
      CTRL_INC                <= 1'b0;
      CTRL_CE                 <= 1'b0;
      CTRL_BITSLIP            <= 1'b0;

      CTRL_SAMPLEINFIRSTBIT_i <= 1'b0;
      CTRL_SAMPLEINLASTBIT_i  <= 1'b0;
      CTRL_SAMPLEINOTHERBIT_i <= 1'b0;

      // note: VHDL does not reset BIT_WIDTH here

      edge_init               <= '0;
      data_init               <= '0;

      EDGE_DETECT             <= '0;
      TRAINING_DETECT         <= '0;
      STABLE_DETECT           <= '0;
      FIRST_EDGE_FOUND        <= '0;
      SECOND_EDGE_FOUND       <= '0;
      WORD_ALIGN              <= '0;
      NROF_RETRIES            <= '0;
      TAP_SETTING             <= '0;
      WINDOW_WIDTH            <= '0;

      start_handshake         <= 1'b0;

      Maxcount                <= '1;
      tapcount                <= '0;
      windowcount             <= '0;
      bitcount                <= '0;
      retries                 <= '0;

      for (int i = 0; i < DATAWIDTH; i++) begin
        compare[i] <= '0;
      end

      retrycntr               <= '1;
      GenCntr                 <= '1;

      index                   = 0;
      alignstate              <= AlignIdle;
    end else begin
      // defaults
      done_align_i    <= 1'b0;
      start_handshake <= 1'b0;

      index = int'(selector);

      // generate compare words
      for (int i = 0; i < DATAWIDTH; i++) begin
        compare[i] <= rotl(TRAINING, i + 6);
      end

      case (alignstate)
        AlignIdle: begin
          busy_align_i <= 1'b0;
          if (start_align_i == 1'b1) begin
            busy_align_i <= 1'b1;
            // reset status words
            EDGE_DETECT[index]         <= 1'b0;
            TRAINING_DETECT[index]     <= 1'b0;
            STABLE_DETECT[index]       <= 1'b0;
            FIRST_EDGE_FOUND[index]    <= 1'b0;
            SECOND_EDGE_FOUND[index]   <= 1'b0;
            WORD_ALIGN[index]          <= 1'b0;
            NROF_RETRIES[(16*index)+15 -: 16]  <= '0;
            TAP_SETTING[(10*index)+9 -: 10]    <= '0;
            WINDOW_WIDTH[(10*index)+9 -: 10]   <= '0;

            tapcount    <= '0;
            windowcount <= '0;
            bitcount    <= '0;
            Maxcount    <= 11'(TAP_COUNT_MAX - 1);
            retries     <= '0;
            retrycntr   <= retry_count_load;

            if (AUTOALIGN == 1'b1) begin // use training algorithm
              CTRL_RESET              <= 1'b1;
              CTRL_INC                <= 1'b0;
              CTRL_CE                 <= 1'b0;
              start_handshake         <= 1'b1;
              CTRL_SAMPLEINFIRSTBIT_i <= 1'b0;
              CTRL_SAMPLEINLASTBIT_i  <= 1'b0;
              CTRL_SAMPLEINOTHERBIT_i <= 1'b0;
              alignstate              <= Reset_Delay;
            end else begin               // manually set tapcount
              start_handshake         <= 1'b1;
              CTRL_RESET              <= 1'b1;
              CTRL_INC                <= 1'b0;
              CTRL_CE                 <= 1'b0;
              GenCntr                 <= {6'b000000, MANUAL_TAP};
              CTRL_SAMPLEINFIRSTBIT_i <= 1'b0;
              CTRL_SAMPLEINLASTBIT_i  <= 1'b0;
              CTRL_SAMPLEINOTHERBIT_i <= 1'b0;
              alignstate              <= Reset_Delay_Man;
            end
          end
        end

        Reset_Delay: begin
          GenCntr <= 16'(STABLE_COUNT - 1);
          if (end_handshake == 1'b1) begin
            alignstate <= Wait_Reset_Delay;
          end
        end

        Wait_Reset_Delay: begin
          start_handshake <= 1'b1;
          // do nothing
          CTRL_RESET      <= 1'b0;
          CTRL_INC        <= 1'b0;
          CTRL_CE         <= 1'b0;
          alignstate      <= Get_Edge;
        end

        Get_Edge: begin
          if (end_handshake == 1'b1) begin
            EDGE_DETECT[index] <= edge_int_or;
            alignstate         <= Check_Edge;
          end
        end

        Check_Edge: begin
          if (retrycntr[15] == 1'b1) begin // no stable edge found within retry limit
            NROF_RETRIES[(16*index)+15 -: 16] <= retries;
            TAP_SETTING[(10*index)+9 -: 10]   <= tapcount;
            alignstate                        <= AlignIdle;
          end else begin
            retrycntr <= retrycntr - 16'd1;
            if (edge_int_or == 1'b1) begin // edge found, check stability
              data_init       <= CTRL_DATA; // memorize data
              edge_init       <= edge_int;  // memorize data edges
              start_handshake <= 1'b1;
              // do nothing
              CTRL_RESET      <= 1'b0;
              CTRL_INC        <= 1'b0;
              CTRL_CE         <= 1'b0;
              alignstate      <= Wait_Sample_Stable;
            end else begin
              start_handshake <= 1'b1; // no edge found but retrylimit not yet reached, increment tap and try again
              if (Maxcount[10] == 1'b1) begin
                retries    <= retries + 16'd1;
                retrycntr  <= retrycntr - 16'd1;
                tapcount   <= '0;
                CTRL_RESET <= 1'b1;
                CTRL_INC   <= 1'b0;
                CTRL_CE    <= 1'b0;
                Maxcount   <= 11'(TAP_COUNT_MAX - 1);
                alignstate <= Reset_Delay;
              end else begin
                retries    <= retries + 16'd1;
                retrycntr  <= retrycntr - 16'd1;
                tapcount   <= tapcount + 10'd1;
                Maxcount   <= Maxcount - 11'd1;
                CTRL_RESET <= 1'b0;
                CTRL_INC   <= 1'b1;
                CTRL_CE    <= 1'b1;
                alignstate <= Get_Edge;
              end
            end
          end
        end

        Wait_Sample_Stable: begin
          if (end_handshake == 1'b1) begin
            if (GenCntr[15] == 1'b1) begin // sampled x times the same edge data
              STABLE_DETECT[index] <= 1'b1;
              GenCntr              <= 16'(DATAWIDTH - 1); // recycle stablecounter for compare purposes
              alignstate           <= Compare_Training;
            end else begin
              if (edge_init != edge_int) begin // data not the same, increment tap and try again
                start_handshake <= 1'b1;
                retries         <= retries + 16'd1;
                retrycntr       <= retrycntr - 16'd1;
                if (Maxcount[10] == 1'b1) begin
                  tapcount   <= '0;
                  CTRL_RESET <= 1'b1;
                  CTRL_INC   <= 1'b0;
                  CTRL_CE    <= 1'b0;
                  Maxcount   <= 11'(TAP_COUNT_MAX - 1);
                  alignstate <= Reset_Delay;
                end else begin
                  tapcount   <= tapcount + 10'd1;
                  Maxcount   <= Maxcount - 11'd1;
                  CTRL_RESET <= 1'b0;
                  CTRL_INC   <= 1'b1;
                  CTRL_CE    <= 1'b1;
                  GenCntr    <= StableCntrLoad;
                  alignstate <= Get_Edge;
                end
              end else begin
                GenCntr         <= GenCntr - 16'd1;
                CTRL_RESET      <= 1'b0;
                CTRL_INC        <= 1'b0;
                CTRL_CE         <= 1'b0;
                start_handshake <= 1'b1;
              end
            end
          end
        end

        // the data detected as 'stable' in the previous state should be the training word.
        // therefore no new data is 'grabbed' from the serdes module
        Compare_Training: begin
          if (GenCntr[15] == 1'b1) begin
            start_handshake <= 1'b1;
            if (Maxcount[10] == 1'b1) begin
              tapcount   <= '0;
              CTRL_RESET <= 1'b1;
              CTRL_INC   <= 1'b0;
              CTRL_CE    <= 1'b0;
              Maxcount   <= 11'(TAP_COUNT_MAX - 1);
              alignstate <= Reset_Delay;
            end else begin
              retries    <= retries + 16'd1;
              retrycntr  <= retrycntr - 16'd1;
              tapcount   <= tapcount + 10'd1;
              Maxcount   <= Maxcount - 11'd1;
              CTRL_RESET <= 1'b0;
              CTRL_INC   <= 1'b1;
              CTRL_CE    <= 1'b1;
              GenCntr    <= StableCntrLoad;
              alignstate <= Get_Edge;
            end
          end else begin
            if (CTRL_DATA == compare[int'(GenCntr)]) begin
              TRAINING_DETECT[index] <= 1'b1;

              if (GenCntr == 16'(DATAWIDTH - 1)) begin
                CTRL_SAMPLEINFIRSTBIT_i <= 1'b0;
                CTRL_SAMPLEINLASTBIT_i  <= 1'b1;
                CTRL_SAMPLEINOTHERBIT_i <= 1'b0;
              end else if (GenCntr == 16'(DATAWIDTH - 2)) begin
                CTRL_SAMPLEINFIRSTBIT_i <= 1'b1;
                CTRL_SAMPLEINLASTBIT_i  <= 1'b0;
                CTRL_SAMPLEINOTHERBIT_i <= 1'b0;
              end else begin
                CTRL_SAMPLEINFIRSTBIT_i <= 1'b0;
                CTRL_SAMPLEINLASTBIT_i  <= 1'b0;
                CTRL_SAMPLEINOTHERBIT_i <= 1'b1;
              end

              alignstate <= Valid_Begin_Found;
            end
            GenCntr <= GenCntr - 16'd1;
          end
        end

        Valid_Begin_Found: begin
          start_handshake <= 1'b1;
          Maxcount        <= Maxcount - 11'd1;
          tapcount        <= tapcount + 10'd1;
          CTRL_RESET      <= 1'b0;
          CTRL_INC        <= 1'b1;
          CTRL_CE         <= 1'b1;
          alignstate      <= CheckFirstEdgeChanged;
        end

        CheckFirstEdgeChanged: begin
          if (end_handshake == 1'b1) begin
            if (
                ((CTRL_DATA == rotr(data_init, 1)) && (INVERSE_BITORDER == 1'b0)) ||
                ((CTRL_DATA == rotl(data_init, 1)) && (INVERSE_BITORDER == 1'b1))
                ) begin // edge found (1 time)
              start_handshake <= 1'b1;
              CTRL_RESET      <= 1'b0;
              CTRL_INC        <= 1'b0;
              CTRL_CE         <= 1'b0;
              GenCntr         <= 16'(STABLE_COUNT - 1);
              alignstate      <= CheckFirstEdgeStable;
            end else begin
              start_handshake <= 1'b1;
              if (Maxcount[10] == 1'b1) begin
                tapcount   <= '0;
                CTRL_RESET <= 1'b1;
                CTRL_INC   <= 1'b0;
                CTRL_CE    <= 1'b0;
                Maxcount   <= 11'(TAP_COUNT_MAX - 1);
                alignstate <= Reset_Delay;
              end else begin
                Maxcount   <= Maxcount - 11'd1;
                tapcount   <= tapcount + 10'd1;
                CTRL_RESET <= 1'b0;
                CTRL_INC   <= 1'b1;
                CTRL_CE    <= 1'b1;
              end
            end
          end
        end

        CheckFirstEdgeStable: begin
          if (end_handshake == 1'b1) begin
            start_handshake <= 1'b1;
            if (GenCntr[15] == 1'b1) begin // edge detected ok
              windowcount             <= windowcount + 10'd1;
              bitcount                <= bitcount + 10'd1;
              tapcount                <= tapcount + 10'd1;
              Maxcount                <= Maxcount - 11'd1;
              CTRL_RESET              <= 1'b0;
              CTRL_INC                <= 1'b1;
              CTRL_CE                 <= 1'b1;
              FIRST_EDGE_FOUND[index] <= 1'b1;
              alignstate              <= CheckSecondEdgeChanged;
            end else begin
              GenCntr <= GenCntr - 16'd1;
              if (
                  ((CTRL_DATA == rotr(data_init, 1)) && (INVERSE_BITORDER == 1'b0)) ||
                  ((CTRL_DATA == rotl(data_init, 1)) && (INVERSE_BITORDER == 1'b1))
                  ) begin
                CTRL_RESET      <= 1'b0;
                CTRL_INC        <= 1'b0;
                CTRL_CE         <= 1'b0;
              end else begin // edge changed during stability test
                GenCntr    <= 16'(STABLE_COUNT - 1);
                tapcount   <= tapcount + 10'd1; // increment tapcount by one and try again
                bitcount   <= bitcount + 10'd1;
                Maxcount   <= Maxcount - 11'd1;
                CTRL_RESET <= 1'b0;
                CTRL_INC   <= 1'b1;
                CTRL_CE    <= 1'b1;
                alignstate <= CheckFirstEdgeChanged;
              end
            end
          end
        end

        CheckSecondEdgeChanged: begin
          if (end_handshake == 1'b1) begin
            if (
                ((CTRL_DATA == rotr(data_init, 2)) && (INVERSE_BITORDER == 1'b0)) ||
                ((CTRL_DATA == rotl(data_init, 2)) && (INVERSE_BITORDER == 1'b1))
                ) begin // 2nd edge found, window found
              SECOND_EDGE_FOUND[index]                  <= 1'b1;
              WINDOW_WIDTH[(10*index)+9 -: 10]          <= windowcount;
              BIT_WIDTH[(10*index)+9 -: 10]             <= bitcount;
              GenCntr                                   <= ({7'b0000000, windowcount[9:1]} - 16'd2); // divide by 2
              start_handshake                           <= 1'b1;
              tapcount                                  <= tapcount - 10'd1;
              CTRL_RESET                                <= 1'b0;
              CTRL_INC                                  <= 1'b0;
              CTRL_CE                                   <= 1'b1;
              alignstate                                <= WindowFound;
            end else begin
              start_handshake <= 1'b1;
              if (Maxcount[10] == 1'b1) begin // overrun tapcount
                CTRL_RESET <= 1'b1;
                CTRL_INC   <= 1'b0;
                CTRL_CE    <= 1'b0;
                alignstate <= Reset_Delay;
              end else begin
                windowcount <= windowcount + 10'd1;
                bitcount    <= bitcount + 10'd1;
                Maxcount    <= Maxcount - 11'd1;
                tapcount    <= tapcount + 10'd1;
                CTRL_RESET  <= 1'b0;
                CTRL_INC    <= 1'b1;
                CTRL_CE     <= 1'b1;
              end
            end
          end
        end

        WindowFound: begin
          if (end_handshake == 1'b1) begin
            if (GenCntr[15] == 1'b1) begin
              // TAP_SETTING((10*index)+9 downto 10*index) <= tapcount
              alignstate <= Start_Word_Align;
            end else begin
              start_handshake <= 1'b1;
              tapcount        <= tapcount - 10'd1;
              GenCntr         <= GenCntr - 16'd1;
              CTRL_RESET      <= 1'b0;
              CTRL_INC        <= 1'b0;
              CTRL_CE         <= 1'b1;
            end
          end
        end

        Reset_Delay_Man: begin
          if (end_handshake == 1'b1) begin
            if (GenCntr[15] == 1'b1) begin
              alignstate <= Start_Word_Align;
              // TAP_SETTING((10*index)+9 downto 10*index) <= tapcount
            end else begin
              GenCntr         <= GenCntr - 16'd1;
              start_handshake <= 1'b1;
              tapcount        <= tapcount + 10'd1;
              CTRL_RESET      <= 1'b0;
              CTRL_INC        <= 1'b1;
              CTRL_CE         <= 1'b1;
            end
          end
        end

        // wordalignment, can fail in manual tap mode, or when bitalign algorithm fails
        Start_Word_Align: begin
          if (CTRL_DATA == TRAINING) begin
            WORD_ALIGN[index] <= 1'b1;
            alignstate        <= Alignment_Done;
          end else begin
            start_handshake <= 1'b1;
            GenCntr         <= 16'(DATAWIDTH - 2);
            CTRL_RESET      <= 1'b0;
            CTRL_INC        <= 1'b0;
            CTRL_CE         <= 1'b0;
            CTRL_BITSLIP    <= 1'b1;
            alignstate      <= Do_Word_Align;
          end
        end

        Do_Word_Align: begin
          if (end_handshake == 1'b1) begin
            if (CTRL_DATA == TRAINING) begin
              WORD_ALIGN[index] <= 1'b1;
              alignstate        <= Alignment_Done;
            end else begin
              if (GenCntr[15] == 1'b1) begin // alignment failed
                TAP_SETTING[(10*index)+9 -: 10]   <= tapcount;
                NROF_RETRIES[(16*index)+15 -: 16] <= retries;
                alignstate                        <= AlignIdle;
              end else begin
                start_handshake <= 1'b1;
                CTRL_BITSLIP    <= 1'b1;
                GenCntr         <= GenCntr - 16'd1;
              end
            end
          end
        end

        Alignment_Done: begin
          done_align_i                      <= 1'b1;
          CTRL_RESET                        <= 1'b0;
          CTRL_INC                          <= 1'b0;
          CTRL_CE                           <= 1'b0;
          CTRL_BITSLIP                      <= 1'b0;
          NROF_RETRIES[(16*index)+15 -: 16] <= retries;
          TAP_SETTING[(10*index)+9 -: 10]   <= tapcount;
          alignstate                        <= AlignIdle;
        end

        default: begin
          alignstate <= AlignIdle;
        end
      endcase
    end
  end

endmodule
