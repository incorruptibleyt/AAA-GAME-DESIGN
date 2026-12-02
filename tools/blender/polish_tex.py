"""Art overhaul polish pass for a sculpt's colour texture (Jesse, Dec 1: "a little visual
improvements, just so it looks better").
usage: python3 polish_tex.py NAME ORIGINAL_DIFFUSE FOES_DIR   (settings: polish.json[NAME])
- cleans the AI speckle and blotches (edge-keeping blur), then sharpens the real edges
- more colour and contrast, so the sculpt reads like the game's painted art
- a glow map <name>_glow.webp: spots of one colour family ("hue": [hmin,hmax,smin,vmin] in
  OpenCV HSV, never areas over "area" of the texture) and hand-placed "spots" [x,y,r,"#rrggbb"]
  (x, y, r on a 1024 picture of the texture), e.g. the eyes.
- "paint" [x,y,r,"#rrggbb",amount]: soft circles pulling the colour towards a tone."""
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
# "rock": [darkness, keep_v, keep_s]: everything but the hot parts (value over keep_v and
# saturation over keep_s) becomes dark cooled rock, and the old patch edges become thin
# glowing lava cracks (critic review: the Colossus read as brown camouflage).
cracks = None
if "rock" in C:
    dk, kv, ks = C["rock"]
    H = cv2.cvtColor(a, cv2.COLOR_BGR2HSV)
    hot = ((H[..., 2] > kv) & (H[..., 1] > ks)).astype(np.float32)
    hot = cv2.GaussianBlur(hot, (0, 0), 1.5)[..., None]
    gray = a.astype(np.float32).mean(2, keepdims=True)
    rock = np.clip(gray * dk * np.array([0.92, 0.95, 1.08]) + 8, 0, 255)   # cool charcoal (BGR)
    e = cv2.Canny(cv2.GaussianBlur(H[..., 2], (0, 0), 1.6), 40, 90)
    e = cv2.dilate(e, np.ones((2, 2), np.uint8)).astype(np.float32) / 255.0
    cracks = cv2.GaussianBlur(e, (0, 0), 0.8) * (1 - hot[..., 0])
    lava = np.array([40, 120, 255], np.float32)
    a = (a * hot + rock * (1 - hot)).astype(np.float32)
    a = (a * (1 - cracks[..., None] * 0.85) + lava * cracks[..., None] * 0.85).clip(0, 255).astype(np.uint8)
# "paint": [x, y, r, "#rrggbb", amount] soft circles that pull the colour towards a tone,
# keeping the light and dark of the painting (critic review: a pale bone face, etc.)
for x, y, r, col, amt in C.get("paint", []):
    s1 = a.shape[1] / 1024.0
    tone = np.array([int(col[5:7], 16), int(col[3:5], 16), int(col[1:3], 16)], np.float32)
    mk = np.zeros(a.shape[:2], np.float32)
    cv2.circle(mk, (int(x * s1), int(y * s1)), int(r * s1), 1.0, -1)
    mk = cv2.GaussianBlur(mk, (0, 0), r * s1 * 0.3)[..., None] * amt
    lum = a.astype(np.float32).mean(2, keepdims=True) / 160.0
    a = (a * (1 - mk) + np.clip(tone * lum, 0, 255) * mk).astype(np.uint8)
# "mask_tint": [[mask png in tools/blender, "#rrggbb", amount]]: pull the pieces a UV mask
# covers towards a tone, keeping light and dark (isl uvmask.py makes the masks from the
# sculpt's pieces, e.g. the Frost Wraith's white staff turned ice blue).
for mf, col, amt in C.get("mask_tint", []):
    mk = cv2.imread(os.path.join(os.path.dirname(os.path.abspath(__file__)), mf), cv2.IMREAD_GRAYSCALE)
    mk = cv2.dilate(cv2.resize(mk, (a.shape[1], a.shape[0])), np.ones((5, 5), np.uint8))
    mk = cv2.GaussianBlur(mk.astype(np.float32) / 255.0, (0, 0), 1.5)[..., None] * amt
    tone = np.array([int(col[5:7], 16), int(col[3:5], 16), int(col[1:3], 16)], np.float32)
    lum = a.astype(np.float32).mean(2, keepdims=True) / 200.0
    a = (a * (1 - mk) + np.clip(tone * lum, 0, 255) * mk).astype(np.uint8)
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
if cracks is not None:
    g = np.maximum(g, cracks[..., None] * np.array([30, 110, 255], np.float32))
if "hue" in C or "spots" in C or cracks is not None:
    cv2.imwrite(os.path.join(outdir, "%s_glow.webp" % name), g.clip(0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 90])
print(name, "polished", "glow" if ("hue" in C or "spots" in C) else "")
