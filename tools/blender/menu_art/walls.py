"""The menus' walls. python walls.py NAME [px]   (see mkit.py)"""
from mkit import *

def bones(T=4.0):
    """An ossuary: rows of skulls bedded between stacked long bones."""
    R = random.Random(5); B = [BONE('bone%d' % i, base=hexc(c), dark=hexc(d)) for i, (c, d) in enumerate((('CDB88C', '7C6340'), ('BBA272', '6B5230'), ('DACBA6', '927A54')))]
    ks = [skull(True), skull(False)]; fs = [femur(1.5, .10), femur(1.2, .09)]
    for r in range(4):
        z = r * 1.0
        n = 5
        for i in range(n):
            x = (i + .5 * (r % 2)) * T / n; s = .60 + R.uniform(-.03, .04); m = R.randrange(3)
            me = (ks[0] if R.random() < .55 else ks[1]).copy(); me.materials.clear()
            ob(me, B[m], (x + R.uniform(-.03, .03), -.08 + R.uniform(-.04, .04), z + .33), (R.uniform(-.12, .18), R.uniform(-.10, .10), R.uniform(-.28, .28)), s)
        for k in range(3):
            x = R.uniform(0, 1.4); zz = z + .74 + (k % 2) * .13 - .02
            while x < T + 1.0:
                me = R.choice(fs).copy(); me.materials.clear(); L = 1.5
                ob(me, B[R.randrange(3)], (x % T, .05 - (k == 2) * .16 + R.uniform(-.03, .03), zz - (k == 2) * .05 + R.uniform(-.02, .02)), (R.uniform(-.5, .5), R.uniform(-.05, .05), R.uniform(-.04, .04)), R.uniform(.92, 1.0)); x += L * 1.06
        for i in range(n):      # a second row looks out from behind, and bones fill what is left
            me = ks[1].copy(); me.materials.clear(); ob(me, B[R.randrange(3)], ((i + .5 + .5 * (r % 2)) * T / n, .30, z + .36), (R.uniform(-.1, .1), R.uniform(-.2, .2), R.uniform(-.4, .4)), .62)
        for k in range(12):
            me = R.choice(fs).copy(); me.materials.clear(); ob(me, B[R.randrange(3)], (R.uniform(0, T), .42, z + R.uniform(0, 1)), (R.uniform(-.5, .5), R.uniform(-.5, .5), 0), 1.0)
    tile('bones', T, PX, mat('dirt', hexc('2C211A'), hexc('130D0A'), hexc('3A2C22'), scale=3, bump=.6))

def planks(T=4.0):
    """Old boards, each with its own grain, nailed at the ends."""
    R = random.Random(8); n = 7; w = T / n
    M = [WOOD('w%d' % i, 2, base=hexc(c), dark=hexc(d), scale=6 + i) for i, (c, d) in enumerate((('7B5232', '3B2415'), ('6B452A', '301C10'), ('8A6240', '472C1A')))]
    nail = IRON('nail')
    for c in range(n):
        z = R.uniform(0, 3); ls = [T * .55, T * .45] if c % 2 else [T * .4, T * .6]
        for L in ls:
            ob(slab(w - .025, L - .025, .16, .02, .02, 14, c * 7 + int(L * 9), 2.2, .05), M[R.randrange(3)], (c * w + w / 2, R.uniform(-.03, .03), (z + L / 2) % T), (0, R.uniform(-.004, .004), 0), seed=c * 3 + L)
            for zz in (z + .16, z + L - .16):
                for dx in (-.17, .17): ob(ball(.034, 14, 1, .6, 1), nail, (c * w + w / 2 + dx, -.09, zz % T))
            z += L
    tile('planks', T, PX)

