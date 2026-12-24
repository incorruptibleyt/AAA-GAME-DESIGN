"""The things that stand round a hero on the Heroes and Style screens. python sets.py NAME...   (see mkit.py)

Each is one see-through picture, seen the way the game's camera sees it, with its lights on it. Beside the
pictures it writes sets.json: the picture's edges round the thing's own foot (or hook), in metres, which
scripts/set_cards.gd holds."""
import json
from props import *
from props import _sheet
from mathutils import Matrix
TILT = .096        # (how far the game's camera looks down)

def group(at=(0, 0, 0), rt=(0, 0, 0), sc=1.0):
    e = bpy.data.objects.new('g', None); link(e); e.location = at; e.rotation_euler = rt; e.scale = (sc,) * 3; return e
class into:
    """with into(empty): everything made inside hangs on it."""
    def __init__(s, e): s.e = e
    def __enter__(s): s.old = set(bpy.data.objects); return s.e
    def __exit__(s, *a):
        for o in bpy.data.objects:
            if o not in s.old and o.parent is None and o is not s.e: o.parent = s.e
def put(me, m, *a, **k): me = me.copy(); me.materials.clear(); return ob(me, m, *a, **k)
def crisp(o, a=.6): o.data.set_sharp_from_angle(angle=a); return o
def hall(key=(1, .84, .62), ke=4.6, rim=(.55, .5, 1.0), re=2.2, fe=.45, side=1): lights(key=key, ke=ke, fe=fe, rim=rim, re=re, kd=(side * .55, -1.0, 1.05))

def snap(name, box, px, yaw=0.0, samples=40, paint=False, soft=0.0):
    """box: x0, z0, x1, z1 round the origin, generous; the picture is cut to what is in it."""
    x0, z0, x1, z1 = box; w, h = x1 - x0, z1 - z0; c = cam(0, 0, w, h, px); d = 18
    q = Matrix.Rotation(yaw, 4, 'Z') @ Matrix.Rotation(PI / 2 - TILT, 4, 'X'); c.matrix_world = q @ Matrix.Translation(((x0 + x1) / 2, (z0 + z1) / 2, d))
    mode(0); shot(f'{OUT}/{name}.png', samples, 'Standard', True); im = Image.open(f'{OUT}/{name}.png'); W, H = im.size
    al = np.asarray(im)[..., 3] > 6; ys = np.where(al.any(1))[0]; xs = np.where(al.any(0))[0]; b = (max(0, xs[0] - 3), max(0, ys[0] - 3), min(W, xs[-1] + 4), min(H, ys[-1] + 4))
    im = im.crop(b)
    im.save(f'{OUT}/{name}.webp', quality=90, method=4, exact=False)
    if paint:
        mode(3); shot(f'{OUT}/{name}_m.png', 8, 'Raw', True, den=False); m = np.asarray(Image.open(f'{OUT}/{name}_m.png').convert('RGBA').crop(b)).astype(np.float32) / 255
        a = np.asarray(im).astype(np.float32) / 255; g = a[..., :3] @ np.array([.3, .59, .11]); mk = m[..., 0] * m[..., 3]
        Image.fromarray((np.clip(np.stack([g, g, g, mk], -1), 0, 1) * 255).astype(np.uint8), 'RGBA').save(f'{OUT}/{name}_paint.webp', quality=90, method=4)
    k = w / W; r = [round(float(v), 3) for v in (x0 + b[0] * k, z1 - b[3] * k, (b[2] - b[0]) * k, (b[3] - b[1]) * k)]
    p = f'{OUT}/sets_{name}.json'; json.dump({name: r}, open(p, 'w')); print('PROP', name, im.size, r, os.path.getsize(f'{OUT}/{name}.webp') // 1024, 'KB', flush=True)

# ------------------------------------------------------------------ shared pieces
def rock(r, seed, m, at, sq=(1, 1, .8)):
    me = ball(1.0, 28); P = np.array([v.co[:] for v in me.vertices], np.float32); n = fbm(P + seed * 3.3, 1.1, seed, 3) - .5; n2 = fbm(P + seed * 1.7, 3.2, seed + 3, 3) - .5
    P = P * (1 + n * .75 + n2 * .22)[:, None]; P = np.sign(P) * np.minimum(np.abs(P), .86 + n[:, None] * .3) * r * np.array(sq); me.vertices.foreach_set('co', P.astype(np.float32).ravel()); me.update(); return ob(me, m, at, (seed * .7, seed * 1.3, seed * 2.1))
def beam(m, w, h, d, at, rt=(0, 0, 0), seed=0, bev=.014, rough=.010): return ob(slab(w, h, d, bev, rough, 10, seed, 2.4, .012), m, at, rt)
def stud(m, x, y, z, r=.022): return ob(ball(r, 14, 1, .6, 1), m, (x, y, z))
def links(m, n, L=.13, r=.017, w=.042, at=(0, 0, 0), step=.098, tw=.25):
    pts = [((w + .0) * math.cos(b), 0, L * .5 * math.sin(b)) for b in np.arange(20) * PI / 10]
    for i in range(n): ob(tube(pts, r, 5, cyc=True), m, (at[0], at[1], at[2] - step * i), (0, 0, PI / 2 * (i % 2) + tw))
    return at[2] - step * (n - 1)
def barrel(at, R=.33, B=.07, H=.92, n=15, seed=1):
    w = [WOOD('st%d' % i, 2, base=hexc(c), dark=hexc(d)) for i, (c, d) in enumerate((('7E5432', '3C2415'), ('6C4528', '321E12'), ('8A5E39', '45291A')))]; ir = IRON(); e = group(at)
    rr = lambda z: R + B * (1 - ((z - H / 2) / (H / 2)) ** 2)
    with into(e):
        for i in range(n):
            me = slab(2 * (R + B) * math.sin(PI / n) * .985, H, .05, .010, .004, 12, i + seed); me = me.copy(); a = 2 * PI * (i + .5) / n
            for v in me.vertices: q = rr(v.co.z + H / 2); x = v.co.x * q / (R + B); y = -q + v.co.y; v.co = (x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a), v.co.z + H / 2)
            ob(me, w[(i * 7 + seed) % 3])
        for z in (.05, .24, H - .24, H - .05): q = rr(z); q2 = rr(z + .03); ob(lathe([(q + .020, z - .032), (q + .042, z - .030), (q2 + .041, z + .030), (q2 + .020, z + .032)], 48, 'z'), ir); [stud(ir, (q + .044) * math.sin(a), -(q + .044) * math.cos(a), z, .013) for a in (-.5, .55)]
        for i in range(5 if R > .2 else 0): x = (i - 2) * .125; L = 2 * math.sqrt(max(.01, (R - .02) ** 2 - x * x)); ob(slab(.121, L, .04, .008, .004, 6, i), w[i % 3], (x, 0, H - .045), (PI / 2, 0, 0))
    return e
def crate(s, at, yaw=0.0, seed=1, top=True):
    ws = [WOOD('cr%d' % i, 0, base=hexc(c), dark=hexc(d)) for i, (c, d) in enumerate((('8A5C36', '432818'), ('7A4F2E', '3A2214'), ('966841', '4D301C')))]; wf = WOOD('cf', 2, base=hexc('6A4426'), dark=hexc('2E1B10')); wh = WOOD('cfh', 0, base=hexc('6A4426'), dark=hexc('2E1B10')); ir = IRON(); R = random.Random(seed); e = group(at, (0, 0, yaw)); n = 4; f = s * .13
    with into(e):
        for k in range(4):
            g = group((0, 0, 0), (0, 0, PI / 2 * k))
            with into(g):
                for i in range(n): ob(slab(s * .93, s / n * .955, .035, .010, .008, 9, R.randrange(99), 3.0, .012), ws[R.randrange(3)], (0, -s / 2 + .035, s / n * (i + .5)), (0, R.uniform(-.006, .006), 0))
                for x in (-1, 1): ob(slab(f, s, .05, .012, .007, 9, R.randrange(99), 3.0, .014), wf, (x * (s / 2 - f / 2), -s / 2 + .005, s / 2)); [stud(ir, x * (s / 2 - f / 2), -s / 2 - .024, z, .017) for z in (s * .10, s * .90)]
                for z in (f / 2, s - f / 2): ob(slab(s - 2 * f - .01, f, .045, .012, .007, 9, R.randrange(99), 3.0, .012), wh, (0, -s / 2 + .008, z))
                L = math.hypot(s - 2 * f, s - 2 * f); ob(slab(L * .97, f * .92, .034, .010, .006, 9, R.randrange(99), 3.0, .012), wh, (0, -s / 2 + .014, s / 2), (0, PI / 4 * (1 if k % 2 else -1), 0))
        if top:
            for i in range(n): ob(slab(s * .99, s / n * .95, .035, .010, .008, 9, R.randrange(99)), ws[R.randrange(3)], (0, -s / 2 + s / n * (i + .5), s + .01), (-PI / 2, 0, 0))
    return e
def rope(pts, r=.022): return ob(tube(pts, r, 6), mat('rope', hexc('B0905C'), hexc('5E4524'), hexc('D8BE8A'), scale=26, stretch=(1, 1, 1), rough=.95, bump=1.0, grime=.8))
def candle3(x, y, z, h=.12, r=.035, lit=True, e=9):
    w = WAX(); ob(lathe([(0, h), (r * .75, h * 1.01), (r, h * .97), (r * 1.02, h * .5), (r * 1.12, .02), (r * 1.7, 0)], 24, 'z'), w, (x, y, z)); [ob(tube([(x + r * math.cos(a), y + r * math.sin(a), z + h * .97), (x + r * 1.12 * math.cos(a), y + r * 1.12 * math.sin(a), z + h * (1 - k))], r * .22, 4), w) for a, k in ((-1.9, .55), (-1.0, .35), (-2.6, .75))]
    if lit:
        fl = mat('flame', hexc('FFC060'), hexc('FF8020'), bump=0, glow=(1, .36, .06, 1), glowe=1.5); ob(ball(r * .62, 14, .8, .8, 1.9), fl, (x, y, z + h + r * 1.3)); lamp_(x, y - .06, z + h + r * 2, (1, .55, .2), e)
