"""Round-2 Archero 2 review fix 4 (Dec 10 2026, "keep pink for danger only: recolour pink
crystals, mushrooms and pink enemy parts"): turns the pink and magenta of a sculpted foe's
painted textures (its colour map and its glow map) to another hue, so the only hot pink in
a fight is a warning (ShotLook.DANGER, Color(1.0, 0.12, 0.38)).

    python3 tools/art/unpink.py            # every foe in JOBS, in place (git keeps the old ones)

Each pixel whose hue lies in a job's band (with a soft edge) and has some colour turns to the
job's hue; its lightness and most of its colour stay, so the painting's shading is kept.
"""
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
FOES = os.path.join(HERE, "..", "..", "art", "original", "foes")

# foe: (band from, band to, new hue, saturation kept). Hues in degrees.
JOBS = {
    "skeleton_mage": (296, 356, 268, 0.9),   # magenta robes -> violet (as the Lich)
    "sporemother": (290, 356, 264, 0.8),     # bubblegum pink -> violet
    "sporeling": (290, 356, 264, 0.8),
    "elite_fury": (296, 356, 8, 1.0),        # the pink crystal blade -> its own crimson-ember
    "elite_split": (296, 356, 46, 0.95),     # magenta -> its tag's yellow
    "geode_guard": (270, 356, 248, 0.9),     # pink-purple amethyst -> blue-violet
    "lich": (298, 356, 274, 0.9),            # its orchid glow and trims -> its own violet
    "page_wraith": (300, 356, 276, 0.85),    # rose ribbons and page edges -> violet ink
}
FEATHER = 14.0


def rgb_to_hsv(a):
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    mx = a.max(-1)
    mn = a.min(-1)
    d = mx - mn
    h = np.zeros_like(mx)
    m = d > 1e-6
    rr = m & (mx == r)
    gg = m & (mx == g) & ~rr
    bb = m & ~rr & ~gg
    h[rr] = ((g - b)[rr] / d[rr]) % 6
    h[gg] = (b - r)[gg] / d[gg] + 2
    h[bb] = (r - g)[bb] / d[bb] + 4
    h = h * 60.0
    s = np.where(mx > 1e-6, d / np.maximum(mx, 1e-6), 0)
    return h, s, mx


def hsv_to_rgb(h, s, v):
    h = (h % 360.0) / 60.0
    i = np.floor(h).astype(int) % 6
    f = h - np.floor(h)
    p = v * (1 - s)
    q = v * (1 - s * f)
    t = v * (1 - s * (1 - f))
    out = np.zeros(h.shape + (3,))
    for k, (a, b, c) in enumerate([(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)]):
        m = i == k
        out[..., 0][m] = a[m]
        out[..., 1][m] = b[m]
        out[..., 2][m] = c[m]
    return out


def smooth(x):
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3 - 2 * x)


def unpink(path, lo, hi, to, keep):
    im = Image.open(path)
    alpha = im.getchannel("A") if im.mode in ("RGBA", "LA") else None
    a = np.asarray(im.convert("RGB")).astype(np.float64) / 255.0
    h, s, v = rgb_to_hsv(a)
    w = smooth((h - lo) / FEATHER + 1.0) * smooth((hi - h) / FEATHER + 1.0)
    w = np.where((h >= lo - FEATHER) & (h <= hi + FEATHER), w, 0.0)
    w *= smooth((s - 0.12) / 0.2)
    # the shortest way round the colour wheel from h to `to`
    dh = ((to - h + 540.0) % 360.0) - 180.0
    nh = h + dh * w
    ns = s * (1.0 - w * (1.0 - keep))
    if float(w.max()) < 0.02:
        return 0.0   # (nothing pink: the file is left as it is)
    out = hsv_to_rgb(nh, ns, v)
    img = Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB")
    if alpha is not None:
        img.putalpha(alpha)
    img.save(path, "WEBP", quality=92, method=6)
    return float((w > 0.5).mean())


def main():
    only = sys.argv[1:]
    for foe, (lo, hi, to, keep) in JOBS.items():
        if only and foe not in only:
            continue
        for name in ("%s_%s_diffuse.webp" % (foe, foe), "%s_glow.webp" % foe):
            p = os.path.join(FOES, name)
            if os.path.exists(p):
                print("%-40s %.1f%% turned" % (name, 100 * unpink(p, lo, hi, to, keep)))


if __name__ == "__main__":
    main()
