"""Builds a Bone Chain app icon from render_icon2.gd pictures (the November 29 redesign).

    python3 tools/store/icon_compose2.py <render.png> <style> <out folder> [chain=<only=chain render>]
        [eyes=<only=eyes render>] [eyecol=r,g,b] [flames] [sparks] [outline=14] [rays=14]

style: hell, royal, frost, gold, toxic, crimson, night.
Writes icon-1024/512/192.png and the Android adaptive layers (fg/bg/mono 432).
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

STYLES = {
    # centre, middle, edge, ray
    "hell": ((255, 196, 80), (226, 64, 24), (70, 8, 18), (255, 220, 150)),
    "crimson": ((255, 120, 90), (178, 20, 50), (40, 4, 22), (255, 180, 160)),
    "royal": ((214, 120, 255), (112, 40, 196), (36, 10, 72), (240, 200, 255)),
    "frost": ((150, 250, 255), (20, 150, 200), (6, 30, 70), (210, 255, 255)),
    "gold": ((255, 240, 140), (250, 170, 30), (130, 50, 10), (255, 255, 210)),
    "toxic": ((210, 255, 120), (60, 170, 60), (10, 50, 30), (230, 255, 190)),
    "night": ((90, 120, 255), (40, 30, 140), (10, 6, 40), (170, 190, 255)),
    "teal": ((110, 255, 220), (10, 140, 150), (4, 32, 48), (200, 255, 240)),
    "dungeon": ((60, 150, 150), (14, 52, 62), (4, 10, 16), (120, 210, 200)),
    "ember": ((255, 140, 60), (110, 30, 16), (16, 6, 8), (255, 190, 120)),
}
OUTLINE = (18, 8, 22)
FLAME = [(235, 60, 20, 230), (255, 150, 30, 240), (255, 245, 180, 255)]
if os.environ.get("FLAMEHOT"):
    # yellow-white fire, so it stays apart from a bronze chain
    FLAME = [(255, 120, 20, 225), (255, 205, 60, 245), (255, 255, 225, 255)]


def backdrop(size, style, cy=0.42, nrays=14):
    c0, c1, c2, ray = STYLES[style]
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    cx, cyp = size * 0.5, size * cy
    t = np.clip(np.hypot(xx - cx, yy - cyp) / (size * 0.78), 0, 1)
    img = np.zeros((size, size, 3), np.float32)
    k1 = np.clip(t / 0.45, 0, 1)
    k1 = k1 * k1 * (3 - 2 * k1)
    k2 = np.clip((t - 0.45) / 0.55, 0, 1)
    k2 = k2 * k2 * (3 - 2 * k2)
    for i in range(3):
        inner = c0[i] + (c1[i] - c0[i]) * k1
        outer = c1[i] + (c2[i] - c1[i]) * k2
        img[..., i] = np.where(t < 0.45, inner, outer)
    if nrays:
        ang = np.arctan2(yy - cyp, xx - cx)
        on = (np.floor((ang + math.pi) / (2 * math.pi) * nrays * 2) % 2 == 0).astype(np.float32)
        fade = np.clip(1 - np.hypot(xx - cx, yy - cyp) / (size * 0.75), 0, 1)
        m = on * fade * 0.22
        for i in range(3):
            img[..., i] = img[..., i] * (1 - m) + ray[i] * m
    out = Image.fromarray(img.clip(0, 255).astype(np.uint8), "RGB").filter(ImageFilter.GaussianBlur(2))
    return out.convert("RGBA")


def outlined(ch, px):
    a = ch.getchannel("A").point(lambda v: 255 if v > 40 else 0)
    grown = a
    step = 9
    for _ in range(max(1, px // (step // 2))):
        grown = grown.filter(ImageFilter.MaxFilter(step))
    grown = grown.filter(ImageFilter.GaussianBlur(1.5))
    out = Image.new("RGBA", ch.size, (0, 0, 0, 0))
    shadow = Image.new("RGBA", ch.size, (0, 0, 0, 0))
    shadow.putalpha(grown.filter(ImageFilter.GaussianBlur(px * 1.6)).point(lambda v: int(v * 0.7)))
    out.alpha_composite(shadow, (0, int(px * 0.6)))
    line = Image.new("RGBA", ch.size, OUTLINE + (255,))
    line.putalpha(grown)
    out.alpha_composite(line)
    out.alpha_composite(ch)
    return out


def sparks(size, col, seed=7, n=26):
    rnd = random.Random(seed)
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(n):
        x, y = rnd.uniform(0, size), rnd.uniform(size * 0.1, size)
        r = rnd.uniform(4, 11)
        d.ellipse((x - r, y - r, x + r, y + r), fill=col + (int(rnd.uniform(140, 255)),))
    glow = layer.filter(ImageFilter.GaussianBlur(10))
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.alpha_composite(glow)
    out.alpha_composite(glow)
    out.alpha_composite(layer.filter(ImageFilter.GaussianBlur(1.2)))
    return out


def seen_mask(only_path, ch, s):
    """Where the only=... render shows in the full render (same pixels = not hidden)."""
    only = Image.open(only_path).convert("RGBA").resize((s, s), Image.LANCZOS)
    diff = ImageChops.difference(only.convert("RGB"), ch.convert("RGB")).convert("L")
    return only, ImageChops.multiply(only.getchannel("A"), diff.point(lambda v: 255 if v < 30 else 0))


def glow(mask, s, layers):
    out = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    for radius, strength, col in layers:
        g = Image.new("RGBA", (s, s), col + (0,))
        g.putalpha(mask.filter(ImageFilter.GaussianBlur(radius)).point(lambda v: min(255, int(v * strength))))
        out.alpha_composite(g)
    return out


def blobs(mask):
    """Centres and sizes of the separate bright blobs in a mask (simple flood fill)."""
    a = np.array(mask) > 128
    seen = np.zeros_like(a)
    res = []
    h, w = a.shape
    ys, xs = np.nonzero(a)
    for y0, x0 in zip(ys, xs):
        if seen[y0, x0]:
            continue
        stack = [(y0, x0)]
        seen[y0, x0] = True
        pts = []
        while stack:
            y, x = stack.pop()
            pts.append((y, x))
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                ny, nx = y + dy, x + dx
                if 0 <= ny < h and 0 <= nx < w and a[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    stack.append((ny, nx))
        if len(pts) > 30:
            p = np.array(pts)
            res.append((p[:, 1].mean(), p[:, 0].mean(), math.sqrt(len(pts) / math.pi)))
    return res


def flames(s, eyes, col, lean=0.0, length=3.2):
    """Soul-fire licking up from each eye: a few tapered tongues, hot core, soft glow."""
    layer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    core = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    dc = ImageDraw.Draw(core)
    rnd = random.Random(3)
    for (x, y, r) in eyes:
        for k in range(4):
            off = (k - 1.5) * r * 0.45
            ln = r * length * rnd.uniform(0.7, 1.15)
            wd = r * rnd.uniform(0.55, 0.8)
            tipx = x + off * 0.6 + lean * ln + rnd.uniform(-0.3, 0.3) * r
            tipy = y - ln
            pts = [(x + off - wd, y), (x + off + wd, y), (tipx + wd * 0.1, tipy + ln * 0.4), (tipx, tipy), (tipx - wd * 0.1, tipy + ln * 0.4)]
            d.polygon(pts, fill=col + (200,))
            pts2 = [(x + off * 0.5 - wd * 0.5, y), (x + off * 0.5 + wd * 0.5, y), (x + off * 0.5 + (tipx - x) * 0.6, y - ln * 0.6)]
            dc.polygon(pts2, fill=(255, 255, 230, 230))
    out = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    out.alpha_composite(layer.filter(ImageFilter.GaussianBlur(18)))
    out.alpha_composite(layer.filter(ImageFilter.GaussianBlur(5)))
    out.alpha_composite(core.filter(ImageFilter.GaussianBlur(4)))
    return out


def teardrop(cx, by, w, h, bend):
    """A flame tongue: round at the bottom, tapering to a curved tip."""
    pts = []
    for k in range(25):
        t = k / 24.0
        y = by - h * t
        half = w * (math.sin(math.pi * min(1.0, t * 1.6 + 0.25)) if t < 0.35 else (1 - t) ** 1.3 * 1.25)
        off = bend * h * t * t
        pts.append((cx + off - half, y))
    for k in range(24, -1, -1):
        t = k / 24.0
        y = by - h * t
        half = w * (math.sin(math.pi * min(1.0, t * 1.6 + 0.25)) if t < 0.35 else (1 - t) ** 1.3 * 1.25)
        off = bend * h * t * t
        pts.append((cx + off + half, y))
    return pts


def chain_fire(seen, s, amount=1.0, seed=5, body=None):
    """Flame tongues rising off the top edge of the chain, so it reads as burning."""
    a = np.array(seen) > 128
    top = a & ~np.roll(a, 6, axis=0)
    ys, xs = np.nonzero(top)
    rnd = random.Random(seed)
    outer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    mid = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    core = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    do, dm, dc = ImageDraw.Draw(outer), ImageDraw.Draw(mid), ImageDraw.Draw(core)
    if len(xs) == 0:
        return outer
    order = np.argsort(xs)
    last = -999
    for i in order:
        x, y = int(xs[i]), int(ys[i])
        if x - last < float(os.environ.get("FLAMESTEP", "80")):
            continue
        # the topmost edge pixel in this column band
        band = (xs > x - 10) & (xs < x + 10)
        y = int(ys[band].min()) + int(os.environ.get("FLAMEDROP", "14"))
        if body is not None and body[max(0, y - 40), x]:
            continue
        h = rnd.uniform(float(os.environ.get("FLAMEHMIN", "70")), float(os.environ.get("FLAMEHMAX", "130"))) * amount
        if body is not None and os.environ.get("FLAMEFREE"):
            # only where the whole flame rises in front of open background, never over the face
            x0, x1 = max(0, x - 45), min(s, x + 45)
            if body[max(0, int(y - h)):y, x0:x1].any():
                continue
        if x > s * 0.55 and y < s * 0.62 and os.environ.get("FLAMECLEAR"):
            continue   # keep the right crown spike clear
        last = x
        w = rnd.uniform(float(os.environ.get("FLAMEWMIN", "22")), float(os.environ.get("FLAMEWMAX", "32"))) * min(1.4, amount)
        bend = rnd.uniform(-0.25, 0.25)
        tongues = [(0, 1.0, 1.0, bend)]
        if os.environ.get("FLAMECLUSTER"):
            # a main tongue with two smaller ones leaning out: a classic cartoon fire shape
            tongues = [(-0.6 * w, 0.62, 0.62, bend - 0.35), (0.6 * w, 0.55, 0.6, bend + 0.35), (0, 1.0, 1.0, bend)]
        for ox, hs, ws, bd in tongues:
            do.polygon(teardrop(x + ox, y, w * ws, h * hs, bd), fill=FLAME[0])
        for ox, hs, ws, bd in tongues:
            dm.polygon(teardrop(x + ox, y, w * ws * 0.68, h * hs * 0.72, bd), fill=FLAME[1])
        for ox, hs, ws, bd in tongues:
            dc.polygon(teardrop(x + ox, y, w * ws * 0.38, h * hs * 0.42, bd), fill=FLAME[2])
    out = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    if os.environ.get("FLAMELINE"):
        # dark edge round the fire so it reads by value, not only by hue
        edge = outer.getchannel("A").point(lambda v: 255 if v > 60 else 0).filter(ImageFilter.MaxFilter(int(os.environ["FLAMELINE"])))
        ln = Image.new("RGBA", (s, s), (40, 10, 8, 0))
        ln.putalpha(edge.filter(ImageFilter.GaussianBlur(1.5)).point(lambda v: int(v * 0.85)))
        out.alpha_composite(ln)
    out.alpha_composite(outer.filter(ImageFilter.GaussianBlur(16)))
    out.alpha_composite(outer.filter(ImageFilter.GaussianBlur(2)))
    out.alpha_composite(mid.filter(ImageFilter.GaussianBlur(2)))
    out.alpha_composite(core.filter(ImageFilter.GaussianBlur(2)))
    return out


def fire_field(seen, s, height=180, seed=11):
    """A sheet of fire rising off the chain: the chain's shape smeared upward with a wobble,
    broken into tongues by stretched noise, coloured white-hot at the root to red at the tips."""
    m = (np.array(seen.filter(ImageFilter.GaussianBlur(3))) / 255.0).astype(np.float32)
    rng = np.random.default_rng(seed)
    n = 40
    f = np.zeros_like(m)
    for k in range(1, n + 1):
        dy = int(k * height / n)
        dx = int(10 * math.sin(k * 0.45))
        sh = np.roll(np.roll(m, -dy, axis=0), dx, axis=1)
        f = np.maximum(f, sh * (1 - k / n) ** 1.1)
    # tongues: coarse noise stretched tall
    small = rng.random((s // 64 + 2, s // 14 + 2)).astype(np.float32)
    noise = np.array(Image.fromarray((small * 255).astype(np.uint8)).resize((s, s), Image.BICUBIC)) / 255.0
    f = f * (0.35 + 0.95 * noise)
    f = np.clip(f, 0, 1)
    rgba = np.zeros((s, s, 4), np.float32)
    stops = [(0.12, (200, 40, 10)), (0.3, (255, 110, 20)), (0.5, (255, 190, 50)), (0.72, (255, 245, 190))]
    a = np.zeros_like(f)
    for lo, col in stops:
        on = f > lo
        for i in range(3):
            rgba[..., i] = np.where(on, col[i], rgba[..., i])
        a = np.where(on, 1.0, a)
    rgba[..., 3] = a * 255
    img = Image.fromarray(rgba.astype(np.uint8), "RGBA").filter(ImageFilter.GaussianBlur(2.2))
    # dark edge so the fire reads by value too
    edge = img.getchannel("A").point(lambda v: 255 if v > 90 else 0).filter(ImageFilter.MaxFilter(7))
    out = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    glowl = Image.new("RGBA", (s, s), (255, 120, 30, 0))
    glowl.putalpha(edge.filter(ImageFilter.GaussianBlur(22)).point(lambda v: int(v * 0.6)))
    out.alpha_composite(glowl)
    ln = Image.new("RGBA", (s, s), (50, 12, 8, 0))
    ln.putalpha(edge.filter(ImageFilter.GaussianBlur(1.2)))
    out.alpha_composite(ln)
    out.alpha_composite(img)
    return out


def build(render, style, out, opts):
    os.makedirs(out, exist_ok=True)
    s = 1024
    ch = Image.open(render).convert("RGBA").resize((s, s), Image.LANCZOS)
    if "bonebox" in opts:
        # grey gloved fists read as rocks: turn low-saturation greys inside the boxes into bone
        arr = np.asarray(ch).astype(np.float32)
        r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]
        mx = np.maximum(np.maximum(r, g), b); mn = np.minimum(np.minimum(r, g), b)
        sat = (mx - mn) / np.maximum(mx, 1)
        yy, xx = np.mgrid[0:s, 0:s]
        box = np.zeros((s, s), bool)
        for bx in opts["bonebox"].split(";"):
            x0, y0, x1, y1 = (float(v) * s for v in bx.split(","))
            box |= (xx >= x0) & (xx <= x1) & (yy >= y0) & (yy <= y1)
        if "chain" in opts:
            box &= ~(np.array(Image.open(opts["chain"]).convert("RGBA").resize((s, s)).getchannel("A")) > 60)
        m = box & (sat < 0.22) & (arr[..., 3] > 0)
        lum = (r * 0.3 + g * 0.59 + b * 0.11) * 1.45
        for i, k in enumerate((1.0, 0.9, 0.74)):
            arr[..., i] = np.where(m, lum * k, arr[..., i])
        ch = Image.fromarray(arr.clip(0, 255).astype(np.uint8), "RGBA")
    if "robe" in opts:
        # quiet the red tunic (below a line) so it doesn't fight the hot chain: deep plum, darker
        arr = np.asarray(ch).astype(np.float32)
        r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]
        y0 = float(opts["robe"] or 0.6) * s
        rows = (np.arange(s)[:, None] >= y0)
        m = rows & (r > g * 1.7) & (r > b * 1.35) & (arr[..., 3] > 0)
        if "chain" in opts:
            m &= ~(np.array(Image.open(opts["chain"]).convert("RGBA").resize((s, s)).getchannel("A")) > 60)
        lum = r * 0.3 + g * 0.59 + b * 0.11
        arr[..., 0] = np.where(m, lum * 0.95, r)
        arr[..., 1] = np.where(m, lum * 0.45, g)
        arr[..., 2] = np.where(m, lum * 0.85, b)
        ch = Image.fromarray(arr.clip(0, 255).astype(np.uint8), "RGBA")
    fig = outlined(ch, int(opts.get("outline", 14)))
    img = backdrop(s, style, float(opts.get("cy", 0.42)), int(opts.get("rays", 14)))
    if "vig" in opts:
        # darker corners so the light skull separates from the background
        v = float(opts["vig"] or 0.55)
        yy, xx = np.mgrid[0:s, 0:s].astype(np.float32)
        r = np.clip((np.hypot(xx - s * 0.5, yy - s * 0.42) / (s * 0.72) - 0.35) / 0.65, 0, 1)
        k = 1 - v * r * r
        a = np.asarray(img).astype(np.float32)
        a[..., :3] *= k[..., None]
        img = Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")
    if "sparks" in opts:
        sc = tuple(int(v) for v in opts["sparks"].split(",")) if "," in opts.get("sparks", "") else (255, 190, 80)
        img.alpha_composite(sparks(s, sc))
    if "chainglow" in opts and "chain" in opts:
        # a hot orange haze round the chain, behind the figure (the chain burns, no flame walls)
        _o, _sg = seen_mask(opts["chain"], ch, s)
        img.alpha_composite(glow(_sg.filter(ImageFilter.MaxFilter(9)), s, ((26, 1.3, (255, 110, 30)), (60, 0.9, (255, 80, 20)))))
        rnd = random.Random(4)
        pts = np.argwhere(np.array(_sg) > 128)
        sp = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        dsp = ImageDraw.Draw(sp)
        for _ in range(int(opts["chainglow"] or 18)):
            y0, x0 = pts[rnd.randrange(len(pts))]
            y0 -= rnd.uniform(30, 160)
            r = rnd.uniform(6, 12)
            dsp.ellipse((x0 - r, y0 - r, x0 + r, y0 + r), fill=(255, 200, 90, 255))
        img.alpha_composite(sp.filter(ImageFilter.GaussianBlur(7)))
        img.alpha_composite(sp.filter(ImageFilter.GaussianBlur(1.5)))
    if "firefield" in opts and "chain" in opts:
        _o, _seen = seen_mask(opts["chain"], ch, s)
        img.alpha_composite(fire_field(_seen, s, float(opts["firefield"] or 180)))
    img.alpha_composite(fig)
    if "chain" in opts:
        only, seen = seen_mask(opts["chain"], ch, s)
        if "chainfire" in opts:
            body = (np.array(ch.getchannel("A")) > 128) & ~(np.array(seen) > 128)
            fire = chain_fire(seen, s, float(opts.get("chainfire") or 1.0), body=body)
            if not os.environ.get("FLAMEFRONT"):
                img.alpha_composite(fire)
        img.alpha_composite(glow(seen, s, ((6, 0.9, (255, 200, 90)), (22, 0.8, (255, 120, 40)))))
        if "chainline" in opts:
            # a dark line round the chain so it stays apart from the flames and the crown
            line = Image.new("RGBA", (s, s), OUTLINE + (0,))
            grown = seen.filter(ImageFilter.MaxFilter(int(opts["chainline"] or 9)))
            # only where the chain meets background or flames, never over the face it crosses
            fig_a = ch.getchannel("A").point(lambda v: 255 if v > 128 else 0)
            body_m = ImageChops.subtract(fig_a, seen).filter(ImageFilter.MaxFilter(3))
            line.putalpha(ImageChops.subtract(grown, body_m).filter(ImageFilter.GaussianBlur(1.2)))
            img.alpha_composite(line)
        crisp = ch.copy()
        crisp.putalpha(seen)
        img.alpha_composite(crisp)
        if "heat" in opts:
            # the links glow from inside: hottest at the King's jaw, cooling toward the ends
            core = seen.filter(ImageFilter.MinFilter(7)).filter(ImageFilter.GaussianBlur(4))
            yy, xx = np.mgrid[0:s, 0:s].astype(np.float32)
            fall = np.zeros((s, s), np.float32)
            for hp in opts["heat"].split(";"):
                hx, hy = (float(v) for v in hp.split(","))
                d = np.hypot(xx - hx * s, yy - hy * s) / s
                fall = np.maximum(fall, np.clip(1.0 - d / float(os.environ.get("HEATR", "0.6")), float(os.environ.get("HEATMIN", "0.25")), 1.0))
            amt = (np.array(core) / 255.0) * fall * 0.85
            hot = Image.new("RGBA", (s, s), (255, 120, 30, 0))
            hot.putalpha(Image.fromarray((amt * 255).astype(np.uint8)))
            img.alpha_composite(hot)
            hot2 = Image.new("RGBA", (s, s), (255, 220, 120, 0))
            hot2.putalpha(Image.fromarray((np.clip(amt - 0.45, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3)))
            img.alpha_composite(hot2)
            if "heatcore" in opts:
                # white-hot where the heat is strongest
                hot3 = Image.new("RGBA", (s, s), (255, 250, 215, 0))
                hot3.putalpha(Image.fromarray((np.clip((amt - 0.62) * 3.2, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2)))
                img.alpha_composite(hot3)
        if "embers" in opts:
            # ember cracks: short hot strokes inside the links, away from their edges
            core = seen.filter(ImageFilter.MinFilter(15))
            rnd = random.Random(21)
            cr = Image.new("L", (s, s), 0)
            dcr = ImageDraw.Draw(cr)
            pts = np.argwhere(np.array(core) > 128)
            if len(pts):
                for _ in range(int(opts["embers"] or 60)):
                    y0, x0 = pts[rnd.randrange(len(pts))]
                    ang = rnd.uniform(0, math.pi)
                    ln = rnd.uniform(8, 22)
                    dcr.line((x0, y0, x0 + math.cos(ang) * ln, y0 + math.sin(ang) * ln), fill=255, width=4)
            cr = ImageChops.multiply(cr, core)
            for col, rad in (((255, 90, 20), 6), ((255, 170, 60), 2), ((255, 240, 180), 0)):
                g = Image.new("RGBA", (s, s), col + (0,))
                g.putalpha(cr.filter(ImageFilter.GaussianBlur(rad)) if rad else cr.filter(ImageFilter.MinFilter(3)))
                img.alpha_composite(g)
        if "chainfire" in opts and os.environ.get("FLAMEFRONT"):
            img.alpha_composite(fire)   # flames lick up in front of the links' top edge
        if "hotseams" in opts:
            # red-hot rims on dark iron: a glowing band just inside every edge of the chain
            # drop thin slivers (chain bits peeking between teeth) so no orange smear on the mouth
            solid = seen.filter(ImageFilter.MinFilter(9)).filter(ImageFilter.MaxFilter(9))
            inner = solid.filter(ImageFilter.MinFilter(int(opts["hotseams"] or 9)))
            band = ImageChops.subtract(solid, inner).filter(ImageFilter.GaussianBlur(2.5))
            band = ImageChops.multiply(band, solid)
            for col, k in (((255, 90, 20), 1.0), ((255, 200, 80), 0.7)):
                g = Image.new("RGBA", (s, s), col + (0,))
                g.putalpha(band.point(lambda v, k=k: min(255, int(v * k))))
                img.alpha_composite(g)
                band = band.filter(ImageFilter.MinFilter(3))
    if "tipglow" in opts:
        # white-hot torn ends: a hot bloom on each tip of the broken links (env TIPR radius px)
        tr = float(os.environ.get("TIPR", "16"))
        lay = Image.new("L", (s, s), 0)
        dl = ImageDraw.Draw(lay)
        for tp in opts["tipglow"].split(";"):
            tx, ty = (float(v) * s for v in tp.split(","))
            dl.ellipse((tx - tr, ty - tr, tx + tr, ty + tr), fill=255)
        img.alpha_composite(glow(lay, s, ((tr * 0.8, 2.0, (255, 150, 40)), (tr * 2.2, 1.2, (255, 100, 20)))))
        core_ = Image.new("RGBA", (s, s), (255, 250, 225, 0))
        core_.putalpha(lay.filter(ImageFilter.GaussianBlur(tr * 0.35)))
        img.alpha_composite(core_)
        img.alpha_composite(core_)
    if "eyes" in opts:
        ecol = tuple(int(v) for v in opts.get("eyecol", "255,230,90").split(","))
        only, seen = seen_mask(opts["eyes"], ch, s)
        if "flames" in opts:
            img.alpha_composite(flames(s, blobs(seen), ecol, float(opts.get("lean", 0.0)), float(opts.get("flen", 3.2))))
        img.alpha_composite(glow(seen, s, ((8, 3.0, (255, 255, 235)), (20, 2.2, ecol), (50, 1.2, ecol))))
        crisp = only.copy()
        crisp.putalpha(seen)
        img.alpha_composite(crisp)
        hot = Image.new("RGBA", (s, s), (255, 255, 245, 0))
        hot.putalpha(seen.filter(ImageFilter.MinFilter(9)).filter(ImageFilter.GaussianBlur(3)))
        img.alpha_composite(hot)
    if "cracks" in opts:
        # glowing cracks on the skull: jagged lines, dark edge, hot core (start x,y ; angle ; length in 0-1)
        rnd = random.Random(17)
        lay_d = Image.new("L", (s, s), 0); lay_h = Image.new("L", (s, s), 0)
        dd = ImageDraw.Draw(lay_d); dh = ImageDraw.Draw(lay_h)
        for cr in opts["cracks"].split(";"):
            f = [float(v) for v in cr.split(",")]
            x, y, ang, ln = f[0] * s, f[1] * s, math.radians(f[2]), f[3] * s
            pts = [(x, y)]
            seg = 6
            for i in range(seg):
                a2 = ang + rnd.uniform(-0.7, 0.7)
                x += math.cos(a2) * ln / seg; y += math.sin(a2) * ln / seg
                pts.append((x, y))
            dd.line(pts, fill=255, width=int(s * 0.016 * float(os.environ.get("CRACKW", "1"))), joint="curve")
            dh.line(pts, fill=255, width=int(s * 0.006 * float(os.environ.get("CRACKW", "1"))), joint="curve")
            # a short branch
            bx, by = pts[seg // 2]
            dd.line((bx, by, bx + math.cos(ang + 1.0) * ln * 0.3, by + math.sin(ang + 1.0) * ln * 0.3), fill=255, width=int(s * 0.012))
            dh.line((bx, by, bx + math.cos(ang + 1.0) * ln * 0.3, by + math.sin(ang + 1.0) * ln * 0.3), fill=255, width=int(s * 0.004))
        body = ch.getchannel("A").point(lambda v: 255 if v > 200 else 0).filter(ImageFilter.MinFilter(9))
        lay_d = ImageChops.multiply(lay_d, body); lay_h = ImageChops.multiply(lay_h, body)
        dk = Image.new("RGBA", (s, s), (30, 10, 10, 0)); dk.putalpha(lay_d.filter(ImageFilter.GaussianBlur(1)))
        img.alpha_composite(dk)
        img.alpha_composite(glow(lay_h, s, ((5, 1.4, (255, 120, 30)), (14, 0.7, (255, 80, 20)))))
        hc = Image.new("RGBA", (s, s), (255, 220, 120, 0)); hc.putalpha(lay_h)
        img.alpha_composite(hc)
    if "mouthglow" in opts:
        # a fiery glow deep inside the open mouth (box x0,y0,x1,y1 in 0-1)
        x0, y0, x1, y1 = (float(v) * s for v in opts["mouthglow"].split(","))
        lum = np.asarray(ch.convert("L")).astype(np.float32)
        al = np.asarray(ch.getchannel("A")) > 200
        yy, xx = np.mgrid[0:s, 0:s]
        m = (lum < 40) & al & (xx >= x0) & (xx <= x1) & (yy >= y0) & (yy <= y1)
        mm = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(5))
        inner = mm.filter(ImageFilter.GaussianBlur(14))
        g = Image.new("RGBA", (s, s), (255, 110, 30, 0))
        g.putalpha(ImageChops.multiply(inner.point(lambda v: min(255, v * 2)), mm.filter(ImageFilter.MaxFilter(3))))
        img.alpha_composite(g)
        g2 = Image.new("RGBA", (s, s), (255, 220, 120, 0))
        g2.putalpha(ImageChops.multiply(mm.filter(ImageFilter.MinFilter(15)).filter(ImageFilter.GaussianBlur(10)), mm))
        img.alpha_composite(g2)
    if "smoke" in opts:
        # soft smoke curling up from hot points
        rnd = random.Random(9)
        sm = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        dsm = ImageDraw.Draw(sm)
        for sp_ in opts["smoke"].split(";"):
            sx, sy = (float(v) * s for v in sp_.split(","))
            for i in range(14):
                t = i / 13.0
                x = sx + math.sin(t * 5.0 + rnd.uniform(-0.4, 0.4)) * 40 * t + rnd.uniform(-10, 10)
                y = sy - t * 260
                r = 22 + t * 60
                dsm.ellipse((x - r, y - r, x + r, y + r), fill=(70, 60, 70, int(110 * (1 - t) ** 1.2)))
        img.alpha_composite(sm.filter(ImageFilter.GaussianBlur(18)))
    if "snap" in opts:
        # spark bursts where a chain snaps: bright streaks flying outward
        rnd = random.Random(13)
        lay = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        dl = ImageDraw.Draw(lay)
        for sp_ in opts["snap"].split(";"):
            sx, sy = (float(v) * s for v in sp_.split(","))
            if os.environ.get("SNAPSTYLE") == "shard":
                # chunky cartoon burst: tapered shards in 3 tones with an ink outline
                L = float(os.environ.get("SNAPL", "1")) * s
                angs = [0, 180, 35, 145, 215, 325, 90, 270, 60, 120, 240, 300]
                lens = [0.17, 0.17, 0.11, 0.11, 0.1, 0.1, 0.08, 0.07, 0.06, 0.06, 0.06, 0.06]
                for layer_, (scale_, col_) in enumerate(((1.25, OUTLINE + (255,)), (1.0, (255, 120, 30, 255)), (0.62, (255, 215, 90, 255)), (0.3, (255, 255, 235, 255)))):
                    for a_, l_ in zip(angs, lens):
                        a_ = math.radians(a_ + rnd.uniform(-8, 8) * (layer_ == 0) * 0)
                        r1 = l_ * L * (scale_ if scale_ < 1.1 else 1.0) + (0.012 * s if scale_ > 1.1 else 0)
                        hw = float(os.environ.get("SNAPHW", "0.022")) * s * min(scale_, 1.25) * (l_ / 0.17) ** 0.5
                        nx, ny = -math.sin(a_), math.cos(a_)
                        dl.polygon([(sx + nx * hw, sy + ny * hw), (sx + math.cos(a_) * r1, sy + math.sin(a_) * r1), (sx - nx * hw, sy - ny * hw)], fill=col_)
                    cr_ = 0.03 * s * scale_
                    dl.ellipse((sx - cr_, sy - cr_, sx + cr_, sy + cr_), fill=col_)
                continue
            for _ in range(int(os.environ.get("SNAPN", "16"))):
                ang = rnd.uniform(0, 2 * math.pi)
                r0 = rnd.uniform(10, 30)
                r1 = r0 + rnd.uniform(40, 130) * float(os.environ.get("SNAPL", "1"))
                w = int(rnd.choice((4, 5, 6)) * float(os.environ.get("SNAPW", "1")))
                dl.line((sx + math.cos(ang) * r0, sy + math.sin(ang) * r0, sx + math.cos(ang) * r1, sy + math.sin(ang) * r1), fill=(255, 210, 110, 255), width=w)
            cr_ = float(os.environ.get("SNAPCORE", "26"))  # streak style core
            dl.ellipse((sx - cr_, sy - cr_, sx + cr_, sy + cr_), fill=(255, 245, 210, 255))
        img.alpha_composite(lay.filter(ImageFilter.GaussianBlur(10)).point(lambda v: v) if False else glow(lay.getchannel("A"), s, ((10, 1.6, (255, 140, 40)), (30, 1.0, (255, 90, 20)))))
        img.alpha_composite(lay)
    if "bigembers" in opts:
        # a few big glowing embers lifting off the hot part of the chain (no fine sparks)
        n = int(opts["bigembers"].split("@")[0] or 9)
        rnd = random.Random(5)
        lay = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        dl = ImageDraw.Draw(lay)
        src = []
        if "chain" in opts and "heat" in opts:
            _o, _sg = seen_mask(opts["chain"], ch, s)
            pts = np.argwhere(np.array(_sg) > 128)
            hs = [tuple(float(v) * s for v in hp.split(",")) for hp in opts["heat"].split(";")]
            rad = float(os.environ.get("EMBR", "0.22")) * s
            src = [p for p in pts[:: max(1, len(pts) // 4000)] if min(math.hypot(p[1] - hx, p[0] - hy) for hx, hy in hs) < rad]
        body = np.array(ch.getchannel("A")) > 128
        tries = 0
        while n > 0 and src and tries < 2000:
            tries += 1
            y0, x0 = src[rnd.randrange(len(src))]
            x = x0 + rnd.uniform(-50, 50)
            y = y0 - rnd.uniform(30, 150)
            if not (0 <= int(y) < s and 0 <= int(x) < s) or body[int(y), int(x)] and "embersover" not in opts:
                continue
            r = rnd.uniform(6, 11)
            dl.ellipse((x - r, y - r, x + r, y + r), fill=(255, 225, 140, 255))
            n -= 1
        img.alpha_composite(glow(lay.getchannel("A"), s, ((12, 1.4, (255, 130, 30)), (26, 0.8, (255, 90, 20)))))
        img.alpha_composite(lay)
    vign = Image.new("L", (s, s), 0)
    ImageDraw.Draw(vign).rectangle((0, 0, s - 1, s - 1), outline=255, width=6)
    vign = vign.filter(ImageFilter.GaussianBlur(30)).point(lambda v: int(v * 0.55))
    img = Image.composite(Image.new("RGBA", (s, s), (10, 4, 14, 255)), img, vign)
    rgb = img.convert("RGB")
    rgb.save(os.path.join(out, "icon-1024.png"))
    rgb.resize((512, 512), Image.LANCZOS).save(os.path.join(out, "icon-512.png"))
    rgb.resize((192, 192), Image.LANCZOS).save(os.path.join(out, "icon-192.png"))
    a = 432
    inner = 288
    fg = Image.new("RGBA", (a, a), (0, 0, 0, 0))
    fg.alpha_composite(img.resize((inner, inner), Image.LANCZOS), ((a - inner) // 2, (a - inner) // 2))
    fg.save(os.path.join(out, "adaptive-fg-432.png"))
    Image.new("RGB", (a, a), STYLES[style][2]).save(os.path.join(out, "adaptive-bg-432.png"))
    # themed icon: the figure's shape with the eyes and the open mouth cut out
    shape = fig.getchannel("A").point(lambda v: 255 if v > 128 else 0)
    holes = Image.new("L", (s, s), 0)
    if "eyes" in opts:
        holes = ImageChops.lighter(holes, seen_mask(opts["eyes"], ch, s)[1].filter(ImageFilter.MaxFilter(9)))
    lum = ch.convert("L")
    mouth = ImageChops.multiply(lum.point(lambda v: 255 if v < 26 else 0), ch.getchannel("A").point(lambda v: 255 if v > 200 else 0))
    holes = ImageChops.lighter(holes, mouth.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.MaxFilter(7)))
    shape = ImageChops.subtract(shape, holes)
    mono = Image.new("RGBA", (a, a), (0, 0, 0, 0))
    m = 264
    shape = shape.resize((m, m), Image.LANCZOS).point(lambda v: 255 if v > 128 else 0)
    white = Image.new("RGBA", (m, m), (255, 255, 255, 255))
    white.putalpha(shape)
    mono.alpha_composite(white, ((a - m) // 2, (a - m) // 2))
    mono.save(os.path.join(out, "adaptive-mono-432.png"))


if __name__ == "__main__":
    opts = {}
    for x in sys.argv[4:]:
        k, _, v = x.partition("=")
        opts[k] = v
    build(sys.argv[1], sys.argv[2], sys.argv[3], opts)