def lamp_(x, y, z, col, e, r=.06): l = bpy.data.lights.new('p', 'POINT'); l.energy = e; l.color = col; l.shadow_soft_size = r; o = bpy.data.objects.new('p', l); link(o); o.location = (x, y, z); return o
def oldgold(): return GOLD(rough=.32, base=hexc('C9943A'), dark=hexc('6E4414'))

# ------------------------------------------------------------------ the Knight's keep
def set_rack():
    hall(); w = WOOD('w2', 2); wx = WOOD('w0', 0); ir = IRON(); g = oldgold(); R = random.Random(2)
    for x in (-.66, .66):
        beam(w, .11, 1.62, .11, (x, 0, .81), seed=int(x * 9) + 9); beam(w, .12, .5, .10, (x, -.02, .05), (PI / 2, 0, 0), 5); ob(lathe([(0, .10), (.05, .07), (.035, .03), (.07, 0), (.07, -.03)], 20, 'z'), g, (x, 0, 1.65)); [ob(slab(.135, .035, .135, .006), ir, (x, 0, z)) for z in (.30, 1.30)]
    for z, d in ((.32, .16), (1.30, .13)): beam(wx, 1.26, .10, d, (0, -.02, z), seed=int(z * 10)); [stud(ir, x, -.02 - d / 2 - .004, z, .018) for x in (-.55, -.19, .19, .55)]
    st = IRON('steel', base=hexc('A2A6B4'), dark=hexc('565966'), hi=hexc('D4D8E2'), wear=.7, rough=.28, metal=.95)
    with into(group((-.40, -.12, 1.42), (.05, 0, 0))): sword((0, 0, 0), PI, 1.22, .058, st, g)
    with into(group((-.02, -.12, 1.42), (.05, 0, 0))): sword((0, 0, 0), PI - .02, 1.16, .078, st, ir)
    # a mace and a spear
    e = group((.33, -.12, .22), (.03, .03, 0))
    with into(e):
        ob(rod(.024, 1.12, 16, rough=.004, cuts=10), w, (0, 0, .56)); ob(ball(.095, 24), st, (0, 0, 1.20)); [ob(slab(.05, .20, .018, .006), st, (.085 * math.cos(a), .085 * math.sin(a), 1.20), (0, 0, a)) for a in np.arange(6) * PI / 3]; ob(lathe([(.03, 1.05), (.045, 1.07), (.03, 1.10)], 20, 'z'), g); ob(ball(.035, 16), g, (0, 0, 0))
    e = group((.98, -.05, .02), (.06, -.14, 0))
    with into(e):
        ob(rod(.024, 1.95, 16, rough=.006, cuts=14), w, (0, 0, .98)); b = flat([(0, .36), (.035, .22), (.062, .09), (.03, .0), (-.03, .0), (-.062, .09), (-.035, .22)], .03, .010); ob(b, st, (0, 0, 1.97)); ob(lathe([(.03, 1.86), (.042, 1.90), (.03, 1.98)], 20, 'z'), g)
        rib = CLOTH('rib', base=hexc('8E2430'), dark=hexc('3E0A12')); ob(cloth(.14, .42, 14, 40, 1.2, .02, 'swallow'), rib, (.06, -.03, 1.86), (0, -.12, 0))
    # his spare shield, leant against the rack
    e = group((-.52, -.34, .40), (-.24, .07, 0), .60)
    with into(e):
        pt = mat('field', hexc('2C4E94'), hexc('122448'), hexc('4A74BE'), scale=3, rough=.5, bump=.3, wear=.8, wearc=hexc('8A92A6'), vary=0)
        ob(flat(HEATER(1.06), .14, .035, 3), st, (0, -.10, 0), seed=1); ob(flat(HEATER(.88), .14, .02, 2), pt, (0, -.15, 0), seed=2)
        for x, z in ((-.46, .50), (0, .565), (.46, .50), (.50, .06), (-.50, .06), (.33, -.38), (-.33, -.38), (0, -.66)): ob(ball(.042, 16, 1, .7, 1), g, (x, -.18, z))
        put(skull(False), g, (0, -.24, .13), (0, 0, 0), (.50, .30, .50)); [put(femur(1.0, .10), g, (0, -.23, -.26), (0, s * .62, 0), (.52, .5, .52)) for s in (-1, 1)]
    snap('set_rack', (-1.0, -.12, 1.45, 2.5), 760, -.22)

def set_dummy():
    hall(side=-1); w = WOOD('w2', 2); wx = WOOD('w0', 0); ir = IRON(); R = random.Random(5); sk = CLOTH('sack', base=hexc('A98A58'), dark=hexc('5A4424'), hi=hexc('CDB07C'), scale=9, bump=.7)
    straw = [mat('str%d' % i, hexc(c), hexc(d), scale=8, rough=.8, bump=.2) for i, (c, d) in enumerate((('C9A24C', '7A5A20'), ('B08636', '5E4216'), ('DDBB66', '92702C')))]
    beam(w, .12, 1.3, .12, (0, .02, .65)); 
    for a in (.3, .3 + PI / 2): beam(wx, 1.0, .10, .11, (0, .02, .06), (0, 0, a), 3); 
    for s in (-1, 1): ob(slab(.07, .52, .07, .01, .006, 6), w, (s * .19, .0, .26), (0, -s * .72, 0))
    beam(wx, 1.42, .095, .095, (0, .02, 1.26), (0, .03, 0), 7)
    def tor(q):
        n = fbm(q, 4.0, 4, 3) - .5; d = ell(q, (0, 0, .98), (.29, .22, .40)); d = U(d, ell(q, (0, 0, 1.22), (.31, .19, .16)), .10); fold = np.sin(q[..., 0] * 34 + n * 9) * .008 * np.exp(-((q[..., 2] - .74) / .10) ** 2); d = S(d, box(q, (0, 0, .82), (.5, .5, .004), .02), .035); return (d + n * .035 + fold) * .8
    ob(sdf(tor, (-.45, -.35, .45), (.45, .35, 1.5), .014), sk); rope([(.285 * math.cos(a) * 1.0, .222 * math.sin(a), .82 + .006 * math.sin(a * 3)) for a in np.linspace(0, 2 * PI, 60)], .020); rope([(.285 * math.cos(a), .222 * math.sin(a), .855 + .006 * math.sin(a * 2)) for a in np.linspace(0, 2 * PI, 60)], .020); rope([(.05, -.235, .84), (.10, -.25, .74), (.07, -.24, .64)], .016)
    hd = lambda q: (ell(q, (0, 0, 1.60), (.20, .20, .23)) + (fbm(q, 6, 2, 3) - .5) * .03) * .85; ob(sdf(hd, (-.3, -.3, 1.3), (.3, .3, 1.9), .012), sk); rope([(.115 * math.cos(a), .115 * math.sin(a), 1.415) for a in np.linspace(0, 2 * PI, 40)], .020)
    ink = mat('ink', hexc('2A1C14'), hexc('140C08'), rough=.9)
    for s in (-1, 1): ob(tube([(s * .075 - .032, -.193, 1.585), (s * .075 + .032, -.190, 1.525)], .009, 4), ink); ob(tube([(s * .075 - .032, -.190, 1.525), (s * .075 + .032, -.193, 1.585)], .009, 4), ink)
    ob(tube([(x, -.185 + abs(x) * .25, 1.455 + .010 * math.sin(x * 90)) for x in np.linspace(-.085, .085, 24)], .007, 4), ink)
    for s, n in ((-1, 60), (1, 60)):   # straw out of its sleeves
        c = V(s * .56, .02, 1.26 - s * .017); ob(sdf(lambda q: (cap(q, (s * .26, .02, 1.26), (s * .56, .02, 1.26), .10, .085) + (fbm(q, 7, 3, 3) - .5) * .03) * .8, (min(s * .2, s * .7), -.15, 1.08), (max(s * .2, s * .7), .2, 1.44), .012), sk); rope([(s * .60, .02 + .088 * math.cos(a), 1.26 + .088 * math.sin(a)) for a in np.linspace(0, 2 * PI, 32)], .017)
        for i in range(n): a = R.uniform(0, 2 * PI); q = R.uniform(0, .07); L = R.uniform(.12, .26); d = R.uniform(-.35, .35); ob(tube([(s * .58, .02 + q * math.cos(a), 1.26 + q * math.sin(a)), (s * (.58 + L), .02 + (q + L * .3) * math.cos(a) , 1.26 + (q + L * .3) * math.sin(a) - L * L * .8)], .0058, 3), straw[i % 3])
    for i in range(46): a = R.uniform(-PI, 0); L = R.uniform(.08, .2); ob(tube([(.20 * math.cos(a), .14 * math.sin(a), .64), (.30 * math.cos(a), .22 * math.sin(a), .60 - L)], .0058, 3), straw[i % 3])
    # a dented old helm, a round shield, two arrows it did not dodge
    st = IRON('steel', base=hexc('8E93A2'), dark=hexc('4A4D5A'), hi=hexc('C4C8D4'), wear=.8, rough=.34, metal=.95); g = oldgold()
    e = group((.01, 0, 1.665), (.05, .13, 0))
    with into(e): ob(lathe([(.30, -.03), (.31, -.015), (.245, .0), (.236, .02), (.232, .10), (.19, .20), (.10, .262), (0, .275), (0, .262), (.10, .25), (.18, .19), (.222, .10), (.225, .01), (.29, -.03)], 56, 'z'), st); ob(ring(.238, .012, 48), g, (0, 0, .025), (PI / 2, 0, 0)); ob(tube([(0, -.24, .01), (0, -.225, .12), (0, -.16, .22), (0, 0, .285), (0, .16, .22)], .016, 5), g)
    e = group((-.44, -.17, 1.12), (.08, 0, .10))
    with into(e):
        ws = [WOOD('s%d' % i, 2, base=hexc(c), dark=hexc(d)) for i, (c, d) in enumerate((('8A4630', '421C12'), ('7A3C28', '381810'), ('94503A', '4A2216')))]
        for i in range(6): x = (i - 2.5) * .098; L = 2 * math.sqrt(max(.005, .29 ** 2 - x * x)); ob(slab(.095, L, .035, .008, .005, 7, i, 3, .01), ws[i % 3], (x, 0, 0))
        ob(ring(.295, .024, 56), st); ob(lathe([(0, -.085), (.05, -.075), (.082, -.045), (.095, -.018), (.12, -.012), (.12, .01)], 36, 'y'), st); [stud(g, .295 * math.cos(a), -.024, .295 * math.sin(a), .017) for a in np.arange(8) * PI / 4 + .2]
    for x, z, ry, rz in ((.12, 1.10, .30, .85), (.02, .96, -.12, .60)):
        e = group((x, -.19, z), (.12, 0, rz))
        with into(e): ob(rod(.010, .46, 10, 'y'), w, (0, -.21, 0)); [ob(flat([(0, 0), (.035, .02), (.035, .10), (0, .12)], .004), CLOTH('fl', base=hexc('B9BEC8'), dark=hexc('5E6472')), (0, -.44, 0), (PI / 2 - PI, a, 0)) for a in (0, 2.09, 4.19)]
    snap('set_dummy', (-1.05, -.14, 1.05, 2.1), 720, .20)

