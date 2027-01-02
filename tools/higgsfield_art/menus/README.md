# Menu art (Jan 2 2027, review of build 1002, fix 6)

Nano Banana 3 pictures, style reference = a 3x3 of art/ui/blessings icons.

- art/ui/cards/<kind>.webp: one painted card frame per blessing kind (9:16, transparent,
  cropped to the frame, 360 px wide). Hud.CARD_PAINT holds where each banner's middle sits.
- art/ui/settings/<switch>.webp: 4x4 sheet of settings pictures cut with cut_grid.py (96 px);
  flashes.webp was painted again on its own (the first one was white on white).
  panel.webp = the stone slab behind the switches (StyleBoxTexture, margins 46).
- art/ui/blessings/{deep_stride,burning_ground,hearth,riposte,deep_glass}.webp: redrawn
  lookalikes (3x3 sheet, cut_grid.py at 192 px).
