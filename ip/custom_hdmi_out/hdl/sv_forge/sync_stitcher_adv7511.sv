////////////////////////////////////////////////////////////////////////////////
// Company: Soccentric
// Author: Sandesh Ghimire
// Copyright (c) 2026 Soccentric. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module adv7511_embed_syncs (
   input  logic        clk,
   input  logic        reset,
   // Video Input
   input  logic        vblank_i,
   input  logic        hblank_i,
   input  logic        de_i,
   input  logic [15:0] video_data_i,
   // Video Output
   output logic [15:0] video_data_o
);

   //
   // Input Delay
   //

   logic [6:1]  vblank_d;
   logic [6:1]  hblank_d;
   logic [6:1]  de_d;
   logic [15:0] video_data_d1;
   logic [15:0] video_data_d2;
   logic [15:0] video_data_d3;
   logic [15:0] video_data_d4;
   logic [15:0] video_data_d5;
   logic [15:0] video_data_d6;
   //
   logic        vblank_df;
   logic        hblank_df;
   logic        de_df;
   logic [15:0] video_data_df;

   //
   // SAV/EAV Codes
   //

   logic [15:0] sav;
   logic [15:0] eav;

   //
   // Input Delay
   //

   always_ff @(posedge clk) begin
      // VBLANK delay line
      vblank_d <= {vblank_d[5:1], vblank_i};
      // HBLANK delay line
      hblank_d <= {hblank_d[5:1], hblank_i};
      // DE delay line
      de_d <= {de_d[5:1], de_i};
      // video_data delay line
      video_data_d1 <= video_data_i;
      case (hblank_d[5:1])
         5'b01111: video_data_d2 <= eav;
         5'b00111: video_data_d2 <= 16'h0000;
         5'b00011: video_data_d2 <= 16'h0000;
         5'b00001: video_data_d2 <= 16'hFFFF;
         default:  video_data_d2 <= video_data_d1;
      endcase
      video_data_d3 <= video_data_d2;
      video_data_d4 <= video_data_d3;
      video_data_d5 <= video_data_d4;
      video_data_d6 <= video_data_d5;
      //
      vblank_df <= vblank_d[6];
      hblank_df <= hblank_d[6];
      de_df     <= de_d[6];
      case (hblank_d[6:2])
         5'b10000: video_data_df <= sav;
         5'b11000: video_data_df <= 16'h0000;
         5'b11100: video_data_df <= 16'h0000;
         5'b11110: video_data_df <= 16'hFFFF;
         default:  video_data_df <= video_data_d6;
      endcase
   end

   assign video_data_o = video_data_df;

   //
   // SAV/EAV Codes
   //

   assign sav = (vblank_d[2] == 1'b0) ? 16'h8080 : 16'hABAB;
   assign eav = (vblank_d[2] == 1'b0) ? 16'h9D9D : 16'hB6B6;

endmodule