def forge(T=4.0):
    """Black iron plates, riveted, hammered and heat-stained."""
    R = random.Random(3); M = [IRON('p%d' % i, base=hexc(c), dark=hexc(d), scale=3.0, bump=.5, vary=.16, metal=.7, cells=0) for i, (c, d) in enumerate((('4C454A', '231D20'), ('5B4A42', '2B1E1A'), ('3E3C44', '1C1A20')))]
    rv = IRON('rivet', base=hexc('77706E'), hi=hexc('A39A92')); rows = 4; h = T / rows
    for r in range(rows):
        cs = [1.5, 1.2, 1.3] if r % 2 else [1.25, 1.55, 1.2]; x = .55 * (r % 2) + .2 * r
        for k, w in enumerate(cs):
            cx = (x + w / 2) % T; cz = r * h + h / 2; y = R.choice((0, -.05, -.02))
            ob(slab(w - .03, h - .03, .14, .035, .03, 16, r * 5 + k, 1.6), M[R.randrange(3)], (cx, y, cz), (R.uniform(-.015, .015), 0, R.uniform(-.015, .015)))
            nx = max(2, round(w / .38))
            for i in range(nx):
                for zz in (-h / 2 + .12, h / 2 - .12): ob(ball(.05, 16, 1, .7, 1), rv, ((cx - w / 2 + .14 + (w - .28) * i / (nx - 1)) % T, y - .08, cz + zz))
            for zz in (-.14, .14):
                for s in (-1, 1): ob(ball(.05, 16, 1, .7, 1), rv, ((cx + s * (w / 2 - .14)) % T, y - .08, cz + zz))
            x += w
    tile('forge', T, PX, mat('hot', hexc('3A1408'), hexc('120402'), hexc('7A2A0C'), scale=1.5, bump=.2))

def vault(T=4.0):
    """The wall of a bone bank: iron strongbox doors in brass frames, a ring and a keyhole on each."""
    R = random.Random(11); D = [IRON('d%d' % i, base=hexc(c), dark=hexc(d), metal=.75) for i, (c, d) in enumerate((('4F4A4C', '282326'), ('5A4B40', '2C201A'), ('45444E', '201E26')))]
    br = BRASS(); go = GOLD(); hole = mat('hole', (0.002, 0.002, 0.002, 1), (0.001, .001, .001, 1), (0.004, .003, .003, 1), bump=0)
    nx, nz = 4, 5; w, h = T / nx, T / nz; sk = skull(False, .018)
    for j in range(nz):
        for i in range(nx):
            cx, cz = i * w + w / 2, j * h + h / 2; big = (i * 3 + j * 5) % 7 == 0
            for s in (-1, 1):
                ob(slab(.09, h, .2, .025, .008, 6, i + j), br, (cx + s * (w / 2 - .035), -.02, cz)); ob(slab(w, .09, .2, .025, .008, 6, i * 2 + j), br, (cx, -.035, cz + s * (h / 2 - .035)))
            ob(slab(w - .2, h - .2, .12, .03, .012, 10, i * 7 + j, 2.4), D[R.randrange(3)], (cx, .03, cz))
            ob(slab(w - .36, h - .36, .05, .02, .006, 8, i + j * 9), D[R.randrange(3)], (cx, -.035, cz))
            for sx in (-1, 1):
                for sz in (-1, 1): ob(ball(.032, 14, 1, .7, 1), br, (cx + sx * (w / 2 - .145), -.05, cz + sz * (h / 2 - .145)))
            if big: me = sk.copy(); me.materials.clear(); ob(me, go, (cx, -.05, cz + .03), (.05, 0, 0), (.36, .22, .36))
            else:
                ob(lathe([(0, -.06), (.05, -.055), (.07, -.03), (.075, 0)], 24), br, (cx - .17, -.06, cz + .02)); ob(ring(.10, .017, 32), br, (cx - .17, -.125, cz - .075), (.12, 0, 0))
                ob(flat([(-.05, -.08), (.05, -.08), (.055, .0), (.035, .07), (0, .085), (-.035, .07), (-.055, 0)], .03, .006), br, (cx + .19, -.07, cz))
                ob(rod(.018, .05, 14, 'y'), hole, (cx + .19, -.075, cz + .02)); ob(slab(.014, .06, .05, 0), hole, (cx + .19, -.075, cz - .015))
    tile('vault', T, PX)

