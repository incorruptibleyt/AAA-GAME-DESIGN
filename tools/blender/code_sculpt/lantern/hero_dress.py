"""Fix 5 of the Jan 1 2027 review ("the event costumes are still one shared body"): the Lion Dance and the Jade Dragon
cut for each of the five heroes, each with one big piece that changes the hero's shape from above (a run's camera).

  python hero_dress.py TEX lion|jade knight|barbarian|mage|rogue|warden [shots]

Lion Dance (a lion dance troupe):  knight = the lion's guard (gold shoulder plates),  barbarian = the drummer (a great
ruff of fur over the shoulders and a studded belt),  mage = the lantern keeper (a long silk robe and wide sleeves),
rogue = the cymbal dancer (a big silk bow on the back with long tails),  warden = the fan dancer (a standing gold
collar and two long coat tails).
Jade Dragon:  knight = stacked jade shoulder plates,  barbarian = jade spikes over the shoulders and down the back,
mage = a long dark silk robe with a jade hem,  rogue = three jade fins spread on the back like wings,  warden = a coat
of jade scale to the knee and a high jade collar.

Writes out/<outfit>_<hero>_body.glb (its one part is still LBody / JBody) and out/<outfit>_<hero>_{diffuse,normal,
glow}.webp at 1024/512/256, which HeroSculpt.wear picks over the shared body when they are there.
"""
import os, sys
T = int(sys.argv[1]); OUT_ = sys.argv[2]; HERO = sys.argv[3]; SHOTS = len(sys.argv) > 4
sys.argv = sys.argv[:1]
from jade import *     # (which brings in lion's LBODY and everything it uses)
if OUT_ == 'hunter':
    from master import *   # (the Hunt Master's QB, its leather, moss, fur and leaf paints)

BASE = {'lion': LBODY, 'jade': JBODY}.get(OUT_) or QB
NAME = {'lion': 'LBody', 'jade': 'JBody'}.get(OUT_, 'QBody')


def keep(lst, drop):
    return [p for i, p in enumerate(lst) if i not in drop]


def robe_f(z0=.64, z1=.07, r0=.272, r1=.43, t=.016, wav=.012, n=12):
    def f(p):
        r = np.sqrt(p[:, 0] ** 2 + (p[:, 1] * 1.12) ** 2); a = np.arctan2(p[:, 0], -p[:, 1]); k = np.clip((z0 - p[:, 2]) / (z0 - z1), 0, 1)
        R = r0 + (r1 - r0) * k ** 1.3 + wav * np.sin(a * n) * k
        return np.maximum(np.abs(r - R) - t, np.maximum(p[:, 2] - z0, z1 - p[:, 2])) * .8
    return f


def robe_c(base, hem='FFD465', band='1CB7A0', z1=.07):
    H, B = rgb(hem), rgb(band)
    def c(p, N, A, cv):
        k, g = base(p, N, A, cv); z = p[:, 2]; a = np.arctan2(p[:, 0], -p[:, 1])
        k = mix(k, H, sm(.012, .006, np.abs(z - (z1 + .045)) - .022))            # a gold hem
        k = mix(k, B, sm(.008, .004, np.abs(z - (z1 + .095))))                   # a line over it
        cl = np.abs(np.modf((a / (PI / 6)) + 10.5)[0] - .5) * .14 + np.abs(z - (z1 + .16)) * 1.2   # a row of cloud curls
        k = mix(k, H, .85 * sm(.030, .022, np.abs(cl - .035)) * sm(.30, .20, z))
        return k, g
    return c


def robe_wt(P):
    t = sm(.60, .20, P[:, 2]) * .60; s = sm(-.10, .10, P[:, 0]); return {'hips': 1 - t, 'upperleg.l': t * s, 'upperleg.r': t * (1 - s)}