# ------------------------------------------------------------------ the Rogue's den
def set_barrel():
    hall(key=(1, .80, .56)); barrel((0, 0, 0)); z = .94; g = oldgold(); ir = IRON(); R = random.Random(3)
    rope([((.235 - .012 * (a / 6.28)) * math.cos(a), (.235 - .012 * (a / 6.28)) * math.sin(a), z + .025 + .040 * (a / 6.28)) for a in np.linspace(0, 6.28 * 3.6, 220)], .024); rope([(-.20, -.10, z + .15), (-.30, -.22, z + .06), (-.37, -.23, z - .10), (-.38, -.24, z - .30), (-.35, -.25, z - .38)], .023)
    st = IRON('steel', base=hexc('A2A6B4'), dark=hexc('565966'), hi=hexc('D4D8E2'), wear=.7, rough=.28, metal=.95)
    with into(group((.06, -.02, z + .30), (.10, -.16, .3))): sword((0, 0, 0), PI, .34, .034, st, g)
    # a mug, a dice game and coins on the floor
    [ob(rod(.045, .014, 24, 'z', bev=.003), g, (R.uniform(.28, .62), R.uniform(-.55, -.25), .008), (R.uniform(-.1, .1), R.uniform(-.1, .1), 0)) for _ in range(9)]
    ws = WOOD('dice', 0, base=hexc('D8C7A0'), dark=hexc('A08A60')); [crisp(ob(slab(.075, .075, .075, .012), ws, (x, -.42, .04), (0, 0, y))) for x, y in ((.40, .4), (.53, 1.1))]
    e = group((-.52, -.1, 0))
    with into(e):
        sk = CLOTH('sack', base=hexc('8C7448'), dark=hexc('43331C'), hi=hexc('B0966A'), scale=9, bump=.7)
        f = lambda q: (U(U(ell(q, (0, 0, .20), (.27, .23, .23)), ell(q, (.02, 0, .40), (.12, .11, .14)), .14), ell(q, (.05, 0, .56), (.13, .10, .05)), .05) + (fbm(q, 5, 3, 3) - .5) * .05 + np.sin(np.arctan2(q[..., 1], q[..., 0]) * 13) * .010 * np.exp(-((q[..., 2] - .47) / .09) ** 2)) * .75
        ob(sdf(f, (-.35, -.32, -.05), (.35, .32, .68), .012), sk); rope([(.02 + .098 * math.cos(a), .092 * math.sin(a), .485) for a in np.linspace(0, 2 * PI, 40)], .015)
    snap('set_barrel', (-1.0, -.2, .85, 1.75), 700, -.20)

def set_target():
    hall(key=(1, .80, .56)); w = WOOD('w2', 2); ir = IRON(); R = random.Random(8); z = 1.42
    for s in (-1, 1): beam(w, .085, 1.75, .085, (s * .20, .06, .84), (.04, s * .20, 0), 4 + s)
    beam(w, .08, 1.6, .08, (0, .34, .76), (.36, 0, 0), 8); beam(WOOD('w0', 0), .62, .075, .07, (0, .02, .55), seed=3)
    e = group((0, -.03, z), (0, 0, 0)); cols = [('B8322A', '5E1210', 'D8584C'), ('D9C79C', '8E7648', 'F0E2BE')]
    with into(e):
        ob(lathe([(0, .07), (.42, .07), (.43, .05), (.43, -.03), (.40, -.045), (0, -.045)], 64, 'y'), mat('straw', hexc('B08C46'), hexc('5E4218'), hexc('D8B868'), scale=22, rough=.9, bump=1.0, grime=.8)); ob(ring(.425, .030, 64), WOOD('rim', 0, base=hexc('5E3C22')))
        for k, (r0, r1) in enumerate(((.385, .30), (.30, .215), (.215, .13), (.13, 0))): c = cols[k % 2]; ob(lathe([(r0, -.046), (r0 - .004, -.056), (r1 + .004, -.056), (r1, -.046)] if r1 else [(r0, -.046), (r0 - .004, -.056), (0, -.056)], 64, 'y'), mat('pt%d' % (k % 2), hexc(c[0]), hexc(c[1]), hexc(c[2]), scale=5, rough=.85, bump=.5, wear=.3, grime=.5))
        dk = mat('nick', hexc('2C1A10'), hexc('120A06'), rough=1)
        for _ in range(16): a = R.uniform(0, 6.28); q = R.uniform(.03, .36); ob(ball(.012, 8, .5, .5, 1.5), dk, (q * math.cos(a), -.057, q * math.sin(a)), (0, R.uniform(-.7, .7), 0))
        for a in np.arange(8) * PI / 4: ob(slab(.05, .075, .02, .006), ir, (.425 * math.cos(a), -.03, .425 * math.sin(a)), (0, -a, 0))
    snap('set_target', (-.6, -.12, .6, 2.0), 620, -.26)

def set_crates():
    hall(key=(1, .80, .56), side=-1); crate(.80, (0, 0, 0), .16, 3); crate(.58, (-.06, .02, .82), -.30, 5); crate(.56, (.74, .16, 0), -.22, 9); g = oldgold(); R = random.Random(4)
    bn = BONE(); z = 1.43; me = skull(False).copy(); me.materials.clear(); ob(me, bn, (-.10, -.05, z + .165), (0, 0, .28), .30); candle3(-.09, .0, z + .315, .11, .036, True, 7)
    for i in range(26): a = R.uniform(0, 6.28); q = R.uniform(0, .20); ob(rod(.042, .013, 22, 'z', bev=.003), g, (.78 + q * math.cos(a), -.02 + q * math.sin(a), .59 + .10 * (1 - q / .20) * R.uniform(.5, 1)), (R.uniform(-.5, .5), R.uniform(-.5, .5), 0))
    ob(lathe([(0, 0), (.075, .005), (.07, .02), (.02, .045), (.018, .12), (.06, .155), (.085, .22), (.088, .29), (.078, .29), (.07, .22), (0, .18)], 32, 'z'), g, (.93, -.08, .58), (0, .0, 0))
    snap('set_crates', (-.75, -.2, 1.25, 2.2), 760, .22)

def lantern_(col, fcol, name, z0=0):
    hall(fe=.35); ir = IRON(); fl = mat('fl', fcol, fcol, bump=0, glow=fcol, glowe=1.5); n = 6; zb = links(ir, n, at=(0, 0, -.06)); z = zb - .13
    ob(ring(.055, .012, 24), ir, (0, 0, z + .04)); ob(lathe([(0, 0), (.03, -.005), (.04, -.04), (.10, -.085), (.155, -.10), (.165, -.115), (.15, -.125), (0, -.12)], 40, 'z'), ir, (0, 0, z)); ob(lathe([(0, -.40), (.15, -.40), (.165, -.415), (.165, -.44), (.13, -.455), (.05, -.47), (.03, -.50), (0, -.51)], 40, 'z'), ir, (0, 0, z))
    for a in np.arange(6) * PI / 3 + .26: ob(rod(.0095, .30, 10), ir, (.138 * math.cos(a), .138 * math.sin(a), z - .26))
    ob(ring(.140, .008, 40), ir, (0, 0, z - .26), (PI / 2, 0, 0)); candle3(0, 0, z - .40, .11, .036, False); ob(ball(.040, 18, .85, .85, 2.0), fl, (0, 0, z - .235)); lamp_(0, -.02, z - .22, col[:3], 10, .04); snap(name, (-.28, z - .56, .28, .06), 520, .1)