def library(T=4.0):
    """Shelves of old books, some leaning, a skull and a candle stub among them."""
    R = random.Random(21); rows = 4; H = T / rows; wd = WOOD('shelf', 0, base=hexc('5E3C22'), dark=hexc('2A180D')); gilt = GOLD('gilt', rough=.45, gloss=.6)
    cols = [('7C2A22', '3B100E'), ('2F5138', '14261A'), ('34456F', '161E36'), ('6B4524', '321E0F'), ('553263', '26142E'), ('27575A', '0F292B'), ('8A6A33', '453113'), ('43342B', '1D1511')]
    C = [mat('bk%d' % i, hexc(a), hexc(b), None, scale=7, rough=.62, bump=.35, vary=.2, wear=.9, wearc=hexc('B79A6A'), grime=.6, gloss=.2) for i, (a, b) in enumerate(cols)]
    pg = PAPER('pages'); bn = BONE(); wx = WAX()
    def spine(w, h, d):
        bm = bmesh.new(); n = 9; pr = [(-w / 2, d)] + [(w / 2 * math.sin(a), -w * .30 * math.cos(a)) for a in np.linspace(-PI / 2, PI / 2, n)] + [(w / 2, d)]
        rows_ = [[bm.verts.new((x, y, z)) for x, y in pr] for z in (0, h * .02, h * .98, h)]
        for v in rows_[0] + rows_[3]: v.co.x *= .93
        for a, b in zip(rows_, rows_[1:]):
            for i in range(len(pr) - 1): bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
        bm.faces.new(rows_[3]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); return from_bm(bm)
    for r in range(rows):
        z = r * H; ob(slab(T, .10, .55, .02, .012, 24, r, 1.5), wd, (T / 2, -.05, z + .05), seed=r)
        ob(slab(T, .05, .10, .012, .008, 24, r + 9, 1.5), wd, (T / 2, -.33, z + .015), seed=r + 5)
        x = .02; top = z + .10
        gap = {0: 1.3, 1: 2.9, 2: .5, 3: 2.1}[r]; done = False
        while x < T - .06:
            if not done and x > gap:
                done = True
                if r % 2 == 0: me = skull(False); ob(me, bn, (x + .27, -.05, top + .235), (.0, 0, R.uniform(-.4, .4)), .52); x += .56
                else:
                    zz = top
                    for k in range(3):
                        L = R.uniform(.52, .62); hh = R.uniform(.075, .10); m = C[R.randrange(8)]
                        ob(slab(L, hh, .4, .02), m, (x + .33 + R.uniform(-.03, .03), .02, zz + hh / 2), (0, 0, R.uniform(-.12, .12))); ob(slab(L - .05, hh * .62, .4, .0), pg, (x + .33, -.0, zz + hh / 2)); zz += hh
                    ob(rod(.055, .13, 20, bev=.015), wx, (x + .33, -.02, zz + .06)); ob(rod(.006, .05, 8), IRON(), (x + .33, -.02, zz + .14)); x += .68
                continue
            w = min(R.choice((.09, .11, .12, .14, .17)), T - .03 - x); h = R.uniform(.58, .80); m = C[R.randrange(8)]
            if w < .06: break
            lean = R.uniform(.06, .13) if R.random() < .10 else 0; y = R.uniform(-.14, -.05)
            o = ob(spine(w * .96, h, .35), m, (x + w / 2, y, top), (0, lean, 0))
            for zz in ((.10, .86) if R.random() < .5 else (.14, .30, .70, .86)):
                rb = spine(w * 1.02, .018, .3); ob(rb, gilt if R.random() < .75 else m, (x + w / 2 + math.sin(lean) * h * zz, y - .004, top + h * zz), (0, lean, 0))
            if R.random() < .35: ob(lathe([(0, -.012), (w * .2, -.012), (w * .24, 0)], 5 if R.random() < .5 else 20), gilt, (x + w / 2 + math.sin(lean) * h * .5, y - w * .29, top + h * .52))
            x += w + (.10 if lean else 0)
    tile('library', T, PX, mat('sback', hexc('24160C'), hexc('0E0704'), hexc('2E1D10'), scale=2))

