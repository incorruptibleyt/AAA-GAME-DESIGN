"""The little pictures of what you win: coins, a purse, a chest of gold, bones, goals, medals.
python prizes.py NAME...   (see mkit.py). They are the pictures LookShots shows for a prize."""
from mkit import *
from mathutils import Vector
from props import coins, _coin, sword
import props

def rubies(): return [mat('r%d' % i, hexc(c), hexc(d), hexc(e), rough=.1, bump=0, glow=hexc(c), glowe=.25, coat=1) for i, (c, d, e) in enumerate((('C01830', '500814', 'FF9AA4'), ('1878C0', '08305A', '9AD4FF'), ('18A860', '084A28', '9AFFC8')))]
def GOLD(n='pg', **k):
    # (brighter than the walls' gold: these are seen small, on dark cards)
    import mkit; return mkit.GOLD(n, **dict(dict(base=hexc('F2BC3E'), dark=hexc('A5661A'), hi=hexc('FFE9A0'), metal=.72, rough=.34, grime=.35, vary=.04, wearc=hexc('FFE79A')), **k))
def crisp(o, a=.5): o.data.set_sharp_from_angle(angle=a); return o
def put(me, m, *a, **k): me = me.copy(); me.materials.clear(); return ob(me, m, *a, **k)
def heap(hf, n, R, sp, g, r=.12, y0=-1, y1=1):
    N = 60; xs = np.linspace(-sp, sp, N); ys = np.linspace(y0, y1, N); me = bpy.data.meshes.new('h'); me.from_pydata([(x, y, hf(x, y) - .05) for x in xs for y in ys], [], [(i * N + j, (i + 1) * N + j, (i + 1) * N + j + 1, i * N + j + 1) for i in range(N - 1) for j in range(N - 1)]); me.update()
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -.02], context='VERTS'); bm.to_mesh(me); bm.free(); ob(me, GOLD('g2', base=hexc('B87E28'), dark=hexc('5E370E'))); coins(n, R, lambda x, y: hf(x, y) if hf(x, y) > .015 else -1, sp, [g], r, y0, y1)
def big_coin(at, rt, r, g):
    """A coin you can read: a raised rim, a skull on it."""
    e = bpy.data.objects.new('e', None); link(e); e.location = at; e.rotation_euler = rt
    ps = [crisp(ob(lathe([(q * r / .3, z * r / .3) for q, z in ((0, .05), (.29, .062), (.30, .045), (.30, -.045), (.285, -.066), (.250, -.066), (.235, -.040), (.205, -.034), (.195, -.044), (.185, -.034), (0, -.022))], 64, 'y'), g)), put(skull(False), g, (0, -.024 * r / .3, .01 * r), (0, 0, 0), (r * .98, r * .46, r * .98))]
    for p in ps: p.parent = e
L = dict(key=(1, .86, .62), ke=4.2, kd=(-.35, -.8, 1.0))
def coin(): lights(**L); big_coin((0, 0, .3), (0, 0, .45), .3, GOLD(rough=.26)); show('coin', .3, .75, .12)
def coins_():
    lights(**L); R = random.Random(4); g = GOLD(rough=.26); hf = lambda x, y: .42 * math.exp(-(x / .55) ** 2 - (y / .5) ** 2) - .03; heap(hf, 210, R, .95, g, .13, -.8, .8); big_coin((-.42, -.66, .24), (-.35, 0, -.22), .27, g); big_coin((.40, -.62, .22), (-.42, .3, .28), .25, g); big_coin((.02, -.35, .60), (-.55, -.2, .05), .25, g); show('coins', .22, 2.3, .42)
def gems():
    lights(**L); R = random.Random(5); g = GOLD(rough=.26); ru = rubies(); hf = lambda x, y: .52 * math.exp(-(x / .58) ** 2 - (y / .5) ** 2) - .03; heap(hf, 230, R, .95, g, .13, -.8, .8); big_coin((-.44, -.64, .24), (-.35, 0, -.22), .25, g); big_coin((.46, -.58, .22), (-.42, .3, .28), .24, g)
    for k, (x, y, r) in enumerate(((0, -.12, .20), (-.40, -.36, .11), (.36, -.30, .12), (.06, -.62, .12), (-.70, -.30, .09), (.76, -.22, .09))): ob(lathe([(0, r * .55), (r * .62, r * .55), (r, r * .12), (0, -r * .95)], 8, 'z'), ru[k % 3], (x, y, hf(x, y) + r * .55), (-.55, R.uniform(-.3, .3), R.random()), smooth=False)
    show('gems', .24, 2.3, .42)
