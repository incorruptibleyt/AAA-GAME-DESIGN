"""The things that hang on the menus' walls. python props.py NAME   (see mkit.py)"""
from mkit import *
from mathutils import Vector

def cloth(w, h, nx=40, nz=90, folds=3.0, amp=.05, end='swallow', torn=.02, seed=1, sag=0.0, gather=0.0):
    """A hanging cloth, its top edge at z = 0, with folds and a worn hem."""
    xs = np.linspace(-.5, .5, nx + 1); zs = np.linspace(0, 1, nz + 1); X, Z = np.meshgrid(xs, zs, indexing='ij'); X = X.astype(np.float32); Z = Z.astype(np.float32)
    P = np.stack([X * 3, Z * 5, np.full_like(X, seed * 3.7)], -1); n = fbm(P.reshape(-1, 3), 1.4, seed, 3).reshape(X.shape) - .5
    y = amp * (np.sin(X * folds * 2 * PI + n * 3.0 + seed) * (.35 + .65 * Z) + n * 1.6 * Z)
    e = fbm(np.stack([X * 14, X * 0 + seed, X * 0], -1).reshape(-1, 3), 1.0, 5, 3).reshape(X.shape) - .5
    if end == 'swallow': L = h * (1 - .17 * (1 - np.abs(X) * 2)) + e * torn * 2
    elif end == 'point': L = h * (1 - .30 * np.abs(X) * 2) + e * torn * 2
    elif end == 'flag': L = h * (1 - np.abs(X) * 2 * .92) + e * torn * 2
    else: L = np.full_like(X, h) + e * torn * 2
    z = -Z * L - sag * (1 - (X * 2) ** 2) * (1 - Z); x = X * w * (1 - gather * Z)
    me = bpy.data.meshes.new('cl'); m = nz + 1; v = np.stack([x, y, z], -1).reshape(-1, 3); i = np.arange(nx * m).reshape(nx, m)[:, :nz].ravel(); f = np.stack([i, i + 1, i + m + 1, i + m], -1)
    me.from_pydata(v.tolist(), [], f.tolist()); me.update(); return me

def sword(at, ang, L=1.6, w=.075, m=None, g=None, l=None):
    """A sword lying in the picture's plane, its point toward `ang` (0 = up)."""
    m = m or IRON('steel', base=hexc('A7ABB8'), dark=hexc('5C5F6C'), hi=hexc('D8DCE6'), wear=.6, rough=.30, metal=.95); g = g or GOLD(); l = l or mat('grip', hexc('4A2A1C'), hexc('1E100A'), scale=8, rough=.8)
    e = bpy.data.objects.new('sw', None); link(e); e.location = at; e.rotation_euler = (0, ang, 0)
    bm = bmesh.new(); pr = [(-w, 0), (-w * .22, -.028), (w * .22, -.028), (w, 0), (w * .22, .028), (-w * .22, .028)]; rows = []
    for z, k in ((0, 1), (L * .82, .86), (L * .92, .55), (L, .02)): rows.append([bm.verts.new((x * k, y * max(k, .3), z)) for x, y in pr])
    for a, b in zip(rows, rows[1:]):
        for i in range(6): bm.faces.new((a[i], a[(i + 1) % 6], b[(i + 1) % 6], b[i]))
    ps = [ob(from_bm(bm), m, smooth=False), ob(tube([(-.22, 0, -.02), (-.12, -.01, .02), (0, -.02, .0), (.12, -.01, .02), (.22, 0, -.02)], .038, 5), g), ob(ball(.05, 16), g, (-.23, 0, -.03)), ob(ball(.05, 16), g, (.23, 0, -.03)),
          ob(rod(.036, .30, 16, rough=.004, cuts=8), l, (0, 0, -.19)), ob(ball(.062, 18), g, (0, 0, -.37))]
    ps += [ob(ring(.038, .008, 20), g, (0, 0, -.08 - .055 * i), (PI / 2, 0, 0)) for i in range(5)]
    for p in ps: p.parent = e

HEATER = lambda k=1.0: [(-.50 * k, .56 * k), (-.26 * k, .60 * k), (0, .62 * k), (.26 * k, .60 * k), (.50 * k, .56 * k)] + [(.50 * k * math.cos(t) ** .75, .10 * k - .78 * k * math.sin(t)) for t in np.linspace(0, PI / 2 - .02, 14)] + [(-.50 * k * math.cos(t) ** .75, .10 * k - .78 * k * math.sin(t)) for t in np.linspace(PI / 2 - .02, 0, 14)]
def shield():
    lights(); sword((.62, .06, -.74), -.72, 2.05); sword((-.62, .10, -.74), .72, 2.05); st = IRON('rim', base=hexc('8E8A8C'), dark=hexc('4A464A'), wear=1.0); g = GOLD()
    pt = mat('field', hexc('B8B4B4'), hexc('6E6A6C'), hexc('D4D0D0'), scale=3, rough=.55, bump=.25, wear=.5, wearc=hexc('6A625C'), paint=True, vary=0)
    ob(flat(HEATER(1.06), .14, .035, 3), st, (0, -.10, 0), seed=1); ob(flat(HEATER(.88), .14, .02, 2), pt, (0, -.15, 0), seed=2)
    for x, z in ((-.46, .50), (0, .565), (.46, .50), (.50, .06), (-.50, .06), (.33, -.38), (-.33, -.38), (0, -.66)): ob(ball(.042, 16, 1, .7, 1), g, (x, -.18, z))
    me = skull(False).copy(); me.materials.clear(); ob(me, g, (0, -.24, .13), (0, 0, 0), (.50, .30, .50))
    for s in (-1, 1): me = femur(1.0, .10).copy(); me.materials.clear(); ob(me, g, (0, -.23, -.26), (0, s * .62, 0), (.52, .5, .52))
    prop('shield', 0, 0, 2.3, 2.3, 384, 40, True)

def banner():
    lights(); pt = CLOTH('bn', base=hexc('BEBABA'), dark=hexc('706C6E'), hi=hexc('D6D2D2'), paint=True, vary=0, scale=5); g = GOLD(); w = WOOD('pole', 0); hem = CLOTH('hem', base=hexc('C79A45'), dark=hexc('6E4B1C'), hi=hexc('EBC77A'))
    me = cloth(1.0, 2.3, 60, 120, 2.0, .05, 'swallow', .012, 3); ob(me, pt, (0, 0, -.06), seed=1)
    m2 = cloth(1.0, 2.3, 60, 120, 2.0, .05, 'swallow', .012, 3); bm = bmesh.new(); bm.from_mesh(m2); nz = 121   # the gold hem: the same cloth, its edges only
    kill = [f for f in bm.faces if (lambda c: abs(c.x) < .435 and c.z > -2.3 * (1 - .17 * (1 - abs(c.x) * 2)) + .07)(f.calc_center_median())]; bmesh.ops.delete(bm, geom=kill, context='FACES'); ob(from_bm(bm), hem, (0, -.012, -.06), (0, 0, 0), (1.004, 1, 1.003))
    ob(rod(.045, 1.30, 20, 'x', rough=.01, cuts=12), w, (0, -.02, 0)); [ob(ball(.075, 18, 1, 1, 1), g, (s * .68, -.02, 0)) for s in (-1, 1)]
    for x in (-.42, -.21, 0, .21, .42): ob(ring(.062, .016, 24), g, (x, -.02, -.01), (0, 0, PI / 2 - .25))
    me = skull(False).copy(); me.materials.clear(); ob(me, hem, (0, -.05, -.92), (0, 0, 0), (.58, .16, .58))
    for s in (-1, 1): me = femur(1.0, .10).copy(); me.materials.clear(); ob(me, hem, (0, -.05, -1.36), (0, s * .55, 0), (.64, .4, .64))
    prop('banner', 0, -1.16, 1.56, 2.6, 640, 40, True)