def hall(T=4.0):
    """The trophy hall: dark carved panels, a stud at each corner, a small skull carved in some."""
    R = random.Random(4); w1 = WOOD('stile', 2, base=hexc('5A351E'), dark=hexc('28150A'), vary=.1); w2 = WOOD('rail', 0, base=hexc('5A351E'), dark=hexc('28150A'), vary=.1); w3 = WOOD('panel', 2, base=hexc('6A2E22'), dark=hexc('30110C'), vary=.14, hi=hexc('86463A')); br = BRASS()
    cv = WOOD('carve', 2, base=hexc('7A4A2A'), dark=hexc('371C0E')); nx, nz = 3, 2; w, h = T / nx, T / nz; sk = skull(False, .018)
    for i in range(nx):
        ob(slab(.20, T, .20, .03, .01, 24, i, 1.2), w1, (i * w, -.05, T / 2))
        for j in range(nz):
            cx, cz = i * w + w / 2, j * h + h / 2
            if i == 0: ob(slab(T, .20, .18, .03, .01, 24, j, 1.2), w2, (T / 2, -.06, j * h))
            ob(slab(w - .1, h - .1, .06, .0), w3, (cx, .10, cz))
            for k, (d, y) in enumerate(((.24, .02), (.34, .05))):   # stepped mouldings round the panel
                for s in (-1, 1): ob(slab(.05, h - d, .10, .018), w1, (cx + s * (w / 2 - d / 2 - .0), y, cz)); ob(slab(w - d, .05, .10, .018), w2, (cx, y, cz + s * (h / 2 - d / 2)))
            ob(slab(w - .62, h - .62, .09, .035, .008, 12, i + j * 3), w3, (cx, .04, cz))
            if (i + j) % 2 == 0:
                me = sk.copy(); me.materials.clear(); ob(me, cv, (cx, .02, cz + .12), (0, 0, 0), (.46, .24, .46))
                for s in (-1, 1): me = femur(1.0, .09, .016); ob(me, cv, (cx, .03, cz - .22), (0, s * .6, 0), (.56, .4, .56))
            else:
                ob(flat([(0, .34), (.20, 0), (0, -.34), (-.20, 0)], .06, .015), cv, (cx, -.01, cz)); ob(flat([(0, .22), (.12, 0), (0, -.22), (-.12, 0)], .06, .015), w3, (cx, -.035, cz)); ob(ball(.04, 16, 1, .7, 1), br, (cx, -.07, cz))
            ob(lathe([(0, -.05), (.03, -.045), (.055, -.02), (.07, 0)], 24), br, (i * w, -.15, j * h))
    tile('hall', T, PX)