def sleeves(col, r0=.085, r1=.175, t=.014):
    def f(p):
        q = mir(p); s, r, a = axis(q, EL, WR); L = ln(V(*WR) - V(*EL)); k = np.clip(s / L, 0, 1.1); R = r0 + (r1 - r0) * k ** 1.5
        return np.maximum(np.abs(r - R) - t, np.maximum(-(s - .02), s - L - .03)) * .8
    def c(p, N, A, cv):
        k, g = col(p, N, A, cv); q = mir(p); s, r, a = axis(q, EL, WR); L = ln(V(*WR) - V(*EL))
        return mix(k, rgb('FFD465'), sm(.014, .008, np.abs(s - L + .01) - .012)), g
    return Part(f, c, FORE, 0., (0, 0, .82), (.80, .26, .24))


def collar(col, z0=1.13, z1=1.34, r0=.19, r1=.24, t=.016, open_=.55):
    def f(p):
        r = np.sqrt(p[:, 0] ** 2 + (p[:, 1] * 1.05) ** 2); a = np.abs(np.arctan2(p[:, 0], -p[:, 1])); k = np.clip((p[:, 2] - z0) / (z1 - z0), 0, 1)
        top = z1 - .09 * sm(PI, open_, a)       # lower at the front, where it opens
        d = np.maximum(np.abs(r - (r0 + (r1 - r0) * k)) - t, np.maximum(p[:, 2] - top, z0 - p[:, 2]))
        return np.maximum(d, open_ - a) * .8
    return Part(f, col, w1('chest'), 0., (0, 0, 1.24), (.27, .27, .13))


def capelet(col, z0=1.15, z1=.90, r0=.18, r1=.46, t=.016, n=10, wav=.03):
    def f(p):
        r = np.sqrt(p[:, 0] ** 2 + (p[:, 1] * 1.08) ** 2); a = np.arctan2(p[:, 0], -p[:, 1]); k = np.clip((z0 - p[:, 2]) / (z0 - z1), 0, 1)
        lo = z1 + wav * np.cos(a * n)           # a scalloped hem
        return np.maximum(np.abs(r - (r0 + (r1 - r0) * k ** .8)) - t, np.maximum(p[:, 2] - z0, lo - p[:, 2])) * .8
    def wt(P):
        x = np.abs(P[:, 0]); u = sm(.22, .46, x) * .5; sd = np.where(P[:, 0] >= 0, 1., 0.); return {'chest': 1 - u, 'upperarm.l': u * sd, 'upperarm.r': u * (1 - sd)}
    return Part(f, col, wt, 0., (0, 0, 1.02), (.50, .48, .16))


def scaly(A, B, rr=.30, row=.060, wid=.075, inner='FFDD5C', outer='FF9F1E', rim='DE2E22'):
    def c(p, N, A_, cv): s_, r, a = axis(p, A, B); return scale_col(inner, outer, rim, s_, a, rr, row, wid, p), G0(p)
    return c


def ribbon(pts, w, t, st, seed, mirror=True, wt=skirt):
    r = lk(pts, w, t, st, seed, mirror, (1, 0, 0)); r.wt = wt; return r


GOLDR = lambda p, N, A, cv: (lambda k: (mix(k, rgb('D81E22'), sm(.010, .005, np.abs(fbm(p, 2., 3., 1) - .5) * .0 + np.abs(p[:, 2] % .06 - .03) - .022) * .0), G0(p)))(GOLD2(p, N, A, cv)[0])
RIB = [(0, '8E0E18'), (.35, 'E0302A'), (.80, 'FF8A3A'), (1., 'FFD465')]
TEALR = [(0, '07504E'), (.4, '12A08E'), (.85, '7CF0CF'), (1., 'FFE08A')]