def pennants():
    """War pennants on a rusty chain, from a corner of the wall toward the middle: torn, faded, none alike."""
    lights(); R = random.Random(6); ch = RUST(); cs = [CLOTH('pa', base=hexc('1F5F66'), dark=hexc('0E2C32'), hi=hexc('2F7F84')), CLOTH('pb', base=hexc('8C6A34'), dark=hexc('4A3416'), hi=hexc('AC8848')), CLOTH('pc', base=hexc('6E2A2C'), dark=hexc('341014'), hi=hexc('8A3C3A')), CLOTH('pd', base=hexc('4A3C66'), dark=hexc('221A32'), hi=hexc('62527E'))]
    bn = CLOTH('stencil', base=hexc('CFC1A0'), dark=hexc('8D7F60'), hi=hexc('E6DBBE')); A, B = V(-1.62, 0, .30), V(1.62, 0, .92); sag = .42
    P = lambda t: A + (B - A) * t + V(0, 0, -sag * 4 * t * (1 - t)); n = 46
    for i in range(n):
        t = (i + .5) / n; p = P(t); d = P(t + .01) - P(t - .01); a = math.atan2(d[2], d[0]); ob(tube([(.050 * math.cos(b), 0, .026 * math.sin(b)) for b in np.arange(16) * PI / 8], .011, 4, cyc=True), ch, tuple(p), (PI / 2 * (i % 2) + .2, -a, 0))
    for k in range(6):
        t = .10 + k * .155; p = P(t); w = R.uniform(.34, .42); h = R.uniform(.52, .78); m = cs[[0, 1, 2, 0, 3, 1][k]]; tilt = R.uniform(-.08, .08)
        me = cloth(w, h, 30, 60, 1.6, .06, R.choice(['point', 'swallow', 'point']), .05, 10 + k); ob(me, m, (p[0], -.02, p[2] - .02), (0, tilt, 0))
        if k % 2 == 0: q = skull(False).copy(); q.materials.clear(); ob(q, bn, (p[0] + math.sin(-tilt) * .2, -.05, p[2] - .24), (0, tilt, 0), (.24, .030, .24))
    ob(rod(.03, .3, 16, 'y'), IRON(), tuple(A)); prop('pennants', 0, .10, 3.3, 1.75, 860, 40)

def _sheet(w, h, m, seed, curl=.12):
    nx, nz = 36, 46; xs = np.linspace(-.5, .5, nx + 1); zs = np.linspace(-.5, .5, nz + 1); X, Z = np.meshgrid(xs, zs, indexing='ij'); X = X.astype(np.float32); Z = Z.astype(np.float32)
    e = lambda q, s: fbm(np.stack([q * 9, q * 0 + s, q * 0 + seed], -1).reshape(-1, 3), 1.0, 5, 3).reshape(q.shape) - .5
    x = X * w * (1 + e(Z, 1) * .10 * (np.abs(X) > .47)) ; z = Z * h * (1 + e(X, 2) * .10 * (np.abs(Z) > .47))
    y = -curl * (np.clip(-Z - .25, 0, 1) ** 2 * 3.2 * (.6 + X) + np.clip(np.abs(X) - .3, 0, 1) ** 2 * 2.2) + (fbm(np.stack([X * 2, Z * 2, X * 0 + seed], -1).reshape(-1, 3), 1.6, 3, 3).reshape(X.shape) - .5) * .05
    me = bpy.data.meshes.new('sh'); n = nz + 1; v = np.stack([x, y, z], -1).reshape(-1, 3); i = np.arange(nx * n).reshape(nx, n)[:, :nz].ravel(); me.from_pydata(v.tolist(), [], np.stack([i, i + n, i + n + 1, i + 1], -1).tolist()); me.update(); return ob(me, m, seed=seed)
def _ink(im, k):
    """Writes on a rendered paper: soaked in, not lying on top."""
    from PIL import ImageDraw, ImageFilter
    W, H = im.size; q = 4; L = Image.new('L', (W * q, H * q), 0); d = ImageDraw.Draw(L); R = random.Random(k + 40); u = W * q
    def hand(x0, x1, y, s=.020, w=.0075):      # a line of handwriting: words of joined loops
        x = x0
        while x < x1 - .05:
            e = min(x1, x + R.uniform(.09, .20)); n = max(8, int((e - x) / .004)); ph = R.uniform(0, 6); up = R.random() < .5
            pts = [((x + (e - x) * i / n + s * .35 * math.cos(i * 1.05 + ph)) * u, (y + s * .55 * math.sin(i * 1.05 + ph) * (1.9 if (up and i < 6) or i % 13 < 4 else 1.0)) * u) for i in range(n + 1)]
            d.line(pts, fill=225, width=max(2, int(w * u)), joint='curve'); x = e + R.uniform(.030, .045)
    if k == 0:
        hand(.16, .62, .24, .030, .011)
        for i in range(6): hand(.16, R.uniform(.70, .84), .36 + i * .088)
    elif k == 1:
        from PIL import ImageFont
        for i, ch in enumerate('WANTED'):      # cut like a wood block, letter by letter
            f = ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'fonts', FONT), int(.150 * u)) if FONT else ImageFont.load_default(int(.16 * u)); bb = d.textbbox((0, 0), ch, font=f); d.text(((.20 + i * .122) * u - (bb[0] + bb[2]) / 2, .215 * u - bb[1]), ch, font=f, fill=235)
        for i, y in enumerate((1.0, 1.07)): hand(.20 + .06 * i, .80 - .06 * i, y)
        sk = Image.open(f'{OUT}/_skull_ink.png').convert('RGBA'); sk = sk.resize((int(.46 * u), int(.46 * u * sk.height / sk.width)), Image.LANCZOS); g = np.asarray(sk).astype(np.float32) / 255; lum = g[..., :3].mean(-1); yy, xx = np.mgrid[0:lum.shape[0], 0:lum.shape[1]]
        h1 = (np.sin((xx + yy) * 2 * PI / 13) * .5 + .5); h2 = (np.sin((xx - yy) * 2 * PI / 13) * .5 + .5); den = np.where(lum < .30, 1, np.where(lum < .48, (h1 < .55) | (h2 < .45), np.where(lum < .66, h1 < .42, 0))) * (g[..., 3] > .5)
        A = Image.fromarray((g[..., 3] * 255).astype(np.uint8)); ed = np.asarray(A.filter(ImageFilter.MaxFilter(9))).astype(int) - np.asarray(A.filter(ImageFilter.MinFilter(5))).astype(int); den = np.maximum(den, ed > 128); L.paste(235, (int(.27 * u), int(.35 * u)), Image.fromarray((den * 235).astype(np.uint8)))
    else:
        coast = [(.12 + .76 * t, .82 + .05 * math.sin(t * 9) + .03 * math.sin(t * 23)) for t in np.linspace(0, 1, 60)]; d.line([(x * u, y * u) for x, y in coast], fill=210, width=int(.008 * u), joint='curve')
        for i in range(9): x = .16 + .08 * i; y = .87 + .05 * math.sin((x - .12) / .76 * 9); d.line([((x) * u, y * u), ((x + .035) * u, (y + .012) * u)], fill=120, width=int(.005 * u))
        for i in range(4): x, y = .20 + .10 * i, .36 - .03 * (i % 2); d.line([((x - .05) * u, (y + .07) * u), (x * u, y * u), ((x + .05) * u, (y + .07) * u)], fill=215, width=int(.009 * u), joint='curve'); d.line([((x + .012) * u, (y + .02) * u), ((x + .022) * u, (y + .062) * u)], fill=140, width=int(.005 * u))
        for i in range(11): t = i / 10; x, y = .24 + .46 * t, .74 - .30 * t + .06 * math.sin(t * 7); d.ellipse([(x - .011) * u, (y - .011) * u, (x + .011) * u, (y + .011) * u], fill=220)
        hand(.20, .60, 1.03, .024, .009)
    L = L.filter(ImageFilter.GaussianBlur(1.6)).resize((W, H), Image.LANCZOS); a = np.asarray(im).astype(np.float32) / 255; t = (np.asarray(L).astype(np.float32) / 255 * (.72 + .28 * np.random.RandomState(1).rand(H, W)))[..., None]; a[..., :3] = a[..., :3] * (1 - t * (1 - np.array([.22, .13, .08])))
    if k == 2:                                  # X marks it
        X = Image.new('L', (W * q, H * q), 0); d = ImageDraw.Draw(X); [d.line([((.76 - .06) * u, (.40 + .06 * s) * u), ((.76 + .06) * u, (.40 - .06 * s) * u)], fill=235, width=int(.026 * u)) for s in (-1, 1)]; t = (np.asarray(X.filter(ImageFilter.GaussianBlur(2)).resize((W, H), Image.LANCZOS)).astype(np.float32) / 255)[..., None]; a[..., :3] = a[..., :3] * (1 - t * (1 - np.array([.72, .10, .10])))
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), 'RGBA')
FONT = 'LilitaOne-Regular.ttf'
def notes():
    """Three old papers: a letter under a wax seal, a WANTED face, a map."""
    lights(kd=(-.5, -.7, .9)); me = skull(True).copy(); me.materials.clear(); ob(me, BONE()); cam(0, -.05, 1.1, 1.5, 420); mode(0); shot(f'{OUT}/_skull_ink.png', 24, 'Standard', True)
    red = mat('seal', hexc('9A1820'), hexc('54080E'), hexc('D04A4C'), scale=5, rough=.28, bump=.1, coat=.4)
    for k in range(3):
        for o in list(bpy.data.objects): bpy.data.objects.remove(o)
        lights(); pp = PAPER('pp%d' % k, base=hexc(('CDB384', 'BFA271', 'D3BE94')[k])); _sheet(1.0, 1.28, pp, k + 1, .16); nl = IRON('nail', wear=1.0)
        if k == 0: ob(lathe([(0, -.05), (.10, -.05), (.12, -.045), (.135, -.02), (.14, 0)], 28), red, (.24, -.05, -.42), sc=(1, 1, .92)); me = skull(False).copy(); me.materials.clear(); ob(me, red, (.24, -.095, -.41), (0, 0, 0), (.17, .06, .17))
        ob(ball(.050, 18, 1, .8, 1), nl, (0, -.07, .56)); prop('note_%d' % k, 0, 0, 1.24, 1.46, 320, 48); im = _ink(Image.open(f'{OUT}/note_{k}.png'), k); im.save(f'{OUT}/note_{k}.png'); im.save(f'{OUT}/note_{k}.webp', quality=90)