def set_lantern(): lantern_((1, .42, .10, 1), (1, .36, .06, 1), 'set_lantern')
def set_lamp(): lantern_((.10, 1, .72, 1), (.10, 1, .62, 1), 'set_lamp')

# ------------------------------------------------------------------ the Barbarian's forge
def set_hearth():
    hall(key=(1, .62, .36), ke=3.4, rim=(1, .42, .16), re=2.0, fe=.4); R = random.Random(6); st = [STONE('h%d' % i, base=hexc(c), dark=hexc(d), scale=3.4, bump=.9) for i, (c, d) in enumerate((('7E7470', '3E3634'), ('6C625E', '332C2A'), ('8E8480', '4A423F')))]
    for r, (q, z, n, s) in enumerate(((.62, .13, 13, .19), (.58, .34, 12, .165))):
        for i in range(n): a = 2 * PI * (i + .5 * r) / n + R.uniform(-.05, .05); k = s * R.uniform(.85, 1.15); rock(k, i + r * 20, st[R.randrange(3)], (q * math.cos(a), q * math.sin(a) * .8, z), (1.05, .8, .78))
    ob(rod(.52, .30, 40), mat('ash', hexc('2A2220'), hexc('0E0A09'), hexc('4A403C'), scale=8, rough=1, bump=1), (0, 0, .22), sc=(1, .8, 1)); co = mat('coal', hexc('1C1614'), hexc('0A0706'), hexc('3A302C'), scale=9, rough=.9, bump=.8); em = mat('ember', hexc('FF6A20'), hexc('C01E06'), hexc('FFB040'), scale=9, bump=.6, glow=(1, .13, .012, 1), glowe=2.6)
    for i in range(80): a = R.uniform(0, 6.28); q = .46 * math.sqrt(R.random()); rock(R.uniform(.045, .085), i, em if R.random() < .42 else co, (q * math.cos(a), q * math.sin(a) * .8, .40 + .07 * (1 - q / .46) + R.uniform(-.02, .02)))
    ch = WOOD('char', 0, base=hexc('2E211B'), dark=hexc('0C0807'), hi=hexc('6A4A38'))
    for a, t, z in ((.5, .30, .52), (-.7, -.28, .54), (1.5, .24, .58)): ob(rod(.055, .72, 14, 'x', rough=.02, cuts=10, seed=int(a * 9)), ch, (0, -.02, z), (0, t * .6, a))
    [lamp_(x, y, .62, (1, .32, .06), 26, .14) for x, y in ((0, -.1), (-.3, .1), (.3, .1))]
    ir = IRON(); ob(tube([(.72, -.42, .02), (.60, -.36, .60), (.56, -.34, .98)], .016, 5), ir); ob(ring(.045, .012, 24), ir, (.555, -.34, 1.02))   # (a poker)
    snap('set_hearth', (-1.0, -.2, 1.0, 1.15), 640, -.2)

def set_anvil():
    hall(key=(1, .68, .42), rim=(1, .45, .2), re=2.4, side=-1); bark = mat('bark', hexc('5E4028'), hexc('24150C'), hexc('8A6442'), scale=6, stretch=(1, 1, .25), rough=.95, bump=1.0, grime=.8); top = mat('grain', hexc('A9794A'), hexc('6A4526'), hexc('C89A66'), scale=5, rough=.85, bump=.4, grime=.6); ir = IRON(); st = IRON('anv', base=hexc('4E5460'), dark=hexc('24272E'), hi=hexc('7E8694'), wear=1.0, wearc=hexc('C6CCD8'), rough=.36)
    ob(rod(.34, .42, 40, rough=.035, cuts=10, seed=3, r2=.31, bev=.015), bark, (0, 0, .21)); ob(rod(.295, .02, 40), top, (0, 0, .425)); ob(lathe([(.352, .0), (.362, .01), (.350, .055), (.338, .06)], 48, 'z'), ir, (0, 0, .28))
    P = [(-.38, .40), (-.38, .33), (-.20, .30), (-.13, .22), (-.13, .13), (-.25, .06), (-.27, .0), (.25, .0), (.23, .06), (.12, .13), (.12, .22), (.20, .29), (.26, .32), (.26, .40)]
    e = group((0, 0, .43), (0, 0, -.30))
    with into(e):
        o = ob(flat(P, .24, .016, 3), st); 
        for v in o.data.vertices: v.co.y *= .72 if v.co.z < .24 and abs(v.co.x) < .16 else (1.18 if v.co.z < .08 else 1.0)
        hn = lathe([(.085, 0), (.080, .08), (.062, .18), (.036, .28), (.010, .345), (0, .35)], 32, 'z').copy()
        for v in hn.vertices: h = v.co.z; v.co = (h, v.co.y * 1.25, min(v.co.x, .040) + .030 * (h / .35))
        ob(hn, st, (.25, 0, .355)); crisp(ob(slab(.62, .012, .215, .004), IRON('face', base=hexc('A8AEBA'), dark=hexc('6A707C'), wear=.6, rough=.22), (-.06, 0, .402))); ob(slab(.05, .02, .05, .002), mat('hole', hexc('050505')), (-.29, 0, .404))
        hot = mat('hot', hexc('E05A18'), hexc('A02A08'), bump=.1, glow=(1, .11, .008, 1), glowe=1.7); ob(slab(.40, .042, .065, .010), hot, (.06, -.02, .432), (0, 0, .10)); lamp_(.06, -.10, .56, (1, .42, .10), 5, .05)
    w = WOOD('haft', 2)
    e = group((-.46, -.26, .02), (.14, .30, .2))
    with into(e): ob(rod(.024, .92, 14, rough=.004, cuts=8), w, (0, 0, .46)); ob(slab(.30, .15, .15, .022, .004, 6), ir, (0, 0, .92)); ob(slab(.03, .16, .16, .006), oldgold(), (-.09, 0, .92)); ob(slab(.03, .16, .16, .006), oldgold(), (.09, 0, .92))
    # tongs and a quench bucket
    e = group((.36, -.30, .02), (.20, -.16, 0))
    with into(e): [ob(tube([(s * .045, 0, 0), (s * .028, 0, .40), (0, 0, .58), (-s * .035, 0, .66), (-s * .010, 0, .76)], .011, 5), ir) for s in (-1, 1)]; ob(ball(.02, 12), ir, (0, -.01, .58))
    b = barrel((.68, -.08, 0), .165, .012, .34, 11, 4); ob(rod(.155, .01, 32), mat('water', hexc('16323C'), hexc('0A1A22'), rough=.05, coat=1, bump=.05), (.68, -.08, .315)); ob(tube([(.68 + .185 * math.cos(a), -.08, .33 + .20 * math.sin(a)) for a in np.linspace(0, PI, 24)], .010, 5), ir)
    snap('set_anvil', (-.85, -.2, 1.0, 1.25), 680, .18)

def set_stump():
    hall(key=(1, .68, .42), rim=(1, .45, .2), side=-1); bark = mat('bark', hexc('5E4028'), hexc('24150C'), hexc('8A6442'), scale=6, stretch=(1, 1, .25), rough=.95, bump=1.0, grime=.8); top = mat('grain', hexc('A9794A'), hexc('6A4526'), hexc('C89A66'), scale=5, rough=.85, bump=.4, grime=.6)
    ob(rod(.36, .52, 40, rough=.05, cuts=12, seed=7, r2=.32), bark, (0, 0, .26)); ob(rod(.305, .02, 40), top, (0, 0, .525)); [ob(ring(q, .005, 40), mat('rg', hexc('6A4526')), (0, 0, .536), (PI / 2, 0, 0)) for q in (.24, .17, .10, .05)]
    for x, y, z, a in ((.52, -.10, .10, .1), (.55, .14, .10, .05), (.53, .02, .27, .09)): ob(rod(.10, .62, 20, 'y', rough=.02, cuts=6, seed=int(x * 90)), bark, (x, y, z), (0, 0, a)); ob(rod(.088, .02, 20, 'y'), top, (x + a * .31, y - .312, z), (0, 0, a))
    st = IRON('ax', base=hexc('9096A4'), dark=hexc('4C505C'), hi=hexc('C8CCD8'), wear=.9, rough=.28); w = WOOD('haft', 2); e = group((-.17, -.06, .70), (.0, .98, -.12))
    with into(e): ob(rod(.026, 1.0, 14, rough=.006, cuts=10), w, (0, 0, .44)); ob(flat([(-.06, -.05), (-.05, .07), (.06, .07), (.16, .12), (.27, .21), (.245, .04), (.255, -.10), (.20, -.21), (.12, -.10), (.05, -.05)][::1], .045, .014), st); ob(ball(.034, 14), oldgold(), (0, 0, .95)); [ob(ring(.028, .007, 20), mat('lea', hexc('5A2E1A'), hexc('241008')), (0, 0, .70 + i * .03), (PI / 2, 0, 0)) for i in range(5)]
    snap('set_stump', (-.55, -.2, .95, 1.6), 600, .2)

