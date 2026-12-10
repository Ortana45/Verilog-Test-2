<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

This design generates a 640x480 @ 60 Hz VGA signal (25.175 MHz clock) with 2 bits per colour channel. An HSync/VSync generator produces the timing and pixel coordinates. Two bitmap ROMs hold the image data, and a small 8-entry colour palette turns it into RGB output. A glitch effect offsets the colour channels so the image appears to split into red, green and blue layers. Setting `ui_in[1]` high selects a calm single-colour mode that cycles through the palette instead.

## How to test

Connect the outputs to a Tiny VGA PMOD and a VGA monitor, and run the clock at 25.175 MHz. Reset the design, and the image should appear on screen.

- `ui_in[1] = 0`: RGB-split glitch colours
- `ui_in[1] = 1`: calm single-colour mode with a cycling palette

## External hardware

Tiny VGA PMOD (or equivalent resistor-ladder VGA adapter) and a VGA monitor.