def sign():
    """A small board on two chains with a skull and bones carved in it."""
    lights(); w = WOOD('sg', 0, base=hexc('7A5232'), scale=5); ch = IRON(); bn = BONE()
    ob(slab(1.55, .34, .16, .03, .03, 20, 3, 2.0, .05), w, (0, 0, .175), (0, .012, 0), seed=3); ob(slab(1.60, .34, .16, .03, .03, 20, 8, 2.0, .05), w, (0, .01, -.175), (0, -.01, 0), seed=5)
    for s in (-1, 1):
        ob(slab(.10, .74, .05, .015, .006, 8, 2), ch, (s * .60, -.09, 0)); [ob(ball(.035, 14, 1, .7, 1), ch, (s * .60, -.12, z)) for z in (-.27, 0, .27)]
        for i in range(8): ob(tube([(.042 * math.cos(b), 0, .07 * math.sin(b)) for b in np.arange(18) * PI / 9], .014, 4, cyc=True), ch, (s * .60, -.03, .43 + i * .105), (0, 0, PI / 2 * (i % 2) + .15))
    for s in (-1, 1): me = femur(1.0, .10).copy(); me.materials.clear(); ob(me, bn, (0, -.10, -.03), (0, s * .42, 0), (.72, .5, .72))
    me = skull(True).copy(); me.materials.clear(); ob(me, bn, (0, -.15, .05), (0, 0, 0), (.50, .30, .50)); prop('sign', 0, .36, 1.75, 1.66, 320, 40)

def vaultdoor():
    """The bone bank's round door: steel, brass, a wheel of six bones round a skull."""
    lights(ke=4.2); st = IRON('door', base=hexc('6A6870'), dark=hexc('35343C'), scale=2.6, metal=.8); dk = IRON('door2', base=hexc('45434B'), dark=hexc('201E26'), metal=.8); br = BRASS(); bn = BONE(); g = GOLD()
    ob(lathe([(0, .1), (0, -.02), (1.30, -.02), (1.34, -.10), (1.52, -.12), (1.60, -.06), (1.62, .1)], 96), dk); ob(lathe([(1.02, -.02), (1.06, -.13), (1.20, -.16), (1.26, -.14), (1.30, -.02)], 96), br); ob(lathe([(0, -.03), (.98, -.03), (1.02, .0)], 96), st)
    for i in range(16): a = 2 * PI * i / 16; ob(ball(.060, 18, 1, .8, 1), br, (1.43 * math.cos(a), -.13, 1.43 * math.sin(a)))
    for i in range(8):      # the bolts that slide into the wall
        a = 2 * PI * (i + .5) / 8; ob(rod(.075, .50, 20, bev=.02), st, (.86 * math.cos(a), -.10, .86 * math.sin(a)), (0, PI / 2 - a, 0)); ob(slab(.22, .16, .16, .03), br, (.80 * math.cos(a), -.10, .80 * math.sin(a)), (0, PI / 2 - a, 0))
    for i in range(6):
        a = 2 * PI * i / 6 + .26; me = femur(1.0, .10).copy(); me.materials.clear(); ob(me, bn, (.36 * math.cos(a), -.30, .36 * math.sin(a)), (0, -a, 0), (.74, .8, .74))
    ob(ring(.60, .055, 72, res=8), br, (0, -.33, 0)); ob(lathe([(0, -.40), (.16, -.39), (.24, -.34), (.27, -.24), (.27, -.05)], 48), br)
    me = skull(False).copy(); me.materials.clear(); ob(me, g, (0, -.42, .02), (0, 0, 0), (.42, .30, .42)); prop('vaultdoor', 0, 0, 3.3, 3.3, 640, 40)

def skull_lantern():
    """A lantern made of a skull, a red fire behind its eyes, on a chain."""
    lights(key=(1, .7, .62), ke=3.4, fe=.4); ir = IRON(); bn = BONE(base=hexc('CDB994'), dark=hexc('79603F')); f = mat('fire', hexc('FF5A28'), hexc('E02010'), bump=0, glow=(1, .16, .03, 1), glowe=5.0)
    me = skull(True).copy(); me.materials.clear(); ob(me, bn, (0, 0, 0), (.06, 0, 0), 1.0); ob(ball(.30, 24), f, (0, .02, 0)); l = bpy.data.lights.new('p', 'POINT'); l.energy = 40; l.color = (1, .25, .08); l.shadow_soft_size = .1; o = bpy.data.objects.new('p', l); link(o); o.location = (0, -.30, 0)
    ob(lathe([(.0, .78), (.06, .76), (.12, .66), (.30, .60), (.34, .54), (.30, .52)], 40, 'z'), ir); ob(ring(.07, .022, 24), ir, (0, 0, .82))
    for i in range(12): ob(tube([(.055 * math.cos(b), 0, .095 * math.sin(b)) for b in np.arange(18) * PI / 9], .019, 4, cyc=True), ir, (0, 0, .95 + i * .143), (0, 0, PI / 2 * (i % 2) + .15))
    prop('skull_lantern', 0, .66, 1.25, 3.0, 420, 40)

