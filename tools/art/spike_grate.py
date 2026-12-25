"""The Trap Hall's floor grate (scripts/trap_hall.gd): one cell of iron plate with eight holes for
the spikes, drawn from a height map so its light, its shade and its normal map agree.
  python tools/art/spike_grate.py OUT_DIR   ->  grate_diffuse.webp, grate_normal.webp (256 x 256)
The holes sit where trap_hall.gd puts its spikes: HOLES, as shares of the cell."""
import sys
import numpy as np
from PIL import Image, ImageFilter

N = 1024
HOLES = [((c + 0.5 + (0.125 if r else -0.125)) / 4.0, 0.32 if r == 0 else 0.68) for r in range(2) for c in range(4)]
rng = np.random.default_rng(7)
y, x = np.mgrid[0:N, 0:N] / float(N)


def noise(cells, seed):
    g = np.random.default_rng(seed).random((cells, cells)).astype(np.float32)
    im = Image.fromarray((g * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC)
    return np.asarray(im, np.float32) / 255.0


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


rough = 0.5 * noise(24, 1) + 0.3 * noise(70, 2) + 0.2 * noise(200, 3)
edge = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)) + (rough - 0.5) * 0.008
h = 0.55 * smooth(0.0, 0.018, edge)                      # the plate stands off the floor
h += 0.35 * (1 - smooth(0.085, 0.105, edge))             # its raised frame
hole = np.zeros((N, N), np.float32)
ring = np.zeros((N, N), np.float32)
for cx, cy in HOLES:
    d = np.hypot(x - cx, y - cy)
    ring = np.maximum(ring, np.exp(-((d - 0.090) / 0.012) ** 2))
    hole = np.maximum(hole, 1 - smooth(0.068, 0.078, d))
h += 0.30 * ring
rivet = np.zeros((N, N), np.float32)
for cx in (0.052, 0.948):
    for cy in (0.052, 0.35, 0.65, 0.948):
        d = np.hypot(x - cx, y - cy) / 0.026
        rivet = np.maximum(rivet, np.sqrt(np.clip(1 - d * d, 0, 1)))
h += 0.30 * rivet
# dents and scratches
for _ in range(26):
    a, px, py, ln = rng.random() * np.pi, rng.random(), rng.random(), 0.03 + 0.12 * rng.random()
    u = (x - px) * np.cos(a) + (y - py) * np.sin(a)
    v = -(x - px) * np.sin(a) + (y - py) * np.cos(a)
    h -= 0.05 * np.exp(-(v / 0.0026) ** 2) * (np.abs(u) < ln)
for _ in range(16):
    d = np.hypot(x - rng.random(), y - rng.random()) / (0.02 + 0.03 * rng.random())
    h -= 0.10 * np.exp(-d * d)
h += (rough - 0.5) * 0.16
h = h * (1 - hole) - 0.9 * hole

gy, gx = np.gradient(h * N * 0.022)
nx, ny, nz = -gx, -gy, np.ones_like(gx)
ln = np.sqrt(nx * nx + ny * ny + 1)
nx, ny, nz = nx / ln, ny / ln, nz / ln
light = np.clip(nx * -0.42 + ny * -0.58 + nz * 0.70, 0, 1)       # from the top left, as the game's key
blur = np.asarray(Image.fromarray(np.uint8(np.clip((h + 1) / 2.6, 0, 1) * 255)).filter(ImageFilter.GaussianBlur(14)), np.float32) / 255 * 2.6 - 1
shade = np.clip(1 + (h - blur) * 0.9, 0.35, 1.25)

iron = np.stack([0.36 + 0.10 * rough, 0.36 + 0.09 * rough, 0.42 + 0.09 * rough], -1)
rust = smooth(0.52, 0.72, 0.6 * noise(9, 5) + 0.4 * noise(40, 6) + 0.10 * ring)[..., None]
iron = iron * (1 - 0.7 * rust) + np.array([0.40, 0.21, 0.12]) * (0.7 + 0.6 * rough[..., None]) * 0.7 * rust
# worn red paint on the two long sides of the frame: the row reads as a trap before it glows
long_side = np.minimum(y, 1 - y)
paint = (1 - smooth(0.080, 0.092, long_side)) * smooth(0.012, 0.022, long_side)
paint *= smooth(0.30, 0.42, 0.55 * noise(30, 8) + 0.45 * noise(90, 9)) * (1 - rivet * 0.9)
iron = iron * (1 - paint[..., None]) + np.array([0.60, 0.11, 0.09]) * (0.75 + 0.5 * rough[..., None]) * paint[..., None]
col = iron * (0.30 + 1.05 * light[..., None]) * shade[..., None]
glint = np.clip(light - 0.86, 0, 1)[..., None] * 1.8 * (1 - hole[..., None])
col = col + glint * np.array([0.85, 0.85, 1.0])
deep = np.array([0.035, 0.02, 0.03])
col = col * (1 - hole[..., None]) + deep * hole[..., None]

out = sys.argv[1]
S = 256
Image.fromarray(np.uint8(np.clip(col, 0, 1) * 255)).resize((S, S), Image.LANCZOS).save(out + "/grate_diffuse.webp", quality=92)
nm = np.stack([nx * 0.5 + 0.5, -ny * 0.5 + 0.5, nz * 0.5 + 0.5], -1)
Image.fromarray(np.uint8(np.clip(nm, 0, 1) * 255)).resize((S, S), Image.LANCZOS).save(out + "/grate_normal.webp", quality=95)
