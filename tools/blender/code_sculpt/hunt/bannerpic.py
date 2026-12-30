# bannerpic.py OUT.webp : the green hunting banner of the Bone Tavern (scripts/tavern_hunt.gd), painted with PIL
import sys, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
W, H, S = 256, 448, 4
random.seed(4); rng = np.random.default_rng(4)
gold = Image.new('L', (W * S, H * S), 0); g = ImageDraw.Draw(gold)
def stroke(pts, r0, r1):
    n = 60
    for i in range(n + 1):
        t = i / n; k = len(pts) - 1; q = pts
        x = sum(math.comb(k, j) * t**j * (1 - t)**(k - j) * q[j][0] for j in range(k + 1))
        y = sum(math.comb(k, j) * t**j * (1 - t)**(k - j) * q[j][1] for j in range(k + 1))
        r = (r0 + (r1 - r0) * t) * S
        g.ellipse((x * S - r, y * S - r, x * S + r, y * S + r), fill=255)
cx = 128
for s in (-1, 1):
    X = lambda x: cx + s * x
    stroke([(X(13), 196), (X(30), 172), (X(82), 176), (X(74), 108)], 6.5, 3)
    stroke([(X(26), 184), (X(16), 160), (X(24), 146), (X(20), 128)], 4.6, 1.8)
    stroke([(X(52), 168), (X(46), 146), (X(54), 132), (X(50), 104)], 4.6, 1.8)
    stroke([(X(70), 146), (X(88), 138), (X(96), 128), (X(98), 104)], 4.2, 1.6)
    stroke([(X(22), 214), (X(38), 204), (X(46), 206), (X(54), 214)], 5.5, 2)      # ears
# the skull: brow, muzzle
g.polygon([(c[0] * S, c[1] * S) for c in [(102, 200), (112, 190), (144, 190), (154, 200), (152, 224), (142, 244), (139, 274), (133, 284), (123, 284), (117, 274), (114, 244), (104, 224)]], fill=255)
for s in (-1, 1):
    x = cx + s * 14; g.polygon([((x + s * 7) * S, 212 * S), ((x - s * 6) * S, 219 * S), ((x + s * 3) * S, 226 * S)], fill=0)
    g.ellipse(((cx + s * 5 - 2) * S, 268 * S, (cx + s * 5 + 2) * S, 276 * S), fill=0)
def leaf(x, y, a, r):
    P = []
    for i in range(24):
        t = i / 23; w = math.sin(t * math.pi)**.8 * .36 * r * (1 + .12 * math.sin(t * 22)); P.append((t * r, w))
    P = P + [(p[0], -p[1]) for p in reversed(P)]
    c, s = math.cos(a), math.sin(a)
    g.polygon([((x + p[0] * c - p[1] * s) * S, (y + p[0] * s + p[1] * c) * S) for p in P], fill=255)
    g.line((x * S, y * S, (x + r * .85 * c) * S, (y + r * .85 * s) * S), fill=0, width=2 * S)
# two sprigs under it, a leaf border down both sides
for s in (-1, 1):
    for i in range(5):
        t = i / 4; x = cx + s * (12 + 62 * t); y = 338 - 34 * t * t
        leaf(x, y, math.atan2(-.9, s * .6), 24); leaf(x, y, math.atan2(.5, s * 1.0), 22)
    for y in range(40, 400, 30): leaf(cx + s * 114, y + 12, -math.pi / 2 - s * .55, 24)
g.rectangle((0, 14 * S, W * S, 20 * S), fill=255); g.rectangle((0, 26 * S, W * S, 29 * S), fill=255)
for s in (0, 1):   # the edge of its two tails
    for d, w in ((0, 9),):
        g.line([(0 if s == 0 else W * S, (H - 6) * S), (cx * S, (H - 76) * S)], fill=255, width=w * S)
for x in (3, W - 4): g.line((x * S, 0, x * S, H * S), fill=255, width=6 * S)
m = np.asarray(gold.resize((W, H), Image.LANCZOS), dtype=float) / 255
yy, xx = np.mgrid[0:H, 0:W]
cloth = np.zeros((H, W, 3)); base = np.array([30, 78, 34.])
fold = 1 + .10 * np.sin(xx / W * math.pi * 5 + .6) + .04 * np.sin(yy / 60 + xx / 40)
weave = 1 + .05 * ((xx + yy) % 3 == 0) - .04 * ((xx - yy) % 4 == 0) + .03 * rng.standard_normal((H, W))
cloth[:] = base; cloth *= (fold * weave * (1.08 - .3 * yy / H))[..., None]
au = np.array([226, 168, 62.]) * (fold * (1.05 - .15 * yy / H) + .05 * rng.standard_normal((H, W)))[..., None]
sh = np.asarray(Image.fromarray((m * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(2.5)), dtype=float) / 255
sh = np.roll(np.roll(sh, 2, 0), 1, 1)
out = cloth * (1 - .5 * sh)[..., None]; out = out * (1 - m[..., None]) + au * m[..., None]
Image.fromarray(np.clip(out, 0, 255).astype('uint8')).save(sys.argv[1], quality=90, method=6)