def chain():
    """The forge's chain with its hook."""
    lights(key=(1, .62, .34), rim=(1, .35, .12), re=3.0); ir = IRON('ch', base=hexc('5A5254'), dark=hexc('2A2224')); n = 13
    for i in range(n): ob(tube([(.115 * math.cos(b), 0, .20 * math.sin(b)) for b in np.arange(24) * PI / 12], .043, 6, cyc=True), ir, (0, 0, -.30 * i), (0, 0, PI / 2 * (i % 2) + .22))
    z = -.30 * (n - 1) - .22; ob(tube([(0, 0, z + .06), (0, 0, z - .10)] + [(.18 - .22 * math.cos(a) if False else .20 * math.cos(a) * 1.0, 0, z - .34 + .22 * math.sin(a)) for a in np.linspace(PI * .62, 2 * PI * 1.0 + .25, 22)], .052, 6, lambda t: 1.0 - .75 * max(0, t - .7) / .3), ir); prop('chain', .03, -2.10, .70, 4.7, 736, 48)

def pillar():
    """A column of stacked skulls and long bones, bound with iron: a piece that repeats upward, and its head."""
    lights(); R = random.Random(3); bn = [BONE('pb%d' % i, base=hexc(c), dark=hexc(d)) for i, (c, d) in enumerate((('D2BE94', '82683F'), ('C0A878', '6E5534')))]; ir = IRON('band', base=hexc('54505A')); g = GOLD(); H = 2.0
    def drum(z0):
        for k in range(9):      # long bones standing round the core
            a = PI * (k + .5) / 9; me = femur(1.0, .12).copy(); me.materials.clear(); ob(me, bn[k % 2], (-.42 * math.cos(a), -.42 * math.sin(a) + .1, z0 + .47), (0, PI / 2, 0), (.88, 1, 1.0), seed=k + 1)
        for k in range(3): me = skull(k != 1).copy(); me.materials.clear(); ob(me, bn[(k + 1) % 2], ((k - 1) * .40, -.20 - .22 * (k == 1), z0 + 1.36), (.05, 0, (k - 1) * .75), .74 if k == 1 else .66, seed=20 + k)
        for z in (z0 + .92, z0 + 1.88, z0 - .02):
            ob(lathe([(.50, -.055), (.545, -.05), (.545, .05), (.50, .055)], 48, 'z'), ir, (0, .08, z), seed=30)
            for k in range(5): a = PI * (k + .5) / 5; ob(ball(.034, 12), g, (-.55 * math.cos(a), .08 - .55 * math.sin(a), z), seed=40)
        ob(rod(.34, 2.0, 24), mat('core', hexc('1A120C'), hexc('0C0806'), bump=0), (0, .2, z0 + 1), seed=50)
    for j in (-1, 0, 1): drum(j * H)
    prop('pillar', 0, H / 2, 1.56, H, 512, 40)
    for o in [o for o in bpy.data.objects if o.type == 'MESH']: bpy.data.objects.remove(o)
    st = STONE(); ob(slab(1.35, .22, .9, .05, .03, 14, 2), st, (0, .1, -.60)); ob(slab(1.15, .14, .8, .03, .02, 14, 5), st, (0, .1, -.78)); me = skull(True).copy(); me.materials.clear(); ob(me, bn[0], (0, -.05, .22), (.04, 0, 0), 1.10)
    f = mat('fire', hexc('FF8A30'), hexc('E05010'), bump=0, glow=(1, .42, .10, 1), glowe=12.0); ob(ball(.32, 24), f, (0, .0, .22))
    ob(lathe([(.44, .0), (.49, .02), (.49, .13), (.44, .15)], 48, 'z'), g, (0, .06, .47), (-.10, 0, 0), (1, 1.1, 1))
    for k in range(7): a = PI * (k + .5) / 7; ob(lathe([(.07, 0), (.045, .13), (0, .28)], 10, 'z'), g, (-.46 * math.cos(a), .06 - .50 * math.sin(a), .60), (0, 0, 0))
    prop('pillar_top', 0, .06, 1.5, 1.95, 384, 56)

def _coin(m, at, rt, r=.11, s=None):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=26, radius1=r, radius2=r, depth=r * .24); bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > 1], offset=r * .06, segments=2, affect='EDGES')
    top = [f for f in bm.faces if len(f.verts) > 12]; bmesh.ops.inset_region(bm, faces=top, thickness=r * .16, depth=-r * .035); return ob(from_bm(bm), m, at, rt, seed=s)
def coins(n, R, hf, spread, m, r=.11, y0=-1.0, y1=1.0):
    """Coins lying on a heap whose height at (x, y) is hf."""
    base = _coin(m[0], (0, 0, -9), (0, 0, 0), r).data; out = []
    for i in range(n):
        x, y = R.uniform(-spread, spread), R.uniform(y0, y1); z = hf(x, y); e = .05
        if z < -.5: continue
        nx, ny = (hf(x - e, y) - hf(x + e, y)) / (2 * e), (hf(x, y - e) - hf(x, y + e)) / (2 * e); q = Vector((nx + R.uniform(-.38, .38), ny + R.uniform(-.38, .38), 1)).normalized().to_track_quat('Z', 'Y').to_euler()
        o = bpy.data.objects.new('c', base); link(o); o.location = (x, y, z + R.uniform(-.01, .05)); o.rotation_euler = q; o['seed'] = R.random(); out.append(o)
    return out
