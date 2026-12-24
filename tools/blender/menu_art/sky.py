"""Pictures worked out without Blender: the moon, the night sky with it, soft shafts of light. python sky.py OUT"""
import sys, numpy as np
from PIL import Image
sys.path.insert(0, __import__('os').path.join(__import__('os').path.dirname(__file__), '..', 'code_sculpt', 'lantern'))
from kit import fbm, sm, ln
OUT = sys.argv[1]; rng = np.random.RandomState(11)
def moon(n=512):
    y, x = np.mgrid[0:n, 0:n].astype(np.float32); x = (x + .5) / n * 2 - 1; y = (y + .5) / n * 2 - 1; R = .94; r2 = (x * x + y * y) / R / R; z = np.sqrt(np.clip(1 - r2, 0, 1)); P = np.stack([x / R, y / R, z], -1)
    q = P.reshape(-1, 3).astype(np.float32); H = np.zeros(len(q), np.float32); ray = np.zeros(len(q), np.float32)
    for i in range(220):          # craters: a bowl, a raised lip, a few with rays
        c = rng.normal(size=3); c[2] = abs(c[2]); c /= np.linalg.norm(c); rr = .012 + .10 * rng.rand() ** 6; d = np.arccos(np.clip(q @ c.astype(np.float32), -1, 1)) / rr
        H += np.where(d < 1, (d * d - 1) * .26, 0) * rr + np.exp(-((d - 1) / .25) ** 2) * .13 * rr
        if i % 12 == 0: ray += np.exp(-d / 2.6) * .15
    sea = sm(.47, .60, fbm(q, 1.35, 8, 5)); H += (fbm(q, 9, 2, 4) - .5) * .030 * (1 - sea * .7) - sea * .01; H = H.reshape(n, n); gx, gy = np.gradient(H, axis=1) * n / 2, np.gradient(H, axis=0) * n / 2
    N = np.stack([P[..., 0] - gx, P[..., 1] - gy, P[..., 2]], -1); N /= np.maximum(ln(N)[..., None], 1e-6); L = np.array([-.30, -.36, .88]); L = L / np.linalg.norm(L); lit = np.clip((N * L).sum(-1), 0, 1) ** .72
    alb = (.84 - .36 * sea.reshape(n, n) + ray.reshape(n, n) + (fbm(q, 14, 9, 3).reshape(n, n) - .5) * .16)[..., None] * np.array([1.0, .965, .90]); c = alb * (lit[..., None] * 1.12 + .035 * np.array([.6, .7, 1.0])); a = np.clip((1 - np.sqrt(r2)) * n * .47 + .5, 0, 1)
    return np.concatenate([np.clip(c, 0, 1) ** .92, a[..., None]], -1)
def save(a, name, **k): im = Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8), 'RGBA' if a.shape[-1] == 4 else 'RGB'); im.save(f'{OUT}/{name}.webp', **dict(dict(quality=90, method=4), **k)); print(name, im.size)
M = moon(); save(M, 'moon')
def night(n=512):
    y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n; q = np.stack([x * 3, y * 3, x * 0], -1).reshape(-1, 3); neb = fbm(q, 1.6, 3, 5).reshape(n, n); ne2 = fbm(q, 2.6, 30, 5).reshape(n, n); c = np.array([.018, .026, .075]) + sm(.45, .75, neb)[..., None] * np.array([.05, .07, .20]) + (sm(.5, .8, ne2) * sm(.45, .7, neb))[..., None] * np.array([.16, .07, .22])
    for i in range(420):
        px, py = rng.rand(2) * n; b = .25 + .75 * rng.rand() ** 4; r = .55 + 1.1 * rng.rand() ** 6; x0, x1, y0, y1 = int(max(0, px - 7)), int(min(n, px + 8)), int(max(0, py - 7)), int(min(n, py + 8)); yy, xx = np.mgrid[y0:y1, x0:x1]; d = ((xx - px) ** 2 + (yy - py) ** 2) / r ** 2; c[y0:y1, x0:x1] += (b * (np.exp(-d) + .12 * np.exp(-d / 9)))[..., None] * np.array([[1, .92, .8], [.85, .92, 1], [1, 1, 1]][i % 3])
    k = 190; m = np.asarray(Image.fromarray((M * 255).astype(np.uint8), 'RGBA').resize((k, k), Image.LANCZOS)).astype(np.float32) / 255; ox, oy = 268, 176; g = np.sqrt((x * n - ox - k / 2) ** 2 + (y * n - oy - k / 2) ** 2) / (k / 2); c += (np.exp(-np.maximum(g - 1, 0) * 1.9) * .34 * (g > .9))[..., None] * np.array([.75, .85, 1.0])
    s = c[oy:oy + k, ox:ox + k]; s[:] = s * (1 - m[..., 3:]) + m[..., :3] * m[..., 3:]; return c
save(night(), 'night')
def shaft(w=192, h=384):       # light falling through a round hole: soft sides, brighter streaks, gone at the foot
    y, x = np.mgrid[0:h, 0:w].astype(np.float32); y /= h; x = (x + .5) / w * 2 - 1; ww = .42 + .55 * y; u = x / ww; a = np.clip(1 - np.abs(u), 0, 1) ** 1.3; st = fbm(np.stack([u * 5, u * 0, u * 0 + 2], -1).reshape(-1, 3), 1.0, 1, 3).reshape(h, w); a = a * (.55 + .9 * sm(.3, .7, st)) * (1 - y) ** 1.15 * sm(0, .06, y)
    return np.concatenate([np.ones((h, w, 3)), np.clip(a, 0, 1)[..., None]], -1)
save(shaft(), 'shaft', quality=95)
def night_round():             # the same sky seen through a round hole, the rim's shade on it
    im = np.asarray(Image.open(f'{OUT}/night.webp').convert('RGB')).astype(np.float32) / 255; n = im.shape[0]; y, x = np.mgrid[0:n, 0:n].astype(np.float32); r = np.sqrt((x + .5 - n / 2) ** 2 + (y + .5 - n / 2) ** 2) / (n / 2)
    return np.concatenate([im * (1.25 * sm(1.0, .72, r) + .05)[..., None], np.clip((1 - r) * n * .5, 0, 1)[..., None]], -1)
save(night_round(), 'night_round')
