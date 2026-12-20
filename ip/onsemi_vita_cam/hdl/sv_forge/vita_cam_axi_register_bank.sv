////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////
module onsemi_vita_cam_v3_1_S00_AXI #(
    parameter integer C_VIDEO_DATA_WIDTH = 10,
    parameter integer C_VIDEO_DIRECT_OUTPUT = 0,
    parameter integer C_IO_VITA_DATA_WIDTH = 4,
    parameter integer C_INCLUDE_BLC = 0,
    parameter integer C_INCLUDE_MONITOR = 0,
    parameter string C_FAMILY = "zynq",
    parameter integer C_S_AXI_DATA_WIDTH = 32,
    parameter integer C_S_AXI_ADDR_WIDTH = 8
) (
    // Users to add ports here
    input  logic clk200,
    input  logic clk,
    input  logic reset,
    input  logic oe,
    // I/O pins
    output logic io_vita_clk_pll,
    output logic io_vita_reset_n,
    output logic [2:0] io_vita_trigger,
    input  logic [1:0] io_vita_monitor,
    input  logic io_vita_clk_out_p,
    input  logic io_vita_clk_out_n,
    input  logic io_vita_sync_p,
    input  logic io_vita_sync_n,
    input  logic [C_IO_VITA_DATA_WIDTH-1:0] io_vita_data_p,
    input  logic [C_IO_VITA_DATA_WIDTH-1:0] io_vita_data_n,
    // Trigger Port
    input  logic trigger1,
    // Frame Sync Port
    output logic fsync,
    // Video Port
    output logic video_vsync,
    output logic video_hsync,
    output logic video_vblank,
    output logic video_hblank,
    output logic video_active_video,
    output logic [C_VIDEO_DATA_WIDTH-1:0] video_data,
    // Debug Ports
    output logic [229:0] debug_iserdes_o,
    output logic [186:0] debug_decoder_o,
    output logic [87:0] debug_crc_o,
    output logic [9:0] debug_triggen_o,
    output logic [37:0] debug_syncgen_o,
    output logic [31:0] debug_video_o,
    // Users to add ports here ends
    // Do not modify the ports beyond this line

    // Global Clock Signal
    input  logic S_AXI_ACLK,
    // Global Reset Signal. This Signal is Active LOW
    input  logic S_AXI_ARESETN,
    // Write address (issued by master, acceped by Slave)
    input  logic [C_S_AXI_ADDR_WIDTH-1:0] S_AXI_AWADDR,
    // Write channel Protection type. This signal indicates the
    // privilege and security level of the transaction, and whether
    // the transaction is a data access or an instruction access.
    input  logic [2:0] S_AXI_AWPROT,
    // Write address valid. This signal indicates that the master signaling
    // valid write address and control information.
    input  logic S_AXI_AWVALID,
    // Write address ready. This signal indicates that the slave is ready
    // to accept an address and associated control signals.
    output logic S_AXI_AWREADY,
    // Write data (issued by master, acceped by Slave)
    input  logic [C_S_AXI_DATA_WIDTH-1:0] S_AXI_WDATA,
    // Write strobes. This signal indicates which byte lanes hold
    // valid data. There is one write strobe bit for each eight
    // bits of the write data bus.
    input  logic [(C_S_AXI_DATA_WIDTH/8)-1:0] S_AXI_WSTRB,
    // Write valid. This signal indicates that valid write
    // data and strobes are available.
    input  logic S_AXI_WVALID,
    // Write ready. This signal indicates that the slave
    // can accept the write data.
    output logic S_AXI_WREADY,
    // Write response. This signal indicates the status
    // of the write transaction.
    output logic [1:0] S_AXI_BRESP,
    // Write response valid. This signal indicates that the channel
    // is signaling a valid write response.
    output logic S_AXI_BVALID,
    // Response ready. This signal indicates that the master
    // can accept a write response.
    input  logic S_AXI_BREADY,
    // Read address (issued by master, acceped by Slave)
    input  logic [C_S_AXI_ADDR_WIDTH-1:0] S_AXI_ARADDR,
    // Protection type. This signal indicates the privilege
    // and security level of the transaction, and whether the
    // transaction is a data access or an instruction access.
    input  logic [2:0] S_AXI_ARPROT,
    // Read address valid. This signal indicates that the channel
    // is signaling valid read address and control information.
    input  logic S_AXI_ARVALID,
    // Read address ready. This signal indicates that the slave is
    // ready to accept an address and associated control signals.
    output logic S_AXI_ARREADY,
    // Read data (issued by slave)
    output logic [C_S_AXI_DATA_WIDTH-1:0] S_AXI_RDATA,
    // Read response. This signal indicates the status of the
    // read transfer.
    output logic [1:0] S_AXI_RRESP,
    // Read valid. This signal indicates that the channel is
    // signaling the required read data.
    output logic S_AXI_RVALID,
    // Read ready. This signal indicates that the master can
    // accept the read data and response information.
    input  logic S_AXI_RREADY
);

    // AXI4LITE signals
    logic [C_S_AXI_ADDR_WIDTH-1:0] axi_awaddr;
    logic axi_awready;
    logic axi_wready;
    logic [1:0] axi_bresp;
    logic axi_bvalid;
    logic [C_S_AXI_ADDR_WIDTH-1:0] axi_araddr;
    logic axi_arready;
    logic [C_S_AXI_DATA_WIDTH-1:0] axi_rdata;
    logic [1:0] axi_rresp;
    logic axi_rvalid;

    // Example-specific design signals
    // local parameter for addressing 32 bit / 64 bit C_S_AXI_DATA_WIDTH
    // ADDR_LSB is used for addressing 32/64 bit registers/memories
    // ADDR_LSB = 2 for 32 bits (n downto 2)
    // ADDR_LSB = 3 for 64 bits (n downto 3)
    localparam integer ADDR_LSB = (C_S_AXI_DATA_WIDTH/32)+ 1;
    localparam integer OPT_MEM_ADDR_BITS = 5;
    // -----------------------------------------------
    // -- Signals for user logic register space example
    // ------------------------------------------------
    // -- Number of Slave Registers 64
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg3;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg4;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg5;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg6;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg7;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg8;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg9;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg10;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg11;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg12;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg13;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg14;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg15;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg16;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg17;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg18;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg19;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg20;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg21;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg22;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg23;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg24;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg25;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg26;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg27;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg28;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg29;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg30;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg31;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg32;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg33;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg34;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg35;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg36;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg37;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg38;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg39;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg40;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg41;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg42;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg43;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg44;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg45;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg46;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg47;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg48;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg49;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg50;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg51;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg52;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg53;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg54;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg55;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg56;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg57;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg58;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg59;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg60;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg61;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg62;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg63;
    logic slv_reg_rden;
    logic slv_reg_wren;
    logic [C_S_AXI_DATA_WIDTH-1:0] reg_data_out;

    // read back register content
    //
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg3_r1;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg4_r1;
    //
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg14_r1;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg15_r1;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg16_r1;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg17_r1;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg18_r1;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg19_r1;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg20_r1;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg21_r1;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg22_r1;
    //
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg29_r1;
    //
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg48_r1;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg49_r1;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg50_r1;
    logic [C_S_AXI_DATA_WIDTH-1:0] slv_reg51_r1;

    // ----------------------------------------
    // HOST Interface - VITA
    // ----------------------------------------
    logic host_vita_reset;

    // ----------------------------------------
    // HOST Interface - ISERDES
    // ----------------------------------------
    logic host_iserdes_reset;
    logic host_iserdes_auto_align;
    logic host_iserdes_align_start;
    logic host_iserdes_fifo_enable;
    logic [9:0] host_iserdes_manual_tap;
    logic [9:0] host_iserdes_training;
    //
    logic host_iserdes_clk_ready;
    logic [15:0] host_iserdes_clk_status;
    logic host_iserdes_align_busy;
    logic host_iserdes_aligned;

    // ----------------------------------------
    // HOST Interface - Sync Channel Decoder
    // ----------------------------------------
    logic host_decoder_reset;
    logic host_decoder_enable;
    logic [31:0] host_decoder_startoddeven;
    logic [9:0] host_decoder_code_ls;
    logic [9:0] host_decoder_code_le;
    logic [9:0] host_decoder_code_fs;
    logic [9:0] host_decoder_code_fe;
    logic [9:0] host_decoder_code_bl;
    logic [9:0] host_decoder_code_img;
    logic [9:0] host_decoder_code_tr;
    logic [9:0] host_decoder_code_crc;
    logic host_decoder_frame_start;
    logic [31:0] host_decoder_cnt_black_lines;
    logic [31:0] host_decoder_cnt_image_lines;
    logic [31:0] host_decoder_cnt_black_pixels;
    logic [31:0] host_decoder_cnt_image_pixels;
    logic [31:0] host_decoder_cnt_frames;
    logic [31:0] host_decoder_cnt_windows;
    logic [31:0] host_decoder_cnt_clocks;
    logic [31:0] host_decoder_cnt_start_lines;
    logic [31:0] host_decoder_cnt_end_lines;
    logic [31:0] host_decoder_cnt_monitor0high;
    logic [31:0] host_decoder_cnt_monitor0low;
    logic [31:0] host_decoder_cnt_monitor1high;
    logic [31:0] host_decoder_cnt_monitor1low;

    // ----------------------------------------
    // HOST Interface - CRC Checker
    // ----------------------------------------
    logic host_crc_reset;
    logic host_crc_initvalue;
    logic [31:0] host_crc_status;

    // ----------------------------------------
    // HOST Interface - Data Channel Remapper
    // ----------------------------------------
    logic [2:0] host_remapper_write_cfg;
    logic [2:0] host_remapper_mode;

    // ----------------------------------------
    // HOST Interface - Trigger Generator
    // ----------------------------------------
    logic [2:0] host_triggen_enable;
    logic [2:0] host_triggen_sync2readout;
    logic host_triggen_readouttrigger;
    logic [31:0] host_triggen_default_freq;
    logic [31:0] host_triggen_cnt_trigger0high;
    logic [31:0] host_triggen_cnt_trigger0low;
    logic [31:0] host_triggen_cnt_trigger1high;
    logic [31:0] host_triggen_cnt_trigger1low;
    logic [31:0] host_triggen_cnt_trigger2high;
    logic [31:0] host_triggen_cnt_trigger2low;
    logic [31:0] host_triggen_ext_debounce;
    logic host_triggen_ext_polarity;
    logic host_triggen_cnt_update;
    logic [2:0] host_triggen_gen_polarity;

    // ----------------------------------------
    // HOST Interface - FPN/PRNU Correction
    // ----------------------------------------
    logic [(16*16)-1:0] host_fpn_prnu_values;

    // ----------------------------------------
    // HOST Interface - Sync Generator
    // ----------------------------------------
    logic [15:0] host_syncgen_delay;
    logic [15:0] host_syncgen_hactive;
    logic [15:0] host_syncgen_hfporch;
    logic [15:0] host_syncgen_hsync;
    logic [15:0] host_syncgen_hbporch;
    logic [15:0] host_syncgen_vactive;
    logic [15:0] host_syncgen_vfporch;
    logic [15:0] host_syncgen_vsync;
    logic [15:0] host_syncgen_vbporch;

    // ----------------------------------------
    // Clock Divide by 4 logic
    // ----------------------------------------
    localparam logic zero = 1'b0;
    localparam logic one = 1'b1;

    logic vita_clk;
    logic vita_clk4x;

    // ----------------------------------------
    // VITA Camera Receiver Core Logic
    // ----------------------------------------
    localparam logic [31:0] CORE_VERSION = 32'h03030000; // 3.3.0
    localparam logic [31:0] CORE_ID = 32'h4F4E5643; // ASCII for "ONVC"

    // I/O Connections assignments

    assign S_AXI_AWREADY = axi_awready;
    assign S_AXI_WREADY = axi_wready;
    assign S_AXI_BRESP = axi_bresp;
    assign S_AXI_BVALID = axi_bvalid;
    assign S_AXI_ARREADY = axi_arready;
    assign S_AXI_RDATA = axi_rdata;
    assign S_AXI_RRESP = axi_rresp;
    assign S_AXI_RVALID = axi_rvalid;

    // Implement axi_awready generation
    // axi_awready is asserted for one S_AXI_ACLK clock cycle when both
    // S_AXI_AWVALID and S_AXI_WVALID are asserted. axi_awready is
    // de-asserted when reset is low.

    always_ff @(posedge S_AXI_ACLK) begin
        if (!S_AXI_ARESETN) begin
            axi_awready <= 1'b0;
        end else begin
            if ((axi_awready == 1'b0) && (S_AXI_AWVALID == 1'b1) && (S_AXI_WVALID == 1'b1)) begin
                // slave is ready to accept write address when
                // there is a valid write address and write data
                // on the write address and data bus. This design
                // expects no outstanding transactions.
                axi_awready <= 1'b1;
            end else begin
                axi_awready <= 1'b0;
            end
        end
    end

    // Implement axi_awaddr latching
    // This process is used to latch the address when both
    // S_AXI_AWVALID and S_AXI_WVALID are valid.

    always_ff @(posedge S_AXI_ACLK) begin
        if (!S_AXI_ARESETN) begin
            axi_awaddr <= {C_S_AXI_ADDR_WIDTH{1'b0}};
        end else begin
            if ((axi_awready == 1'b0) && (S_AXI_AWVALID == 1'b1) && (S_AXI_WVALID == 1'b1)) begin
                // Write Address latching
                axi_awaddr <= S_AXI_AWADDR;
            end
        end
    end

    // Implement axi_wready generation
    // axi_wready is asserted for one S_AXI_ACLK clock cycle when both
    // S_AXI_AWVALID and S_AXI_WVALID are asserted. axi_wready is
    // de-asserted when reset is low.

    always_ff @(posedge S_AXI_ACLK) begin
        if (!S_AXI_ARESETN) begin
            axi_wready <= 1'b0;
        end else begin
            if ((axi_wready == 1'b0) && (S_AXI_WVALID == 1'b1) && (S_AXI_AWVALID == 1'b1)) begin
                // slave is ready to accept write data when
                // there is a valid write address and write data
                // on the write address and data bus. This design
                // expects no outstanding transactions.
                axi_wready <= 1'b1;
            end else begin
                axi_wready <= 1'b0;
            end
        end
    end

    // Implement memory mapped register select and write logic generation
    // The write data is accepted and written to memory mapped registers when
    // axi_awready, S_AXI_WVALID, axi_wready and S_AXI_WVALID are asserted. Write strobes are used to
    // select byte enables of slave registers while writing.
    // These registers are cleared when reset (active low) is applied.
    // Slave register write enable is asserted when valid address and data are available
    // and the slave is ready to accept the write address and write data.
    assign slv_reg_wren = axi_wready && S_AXI_WVALID && axi_awready && S_AXI_AWVALID;

    always_ff @(posedge S_AXI_ACLK) begin
        if (!S_AXI_ARESETN) begin
            //
            slv_reg3 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg4 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg5 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg6 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg7 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg8 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg9 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg10 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg11 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg12 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg13 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg14 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg15 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg16 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg17 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg18 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg19 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg20 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg21 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg22 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg23 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg24 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg25 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg26 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg27 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg28 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg29 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg30 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg31 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            //
            //
            slv_reg48 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg49 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg50 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg51 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            //
            slv_reg55 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg56 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg57 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg58 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg59 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg60 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg61 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg62 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg63 <= {C_S_AXI_DATA_WIDTH{1'b0}};
        end else begin
            if (slv_reg_wren == 1'b1) begin
                case (axi_awaddr[ADDR_LSB + OPT_MEM_ADDR_BITS : ADDR_LSB])
                    6'b000011: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 3
                                slv_reg3[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b000100: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 4
                                slv_reg4[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b000101: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 5
                                slv_reg5[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b000110: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 6
                                slv_reg6[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b000111: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 7
                                slv_reg7[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b001000: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 8
                                slv_reg8[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b001001: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 9
                                slv_reg9[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b001010: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 10
                                slv_reg10[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b001011: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 11
                                slv_reg11[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b001100: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 12
                                slv_reg12[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b001101: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 13
                                slv_reg13[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b001110: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 14
                                slv_reg14[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b001111: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 15
                                slv_reg15[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b010000: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 16
                                slv_reg16[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b010001: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 17
                                slv_reg17[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b010010: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 18
                                slv_reg18[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b010011: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 19
                                slv_reg19[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b010100: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 20
                                slv_reg20[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b010101: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 21
                                slv_reg21[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b010110: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 22
                                slv_reg22[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b010111: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 23
                                slv_reg23[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b011000: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 24
                                slv_reg24[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b011001: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 25
                                slv_reg25[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b011010: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 26
                                slv_reg26[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b011011: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 27
                                slv_reg27[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b011100: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 28
                                slv_reg28[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b011101: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 29
                                slv_reg29[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b011110: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 30
                                slv_reg30[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b011111: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 31
                                slv_reg31[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    //
                    //
                    6'b110000: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 48
                                slv_reg48[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b110001: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 49
                                slv_reg49[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b110010: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 50
                                slv_reg50[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b110011: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 51
                                slv_reg51[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    //
                    6'b110111: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 55
                                slv_reg55[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b111000: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 56
                                slv_reg56[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b111001: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 57
                                slv_reg57[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b111010: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 58
                                slv_reg58[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b111011: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 59
                                slv_reg59[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b111100: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 60
                                slv_reg60[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b111101: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 61
                                slv_reg61[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b111110: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 62
                                slv_reg62[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    6'b111111: begin
                        for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                            if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                // Respective byte enables are asserted as per write strobes
                                // slave registor 63
                                slv_reg63[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                            end
                        end
                    end
                    default: begin
                        slv_reg3 <= slv_reg3;
                        slv_reg4 <= slv_reg4;
                        slv_reg5 <= slv_reg5;
                        slv_reg6 <= slv_reg6;
                        slv_reg7 <= slv_reg7;
                        slv_reg8 <= slv_reg8;
                        slv_reg9 <= slv_reg9;
                        slv_reg10 <= slv_reg10;
                        slv_reg11 <= slv_reg11;
                        slv_reg12 <= slv_reg12;
                        slv_reg13 <= slv_reg13;
                        slv_reg14 <= slv_reg14;
                        slv_reg15 <= slv_reg15;
                        slv_reg16 <= slv_reg16;
                        slv_reg17 <= slv_reg17;
                        slv_reg18 <= slv_reg18;
                        slv_reg19 <= slv_reg19;
                        slv_reg20 <= slv_reg20;
                        slv_reg21 <= slv_reg21;
                        slv_reg22 <= slv_reg22;
                        slv_reg23 <= slv_reg23;
                        slv_reg24 <= slv_reg24;
                        slv_reg25 <= slv_reg25;
                        slv_reg26 <= slv_reg26;
                        slv_reg27 <= slv_reg27;
                        slv_reg28 <= slv_reg28;
                        slv_reg29 <= slv_reg29;
                        slv_reg30 <= slv_reg30;
                        slv_reg31 <= slv_reg31;
                        //
                        //
                        slv_reg48 <= slv_reg48;
                        slv_reg49 <= slv_reg49;
                        slv_reg50 <= slv_reg50;
                        slv_reg51 <= slv_reg51;
                        //
                        slv_reg55 <= slv_reg55;
                        slv_reg56 <= slv_reg56;
                        slv_reg57 <= slv_reg57;
                        slv_reg58 <= slv_reg58;
                        slv_reg59 <= slv_reg59;
                        slv_reg60 <= slv_reg60;
                        slv_reg61 <= slv_reg61;
                        slv_reg62 <= slv_reg62;
                        slv_reg63 <= slv_reg63;
                    end
                endcase
            end
        end
    end

    generate
        if (C_INCLUDE_BLC == 1) begin : WITH_BLC_1
            always_ff @(posedge S_AXI_ACLK) begin
                if (!S_AXI_ARESETN) begin
                    slv_reg32 <= {C_S_AXI_DATA_WIDTH{1'b0}};
                    slv_reg33 <= {C_S_AXI_DATA_WIDTH{1'b0}};
                    slv_reg34 <= {C_S_AXI_DATA_WIDTH{1'b0}};
                    slv_reg35 <= {C_S_AXI_DATA_WIDTH{1'b0}};
                    slv_reg36 <= {C_S_AXI_DATA_WIDTH{1'b0}};
                    slv_reg37 <= {C_S_AXI_DATA_WIDTH{1'b0}};
                    slv_reg38 <= {C_S_AXI_DATA_WIDTH{1'b0}};
                    slv_reg39 <= {C_S_AXI_DATA_WIDTH{1'b0}};
                end else begin
                    if (slv_reg_wren == 1'b1) begin
                        case (axi_awaddr[ADDR_LSB + OPT_MEM_ADDR_BITS : ADDR_LSB])
                            6'b100000: begin
                                for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                                    if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                        // Respective byte enables are asserted as per write strobes
                                        // slave registor 32
                                        slv_reg32[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                                    end
                                end
                            end
                            6'b100001: begin
                                for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                                    if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                        // Respective byte enables are asserted as per write strobes
                                        // slave registor 33
                                        slv_reg33[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                                    end
                                end
                            end
                            6'b100010: begin
                                for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                                    if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                        // Respective byte enables are asserted as per write strobes
                                        // slave registor 34
                                        slv_reg34[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                                    end
                                end
                            end
                            6'b100011: begin
                                for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                                    if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                        // Respective byte enables are asserted as per write strobes
                                        // slave registor 35
                                        slv_reg35[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                                    end
                                end
                            end
                            6'b100100: begin
                                for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                                    if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                        // Respective byte enables are asserted as per write strobes
                                        // slave registor 36
                                        slv_reg36[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                                    end
                                end
                            end
                            6'b100101: begin
                                for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                                    if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                        // Respective byte enables are asserted as per write strobes
                                        // slave registor 37
                                        slv_reg37[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                                    end
                                end
                            end
                            6'b100110: begin
                                for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                                    if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                        // Respective byte enables are asserted as per write strobes
                                        // slave registor 38
                                        slv_reg38[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                                    end
                                end
                            end
                            6'b100111: begin
                                for (int byte_index = 0; byte_index < (C_S_AXI_DATA_WIDTH/8); byte_index++) begin
                                    if (S_AXI_WSTRB[byte_index] == 1'b1) begin
                                        // Respective byte enables are asserted as per write strobes
                                        // slave registor 39
                                        slv_reg39[byte_index*8+7 -: 8] <= S_AXI_WDATA[byte_index*8+7 -: 8];
                                    end
                                end
                            end
                            default: begin
                                slv_reg32 <= slv_reg32;
                                slv_reg33 <= slv_reg33;
                                slv_reg34 <= slv_reg34;
                                slv_reg35 <= slv_reg35;
                                slv_reg36 <= slv_reg36;
                                slv_reg37 <= slv_reg37;
                                slv_reg38 <= slv_reg38;
                                slv_reg39 <= slv_reg39;
                            end
                        endcase
                    end
                end
            end
        end
        if (C_INCLUDE_BLC == 0) begin : WITHOUT_BLC_1
            assign slv_reg32 = {C_S_AXI_DATA_WIDTH{1'b0}};
            assign slv_reg33 = {C_S_AXI_DATA_WIDTH{1'b0}};
            assign slv_reg34 = {C_S_AXI_DATA_WIDTH{1'b0}};
            assign slv_reg35 = {C_S_AXI_DATA_WIDTH{1'b0}};
            assign slv_reg36 = {C_S_AXI_DATA_WIDTH{1'b0}};
            assign slv_reg37 = {C_S_AXI_DATA_WIDTH{1'b0}};
            assign slv_reg38 = {C_S_AXI_DATA_WIDTH{1'b0}};
            assign slv_reg39 = {C_S_AXI_DATA_WIDTH{1'b0}};
        end
    endgenerate

    // Implement write response logic generation
    // The write response and response valid signals are asserted by the slave
    // when axi_wready, S_AXI_WVALID, axi_wready and S_AXI_WVALID are asserted.
    // This marks the acceptance of address and indicates the status of
    // write transaction.

    always_ff @(posedge S_AXI_ACLK) begin
        if (!S_AXI_ARESETN) begin
            axi_bvalid <= 1'b0;
            axi_bresp <= 2'b00; // need to work more on the responses
        end else begin
            if ((axi_awready == 1'b1) && (S_AXI_AWVALID == 1'b1) && (axi_wready == 1'b1) && (S_AXI_WVALID == 1'b1) && (axi_bvalid == 1'b0)) begin
                axi_bvalid <= 1'b1;
                axi_bresp <= 2'b00;
            end else if ((S_AXI_BREADY == 1'b1) && (axi_bvalid == 1'b1)) begin
                // check if bready is asserted while bvalid is high)
                // (there is a possibility that bready is always asserted high)
                axi_bvalid <= 1'b0;
            end
        end
    end

    // Implement axi_arready generation
    // axi_arready is asserted for one S_AXI_ACLK clock cycle when
    // S_AXI_ARVALID is asserted. axi_awready is
    // de-asserted when reset (active low) is asserted.
    // The read address is also latched when S_AXI_ARVALID is
    // asserted. axi_araddr is reset to zero on reset assertion.

    always_ff @(posedge S_AXI_ACLK) begin
        if (!S_AXI_ARESETN) begin
            axi_arready <= 1'b0;
            axi_araddr <= {C_S_AXI_ADDR_WIDTH{1'b1}};
        end else begin
            if ((axi_arready == 1'b0) && (S_AXI_ARVALID == 1'b1)) begin
                // indicates that the slave has acceped the valid read address
                axi_arready <= 1'b1;
                // Read Address latching
                axi_araddr <= S_AXI_ARADDR;
            end else begin
                axi_arready <= 1'b0;
            end
        end
    end

    // Implement axi_arvalid generation
    // axi_rvalid is asserted for one S_AXI_ACLK clock cycle when both
    // S_AXI_ARVALID and axi_arready are asserted. The slave registers
    // data are available on the axi_rdata bus at this instance. The
    // assertion of axi_rvalid marks the validity of read data on the
    // bus and axi_rresp indicates the status of read transaction. axi_rvalid
    // is deasserted on reset (active low). axi_rresp and axi_rdata are
    // cleared to zero on reset (active low).
    always_ff @(posedge S_AXI_ACLK) begin
        if (!S_AXI_ARESETN) begin
            axi_rvalid <= 1'b0;
            axi_rresp <= 2'b00;
        end else begin
            if ((axi_arready == 1'b1) && (S_AXI_ARVALID == 1'b1) && (axi_rvalid == 1'b0)) begin
                // Valid read data is available at the read data bus
                axi_rvalid <= 1'b1;
                axi_rresp <= 2'b00; // 'OKAY' response
            end else if ((axi_rvalid == 1'b1) && (S_AXI_RREADY == 1'b1)) begin
                // Read data is accepted by the master
                axi_rvalid <= 1'b0;
            end
        end
    end

    // Implement memory mapped register select and read logic generation
    // Slave register read enable is asserted when valid address is available
    // and the slave is ready to accept the read address.
    assign slv_reg_rden = axi_arready && S_AXI_ARVALID && (!axi_rvalid);

    always_comb begin
        if (!S_AXI_ARESETN) begin
            reg_data_out = {C_S_AXI_DATA_WIDTH{1'b1}};
        end else begin
            // Address decoding for reading registers
            case (axi_araddr[ADDR_LSB + OPT_MEM_ADDR_BITS : ADDR_LSB])
                6'b000000: begin
                    reg_data_out = CORE_VERSION;
                end
                6'b000001: begin
                    reg_data_out = CORE_ID;
                end
                //
                6'b000011: begin
                    reg_data_out = slv_reg3_r1; // slv_reg3;
                end
                6'b000100: begin
                    reg_data_out = slv_reg4_r1; // slv_reg4;
                end
                6'b000101: begin
                    reg_data_out = slv_reg5;
                end
                6'b000110: begin
                    reg_data_out = slv_reg6;
                end
                6'b000111: begin
                    reg_data_out = slv_reg7;
                end
                6'b001000: begin
                    reg_data_out = slv_reg8;
                end
                6'b001001: begin
                    reg_data_out = slv_reg9;
                end
                6'b001010: begin
                    reg_data_out = slv_reg10;
                end
                6'b001011: begin
                    reg_data_out = slv_reg11;
                end
                6'b001100: begin
                    reg_data_out = slv_reg12;
                end
                6'b001101: begin
                    reg_data_out = slv_reg13;
                end
                6'b001110: begin
                    reg_data_out = slv_reg14_r1; // slv_reg14;
                end
                6'b001111: begin
                    reg_data_out = slv_reg15_r1; // slv_reg15;
                end
                6'b010000: begin
                    reg_data_out = slv_reg16_r1; // slv_reg16;
                end
                6'b010001: begin
                    reg_data_out = slv_reg17_r1; // slv_reg17;
                end
                6'b010010: begin
                    reg_data_out = slv_reg18_r1; // slv_reg18;
                end
                6'b010011: begin
                    reg_data_out = slv_reg19_r1; // slv_reg19;
                end
                6'b010100: begin
                    reg_data_out = slv_reg20_r1; // slv_reg20;
                end
                6'b010101: begin
                    reg_data_out = slv_reg21_r1; // slv_reg21;
                end
                6'b010110: begin
                    reg_data_out = slv_reg22_r1; // slv_reg22;
                end
                6'b010111: begin
                    reg_data_out = slv_reg23;
                end
                6'b011000: begin
                    reg_data_out = slv_reg24;
                end
                6'b011001: begin
                    reg_data_out = slv_reg25;
                end
                6'b011010: begin
                    reg_data_out = slv_reg26;
                end
                6'b011011: begin
                    reg_data_out = slv_reg27;
                end
                6'b011100: begin
                    reg_data_out = slv_reg28;
                end
                6'b011101: begin
                    reg_data_out = slv_reg29_r1; // slv_reg29;
                end
                6'b011110: begin
                    reg_data_out = slv_reg30;
                end
                6'b011111: begin
                    reg_data_out = slv_reg31;
                end
                6'b100000: begin
                    reg_data_out = slv_reg32;
                end
                6'b100001: begin
                    reg_data_out = slv_reg33;
                end
                6'b100010: begin
                    reg_data_out = slv_reg34;
                end
                6'b100011: begin
                    reg_data_out = slv_reg35;
                end
                6'b100100: begin
                    reg_data_out = slv_reg36;
                end
                6'b100101: begin
                    reg_data_out = slv_reg37;
                end
                6'b100110: begin
                    reg_data_out = slv_reg38;
                end
                6'b100111: begin
                    reg_data_out = slv_reg39;
                end
                6'b101000: begin
                    reg_data_out = {C_S_AXI_DATA_WIDTH{1'b0}}; // slv_reg40;
                end
                6'b101001: begin
                    reg_data_out = {C_S_AXI_DATA_WIDTH{1'b0}}; // slv_reg41;
                end
                6'b101010: begin
                    reg_data_out = {C_S_AXI_DATA_WIDTH{1'b0}}; // slv_reg42;
                end
                6'b101011: begin
                    reg_data_out = {C_S_AXI_DATA_WIDTH{1'b0}}; // slv_reg43;
                end
                6'b101100: begin
                    reg_data_out = {C_S_AXI_DATA_WIDTH{1'b0}}; // slv_reg44;
                end
                6'b101101: begin
                    reg_data_out = {C_S_AXI_DATA_WIDTH{1'b0}}; // slv_reg45;
                end
                6'b101110: begin
                    reg_data_out = {C_S_AXI_DATA_WIDTH{1'b0}}; // slv_reg46;
                end
                6'b101111: begin
                    reg_data_out = {C_S_AXI_DATA_WIDTH{1'b0}}; // slv_reg47;
                end
                6'b110000: begin
                    reg_data_out = slv_reg48_r1; // slv_reg48;
                end
                6'b110001: begin
                    reg_data_out = slv_reg49_r1; // slv_reg49;
                end
                6'b110010: begin
                    reg_data_out = slv_reg50_r1; // slv_reg50;
                end
                6'b110011: begin
                    reg_data_out = slv_reg51_r1; // slv_reg51;
                end
                6'b110100: begin
                    reg_data_out = {C_S_AXI_DATA_WIDTH{1'b0}}; // slv_reg52;
                end
                6'b110101: begin
                    reg_data_out = {C_S_AXI_DATA_WIDTH{1'b0}}; // slv_reg53;
                end
                6'b110110: begin
                    reg_data_out = {C_S_AXI_DATA_WIDTH{1'b0}}; // slv_reg54;
                end
                6'b110111: begin
                    reg_data_out = slv_reg55;
                end
                6'b111000: begin
                    reg_data_out = slv_reg56;
                end
                6'b111001: begin
                    reg_data_out = slv_reg57;
                end
                6'b111010: begin
                    reg_data_out = slv_reg58;
                end
                6'b111011: begin
                    reg_data_out = slv_reg59;
                end
                6'b111100: begin
                    reg_data_out = slv_reg60;
                end
                6'b111101: begin
                    reg_data_out = slv_reg61;
                end
                6'b111110: begin
                    reg_data_out = slv_reg62;
                end
                6'b111111: begin
                    reg_data_out = slv_reg63;
                end
                default: begin
                    reg_data_out = {C_S_AXI_DATA_WIDTH{1'b0}};
                end
            endcase
        end
    end

    // Output register or memory read data
    always_ff @(posedge S_AXI_ACLK) begin
        if (!S_AXI_ARESETN) begin
            axi_rdata <= {C_S_AXI_DATA_WIDTH{1'b0}};
        end else begin
            if (slv_reg_rden == 1'b1) begin
                // When there is a valid read address (S_AXI_ARVALID) with
                // acceptance of read address by the slave (axi_arready),
                // output the read dada
                // Read address mux
                axi_rdata <= reg_data_out; // register read data
            end
        end
    end

    // Add user logic here

    // ----------------------------------------
    // HOST Interface - VITA Control
    // ----------------------------------------

    always_ff @(posedge S_AXI_ACLK) begin
        if (!S_AXI_ARESETN) begin
            host_vita_reset <= 1'b0;
            //
            slv_reg3_r1 <= {C_S_AXI_DATA_WIDTH{1'b0}};
        end else begin
            // 0x0C - VITA_CONTROL
            //           [ 0] VITA_RESET
            host_vita_reset <= slv_reg3[0];
            slv_reg3_r1 <= {8'b00000000,
                            8'b00000000,
                            8'b00000000,
                            7'b0000000, host_vita_reset};
        end
    end

    // ----------------------------------------
    // HOST Interface - ISERDES
    // ----------------------------------------

    // 0x10 - ISERDES_CONTROL
    //           [ 0] ISERDES_RESET
    //           [ 1] ISERDES_AUTO_ALIGN
    //           [ 2] ISERDES_ALIGN_START
    //           [ 3] ISERDES_FIFO_ENABLE
    //           [ 8] ISERDES_CLK_READY
    //           [ 9] ISERDES_ALIGN_BUSY
    //           [10] ISERDES_ALIGNED
    //        [23:16] ISERDES_TXCLK_STATUS
    //        [31:24] ISERDES_RXCLK_STATUS
    assign host_iserdes_reset = slv_reg4[0];
    assign host_iserdes_auto_align = slv_reg4[1];
    assign host_iserdes_align_start = slv_reg4[2];
    assign host_iserdes_fifo_enable = slv_reg4[3];
    assign slv_reg4_r1 = {host_iserdes_clk_status, 5'b00000,
                          host_iserdes_aligned,
                          host_iserdes_align_busy,
                          host_iserdes_clk_ready, 4'b0000,
                          host_iserdes_fifo_enable,
                          host_iserdes_align_start,
                          host_iserdes_auto_align,
                          host_iserdes_reset};

    //
    // 0x14 - ISERDES_TRAINING
    assign host_iserdes_training = slv_reg5[9:0];

    //
    // 0x18 - ISERDES_MANUAL_TAP
    assign host_iserdes_manual_tap = slv_reg6[9:0];

    // ----------------------------------------
    // HOST Interface - Sync Channel Decoder
    // ----------------------------------------

    //
    // 0x20 - DECODER_CONTROL[7:0]
    //           [0] DECODER_RESET
    //           [1] DECODER_ENABLE
    assign host_decoder_reset = slv_reg8[0];
    assign host_decoder_enable = slv_reg8[1];

    //
    // 0x24 - DECODER_STARTODDEVEN
    assign host_decoder_startoddeven = slv_reg9;

    //
    // 0x28 - DECODER_CODES_LS_LE
    assign host_decoder_code_ls = slv_reg10[9:0];
    assign host_decoder_code_le = slv_reg10[25:16];

    //
    // 0x2C - DECODER_CODES_FS_FE
    assign host_decoder_code_fs = slv_reg11[9:0];
    assign host_decoder_code_fe = slv_reg11[25:16];

    //
    // 0x30 - DECODER_CODES_BL_IMG
    assign host_decoder_code_bl = slv_reg12[9:0];
    assign host_decoder_code_img = slv_reg12[25:16];

    //
    // 0x34 - DECODER_CODES_TR_CRC
    assign host_decoder_code_tr = slv_reg13[9:0];
    assign host_decoder_code_crc = slv_reg13[25:16];

    //
    // 0xC0 - DECODER_CNT_MONITOR0_HIGH
    assign slv_reg48_r1 = host_decoder_cnt_monitor0high;

    //
    // 0xC4 - DECODER_CNT_MONITOR0_LOW
    assign slv_reg49_r1 = host_decoder_cnt_monitor0low;

    //
    // 0xC8 - DECODER_CNT_MONITOR1_HIGH
    assign slv_reg50_r1 = host_decoder_cnt_monitor1high;

    //
    // 0xCC - DECODER_CNT_MONITOR1_LOW
    assign slv_reg51_r1 = host_decoder_cnt_monitor1low;

    always_ff @(posedge S_AXI_ACLK) begin
        if (!S_AXI_ARESETN) begin
            slv_reg14_r1 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg15_r1 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg16_r1 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg17_r1 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg18_r1 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg19_r1 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg20_r1 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg21_r1 <= {C_S_AXI_DATA_WIDTH{1'b0}};
            slv_reg22_r1 <= {C_S_AXI_DATA_WIDTH{1'b0}};
        end else begin
            if (host_decoder_frame_start == 1'b1) begin
                //
                // 0x38 - DECODER_CNT_BLACK_LINES
                slv_reg14_r1 <= host_decoder_cnt_black_lines;

                //
                // 0x3C - DECODER_CNT_IMAGE_LINES
                slv_reg15_r1 <= host_decoder_cnt_image_lines;

                //
                // 0x40 - DECODER_CNT_BLACK_PIXELS
                slv_reg16_r1 <= host_decoder_cnt_black_pixels;

                //
                // 0x44 - DECODER_CNT_IMAGE_PIXELS
                slv_reg17_r1 <= host_decoder_cnt_image_pixels;

                //
                // 0x48 - DECODER_CNT_FRAMES
                slv_reg18_r1 <= host_decoder_cnt_frames;

                //
                // 0x4C - DECODER_CNT_WINDOWS
                slv_reg19_r1 <= host_decoder_cnt_windows;

                //
                // 0x50 - DECODER_CNT_CLOCKS
                slv_reg20_r1 <= host_decoder_cnt_clocks;

                //
                // 0x54 - DECODER_CNT_START_LINES
                slv_reg21_r1 <= host_decoder_cnt_start_lines;

                //
                // 0x58 - DECODER_CNT_END_LINES
                slv_reg22_r1 <= host_decoder_cnt_end_lines;
            end
        end
    end

    // Read Logic

    // ----------------------------------------
    // HOST Interface - CRC Checker
    // ----------------------------------------

    //
    // 0x70 - CRC_CONTROL[7:0]
    //           [0] CRC_RESET
    //           [1] CRC_INITVALUE
    assign host_crc_reset = slv_reg28[0];
    assign host_crc_initvalue = slv_reg28[1];

    //
    // 0x74 - CRC_STATUS
    assign slv_reg29_r1 = host_crc_status;

    // ----------------------------------------
    // HOST Interface - Data Channel Remapper
    // ----------------------------------------

    //
    // 0x78 - REMAPPER_CONTROL[7:0]
    //           [2:0] REMAPPER_WRITE_CFG
    //           [6:4] REMAPPER_MODE
    assign host_remapper_write_cfg = slv_reg30[2:0];
    assign host_remapper_mode = slv_reg30[6:4];

    // ----------------------------------------
    // HOST Interface - Trigger Generator
    // ----------------------------------------

    // 0xDC - TRIGGEN_EXT_DEBOUNCE
    assign host_triggen_ext_debounce = slv_reg55;

    //
    // 0xE0 - TRIGGEN_CONTROL
    //        [ 2: 0] TRIGGEN_ENABLE
    //        [ 6: 4] TRIGGEN_SYNC2READOUT
    //        [    8] TRIGGEN_READOUTTRIGGER
    //        [   16] TRIGGEN_EXT_POLARITY
    //        [   24] TRIGGEN_CNT_UPDATE
    //        [30:28] TRIGGEN_GEN_POLARITY
    assign host_triggen_enable = slv_reg56[2:0];
    assign host_triggen_sync2readout = slv_reg56[6:4];
    assign host_triggen_readouttrigger = slv_reg56[8];
    assign host_triggen_ext_polarity = slv_reg56[16];
    assign host_triggen_cnt_update = slv_reg56[24];
    assign host_triggen_gen_polarity = slv_reg56[30:28];

    //
    // 0xE4 - TRIGGEN_DEFAULT_FREQ
    assign host_triggen_default_freq = slv_reg57;

    always_ff @(posedge S_AXI_ACLK) begin
        if (!S_AXI_ARESETN) begin
            host_triggen_cnt_trigger0high <= 32'b0;
            host_triggen_cnt_trigger0low <= 32'b0;
            host_triggen_cnt_trigger1high <= 32'b0;
            host_triggen_cnt_trigger1low <= 32'b0;
            host_triggen_cnt_trigger2high <= 32'b0;
            host_triggen_cnt_trigger2low <= 32'b0;
        end else begin
            if (host_triggen_cnt_update == 1'b1) begin
                //
                // 0xE8 - TRIGGEN_TRIG0_HIGH
                host_triggen_cnt_trigger0high <= slv_reg58;

                //
                // 0xEC - TRIGGEN_TRIG0_LOW
                host_triggen_cnt_trigger0low <= slv_reg59;

                //
                // 0xF0 - TRIGGEN_TRIG1_HIGH
                host_triggen_cnt_trigger1high <= slv_reg60;

                //
                // 0xF4 - TRIGGEN_TRIG1_LOW
                host_triggen_cnt_trigger1low <= slv_reg61;

                //
                // 0xF8 - TRIGGEN_TRIG2_HIGH
                host_triggen_cnt_trigger2high <= slv_reg62;

                //
                // 0xFC - TRIGGEN_TRIG2_LOW
                host_triggen_cnt_trigger2low <= slv_reg63;
            end
        end
    end

    // ----------------------------------------
    // HOST Interface - FPN/PRNU Correction
    // ----------------------------------------

    generate
        if (C_INCLUDE_BLC == 1) begin : WITH_BLC_2
            // 0x80 - FPN_PRNU_VALUES[ 31:  0]
            // 0x84 - FPN_PRNU_VALUES[ 63: 32]
            // 0x88 - FPN_PRNU_VALUES[ 95: 64]
            // 0x8C - FPN_PRNU_VALUES[127: 96]
            // 0x90 - FPN_PRNU_VALUES[159:128]
            // 0x94 - FPN_PRNU_VALUES[191:160]
            // 0x98 - FPN_PRNU_VALUES[223:192]
            // 0x9C - FPN_PRNU_VALUES[255:224]
            assign host_fpn_prnu_values[31:0] = slv_reg32;
            assign host_fpn_prnu_values[63:32] = slv_reg33;
            assign host_fpn_prnu_values[95:64] = slv_reg34;
            assign host_fpn_prnu_values[127:96] = slv_reg35;
            assign host_fpn_prnu_values[159:128] = slv_reg36;
            assign host_fpn_prnu_values[191:160] = slv_reg37;
            assign host_fpn_prnu_values[223:192] = slv_reg38;
            assign host_fpn_prnu_values[255:224] = slv_reg39;
        end
        if (C_INCLUDE_BLC == 0) begin : WITHOUT_BLC_2
            assign host_fpn_prnu_values = {256{1'b0}};
        end
    endgenerate

    // ----------------------------------------
    // HOST Interface - Sync Generator
    // ----------------------------------------

    // 0x5C - SYNCGEN_DELAY
    //           [15: 0] DELAY
    assign host_syncgen_delay = slv_reg23[15:0];

    // 0x60 - SYNCGEN_HTIMING1
    //           [15: 0] HACTIVE
    //           [31:16] HFPORCH
    // 0x64 - SYNCGEN_HTIMING2
    //           [15: 0] HSYNC
    //           [31:16] HBPORCH
    // 0x68 - SYNCGEN_VTIMING1
    //           [15: 0] VACTIVE
    //           [31:16] VFPORCH
    // 0x6C - SYNCGEN_VTIMING2
    //           [15: 0] VSYNC
    //           [31:16] VBPORCH
    assign host_syncgen_hactive = slv_reg24[15:0];
    assign host_syncgen_hfporch = slv_reg24[31:16];
    assign host_syncgen_hsync = slv_reg25[15:0];
    assign host_syncgen_hbporch = slv_reg25[31:16];
    assign host_syncgen_vactive = slv_reg26[15:0];
    assign host_syncgen_vfporch = slv_reg26[31:16];
    assign host_syncgen_vsync = slv_reg27[15:0];
    assign host_syncgen_vbporch = slv_reg27[31:16];

    // ----------------------------------------
    // Clock Divide by 4 logic
    // ----------------------------------------

    assign vita_clk4x = clk;

    BUFR #(
        .BUFR_DIVIDE("4"), // "BYPASS", "1", "2", "3", "4", "5", "6", "7", "8"
        .SIM_DEVICE("7series")
    ) vita_clk_div4_l (
        .I(vita_clk4x), // Clock buffer input
        .O(vita_clk), // Clock buffer output
        .CE(one),
        .CLR(zero)
    );

    // ----------------------------------------
    // VITA Receiver Core Logic
    // ----------------------------------------
    onsemi_vita_cam_core #(
        .C_VIDEO_DATA_WIDTH(C_VIDEO_DATA_WIDTH),
        .C_VIDEO_DIRECT_OUTPUT(C_VIDEO_DIRECT_OUTPUT),
        .C_IO_VITA_DATA_WIDTH(C_IO_VITA_DATA_WIDTH),
        .C_INCLUDE_BLC(C_INCLUDE_BLC),
        .C_INCLUDE_MONITOR(C_INCLUDE_MONITOR),
        .C_FAMILY(C_FAMILY)
    ) onsemi_vita_cam_core_inst (
        .clk200(clk200),
        .clk(vita_clk),
        .clk4x(vita_clk4x),
        .reset(reset),
        .oe(oe),
        // HOST Interface - VITA
        .host_vita_reset(host_vita_reset),
        // HOST Interface - ISERDES
        .host_iserdes_reset(host_iserdes_reset),
        .host_iserdes_auto_align(host_iserdes_auto_align),
        .host_iserdes_align_start(host_iserdes_align_start),
        .host_iserdes_fifo_enable(host_iserdes_fifo_enable),
        .host_iserdes_manual_tap(host_iserdes_manual_tap),
        .host_iserdes_training(host_iserdes_training),
        .host_iserdes_clk_ready(host_iserdes_clk_ready),
        .host_iserdes_clk_status(host_iserdes_clk_status),
        .host_iserdes_align_busy(host_iserdes_align_busy),
        .host_iserdes_aligned(host_iserdes_aligned),
        // HOST Interface - Sync Channel Decoder
        .host_decoder_reset(host_decoder_reset),
        .host_decoder_enable(host_decoder_enable),
        .host_decoder_startoddeven(host_decoder_startoddeven),
        .host_decoder_code_ls(host_decoder_code_ls),
        .host_decoder_code_le(host_decoder_code_le),
        .host_decoder_code_fs(host_decoder_code_fs),
        .host_decoder_code_fe(host_decoder_code_fe),
        .host_decoder_code_bl(host_decoder_code_bl),
        .host_decoder_code_img(host_decoder_code_img),
        .host_decoder_code_tr(host_decoder_code_tr),
        .host_decoder_code_crc(host_decoder_code_crc),
        .host_decoder_frame_start(host_decoder_frame_start),
        .host_decoder_cnt_black_lines(host_decoder_cnt_black_lines),
        .host_decoder_cnt_image_lines(host_decoder_cnt_image_lines),
        .host_decoder_cnt_black_pixels(host_decoder_cnt_black_pixels),
        .host_decoder_cnt_image_pixels(host_decoder_cnt_image_pixels),
        .host_decoder_cnt_frames(host_decoder_cnt_frames),
        .host_decoder_cnt_windows(host_decoder_cnt_windows),
        .host_decoder_cnt_clocks(host_decoder_cnt_clocks),
        .host_decoder_cnt_start_lines(host_decoder_cnt_start_lines),
        .host_decoder_cnt_end_lines(host_decoder_cnt_end_lines),
        .host_decoder_cnt_monitor0high(host_decoder_cnt_monitor0high),
        .host_decoder_cnt_monitor0low(host_decoder_cnt_monitor0low),
        .host_decoder_cnt_monitor1high(host_decoder_cnt_monitor1high),
        .host_decoder_cnt_monitor1low(host_decoder_cnt_monitor1low),
        // HOST Interface - CRC Checker
        .host_crc_reset(host_crc_reset),
        .host_crc_initvalue(host_crc_initvalue),
        .host_crc_status(host_crc_status),
        // HOST Interface - Data Channel Remapper
        .host_remapper_write_cfg(host_remapper_write_cfg),
        .host_remapper_mode(host_remapper_mode),
        // HOST Interface - Trigger Generator
        .host_triggen_enable(host_triggen_enable),
        .host_triggen_sync2readout(host_triggen_sync2readout),
        .host_triggen_readouttrigger(host_triggen_readouttrigger),
        .host_triggen_default_freq(host_triggen_default_freq),
        .host_triggen_cnt_trigger0high(host_triggen_cnt_trigger0high),
        .host_triggen_cnt_trigger0low(host_triggen_cnt_trigger0low),
        .host_triggen_cnt_trigger1high(host_triggen_cnt_trigger1high),
        .host_triggen_cnt_trigger1low(host_triggen_cnt_trigger1low),
        .host_triggen_cnt_trigger2high(host_triggen_cnt_trigger2high),
        .host_triggen_cnt_trigger2low(host_triggen_cnt_trigger2low),
        .host_triggen_ext_debounce(host_triggen_ext_debounce),
        .host_triggen_ext_polarity(host_triggen_ext_polarity),
        .host_triggen_gen_polarity(host_triggen_gen_polarity),
        // HOST Interface - FPN/PRNU Correction
        .host_fpn_prnu_values(host_fpn_prnu_values),
        // HOST Interface - Sync Generator
        .host_syncgen_delay(host_syncgen_delay),
        .host_syncgen_hactive(host_syncgen_hactive),
        .host_syncgen_hfporch(host_syncgen_hfporch),
        .host_syncgen_hsync(host_syncgen_hsync),
        .host_syncgen_hbporch(host_syncgen_hbporch),
        .host_syncgen_vactive(host_syncgen_vactive),
        .host_syncgen_vfporch(host_syncgen_vfporch),
        .host_syncgen_vsync(host_syncgen_vsync),
        .host_syncgen_vbporch(host_syncgen_vbporch),
        // I/O pins
        .io_vita_clk_pll(io_vita_clk_pll),
        .io_vita_reset_n(io_vita_reset_n),
        .io_vita_trigger(io_vita_trigger),
        .io_vita_monitor(io_vita_monitor),
        .io_vita_clk_out_p(io_vita_clk_out_p),
        .io_vita_clk_out_n(io_vita_clk_out_n),
        .io_vita_sync_p(io_vita_sync_p),
        .io_vita_sync_n(io_vita_sync_n),
        .io_vita_data_p(io_vita_data_p),
        .io_vita_data_n(io_vita_data_n),
        // Trigger Port
        .trigger1(trigger1),
        // Frame Sync Port
        .fsync(fsync),
        // Video Port
        .video_vsync_o(video_vsync),
        .video_hsync_o(video_hsync),
        .video_vblank_o(video_vblank),
        .video_hblank_o(video_hblank),
        .video_active_video_o(video_active_video),
        .video_data_o(video_data),
        // Debug Port
        .debug_iserdes_o(debug_iserdes_o),
        .debug_decoder_o(debug_decoder_o),
        .debug_crc_o(debug_crc_o),
        .debug_triggen_o(debug_triggen_o),
        .debug_syncgen_o(debug_syncgen_o),
        .debug_video_o(debug_video_o)
    );

    // User logic ends

endmodule