def purse():
    lights(**L); R = random.Random(6); g = GOLD(rough=.26); le = CLOTH('le', base=hexc('8A4B26'), dark=hexc('46220F'), hi=hexc('B0683A'), rough=.6, scale=5, bump=.35, sheen=.2); n = 14
    prof = [(0, 0), (.34, .02), (.52, .14), (.57, .32), (.50, .52), (.34, .68), (.17, .78), (.13, .83), (.17, .90), (.27, 1.02), (.25, 1.03), (.10, .88)]; me = lathe(prof, 112, 'z')
    for v in me.vertices:
        a = math.atan2(v.co.y, v.co.x); k = max(0, min(1, (v.co.z - .30) / .5)); f = 1 + .11 * k * math.sin(a * n) + .03 * math.sin(a * 3 + 1); v.co.x *= f; v.co.y *= f
    ob(me, le); ob(ring(.165, .035, 48), g, (0, 0, .83), (PI / 2, 0, 0)) if False else ob(tube([(.175 * math.cos(a), .175 * math.sin(a), .83) for a in np.arange(40) * PI / 20], .034, 5, cyc=True), RUST('cord', base=hexc('C89040'), dark=hexc('7A5018')))
    put(skull(False), g, (0, -.545, .36), (.10, 0, 0), (.36, .16, .36)); hf = lambda x, y: .16 * math.exp(-((x - .55) / .34) ** 2 - ((y + .45) / .3) ** 2) - .02; heap(hf, 46, R, 1.0, g, .12, -.95, .2); big_coin((-.42, -.62, .16), (-.62, .1, -.2), .19, g); show('purse', .45, 2.0, .28, yaw=.12)
def hoard():
    lights(**L); R = random.Random(8); g = GOLD(rough=.26); w = WOOD('w', 0, base=hexc('7A4A26'), dark=hexc('3A200E')); ir = BRASS(); ru = rubies(); W, D, H = 1.5, .95, .62
    for y, d in ((-D / 2, .07), (D / 2, .07)):
        for k in range(3): ob(slab(W, H / 3 - .012, d, .02, .01, 14, k + y), w, (0, y, H / 3 * (k + .5)))
    for x in (-W / 2 + .03, W / 2 - .03):
        for k in range(3): ob(slab(D - .06, H / 3 - .012, .07, .02, .01, 10, k + x), w, (x, 0, H / 3 * (k + .5)), (0, 0, PI / 2))
    for x in (-W / 2 + .06, 0, W / 2 - .06): ob(slab(.13, H + .04, .05, .015), ir, (x, -D / 2 - .04, H / 2)); [ob(ball(.028, 12), g, (x, -D / 2 - .07, z)) for z in (.09, H - .07)]
    ob(slab(W + .02, .07, .05, .012), ir, (0, -D / 2 - .035, H)); lid = bpy.data.objects.new('lid', None); link(lid); lid.location = (0, D / 2 + .02, H); lid.rotation_euler = (-1.75, 0, 0); n = 9
    for k in range(n): a = PI * (k + .5) / n; o = ob(slab(W, PI * D / 2 / n * 1.02, .06, .015, .01, 14, 20 + k), w, (0, -D / 2 - D / 2 * math.cos(a), .02 + D * .42 * math.sin(a)), (PI / 2 - (PI / 2 - a), 0, 0)); o.rotation_euler = (a - PI / 2 + PI / 2, 0, 0); o.parent = lid
    for x in (-W / 2 + .06, 0, W / 2 - .06): o = ob(tube([(x, -D / 2 - (D / 2 + .03) * math.cos(a), .02 + (D * .42 + .03) * math.sin(a)) for a in np.linspace(0, PI, 17)], .045, 4), ir); o.parent = lid
    hf = lambda x, y: (H - .02 + .30 * math.exp(-(x / .55) ** 2 - (y / .5) ** 2)) if abs(x) < W / 2 - .08 and abs(y) < D / 2 - .06 else -1; coins(330, R, hf, .72, [g], .12, -.44, .44); ob(slab(W - .15, .05, D - .1, 0), GOLD('g3', base=hexc('B87E28'), dark=hexc('5E370E')), (0, 0, H - .02)); hf2 = lambda x, y: .13 * math.exp(-((x + .35) / .4) ** 2 - ((y + .85) / .24) ** 2) - .015; heap(hf2, 40, R, .95, g, .12, -1.2, -.5)
    big_coin((.18, -.40, H + .20), (-.5, .1, .1), .20, g); big_coin((-.30, -.36, H + .17), (-.6, -.3, -.2), .18, g); [ob(ball(.075, 7, 1, 1, .85), ru[k % 3], (x, y, hf(x, y) + .07), (R.random(), R.random(), 0), smooth=False) for k, (x, y) in enumerate(((.44, -.2), (-.48, -.12), (0, .05), (.30, .18)))]; show('hoard', .52, 2.4, .36, yaw=.32)
