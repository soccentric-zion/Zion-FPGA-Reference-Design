////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module custom_hdmi_out #(
   parameter int    C_DATA_WIDTH = 16,
   parameter string C_FAMILY     = "virtex6"
) (
   input  logic                      clk,
   input  logic                      reset,
   input  logic                      oe,
   input  logic                      embed_syncs,
   // Audio Port
   input  logic                      audio_spdif,
   // Video Ports
   input  logic                      video_vblank,
   input  logic                      video_hblank,
   input  logic                      video_de,
   input  logic [C_DATA_WIDTH-1:0]   video_data,
   // I/O pins
   output logic                      io_hdmio_spdif,
   output logic [15:0]               io_hdmio_video,
   output logic                      io_hdmio_clk,
   // Debug Port
   output logic [39:0]               debug_o
);

   logic clk_n;

   logic net0;
   logic net1;

   logic oe_n;

   //
   // Input Delay
   //

   logic                      vblank_d;
   logic                      hblank_d;
   logic                      de_d;
   logic [C_DATA_WIDTH-1:0]   video_data_d;

   //
   // ADV7511 Embed Syncs
   //

   logic [C_DATA_WIDTH-1:0]   video_data_es;

   //
   // Audio Port
   //

   logic spdif_r;

   //
   // Video Port
   //

   logic [15:0] video_r;

   //
   // IOB Registers
   //

   (* IOB = "TRUE" *) logic        hdmio_spdif_o;
   (* IOB = "TRUE" *) logic [15:0] hdmio_video_o;
   (* IOB = "TRUE" *) logic        hdmio_clk_o;

   logic        hdmio_spdif_t;
   logic [15:0] hdmio_video_t;
   logic        hdmio_clk_t;

   assign clk_n = ~clk;
   assign oe_n  = ~oe;

   assign net0 = 1'b0;
   assign net1 = 1'b1;

   //
   // Input Delay
   //

   always_ff @(posedge clk) begin
      vblank_d <= video_vblank;
      hblank_d <= video_hblank;
      de_d     <= video_de;
      // video_data[15: 8] => Y (luma)
      // video_data[ 7: 0] => CbCr (chroma)
      if (video_data[15:8] == 8'h00) begin
         video_data_d <= {8'h01, video_data[7:0]};
      end else begin
         video_data_d <= video_data;
      end
   end

   //
   // ADV7511 Embed Syncs
   //

   adv7511_embed_syncs embed_syncs_l (
      .clk          (clk),
      .reset        (reset),
      // Video Input
      .vblank_i     (vblank_d),
      .hblank_i     (hblank_d),
      .de_i         (de_d),
      .video_data_i (video_data_d),
      // Video Output
      .video_data_o (video_data_es)
   );

   //
   // Audio Port
   //

   assign spdif_r = audio_spdif;

   //
   // Video Ports
   //

   generate
      if (C_DATA_WIDTH == 16) begin : VIDEO_PORTS_16BIT_GEN
         always_ff @(posedge clk) begin
            if (embed_syncs == 1'b1) begin
               video_r <= video_data_es[15:0];
            end else begin
               video_r <= video_data_es[15:0];
            end
         end
      end else begin : VIDEO_PORTS_UNSUPPORTED_GEN
         always_ff @(posedge clk) begin
            video_r <= 16'h0;
         end
      end
   endgenerate

   //
   // IOB Registers
   //

   always_ff @(posedge clk) begin
      hdmio_spdif_o <= spdif_r;
      hdmio_video_o <= video_r;
      //
      hdmio_spdif_t <= oe_n;
      hdmio_video_t <= {16{oe_n}};
   end

   generate
      if (C_FAMILY == "spartan3adsp") begin : S3ADSP_GEN

         ODDR2 #(
            .DDR_ALIGNMENT ("NONE"), // "NONE", "C0" or "C1"
            .INIT          (1'b1),   // Sets initial state of Q
            .SRTYPE        ("ASYNC") // Reset type
         ) ODDR_hdmio_clk_o (
            .Q  (hdmio_clk_o),
            .C0 (clk),
            .C1 (clk_n),
            .CE (net1),
            .D0 (net0),
            .D1 (net1),
            .R  (net0),
            .S  (net0)
         );

         ODDR2 #(
            .DDR_ALIGNMENT ("NONE"), // "NONE", "C0" or "C1"
            .INIT          (1'b1),   // Sets initial state of Q
            .SRTYPE        ("ASYNC") // Reset type
         ) ODDR_hdmio_clk_t (
            .Q  (hdmio_clk_t),
            .C0 (clk),
            .C1 (clk_n),
            .CE (net1),
            .D0 (oe_n),
            .D1 (oe_n),
            .R  (net0),
            .S  (net0)
         );

      end
   endgenerate

   generate
      if (C_FAMILY == "spartan6") begin : S6_GEN

         ODDR2 #(
            .DDR_ALIGNMENT ("C0"),   // "NONE", "C0" or "C1"
            .INIT          (1'b1),   // Sets initial state of Q
            .SRTYPE        ("ASYNC") // Reset type
         ) ODDR_hdmio_clk_o (
            .Q  (hdmio_clk_o),
            .C0 (clk),
            .C1 (clk_n),
            .CE (net1),
            .D0 (net0),
            .D1 (net1),
            .R  (net0),
            .S  (net0)
         );

         ODDR2 #(
            .DDR_ALIGNMENT ("C0"),   // "NONE", "C0" or "C1"
            .INIT          (1'b1),   // Sets initial state of Q
            .SRTYPE        ("ASYNC") // Reset type
         ) ODDR_hdmio_clk_t (
            .Q  (hdmio_clk_t),
            .C0 (clk),
            .C1 (clk_n),
            .CE (net1),
            .D0 (oe_n),
            .D1 (oe_n),
            .R  (net0),
            .S  (net0)
         );

      end
   endgenerate

   generate
      if ((C_FAMILY == "virtex6") || (C_FAMILY == "kintex7") || (C_FAMILY == "zynq") || (C_FAMILY == "artix7") || (C_FAMILY == "virtex7")) begin : V6_GEN

         ODDR #(
            .DDR_CLK_EDGE ("SAME_EDGE"), // "OPPOSITE_EDGE" or "SAME_EDGE"
            .INIT         (1'b1),        // Sets initial state of Q
            .SRTYPE       ("ASYNC")      // Reset type
         ) ODDR_hdmio_clk_o (
            .Q  (hdmio_clk_o),
            .C  (clk),
            .CE (net1),
            .D1 (net0),
            .D2 (net1),
            .R  (net0),
            .S  (net0)
         );

         ODDR #(
            .DDR_CLK_EDGE ("SAME_EDGE"), // "OPPOSITE_EDGE" or "SAME_EDGE"
            .INIT         (1'b1),        // Sets initial state of Q
            .SRTYPE       ("ASYNC")      // Reset type
         ) ODDR_hdmio_clk_t (
            .Q  (hdmio_clk_t),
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

   OBUFT OBUFT_hdmio_spdif (
      .O (io_hdmio_spdif),
      .I (hdmio_spdif_o),
      .T (hdmio_spdif_t)
   );

   genvar I;
   generate
      for (I = 0; I <= 15; I = I + 1) begin : IO1
         OBUFT OBUFT_hdmio_video (
            .O (io_hdmio_video[I]),
            .I (hdmio_video_o[I]),
            .T (hdmio_video_t[I])
         );
      end
   endgenerate

   OBUFT OBUFT_hdmio_clk (
      .O (io_hdmio_clk),
      .I (hdmio_clk_o),
      .T (hdmio_clk_t)
   );

   //
   // Debug Port
   //    Can be used to connect to ChipScope for debugging.
   //    Having a port makes these signals accessible for debug via EDK.
   //

   always_ff @(posedge clk) begin
      debug_o[15:0]  <= video_r;
      debug_o[16]    <= spdif_r;
      debug_o[17]    <= 1'b0;
      debug_o[18]    <= 1'b0;
      debug_o[19]    <= embed_syncs;
      debug_o[35:20] <= video_data_d;
      debug_o[36]    <= de_d;
      debug_o[37]    <= hblank_d;
      debug_o[38]    <= vblank_d;
      debug_o[39]    <= 1'b0;
   end

endmodule
