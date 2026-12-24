"""Whole little places with depth, for the pictures inside menus. python scenes.py NAME [samples]   (see mkit.py)"""
from mkit import *
from mathutils import Vector
from props import cloth, sword, coins

def pcam(at, to, fov, w, h):
    sc = bpy.context.scene; c = bpy.data.cameras.new('c'); o = bpy.data.objects.new('c', c); link(o); o.location = at; o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat('-Z', 'Y').to_euler(); c.angle = math.radians(fov); c.clip_end = 100; sc.camera = o; sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = w, h, 100
def lamp(at, col, e, r=.12):
    l = bpy.data.lights.new('p', 'POINT'); l.energy = e; l.color = col; l.shadow_soft_size = r; o = bpy.data.objects.new('p', l); link(o); o.location = at; return o
def spot(at, to, col, e, ang=50, soft=.6, r=.3):
    l = bpy.data.lights.new('s', 'SPOT'); l.energy = e; l.color = col; l.spot_size = math.radians(ang); l.spot_blend = soft; l.shadow_soft_size = r; o = bpy.data.objects.new('s', l); link(o); o.location = at; o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat('-Z', 'Y').to_euler(); return o
def sky(col, e):
    sc = bpy.context.scene; nt = sc.world.node_tree; bg = nt.nodes.get('Background') or nt.nodes.new('ShaderNodeBackground'); o = nt.nodes.get('World Output') or nt.nodes.new('ShaderNodeOutputWorld'); nt.links.new(bg.outputs[0], o.inputs[0]); bg.inputs[0].default_value = (*col, 1); bg.inputs[1].default_value = e
def put(me, m, *a, **k):
    me = me.copy(); me.materials.clear(); return ob(me, m, *a, **k)
def floor(x0, x1, y0, y1, ms, R, w=1.0, d=.8, z=0):
    y = y0; r = 0
    while y < y1:
        x = x0 - (r % 2) * w * .5
        while x < x1:
            ww = w * R.uniform(.8, 1.15); o = ob(slab(ww - .04, d - .04, .2, .03, .02, 8, r * 7 + x, 2.0), ms[R.randrange(len(ms))], (x + ww / 2, y + d / 2, z - .1 + R.uniform(-.015, .015)), (-PI / 2, 0, 0)); x += ww
        y += d; r += 1
def wall(p0, ax, L, H, ms, R, h=.62, face=-1):
    """Courses of blocks from p0 along x ('x') or y ('y')."""
    z = 0; r = 0
    while z < H:
        t = -R.uniform(0, .8)
        while t < L:
            w = R.uniform(.8, 1.4); c = (p0[0] + (t + w / 2 if ax == 'x' else 0), p0[1] + (t + w / 2 if ax == 'y' else 0), p0[2] + z + h / 2); ob(slab(w - .04, h - .04, .35, .05, .04, 9, r * 5 + t, 1.7), ms[R.randrange(len(ms))], (c[0] + (R.uniform(-.04, .04) if ax == 'y' else 0), c[1] + (R.uniform(-.04, .04) if ax == 'x' else 0), c[2]), (0, 0, 0 if ax == 'x' else PI / 2)); t += w
        z += h; r += 1
STM = lambda t='': [STONE(t + 's%d' % i, base=hexc(c), dark=hexc(d), scale=1.9, bump=.8) for i, (c, d) in enumerate((('8A8590', '4C4854'), ('77727E', '403C48'), ('96909A', '565060')))]
def torch3(x, y, z, sx, e=90):
    ir = IRON(); ob(tube([(x, y, z - .5), (x - sx * .28, y, z - .35), (x - sx * .32, y, z - .1)], .04, 5), ir); ob(lathe([(0, -.12), (.08, -.1), (.15, .1), (.17, .1)], 24, 'z'), ir, (x - sx * .32, y, z))
    fl = mat('flame', hexc('FFC060'), hexc('FF8020'), bump=0, glow=(1, .20, .012, 1), glowe=2.6)
    for k, (s, dz) in enumerate(((.12, .15), (.085, .30), (.045, .44))): ob(ball(s, 14, .9, .9, 1.9), fl, (x - sx * .32 + .02 * k, y, z + dz))
    lamp((x - sx * .55, y, z + .35), (1, .50, .18), e, .15)