def lion(h):
    L = list(BASE)
    if h == 'knight':    # the lion's guard: three lames of gold over each shoulder
        L = keep(L, {16, 17, 18})
        for i, (dz, dx, s) in enumerate([(0., 0., 1.25), (-.06, .06, 1.33), (-.12, .11, 1.40)]):
            c = (.300 + dx, 0., 1.085 + dz)
            def f(p, c=c, s=s):
                q = mir(p); d = ell(q, c, (.165 * s, .170 * s, .105)); d = S(d, ell(q, (c[0], c[1], c[2] - .035), (.150 * s, .155 * s, .090)), .01)
                return np.maximum(d, -(q[:, 0] - .19))
            def col(p, N, A, cv, c=c):
                k, g = GOLD2(p, N, A, cv); q = mir(p); e = ell(q, c, (.165, .170, .095)); return mix(k, rgb('C8161E'), sm(.010, .004, np.abs(q[:, 2] - c[2] + .045) - .006)), g
            L.append(Part(f, col, shoulder, 0., (0, 0, 1.0), (.66, .30, .18)))
        L.append(Part(lambda p: U(cyl(p, (0, -.255, .84), .115, .020, .010, rot(-.06, 0, 0), 1), torus(p, (0, -.262, .84), .118, .018, rot(-.06, 0, 0)), .004), GOLD2, torso, 0., (0, -.26, .84), (.14, .06, .14)))
    elif h == 'barbarian':   # the drummer: a great ruff of fur and a studded belt
        L = keep(L, {7, 16, 17, 18})
        sh = pt(SH, EL, .02)
        for off, r, L_, st, n, sd, dd in ((.0, .110, .420, WH, 18, 21, (.50, -.86)), (-.02, .100, .330, RD, 16, 23, (.70, -.70)), (-.035, .090, .240, GD, 15, 25, (.88, -.46))):
            c = pt(sh, EL, off / .24 + .02); L.append(fr(Fringe(c, r, 0, dd, L_, n, (-.02, -.03), .040, RA, seed=sd, mir=True, wide=1.5), st, shoulder, .008, ((0, 0, 1.0), (.75, .38, .34))))
        L.append(Part(lambda p: np.maximum(np.abs(np.sqrt(p[:, 0] ** 2 + (p[:, 1] * 1.16) ** 2) - .262) - .034, np.abs(p[:, 2] - .650) - .062) * .85 - .006,
                      lambda p, N, A, cv: (mix(rgb('5A1A0E'), rgb('A8321C'), sm(-.5, .8, N[:, 2] * .5 - N[:, 1] * .5 + fbm(p, 9., 4., 2) - .5)), G0(p)), w1('hips')))
        L.append(Part(lambda p: un([sph(p, (np.sin(a) * .300, -np.cos(a) * .300 / 1.16, .650), .022) for a in np.linspace(-2.6, 2.6, 9)]), GOLD2, w1('hips'), 0., (0, 0, .65), (.33, .30, .04)))
    elif h == 'mage':        # the lantern keeper: a long robe and wide sleeves
        L = keep(L, {10, 11, 12, 13, 14, 15, 19, 20})
        L.append(Part(robe_f(), robe_c(RED), robe_wt, 0., (0, 0, .36), (.47, .42, .30)))
        L.append(sleeves(RED))
    elif h == 'rogue':       # the cymbal dancer: the sash's long ends fly out at both hips
        L = keep(L, {8})
        L.append(ribbon([(.25, -.10, .66), (.40, -.02, .60), (.52, .10, .50), (.58, .20, .36)], .085, .020, TEALR, 91., True, lambda P: (lambda t: {'hips': 1 - t, 'upperleg.l': t * (P[:, 0] > 0), 'upperleg.r': t * (P[:, 0] <= 0)})(sm(.60, .36, P[:, 2]) * .3)))
        L.append(Part(lambda p: ell(mir(p), (.262, -.08, .655), (.045, .060, .070)), GOLD2, w1('hips'), 0., (0, -.08, .655), (.31, .07, .08)))
    elif h == 'warden':      # the fan dancer: a standing collar and two long coat tails
        L.append(capelet(scaly((0, 0, 1.15), (0, 0, .90))))
        L.append(ribbon([(.08, .24, .64), (.16, .33, .46), (.20, .40, .26), (.19, .44, .10)], .095, .022, RIB, 95., True, skirt))
    return L


