"""Art overhaul polish pass for a sculpt's colour texture (Jesse, Dec 1: "a little visual
improvements, just so it looks better").
usage: python3 polish_tex.py NAME ORIGINAL_DIFFUSE FOES_DIR   (settings: polish.json[NAME])
- cleans the AI speckle and blotches (edge-keeping blur), then sharpens the real edges
- more colour and contrast, so the sculpt reads like the game's painted art
- a glow map <name>_glow.webp: spots of one colour family ("hue": [hmin,hmax,smin,vmin] in
  OpenCV HSV, never areas over "area" of the texture) and hand-placed "spots" [x,y,r,"#rrggbb"]
  (x, y, r on a 1024 picture of the texture), e.g. the eyes."""
import sys, os, json, cv2, numpy as np
name, src, outdir = sys.argv[1:4]
C = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "polish.json"))).get(name, {})
im = cv2.imread(src, cv2.IMREAD_COLOR)
a = im
for _ in range(C.get("clean", 2)):
    a = cv2.bilateralFilter(a, 9, 28, 6)
blur = cv2.GaussianBlur(a, (0, 0), 2.0)
a = cv2.addWeighted(a, 1.7, blur, -0.7, 0)
hsv = cv2.cvtColor(a, cv2.COLOR_BGR2HSV).astype(np.float32)
for hmin, hmax, newh, vmax in C.get("recolor", []):   # OpenCV hue 0-180; only darker than vmax
    hh = hsv[..., 0]
    sel = (((hh >= hmin) & (hh <= hmax)) if hmin <= hmax else ((hh >= hmin) | (hh <= hmax))) & (hsv[..., 1] > C.get("recolor_smin", 50)) & (hsv[..., 2] < vmax)
    hsv[..., 0] = np.where(sel, newh, hh)
hsv[..., 1] = np.clip(hsv[..., 1] * C.get("sat", 1.2), 0, 255)
v = hsv[..., 2] / 255.0
v = np.clip(0.5 + (v - 0.5) * C.get("contrast", 1.15) + C.get("bright", 0.0), 0, 1)
hsv[..., 2] = v * 255
a = cv2.cvtColor(hsv.astype(np.uint8), cv2.COLOR_HSV2BGR)
cv2.imwrite(os.path.join(outdir, "%s_%s_diffuse.webp" % (name, name)), a, [cv2.IMWRITE_WEBP_QUALITY, 92])
keep = np.zeros(a.shape[:2], np.float32)
g = np.zeros(a.shape, np.float32)
if "hue" in C:
    hmin, hmax, smin, vmin = C["hue"]
    L = cv2.cvtColor(a, cv2.COLOR_BGR2HSV).astype(np.float32)
    h, sat, val = L[..., 0], L[..., 1], L[..., 2]
    hue_ok = ((h >= hmin) & (h <= hmax)) if hmin <= hmax else ((h >= hmin) | (h <= hmax))
    m = (hue_ok & (sat >= smin) & (val >= vmin)).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(m, 8)
    lim = m.size * C.get("area", 0.004)
    for k in range(1, n):
        if 8 < st[k, cv2.CC_STAT_AREA] < lim:
            keep[lab == k] = 1
    keep = cv2.GaussianBlur(keep, (0, 0), 1.2)
    g = a.astype(np.float32) * keep[..., None]
sc = a.shape[1] / 1024.0
for x, y, r, col in C.get("spots", []):
    bgr = [int(col[5:7], 16), int(col[3:5], 16), int(col[1:3], 16)]
    spot = np.zeros(a.shape[:2], np.float32)
    cv2.circle(spot, (int(x * sc), int(y * sc)), int(r * sc), 1.0, -1)
    spot = cv2.GaussianBlur(spot, (0, 0), r * sc * 0.35)
    g = np.maximum(g, spot[..., None] * np.array(bgr, np.float32))
if "hue" in C or "spots" in C:
    cv2.imwrite(os.path.join(outdir, "%s_glow.webp" % name), g.clip(0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 90])
print(name, "polished", "glow" if ("hue" in C or "spots" in C) else "")
