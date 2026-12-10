/*
 * Glitch / "schizo" version of the Tiny Tapeout VGA logo preset
 * Original: Copyright (c) 2024 Tiny Tapeout LTD, Author: Uri Shaked (Apache-2.0)
 *
 * Inputs:
 *   ui_in[0] = tile the image across the screen
 *   ui_in[1] = 1: calm single-colour mode (cycling palette), 0: RGB-split glitch colours
 */

`default_nettype none

parameter LOGO_SIZE = 128;  // Size of the logo in pixels
parameter DISPLAY_WIDTH = 640;  // VGA display width
parameter DISPLAY_HEIGHT = 480;  // VGA display height

`define COLOR_WHITE 3'd7

module tt_um_Ortana45_vga_glitch (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

  // VGA signals
  wire hsync;
  wire vsync;
  reg [1:0] R;
  reg [1:0] G;
  reg [1:0] B;
  wire video_active;
  wire [9:0] pix_x;
  wire [9:0] pix_y;

  // Configuration
  wire cfg_tile = ui_in[0];
  wire cfg_calm = ui_in[1];

  // TinyVGA PMOD
  assign uo_out  = {hsync, B[0], G[0], R[0], vsync, B[1], G[1], R[1]};

  // Unused outputs assigned to 0.
  assign uio_out = 0;
  assign uio_oe  = 0;

  // Suppress unused signals warning
  wire _unused_ok = &{ena, ui_in[7:2], uio_in};

  reg [9:0] prev_y;

  hvsync_generator vga_sync_gen (
      .clk(clk),
      .reset(~rst_n),
      .hsync(hsync),
      .vsync(vsync),
      .display_on(video_active),
      .hpos(pix_x),
      .vpos(pix_y)
  );

  reg [9:0] logo_left;
  reg [9:0] logo_top;
  reg dir_x;
  reg dir_y;

  reg [2:0] color_index;
  wire [5:0] color;

  // ---------------------------------------------------------------
  // Glitch state: a new pseudo-random value every frame
  // ---------------------------------------------------------------
  reg [15:0] lfsr;
  reg [7:0] frame;

  wire glitch = (lfsr[1:0] == 2'b00);          // ~1 in 4 frames glitch
  wire big_glitch = (lfsr[4:0] == 5'b00000);   // rarer, nastier frames

  wire [9:0] x = pix_x - logo_left;
  wire [9:0] y = pix_y - logo_top;
  wire logo_pixels = cfg_tile || (x[9:7] == 0 && y[9:7] == 0);

  // A horizontal band of rows gets shoved sideways
  wire [7:0] band_top = {1'b0, lfsr[12:6]};
  wire [7:0] band_end = band_top + {3'b0, lfsr[15:13], 2'b11};
  wire [7:0] ry = {1'b0, y[6:0]};
  wire in_band = glitch && (ry >= band_top) && (ry < band_end);
  wire [6:0] band_shift = in_band ? lfsr[9:3] : 7'd0;

  // Per-row jitter every frame: a few rows wobble by 1-3 pixels
  wire [6:0] jitter = (y[1:0] == frame[1:0]) ? {5'd0, lfsr[11:10]} : 7'd0;

  wire [6:0] sx = x[6:0] + band_shift + jitter;

  // Colour channels are sampled at different offsets (chromatic split)
  wire [6:0] split = glitch ? ({3'b0, lfsr[14:11]} + 7'd4) : 7'd3;
  wire [6:0] sy2 = y[6:0] + {6'd0, glitch & lfsr[5]};

  wire raw1, raw2;

  bitmap_rom rom1 (
      .x(sx),
      .y(y[6:0]),
      .pixel(raw1)
  );

  bitmap_rom rom2 (
      .x(sx + split),
      .y(sy2),
      .pixel(raw2)
  );

  // Whole-image inversion flashes, dropped scanlines, static
  wire invert = glitch && (lfsr[7:5] == 3'b000);
  wire dropout = glitch && lfsr[3] && (y[2:0] == lfsr[6:4]);
  wire [7:0] hsh = pix_x[7:0] ^ {pix_y[3:0], pix_y[7:4]} ^ lfsr[7:0];
  wire noise = (glitch && (hsh[4:0] == 5'd0)) || (big_glitch && (hsh[2:0] == 3'd0));

  wire p1 = ((raw1 ^ invert) || noise) && !dropout;
  wire p2 = ((raw2 ^ invert) || noise) && !dropout;

  palette palette_inst (
      .color_index(cfg_calm ? color_index : `COLOR_WHITE),
      .rrggbb(color)
  );

  // RGB output logic
  always @(posedge clk) begin
    if (~rst_n) begin
      R <= 0;
      G <= 0;
      B <= 0;
    end else begin
      R <= 0;
      G <= 0;
      B <= 0;
      if (video_active && logo_pixels) begin
        if (cfg_calm) begin
          R <= p1 ? color[5:4] : 0;
          G <= p1 ? color[3:2] : 0;
          B <= p1 ? color[1:0] : 0;
        end else begin
          R <= p1 ? 2'b11 : 2'b00;
          B <= p2 ? 2'b11 : 2'b00;
          G <= (p1 & p2) ? 2'b11 : (big_glitch & (p1 | p2)) ? 2'b10 : 2'b00;
        end
      end
    end
  end

  // Bouncing logic (+ glitch state update once per frame)
  always @(posedge clk) begin
    if (~rst_n) begin
      logo_left <= 200;
      logo_top <= 200;
      dir_y <= 0;
      dir_x <= 1;
      color_index <= 0;
      lfsr <= 16'hACE1;
      frame <= 0;
    end else begin
      prev_y <= pix_y;
      if (pix_y == 0 && prev_y != pix_y) begin
        lfsr <= {lfsr[14:0], lfsr[15] ^ lfsr[13] ^ lfsr[12] ^ lfsr[10]};
        frame <= frame + 1;
        logo_left <= logo_left + (dir_x ? 1 : -1);
        logo_top  <= logo_top + (dir_y ? 1 : -1);
        if (logo_left - 1 == 0 && !dir_x) begin
          dir_x <= 1;
          color_index <= color_index + 1;
        end
        if (logo_left + 1 == DISPLAY_WIDTH - LOGO_SIZE && dir_x) begin
          dir_x <= 0;
          color_index <= color_index + 1;
        end
        if (logo_top - 1 == 0 && !dir_y) begin
          dir_y <= 1;
          color_index <= color_index + 1;
        end
        if (logo_top + 1 == DISPLAY_HEIGHT - LOGO_SIZE && dir_y) begin
          dir_y <= 0;
          color_index <= color_index + 1;
        end
      end
    end
  end

endmodule