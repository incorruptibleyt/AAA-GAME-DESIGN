"""Builds the 1024 x 500 Google Play feature graphic from a real game picture (hard-pass fix 5,
Dec 12 2026: "the feature graphic should look like the real game", the painted cover did not).

    python3 tools/store/feature_real.py <picture> <top> <out.png> [line] [tag]

<picture> is a 1080 x 1920 robot picture taken with the lab switch LAB_NOHUD=1 (no buttons or
bars on it); a band of it from <top> down (1000 high, or <top>:<height> shrunk to 1000) sits on
the right, sharp, and the same band, blurred and dark, fills the left under the logo and line.
Dec 12 2026 pictures: store/src/feature_frostfall_src.jpg (Wren hunts Krampus: autoplay
hero=rogue eid=frostfall eday=3 event=hunt, top 260) and store/src/feature_src.jpg (Bjorn and the
Cinder Colossus's magma vents: hero=barbarian floor=3 room=6, top 180:1200). [tag] (optional) is a
small ribbon over the logo, e.g. FROSTFALL for the winter version (Dec 11-24). Google asks for
little text on the feature graphic and none about price: the logo, one short line and the tag.
"""
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
FONT = os.path.join(ROOT, "fonts", "LilitaOne-Regular.ttf")
LOGO = os.path.join(ROOT, "art", "ui", "logo.png")
W, H = 2048, 1000
GOLD = (255, 205, 110)
NIGHT = (18, 10, 30)
ICE = (170, 225, 255)


def main():
    pic, out = sys.argv[1], sys.argv[3]
    # <top> or <top>:<height>: a taller band is shrunk to 1000 high (narrower on the right)
    top, tall = (int(v) for v in (sys.argv[2] + ":%d" % H).split(":")[:2])
    line = sys.argv[4] if len(sys.argv) > 4 else "DASH. CHAIN. DESCEND."
    tag = sys.argv[5] if len(sys.argv) > 5 else ""
    src = Image.open(pic).convert("RGB")
    band = src.crop((0, top, 1080, top + tall))
    if tall != H:
        band = band.resize((int(1080 * H / tall), H), Image.LANCZOS)
    bw = band.width
    # the left: the same band, wider, blurred and dark
    back = band.resize((W, int(H * W / bw)), Image.LANCZOS)
    back = back.crop((0, (back.height - H) // 2, W, (back.height - H) // 2 + H)).filter(ImageFilter.GaussianBlur(18))
    img = Image.blend(back, Image.new("RGB", (W, H), NIGHT), 0.55).convert("RGBA")
    # the right: the band, sharp, its left edge feathered into the dark
    sharp = band.convert("RGBA")
    mask = Image.new("L", sharp.size, 255)
    md = ImageDraw.Draw(mask)
    feather = 260
    for x in range(feather):
        md.line([(x, 0), (x, H)], fill=int(255 * (x / feather) ** 1.3))
    sharp.putalpha(mask)
    img.alpha_composite(sharp, (W - bw, 0))
    # a soft dark wash behind the logo
    wash = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    wd = ImageDraw.Draw(wash)
    for x in range(1100):
        wd.line([(x, 0), (x, H)], fill=NIGHT + (int(150 * (1 - x / 1100) ** 1.5),))
    img.alpha_composite(wash)
    if tag:
        # the winter version: snow falling over the whole picture, as it does in the frozen hall
        rnd = random.Random(11)
        snow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        sd = ImageDraw.Draw(snow)
        for _ in range(260):
            x, y, r = rnd.uniform(0, W), rnd.uniform(0, H), rnd.choice([3, 4, 5, 6, 8, 10])
            sd.ellipse((x - r, y - r, x + r, y + r), fill=(240, 248, 255, rnd.randint(110, 220)))
        img.alpha_composite(snow.filter(ImageFilter.GaussianBlur(1.6)))
    logo = Image.open(LOGO).convert("RGBA")
    lw = 900
    logo = logo.resize((lw, int(logo.height * lw / logo.width)), Image.LANCZOS)
    lx, ly = 70, 360
    glow = Image.new("RGBA", logo.size, (0, 0, 0, 255))
    glow.putalpha(logo.getchannel("A").filter(ImageFilter.GaussianBlur(18)).point(lambda v: min(255, int(v * 1.2))))
    img.alpha_composite(glow, (lx, ly + 8))
    img.alpha_composite(logo, (lx, ly))
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(FONT, 76)
    d.text((lx + lw // 2, ly + logo.height + 70), line, font=f, fill=ICE if tag else GOLD, anchor="mm",
           stroke_width=6, stroke_fill=(24, 10, 20))
    if tag:
        tf = ImageFont.truetype(FONT, 52)
        tw = int(d.textlength(tag, font=tf)) + 64
        tx, ty = lx + (lw - tw) // 2, ly - 112
        d.rounded_rectangle((tx, ty, tx + tw, ty + 80), 40, fill=(20, 40, 70, 235), outline=ICE + (255,), width=4)
        d.text((tx + tw // 2, ty + 41), tag, font=tf, fill=ICE, anchor="mm")
    img.convert("RGB").resize((1024, 500), Image.LANCZOS).save(out)
    print("wrote", out)


if __name__ == "__main__":
    main()