# ------------------------------------------------------------------ the Mage's study
def set_lectern():
    hall(key=(1, .84, .70), rim=(.62, .42, 1.0), re=2.8); w = WOOD('w2', 2, base=hexc('5E3A2A'), dark=hexc('26140E'), hi=hexc('865A40')); wx = WOOD('w0', 0, base=hexc('6A4230'), dark=hexc('2A1610'), hi=hexc('90634A')); g = oldgold()
    ob(lathe([(0, 0), (.30, .0), (.31, .03), (.29, .07), (.20, .09), (.17, .13), (.10, .16), (.0, .16)], 8, 'z'), w); ob(lathe([(.10, .15), (.12, .18), (.085, .22), (.075, .30), (.10, .36), (.085, .42)], 40, 'z'), g)
    for k in range(4): ob(tube([(.042 * math.cos(a * 5 + k * PI / 2), .042 * math.sin(a * 5 + k * PI / 2), .40 + a * .50) for a in np.linspace(0, 1, 60)], .036, 6), w)
    ob(lathe([(.08, .88), (.11, .92), (.09, .96), (.13, 1.0), (0, 1.02)], 40, 'z'), g); e = group((0, -.02, 1.08), (.42, 0, 0))
    with into(e):
        beam(wx, .72, .50, .055, (0, 0, .02), (-PI / 2, 0, 0), 5, .012, .004); ob(slab(.76, .06, .05, .012), g, (0, -.265, .055)); [ob(ball(.036, 18), g, (s * .38, -.265, .055)) for s in (-1, 1)]; ob(slab(.60, .012, .36, .005), CLOTH('felt', base=hexc('4A2470'), dark=hexc('1E0C34'), hi=hexc('6A3E98')), (0, .02, .050))
    for s, h in ((-1, .13), (1, .09)): candle3(s * .29, .16, 1.17, h, .034, True, 5)
    # books and a skull at its foot
    snap('set_lectern', (-.6, -.12, .6, 1.6), 640, -.2)

def book(m, at, rt, sc=1.0, w=.30, d=.40, t=.085):
    """Lying shut, its spine toward us."""
    e = group(at, rt, sc); pg = PAPER('pg', base=hexc('E0CFA2'), dark=hexc('A08850')); g = oldgold()
    with into(e):
        for z in (0, t): ob(slab(d, .012, w, .005, .002, 6), m, (0, 0, z))
        ob(slab(d - .03, t - .012, w - .035, .003), pg, (0, .010, t / 2)); 
        ob(tube([(x, -w / 2 + .006, t / 2) for x in np.linspace(-d / 2, d / 2, 8)], t / 2 + .004, 8), m, sc=(1, 1, 1)); [ob(tube([(x, -w / 2 + .010 - (t / 2 + .010) * math.cos(a), t / 2 + (t / 2 + .010) * math.sin(a)) for a in np.linspace(-1.5, 1.5, 14)], .007, 4), g) for x in (-d * .36, -d * .16, d * .16, d * .36)]
    return e
def set_book_shut():
    hall(rim=(.62, .42, 1.0)); book(mat('cov', hexc('B8B4B4'), hexc('6E6A6C'), hexc('D4D0D0'), scale=6, rough=.7, bump=.5, wear=.5, wearc=hexc('D8D0C8'), paint=True, vary=0), (0, 0, 0), (0, 0, .10)); snap('set_book_shut', (-.3, -.06, .3, .2), 256, 0, 40, True)
def set_book_open():
    hall(key=(1, .92, .80), ke=4.4, rim=(.62, .42, 1.0)); cv = mat('cov', hexc('B8B4B4'), hexc('6E6A6C'), hexc('D4D0D0'), scale=6, rough=.7, bump=.5, paint=True, vary=0); pg = PAPER('pg', base=hexc('E6D7AE'), dark=hexc('B49C64'), hi=hexc('F4EACB')); g = oldgold(); ink = mat('ink', hexc('4A3424'), hexc('2A1C12'), rough=.9)
    prof = lambda t: .085 * math.sin(min(1, t * 1.25) * PI * .62) * (1 - t * .55); e = group((0, 0, 0), (PI / 2 - .92, 0, 0)); W, D = .36, .46
    with into(e):
        for s in (-1, 1):
            ob(slab(W + .03, .014, D + .035, .005), cv, (s * (W + .03) / 2, 0, -.012), (0, -s * .10, 0))
            for k in range(5):
                q = 1 - k * .035; N = 18; bm = bmesh.new(); rows = [[bm.verts.new((s * t * W * q, y * D / 2, prof(t) * (1 - k * .13) + .016 + t * .032)) for y in (-1, 1)] for t in np.linspace(0, 1, N)]
                for a, b in zip(rows, rows[1:]): bm.faces.new((a[0], b[0], b[1], a[1]) if s > 0 else (a[0], a[1], b[1], b[0]))
                o = ob(from_bm(bm), pg); md = o.modifiers.new('s', 'SOLIDIFY'); md.thickness = .006
            for i in range(9):
                y = D * (.38 - .085 * i); a, b = .14, .86 if i % 4 != 3 else .55
                if s > 0 and i < 4: a = .52
                ob(tube([(s * t * W, y, prof(t) + .021 + t * .032) for t in np.linspace(a, b, 14)], .0032, 3), ink)
        c = (.30 * W, D * .23); ob(tube([(c[0] + .055 * math.cos(a), c[1] + .055 * math.sin(a), prof(c[0] / W) + .032) for a in np.linspace(0, 2 * PI, 30)], .004, 3), mat('red', hexc('8E2A2A')));
        for q, n in ((.032, 1), (.014, 0)): ob(tube([(c[0] + q * math.cos(a), c[1] + q * math.sin(a), prof(c[0] / W) + .032) for a in np.linspace(0, 2 * PI, 24)], .003, 3), mat('red', hexc('8E2A2A'))); ob(ball(.009, 10), mat('red', hexc('8E2A2A')), (c[0] + q * math.cos(1 + n * 2), c[1] + q * math.sin(1 + n * 2), prof(c[0] / W) + .034))
        rb = CLOTH('rb', base=hexc('8E2430'), dark=hexc('3E0A12')); ob(tube([(0, D / 2 - .05, .05), (.01, 0, .035), (.0, -D / 2, .04), (.02, -D / 2 - .06, -.02), (.0, -D / 2 - .10, -.06)], .010, 4), rb)
    snap('set_book_open', (-.5, -.36, .5, .36), 512, 0, 40, True)

ORR = [(.36, .35 * -1, 0.0), (.54, .35, .25)]     # each ring's size and lean (scripts/hero_stage.gd rides its planets on them)
def set_orrery():
    hall(rim=(.62, .42, 1.0), re=2.6, side=-1); g = BRASS(base=hexc('B8863C'), dark=hexc('553814'), hi=hexc('E8C274')); z = 1.55
    for a in (-.5, 1.6, 3.7): ob(tube([(0, 0, .24), (.12 * math.sin(a), -.12 * math.cos(a), .20), (.26 * math.sin(a), -.26 * math.cos(a), .05), (.31 * math.sin(a), -.31 * math.cos(a), .03)], .026, 6), g); ob(ball(.040, 18, 1, 1, .7), g, (.31 * math.sin(a), -.31 * math.cos(a), .028))
    ob(lathe([(0, .16), (.05, .17), (.075, .22), (.05, .27), (.03, .30), (.026, .62), (.05, .66), (.062, .70), (.05, .74), (.026, .78), (.022, 1.20), (.04, 1.24), (.022, 1.28), (.018, 1.46), (0, 1.46)], 36, 'z'), g)
    sun_ = mat('sun', hexc('FFD070'), hexc('FF9A30'), hexc('FFF0B0'), scale=6, bump=.6, glow=(1, .45, .08, 1), glowe=1.5); ob(ball(.125, 32), sun_, (0, 0, z)); lamp_(0, -.2, z + .05, (1, .7, .3), 5, .1); [ob(lathe([(.016, 0), (0, .12)], 8, 'z'), g, (.12 * math.cos(a), 0, z + .12 * math.sin(a)), (0, PI / 2 - a, 0)) for a in np.arange(12) * PI / 6]
    for k, (q, rx, rz) in enumerate(ORR):
        e = group((0, 0, z)); e.matrix_world = Matrix.Translation((0, 0, z)) @ Matrix.Rotation(rx, 4, 'X') @ Matrix.Rotation(-rz, 4, 'Y')
        with into(e): ob(ring(q, .013, 90), g, (0, 0, 0), (PI / 2, 0, 0)); ob(lathe([(q + .018, -.02), (q + .024, 0), (q + .018, .02), (q + .012, 0)], 90, 'z'), g); [ob(slab(.012, .034, .01, .003), g, ((q + .012) * math.cos(a), (q + .012) * math.sin(a), 0), (0, 0, a)) for a in np.arange(36) * PI / 18]
        for s in (-1, 1): pass
    m = Matrix.Rotation(ORR[1][1], 4, 'X') @ Matrix.Rotation(-ORR[1][2], 4, 'Y'); [ob(tube([tuple(Vector((0, 0, z)) + (m @ Vector((ORR[1][0] * s * t, 0, -.10 * math.sin(t * PI)))) ) for t in np.linspace(.2, 1, 14)], .010, 5), g) for s in (-1, 1)]
    snap('set_orrery', (-.75, -.1, .75, 2.2), 720, .0)
def planet_(name, c, d, h, glow, ringed=False):
    hall(ke=5.0, rim=(.62, .42, 1.0)); ob(ball(.09, 36), mat('p', hexc(c), hexc(d), hexc(h), scale=9, stretch=(.3, .3, 2.4), rough=.45, bump=.35, coat=.5, glow=glow, glowe=.10))
    if ringed: ob(lathe([(.115, 0), (.155, .003), (.155, -.003), (.115, 0)], 64, 'z'), mat('pr', hexc('E0C890'), hexc('8E6E3A'), rough=.6), (0, 0, 0), (.30, .25, 0))
    snap(name, (-.17, -.17, .17, .17), 128)