def hoard():
    """A heap of gold against the wall: coins, a small chest, a goblet, a crown."""
    lights(key=(1, .84, .56), ke=4.6, kd=(-.3, -.7, 1.0)); R = random.Random(12); g = GOLD(rough=.28); g2 = GOLD('g2', base=hexc('C48A2C'), dark=hexc('6A3F10')); ru = [mat('r%d' % i, hexc(c), hexc(d), hexc(e), rough=.1, bump=0, glow=hexc(c), glowe=.25, coat=1) for i, (c, d, e) in enumerate((('C01830', '500814', 'FF9AA4'), ('1878C0', '08305A', '9AD4FF'), ('18A860', '084A28', '9AFFC8')))]
    hf = lambda x, y: .95 * math.exp(-((x + .75) / .85) ** 2) * math.exp(-(y / 1.1) ** 2) + .42 * math.exp(-((x - .35) / .55) ** 2) * math.exp(-((y + .25) / .8) ** 2) + .16 * math.exp(-((x - 1.0) / .4) ** 2 - ((y + .4) / .5) ** 2) - .04
    N = 70; xs = np.linspace(-1.7, 1.6, N); ys = np.linspace(-1.3, 1.0, N); me = bpy.data.meshes.new('h'); me.from_pydata([(x, y, hf(x, y) - .05) for x in xs for y in ys], [], [(i * N + j, (i + 1) * N + j, (i + 1) * N + j + 1, i * N + j + 1) for i in range(N - 1) for j in range(N - 1)]); me.update()
    def hz(x, y): z = hf(x, y); return z if z > .012 else -1
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -.03], context='VERTS'); bm.to_mesh(me); bm.free(); ob(me, g2); coins(950, R, hz, 1.65, [g], .10, -1.25, .8)
    ob(lathe([(0, 0), (.13, .01), (.12, .03), (.035, .07), (.03, .22), (.10, .28), (.15, .40), (.155, .52), (.14, .52), (.12, .40), (0, .33)], 40, 'z'), g, (.30, -.55, hf(.3, -.55) - .02), (.18, .22, 0)); [ob(ball(.028, 12), ru[0], (.30 + .16 * math.cos(a), -.60 - .13 * abs(math.sin(a)), hf(.3, -.55) + .40)) for a in (.4, 1.3, 2.2)]
    cz = hf(-.95, -.35) + .02; e = bpy.data.objects.new('cr', None); link(e); e.location = (-.85, -.42, cz); e.rotation_euler = (.22, .20, 0)
    for o in [ob(lathe([(.26, 0), (.28, .02), (.28, .12), (.26, .14)], 48, 'z'), g)] + [ob(lathe([(.05, 0), (.032, .10), (0, .22)], 10, 'z'), g, (.27 * math.cos(a), .27 * math.sin(a), .12)) for a in np.arange(8) * PI / 4] + [ob(ball(.034, 14), ru[i % 3], (.285 * math.cos(a), .285 * math.sin(a), .07)) for i, a in enumerate(np.arange(8) * PI / 4 + .39)]: o.parent = e
    for k in range(14): x, y = R.uniform(-1.4, 1.1), R.uniform(-1.1, .1); ob(ball(.055, 6, 1, 1, 1.1), ru[k % 3], (x, y, hf(x, y) + .05), (R.random(), R.random(), 0), smooth=False)
    c = cam(0, .52, 3.3, 1.7, 720); c.location = (0, -18, 6.2); c.rotation_euler = (PI / 2 - .30, 0, 0); sc = bpy.context.scene; mode(0); shot(f'{OUT}/hoard.png', 56, 'Standard', True); im = Image.open(f'{OUT}/hoard.png'); im = im.crop(im.getbbox()); a = np.asarray(im).copy(); n = a.shape[0] // 5; a[-n:, :, 3] = (a[-n:, :, 3] * np.linspace(1, 0, n)[:, None] ** .8).astype(np.uint8); im = Image.fromarray(a, 'RGBA'); im.save(f'{OUT}/hoard.webp', quality=90); print('PROP hoard', im.size, os.path.getsize(f'{OUT}/hoard.webp') // 1024, 'KB')

def ring_of_bones():
    """The Bone Chain itself, carved out of the wall: a ring of linked bones round two crossed ones and a skull."""
    lights(ke=5.5, fe=.22, kd=(-.4, -.55, 1.1)); st = STONE('carved', base=hexc('8E8894'), dark=hexc('4A4652'), hi=hexc('B4AEBA'), bump=.4); n = 12; R_ = 1.18
    ob(lathe([(0, .06), (1.40, .06), (1.44, .02), (1.52, .02), (1.56, .08)], 96), STONE('disc', base=hexc('5E5966'), dark=hexc('33303A'), bump=.7)); ob(ring(.86, .022, 80), st, (0, .04, 0)); ob(ring(1.49, .030, 96), st, (0, .02, 0))
    for i in range(n): a = 2 * PI * i / n; me = femur(1.0, .13).copy(); me.materials.clear(); ob(me, st, (R_ * math.cos(a), -.01 - .03 * (i % 2), R_ * math.sin(a)), (0, PI / 2 - a, 0), (.60, .8, .60), seed=1)
    for s in (-1, 1): me = femur(1.0, .11).copy(); me.materials.clear(); ob(me, st, (0, -.02 - .05 * (s > 0), -.12), (0, s * .72, 0), (1.30, 1.0, 1.05), seed=1)
    me = skull(True).copy(); me.materials.clear(); ob(me, st, (0, -.12, .12), (0, 0, 0), (.92, .55, .92), seed=1); prop('bone_ring', 0, 0, 3.2, 3.2, 640, 40)

def candles():
    """Three stub candles with their runs of wax, each on a little iron dish."""
    wx = WAX('cw', base=hexc('E6D3A8')); ir = IRON()
    for k, (h, r) in enumerate(((1.30, .17), (.85, .19), (.55, .21))):
        for o in list(bpy.data.objects): bpy.data.objects.remove(o)
        lights(key=(1, .74, .46), ke=2.6, fe=.5, kd=(0, -.6, 1.2)); R = random.Random(k + 2)
        def f(p, h=h, r=r, dr=[(R.uniform(0, 6.28), R.uniform(.25, .95), R.uniform(.030, .048)) for _ in range(9)]):
            d = np.maximum(np.sqrt(p[..., 0] ** 2 + p[..., 1] ** 2) - r * (1 + .07 * np.sin(p[..., 2] * 6)), np.abs(p[..., 2] - h / 2) - h / 2); d = S(d, ell(p, (0, 0, h + .02), (r * .74, r * .74, .09)), .03)
            for a, L, w in dr: d = U(d, cap(p, (r * math.cos(a), r * math.sin(a), h - .01), (r * 1.06 * math.cos(a), r * 1.06 * math.sin(a), h * (1 - L)), w * .8, w * 1.25), .035)
            return U(d, ell(p, (0, 0, .0), (r * 1.55, r * 1.55, .07)), .06) * .85
        ob(sdf(f, (-.42, -.42, -.1), (.42, .42, h + .1), .012), wx); ob(lathe([(0, -.05), (.30, -.05), (.40, .02), (.42, .02), (.32, -.08), (0, -.08)], 40, 'z'), ir); ob(tube([(0, 0, h - .06), (.005, 0, h + .04), (.02, 0, h + .10)], .014, 4), mat('wick', hexc('1A120C'), hexc('0A0604'), bump=0))
        l = bpy.data.lights.new('p', 'POINT'); l.energy = 9; l.color = (1, .55, .2); l.shadow_soft_size = .08; o = bpy.data.objects.new('p', l); link(o); o.location = (0, -.12, h + .24)
        c = cam(0, h / 2, .96, h + .34, 230 if k == 0 else round(230 * (h + .34) / 1.64)); c.location.z += 0; prop('candle_%d' % k, 0, h / 2 + .02, .96, h + .34, round(230 * max(.96, h + .34) / 1.64), 48)

def torch():
    """An iron basket on a bracket, coals in it."""
    lights(key=(1, .66, .36), ke=2.4, rim=(1, .5, .2), fe=.5, kd=(0, -.5, 1.2)); ir = IRON('ti', base=hexc('5A5054'), dark=hexc('2A2226')); co = mat('coal', hexc('FF9A3A'), hexc('B02808'), hexc('FFE08A'), scale=9, glow=(1, .20, .02, 1), glowe=1.1)
    ob(slab(.34, 1.05, .10, .03, .01, 10, 2), ir, (0, .10, -.62)); [ob(ball(.05, 16, 1, .7, 1), ir, (0, .02, z)) for z in (-.22, -1.0)]; ob(tube([(0, .05, -.95), (0, -.16, -.80), (0, -.22, -.50), (0, -.20, -.25)], .055, 6), ir)
    ob(lathe([(0, -.30), (.16, -.28), (.24, -.18), (.40, .22), (.46, .24), (.46, .30), (.38, .30), (.36, .20)], 40, 'z'), ir, (0, -.20, 0))
    for k in range(9): a = PI * k / 8; ob(tube([(.25 * math.cos(a), -.20 - .25 * math.sin(a), -.16), (.45 * math.cos(a), -.20 - .45 * math.sin(a), .24), (.50 * math.cos(a), -.20 - .5 * math.sin(a), .42)], .022, 4), ir)
    R = random.Random(1); [ob(ball(.12, 10), co, (R.uniform(-.27, .27), -.20 + R.uniform(-.25, .2), .27 + R.uniform(-.03, .05)), (0, 0, 0), R.uniform(.7, 1.1)) for _ in range(16)]
    prop('torch', 0, -.38, 1.2, 1.65, 256, 48)