def jade_(h):
    L = list(BASE)
    if h == 'knight':        # three lames of jade under each shoulder dragon, out past the arm
        for i, (dz, dx, s) in enumerate([(0., .08, 1.25), (-.065, .13, 1.35), (-.13, .18, 1.45)]):
            c = (.300 + dx, .02, .99 + dz)
            def f(p, c=c, s=s):
                q = mir(p); d = box(q, c, (.13 * s, .15 * s, .030), .025); return np.maximum(d, -(q[:, 0] - .19))
            def col(p, N, A, cv, c=c):
                k, g = JADE(p, N, A, cv); q = mir(p); e = box(q, c, (.13, .15, .030), .025); return mix(k, rgb('F2BE4A'), sm(.016, .008, np.abs(e + .012))), g
            L.append(Part(f, col, shoulder, 0., (0, .02, .92), (.80, .30, .16)))
    elif h == 'barbarian':   # jade spikes over the shoulders and down the back
        sp = [((.30, -.02, 1.08), (.66, -.06, 1.22)), ((.32, .06, 1.04), (.70, .10, 1.10)), ((.30, .14, 1.00), (.62, .26, .98)),
              ((.34, .00, .98), (.64, .00, .90))]
        for a, b in sp:
            mirror = abs(a[0]) > .01
            L.append(Part(lambda p, a=a, b=b, m=mirror: cap(mir(p) if m else p, a, b, .075, .008), JADE2, w1('chest') if a[2] > .9 else torso, 0.,
                          (0, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2), (max(abs(a[0]), abs(b[0])) + .08, abs(b[1] - a[1]) / 2 + .08, abs(b[2] - a[2]) / 2 + .08)))
    elif h == 'mage':        # a long robe of dark silk with a jade hem
        drop = {i for i, p in enumerate(L) if getattr(p, 'wt', None) is skirt}
        L = keep(L, drop | {4, 5})
        L.append(Part(robe_f(r0=.285), robe_c(NIGHT, hem='F2BE4A', band='6FF0C2'), robe_wt, 0., (0, 0, .36), (.47, .42, .30)))
        L.append(sleeves(NIGHT2, r0=.11))
    elif h == 'rogue':       # three jade fins spread on the back like wings
        for i, (pts, w) in enumerate([([(.10, .24, 1.08), (.32, .40, 1.20), (.56, .50, 1.18), (.78, .56, 1.06)], .13),
                                       ([(.10, .25, .98), (.30, .44, .96), (.52, .54, .86), (.68, .58, .70)], .11),
                                       ([(.08, .24, .88), (.24, .42, .78), (.40, .50, .62), (.50, .52, .46)], .09)]):
            f = lk(pts, w, .026, FIN, 120. + i, True, (0, .6, 1)); f.wt = w1('chest') if i < 2 else torso; L.append(f)
    elif h == 'warden':      # a coat of jade scale to the knee and a high jade collar
        L.append(Part(robe_f(z0=.66, z1=.26, r0=.29, r1=.40, t=.018, wav=.0, n=1),
                      jscale((0, 0, .66), (0, 0, .26), .30, .062, .085, False), robe_wt, 0., (0, 0, .46), (.44, .40, .22)))
        L.append(capelet(jscale((0, 0, 1.15), (0, 0, .90), .30, .062, .085, False), r1=.48))
    return L


def leaf_wing(pts, w, st, seed, wt):
    return P_(leaflet(lk(pts, w, .022, st, seed, True, (0, .6, 1)), 'FFF2B0', 0., 6, 1.5, .009), wt)


