"""Makes every app icon file from one finished square picture (Jan 1 2027: the horned King,
Draft B, made from the old icon and tools/blender/ai_input/king_concept.png).

    python3 tools/store/icon_from_picture.py <picture.png>

Writes icon.png and store/icon-512.png (512), store/icon-1024.png, and the Android launcher
layers in art/launcher: icon-192.png, adaptive-fg-432.png (the picture in the middle two thirds,
the part every phone shows), adaptive-bg-432.png (the picture's own dark edge colour) and
adaptive-mono-432.png (a one-colour horned, crowned skull for themed icons).
"""
import os
import sys

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")


def mono(a=432):
    S = 4
    im = Image.new("L", (a * S, a * S), 0)
    d = ImageDraw.Draw(im)
    k = 0.72  # keeps the whole face inside the part a themed icon shows
    P = lambda pts: [((216 + (x - 216) * k) * S, (216 + (y - 216) * k) * S) for x, y in pts]
    # horns curling up from the temples
    d.polygon(P([(150, 206), (112, 178), (90, 136), (92, 96), (108, 64), (118, 104), (130, 138), (158, 166), (176, 178)]), fill=255)
    d.polygon(P([(282, 206), (320, 178), (342, 136), (340, 96), (324, 64), (314, 104), (302, 138), (274, 166), (256, 178)]), fill=255)
    # crown of spikes, the middle one tallest
    d.polygon(P([(150, 158), (150, 124), (172, 142), (190, 104), (206, 134), (216, 78), (226, 134),
                 (242, 104), (260, 142), (282, 124), (282, 158)]), fill=255)
    d.ellipse(P([(124, 150), (308, 318)]), fill=255)          # skull
    d.rounded_rectangle(P([(160, 270), (272, 340)]), radius=int(18 * S * k), fill=255)   # jaw
    d.rectangle(P([(150, 158), (282, 165)]), fill=0)          # gap under the crown
    d.ellipse(P([(152, 206), (206, 258)]), fill=0)            # eyes
    d.ellipse(P([(226, 206), (280, 258)]), fill=0)
    d.polygon(P([(216, 262), (204, 288), (228, 288)]), fill=0)  # nose
    d.rectangle(P([(170, 300), (262, 318)]), fill=0)          # open mouth
    for x in (190, 208, 226, 244):
        d.rectangle(P([(x - 3, 300), (x + 3, 310)]), fill=255)  # teeth
    im = im.resize((a, a), Image.LANCZOS)
    out = Image.new("RGBA", (a, a), (255, 255, 255, 0))
    out.putalpha(im)
    return out


def main(src):
    img = Image.open(src).convert("RGB")
    s = min(img.size)
    img = img.crop(((img.width - s) // 2, (img.height - s) // 2, (img.width + s) // 2, (img.height + s) // 2))
    img.resize((512, 512), Image.LANCZOS).save(os.path.join(ROOT, "icon.png"))
    img.resize((512, 512), Image.LANCZOS).save(os.path.join(ROOT, "store", "icon-512.png"))
    img.resize((1024, 1024), Image.LANCZOS).save(os.path.join(ROOT, "store", "icon-1024.png"))
    la = os.path.join(ROOT, "art", "launcher")
    img.resize((192, 192), Image.LANCZOS).save(os.path.join(la, "icon-192.png"))
    a, inner = 432, 288
    fg = Image.new("RGBA", (a, a), (0, 0, 0, 0))
    fg.alpha_composite(img.resize((inner, inner), Image.LANCZOS).convert("RGBA"), ((a - inner) // 2,) * 2)
    fg.save(os.path.join(la, "adaptive-fg-432.png"))
    small = img.resize((64, 64))
    ring = [small.getpixel((x, y)) for x in range(64) for y in range(64) if min(x, y, 63 - x, 63 - y) < 3]
    edge = tuple(sum(c[i] for c in ring) // len(ring) for i in range(3))
    Image.new("RGB", (a, a), edge).save(os.path.join(la, "adaptive-bg-432.png"))
    mono(a).save(os.path.join(la, "adaptive-mono-432.png"))
    print("edge colour", edge)


if __name__ == "__main__":
    main(sys.argv[1])