def lucky():
    """A Lucky Start: a four-leaf clover cut from green glass, set in gold."""
    lights(key=(1, .95, .85), ke=4.6, kd=(-.4, -.9, .9)); g = GOLD(rough=.24); gl = mat('gl', hexc('27B45A'), hexc('0B5A2A'), hexc('9CF5B0'), rough=.08, bump=0, glow=hexc('1FC060'), glowe=.45, coat=1)
    def lf(q, f, fat):   # one leaf of the four: two round lobes run together to a point
        x, y, z = np.abs(q[..., 0]), q[..., 1] * f, q[..., 2]; a = np.sqrt((x - .125) ** 2 + y ** 2 + (z - .40) ** 2) - (.165 + fat); t = np.clip(z / .40, 0, 1); b = np.sqrt((x - .10 * t) ** 2 + y ** 2 + (z - .40 * t) ** 2) - (.02 + .12 * t + fat); k = .05; h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return (b * (1 - h) + a * h - k * h * (1 - h)) / f ** .5
    big = sdf(lambda q: lf(q, 3.0, .034), (-.36, -.12, -.06), (.36, .12, .64), .012, 'lg'); sm = sdf(lambda q: lf(q, 1.55, 0.0), (-.36, -.16, -.02), (.36, .16, .62), .010, 'ls')
    for q in range(4): put(big, g, (0, .03, .62), (0, q * PI / 2 + PI / 4, 0)); put(sm, gl, (0, -.01, .62), (0, q * PI / 2 + PI / 4, 0))
    ob(tube([(0, .02, .60), (.05, .02, .30), (.18, .02, .06)], .05, 6, lambda t: 1 - .35 * t), g); big_coin((0, -.10, .62), (0, 0, 0), .15, g); show('lucky', .62, 1.7, .10, yaw=.22)
def bones():
    lights(**L); b = BONE(); put(femur(1.0, .10), b, (0, .14, .42), (0, .62, 0), 1.25); put(femur(1.0, .10), b, (0, .22, .42), (0, -.62 + PI, 0), 1.25); put(skull(True), b, (0, -.12, .55), (0, 0, .12), 1.0); show('bones', .5, 1.9, .06)
def goals():
    """Today's goals: a scroll with three seals."""
    lights(**L); pa = PAPER(); w, h = 1.0, 1.16; n = 26; me = bpy.data.meshes.new('s'); R = random.Random(2)
    vs = [(-w / 2 + w * i / n + .014 * math.sin(j * 1.9 + i) * (i in (0, n)), -.05 * math.sin(PI * j / n) - .02 * math.sin(i * .5), .12 + h * j / n) for j in range(n + 1) for i in range(n + 1)]; me.from_pydata(vs, [], [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(n) for i in range(n)]); me.update(); o = ob(me, pa); s = o.modifiers.new('s', 'SOLIDIFY'); s.thickness = .02
    wo = WOOD('ro', 0, base=hexc('6E4526'), dark=hexc('321C0E')); g = GOLD()
    for z in (.12, 1.28): ob(rod(.085, w + .06, 28, 'x'), pa, (0, .03, z)); ob(rod(.05, w + .28, 20, 'x'), wo, (0, .03, z)); [ob(ball(.082, 20), g, (s * (w / 2 + .16), .03, z)) for s in (-1, 1)]
    wx = [WAX('w%d' % i, base=hexc(c), dark=hexc(d), hi=hexc(e), rough=.3) for i, (c, d, e) in enumerate((('2E9A4A', '0F4A20', '6AD084'),) * 3)]; ink = mat('ink', hexc('3A2414'), hexc('2A180C'), rough=.9, bump=0)
    for k in range(3):
        z = 1.02 - k * .32; bl = lathe([(0, .055), (.075, .05), (.085, .065), (.12, .06), (.14, .03), (.135, 0)], 44, 'z')
        for v in bl.vertices: a = math.atan2(v.co.y, v.co.x); q = 1 + .06 * math.sin(a * 3 + k) + .03 * math.sin(a * 5 + k * 2); v.co.x *= q; v.co.y *= q
        ob(bl, wx[k], (-.28, -.05 - .05 * math.sin(PI * (z - .12) / h), z), (PI / 2, 0, 0)); ck = tube([(-.05, 0, .0), (-.012, 0, -.045), (.062, 0, .055)], .016, 4); ob(ck, GOLD('ck', rough=.3), (-.28, -.118 - .05 * math.sin(PI * (z - .12) / h), z))
        for q, l in ((.045, .46), (-.045, .34)): ob(rod(.017, l, 8, 'x'), ink, (-.06 + l / 2, -.045 - .05 * math.sin(PI * (z - .12) / h), z + q))
    show('goals', .70, 1.9, .10, yaw=.22)
