"""Version 578 (12-critic review of 567, fix 6, "elites read as one-colour static"): glow maps
for the five elite sculpts, so each elite's own parts glow (the Burst's fuses and goggles,
the Fury's ember eyes and cracks, the Mender's green runes and lantern, the Splitter's pink
seam, the Warded's ice runes) instead of a wash of one colour over the whole body.
usage: python3 tools/blender/elite_glow.py   (from the repo root; writes art/original/foes/elite_*_glow.webp)
Each entry: OpenCV HSV hue range [hmin, hmax] (0-180, wraps when hmin > hmax), lowest
saturation and value, and the largest patch kept (share of the texture), so whole cloaks
or plates of that colour stay unlit."""
import cv2, numpy as np, os

FOES = "art/original/foes"
GLOW = {
    "burst": [10, 26, 150, 205, 0.006],
    "fury": [4, 20, 140, 190, 0.006],
    "mender": [45, 80, 110, 160, 0.008],
    "split": [150, 172, 150, 215, 0.004],
    "ward": [84, 104, 90, 225, 0.01],
}

for k, (hmin, hmax, smin, vmin, area) in GLOW.items():
    src = os.path.join(FOES, "elite_%s_elite_%s_diffuse.webp" % (k, k))
    a = cv2.imread(src, cv2.IMREAD_COLOR)
    hsv = cv2.cvtColor(a, cv2.COLOR_BGR2HSV)
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    hue_ok = ((h >= hmin) & (h <= hmax)) if hmin <= hmax else ((h >= hmin) | (h <= hmax))
    m = (hue_ok & (s >= smin) & (v >= vmin)).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(m, 8)
    keep = np.zeros(m.shape, np.float32)
    lim = m.size * area
    for i in range(1, n):
        if 6 < st[i, cv2.CC_STAT_AREA] < lim:
            keep[lab == i] = 1.0
    keep = cv2.GaussianBlur(keep, (0, 0), 1.2)[..., None]
    g = (a.astype(np.float32) * 1.15 * keep).clip(0, 255).astype(np.uint8)
    out = os.path.join(FOES, "elite_%s_glow.webp" % k)
    cv2.imwrite(out, g, [cv2.IMWRITE_WEBP_QUALITY, 90])
    print(k, "glow share %.4f" % float((keep > 0.3).mean()))