def hunter(h):
    """Hunt Master (Jan 2 2027, the rest of fix 5): knight = leather pauldrons with a stag's tines, barbarian = a great
    wolf pelt over the shoulders, mage = a long moss robe hemmed in gold leaves, rogue = three great autumn leaves
    spread on the back, warden = a fur capelet over a moss coat to the knee."""
    L = list(BASE)
    if h == 'knight':
        for i, (dz, dx, s) in enumerate([(0., .02, 1.22), (-.065, .08, 1.30), (-.13, .13, 1.38)]):
            c = (.300 + dx, 0., 1.075 + dz)
            def f(p, c=c, s=s):
                q = mir(p); d = ell(q, c, (.160 * s, .165 * s, .100)); d = S(d, ell(q, (c[0], c[1], c[2] - .035), (.145 * s, .150 * s, .085)), .01)
                return np.maximum(d, -(q[:, 0] - .19))
            def col(p, N, A, cv, c=c):
                k, g = LEH(p, N, A, cv); q = mir(p)
                k = mix(k, rgb('F4BE48'), sm(.010, .004, np.abs(q[:, 2] - c[2] + .045) - .008))   # a gold band round each lame
                return mix(k, rgb('2E5E30'), .5 * sm(.02, .0, q[:, 2] - c[2] - .05)), g
            L.append(Part(f, col, shoulder, 0., (0, 0, 1.0), (.66, .30, .18)))
        for sx in (1, -1):   # a stag's tines rising off each pauldron
            for a_, b_ in (((.40, .02, 1.12), (.50, .06, 1.42)), ((.45, .03, 1.26), (.60, .02, 1.36))):
                A_, B_ = (sx * a_[0], a_[1], a_[2]), (sx * b_[0], b_[1], b_[2])
                L.append(Part(lambda p, A_=A_, B_=B_: cap(p, A_, B_, .034, .012), lambda p, N, A, cv: (mix(rgb('CDB894'), rgb('FFF4DC'), sm(-.4, .8, N[:, 2])), G0(p)), shoulder))
    elif h == 'barbarian':
        sh = pt(SH, EL, .02)
        for off, r, L_, n, sd, dd in ((.0, .140, .560, 20, 31, (.50, -.86)), (-.02, .125, .440, 18, 33, (.70, -.70)), (-.035, .105, .320, 16, 35, (.88, -.46))):
            c = pt(sh, EL, off / .24 + .02); L.append(fr(Fringe(c, r, 0, dd, L_, n, (-.02, -.03), .044, RA, seed=sd, mir=True, wide=1.5), FUZ, shoulder, .008, ((0, 0, 1.0), (.78, .40, .36))))
    elif h == 'mage':
        L = keep(L, {4, 5, 12, 13, 14, 15})
        L.append(Part(robe_f(), robe_c(MOS, hem='F4BE48', band='EE9426'), robe_wt, 0., (0, 0, .36), (.47, .42, .30)))
        L.append(sleeves(MOS))
    elif h == 'rogue':
        for i, (pts, w, st) in enumerate([([(.10, .24, 1.08), (.32, .40, 1.22), (.56, .50, 1.20), (.78, .56, 1.08)], .15, L2),
                                           ([(.10, .25, .98), (.30, .44, .96), (.52, .54, .86), (.68, .58, .70)], .13, L3),
                                           ([(.08, .24, .88), (.24, .42, .78), (.40, .50, .62), (.50, .52, .46)], .11, L1)]):
            L.append(leaf_wing(pts, w, st, 140. + i, w1('chest') if i < 2 else torso))
    elif h == 'warden':
        L = keep(L, {4})
        L.append(Part(robe_f(z0=.62, z1=.24, r0=.30, r1=.41, t=.018, wav=.010, n=9), robe_c(MOS, hem='F4BE48', band='4E9A34', z1=.24), robe_wt, 0., (0, 0, .43), (.45, .41, .21)))
        L.append(capelet(fuz, r1=.48))
    return L


BODY = {'lion': lion, 'jade': jade_}.get(OUT_, hunter)(HERO)
if __name__ == '__main__':
    alone()
    base = OUT_
    q = {NAME: PT(BODY, (-.90, -.60, -.01), (.90, .62, 1.52), .0076, 16000, 1.15, .016, aow=.65, locks=BODY)}
    if T <= 1024:
        for v in q.values(): v['h'] *= 1.35
    for v in q.values(): v['low'] = with_locks(v['locks'], v['lo'], v['hi'], v['h'], v['tris']); v['round'] = True
    tag = f'{base}_{HERO}'
    lo, files = finish(q, T, tag if T > 1024 else tag + 't', 'out', None, .8)
    if T > 1024:
        webp(files, f'out/{tag}', sz=(1024, 512, 256)); skin_export(lo[NAME], BODY, files, NAME, f'out/{tag}_body.glb')
    if SHOTS:
        if not os.environ.get('NOHEAD'): heroes(['hero_' + HERO])
        for o in bpy.data.objects:
            if o.name.startswith('Ico'): o.hide_render = True
        for n, (az, el) in dict(a=(20, 8), b=(205, 14), c=(200, 55)).items(): shot(f'/tmp/cos/{tag}_{n}.png', (0, .05, 1.0), 6.6, az, el, (560, 680), 62, 10)
