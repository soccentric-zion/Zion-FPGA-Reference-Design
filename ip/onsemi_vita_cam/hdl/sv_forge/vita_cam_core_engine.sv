////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful SystemVerilog translation of VHDL entity onsemi_vita_cam_core
// (ip/onsemi_vita_cam/hdl/sv_forge/vita_cam_core_engine.sv)

module onsemi_vita_cam_core #(
    parameter int    C_VIDEO_DATA_WIDTH    = 10,
    parameter int    C_VIDEO_DIRECT_OUTPUT = 0,
    parameter int    C_IO_VITA_DATA_WIDTH  = 4,
    parameter int    C_INCLUDE_BLC         = 0,
    parameter int    C_INCLUDE_MONITOR     = 0,
    parameter string C_FAMILY              = "zynq"
) (
    input  wire                                clk200,
    input  wire                                clk,
    input  wire                                clk4x,
    input  wire                                reset,
    input  wire                                oe,
    // HOST Interface - VITA
    input  wire                                host_vita_reset,
    // HOST Interface - ISERDES
    input  wire                                host_iserdes_reset,
    input  wire                                host_iserdes_auto_align,
    input  wire                                host_iserdes_align_start,
    input  wire                                host_iserdes_fifo_enable,
    input  wire [9:0]                          host_iserdes_manual_tap,
    input  wire [9:0]                          host_iserdes_training,
    output wire                                host_iserdes_clk_ready,
    output wire [15:0]                         host_iserdes_clk_status,
    output wire                                host_iserdes_align_busy,
    output wire                                host_iserdes_aligned,
    // HOST Interface - Sync Channel Decoder
    input  wire                                host_decoder_reset,
    input  wire                                host_decoder_enable,
    input  wire [31:0]                         host_decoder_startoddeven,
    input  wire [9:0]                          host_decoder_code_ls,
    input  wire [9:0]                          host_decoder_code_le,
    input  wire [9:0]                          host_decoder_code_fs,
    input  wire [9:0]                          host_decoder_code_fe,
    input  wire [9:0]                          host_decoder_code_bl,
    input  wire [9:0]                          host_decoder_code_img,
    input  wire [9:0]                          host_decoder_code_tr,
    input  wire [9:0]                          host_decoder_code_crc,
    output wire                                host_decoder_frame_start,
    output wire [31:0]                         host_decoder_cnt_black_lines,
    output wire [31:0]                         host_decoder_cnt_image_lines,
    output wire [31:0]                         host_decoder_cnt_black_pixels,
    output wire [31:0]                         host_decoder_cnt_image_pixels,
    output wire [31:0]                         host_decoder_cnt_frames,
    output wire [31:0]                         host_decoder_cnt_windows,
    output wire [31:0]                         host_decoder_cnt_clocks,
    output wire [31:0]                         host_decoder_cnt_start_lines,
    output wire [31:0]                         host_decoder_cnt_end_lines,
    output wire [31:0]                         host_decoder_cnt_monitor0high,
    output wire [31:0]                         host_decoder_cnt_monitor0low,
    output wire [31:0]                         host_decoder_cnt_monitor1high,
    output wire [31:0]                         host_decoder_cnt_monitor1low,
    // HOST Interface - CRC Checker
    input  wire                                host_crc_reset,
    input  wire                                host_crc_initvalue,
    output wire [31:0]                         host_crc_status,
    // HOST Interface - Data Channel Remapper
    input  wire [2:0]                          host_remapper_write_cfg,
    input  wire [2:0]                          host_remapper_mode,
    // HOST Interface - Trigger Generator
    input  wire [2:0]                          host_triggen_enable,
    input  wire [2:0]                          host_triggen_sync2readout,
    input  wire                                host_triggen_readouttrigger,
    input  wire [31:0]                         host_triggen_default_freq,
    input  wire [31:0]                         host_triggen_cnt_trigger0high,
    input  wire [31:0]                         host_triggen_cnt_trigger0low,
    input  wire [31:0]                         host_triggen_cnt_trigger1high,
    input  wire [31:0]                         host_triggen_cnt_trigger1low,
    input  wire [31:0]                         host_triggen_cnt_trigger2high,
    input  wire [31:0]                         host_triggen_cnt_trigger2low,
    input  wire [31:0]                         host_triggen_ext_debounce,
    input  wire                                host_triggen_ext_polarity,
    input  wire [2:0]                          host_triggen_gen_polarity,
    // HOST Interface - FPN/PRNU Correction
    input  wire [(16*16)-1:0]                  host_fpn_prnu_values,
    // HOST Interface - Sync Generator
    input  wire [15:0]                         host_syncgen_delay,
    input  wire [15:0]                         host_syncgen_hactive,
    input  wire [15:0]                         host_syncgen_hfporch,
    input  wire [15:0]                         host_syncgen_hsync,
    input  wire [15:0]                         host_syncgen_hbporch,
    input  wire [15:0]                         host_syncgen_vactive,
    input  wire [15:0]                         host_syncgen_vfporch,
    input  wire [15:0]                         host_syncgen_vsync,
    input  wire [15:0]                         host_syncgen_vbporch,
    // I/O pins
    output wire                                io_vita_clk_pll,
    output wire                                io_vita_reset_n,
    output wire [2:0]                          io_vita_trigger,
    input  wire [1:0]                          io_vita_monitor,
    input  wire                                io_vita_clk_out_p,
    input  wire                                io_vita_clk_out_n,
    input  wire                                io_vita_sync_p,
    input  wire                                io_vita_sync_n,
    input  wire [(C_IO_VITA_DATA_WIDTH-1):0]   io_vita_data_p,
    input  wire [(C_IO_VITA_DATA_WIDTH-1):0]   io_vita_data_n,
    // Trigger Port
    input  wire                                trigger1,
    // Frame Sync Port
    output logic                               fsync,
    // Video Port
    output logic                               video_vsync_o,
    output logic                               video_hsync_o,
    output logic                               video_vblank_o,
    output logic                               video_hblank_o,
    output logic                               video_active_video_o,
    output logic [(C_VIDEO_DATA_WIDTH-1):0]    video_data_o,
    // Debug Ports
    output logic [229:0]                       debug_iserdes_o,
    output logic [186:0]                       debug_decoder_o,
    output logic [87:0]                        debug_crc_o,
    output logic [9:0]                         debug_triggen_o,
    output logic [37:0]                        debug_syncgen_o,
    output logic [31:0]                        debug_video_o
);

  wire host_iserdes_reset_n;

  //
  // VITA Serial LVDS Receiver
  //

  localparam int     gSIMULATION     = 0;
  localparam int     NROF_CONN       = 5;
  localparam int     NROF_CONTR_CONN = 5;
  localparam int     NROF_CLOCKCOMP  = 1;
  localparam int     NROF_WINDOWS    = 8;
  localparam int     DATAWIDTH       = 10;
  localparam int     CLKSPEED        = 62;
  localparam bit     INVBOOL         = 1'b0;
  localparam int     NROF_DELAYCTRLS = 1;

  wire                                  CLK_RDY;
  wire [(16*NROF_CLOCKCOMP)-1:0]        CLK_STATUS;

  wire [NROF_CONN-1:0]                  EDGE_DETECT;
  wire [NROF_CONN-1:0]                  TRAINING_DETECT;
  wire [NROF_CONN-1:0]                  STABLE_DETECT;
  wire [NROF_CONN-1:0]                  FIRST_EDGE_FOUND;
  wire [NROF_CONN-1:0]                  SECOND_EDGE_FOUND;
  wire [(16*NROF_CONN)-1:0]             NROF_RETRIES;
  wire [(10*NROF_CONN)-1:0]             TAP_SETTING;
  wire [(10*NROF_CONN)-1:0]             WINDOW_WIDTH;
  wire [NROF_CONN-1:0]                  WORD_ALIGN;
  wire [NROF_CONTR_CONN-1:0]            TIMEOUTONACK;

  // control
  wire                                  ALIGN_BUSY;
  wire                                  ALIGNED;

  // parallel data out
  wire                                  FIFO_RDEN;
  wire                                  FIFO_EMPTY;
  wire [(NROF_CONN*DATAWIDTH)-1:0]      FIFO_DATAOUT;

  //
  // Sync Channel Decoder
  //

  wire [DATAWIDTH-1:0]                  SYNC_PAR_SYNCOUT;
  wire [((NROF_CONN-1)*DATAWIDTH)-1:0]  SYNC_PAR_DATAOUT;
  wire                                  SYNC_PAR_DATA_IMGVALID;
  wire                                  SYNC_PAR_DATA_BLACKVALID;
  wire                                  SYNC_PAR_DATA_LINE;
  wire                                  SYNC_PAR_DATA_FRAME;
  wire                                  SYNC_KERNEL_ODD_EVEN;
  wire                                  SYNC_START_KERNEL;

  // synchro signals
  wire                                  framestart;
  wire                                  windowstart;
  wire                                  windowend;
  wire                                  linestart;
  wire                                  lineend;
  wire                                  blacklinestart;
  wire                                  blacklineend;
  wire                                  imagelinestart;
  wire                                  imagelineend;
  wire                                  validcrc;

  //
  // CRC Checker
  //

  localparam logic [10:0] POLYNOMIAL = 11'b11001001111;

  wire [DATAWIDTH-1:0]                  CRC_PAR_SYNC_OUT;
  wire [((NROF_CONN-1)*DATAWIDTH)-1:0]  CRC_PAR_DATA_OUT;
  wire                                  CRC_PAR_DATA_IMGVALID_OUT;
  wire                                  CRC_PAR_DATA_BLACKVALID_OUT;
  wire                                  CRC_PAR_DATA_CRCVALID_OUT;
  wire                                  CRC_PAR_DATA_LINE_OUT;
  wire                                  CRC_PAR_DATA_FRAME_OUT;
  wire                                  CRC_START_KERNEL;
  wire                                  CRC_KERNEL_ODD_EVEN;
  wire [4:0]                            CRC_VIDEO_SYNC;

  wire [NROF_CONN-2:0]                  CRC_STATUS;
  wire [((NROF_CONN-1)*(2*DATAWIDTH+1))-1:0] CRC_DEBUG;

  //
  // Data Channel Re-Mapper
  //

  wire [((NROF_CONN-1)*DATAWIDTH)-1:0]  REMAP_PAR_DATA_OUT;
  wire                                  REMAP_PAR_DATA_VALID_OUT;
  wire                                  REMAP_PAR_DATA_LINE_OUT;
  wire                                  REMAP_PAR_DATA_FRAME_OUT;
  wire                                  REMAP_PAR_DATA_WINDOW_OUT;
  wire [4:0]                            REMAP_VIDEO_SYNC;

  //
  // FPN/PRNU Correction
  //

  wire [((NROF_CONN-1)*4*16)-1:0]       BLC_CORRECT_VALUES;
  wire [((NROF_CONN-1)*DATAWIDTH)-1:0]  BLC_PAR_DATA_OUT;
  wire                                  BLC_PAR_DATA_VALID_OUT;
  wire                                  BLC_PAR_DATA_LINE_OUT;
  wire                                  BLC_PAR_DATA_FRAME_OUT;
  wire                                  BLC_PAR_DATA_WINDOW_OUT;
  wire [4:0]                            BLC_VIDEO_SYNC;

  //
  // Trigger Generator
  //

  wire [2:0]                            triggen_vita_trigger;

  //
  // Delayed Start Frame signal
  //

  logic [15:0]                          framestart_cnt = 16'd0;
  logic                                 framestart_active = 1'b0;
  logic                                 framestart2;
  wire                                  framestart2_regen;

  //
  // Video Sync Generator
  //

  wire                                  syncgen_hsync;
  wire                                  syncgen_vsync;
  wire                                  syncgen_de;
  wire                                  syncgen_hblank;
  wire                                  syncgen_vblank;
  wire [15:0]                           syncgen_vcount;
  wire [15:0]                           syncgen_hcount;
  wire                                  syncgen_pixelrequest;

  //
  // De-Multiplexer
  //

  wire [63:0]                           demux_din;
  wire [15:0]                           demux_dout;
  wire                                  demux_empty;
  wire                                  demux_full;

  //
  // I/O registers & buffers
  //

  wire                                  clk_n;
  wire                                  net0;
  wire                                  net1;
  wire                                  oe_n;
  wire                                  vita_clk_pll_o;
  wire                                  vita_reset_n_o;
  logic [2:0]                           vita_trigger_o;
  wire                                  vita_clk_pll_t;
  wire                                  vita_reset_n_t;
  wire [2:0]                            vita_trigger_t;

  assign host_iserdes_reset_n = ~host_iserdes_reset;

  //
  // VITA Serial LVDS Receiver
  //

  generate
    if (C_FAMILY == "spartan6") begin : vita_iserdes_s6
      iserdes_interface_s6 vita_iserdes (
          .CLOCK               (clk),
          .RESET               (host_iserdes_reset),

          // serdes clock, directly connected to bondpads
          .SCLKP               (io_vita_clk_out_p),
          .SCLKN               (io_vita_clk_out_n),

          // serdes data, directly connected to bondpads
          .SDATAP              ({io_vita_data_p[3:0], io_vita_sync_p}),
          .SDATAN              ({io_vita_data_n[3:0], io_vita_sync_n}),

          // control
          .ALIGN_START         (host_iserdes_align_start),
          .FIFO_EN             (host_iserdes_fifo_enable),
          .TRAINING            (host_iserdes_training),
          .MANUAL_TAP          (host_iserdes_manual_tap),

          // status
          .PLL_LOCKED          (CLK_RDY),
          .ALIGN_BUSY          (ALIGN_BUSY),
          .ALIGNED             (ALIGNED),

          // parallel data out
          .FIFO_RDEN           (FIFO_RDEN),
          .FIFO_EMPTY          (FIFO_EMPTY),
          .FIFO_DATAOUT        (FIFO_DATAOUT)
      );

      assign host_iserdes_clk_ready  = CLK_RDY;
      assign host_iserdes_clk_status = CLK_STATUS;
      assign host_iserdes_align_busy = ALIGN_BUSY;
      assign host_iserdes_aligned    = ALIGNED;
    end

    if (!(C_FAMILY == "spartan6")) begin : vita_iserdes_v5
      iserdes_interface #(
          .SIMULATION          (gSIMULATION),
          .NROF_CONN           (NROF_CONN),
          .NROF_CONTR_CONN     (NROF_CONN),
          .NROF_CLOCKCOMP      (1),
          .DATAWIDTH           (DATAWIDTH),
          .RETRY_MAX           (32767),
          .STABLE_COUNT        (16),
          .TAP_COUNT_MAX       (32),
          .DATA_RATE           ("DDR"),
          .DIFF_TERM           (1'b1),
          .USE_FIFO            (1'b1),
          .USE_BLOCKRAMFIFO    (1'b1),
          .INVERT_OUTPUT       (INVBOOL),
          .INVERSE_BITORDER    (1'b0),
          .CLKSPEED            (CLKSPEED),
          .C_FAMILY            (C_FAMILY),
          .NROF_DELAYCTRLS     (NROF_DELAYCTRLS),
          .IDELAYCLK_MULT      (3),
          .IDELAYCLK_DIV       (1),
          .GENIDELAYCLK        (1'b0),
          .USE_OUTPLL          (1'b0),
          .USE_INPLL           (1'b0),
          .USE_HS_EXT_CLK_IN   (1'b1),
          .USE_LS_EXT_CLK_IN   (1'b0),
          .USE_DIFF_HS_CLK_IN  (1'b1),
          .USE_DIFF_LS_CLK_IN  (1'b0),
          .USE_HS_REGIONAL_CLK (1'b1),
          .USE_LS_REGIONAL_CLK (1'b0),
          .USE_HS_EXT_CLK_OUT  (1'b0),
          .USE_LS_EXT_CLK_OUT  (1'b0),
          .USE_DIFF_HS_CLK_OUT (1'b1),
          .USE_DIFF_LS_CLK_OUT (1'b0),
          .USE_DATAPATH        (1'b1)
      ) vita_iserdes (
          .CLOCK               (clk),
          .RESET               (host_iserdes_reset),

          .CLK200              (clk200),

          .CLK_RDY             (CLK_RDY),
          .CLK_STATUS          (CLK_STATUS),

          // from sensor (only used when USED_EXT_CLK = YES)
          .LS_IN_CLK           (1'b0),
          .LS_IN_CLKb          (1'b0),

          .HS_IN_CLK           (io_vita_clk_out_p),
          .HS_IN_CLKb          (io_vita_clk_out_n),

          //serdes data, directly connected to bondpads
          .SDATAP              ({io_vita_data_p[3:0], io_vita_sync_p}),
          .SDATAN              ({io_vita_data_n[3:0], io_vita_sync_n}),

          // status info
          .EDGE_DETECT         (EDGE_DETECT),
          .TRAINING_DETECT     (TRAINING_DETECT),
          .STABLE_DETECT       (STABLE_DETECT),
          .FIRST_EDGE_FOUND    (FIRST_EDGE_FOUND),
          .SECOND_EDGE_FOUND   (SECOND_EDGE_FOUND),
          .NROF_RETRIES        (NROF_RETRIES),
          .TAP_SETTING         (TAP_SETTING),
          .WINDOW_WIDTH        (WINDOW_WIDTH),
          .WORD_ALIGN          (WORD_ALIGN),

          // control
          .ALIGN_START         (host_iserdes_align_start),
          .ALIGN_BUSY          (ALIGN_BUSY),
          .ALIGNED             (ALIGNED),

          .FIFO_EN             (host_iserdes_fifo_enable),

          .AUTOALIGN           (host_iserdes_auto_align),

          .TRAINING            (host_iserdes_training),
          .MANUAL_TAP          (host_iserdes_manual_tap),

          .EN_LS_CLK_OUT       (1'b0),
          .EN_HS_CLK_OUT       (1'b0),
          .TIMEOUTONACK        (),

          // parallel data out
          .FIFO_RDEN           (FIFO_RDEN),
          .FIFO_EMPTY          (FIFO_EMPTY),
          .FIFO_DATAOUT        (FIFO_DATAOUT)
      );

      assign host_iserdes_clk_ready  = CLK_RDY;
      assign host_iserdes_clk_status = CLK_STATUS;
      assign host_iserdes_align_busy = ALIGN_BUSY;
      assign host_iserdes_aligned    = ALIGNED;
    end
  endgenerate

  //
  // Sync Channel Decoder
  //

  syncchanneldecoder #(
      .NROF_CONN         (NROF_CONN),
      .DATAWIDTH         (DATAWIDTH),
      .NROF_WINDOWS      (8),
      .C_INCLUDE_MONITOR (C_INCLUDE_MONITOR)
  ) vita_syncchanneldecoder (
      // Control signals
      .CLOCK               (clk),
      .RESET               (host_decoder_reset),

      // Internal signaling
      .en_decoder          (host_decoder_enable),

      .PAR_DATA_RDEN       (FIFO_RDEN),
      .PAR_DATA_EMPTY      (FIFO_EMPTY),
      .PAR_DATAIN          (FIFO_DATAOUT),

      .PAR_SYNCOUT         (SYNC_PAR_SYNCOUT),
      .PAR_DATAOUT         (SYNC_PAR_DATAOUT),
      .PAR_DATA_IMGVALID   (SYNC_PAR_DATA_IMGVALID),
      .PAR_DATA_BLACKVALID (SYNC_PAR_DATA_BLACKVALID),
      .PAR_DATA_LINE       (SYNC_PAR_DATA_LINE),
      .PAR_DATA_FRAME      (SYNC_PAR_DATA_FRAME),
      .KERNEL_ODD_EVEN     (SYNC_KERNEL_ODD_EVEN),
      .START_KERNEL        (SYNC_START_KERNEL),

      .StartOddEven        (host_decoder_startoddeven),

      .LS_value            (host_decoder_code_ls),
      .LE_value            (host_decoder_code_le),
      .FS_value            (host_decoder_code_fs),
      .FE_value            (host_decoder_code_fe),
      .BL_value            (host_decoder_code_bl),
      .IMG_value           (host_decoder_code_img),
      .TR_value            (host_decoder_code_tr),
      .CRC_value           (host_decoder_code_crc),

      // synchro signals
      .framestart          (framestart),
      .windowstart         (windowstart),
      .windowend           (windowend),
      .linestart           (linestart),
      .lineend             (lineend),
      .blacklinestart      (blacklinestart),
      .blacklineend        (blacklineend),
      .imagelinestart      (imagelinestart),
      .imagelineend        (imagelineend),
      .validcrc            (validcrc),

      // counters
      .FramesCnt           (host_decoder_cnt_frames),

      // lines/frame counter
      .BlackLinesCnt       (host_decoder_cnt_black_lines),
      .ImgLinesCnt         (host_decoder_cnt_image_lines),

      // pixels/frame counter
      .BlackPixelCnt       (host_decoder_cnt_black_pixels),
      .ImgPixelCnt         (host_decoder_cnt_image_pixels),

      // windows/frame counter
      .WindowsCnt          (host_decoder_cnt_windows),

      // clocks/frame counter -> fps
      .ClocksCnt           (host_decoder_cnt_clocks),

      .StartLineCnt        (host_decoder_cnt_start_lines),
      .EndLineCnt          (host_decoder_cnt_end_lines),

      // monitors
      .MONITOR             (io_vita_monitor),

      .Monitor0HighCnt     (host_decoder_cnt_monitor0high),
      .Monitor0LowCnt      (host_decoder_cnt_monitor0low),
      .Monitor1HighCnt     (host_decoder_cnt_monitor1high),
      .Monitor1LowCnt      (host_decoder_cnt_monitor1low)
  );

  assign host_decoder_frame_start = framestart;

  //
  // CRC Checker
  //

  crc_checker #(
      .NROF_DATACONN       (NROF_CONN - 1),
      .DATAWIDTH           (DATAWIDTH),
      .NROF_WINDOWS        (NROF_WINDOWS),
      .POLYNOMIAL          (POLYNOMIAL)
  ) vita_crc_checker (
      // Control signals
      .CLOCK                   (clk),
      .RESET                   (host_decoder_reset),

      .INITVALUE               (host_crc_initvalue),
      .en_decoder              (host_decoder_enable),

      // Data input
      .PAR_SYNC_IN             (SYNC_PAR_SYNCOUT),
      .PAR_DATA_IN             (SYNC_PAR_DATAOUT),
      .PAR_DATA_IMGVALID_IN    (SYNC_PAR_DATA_IMGVALID),
      .PAR_DATA_BLACKVALID_IN  (SYNC_PAR_DATA_BLACKVALID),
      .PAR_DATA_CRCVALID_IN    (validcrc),
      .PAR_DATA_LINE_IN        (SYNC_PAR_DATA_LINE),
      .PAR_DATA_FRAME_IN       (SYNC_PAR_DATA_FRAME),
      .START_KERNEL_IN         (SYNC_START_KERNEL),
      .KERNEL_ODD_EVEN_IN      (SYNC_KERNEL_ODD_EVEN),
      .VIDEO_SYNC_IN           (5'b00000),

      // Data out
      .PAR_SYNC_OUT            (CRC_PAR_SYNC_OUT),
      .PAR_DATA_OUT            (CRC_PAR_DATA_OUT),
      .PAR_DATA_IMGVALID_OUT   (CRC_PAR_DATA_IMGVALID_OUT),
      .PAR_DATA_BLACKVALID_OUT (CRC_PAR_DATA_BLACKVALID_OUT),
      .PAR_DATA_CRCVALID_OUT   (CRC_PAR_DATA_CRCVALID_OUT),
      .PAR_DATA_LINE_OUT       (CRC_PAR_DATA_LINE_OUT),
      .PAR_DATA_FRAME_OUT      (CRC_PAR_DATA_FRAME_OUT),
      .START_KERNEL_OUT        (CRC_START_KERNEL),
      .KERNEL_ODD_EVEN_OUT     (CRC_KERNEL_ODD_EVEN),
      .VIDEO_SYNC_OUT          (),

      // status
      .CRC_STATUS              (CRC_STATUS)
  );

  assign host_crc_status[31:(NROF_CONN-1)] = '0;
  assign host_crc_status[(NROF_CONN-2):0]  = CRC_STATUS;

  //
  // Data Channel Re-Mapper
  //

  remapper #(
      .NROF_DATACONN       (NROF_CONN - 1),
      .DATAWIDTH           (DATAWIDTH),
      .NROF_WINDOWS        (8)
  ) vita_remapper (
      // Control signals
      .CLOCK               (clk),
      .RESET               (host_decoder_reset),

      .WriteCfg            (host_remapper_write_cfg),
      .RemapMode           (host_remapper_mode),

      // Data input
      //from serial
      .PAR_SYNC            (CRC_PAR_SYNC_OUT),
      .PAR_DATA            (CRC_PAR_DATA_OUT),
      .PAR_DATA_IMGVALID   (CRC_PAR_DATA_IMGVALID_OUT),
      .PAR_DATA_BLACKVALID (CRC_PAR_DATA_BLACKVALID_OUT),
      .PAR_DATA_CRCVALID   (CRC_PAR_DATA_CRCVALID_OUT),
      .PAR_DATA_LINE       (CRC_PAR_DATA_LINE_OUT),
      .PAR_DATA_FRAME      (CRC_PAR_DATA_FRAME_OUT),

      // kernel odd/even control
      .START_KERNEL        (CRC_KERNEL_ODD_EVEN),
      .KERNEL_ODD_EVEN     (CRC_START_KERNEL),
      .VIDEO_SYNC_IN       (CRC_VIDEO_SYNC),
      .VIDEO_SYNC_OUT      (REMAP_VIDEO_SYNC),

      .en_decoder          (host_decoder_enable),

      // Data output
      .PAR_DATA_OUT        (REMAP_PAR_DATA_OUT),
      .PAR_DATA_VALID_OUT  (REMAP_PAR_DATA_VALID_OUT),
      .PAR_DATA_LINE_OUT   (REMAP_PAR_DATA_LINE_OUT),
      .PAR_DATA_FRAME_OUT  (REMAP_PAR_DATA_FRAME_OUT),
      .PAR_DATA_WINDOW_OUT (REMAP_PAR_DATA_WINDOW_OUT)
  );

  //
  // FPN/PRNU Correction
  //

  generate
    if (C_INCLUDE_BLC == 1) begin : WITH_BLC
      correct_column_fpn_prnu_dsp48e #(
          .NROF_DATACONN       (NROF_CONN - 1),
          .DATAWIDTH           (DATAWIDTH),
          .ENABLECORRECT       (1'b1),
          .C_FAMILY            (C_FAMILY)
      ) vita_blc (
          // Control signals
          .CLOCK               (clk),
          .RESET               (host_decoder_reset),
          .CorrectValues       (host_fpn_prnu_values),

          .WR_DATA_in          (REMAP_PAR_DATA_OUT),
          .WR_NEXT_in          (REMAP_PAR_DATA_VALID_OUT),
          .WR_FRAME_in         (REMAP_PAR_DATA_LINE_OUT),
          .WR_LINE_in          (REMAP_PAR_DATA_FRAME_OUT),
          .WR_WINDOW_in        (REMAP_PAR_DATA_WINDOW_OUT),

          .WR_DATA_out         (BLC_PAR_DATA_OUT),
          .WR_NEXT_out         (BLC_PAR_DATA_VALID_OUT),
          .WR_FRAME_out        (BLC_PAR_DATA_LINE_OUT),
          .WR_LINE_out         (BLC_PAR_DATA_FRAME_OUT),
          .WR_WINDOW_out       (BLC_PAR_DATA_WINDOW_OUT),

          .VIDEO_SYNC_IN       (REMAP_VIDEO_SYNC),
          .VIDEO_SYNC_OUT      (BLC_VIDEO_SYNC)
      );
    end

    if (C_INCLUDE_BLC == 0) begin : WITHOUT_BLC
      assign BLC_PAR_DATA_OUT        = REMAP_PAR_DATA_OUT;
      assign BLC_PAR_DATA_VALID_OUT  = REMAP_PAR_DATA_VALID_OUT;
      assign BLC_PAR_DATA_LINE_OUT   = REMAP_PAR_DATA_LINE_OUT;
      assign BLC_PAR_DATA_FRAME_OUT  = REMAP_PAR_DATA_FRAME_OUT;
      assign BLC_PAR_DATA_WINDOW_OUT = REMAP_PAR_DATA_WINDOW_OUT;
      assign BLC_VIDEO_SYNC          = REMAP_VIDEO_SYNC;
    end
  endgenerate

  //
  // Trigger Generator
  //

  triggergenerator vita_triggergenerator (
      // Control signals
      .csi_clockreset_clk       (clk),
      .csi_clockreset_reset_n   (host_iserdes_reset_n),

      .coe_external_trigger_in  (trigger1),
      .readouttrigger           (host_triggen_readouttrigger),

      .ENABLETRIGGER            (host_triggen_enable),
      .SYNCTOREADOUT_OR_EXT     (host_triggen_sync2readout),
      .DEFAULTFREQ              (host_triggen_default_freq),
      .TRIGGERLENGTHLOW0        (host_triggen_cnt_trigger0low),
      .TRIGGERLENGTHHIGH0       (host_triggen_cnt_trigger0high),
      .TRIGGERLENGTHLOW1        (host_triggen_cnt_trigger1low),
      .TRIGGERLENGTHHIGH1       (host_triggen_cnt_trigger1high),
      .TRIGGERLENGTHLOW2        (host_triggen_cnt_trigger2low),
      .TRIGGERLENGTHHIGH2       (host_triggen_cnt_trigger2high),

      .EXTERNAL_TRIGGER_DEB     (host_triggen_ext_debounce),
      .EXTERNAL_TRIGGER_POL     (host_triggen_ext_polarity),
      .coe_vita_TRIGGER         (triggen_vita_trigger)
  );

  always_ff @(posedge clk) begin
    // TRIGGER0
    if (host_triggen_gen_polarity[0] == 1'b0) begin
      vita_trigger_o[0] <= triggen_vita_trigger[0];
    end else begin
      vita_trigger_o[0] <= ~triggen_vita_trigger[0];
    end
    // TRIGGER1
    if (host_triggen_gen_polarity[1] == 1'b0) begin
      vita_trigger_o[1] <= triggen_vita_trigger[1];
    end else begin
      vita_trigger_o[1] <= ~triggen_vita_trigger[1];
    end
    // TRIGGER2
    if (host_triggen_gen_polarity[2] == 1'b0) begin
      vita_trigger_o[2] <= triggen_vita_trigger[2];
    end else begin
      vita_trigger_o[2] <= ~triggen_vita_trigger[2];
    end
  end

  //
  // Delayed Start Frame signal
  //

  always_ff @(posedge clk or posedge reset) begin : framestart2_l
    if (reset == 1'b1) begin
      framestart_active <= 1'b0;
      framestart_cnt    <= 16'd0;
      framestart2       <= 1'b0;
    end else begin
      // default values
      framestart2 <= 1'b0;

      // detect incoming framestart
      if (framestart == 1'b1) begin
        framestart_active <= 1'b1;
        framestart_cnt    <= 16'd0;
      end

      // create delayed framestart2
      if (framestart_active == 1'b1) begin
        framestart_cnt <= framestart_cnt + 16'd1;
        if (framestart_cnt == (host_syncgen_delay - 16'd1)) begin
          framestart_active <= 1'b0;
          framestart2       <= 1'b1;
        end
      end
    end
  end

  // regenerate framestart2 to clk4x clock
  pulse_regen #(
      .C_FAMILY (C_FAMILY)
  ) framestart2_regen_l (
      .rst    (reset),
      .clk1   (clk),
      .pulse1 (framestart2),
      .clk2   (clk4x),
      .pulse2 (framestart2_regen)
  );

  //
  // Video Sync Generator
  //

  VideoSyncGen #(
      .HWidth_g (16),
      .VWidth_g (16)
  ) syncgen_l (
      // Global Reset
      .i_Clk_p                    (clk4x),
      .i_Reset_p                  (reset),

      .i_Restart_p                (framestart2_regen),

      // Video Configuration
      .iv16_VidHActive_p          (host_syncgen_hactive),
      .iv16_VidHFPorch_p          (host_syncgen_hfporch),
      .iv16_VidHSync_p            (host_syncgen_hsync),
      .iv16_VidHBPorch_p          (host_syncgen_hbporch),

      .iv16_VidVActive_p          (host_syncgen_vactive),
      .iv16_VidVFPorch_p          (host_syncgen_vfporch),
      .iv16_VidVSync_p            (host_syncgen_vsync),
      .iv16_VidVBPorch_p          (host_syncgen_vbporch),

      // Video Synchronization Signals
      .o_HSync_p                  (syncgen_hsync),
      .o_VSync_p                  (syncgen_vsync),
      .o_De_p                     (syncgen_de),
      .o_HBlank_p                 (syncgen_hblank),
      .o_VBlank_p                 (syncgen_vblank),

      // Data Request strobe (1 cycle in advance of synchronization signals)
      .ov_HCount_p                (syncgen_hcount),
      .ov_VCount_p                (syncgen_vcount),
      .o_PixelRequest_p           (syncgen_pixelrequest)
  );

  assign CRC_VIDEO_SYNC[4] = 1'b0; // vsync
  assign CRC_VIDEO_SYNC[3] = 1'b0; // hsync
  assign CRC_VIDEO_SYNC[2] = 1'b0; // vblank
  assign CRC_VIDEO_SYNC[1] = 1'b0; // hblank
  assign CRC_VIDEO_SYNC[0] = CRC_PAR_DATA_IMGVALID_OUT; // de

  generate
    if (C_VIDEO_DIRECT_OUTPUT == 0) begin : DEMUX_GEN

      //
      // De-Multiplexer
      //

      afifo_64i_16o #(
          .C_FAMILY (C_FAMILY)
      ) demux_fifo_l (
          .rst     (framestart),

          .wr_clk  (clk),
          .wr_en   (BLC_VIDEO_SYNC[0]),
          .din     (demux_din),

          .rd_clk  (clk4x),
          .rd_en   (syncgen_de),
          .dout    (demux_dout),

          .empty   (demux_empty),
          .full    (demux_full)
      );

      assign demux_din[63:58] = {BLC_VIDEO_SYNC, framestart};
      assign demux_din[57:48] = BLC_PAR_DATA_OUT[9:0];
      assign demux_din[47:42] = {BLC_VIDEO_SYNC, 1'b0};
      assign demux_din[41:32] = BLC_PAR_DATA_OUT[19:10];
      assign demux_din[31:26] = {BLC_VIDEO_SYNC, 1'b0};
      assign demux_din[25:16] = BLC_PAR_DATA_OUT[29:20];
      assign demux_din[15:10] = {BLC_VIDEO_SYNC, 1'b0};
      assign demux_din[9:0]   = BLC_PAR_DATA_OUT[39:30];

      //
      // Video Interface
      //

      if (C_VIDEO_DATA_WIDTH == 8) begin : VIDEO_8BIT_GEN
        always_ff @(posedge clk4x) begin : video_8bit_oregs_l
          video_vsync_o        <= syncgen_vsync;
          video_hsync_o        <= syncgen_hsync;
          video_vblank_o       <= syncgen_vblank;
          video_hblank_o       <= syncgen_hblank;
          video_active_video_o <= syncgen_de;
          fsync                <= framestart2_regen;
          video_data_o         <= demux_dout[9:2];
        end
      end

      if (C_VIDEO_DATA_WIDTH == 10) begin : VIDEO_10BIT_GEN
        always_ff @(posedge clk4x) begin : video_10bit_oregs_l
          video_vsync_o        <= syncgen_vsync;
          video_hsync_o        <= syncgen_hsync;
          video_vblank_o       <= syncgen_vblank;
          video_hblank_o       <= syncgen_hblank;
          video_active_video_o <= syncgen_de;
          fsync                <= framestart2_regen;
          video_data_o         <= demux_dout[9:0];
        end
      end

      if (C_VIDEO_DATA_WIDTH == 16) begin : VIDEO_16BIT_GEN
        always_ff @(posedge clk4x) begin : video_16bit_oregs_l
          video_vsync_o        <= syncgen_vsync;
          video_hsync_o        <= syncgen_hsync;
          video_vblank_o       <= syncgen_vblank;
          video_hblank_o       <= syncgen_hblank;
          video_active_video_o <= syncgen_de;
          fsync                <= framestart2_regen;
          video_data_o         <= {8'h80, demux_dout[9:2]};
        end
      end

      if (C_VIDEO_DATA_WIDTH == 24) begin : VIDEO_24BIT_GEN
        always_ff @(posedge clk4x) begin : video_24bit_oregs_l
          video_vsync_o        <= syncgen_vsync;
          video_hsync_o        <= syncgen_hsync;
          video_vblank_o       <= syncgen_vblank;
          video_hblank_o       <= syncgen_hblank;
          video_active_video_o <= syncgen_de;
          fsync                <= framestart2_regen;
          video_data_o         <= {demux_dout[9:2], demux_dout[9:2], demux_dout[9:2]};
        end
      end
    end

    if (C_VIDEO_DIRECT_OUTPUT == 1) begin : DIRECT_OUTPUT_GEN

      //
      // Video Interface
      //

      if (C_VIDEO_DATA_WIDTH == 40) begin : VIDEO_40BIT_GEN
        always_ff @(posedge clk) begin : video_40bit_oregs_l
          video_vsync_o        <= BLC_VIDEO_SYNC[4];
          video_hsync_o        <= BLC_VIDEO_SYNC[3];
          video_vblank_o       <= BLC_VIDEO_SYNC[2];
          video_hblank_o       <= BLC_VIDEO_SYNC[1];
          video_active_video_o <= BLC_VIDEO_SYNC[0];
          fsync                <= framestart;
          video_data_o         <= {BLC_PAR_DATA_OUT[39:30],
                                   BLC_PAR_DATA_OUT[29:20],
                                   BLC_PAR_DATA_OUT[19:10],
                                   BLC_PAR_DATA_OUT[9:0]};
        end
      end

      if (C_VIDEO_DATA_WIDTH == 64) begin : VIDEO_64BIT_GEN
        always_ff @(posedge clk) begin : video_64bit_oregs_l
          video_vsync_o        <= BLC_VIDEO_SYNC[4];
          video_hsync_o        <= BLC_VIDEO_SYNC[3];
          video_vblank_o       <= BLC_VIDEO_SYNC[2];
          video_hblank_o       <= BLC_VIDEO_SYNC[1];
          video_active_video_o <= BLC_VIDEO_SYNC[0];
          fsync                <= framestart;
          video_data_o         <= {6'b000000, BLC_PAR_DATA_OUT[39:30],
                                   6'b000000, BLC_PAR_DATA_OUT[29:20],
                                   6'b000000, BLC_PAR_DATA_OUT[19:10],
                                   6'b000000, BLC_PAR_DATA_OUT[9:0]};
        end
      end
    end
  endgenerate

  //
  // I/O registers & buffers
  //

  assign clk_n = ~clk;
  assign oe_n  = ~oe;

  assign net0 = 1'b0;
  assign net1 = 1'b1;

  assign vita_reset_n_o = ~host_vita_reset;
  assign vita_reset_n_t = oe_n;
  assign vita_trigger_t = {3{oe_n}};

  generate
    if (C_FAMILY == "spartan6") begin : S6_GEN
      ODDR2 #(
          .DDR_ALIGNMENT ("C0"),
          .INIT          (1'b1),
          .SRTYPE        ("ASYNC")
      ) ODDR_vita_clk_pll_o (
          .Q  (vita_clk_pll_o),
          .C0 (clk),
          .C1 (clk_n),
          .CE (net1),
          .D0 (net0),
          .D1 (net1),
          .R  (net0),
          .S  (net0)
      );

      ODDR2 #(
          .DDR_ALIGNMENT ("C0"),
          .INIT          (1'b1),
          .SRTYPE        ("ASYNC")
      ) ODDR_vita_clk_pll_t (
          .Q  (vita_clk_pll_t),
          .C0 (clk),
          .C1 (clk_n),
          .CE (net1),
          .D0 (oe_n),
          .D1 (oe_n),
          .R  (net0),
          .S  (net0)
      );
    end

    if ((C_FAMILY == "virtex6") || (C_FAMILY == "kintex7") ||
        (C_FAMILY == "zynq")    || (C_FAMILY == "artix7")  ||
        (C_FAMILY == "virtex7")) begin : V6_GEN
      ODDR #(
          .DDR_CLK_EDGE ("SAME_EDGE"),
          .INIT         (1'b1),
          .SRTYPE       ("ASYNC")
      ) ODDR_vita_clk_pll_o (
          .Q  (vita_clk_pll_o),
          .C  (clk),
          .CE (net1),
          .D1 (net0),
          .D2 (net1),
          .R  (net0),
          .S  (net0)
      );

      ODDR #(
          .DDR_CLK_EDGE ("SAME_EDGE"),
          .INIT         (1'b1),
          .SRTYPE       ("ASYNC")
      ) ODDR_vita_clk_pll_t (
          .Q  (vita_clk_pll_t),
          .C  (clk),
          .CE (net1),
          .D1 (oe_n),
          .D2 (oe_n),
          .R  (net0),
          .S  (net0)
      );
    end
  endgenerate

  //
  // Tri-stateable outputs
  //    Can be used to disable outputs to FMC connector
  //    until FMC module is correctly identified.
  //

  OBUFT OBUFT_vita_reset_n (
      .O (io_vita_reset_n),
      .I (vita_reset_n_o),
      .T (vita_reset_n_t)
  );

  generate
    for (genvar I = 0; I <= 2; I++) begin : IO1
      OBUFT OBUFT_vita_trigger (
          .O (io_vita_trigger[I]),
          .I (vita_trigger_o[I]),
          .T (vita_trigger_t[I])
      );
    end
  endgenerate

  OBUFT OBUFT_vita_clk_pll (
      .O (io_vita_clk_pll),
      .I (vita_clk_pll_o),
      .T (vita_clk_pll_t)
  );

  //
  // Debug Ports
  //    Can be used to connect to ChipScope for debugging.
  //    Having a port makes these signals accessible for debug via EDK.
  //

  always_ff @(posedge clk) begin : debug_iserdes_l
    debug_iserdes_o[49:0]     <= FIFO_DATAOUT;
    debug_iserdes_o[50]       <= FIFO_EMPTY;
    debug_iserdes_o[51]       <= host_iserdes_fifo_enable;
    debug_iserdes_o[52]       <= host_iserdes_auto_align;
    debug_iserdes_o[53]       <= host_iserdes_align_start;
    debug_iserdes_o[54]       <= host_iserdes_reset;
    debug_iserdes_o[59:55]    <= EDGE_DETECT;
    debug_iserdes_o[64:60]    <= TRAINING_DETECT;
    debug_iserdes_o[69:65]    <= STABLE_DETECT;
    debug_iserdes_o[74:70]    <= FIRST_EDGE_FOUND;
    debug_iserdes_o[79:75]    <= SECOND_EDGE_FOUND;
    debug_iserdes_o[89:80]    <= host_iserdes_training;
    debug_iserdes_o[99:90]    <= host_iserdes_manual_tap;
    debug_iserdes_o[115:100]  <= CLK_STATUS;
    debug_iserdes_o[116]      <= CLK_RDY;
    debug_iserdes_o[117]      <= ALIGN_BUSY;
    debug_iserdes_o[118]      <= ALIGNED;
    debug_iserdes_o[119]      <= 1'b0;
    debug_iserdes_o[124:120]  <= WORD_ALIGN;
    debug_iserdes_o[129:125]  <= TIMEOUTONACK;
    debug_iserdes_o[179:130]  <= TAP_SETTING;
    debug_iserdes_o[229:180]  <= WINDOW_WIDTH;
  end

  always_ff @(posedge clk) begin : debug_decoder_l
    debug_decoder_o[49:0]     <= FIFO_DATAOUT;
    debug_decoder_o[50]       <= FIFO_EMPTY;
    debug_decoder_o[51]       <= FIFO_RDEN;
    debug_decoder_o[52]       <= host_iserdes_fifo_enable;
    debug_decoder_o[53]       <= host_decoder_enable;
    debug_decoder_o[54]       <= framestart;
    debug_decoder_o[55]       <= windowstart;
    debug_decoder_o[56]       <= windowend;
    debug_decoder_o[57]       <= linestart;
    debug_decoder_o[58]       <= lineend;
    debug_decoder_o[59]       <= blacklinestart;
    debug_decoder_o[60]       <= blacklineend;
    debug_decoder_o[61]       <= imagelinestart;
    debug_decoder_o[62]       <= imagelineend;
    debug_decoder_o[63]       <= validcrc;
    debug_decoder_o[67:64]    <= CRC_STATUS[3:0];

    debug_decoder_o[77:68]    <= SYNC_PAR_SYNCOUT;
    debug_decoder_o[117:78]   <= SYNC_PAR_DATAOUT;
    debug_decoder_o[118]      <= SYNC_PAR_DATA_IMGVALID;
    debug_decoder_o[119]      <= SYNC_PAR_DATA_BLACKVALID;
    debug_decoder_o[120]      <= validcrc;
    debug_decoder_o[121]      <= SYNC_PAR_DATA_LINE;
    debug_decoder_o[122]      <= SYNC_PAR_DATA_FRAME;
    debug_decoder_o[123]      <= SYNC_START_KERNEL;
    debug_decoder_o[124]      <= SYNC_KERNEL_ODD_EVEN;

    debug_decoder_o[125]      <= CRC_PAR_DATA_FRAME_OUT;
    debug_decoder_o[126]      <= CRC_PAR_DATA_LINE_OUT;
    debug_decoder_o[127]      <= CRC_PAR_DATA_CRCVALID_OUT;
    debug_decoder_o[128]      <= CRC_PAR_DATA_BLACKVALID_OUT;
    debug_decoder_o[129]      <= CRC_PAR_DATA_IMGVALID_OUT;
    debug_decoder_o[130]      <= syncgen_de;
    debug_decoder_o[131]      <= syncgen_hblank;
    debug_decoder_o[132]      <= syncgen_vblank;
    debug_decoder_o[133]      <= syncgen_hsync;
    debug_decoder_o[134]      <= syncgen_vsync;
    debug_decoder_o[174:135]  <= REMAP_PAR_DATA_OUT;
    debug_decoder_o[175]      <= REMAP_PAR_DATA_VALID_OUT;
    debug_decoder_o[176]      <= REMAP_PAR_DATA_LINE_OUT;
    debug_decoder_o[177]      <= REMAP_PAR_DATA_FRAME_OUT;
    debug_decoder_o[178]      <= REMAP_PAR_DATA_WINDOW_OUT;
    debug_decoder_o[179]      <= host_remapper_write_cfg[0];
    debug_decoder_o[180]      <= host_remapper_write_cfg[1];
    debug_decoder_o[181]      <= host_remapper_write_cfg[2];

    debug_decoder_o[182]      <= REMAP_VIDEO_SYNC[3]; // hsync
    debug_decoder_o[183]      <= REMAP_VIDEO_SYNC[4]; // vsync
    debug_decoder_o[184]      <= REMAP_VIDEO_SYNC[0]; // de
    debug_decoder_o[185]      <= REMAP_VIDEO_SYNC[1]; // hblank
    debug_decoder_o[186]      <= REMAP_VIDEO_SYNC[2]; // vblank
  end

  always_ff @(posedge clk) begin : debug_crc_l
    debug_crc_o[3:0]   <= CRC_STATUS;
    debug_crc_o[87:4]  <= 84'd0;
  end

  always_ff @(posedge clk) begin : debug_syncgen_l
    debug_syncgen_o[37]       <= syncgen_vsync;
    debug_syncgen_o[36]       <= syncgen_hsync;
    debug_syncgen_o[35]       <= syncgen_vblank;
    debug_syncgen_o[34]       <= syncgen_hblank;
    debug_syncgen_o[33]       <= syncgen_de;
    debug_syncgen_o[32]       <= syncgen_pixelrequest;
    debug_syncgen_o[31:16]    <= syncgen_vcount;
    debug_syncgen_o[15:0]     <= syncgen_hcount;
  end

  always_ff @(posedge clk4x) begin : debug_video_l
    debug_video_o[10:0]  <= demux_dout[10:0];
    debug_video_o[11]    <= syncgen_de;
    debug_video_o[12]    <= syncgen_hblank;
    debug_video_o[13]    <= syncgen_vblank;
    debug_video_o[14]    <= syncgen_hsync;
    debug_video_o[15]    <= syncgen_vsync;
    debug_video_o[16]    <= demux_empty;
    debug_video_o[17]    <= demux_full;
    debug_video_o[18]    <= syncgen_de;
    debug_video_o[19]    <= framestart2_regen;
    debug_video_o[20]    <= framestart2;
    debug_video_o[21]    <= framestart;
    debug_video_o[22]    <= BLC_VIDEO_SYNC[0];
    debug_video_o[23]    <= CRC_PAR_DATA_IMGVALID_OUT;
    debug_video_o[24]    <= CRC_PAR_DATA_BLACKVALID_OUT;
    debug_video_o[25]    <= CRC_PAR_DATA_CRCVALID_OUT;
    debug_video_o[26]    <= CRC_PAR_DATA_LINE_OUT;
    debug_video_o[27]    <= CRC_PAR_DATA_FRAME_OUT;
    debug_video_o[28]    <= CRC_START_KERNEL;
    debug_video_o[29]    <= CRC_KERNEL_ODD_EVEN;
    debug_video_o[30]    <= clk;
    debug_video_o[31]    <= 1'b0;
  end

  always_ff @(posedge clk) begin : debug_triggen_l
    debug_triggen_o[2:0]   <= host_triggen_enable;
    debug_triggen_o[3]     <= host_triggen_sync2readout[0];
    debug_triggen_o[4]     <= host_triggen_readouttrigger;
    debug_triggen_o[5]     <= trigger1;
    debug_triggen_o[6]     <= 1'b0;
    debug_triggen_o[9:7]   <= vita_trigger_o;
  end

endmodule
