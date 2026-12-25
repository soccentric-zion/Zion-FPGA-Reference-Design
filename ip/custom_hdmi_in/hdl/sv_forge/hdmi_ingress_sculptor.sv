////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

// Faithful translation of ip/custom_hdmi_in/hdl/sv_forge/hdmi_ingress_sculptor.sv
// (entity custom_hdmi_in, architecture rtl)
module custom_hdmi_in #(
   parameter bit          C_USE_BUFR         = 1'b0,     // boolean := FALSE
   parameter bit          C_IOBFF_ON_NEGEDGE = 1'b0,     // boolean := FALSE
   parameter integer      C_DATA_WIDTH       = 16,       // integer := 16
   parameter string       C_FAMILY           = "virtex6" // string  := "virtex6"
) (
   // clk               : in  std_logic;  (commented out in VHDL)
   output wire        hdmii_clk,
   // IO Pins
   input  wire        io_hdmii_clk,
   input  wire        io_hdmii_spdif,
   input  wire [15:0] io_hdmii_video,
   // Audio Port
   output wire        audio_spdif,
   // Video Ports
   // video_vsync      : out std_logic;  (commented out in VHDL)
   // video_hsync      : out std_logic;  (commented out in VHDL)
   output logic       video_vblank,
   output logic       video_hblank,
   output logic       video_de,
   output logic [C_DATA_WIDTH-1:0] video_data,
   // Debug Port
   output logic [23:0] debug_o
);

   //
   // regional clocking
   //

   wire bufio_hdmii_clk;

   wire clk;

   //
   // IOB registers
   //

   (* IOB = "FORCE" *) logic        iob_spdif_r;
   (* IOB = "FORCE" *) logic [15:0] iob_video_r;

   logic        spdif_r;
   logic [15:0] video_r;

   //
   // Input Delay
   //

   logic [15:0] video_d1;
   logic [15:0] video_d2;
   logic [15:0] video_d3;
   logic [15:0] video_d4;

   //
   // CCIR656 Decode Logic
   //

   logic sc;
   logic sav_va;
   logic eav_va;
   logic sav_vb;
   logic eav_vb;
   logic sav_va_d1;
   logic sav_va_d2;
   logic sav_va_d3;
   logic sav_va_d4;
   logic sav_vb_d1;
   logic sav_vb_d2;
   logic sav_vb_d3;
   logic sav_vb_d4;

   logic sync_code;

   logic vblank;
   logic hblank;
   logic de;

   ///////////////////////////////////////////////////////////////////////////
   // Clocking
   ///////////////////////////////////////////////////////////////////////////
   generate
      if (C_USE_BUFR == 1'b1) begin : regional_clocking_bufr
         //
         // regional clocking primitives
         //

         BUFIO BUFIO_HDMI_CLK (
            .I (io_hdmii_clk),
            .O (bufio_hdmii_clk)
         );

         BUFR BUFR_HDMI_CLK (
            .CE (1'b1),
            .CLR (1'b0),
            .I  (io_hdmii_clk),
            .O  (clk)
         );

         assign hdmii_clk = clk;

      end else begin : global_clocking

         assign bufio_hdmii_clk = io_hdmii_clk;
         assign clk             = io_hdmii_clk;

         assign hdmii_clk = clk;

      end
   endgenerate

   ///////////////////////////////////////////////////////////////////////////
   // IOB registers
   ///////////////////////////////////////////////////////////////////////////

   generate
      if (C_IOBFF_ON_NEGEDGE == 1'b0) begin : pos_edge_iob_ffs
         always_ff @(posedge bufio_hdmii_clk) begin : iob_iregs_l
            iob_spdif_r <= io_hdmii_spdif;
            iob_video_r <= io_hdmii_video;
         end
      end else begin : neg_edge_iob_ffs
         always_ff @(negedge bufio_hdmii_clk) begin : iob_iregs_l
            iob_spdif_r <= io_hdmii_spdif;
            iob_video_r <= io_hdmii_video;
         end
      end
   endgenerate

   always_ff @(posedge clk) begin : regs_l
      spdif_r <= iob_spdif_r;
      video_r <= iob_video_r;
   end

   //
   // Input Delay
   //

   always_ff @(posedge clk) begin : input_delay_l
      // Delay DATA by 4 cycles to have a 4 cycle view of data
      video_d1 <= video_r;
      video_d2 <= video_d1;
      video_d3 <= video_d2;
      video_d4 <= video_d3;
   end

   //
   // CCIR656 Decode Logic
   //

   always_comb begin : ccir656_decode_l
      // Sync Code
      sc = 1'b0;
      if ((video_d3 == 16'hFFFF) && (video_d2 == 16'h0000) && (video_d1 == 16'h0000)) begin
         sc = 1'b1;
      end

      // Start of Active Video (active line)
      sav_va = 1'b0;
      if ((video_d3 == 16'hFFFF) && (video_d2 == 16'h0000) && (video_d1 == 16'h0000) && (video_r == 16'h8080)) begin
         sav_va = 1'b1;
      end

      // End of Active Video (active line)
      eav_va = 1'b0;
      if ((video_d3 == 16'hFFFF) && (video_d2 == 16'h0000) && (video_d1 == 16'h0000) && (video_r == 16'h9D9D)) begin
         eav_va = 1'b1;
      end

      // Start of Inactive Video (blank line)
      sav_vb = 1'b0;
      if ((video_d3 == 16'hFFFF) && (video_d2 == 16'h0000) && (video_d1 == 16'h0000) && (video_r == 16'hABAB)) begin
         sav_vb = 1'b1;
      end

      // End of Inactive Video (blank line)
      eav_vb = 1'b0;
      if ((video_d3 == 16'hFFFF) && (video_d2 == 16'h0000) && (video_d1 == 16'h0000) && (video_r == 16'hB6B6)) begin
         eav_vb = 1'b1;
      end

   end

   always_ff @(posedge clk) begin : ccir656_syncgen_l

      // Delay SAV by 4 cycles
      sav_va_d1 <= sav_va;
      sav_va_d2 <= sav_va_d1;
      sav_va_d3 <= sav_va_d2;
      sav_va_d4 <= sav_va_d3;
      //
      sav_vb_d1 <= sav_vb;
      sav_vb_d2 <= sav_vb_d1;
      sav_vb_d3 <= sav_vb_d2;
      sav_vb_d4 <= sav_vb_d3;

      // Create generic Sync Code event indicator (for use with ChipScope)
      sync_code <= sc;

      // Create DE strobe based on SAV/EAV events
      if (sav_va_d4 == 1'b1) begin
         de <= 1'b1;
      end
      if ((eav_va == 1'b1) || (eav_vb == 1'b1)) begin
         de <= 1'b0;
      end

      // Create VBLANK strobes based on SAV events
      //if ( sav_vb = '1' ) then
      if ((sav_vb == 1'b1) || (eav_vb == 1'b1)) begin
         vblank <= 1'b1;
      end
      if (sav_va == 1'b1) begin
         vblank <= 1'b0;
      end

      // Create HBLANK strobes based on SAV/EAV events
      if ((sav_va_d4 == 1'b1) || (sav_vb_d4 == 1'b1)) begin
         hblank <= 1'b0;
      end
      if ((eav_va == 1'b1) || (eav_vb == 1'b1)) begin
         hblank <= 1'b1;
      end

   end

   //
   // Video Ports
   //

   // C_DATA_WIDTH = 16 is the supported configuration; tie the outputs to a
   // defined value for other widths instead of leaving them undriven.
   generate
      if (C_DATA_WIDTH == 16) begin : VIDEO_PORTS_16BIT_GEN
         always_ff @(posedge clk) begin : video_ports_16bit_oregs_l
            // video_vsync  <= '0';  (commented out in VHDL)
            // video_hsync  <= '0';  (commented out in VHDL)
            video_vblank <= vblank;
            video_hblank <= hblank;
            video_de     <= de;
            video_data   <= video_d4;
         end
      end else begin : VIDEO_PORTS_UNSUPPORTED_GEN
         always_ff @(posedge clk) begin : video_ports_unsupported_oregs_l
            video_vblank <= 1'b0;
            video_hblank <= 1'b0;
            video_de     <= 1'b0;
            video_data   <= {C_DATA_WIDTH{1'b0}};
         end
      end
   endgenerate

   //
   // Audio Port
   //

   assign audio_spdif = spdif_r;

   //
   // Debug Port
   //    Can be used to connect to ChipScope for debugging.
   //    Having a port makes these signals accessible for debug via EDK.
   //

   always_ff @(posedge clk) begin : debug_l
      debug_o[15:0] <= video_r;
      debug_o[16]   <= spdif_r;
      debug_o[17]   <= de;
      debug_o[18]   <= hblank;
      debug_o[19]   <= vblank;
      debug_o[20]   <= sav_va;
      debug_o[21]   <= sav_vb;
      debug_o[22]   <= eav_va || eav_vb;
      debug_o[23]   <= sync_code;
   end

endmodule