def finish(name, samples, w=None, q=88, post=None):
    mode(0); shot(f'{OUT}/{name}.png', samples, 'AgX', False); im = Image.open(f'{OUT}/{name}.png').convert('RGB')
    im = bloom(im)
    if post: im = post(im)
    im.save(f'{OUT}/{name}.webp', quality=q, method=4); print('SCENE', name, im.size, os.path.getsize(f'{OUT}/{name}.webp') // 1024, 'KB', flush=True)
def bloom(im):
    """Flames and lit eyes: warm, not white, with a soft glow round them."""
    from PIL import ImageFilter
    a = np.asarray(im).astype(np.float32) / 255; hot = np.clip((a[..., 0] - .90) / .08, 0, 1) * np.clip((a[..., 0] - a[..., 2] - .03) / .10, 0, 1); a = a * (1 - hot[..., None]) + hot[..., None] * np.stack([np.ones_like(hot), np.clip(a[..., 1] * .98 - (1 - a[..., 1]) * .45, 0, 1), np.clip(a[..., 2] * .72 - (1 - a[..., 1]) * .5, 0, 1)], -1)
    src = Image.fromarray((np.clip(a * hot[..., None], 0, 1) * 255).astype(np.uint8)); w = im.size[0]; g = sum(np.asarray(src.filter(ImageFilter.GaussianBlur(w * r))).astype(np.float32) / 255 * k for r, k in ((.006, .55), (.022, .75), (.06, .55))); g = g * np.array([1, .62, .32]); a = 1 - (1 - a) * (1 - np.clip(g, 0, .95)); return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
def haze(cx, cy, r, col, k):
    def f(im):
        a = np.asarray(im).astype(np.float32) / 255; h, w = a.shape[:2]; y, x = np.mgrid[0:h, 0:w].astype(np.float32); d = np.sqrt((x / w - cx) ** 2 + ((y / h - cy) * h / w) ** 2) / r; g = np.exp(-d * d)[..., None] * k * np.array(col); a = 1 - (1 - a) * (1 - np.clip(g, 0, .9)); return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    return f

def _corridor(R, W=2.9, H=5.2, L=19.0, n=5, e=110):
    st = STM(); bn = BONE(); ir = IRON(); floor(-W, W, -3.5, L, STM('f'), R, 1.15, .95); wall((-W - .15, -3.5, 0), 'y', L + 3.5, H, st, R); wall((W + .15, -3.5, 0), 'y', L + 3.5, H, st, R); s2 = STONE('pil', base=hexc('9A93A0'), dark=hexc('544E5C'))
    for i in range(n):
        y = 1.6 + i * 3.6
        for s in (-1, 1):
            ob(slab(.8, .55, .8, .06, .03, 6, i), s2, (s * (W - .15), y, .25)); ob(slab(.58, H - 1.2, .58, .06, .03, 10, i + 3), s2, (s * (W - .12), y, H / 2)); ob(slab(.85, .4, .85, .07, .03, 6, i + 9), s2, (s * (W - .15), y, H - .75)); put(skull(True), bn, (s * (W - .46), y - .36, H - 1.55), (0, 0, s * .25), .52)
            torch3(s * (W - .1), y - 1.8, 2.35, s, e)
        for k in range(9):        # the vault's rib across
            a = PI * (k + .5) / 9; ob(slab(.98, .42, .55, .05, .03, 5, k + i), s2, (W * .95 * math.cos(a), y, H - .55 + 1.5 * math.sin(a)), (0, -(a - PI / 2), 0))
    y = -3.5; r = 0
    while y < L:              # the vault's stones between the ribs
        for k in range(8): a = PI * (k + .5 + (r % 2) * .5) / 8.5; ob(slab(1.16, .9, .3, .05, .03, 4, k + r * 9, 1.5), st[(k + r) % 3], ((W * .95 + .36) * math.cos(a), y, H - .45 + 1.82 * math.sin(a)), (PI / 2, 0, 0) if False else (0, -(a - PI / 2), 0), (1, 1, 1)); 
        y += .32; r += 1
    dk = mat('dk', hexc('0C0A10'), hexc('060508'), bump=0)
    for q, d in (((0, L / 2, -.35), (W * 2.6, L * 1.6, .1)), ((-W - .55, L / 2, H / 2), (.1, L * 1.6, H * 2)), ((W + .55, L / 2, H / 2), (.1, L * 1.6, H * 2)), ((0, L / 2, H + 1.9), (W * 2.6, L * 1.6, .1))): ob(slab(d[0], d[2], d[1], 0), dk, q)
    return st, bn, ir, s2
def race_hall(S=40):
    """The Crypt Race: the long hall, the boss waiting behind the far gate, two round stands at the start."""
    R = random.Random(4); W = 2.9; st, bn, ir, s2 = _corridor(R); g = GOLD(); L = 19.0
    for k in range(13): a = PI * k / 12; ob(slab(.72, .7, .8, .06, .03, 5, k), s2, (2.2 * math.cos(a), L - .6, 2.4 + 2.2 * math.sin(a)), (0, -(a - PI / 2), 0))
    for s in (-1, 1): [ob(slab(.75, .8, .8, .06, .03, 5, k), s2, (s * 2.2, L - .6, .4 + k * .8)) for k in range(3)]; ob(slab(1.2, 8, .6, .05, .03, 6, s), st[1], (s * 3.0, L - .3, 3))
    ob(slab(8, 9, .3, 0), mat('void', hexc('0A0508'), hexc('040204'), bump=0), (0, L + 3.2, 3)); me = put(skull(True), bn, (0, L + 1.0, 2.6), (.05, 0, 0), 3.1); f = mat('eye', hexc('FF4010'), hexc('FF2000'), bump=0, glow=(1, .05, .0, 1), glowe=2.6)
    for s in (-1, 1): ob(ball(.26, 18), f, (s * .58, L - .18, 2.48)); ob(lathe([(.10, 0), (.07, .5), (0, 1.0)], 10, 'z'), g, (s * .8, L + .6, 3.7), (0, s * .2, 0)); ob(lathe([(.10, 0), (.07, .5), (0, .8)], 10, 'z'), g, (s * .35, L + .3, 3.9), (0, s * .08, 0))
    lamp((0, L - 1.6, .7), (1, .16, .05), 260, .4); lamp((0, L + .3, 5.0), (1, .2, .06), 160, .4)
    for i in range(7): ob(rod(.055, 5.0, 12, bev=.0), ir, (-1.8 + i * .6, L - .75, 4.3 if True else 2.5)); ob(lathe([(.09, .0), (0, -.30)], 8, 'z'), ir, (-1.8 + i * .6, L - .75, 1.8))   # the gate, half up
    for z in (2.3, 3.3): ob(rod(.05, 4.2, 12, 'x'), ir, (0, L - .75, z))
    ru = CLOTH('runner', base=hexc('7A1E26'), dark=hexc('3A0C12'), vary=0)
    for s in (-1, 1):
        ob(lathe([(0, .30), (.86, .30), (.92, .27), (.92, .16), (.98, .14), (1.06, .12), (1.06, -.05)], 72, 'z'), s2, (s * 1.28, .2, 0)); ob(lathe([(.70, .302), (.73, .33), (.80, .33), (.83, .302)], 72, 'z'), g, (s * 1.28, .2, 0))
        for i in range(10): a = 2 * PI * i / 10; ob(ball(.05, 12), g, (s * 1.28 + 1.0 * math.cos(a), .2 + 1.0 * math.sin(a), .15))
        for y in range(5): ob(tube([(s * W * .50, 3 + y * 3.2, .02), (s * W * .50, 4.6 + y * 3.2, .02)], .02, 3), g)
    for i in range(17): put(femur(1.0, .11), bn, (0, 1.9 + i * 1.02, .07), (0, 0, PI / 2 + R.uniform(-.1, .1)), .62)       # the two lanes parted by bones laid end to end
    ch = RUST()
    for i in range(36): x = -2.7 + i * .154; ob(tube([(.10 * math.cos(b), 0, .055 * math.sin(b)) for b in np.arange(16) * PI / 8], .024, 4, cyc=True), ch, (x, 1.35 + .06 * math.sin(x * 3), .06), (PI / 2 * (i % 2) + .1, 0, 0))    # the chain across the start
    for s in (-1, 1):
        m = CLOTH('fl%d' % s, base=hexc('2A6E78' if s < 0 else '8A2A2C'), dark=hexc('123238' if s < 0 else '3E0E12')); ob(cloth(.95, 2.3, 30, 60, 1.6, .06, 'swallow', .04, 5 + s), m, (s * 2.0, 1.02, 4.6), (0, 0, s * -.35)); put(skull(False), GOLD('gs'), (s * 1.99, .93, 3.7), (0, 0, s * -.35), (.62, .16, .62)); ob(rod(.035, 1.15, 12, 'x'), g, (s * 2.0, 1.02, 4.62), (0, 0, s * -.35))
    lamp((0, -3.0, 4.2), (1, .80, .60), 330, .8); spot((-1.3, -2.0, 5.5), (-1.28, .3, .3), (1, .85, .62), 420, 34); spot((1.3, -2.0, 5.5), (1.28, .3, .3), (1, .55, .45), 330, 34); sky((.10, .11, .20), .35)
    pcam((0, -6.4, 3.1), (0, 6, 1.75), 47, 960, 960); finish('race_hall', S, post=haze(.5, .30, .20, (1.0, .22, .08), .42))

def mode_race(S=40):
    R = random.Random(6); st, bn, ir, s2 = _corridor(R, n=4, L=15.0, e=130); lamp((0, 14.4, 1.0), (.15, .75, 1.0), 300, .5); lamp((0, -2.5, 3.6), (.5, .85, 1.0), 260, .8); sky((.08, .14, .20), .4); ob(slab(8, 9, .3, 0), mat('void', hexc('0A2028'), hexc('041014'), bump=0, glow=(.01, .10, .15, 1), glowe=.05), (0, 15.6, 3))
    for i in range(17): put(femur(1.0, .11), bn, (0, -.5 + i * 1.02, .07), (0, 0, PI / 2 + R.uniform(-.1, .1)), .62)
    pcam((-1.4, -4.6, 1.5), (.7, 6, 1.75), 62, 1024, 400); finish('mode_race', S, post=haze(.34, .46, .16, (.25, .80, .95), .80))

def mug3(at, col, s=1.0, lidded=False):
    m = {'tin': IRON('tin', base=hexc('8E9098'), dark=hexc('4A4C55'), hi=hexc('C0C4CE'), rough=.34, wear=1.0), 'silver': IRON('silver', base=hexc('C4C8D4'), dark=hexc('70747F'), hi=hexc('F2F5FC'), rough=.20, wear=.6, wearc=hexc('FFFFFF')), 'gold': GOLD('mg', rough=.24)}[col]; e = bpy.data.objects.new('e', None); link(e); e.location = at; e.scale = (s,) * 3
    ps = [ob(lathe([(0, 0), (.44, 0), (.48, .03), (.46, .10), (.42, .16), (.40, .5), (.42, .84), (.47, .90), (.47, .96), (.40, .96), (.38, .86), (.36, .2), (0, .16)], 64, 'z'), m), ob(tube([(.40, 0, .78), (.62, 0, .82), (.70, 0, .74), (.74, 0, .62), (.74, 0, .48), (.70, 0, .34), (.62, 0, .25), (.52, 0, .22), (.41, 0, .24)], .052, 8), m), ob(lathe([(0, .86), (.37, .86)], 40, 'z'), mat('ale', hexc('F2D9A0'), hexc('C89A50'), hexc('FFF2D0'), scale=9, bump=.6))]
    me = skull(False).copy(); me.materials.clear(); ps.append(ob(me, m, (0, -.40, .52), (0, 0, 0), (.36, .20, .36))); R = random.Random(int(s * 100)); ps += [ob(ball(R.uniform(.07, .12), 20), mat('foam', hexc('F6ECD4'), hexc('D8C49C'), hexc('FFFFFF'), scale=6, rough=.8), (R.uniform(-.22, .22), R.uniform(-.22, .22), .90)) for _ in range(16)]
    for p in ps: p.parent = e
def mode_weekly(S=40):
    """The week's three mugs on the bar, the wall of bottles and kegs behind."""
    R = random.Random(3); w = WOOD('bar', 0, base=hexc('6E4526'), dark=hexc('321C0E')); w2 = WOOD('keg', 0, base=hexc('7E5230'), dark=hexc('3C2312')); ir = IRON()
    for k in range(3): ob(slab(9, .62, .22, .03, .015, 30, k), w, (0, -.55 + k * .64, -.12), (-PI / 2, 0, 0))
    ob(slab(9, .5, .2, .05, .02, 30, 9), w, (0, -.98, -.30)); mug3((-.42, -.05, 0), 'silver', .80); mug3((.98, -.25, 0), 'gold', 1.0); mug3((2.36, -.05, 0), 'tin', .70)
    for x in (-3.1, 3.2, -4.4, 4.6):
        for z in (0, 1.3): ob(lathe([(.42, -.6), (.56, -.2), (.58, 0), (.56, .2), (.42, .6)], 48), w2, (x, 1.1, .6 + z), sc=(1.05, 1, 1.05)); ob(lathe([(0, -.52), (.42, -.52)], 48), w2, (x, 1.1, .6 + z)); [ob(ring(.55, .03, 40), ir, (x, 1.1 + y, .6 + z)) for y in (-.3, .3)]; ob(rod(.05, .2, 10, 'y'), GOLD(), (x, .5, .42 + z))
    ob(slab(12, 5, .2, 0), WOOD('bk', 2, base=hexc('4A2C1A'), dark=hexc('1E1008')), (0, 2.0, 1.5)); wx = WAX()
    for x, h in ((-2.25, .55), (-2.05, .34), (2.35, .42), (2.6, .6)): ob(rod(.10, h, 20, bev=.03, rough=.01, cuts=6), wx, (x, -.1, h / 2)); ob(ball(.05, 14, .8, .8, 1.8), mat('flame', hexc('FFC060'), hexc('FF8020'), bump=0, glow=(1, .20, .012, 1), glowe=2.6), (x, -.1, h + .09)); lamp((x, -.25, h + .2), (1, .55, .22), 14, .06)
    lamp((-.8, -3.2, 2.6), (1, .78, .5), 210, .8); lamp((2.6, .2, 2.7), (.35, .65, 1.0), 120, .5); sky((.10, .12, .22), .4); pcam((0, -5.2, 1.05), (0, 0, .60), 46, 1024, 400); finish('mode_weekly', S)

def mode_daily(S=40):
    """The sundial court at noon."""
    import props
    R = random.Random(8); sa = STONE('sand', base=hexc('C09A68'), dark=hexc('7A5A36'), hi=hexc('DCBC8A'), wearc=hexc('EED8AE')); s2 = STONE('sand2', base=hexc('A8845A'), dark=hexc('66492C'), wearc=hexc('D8BC90')); br = BRASS(); bn = BONE(); floor(-8, 8, -4, 7, [sa, s2], R, 1.3, 1.0); wall((-9, 7, 0), 'x', 18, 5, [sa, s2], R, .8)
    for x in (-6.2, -3.6, 3.6, 6.2): ob(rod(.55, 3.4, 32, rough=.02, cuts=12), sa, (x, 5.2, 1.8)); ob(slab(1.5, .4, 1.5, .06, .02, 6, x), s2, (x, 5.2, .2)); ob(slab(1.5, .5, 1.5, .08, .02, 6, x), s2, (x, 5.2, 3.7)); put(skull(False), bn, (x, 4.55, 3.0), (0, 0, 0), .7)
    ob(lathe([(0, .3), (2.0, .3), (2.05, .36), (2.14, .38), (2.22, .30), (2.24, 0)], 96, 'z'), sa); ob(lathe([(1.30, .31), (1.34, .36), (1.44, .36), (1.48, .31)], 96, 'z'), br); ob(lathe([(2.3, .16), (2.8, .16), (2.86, 0)], 96, 'z'), s2)
    for k in range(12): a = 2 * PI * k / 12; ob(slab(.13, .34, .06, .015), br, (1.74 * math.cos(a), 1.74 * math.sin(a), .33), (PI / 2, 0, a + PI / 2)); put(femur(1.0, .08), bn, (.80 * math.cos(a + .26), .80 * math.sin(a + .26), .35), (0, 0, a + .26), (.7, .8, .5))
    ob(flat([(-.7, 0), (.75, 0), (.75, 1.5), (.55, 1.35), (.35, .85)], .12, .02), br, (0, 0, .3), (0, 0, .35)); put(skull(False), bn, (.05, -.35, .62), (0, 0, .1), .62)
    l = bpy.data.lights.new('l', 'SUN'); l.color = (1, .82, .52); l.energy = 5.5; l.angle = .03; q = bpy.data.objects.new('l', l); link(q); q.rotation_euler = Vector((-.75, -.45, .62)).to_track_quat('Z', 'Y').to_euler(); sky((.40, .46, .66), .55); pcam((0, -6.0, 1.9), (0, 0, .95), 44, 1024, 400); finish('mode_daily', S, post=haze(.12, .1, .35, (1.0, .78, .40), .35))

def mode_rush(S=40):
    """The boss gate: a shut portcullis, fire bowls, chains; the bosses are put in front of it (modes.py)."""
    R = random.Random(9); st = STM('r'); ir = IRON(); bn = BONE(); wall((-9, 3.2, -.2), 'x', 6.6, 6, st, R, .7); wall((2.4, 3.2, -.2), 'x', 6.6, 6, st, R, .7); floor(-9, 9, -3, 4, st, R, 1.3, 1.0); s2 = STONE('pil', base=hexc('9A93A0'), dark=hexc('544E5C'))
    for k in range(11): a = PI * (k + .5) / 11; ob(slab(.86, .8, .9, .07, .03, 5, k), s2, (2.65 * math.cos(a), 2.9, 1.9 + 2.65 * math.sin(a)), (0, -(a - PI / 2), 0))
    for s in (-1, 1): [ob(slab(.85, .78, .9, .07, .03, 5, k), s2, (s * 2.65, 2.9, .35 + k * .8)) for k in range(3)]; put(skull(True), bn, (s * 4.3, 2.75, 2.9), (0, 0, s * .12), 1.15)
    for i in range(8): x = -1.93 + i * .55; ob(rod(.075, 5, 14), ir, (x, 3.1, 2.4)); ob(lathe([(.12, 0), (0, -.4)], 8, 'z'), ir, (x, 3.1, .35))
    for z in (.9, 1.8, 2.7, 3.6): ob(slab(4.6, .13, .06, .02), ir, (0, 3.02, z)); [ob(ball(.07, 10), ir, (-1.93 + i * .55, 2.97, z)) for i in range(8)]
    ob(slab(6, 6, .2, 0), mat('void', hexc('180604'), hexc('0A0302'), bump=0, glow=(1, .06, .005, 1), glowe=.03), (0, 5.4, 2.4)); fl = mat('flame', hexc('FFC060'), hexc('FF8020'), bump=0, glow=(1, .20, .012, 1), glowe=2.6)
    for s in (-1, 1):
        for x, y in ((3.35, 1.5), (6.4, 1.9)): ob(lathe([(0, 1.0), (.30, 1.05), (.52, 1.32), (.56, 1.32), (.34, .95), (.09, .84), (.08, .12), (.34, 0), (0, 0)], 36, 'z'), ir, (s * x, y, 0)); [ob(ball(.17, 14, .9, .9, 2.0), fl, (s * x + dx, y, 1.52 + dz), sc=(k, k, k)) for dx, dz, k in ((0, .12, 1.25), (-.22, -.02, .85), (.22, -.03, .8), (.05, .5, .55))]; lamp((s * x, y - .5, 2.1), (1, .45, .14), 190, .2)
    lamp((0, -3.4, 3.4), (1, .62, .40), 260, .8); lamp((0, 4.4, .4), (1, .16, .03), 150, .5); sky((.12, .08, .16), .4); pcam((0, -7.4, 1.6), (0, 3, 1.75), 42, 1024, 400); finish('mode_rush', S, post=haze(.5, .5, .2, (1.0, .28, .06), .30))

def mode_curses(S=40):
    """The cursed altar: skulls with fire in their eyes, red candles, runes."""
    R = random.Random(5); st = STM(); bn = BONE(base=hexc('CBB792'), dark=hexc('74593A')); wx = WAX('rw', base=hexc('8C1A20'), dark=hexc('4A080E'), hi=hexc('B8383C')); g = GOLD(); f = mat('eye', hexc('FF4010'), hexc('FF2000'), bump=0, glow=(1, .025, .0, 1), glowe=1.25); fl = mat('flame', hexc('FFC060'), hexc('FF8020'), bump=0, glow=(1, .20, .012, 1), glowe=2.6)
    wall((-7, 1.6, -.6), 'x', 14, 4.6, st, R); ob(slab(9.5, .35, 1.3, .06, .03, 24, 2), st[2], (0, 0, -.18)); ob(slab(6.6, .32, .7, .05, .03, 20, 4), st[0], (0, .55, .30))
    for i, (x, y, z, s) in enumerate(((0, -.1, .62, 1.05), (-1.35, -.05, .50, .84), (1.35, -.05, .50, .84), (-2.55, -.1, .46, .74), (2.55, -.1, .46, .74), (-.70, .60, .98, .70), (.70, .60, .98, .70), (-1.95, .60, .94, .64), (1.95, .60, .94, .64), (-3.7, .0, .40, .64), (3.7, .0, .40, .64))):
        rz = R.uniform(-.2, .2) - x * .06; put(skull(True), bn, (x, y, z), (.02, 0, rz), s); lit = i in (0, 1, 2, 5, 6, 9, 10)
        if lit: [ob(ball(.078 * s, 14), f, (x + sx * .185 * s, y - .235 * s, z - .035 * s)) for sx in (-1, 1)]; lamp((x, y - .62 * s, z - .05), (1, .14, .04), 8 * s, .05)
    for k in range(5): a = PI * (k + .5) / 5; ob(lathe([(.075, 0), (.05, .16), (0, .34)], 10, 'z'), g, (-.44 * math.cos(a), -.06 - .40 * math.sin(a), 1.04))
    ob(tube([(-.46 * math.cos(a), -.06 - .42 * math.sin(a), 1.03) for a in np.linspace(-.3, PI + .3, 40)], .062, 6), g)
    for x, y, h in ((-3.05, -.35, .55), (-3.25, -.1, .8), (3.1, -.35, .7), (3.3, -.1, .45), (-.72, -.42, .28), (.74, -.42, .34), (-4.5, -.2, .9), (4.4, -.2, .6)): ob(rod(.105, h, 20, bev=.03, rough=.012, cuts=8, seed=x), wx, (x, y, h / 2)); ob(ball(.055, 14, .8, .8, 1.8), fl, (x, y, h + .10)); lamp((x, y - .12, h + .2), (1, .42, .14), 20, .06)
    lamp((0, -3.4, 2.8), (1, .30, .26), 130, .8); lamp((0, 1.0, 3.0), (1, .08, .08), 120, .5); sky((.20, .05, .09), .35); pcam((-1.05, -5.6, 1.35), (-1.05, 0, .62), 46, 1024, 400); finish('mode_curses', S)

if __name__ == '__main__':
    clear(); globals()[sys.argv[1]](*([int(sys.argv[2])] if len(sys.argv) > 2 else []))