def cave(T=4.0):
    """A broken rock face with veins of gold in it and a few cut crystals grown out of it."""
    R = random.Random(9); rng = np.random.RandomState(9)
    rk = STONE('rock', base=hexc('6A6170'), dark=hexc('322D3A'), hi=hexc('8A8090'), scale=1.6, bump=.9, vary=.0, wear=.8, wearc=hexc('A79CAA'))
    au = GOLD('vein', bump=.8, scale=9, rough=.4, vary=0); gem = [mat('gem%d' % i, hexc(c), hexc(d), hexc(e), scale=3, rough=.18, bump=0, gloss=1.0, vary=.05) for i, (c, d, e) in enumerate((('46D88A', '14603C', 'C6FFE0'), ('E0485C', '6A1624', 'FFC0C8'), ('5C8CF0', '1E347E', 'D0E0FF')))]
    N = 420; g = np.linspace(0, T, N + 1); X, Z = np.meshgrid(g, g, indexing='ij'); X = X.astype(np.float32); Z = Z.astype(np.float32)
    def facets(n, sl, sd):            # every spot a flat face leaning its own way; faces meet in creases
        r = np.random.RandomState(sd); P = r.rand(n, 2) * T; G = (r.rand(n, 2) - .5) * 2 * sl; H0 = r.rand(n) * sl * .5; H = np.full_like(X, -9)
        for (px, pz), (gx, gz), h0 in zip(P, G, H0):
            dx = (X - px + T / 2) % T - T / 2; dz = (Z - pz + T / 2) % T - T / 2; H = np.maximum(H, h0 + dx * gx + dz * gz - (dx * dx + dz * dz) * 1.4 * (n / 30))
        return H
    def cracks(n, sd):                # how near the line between two cells
        r = np.random.RandomState(sd); P = r.rand(n, 2) * T; d1 = np.full_like(X, 9.); d2 = np.full_like(X, 9.)
        wx, wz = facets(70, .5, 77) * .5, facets(70, .5, 78) * .5
        for px, pz in P:
            dx = (X + wx - px + T / 2) % T - T / 2; dz = (Z + wz - pz + T / 2) % T - T / 2; d = np.sqrt(dx * dx + dz * dz); d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d1, d)
        return d2 - d1
    H = facets(26, .75, 1) * .85 + facets(120, .6, 2) * .30 + facets(500, .6, 3) * .10; cr = cracks(9, 5); H = np.maximum(H - H.mean(), -.30 + H * .1) - .08 * np.exp(-(cr / .06) ** 2)
    th = .055 * np.clip(facets(16, 1.4, 6) * 1.6 + .95, .15, 1.5)       # the vein's width comes and goes
    vein = sm(1.6, .2, cr / np.maximum(th, 1e-4))
    def grid(Y, m):
        me = bpy.data.meshes.new('g'); n = N + 1; v = np.stack([X, -Y, Z], -1).reshape(-1, 3); i = np.arange(N * n).reshape(N, n)[:, :N].ravel(); f = np.stack([i, i + n, i + n + 1, i + 1], -1)
        me.from_pydata(v.tolist(), [], f.tolist()); me.update(); return ob(me, m, seed=1)
    grid(H, rk); grid(H - .10 + vein * .19, au)
    def at(x, z): return float(H[int(x % T / T * N), int(z % T / T * N)])
    for k in range(6):
        x, z = R.uniform(0, T), (k + R.uniform(.2, .8)) * T / 6; m = gem[k % 3]
        for q in range(7):
            L = R.uniform(.16, .40) * (1.25 if q == 0 else .8); r = L * .22; bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=r * .85, radius2=r, depth=L); tip = bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=r, radius2=.002, depth=r * 1.6)
            for v in tip['verts']: v.co.z += L / 2 + r * .8
            bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4); a = q * 2 * PI / 6 + R.uniform(-.3, .3); o = .0 if q == 0 else .10; xx, zz = x + math.cos(a) * o, z + math.sin(a) * o
            ob(from_bm(bm), m, (xx, -at(xx, zz) - L * .25, zz), (1.0 - math.sin(a) * (.0 if q == 0 else .7), 0, 0) if False else (PI / 2 - .5 - math.sin(a) * (0 if q == 0 else .6), math.cos(a) * (0 if q == 0 else .7), 0), smooth=False)
    tile('cave', T, PX)