def sundial():
    """The court's great dial, lying in the floor."""
    lights(key=(1, .84, .56), ke=5.0, kd=(-.75, -.5, .75)); sa = STONE('sand', base=hexc('B08D60'), dark=hexc('6E5232'), hi=hexc('D0B080'), wearc=hexc('E6CDA0')); br = BRASS(); dk = STONE('sand2', base=hexc('7E6040'), dark=hexc('4A3420'), wearc=hexc('A88A60')); bn = BONE()
    ob(lathe([(0, 0), (1.95, 0), (2.0, .06), (2.08, .10), (2.16, .06), (2.2, -.1)], 128, 'z'), sa); ob(lathe([(1.36, .02), (1.40, .07), (1.48, .07), (1.52, .02)], 128, 'z'), br); ob(lathe([(0, .02), (1.34, .02), (1.36, .0)], 96, 'z'), dk)
    for k in range(24):
        a = 2 * PI * k / 24
        if k % 2 == 0: o = ob(slab(.10 if k % 6 else .15, .34, .05, .015), br, (1.74 * math.cos(a), 1.74 * math.sin(a), .03), (PI / 2, 0, a + PI / 2))
        else: ob(ball(.05, 14, 1, 1, .5), br, (1.74 * math.cos(a), 1.74 * math.sin(a), .03))
    for k in range(12): a = 2 * PI * (k + .5) / 12; me = femur(1.0, .08).copy(); me.materials.clear(); ob(me, bn, (.86 * math.cos(a), .86 * math.sin(a), .05), (0, 0, a), (.72, .8, .5))
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new(c) for c in ((0, -.55, 0), (0, .60, 0), (0, .60, 1.05), (0, .42, .95), (0, .30, .60))]); r = bmesh.ops.extrude_face_region(bm, geom=[f]); [setattr(v.co, 'x', .09) for v in r['geom'] if isinstance(v, bmesh.types.BMVert)]; bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.015, segments=2, affect='EDGES'); ob(from_bm(bm), br, (-.045, 0, 0), (0, 0, -.5))
    me = skull(False).copy(); me.materials.clear(); ob(me, bn, (0, -.10, .22), (0, 0, .15), .42); c = cam(0, 0, 4.6, 2.3, 1024); c.location = (0, -17, 9.6); c.rotation_euler = (PI / 2 - .50, 0, 0); mode(0); shot(f'{OUT}/sundial.png', 56, 'Standard', True); im = Image.open(f'{OUT}/sundial.png'); im = im.crop(im.getbbox()); im.save(f'{OUT}/sundial.webp', quality=88); print('PROP sundial', im.size, os.path.getsize(f'{OUT}/sundial.webp') // 1024, 'KB')

def oculus():
    """A round hole in the vault above, broken stones round it, the night behind (the sky is left clear)."""
    lights(key=(.72, .82, 1.0), ke=3.5, fe=.3, kd=(.2, -.6, 1.0)); R = random.Random(5); st = STONE('os', base=hexc('77738A'), dark=hexc('3C3A4C')); n = 22
    for ring_, (rr, d, z) in enumerate(((1.0, .30, 0), (1.34, .36, -.05))):
        for i in range(n): a = 2 * PI * (i + .5 * ring_) / n; ob(slab(2 * PI * rr / n * .96, .33, d, .035, .03, 8, i + ring_ * 30, 2.4, .05), st, (rr * math.cos(a), .1 * ring_, rr * math.sin(a)), (0, PI / 2 - a, 0))
    prop('oculus', 0, 0, 3.2, 3.2, 640, 48)

def _leafstrip(pts, w, m, tw=.6):
    me = bpy.data.meshes.new('l'); n = len(pts); v = []; 
    for i, p in enumerate(pts):
        t = i / (n - 1); ww = w * math.sin(PI * min(1, t * .93 + .07)) ** .7; a = tw * math.sin(t * 5); v += [(p[0] - ww * math.cos(a), p[1] - ww * math.sin(a), p[2]), (p[0], p[1] - ww * .28, p[2]), (p[0] + ww * math.cos(a), p[1] + ww * math.sin(a), p[2])]
    f = [(i * 3 + k, i * 3 + k + 1, i * 3 + k + 4, i * 3 + k + 3) for i in range(n - 1) for k in (0, 1)]; me.from_pydata(v, [], f); me.update(); return me
def kelp():
    lights(key=(.6, 1.0, .9), ke=4.0, fill=(.1, .4, .45), fe=.5, rim=(.3, .9, 1.0)); R = random.Random(2); ms = [mat('k%d' % i, hexc(c), hexc(d), hexc(e), scale=4, rough=.45, bump=.3, coat=.4) for i, (c, d, e) in enumerate((('2E7A58', '123A2E', '5AB07A'), ('3E8A4E', '18402A', '7CC070'), ('6A6A32', '34341A', 'A0A050')))]
    for s in range(7):
        x0 = R.uniform(-.34, .34); H = R.uniform(2.0, 3.6); ph = R.uniform(0, 6); am = R.uniform(.08, .20); P = lambda t: (x0 + am * math.sin(t * 6 + ph) * t * 1.6, .1 * s - .3, H * t); m = ms[s % 3]; ob(tube([P(t) for t in np.linspace(0, 1, 40)], .022, 4, lambda t: 1 - .6 * t), m)
        for k in range(13): t = .08 + k * .07; q = P(min(t, 1)); sd = 1 if k % 2 else -1; L = R.uniform(.34, .52) * (1.1 - .5 * t); ob(_leafstrip([(q[0] + sd * L * u * (1 - .3 * u), q[1] - .05 * u, q[2] + L * (.9 * u - .25 * u * u) + .03 * math.sin(u * 9 + k)) for u in np.linspace(0, 1, 12)], .062, m), m); 
        for k in range(4): t = .2 + k * .2; q = P(t); ob(ball(.042, 12), ms[2], (q[0] + .05, q[1] - .05, q[2]))
    prop('kelp', 0, 1.80, 1.5, 3.8, 640, 48)
def vines():
    lights(key=(.8, .78, 1.0), ke=3.8, rim=(.75, .4, 1.0), re=2.6); R = random.Random(8); br = WOOD('vine', 2, base=hexc('5A4A34'), dark=hexc('2A2016')); lf = [mat('lf%d' % i, hexc(c), hexc(d), hexc(e), scale=4, rough=.6, bump=.3) for i, (c, d, e) in enumerate((('3C6E3A', '16301C', '6A9E52'), ('2E5A44', '122A22', '528A66')))]
    pe = mat('petal', hexc('B878F0'), hexc('6A30A8'), hexc('E8C8FF'), scale=3, rough=.5, bump=.1, glow=hexc('A050F0'), glowe=.55); ye = mat('heart', hexc('FFE070'), hexc('E0A020'), bump=0, glow=hexc('FFD040'), glowe=2.5)
    for v in range(5):
        x0 = -.75 + v * .34 + R.uniform(-.06, .06); L = [3.2, 2.5, 2.9, 1.7, 1.1][v]; ph = R.uniform(0, 6); P = lambda t: (x0 + .10 * math.sin(t * 7 + ph), -.08 * v + .04 * math.cos(t * 9 + ph), .1 - L * t); ob(tube([P(t) for t in np.linspace(0, 1, 50)], .026, 4, lambda t: 1.1 - .7 * t), br)
        for k in range(int(L * 9)):
            t = (k + .5) / (L * 9); q = P(t); sd = 1 if k % 2 else -1; s = R.uniform(.13, .20); a0 = R.uniform(-.3, .3); ob(_leafstrip([(q[0] + sd * s * 1.25 * u * math.cos(a0), q[1] - .06 * u - .03, q[2] - s * (.35 * u + .75 * u * u) + s * .2 * math.sin(a0)) for u in np.linspace(0, 1, 10)], s * .42, None, .3), lf[(k + v) % 2])
        q = P(1.0)
        for j in range(6): a = j * PI / 3 + .3; ob(_leafstrip([(q[0] + .22 * u * math.cos(a), q[1] - .12 - .10 * u * u, q[2] - .06 + .22 * u * math.sin(a)) for u in np.linspace(0, 1, 10)], .085, None, .2), pe)
        ob(ball(.045, 14), ye, (q[0], q[1] - .17, q[2] - .06))
    prop('vines', 0, -1.55, 2.1, 3.5, 640, 48)

def plinth():
    """What a won relic lands on: a round altar of carved stone, a band of skulls round it, candles on its step."""
    lights(key=(1, .84, .6), ke=3.2, fe=.3, kd=(0, -.55, 1.2)); st = STONE('pl', base=hexc('8A8088'), dark=hexc('48424C'), bump=.5); s2 = STONE('pl2', base=hexc('6E6670'), dark=hexc('3A353E'), bump=.6); g = GOLD(); bn = BONE(base=hexc('CDB994')); wx = WAX(); ir = IRON()
    ob(lathe([(0, .02), (1.30, .02), (1.34, .0), (1.36, -.04), (1.36, -.13), (1.30, -.17), (1.16, -.20)], 96, 'z'), st); ob(lathe([(1.02, .022), (1.05, .045), (1.10, .045), (1.13, .022)], 96, 'z'), g)
    ob(lathe([(1.14, -.18), (1.12, -.24), (1.12, -.72), (1.18, -.80)], 96, 'z'), s2); ob(lathe([(1.18, -.78), (1.52, -.78), (1.56, -.82), (1.56, -.96), (1.52, -1.0), (1.80, -1.0), (1.84, -1.04), (1.84, -1.20), (0, -1.2)], 96, 'z'), st)
    for i in range(9): a = PI * (i + .5) / 9; me = skull(i % 2 == 0).copy(); me.materials.clear(); ob(me, bn, (-1.12 * math.cos(a), -1.10 * math.sin(a), -.47), (.05, 0, a - PI / 2), .46)
    for i in range(14): a = 2 * PI * i / 14; ob(ball(.040, 14, 1, 1, .6), g, (1.21 * math.cos(a), 1.21 * math.sin(a), .02))
    for x, y, h, r in ((-1.62, -.42, .42, .10), (-1.42, -.86, .26, .11), (1.62, -.42, .34, .10), (1.40, -.88, .46, .10), (-1.70, .0, .24, .10), (1.72, .0, .22, .10)):
        ob(rod(r, h, 24, bev=.03, rough=.012, cuts=8, seed=x), wx, (x, y, -1.0 + h / 2)); ob(lathe([(0, 0), (r * 1.5, 0), (r * 1.6, .03)], 24, 'z'), wx, (x, y, -1.02)); ob(ball(.045, 14, .8, .8, 1.7), mat('flame', hexc('FFC060'), hexc('FF8020'), bump=0, glow=(1, .45, .12, 1), glowe=9.0), (x, y, -1.0 + h + .08)); l = bpy.data.lights.new('p', 'POINT'); l.energy = 5; l.color = (1, .55, .2); l.shadow_soft_size = .05; o = bpy.data.objects.new('p', l); link(o); o.location = (x, y - .05, -1.0 + h + .16)
    c = cam(0, -.45, 3.9, 1.95, 760); c.location = (0, -18, 6.6); c.rotation_euler = (PI / 2 - .38, 0, 0); mode(0); shot(f'{OUT}/plinth.png', 40, 'Standard', True); im = Image.open(f'{OUT}/plinth.png'); im = im.crop(im.getbbox()); im.save(f'{OUT}/plinth.webp', quality=90); print('PROP plinth', im.size, os.path.getsize(f'{OUT}/plinth.webp') // 1024, 'KB')

def paper_lantern():
    """Lantern Night's lantern: oiled red paper on thin ribs, a flame inside, gold caps, a tassel."""
    lights(key=(1, .8, .6), ke=2.0, fe=.4, rim=(1, .6, .4)); g = GOLD(); pp = mat('oil', hexc('D8281C'), hexc('8E100E'), hexc('F0603A'), scale=3, rough=.5, bump=.1, vary=0); nt = pp.node_tree; N = nt.nodes; L = nt.links
    lw = N.new('ShaderNodeLayerWeight'); lw.inputs[0].default_value = .35; rm = N.new('ShaderNodeValToRGB'); rm.color_ramp.elements[0].color = (1, .42, .08, 1); rm.color_ramp.elements[0].position = .10; rm.color_ramp.elements[1].color = (.30, .012, .008, 1); rm.color_ramp.elements[1].position = .62; e = rm.color_ramp.elements.new(.32); e.color = (.86, .10, .02, 1); L.new(lw.outputs['Facing'], rm.inputs[0])
    b = next(n for n in N if n.type == 'BSDF_PRINCIPLED'); L.new(rm.outputs[0], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = 1.1
    n = 18; pr = [(.92 * math.sin(t) ** .72, .74 * math.cos(t)) for t in np.linspace(.36, PI - .36, 22)]; bm = bmesh.new(); seg = n * 6; rows = []
    for r, h in pr: rows.append([bm.verts.new((r * (1 - .055 * abs(math.sin(a * n / 2)) ** .6) * math.cos(a), r * (1 - .055 * abs(math.sin(a * n / 2)) ** .6) * math.sin(a), h)) for a in np.arange(seg) * 2 * PI / seg])
    for q, w in zip(rows, rows[1:]):
        for i in range(seg): bm.faces.new((q[i], q[(i + 1) % seg], w[(i + 1) % seg], w[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); ob(from_bm(bm), pp)
    for z, k in ((.74, 1), (-.74, -1)): ob(lathe([(0, .10 * k), (.30, .10 * k), (.40, .05 * k), (.42, -.04 * k), (.36, -.06 * k)], 48, 'z'), g, (0, 0, z)); ob(ring(.34, .030, 40), g, (0, 0, z + .10 * k), (PI / 2, 0, 0))
    ob(tube([(0, 0, .82), (0, 0, 1.30)], .024, 4), g); ob(ball(.10, 18), g, (0, 0, -.96)); rd = CLOTH('tas', base=hexc('B01C18'), dark=hexc('5A0A0A')); R = random.Random(1)
    for i in range(26): a = R.uniform(0, 6.28); q = R.uniform(.01, .09); ob(tube([(q * .5 * math.cos(a), q * .5 * math.sin(a), -1.0), (q * math.cos(a), q * math.sin(a), -1.2), (q * 1.15 * math.cos(a), q * math.sin(a), -1.52 - R.uniform(0, .10))], .016, 3), rd)
    prop('paper_lantern', 0, -.15, 2.1, 3.0, 448, 40)

def altar():
    """The curse altar (curse_altar.gd puts the skulls on its two steps): 4.4 x 2.2, looked at from 14 degrees above."""
    lights(key=(1, .62, .48), ke=3.2, fill=(.5, .30, .42), fe=.45, rim=(1, .25, .2), re=1.4); st = [STONE('a%d' % i, base=hexc(c), dark=hexc(d), scale=5.0, bump=.7, vary=.06) for i, (c, d) in enumerate((('5A505C', '322A36'), ('6A606E', '3C3442'), ('4E4652', '2A222E')))]; g = GOLD(); R = random.Random(2)
    ob(slab(4.12, .085, .74, .02, .008, 30, 3), st[1], (0, 0, .857)); ob(slab(3.98, .15, .60, .015, .006, 24, 4), st[2], (0, .02, .745))                                            # the front step: a lip over its block
    ob(slab(3.76, .085, .70, .02, .008, 30, 5), st[1], (0, .60, 1.407)); ob(slab(3.60, .47, .40, .012, .006, 24, 6), mat('dk', hexc('241C28'), hexc('120E16'), bump=.4), (0, .70, 1.13))      # the back step, a row of thigh bones holding it up
    fe = femur(1.0, .11).copy(); fe.materials.clear(); bo = BONE(base=hexc('A08E6E'), dark=hexc('50402A'))
    for k in range(21): ob(fe, bo, (-1.70 + k * .17, .40, 1.13), (0, PI / 2, R.uniform(-.2, .2)), .42)
    ob(slab(3.80, .74, .5, .02, .008, 26, 30), st[0], (0, .02, .37)); ob(slab(3.40, .60, .1, .03, .0), mat('in', hexc('3A2E3C'), hexc('1C141E'), scale=2.4, bump=.5), (0, -.20, .36))
    for s in (-1, 1): ob(slab(.26, .74, .58, .02, .008, 10, 40 + s), st[1], (s * 1.90, .02, .37)); put = skull(False).copy(); put.materials.clear(); ob(put, st[1], (s * 1.90, -.30, .42), (0, 0, 0), .30)
    for z in (.05, .67): ob(slab(3.46, .045, .04, .012), g, (0, -.24, z))
    for s in (-1, 1): ob(slab(.045, .66, .04, .012), g, (s * 1.71, -.24, .36))
    wx = WAX('rw', base=hexc('8C1A20'), dark=hexc('4A080E'), hi=hexc('B8383C')); fl = mat('flame', hexc('FFC060'), hexc('FF8020'), bump=0, glow=(1, .45, .10, 1), glowe=2.2)
    for x, y, h in ((-2.0, -.12, .30), (-1.93, .14, .46), (2.0, -.12, .36), (1.93, .14, .24)): ob(rod(.062, h, 18, bev=.02, rough=.008, cuts=6, seed=x + y), wx, (x, y, .90 + h / 2)); ob(ball(.032, 12, .8, .8, 1.9), fl, (x, y, .90 + h + .065)); l = bpy.data.lights.new('p', 'POINT'); l.energy = 5; l.color = (1, .5, .2); l.shadow_soft_size = .05; o = bpy.data.objects.new('p', l); link(o); o.location = (x, y - .10, .90 + h + .16)
    t = math.radians(14); c = cam(0, 1.02, 4.4, 2.2, 880); c.location = (0, -18 * math.cos(t), 18 * math.sin(t)); c.location.x += 0; up = Vector((0, math.sin(t), math.cos(t))); c.location = Vector(c.location) + up * 1.02; c.rotation_euler = (PI / 2 - t, 0, 0); mode(0); shot(f'{OUT}/altar.png', 48, 'Standard', True); im = Image.open(f'{OUT}/altar.png'); im.save(f'{OUT}/altar.webp', quality=90, method=4); print('PROP altar', im.size, os.path.getsize(f'{OUT}/altar.webp') // 1024, 'KB')
def curse_skulls():
    """A skull for each Curse: plain, gold and crowned (Heroic), horned; asleep and lit."""
    for n in ('plain', 'gold', 'horn'):
        for on in (0, 1):
            clear(); lights(key=(1, .80, .66) if not on else (1, .52, .36), ke=3.6 if not on else 3.0, fill=(.5, .36, .46), fe=.4, rim=(1, .3, .22), re=2.0); b = GOLD(rough=.30, metal=.7, base=hexc('E0A838')) if n == 'gold' else BONE(base=hexc('C8B48E'), dark=hexc('705838')); g = GOLD(rough=.28); me = skull(True).copy(); me.materials.clear(); ob(me, b, (0, 0, .5))
            if n == 'gold':
                for k in range(7): a = PI * (k + .5) / 7; ob(lathe([(.06, 0), (.045, .13), (0, .30 + .10 * (k == 3))], 10, 'z'), g, (-.40 * math.cos(a), -.05 - .36 * math.sin(a), .90))
                ob(tube([(-.42 * math.cos(a), -.05 - .38 * math.sin(a), .90) for a in np.linspace(-.3, PI + .3, 40)], .055, 6), g); ob(ball(.055, 14), mat('rb', hexc('C01830'), hexc('500814'), rough=.1, bump=0, glow=hexc('C01830'), glowe=.5, coat=1), (0, -.47, .90))
            if n == 'horn': [ob(tube([(s * .30, 0, .78), (s * .50, 0, .88), (s * .62, -.03, 1.04), (s * .60, -.08, 1.24), (s * .50, -.12, 1.38)], .105, 7, lambda t: 1 - .92 * t), mat('ho', hexc('4A2A22'), hexc('1C0E0C'), hexc('7A4A38'), scale=8, stretch=(1, 1, 5), rough=.5), sc=(1, 1, 1)) for s in (-1, 1)]
            if on:
                f = mat('eye', hexc('FF4010'), hexc('FF2000'), bump=0, glow=(1, .07, .008, 1), glowe=1.5)
                for s in (-1, 1): ob(ball(.052, 14), f, (s * .185, -.235, .465)); l = bpy.data.lights.new('p', 'POINT'); l.energy = 3.2; l.color = (1, .14, .04); l.shadow_soft_size = .04; o = bpy.data.objects.new('p', l); link(o); o.location = (s * .19, -.52, .46)
                l = bpy.data.lights.new('p', 'POINT'); l.energy = 16; l.color = (1, .10, .04); l.shadow_soft_size = .2; o = bpy.data.objects.new('p', l); link(o); o.location = (0, -.9, -.35)
            cam(0, .66, 1.5, 1.5, 300); mode(0); f = 'curse_' + n + ('_on' if on else ''); shot(f'{OUT}/{f}.png', 48, 'Standard', True); im = Image.open(f'{OUT}/{f}.png').resize((224, 224), Image.LANCZOS)
            if on:       # the eyes' glow
                from PIL import ImageFilter; a = np.asarray(im).astype(np.float32) / 255; h = np.clip((a[..., 0] - .85) / .1, 0, 1) * np.clip((.32 - a[..., 1]) / .1, 0, 1) * (a[..., 3] > .5) * (np.mgrid[0:224, 0:224][0] > 95); w = sum(np.asarray(Image.fromarray((h * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))).astype(np.float32) / 255 * k for r, k in ((2.5, 1.0), (8, 1.4))); w = np.clip(w, 0, 1)[..., None] * a[..., 3:]; a[..., :3] = 1 - (1 - a[..., :3]) * (1 - w * np.array([1, .30, .06])); im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), 'RGBA')
            im.save(f'{OUT}/{f}.webp', quality=90, method=4); print('PROP', f, os.path.getsize(f'{OUT}/{f}.webp') // 1024, 'KB', flush=True)

if __name__ == '__main__':
    clear(); globals()[sys.argv[1]]()
