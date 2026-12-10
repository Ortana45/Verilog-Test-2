<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

This design generates a 640x480 VGA signal using a 25.175 MHz pixel clock and 2 bits per colour channel. An HSync/VSync generator produces the timing and pixel coordinates. A bitmap ROM supplies the image, and an 8-entry colour palette maps its pixels to RGB output. The bitmap bounces around the screen and changes colour when it reaches an edge. Setting `ui_in[0]` tiles the bitmap across the screen; setting `ui_in[1]` enables the cycling palette.

## How to test

Connect the outputs to a Tiny VGA PMOD and a VGA monitor, and run the clock at 25.175 MHz. Reset the design, and the bitmap should appear and bounce around the screen.

- `ui_in[0] = 0`: show one moving bitmap
- `ui_in[0] = 1`: tile the bitmap across the screen
- `ui_in[1] = 0`: use a fixed white colour
- `ui_in[1] = 1`: use the palette colour that changes when the bitmap bounces

## External hardware

Tiny VGA PMOD (or equivalent resistor-ladder VGA adapter) and a VGA monitor.