def feats():
    """The Feats: a gold cup with a skull on it."""
    lights(**L); g = GOLD(rough=.24); d = WOOD('ba', 0, base=hexc('4A2C1A'), dark=hexc('1E1008')); ob(slab(.62, .20, .62, .03, .01, 8), d, (0, 0, .10)); ob(slab(.70, .05, .70, .015), g, (0, 0, .02)); ob(slab(.34, .11, .02, .01), g, (0, -.315, .11))
    ob(lathe([(0, .20), (.22, .20), (.22, .24), (.10, .30), (.055, .40), (.075, .45), (.055, .50), (.12, .57), (.29, .70), (.36, .90), (.385, 1.12), (.42, 1.15), (.41, 1.18), (.35, 1.17), (.33, .95), (.25, .75), (0, .66)], 72, 'z'), g)
    for s in (-1, 1): ob(tube([(s * (.37 - .09 * a / PI + .29 * math.sin(a) ** .8), 0, .90 + .19 * math.cos(a)) for a in np.linspace(0, PI, 24)], .036, 6), g)
    put(skull(False), g, (0, -.33, .94), (0, 0, 0), (.42, .22, .42)); ru = rubies(); [ob(ball(.032, 14), ru[0], (.41 * math.cos(a), .41 * math.sin(a), 1.155)) for a in np.arange(12) * PI / 6]; show('feats', .60, 1.7, .14, yaw=.12)
LEAGUE = {'0': ('B8743C', '5E3216', 'E6A66C', 'C04A20'), '1': ('BCC4D2', '666C7A', 'F2F6FF', '3A78C8'), '2': ('D9A441', '7A4E17', 'F7D98A', 'C01830'), '3': ('58C8E0', '14566E', 'C8F6FF', '20C8E8'), '4': ('D8C7A0', '8E7550', 'EFE4C6', '9A40E0')}
def league(k='0'):
    """The five leagues' medals: more of a medal with each."""
    k = str(k); i = int(k); c, d, e, j = LEAGUE[k]; lights(key=(1, .90, .74), ke=4.6, kd=(-.4, -.9, .9)); m = mat('lm', hexc(c), hexc(d), hexc(e), scale=4, rough=.26, metal=.95, bump=.15, wear=.5, wearc=hexc(e), gloss=.9, grime=.6) if i < 3 else (mat('lm', hexc(c), hexc(d), hexc(e), rough=.08, bump=0, glow=hexc(c), glowe=.18, coat=1) if i == 3 else BONE()); g = GOLD(rough=.24) if i > 1 else m; jw = mat('jw', hexc(j), hexc(d), hexc('FFFFFF'), rough=.06, bump=0, glow=hexc(j), glowe=.7, coat=1)
    hx = lambda r, a0=PI / 2: [(r * math.cos(a0 + q * PI / 3), r * math.sin(a0 + q * PI / 3)) for q in range(6)]
    ob(flat(hx(.62), .14, .035, 3), g, (0, .03, .7)); ob(flat(hx(.51), .16, .02, 3), mat('en', hexc('1C1626'), hexc('0C0812'), bump=.1, rough=.35, coat=1), (0, .0, .7)); [ob(ball(.045, 16), g, (x, -.05, .7 + z)) for x, z in hx(.565)]; put(skull(True), m, (0, -.08, .72), (0, 0, 0), (.74, .40, .74)); [ob(ball(.050, 14), jw, (s * .137, -.185, .695)) for s in (-1, 1)]
    if i >= 1: [ob(flat([(s * x, z) for x, z in ((0, -.045), (l * .6, -.075), (l, .02), (l * .8, .055), (0, .045))][::s], .06, .016), g, (s * .50, .06 + .02 * q, .60 + q * .085), (0, -s * (.05 + q * .27), 0)) for s in (-1, 1) for q in range(min(4, i + 2)) for l in (.62 - .07 * q,)]
    if i >= 2:
        for q in range(5): a = PI * (q + .5) / 5; ob(lathe([(.045, 0), (.032, .10), (0, .22 + .05 * (q == 2))], 10, 'z'), g, (-.21 * math.cos(a), -.11 - .05 * math.sin(a), 1.03 + .02 * math.sin(a)), (0, -.35 * math.cos(a), 0))
        ob(tube([(-.23 * math.cos(a), -.09 - .08 * math.sin(a), 1.02) for a in np.linspace(0, PI, 24)], .032, 5), g); ob(ball(.04, 14), jw, (0, -.19, 1.03))
    if i >= 3: [put(femur(1.0, .09), BONE() if i == 4 else g, (0, .10, .66), (0, s * .9, 0), 1.42) for s in (-1, 1)]
    show('league_' + k, .7, 2.1, .06, yaw=.0)
def relic_plinth(): pass
if __name__ == '__main__':
    for n in sys.argv[1:]:
        clear(); a = n.split(':'); globals()[{'coins': 'coins_'}.get(a[0], a[0])](*a[1:])