def gate(T=4.0):
    """A forged iron gate over the dark: twisted bars, collars, spear points."""
    R = random.Random(2); ir = IRON('gate', wear=1.0); ir2 = IRON('gate2', base=hexc('5A5660')); n = 6; w = T / n
    def twist(L, s):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts: v.co = (v.co.x * .10, v.co.y * .10, v.co.z * L)
        for i in range(1, 60): bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, -L / 2 + L * i / 60), plane_no=(0, 0, 1))
        for v in bm.verts:
            a = max(-1, min(1, v.co.z / (L * .28))) * PI * 1.5 * s; c, q = math.cos(a), math.sin(a); v.co = (v.co.x * c - v.co.y * q, v.co.x * q + v.co.y * c, v.co.z)
        bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > .8], offset=.012, segments=2, affect='EDGES'); return from_bm(bm)
    for i in range(n):
        x = i * w + w / 2
        for j in range(2):
            z = j * T / 2; ob(twist(T / 2, 1 if i % 2 else -1), ir, (x, -.05, z + T / 4))
            ob(lathe([(.05, -.10), (.085, -.07), (.085, .07), (.05, .10)], 20, 'z'), ir2, (x, -.05, z + T / 4))
            ob(slab(.17, .20, .17, .03), ir2, (x, -.06, z)); ob(ball(.045, 16, 1, .7, 1), ir2, (x, -.16, z))
            if (i + j) % 3 == 0:
                for s in (-1, 1): ob(tube([(x + s * (.05 + .20 * math.sin(t * PI * .9)), -.05, z + T / 4 + .18 + .34 * t - .1 * t * t) for t in np.linspace(0, 1, 14)] + [(x + s * (.11 + .06 * math.cos(a)), -.05, z + T / 4 + .40 + .05 * math.sin(a)) for a in np.linspace(.2, 4.6, 12)], .022, 5), ir, (0, 0, 0))
    for j in range(2): ob(slab(T, .13, .10, .02, .01, 24, j), ir, (T / 2, -.02, j * T / 2))
    tile('gate', T, PX, mat('dark', hexc('0E0B14'), hexc('06040A'), hexc('15111E'), scale=1.4, bump=.3))

def keep(T=4.0):
    """Dressed castle stone: big worn blocks, chipped corners, fine joints."""
    R = random.Random(14); M = [STONE('k%d' % i, base=hexc(c), dark=hexc(d), scale=2.2, bump=.8, cells=1.1 if i == 1 else 0) for i, (c, d) in enumerate((('9C9084', '61564C'), ('8D837A', '544B44'), ('A99C8C', '6D6054')))]
    rows = 6; h = T / rows; mo = mat('mortar', hexc('3F3833'), hexc('241F1B'), hexc('4C443D'), scale=5, bump=.6)
    for r in range(rows):
        x = .47 * (r % 2) + .23 * r; ws = [[1.1, .8, 1.25, .85], [.9, 1.3, .7, 1.1], [1.3, .75, .95, 1.0]][r % 3]
        for k, w in enumerate(ws):
            ob(slab(w - .035, h - .035, .3, .035, .035, 18, r * 9 + k, 1.7, .09), M[R.randrange(3)], ((x + w / 2) % T, R.uniform(-.04, .04), r * h + h / 2), (R.uniform(-.02, .02), 0, R.uniform(-.02, .02))); x += w
    ob(slab(T * 1.0, T, .1, 0), mo, (T / 2, .05, T / 2)); tile('keep', T, PX)

def crypt(T=4.0):
    """The crypt's own wall: rough old blocks of every size, here and there a bone built in."""
    R = random.Random(33); M = [STONE('c%d' % i, base=hexc(c), dark=hexc(d), scale=1.9, bump=1.0, cells=1.3 if i == 2 else 0) for i, (c, d) in enumerate((('8E8A92', '504C56'), ('7C7882', '44404A'), ('9A949A', '5A545E')))]
    mo = mat('mortar', hexc('2B2830'), hexc('17151A'), hexc('38343D'), scale=5, bump=.8); bn = BONE(base=hexc('B9A888'), dark=hexc('70604A'))
    hs = [.74, .60, .78, .56, .70, .62]; z = 0
    for r, h in enumerate(hs):
        x = R.uniform(0, 1); left = T; ws = []
        while left > 1.5: w = R.uniform(.55, 1.25); ws.append(w); left -= w
        ws += [left * .5, left * .5] if left > 1.1 else [left]
        for k, w in enumerate(ws):
            ob(slab(w - .045, h - .045, .34, .05, .05, 18, r * 9 + k, 1.6, 0), M[R.randrange(3)], ((x + w / 2) % T, R.uniform(-.07, .07), z + h / 2), (R.uniform(-.05, .05), R.uniform(-.014, .014), R.uniform(-.05, .05))); x += w
        z += h
    ob(slab(T, T, .1, 0), mo, (T / 2, .04, T / 2)); tile('crypt', T, PX)

if __name__ == '__main__':
    PX = int(sys.argv[2]) if len(sys.argv) > 2 else 1024
    clear(); globals()[sys.argv[1]]()
