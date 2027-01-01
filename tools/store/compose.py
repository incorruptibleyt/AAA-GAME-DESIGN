"""Builds the Google Play graphics for Bone Chain from the renders.

    python3 tools/store/compose.py <render folder> <output folder> dodge=<file> ember=<file> ...

The render folder holds icon3d.png and banner3d.png (from render_art.gd; leave them out
to make only the screenshots) and the screenshots (1080 x 1920, from the autoplay robot),
passed as key=file for each key in SHOTS, e.g. dodge=shot_07_playing.png.
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

import make_logo

HERE = os.path.dirname(os.path.abspath(__file__))
# Captions use the game's own chunky font (Lilita One, since version 100) so the store page
# matches the menus; sub-captions a plain bold face (the first that exists here).
FONT = os.path.join(HERE, "..", "..", "fonts", "LilitaOne-Regular.ttf")
FONT_BOLD = next((f for f in [
    "/usr/share/fonts/opentype/inter/InterDisplay-Bold.otf",
    "/usr/share/fonts/opentype/inter/Inter-Bold.otf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
] if os.path.exists(f)), FONT)
LOGO_FONT = os.path.join(HERE, "..", "..", "fonts", "Fruktur-Regular.ttf")
BONE = (240, 226, 196)
GOLD = (255, 205, 110)
EMBER = (255, 120, 40)
NIGHT = (24, 16, 38)

# (screenshot, caption, sub-caption, Crypt Pass ribbon). Version 731 (Dec 8 2026): new shots of
# the sculpted heroes. Dec 10 2026 (766 review fix 3, "store shot 1 is a Pass hero; new players
# start as Wren"): free things first (Wren on floor 3, the heroes, floor 3's boss), and every
# shot of a Pass hero or a Pass place wears a small CRYPT PASS ribbon.
# Dec 10 2026 (Archero 2 review fix 1, "the store hides the hook: 'No ads, pay once' is small text
# on the last shot, 4 of 8 shots carry a CRYPT PASS stamp"): shot 1 says the fairness in big
# words over a plain floor-1 fight; every fight is on a free floor with a free hero, so no shot
# needs a stamp and the Pass has one shot of its own, the last; Frostfall's hall is shot 5 while
# the event runs (Dec 11-24). No "free" in any picture (Google Play's rule for store images).
# Round-2 Archero 2 review (Dec 10 2026): shot 1 was the calmest scene (x1.0, three
# skeletons): the fair deal now sits on the x3.0 chain; lava showed twice, so the boss is the
# Lich in the Frozen Ossuary; the Daily Crypt and its Week Chest get a shot ("the page never
# shows the best come-back-tomorrow hook"); the Pass shot is a clean poster with no buttons.
# Round-3 Archero 2 review (Dec 11 2026, 40 critics: "the store still shows the old enemies",
# "shot 1 says what the game is NOT, never what you DO"): every fight re-shot with the re-made
# enemies, the violet Quill and the chain at x3.0; shot 1 names the verbs over a crowded x3.0
# fight and keeps the fair deal as its sub-line; the Lich is the re-made one; Krampus is the
# re-made one. Still no price, "free" or call to action in any picture (Play's rule).
# Hard-pass fix 5 (Dec 12 2026, store v2): every fight re-shot closer (the camera pulled in, the
# hero bigger); shot 1 is a Grave Dash PERFECT! dodge on the chain at x3.0; the boss is the
# Cinder Colossus with its own lava moves; one Pass fight (the Star Eater on floor 10) takes the
# Whirlwind's place and wears the CRYPT PASS ribbon.
# Round-6 fix 7 (store v3, Dec 13 2026, 50 critics: "the game sits inside a phone border and
# fills about 70% of each shot", "no shot of the blessing pick, though a new build every run is
# a main claim", "shot 6 Meteor is noise"): every shot runs edge to edge at the full 1080 width,
# with no frame; the words sit in one band at the bottom, over the DASH and special buttons
# (as in the video), so the real HUD at the top stays whole; the blessing pick is shot 2; the
# Meteor shot is gone; the boss line says what is true of every boss.
# (key, caption, sub-caption, Crypt Pass ribbon, rows cut off the top so the hero clears the band)
SHOTS = [
    ("fair", "DASH. CHAIN. DESCEND.", "No ads. No waiting. Just play.", False, 0),
    ("blessings", "A NEW BUILD EVERY RUN", "Pick 1 of 3 blessings after every room", False, 0),
    ("boss", "BRING DOWN THE BOSS", "Ten giant bosses that change at half health", False, 250),
    ("heroes", "FIVE HEROES", "Five ways to fight. Hollis comes with the Pass", False, 0),
    ("frost", "FROSTFALL EVENT", "Hunt Krampus in the frozen hall", False, 0),
    ("daily", "A NEW CRYPT EVERY DAY", "Play 5 days a week to open the Week Chest", False, 0),
    ("abyss", "FACE THE STAR EATER", "The boss of floor 10, in the Crypt Pass", True, 0),
    ("pass", "THE CRYPT PASS", "Five more places, five more bosses", False, 0),
]
## After Frostfall (from Dec 25): shot 5 goes back to a free place (key "places").
AFTER_EVENT = ("places", "DEADLY PLACES", "Every floor has its own traps and boss", False, 0)
## The Pass shot as a poster (round-2 review: "a raw paywall capture with NOT NOW, Restore
## purchase and Privacy policy inside an ad"): the Pass screen down to its heroes line (rows
## of the 1080 x 1920 capture), no buttons and no price, and the deal in words under it.
POSTER = {"pass": (1300, ["One purchase.", "Yours forever."])}
## Store v3: the words band at the bottom (fades in above BAND_TOP).
BAND_TOP = 1640
BAND_FADE = 150


def radial(size, inner, outer, center=(0.5, 0.5), radius=0.75):
    w, h = size
    img = Image.new("RGB", size, outer)
    px = img.load()
    cx, cy = center[0] * w, center[1] * h
    r = radius * max(w, h)
    for y in range(h):
        for x in range(w):
            t = min(1.0, math.hypot(x - cx, y - cy) / r)
            t = t * t * (3 - 2 * t)
            px[x, y] = tuple(int(inner[i] + (outer[i] - inner[i]) * t) for i in range(3))
    return img


def glow_text(img, xy, text, font, fill, glow=(0, 0, 0), glow_radius=10, anchor="la", stroke=0):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.text(xy, text, font=font, fill=glow + (255,), anchor=anchor, stroke_width=stroke + 6, stroke_fill=glow + (255,))
    layer = layer.filter(ImageFilter.GaussianBlur(glow_radius))
    img.alpha_composite(layer)
    d = ImageDraw.Draw(img)
    d.text(xy, text, font=font, fill=fill, anchor=anchor, stroke_width=stroke, stroke_fill=(20, 12, 28))


def chain_ring(size, center, radius, links, color, width):
    """A ring of oval chain links, like the Bone Chain."""
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for i in range(links):
        a = 2 * math.pi * i / links
        x, y = center[0] + math.cos(a) * radius, center[1] + math.sin(a) * radius
        ln = 2 * math.pi * radius / links * 0.62
        wd = ln * 0.55 if i % 2 == 0 else ln * 0.28
        # an oval along the ring's tangent
        pts = []
        for k in range(24):
            t = 2 * math.pi * k / 24
            u, v = math.cos(t) * ln, math.sin(t) * wd
            ta = a + math.pi / 2
            pts.append((x + u * math.cos(ta) - v * math.sin(ta), y + u * math.sin(ta) + v * math.cos(ta)))
        d.line(pts + [pts[0]], fill=(30, 18, 30, 255), width=width + 10, joint="curve")
        d.line(pts + [pts[0]], fill=color, width=width, joint="curve")
    return layer


def icon(src, out):
    s = 1024
    img = radial((s, s), (120, 52, 40), NIGHT, center=(0.5, 0.42), radius=0.62).convert("RGBA")
    ring = chain_ring((s, s), (s / 2, s * 0.47), s * 0.40, 12, (214, 196, 160, 255), 26)
    ring.putalpha(ring.getchannel("A").point(lambda a: int(a * 0.8)))
    img.alpha_composite(ring)
    ch = Image.open(os.path.join(src, "icon3d.png")).convert("RGBA")
    shadow = Image.new("RGBA", ch.size, (255, 120, 40, 0))
    shadow.putalpha(ch.getchannel("A").filter(ImageFilter.GaussianBlur(28)).point(lambda a: int(a * 0.8)))
    img.alpha_composite(shadow, (0, 0))
    img.alpha_composite(ch, (0, 0))
    img.convert("RGB").resize((512, 512), Image.LANCZOS).save(os.path.join(out, "icon-512.png"))
    img.convert("RGB").save(os.path.join(out, "icon-1024.png"))


def banner(src, shots, out):
    w, h = 2048, 1000
    bg = Image.open(shots["dodge"]).convert("RGB")
    bg = bg.resize((w, int(bg.height * w / bg.width))).crop((0, 900, w, 900 + h))
    bg = bg.filter(ImageFilter.GaussianBlur(12))
    img = Image.blend(bg, radial((w, h), (70, 30, 50), NIGHT, center=(0.3, 0.5), radius=0.8), 0.72).convert("RGBA")
    ch = Image.open(os.path.join(src, "banner3d.png")).convert("RGBA")
    ch = ch.resize((int(ch.width * 0.9), int(ch.height * 0.9)), Image.LANCZOS)
    glow = Image.new("RGBA", ch.size, EMBER + (0,))
    glow.putalpha(ch.getchannel("A").filter(ImageFilter.GaussianBlur(30)).point(lambda a: int(a * 0.55)))
    img.alpha_composite(glow, (500, 90))
    img.alpha_composite(ch, (500, 90))
    # The game's logo, with BONE over CHAIN.
    title = make_logo.logo(LOGO_FONT, ["BONE", "CHAIN"])
    title = title.resize((int(title.width * 430 / title.height), 430), Image.LANCZOS)
    img.alpha_composite(title, (100, 200))
    sub = ImageFont.truetype(FONT_BOLD, 64)
    glow_text(img, (156, 720), "Dash. Chain. Descend.", sub, (235, 230, 245), glow_radius=8, anchor="ls")
    img.convert("RGB").resize((1024, 500), Image.LANCZOS).save(os.path.join(out, "feature-1024x500.png"))


def pass_ribbon(img, right, top):
    """A small CRYPT PASS ribbon for a shot of a Pass hero or a Pass place (Dec 10 2026)."""
    f = ImageFont.truetype(FONT, 40)
    text = "CRYPT PASS"
    tw = int(ImageDraw.Draw(img).textlength(text, font=f))
    w, h = tw + 44, 62
    x0, y0 = right - w, top
    shade = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(shade).rounded_rectangle((x0 + 4, y0 + 8, x0 + w + 4, y0 + h + 8), 22, fill=(0, 0, 0, 150))
    img.alpha_composite(shade.filter(ImageFilter.GaussianBlur(6)))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((x0, y0, x0 + w, y0 + h), 22, fill=(104, 46, 168, 255), outline=GOLD + (255,), width=4)
    d.text((x0 + w // 2, y0 + h // 2 + 2), text, font=f, fill=GOLD, anchor="mm", stroke_width=2, stroke_fill=(40, 14, 60))


def fit_font(path, text, size, width):
    """The font at `size`, smaller until `text` fits in `width` pixels."""
    f = ImageFont.truetype(path, size)
    while size > 24 and ImageDraw.Draw(Image.new("RGB", (8, 8))).textlength(text, font=f) > width:
        size -= 2
        f = ImageFont.truetype(path, size)
    return f


def screenshot(path, caption, subcap, out, ribbon=False, poster=None, up=0):
    """Store v3: the game edge to edge (1080 wide, no frame), `up` rows cut off its top, and the
    words in a dark band at the bottom."""
    w, h = 1080, 1920
    img = Image.new("RGBA", (w, h), NIGHT + (255,))
    shot = Image.open(path).convert("RGBA")
    shot = shot.resize((w, int(shot.height * w / shot.width)), Image.LANCZOS)
    if poster:
        shot = shot.crop((0, 0, w, poster[0]))
    else:
        shot = shot.crop((0, up, w, min(shot.height, up + h)))
    img.alpha_composite(shot, (0, 0))
    if poster:
        # under the screen, a dark fade and the deal in big words
        fade = Image.new("RGBA", (w, 160), (0, 0, 0, 0))
        for y in range(160):
            ImageDraw.Draw(fade).line([(0, y), (w, y)], fill=NIGHT + (int(255 * y / 159),))
        img.alpha_composite(fade, (0, poster[0] - 160))
        y = poster[0] + 110
        for line in poster[1]:
            f = fit_font(FONT, line, 104, w - 120)
            glow_text(img, (w // 2, y), line, f, GOLD, glow=(110, 30, 10), glow_radius=14, anchor="mm", stroke=3)
            y += 124
    band = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bd = ImageDraw.Draw(band)
    for y in range(BAND_TOP - BAND_FADE, h):
        # Under the hairline it closes to near solid, so the game's button names do not show through.
        a = min(252, 236 + (y - BAND_TOP) // 4) if y >= BAND_TOP else int(236 * ((y - (BAND_TOP - BAND_FADE)) / BAND_FADE) ** 1.6)
        bd.line([(0, y), (w, y)], fill=NIGHT + (a,))
    img.alpha_composite(band)
    d = ImageDraw.Draw(img)
    d.line([(160, BAND_TOP + 8), (w - 160, BAND_TOP + 8)], fill=GOLD + (150,), width=3)
    cap = fit_font(FONT, caption, 92 if len(caption) <= 18 else 80, w - 80)
    sub = fit_font(FONT_BOLD, subcap, 46, w - 80)
    glow_text(img, (w // 2, BAND_TOP + 98), caption, cap, GOLD, glow=(110, 30, 10), glow_radius=14, anchor="mm", stroke=3)
    glow_text(img, (w // 2, BAND_TOP + 196), subcap, sub, (235, 230, 245), glow_radius=6, anchor="mm")
    if ribbon:
        # (on the right, just over the band: clear of the HUD's top bar and of the hero)
        pass_ribbon(img, w - 36, BAND_TOP - 120)
    img.convert("RGB").save(out)


def main():
    src, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    picks = dict(arg.split("=", 1) for arg in sys.argv[3:])
    # Keys left out keep their screenshot as it is (Dec 9 2026: only 3, 4, 7 and 8 re-shot).
    # (Dec 10 2026: the order changed, so every key was given again)
    shots = {k: os.path.join(src, picks[k]) for k, _, _, _, _ in SHOTS if k in picks}
    # The icon and banner need the 3D renders; without them only the screenshots are made.
    if os.path.exists(os.path.join(src, "icon3d.png")):
        icon(src, out)
        banner(src, shots, out)
    for i, (k, cap, sub, ribbon, up) in enumerate(SHOTS, 1):
        if k in shots:
            screenshot(shots[k], cap, sub, os.path.join(out, "screenshot-%d.png" % i), ribbon, POSTER.get(k), up)
    k, cap, sub, ribbon, up = AFTER_EVENT
    if k in picks:
        screenshot(os.path.join(src, picks[k]), cap, sub, os.path.join(out, "screenshot-5-after-frostfall.png"), ribbon, None, up)


if __name__ == "__main__":
    main()
