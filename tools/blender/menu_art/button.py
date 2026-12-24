"""The game's button (scripts/plate_box.gd): an iron tray with a thin gold bead round a slab of
enamel. plate.webp is all of it with its shadow, plate_paint.webp the enamel alone in greys, for
the game to tint. Ten units are a centimetre of the design: the picture is 112 x 80 points at 3.5
pixels a point, cut in nine by the game.   python button.py"""
from mkit import *
W, H = 11.2, 8.0; PX = 392        # (the picture; the tray is 10.4 x 7.0 of it, a little above its middle)
def rr(w, h, r, n=10):
    p = []
    for cx, cz, a in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, PI / 2), (-w / 2 + r, -h / 2 + r, PI), (w / 2 - r, -h / 2 + r, 1.5 * PI)): p += [(cx + r * math.cos(a + PI / 2 * i / n), cz + r * math.sin(a + PI / 2 * i / n)) for i in range(n + 1)]
    return p
def plate():
    lights(key=(1, .95, .88), ke=2.7, fill=(.62, .60, .72), fe=.62, rim=(1, .95, .9), re=.5, kd=(-.10, -1.0, .95)); up = .25
    iron = IRON('tray', base=hexc('3B3A44'), dark=hexc('1C1A22'), hi=hexc('57565F'), scale=1.6, bump=.10, wear=.9, wearc=hexc('A9A7B4'), rough=.42, grime=.5)
    gold = GOLD('bead', base=hexc('C98F35'), dark=hexc('6A4216'), scale=1.4, bump=.05, metal=.8, rough=.32)
    en = mat('enamel', (.80, .80, .80, 1), (.70, .70, .70, 1), (.86, .86, .86, 1), scale=.55, detail=8, rough=.30, bump=.035, vary=0, coat=.25, wear=.35, wearc=(1, 1, 1, 1), grime=.35, paint=True)
    ob(flat(rr(10.4, 7.0, 1.75), .9, .22, 4), iron, (0, .0, up)); e = rr(9.26, 5.80, 1.30, 14)
    ob(tube([(x, -.46, z + up + .06) for x, z in e], .115, 6, cyc=True), gold)
    # the slab: domed, so that it is lighter above and darker below
    n = 34; bm = bmesh.new(); rows = []
    for k in range(n + 1):
        t = k / n; q = rr(9.10 - 1.30 * t ** 1.6, 5.64 - 1.30 * t ** 1.6, max(.18, 1.22 - .65 * t ** 1.6), 12); y = -.42 - .46 * math.sin(t * PI / 2) ** .8; rows.append([bm.verts.new((x, y, z + up + .06)) for x, z in q])
    for a, b in zip(rows, rows[1:]):
        for i in range(len(a)): bm.faces.new((a[i], a[(i + 1) % len(a)], b[(i + 1) % len(a)], b[i]))
    bm.faces.new(rows[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); ob(from_bm(bm), en)
    prop('plate', 0, 0, W, H, PX, 96, paint=True, q=94)
    im = Image.open(f'{OUT}/plate.png').convert('RGBA'); from PIL import ImageFilter
    sh = Image.new('L', im.size); sh.paste(im.getchannel('A'), (0, 12)); sh = sh.filter(ImageFilter.GaussianBlur(5)).point(lambda v: int(v * .55)); base = Image.new('RGBA', im.size, (0, 0, 0, 0)); base.putalpha(sh); base.alpha_composite(im); base.save(f'{OUT}/plate.webp', quality=94, method=4); print(base.size)
    # the enamel: a little lighter at its top, darker at its foot
    im = Image.open(f'{OUT}/plate_paint.webp').convert('RGBA'); a = np.asarray(im).astype(np.float32); y = np.arange(a.shape[0]) / a.shape[0]
    a[..., :3] *= np.interp(y, [0, .08, .16, .5, .80, .92, 1], [1.16, 1.16, 1.12, 1.0, .86, .78, .78])[:, None, None]
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA').save(f'{OUT}/plate_paint.webp', quality=94, method=4)
if __name__ == '__main__': clear(); plate()