def set_planet_0(): planet_('set_planet_0', '7A52D8', '2E1870', 'B49AFF', (.4, .2, 1, 1))
def set_planet_1(): planet_('set_planet_1', 'D8743C', '6E2A12', 'FFC08A', (1, .4, .15, 1), True)

# ------------------------------------------------------------------ the Warden's gaol
def set_gate():
    hall(key=(.86, .92, 1.0), ke=3.8, rim=(.2, .9, .75), re=2.0, fe=.4); R = random.Random(9); st = [STONE('g%d' % i, base=hexc(c), dark=hexc(d), scale=2.6, bump=.8) for i, (c, d) in enumerate((('6E6B78', '35333D'), ('5E5B68', '2A2832'), ('7C7986', '403E48')))]; ir = IRON(wear=1.0); ru = RUST()
    H = 1.72; q = .56
    for s in (-1, 1):
        z = 0
        for i in range(6): h = H / 6; w = .30 if i % 2 else .38; ob(slab(w, h - .012, .34, .028, .022, 8, i + s * 5 + 9, 3, .02), st[R.randrange(3)], (s * (q + w / 2), 0, z + h / 2)); z += h
    n = 9
    for i in range(n):   # the arch over it
        a = PI * (i + .5) / n; r = q + .19; ob(slab(PI * r / n * .985, .36 if i != n // 2 else .46, .36 if i != n // 2 else .42, .028, .02, 8, i, 3, .02), st[R.randrange(3)], (r * math.cos(a), 0, H + r * math.sin(a) * .92), (0, PI / 2 - a, 0))
    me = skull(False).copy(); me.materials.clear(); ob(me, STONE('sks', base=hexc('8A8792'), dark=hexc('45434D')), (0, -.24, H + .72), (.1, 0, 0), .34)
    dk = mat('dark', hexc('07090C'), hexc('020304'), rough=1, bump=0); ob(flat([(-.70, 0), (-.70, H)] + [(.70 * math.cos(a), H + .66 * math.sin(a)) for a in np.linspace(PI, 0, 24)] + [(.70, 0)], .02), dk, (0, .16, 0)); 
    N = 6; top = lambda x: H + math.sqrt(max(0, q * q - x * x)) * .92
    for i in range(N): x = (i - (N - 1) / 2) * .182; L = top(x); ob(rod(.029, L, 16, rough=.006, cuts=12, seed=i), ir, (x, .02, L / 2))
    for z in (.42, 1.10, 1.74): ob(slab(2 * q, .10, .065, .012, .004, 10, int(z * 9)), ir, (0, .0, z)); [stud(ru, (i - (N - 1) / 2) * .182, -.04, z, .024) for i in range(N)]
    ob(slab(.24, .32, .11, .02, .005, 5), ru, (.40, -.05, 1.12)); ob(lathe([(0, -.012), (.034, -.012), (.036, 0)], 24, 'y'), mat('hole', hexc('040404')), (.40, -.108, 1.16)); ob(slab(.022, .075, .01, .003), mat('hole', hexc('040404')), (.40, -.108, 1.11)); [stud(oldgold(), .40 + sx * .09, -.108, 1.12 + sz * .13, .016) for sx in (-1, 1) for sz in (-1, 1)]
    snap('set_gate', (-1.1, -.12, 1.1, 2.85), 860, -.24)

def set_keys():
    hall(key=(1, .88, .66), rim=(.2, .9, .75)); g = BRASS(base=hexc('C08E40'), dark=hexc('5A3C16'), hi=hexc('EBC67A')); ob(ring(.115, .013, 48), g, (0, 0, -.115)); ob(ring(.03, .009, 24), IRON(), (0, 0, .0), (0, 0, PI / 2))
    for a, L, t in ((-.52, .24, 0), (-.05, .29, 1), (.42, .25, 2)):
        e = group((.115 * math.sin(a), -.012 * (t - 1), -.115 - .115 * math.cos(a)), (0, -a, 0))
        with into(e): ob(ring(.036, .011, 28), g, (0, 0, -.030)); [ob(ring(.018, .008, 20), g, (s * .030, 0, -.062)) for s in (-1, 1)]; ob(rod(.0125, L, 14), g, (0, 0, -.06 - L / 2)); ob(lathe([(.012, -.085), (.022, -.092), (.012, -.10)], 20, 'z'), g); [ob(slab(.060, .026, .018, .004), g, (.034, 0, -.06 - L + z)) for z in (.02, .062)]; ob(slab(.018, .066, .018, .003), g, (.055, 0, -.06 - L + .042))
    snap('set_keys', (-.28, -.62, .28, .06), 420, .1)

def set_beam():
    hall(key=(.86, .92, 1.0), ke=3.8, rim=(.2, .9, .75), side=-1); w = WOOD('w2', 2, base=hexc('5E4434'), dark=hexc('261A14')); wx = WOOD('w0', 0, base=hexc('5E4434'), dark=hexc('261A14')); ir = IRON(wear=1.0)
    for s in (-1, 1):
        beam(w, .15, 2.36, .15, (s * .66, 0, 1.18), seed=5 + s, bev=.02, rough=.02); beam(w, .15, .62, .13, (s * .66, -.02, .07), (PI / 2, 0, 0), 6, .02, .012); e = group((s * .47, 0, 2.17), (0, s * PI / 4, 0))
        with into(e): beam(w, .10, .50, .10, (0, 0, 0), seed=8)
        ob(slab(.17, .20, .17, .008), ir, (s * .66, 0, 2.30)); [stud(ir, s * .66 + x, -.09, 2.30 + z, .016) for x in (-.05, .05) for z in (-.06, .06)]
    beam(wx, 1.72, .17, .17, (0, 0, 2.44), seed=9, bev=.02, rough=.02)
    for x in (-.40, .0, .40): ob(slab(.05, .19, .19, .008), ir, (x, 0, 2.44)); ob(ring(.035, .011, 24), ir, (x, -.02, 2.33))
    # a ball and chain on the floor, and irons
    ob(ball(.17, 32), ir, (.34, -.30, .17)); ob(ring(.03, .012, 20), ir, (.27, -.36, .33)); pts = [(.24 - .070 * i + .02 * math.sin(i * 1.3), -.42 - .035 * math.sin(i * .9), max(.022, .30 - .11 * i)) for i in range(10)]
    for i, p in enumerate(pts): ob(tube([(.050 * math.cos(b), .024 * math.sin(b), 0) for b in np.arange(18) * PI / 9], .013, 5, cyc=True), ir, p, (PI / 2 * (i % 2), .5 if i < 3 else 0, .3 * math.sin(i * 1.3)))
    snap('set_beam', (-1.0, -.2, 1.0, 2.75), 760, .22)
def set_chain_cuff():
    hall(key=(.86, .92, 1.0), ke=4.2, rim=(.2, .9, .75)); ir = IRON(wear=1.0, base=hexc('6A6E7A'), dark=hexc('30323A')); z = links(ir, 8, at=(0, 0, -.05)) - .13; ob(ring(.085, .020, 40), ir, (0, 0, z - .035), (0, 0, .5)); ob(slab(.055, .075, .06, .008), ir, (.075, -.04, z - .04), (0, 0, .5)); ob(ring(.022, .008, 20), ir, (0, 0, z + .055), (0, 0, PI / 2)); snap('set_chain_cuff', (-.17, z - .20, .17, .04), 460, .1)
def set_chain_hook():
    hall(key=(.86, .92, 1.0), ke=4.2, rim=(.2, .9, .75)); ir = IRON(wear=1.0, base=hexc('6A6E7A'), dark=hexc('30323A')); z = links(ir, 11, at=(0, 0, -.05)) - .08; ob(tube([(0, 0, z + .03), (0, 0, z - .06)] + [(.075 * math.cos(a), 0, z - .135 + .080 * math.sin(a)) for a in np.linspace(PI * .55, 2 * PI + .15, 22)], .020, 6, lambda t: 1.0 - .75 * max(0, t - .7) / .3), ir); snap('set_chain_hook', (-.17, z - .28, .17, .04), 560, .1)

# ------------------------------------------------------------------ the Bone Bazaar's stall, and the shop's own awning
def awning_(name, n, sw, cols, px, slope=.75, drop=.34, sag=.085, box=None, side_poles=True, torn=.012, samples=36):
    """Striped cloth over a stall: it slopes toward us, sags between its ribs, and ends in worn scallops."""
    cm = [CLOTH('aw%d' % i, base=hexc(c), dark=hexc(d), hi=hexc(h), scale=2.2, bump=.25, vary=.10, grime=.75) for i, (c, d, h) in enumerate(cols)]; tr = CLOTH('trim', base=hexc('B8893C'), dark=hexc('5E3E14'), hi=hexc('E0B868')); W = n * sw; R = random.Random(4)
    for i in range(n):
        N, M = 16, 60; bm = bmesh.new(); vs = []
        for a in range(N + 1):
            row = []; u = a / N; x = -W / 2 + sw * (i + u); f = math.sin(u * PI)
            wr = float(fbm(V(x * 1.7, .3, i * .7)[None].astype(np.float32), 1.6, 3, 3)[0]) - .5
            for b in range(M + 1):
                t = b / M; top = .62
                if t < top: k = t / top; y = -slope * k; z = -.42 * k - (sag * f + wr * .03) * math.sin(k * PI) - .012 * f * k
                else:
                    k = (t - top) / (1 - top); e = float(fbm(V(x * 13, i, .1)[None].astype(np.float32), 1.0, 8, 2)[0]) - .5; L = drop * (.55 + .45 * math.sqrt(max(0, 1 - (2 * u - 1) ** 2))) + e * torn * 2
                    y = -slope - .012 - .030 * math.sin(k * 2.2) * (1 + wr) - .020 * math.sin(u * 2 * PI) * k; z = -.42 - .012 * f - L * k
                row.append(bm.verts.new((x, y, z)))
            vs.append(row)
        for a, b in zip(vs, vs[1:]):
            for j in range(M): bm.faces.new((a[j], b[j], b[j + 1], a[j + 1]))
        o = ob(from_bm(bm), cm[i % 2]); ob(tube([tuple(o.data.vertices[a * (M + 1) + M].co) for a in range(N + 1)], .009, 4), tr)
    ob(rod(.030, W + .06, 16, 'x', rough=.006, cuts=30), WOOD('wr', 0), (0, -slope + .02, -.425)); [ob(ball(.045, 16), oldgold(), (s * (W / 2 + .05), -slope + .02, -.425)) for s in (-1, 1)]
    return W
RED = (('7E1A1E', '560F14', '8E2626'), ('CDB27C', 'A08552', 'DCC592')); TEAL = (('185660', '0E3A42', '23666E'), ('CDB27C', 'A08552', 'DCC592'))
def set_awning(): hall(key=(1, .82, .58), side=2.2, fe=.3); W = awning_('a', 9, .40, TEAL, 0); snap('set_awning', (-W / 2 - .15, -1.0, W / 2 + .15, .2), 1024)
def shop_awning(): hall(key=(1, .84, .62), ke=5.0, fe=.3, side=2.2); W = awning_('a', 13, .40, RED, 0); snap('shop_awning', (-W / 2 - .1, -1.0, W / 2 + .1, .2), 1400)
def set_mirror():
    hall(key=(1, .84, .62), re=2.0); g = oldgold(); w = WOOD('w2', 2, base=hexc('5E3A2A'), dark=hexc('26140E')); z = 1.02; a_, b_ = .33, .62
    gl = mat('glass', hexc('31485E'), hexc('0E1826'), hexc('7FA2BC'), scale=.9, stretch=(1.6, 1, .5), rough=.06, bump=0, coat=1, metal=.6, vary=0, glow=(.10, .18, .28, 1), glowe=.35, grime=0); ob(lathe([(0, -.02), (.97, -.02), (1.0, 0), (0, .01)], 64, 'y'), gl, (0, 0, z), sc=(a_, 1, b_))
    ob(tube([((a_ + .02) * math.cos(t), -.01, (b_ + .02) * math.sin(t)) for t in np.arange(80) * PI / 40], .040, 8, cyc=True), g, (0, 0, z)); ob(tube([((a_ - .02) * math.cos(t), -.045, (b_ - .02) * math.sin(t)) for t in np.arange(80) * PI / 40], .010, 5, cyc=True), g, (0, 0, z))
    for t in np.arange(20) * PI / 10 + .15: ob(ball(.030, 14, 1, .8, 1), g, ((a_ + .055) * math.cos(t), -.02, z + (b_ + .055) * math.sin(t)))
    me = skull(False).copy(); me.materials.clear(); ob(me, g, (0, -.05, z + b_ + .13), (.1, 0, 0), .24); [ob(tube([(s * .06, -.02, z + b_ + .06), (s * .16, -.03, z + b_ + .12), (s * .24, -.02, z + b_ + .04), (s * .20, -.02, z + b_ - .02)], .018, 5, lambda t: 1 - t * .6), g) for s in (-1, 1)]
    for s in (-1, 1): ob(tube([(s * (a_ + .10), .04, z + .10), (s * (a_ + .10), .04, .30), (s * (a_ + .02), .0, .16)], .026, 6), w); ob(tube([(s * (a_ + .06), .02, .20), (s * (a_ + .14), -.22, .06), (s * (a_ + .16), -.26, .02)], .030, 6), w); ob(ball(.04, 16), g, (s * (a_ + .10), .04, z + .13)); ob(ball(.034, 14), g, (s * (a_ + .165), -.27, .03))
    ob(rod(.024, 2 * a_ + .2, 14, 'x'), w, (0, .02, .22)); snap('set_mirror', (-.7, -.12, .7, 2.0), 640, .36)
def set_cloaks():
    hall(key=(1, .84, .62)); g = oldgold(); w = WOOD('w2', 2, base=hexc('4A2E20'), dark=hexc('1E100A')); T = 1.92
    for s in (-1, 1): ob(rod(.030, T, 16, rough=.004, cuts=10), w, (s * .66, .05, T / 2)); ob(tube([(s * .66, -.20, .03), (s * .66, -.10, .06), (s * .66, .05, .10), (s * .66, .20, .06), (s * .66, .30, .03)], .028, 6), w); ob(ball(.05, 18), g, (s * .66, .05, T + .03))
    ob(rod(.020, 1.32, 14, 'x'), g, (0, .05, T - .06)); cs = [(('15555E', '06232A', '2A8088')), (('4E2A72', '1E0C34', '7448A0')), (('A07024', '4E300A', 'CE9C48')), (('24522E', '0C2412', '40804C'))]
    for k, c in enumerate(cs):
        x = -.45 + .30 * k; m = CLOTH('c%d' % k, base=hexc(c[0]), dark=hexc(c[1]), hi=hexc(c[2])); m2 = CLOTH('d%d' % k, base=hexc(c[2]), dark=hexc(c[0])); e = group((x, 0, T - .16), (0, 0, .16 * (k - 1.5)))
        with into(e):
            ob(tube([(0, .05, .13), (.02, .05, .11), (.0, .05, .05), (0, .05, .02)], .007, 4), IRON()); L = 1.12 - .10 * (k % 2)
            def sil(a, b): return .085 + .062 * min(1, b * 3.2) ** .5 + .015 * b
            N, M = 40, 60; bm = bmesh.new(); vs = []
            for i in range(N + 1):
                u = i / N * 2 - 1; row = []
                for j in range(M + 1): b = j / M; ww = sil(u, b); fold = math.sin(u * 9 + k * 2) * .028 * (.2 + b) + math.sin(u * 21 + k) * .010 * b; row.append(bm.verts.new((u * ww, -.06 * math.sqrt(max(0, 1 - u * u)) * (1.4 - b * .4) - fold, -.02 - .05 * abs(u) * (1 - b) * 1.6 - b * L - .02 * math.sin(u * 7 + k) * b)))
                vs.append(row)
            for a, b in zip(vs, vs[1:]):
                for j in range(M): bm.faces.new((a[j], b[j], b[j + 1], a[j + 1]))
            ob(from_bm(bm), m); fur = lambda q: (cap(q, (-.095, -.05, -.055), (.095, -.05, -.055), .044, .044) + (fbm(q, 24, 5, 3) - .5) * .06) * .7; ob(sdf(fur, (-.22, -.15, -.16), (.22, .06, .04), .008), m2); ob(ball(.028, 16, 1, .6, 1), g, (0, -.115, -.075))
    snap('set_cloaks', (-.95, -.12, .95, 2.15), 760, -.10)
def set_goods():
    hall(key=(1, .84, .62), side=-1); g = oldgold(); R = random.Random(12); ir = IRON(); crate(.70, (.18, .18, 0), .16, 3); crate(.50, (.20, .16, .72), -.28, 6)
    ru = [mat('r%d' % i, hexc(c), hexc(d), hexc(e), rough=.1, bump=0, glow=hexc(c), glowe=.25, coat=1) for i, (c, d, e) in enumerate((('C01830', '500814', 'FF9AA4'), ('1878C0', '08305A', '9AD4FF'), ('18A860', '084A28', '9AFFC8')))]
    cn = lambda x, y, z, t=.5: ob(rod(.045, .014, 22, 'z', bev=.003), g, (x, y, z), (R.uniform(-t, t), R.uniform(-t, t), 0))
    for i in range(60): a = R.uniform(0, 6.28); q = R.uniform(0, .20); cn(.20 + q * math.cos(a), .14 + q * math.sin(a), 1.245 + .13 * (1 - q / .20) * R.uniform(.4, 1))
    # the open chest
    e = group((-.32, -.38, 0), (0, 0, -.26)); wd = WOOD('w0', 0, base=hexc('6E4426'), dark=hexc('2E1A0E'))
    with into(e):
        for i in range(2): ob(slab(.62, .16, .38, .012, .006, 8, i), wd, (0, 0, .09 + .165 * i))
        for x in (-.24, .24): ob(slab(.06, .345, .40, .008), g, (x, 0, .172)); [stud(ir, x, -.205, z, .012) for z in (.05, .17, .29)]
        ob(slab(.64, .03, .40, .006), g, (0, 0, .335)); ob(slab(.10, .12, .03, .01), g, (0, -.205, .29)); ob(slab(.018, .04, .01, .002), mat('hole', hexc('040404')), (0, -.223, .28))
        l = group((0, .20, .345), (-1.05, 0, 0))
        with into(l):
            for a in np.linspace(.18, PI - .18, 7): ob(slab(.62, .10, .03, .008, .004, 7, int(a * 9)), wd, (0, -.19 - .19 * math.cos(a), .15 * math.sin(a)), (a - PI / 2 + PI / 2 - PI / 2, 0, 0))
            for x in (-.24, .24): ob(tube([(x, -.19 - .20 * math.cos(a), .165 * math.sin(a)) for a in np.linspace(0, PI, 20)], .020, 5), g)
        for i in range(120): x, y = R.uniform(-.27, .27), R.uniform(-.17, .15); cn(x, y, .34 + .13 * math.exp(-(x / .2) ** 2) * R.uniform(.5, 1))
        for i in range(7): ob(ball(.034, 6, 1, 1, 1.1), ru[i % 3], (R.uniform(-.2, .2), R.uniform(-.17, 0), .43), (R.random(), R.random(), 0), smooth=False)
    for i in range(18): cn(R.uniform(-.75, .35), R.uniform(-.80, -.62), .012, .12)
    # a wizard's hat on its stand
    e = group((.74, -.22, 0)); w = WOOD('w2', 2, base=hexc('4A2E20'), dark=hexc('1E100A')); ht = CLOTH('hat', base=hexc('4A2470'), dark=hexc('1A0A30'), hi=hexc('6E40A0'))
    with into(e): ob(lathe([(0, 0), (.17, .0), (.175, .02), (.10, .05), (.03, .09), (.024, .4), (.036, .44), (.024, .48), (.022, 1.36), (0, 1.38)], 32, 'z'), w); ob(ball(.10, 24), w, (0, 0, 1.36)); ob(lathe([(.30, -.035), (.305, -.02), (.24, .0), (.15, .03), (.148, .05)], 48, 'z'), ht, (0, 0, 1.36)); ob(tube([(0, 0, 1.38), (.0, 0, 1.52), (.03, 0, 1.66), (.09, -.01, 1.76), (.17, -.02, 1.80)], .15, 10, lambda t: 1 - t * .88), ht); ob(ring(.155, .020, 40), g, (0, 0, 1.41), (PI / 2, 0, 0)); ob(slab(.07, .06, .02, .008), g, (0, -.172, 1.41))
    snap('set_goods', (-.95, -.15, 1.15, 2.0), 800, .16)

# ------------------------------------------------------------------ the shop window and its shelves (stretched by the game between their ends)
def _bar(name, w, h, px, box):
    c = cam(0, 0, w, h, px); mode(0); shot(f'{OUT}/{name}.png', 40, 'Standard', True); im = Image.open(f'{OUT}/{name}.png'); im.save(f'{OUT}/{name}.webp', quality=90, method=4, exact=False); print('PROP', name, im.size, box, os.path.getsize(f'{OUT}/{name}.webp') // 1024, 'KB', flush=True)
def shop_frame():
    """A window's frame, 4 x 2.8 with beams .26 wide: its corners (.42) are kept, its sides stretched."""
    hall(key=(1, .84, .62), ke=4.8, side=1.6); wv = WOOD('w2', 2, base=hexc('6A4226'), dark=hexc('2C190E'), hi=hexc('8C5E38')); wh = WOOD('w0', 0, base=hexc('6A4226'), dark=hexc('2C190E'), hi=hexc('8C5E38')); ir = IRON(wear=1.0); g = oldgold(); W, H, b = 4.0, 2.8, .26
    for s in (-1, 1): ob(slab(b, H, .20, .03, .012, 16, s + 5, 2.4, .02), wv, (s * (W - b) / 2, 0, 0)); ob(slab(.05, H - 2 * b, .10, .012, .004, 10, s + 9), wv, (s * (W / 2 - b - .015), .02, 0)); ob(slab(W - 2 * b, b, .18, .03, .012, 16, s + 15, 2.4, .02), wh, (0, .005, s * (H - b) / 2)); ob(slab(W - 2 * b, .05, .10, .012, .004, 10, s + 19), wh, (0, .02, s * (H / 2 - b - .015)))
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (W - b) / 2, sz * (H - b) / 2; ob(slab(b + .03, .40, .03, .012), ir, (x, -.105, z - sz * .06)); ob(slab(.40, b + .03, .03, .012), ir, (x - sx * .06, -.100, z)); [stud(g, x + dx, -.125, z + dz, .030) for dx, dz in ((0, 0), (-sx * .19, 0), (0, -sz * .19))]
    _bar('shop_frame', 4.12, 2.92, 720, 0)
def shop_shelf():
    """A shelf's front, 4 x .30: its iron ends (.34) are kept."""
    hall(key=(1, .84, .62), ke=4.8, side=1.6); wh = WOOD('w0', 0, base=hexc('6A4226'), dark=hexc('2C190E'), hi=hexc('8C5E38')); ir = IRON(wear=1.0); g = oldgold(); ob(slab(4.0, .16, .24, .025, .010, 26, 4, 2.4, .02), wh, (0, 0, .06)); ob(slab(3.9, .04, .20, .01), wh, (0, 0, -.045))
    for s in (-1, 1): ob(slab(.10, .19, .27, .012), ir, (s * 1.80, 0, .06)); stud(g, s * 1.80, -.14, .06, .030); ob(tube([(s * 1.80, -.02, -.02), (s * 1.80, -.02, -.12), (s * 1.80 , .02, -.20)], .035, 5), ir)
    _bar('shop_shelf', 4.06, .44, 720, 0)
def shop_plinth():
    """What a look stands on in the shop: 1 across, its price goes on the dark plate in front."""
    hall(key=(1, .84, .62), ke=4.8, side=1.2); g = oldgold(); w = WOOD('w0', 0, base=hexc('5E3A20'), dark=hexc('26150B'), hi=hexc('835632')); vel = CLOTH('vel', base=hexc('241A2C'), dark=hexc('100A16'), hi=hexc('3A2A48'), scale=9, sheen=0)
    ob(lathe([(0, .24), (.455, .24), (.465, .23), (.465, .02), (0, .02)], 72, 'z'), w); ob(lathe([(0, .256), (.445, .256), (.455, .25), (.455, .24)], 72, 'z'), vel); ob(lathe([(.450, .256), (.475, .268), (.497, .256), (.500, .238), (.490, .224), (.462, .216)], 72, 'z'), g); ob(lathe([(.462, .030), (.490, .024), (.500, .008), (.495, -.010), (.44, -.016), (0, -.016)], 72, 'z'), g)
    for a in np.linspace(-1.35, 1.35, 7):
        if abs(a) > .9: ob(ball(.018, 14), g, (.475 * math.sin(a), -.475 * math.cos(a), .12))
    M = 24
    for r, z0, z1, m in ((.480, .034, .214, g), (.492, .044, .204, mat('plate', hexc('1A1210'), hexc('0C0807'), hexc('2A1E1A'), scale=6, rough=.7))):
        bm = bmesh.new(); k = .92 if r < .485 else .885; rows = [(bm.verts.new((r * math.sin(a), -r * math.cos(a), z0)), bm.verts.new((r * math.sin(a), -r * math.cos(a), z1))) for a in np.linspace(-k, k, M)]
        for a, b in zip(rows, rows[1:]): bm.faces.new((a[0], b[0], b[1], a[1]))
        o = ob(from_bm(bm), m); md = o.modifiers.new('s', 'SOLIDIFY'); md.thickness = .02
    c = cam(0, .16, 1.04, .62, 448); d = 18; T = .13; c.location = (0, -d * math.cos(T), .16 + d * math.sin(T)); c.rotation_euler = (PI / 2 - T, 0, 0); mode(0); shot(f'{OUT}/shop_plinth.png', 48, 'Standard', True); im = Image.open(f'{OUT}/shop_plinth.png'); b = im.getbbox(); im = im.crop(b); im.save(f'{OUT}/shop_plinth.webp', quality=90, method=4); print('PROP shop_plinth', im.size, b)
def shop_cover():
    """Tomorrow's look, under a cloth: 1 across at the hem."""
    hall(key=(1, .84, .62), ke=4.6, side=1.3, fe=.3); vel = CLOTH('vel', base=hexc('5A1E2A'), dark=hexc('4A1621'), hi=hexc('662632'), scale=2, bump=.08, sheen=.25); g = oldgold(); N, M = 160, 70; H = 1.02
    bm = bmesh.new(); vs = []
    for j in range(M + 1):
        t = j / M; row = []
        for i in range(N):
            a = 2 * PI * i / N
            if t < .42: k = t / .42; r = .25 * math.sin(k * PI / 2) ** .8; z = H - .25 * (1 - math.cos(k * PI / 2)) * .9
            else: k = (t - .42) / .58; r = .25 + .20 * k ** 1.5; z = H - .225 - (H - .225) * k
            f = max(0, (t - .30) / .70); w = (math.sin(a * 9 + 1.3) * .6 + math.sin(a * 5 + .4) * .4 + math.sin(a * 17) * .15); r *= 1 + w * .20 * f; z += .025 * math.sin(a * 9 + 2.6) * f ** 6
            row.append(bm.verts.new((r * math.sin(a), -r * math.cos(a), z)))
        vs.append(row)
    for a, b in zip(vs, vs[1:]):
        for i in range(N): bm.faces.new((a[i], b[i], b[(i + 1) % N], a[(i + 1) % N]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); o = ob(from_bm(bm), vel); hem = [tuple(v) for v in [(o.data.vertices[k].co) for k in range(len(o.data.vertices) - N, len(o.data.vertices))]]; ob(tube(hem, .011, 4, cyc=True), g); ob(ball(.035, 18), g, (0, 0, H + .025))
    c = cam(0, .52, 1.10, 1.16, 420); d = 18; T = .10; c.location = (0, -d * math.cos(T), .52 + d * math.sin(T)); c.rotation_euler = (PI / 2 - T, 0, 0); mode(0); shot(f'{OUT}/shop_cover.png', 48, 'Standard', True); im = Image.open(f'{OUT}/shop_cover.png'); b = im.getbbox(); im = im.crop(b); im.save(f'{OUT}/shop_cover.webp', quality=90, method=4); print('PROP shop_cover', im.size, b)

if __name__ == '__main__':
    for n in sys.argv[1:]: clear(); globals()[n]()
