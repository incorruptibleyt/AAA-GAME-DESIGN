"""Menu art kit (Dec 2026): real 3D scenes, written in code, rendered flat on for the menus.

Two kinds of picture come out of it:
  tile(name)  a wall that repeats: <name>_c.webp (colour, with the shade in the joints) and
              <name>_n.webp (red, green = the slope; blue = how shiny; alpha is not used).
              The game lights them itself (scripts/menu_backdrop.gd).
  prop(name)  a thing that hangs on a wall or stands on the floor, lit here, see-through round it:
              <name>.webp, and for things in a hero's colour <name>_paint.webp (the coloured part
              alone, in greys, for the game to tint).

One unit is a metre or so; x is right, z is up, the camera looks along +y.
Needs bpy 5.x, numpy, scikit-image (see ../code_sculpt/README.md)."""
import bpy, bmesh, sys, os, math, random, time
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'code_sculpt', 'lantern'))
import kit as K
from kit import V, ln, sm, U, S, ell, box, cap, sph, rot, loc, fbm
PI = math.pi
OUT = os.environ.get('OUT', '/tmp/menu_art')
os.makedirs(OUT, exist_ok=True)
MODE = []      # every material's switch: 0 lit, 1 colour x openness, 2 slope and shine, 3 paint only
PAINT = []     # the materials a hero's colour goes on

def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MODE.clear(); PAINT.clear(); _mats.clear()
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    return sc

def link(o):
    bpy.context.scene.collection.objects.link(o); return o

def hexc(h, a=1.0):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c) + (a,)

# ------------------------------------------------------------------ materials
_mats = {}
def mat(name, base, dark=None, hi=None, scale=3.0, stretch=(1, 1, 1), detail=6.0, rough=.7, metal=0.0, bump=.25, bscale=None,
        gloss=0.0, vary=.12, wear=0.0, wearc=None, glow=None, glowe=0.0, grime=.35, paint=False, rings=0.0, ringax=0, coat=0.0, sheen=0.0, cells=0.0):
    """A painted-looking surface: two tones broken up by noise, dirt in the hollows, worn bright edges."""
    if name in _mats: return _mats[name]
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; N = nt.nodes; L = nt.links; N.clear()
    def nd(t, **k):
        n = N.new(t)
        for a, b in k.items(): setattr(n, a, b)
        return n
    def mixc(a, b, f, bt='MIX'):
        n = nd('ShaderNodeMix', data_type='RGBA', blend_type=bt)
        for s, v in ((6, a), (7, b), (0, f)):
            if isinstance(v, bpy.types.NodeSocket): L.new(v, n.inputs[s])
            else: n.inputs[s].default_value = v
        return n.outputs[2]
    def mth(op, a, b=0.0, c=0.0, cl=False):
        n = nd('ShaderNodeMath', operation=op, use_clamp=cl)
        for s, v in enumerate((a, b, c)):
            if isinstance(v, bpy.types.NodeSocket): L.new(v, n.inputs[s])
            else: n.inputs[s].default_value = v
        return n.outputs[0]
    dark = dark or tuple(x * .45 for x in base[:3]) + (1,)
    hi = hi or tuple(min(1, x * 1.5) for x in base[:3]) + (1,)
    at = nd('ShaderNodeAttribute', attribute_type='OBJECT', attribute_name='seed')
    tc = nd('ShaderNodeTexCoord'); mp = nd('ShaderNodeVectorMath', operation='MULTIPLY'); mp.inputs[1].default_value = stretch
    of = nd('ShaderNodeVectorMath', operation='ADD'); cs = nd('ShaderNodeCombineXYZ')
    s7 = mth('MULTIPLY', at.outputs['Fac'], 7.31); s3 = mth('MULTIPLY', at.outputs['Fac'], 13.77)
    L.new(s7, cs.inputs[0]); L.new(s3, cs.inputs[1]); L.new(s7, cs.inputs[2])
    L.new(tc.outputs['Object'], mp.inputs[0]); L.new(mp.outputs[0], of.inputs[0]); L.new(cs.outputs[0], of.inputs[1])
    n1 = nd('ShaderNodeTexNoise'); n1.inputs['Scale'].default_value = scale; n1.inputs['Detail'].default_value = detail; n1.inputs['Roughness'].default_value = .6
    L.new(of.outputs[0], n1.inputs['Vector'])
    f1 = nd('ShaderNodeMapRange', interpolation_type='SMOOTHSTEP'); f1.inputs[1].default_value = .32; f1.inputs[2].default_value = .68; L.new(n1.outputs[0], f1.inputs[0])
    col = mixc(dark, base, f1.outputs[0])
    n2 = nd('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value = scale * 3.7; n2.inputs['Detail'].default_value = 4; L.new(of.outputs[0], n2.inputs['Vector'])
    f2 = nd('ShaderNodeMapRange', interpolation_type='SMOOTHSTEP'); f2.inputs[1].default_value = .55; f2.inputs[2].default_value = .75; f2.inputs[4].default_value = .5; L.new(n2.outputs[0], f2.inputs[0])
    col = mixc(col, hi, f2.outputs[0])
    height = mth('ADD', n1.outputs[0], mth('MULTIPLY', n2.outputs[0], .35))
    if rings:
        wv = nd('ShaderNodeTexWave', wave_type='BANDS', bands_direction='XYZ'[ringax]); wv.inputs['Scale'].default_value = rings; wv.inputs['Distortion'].default_value = 7.0
        wv.inputs['Detail'].default_value = 3; wv.inputs['Detail Scale'].default_value = 1.2; L.new(of.outputs[0], wv.inputs['Vector'])
        col = mixc(col, dark, mth('MULTIPLY', mth('POWER', wv.outputs[1], 2.0), .6)); height = mth('ADD', height, mth('MULTIPLY', wv.outputs[1], -.5))
    if cells:
        vo = nd('ShaderNodeTexVoronoi', feature='DISTANCE_TO_EDGE'); vo.inputs['Scale'].default_value = cells; L.new(of.outputs[0], vo.inputs['Vector'])
        cr = nd('ShaderNodeMapRange', interpolation_type='SMOOTHSTEP'); cr.inputs[1].default_value = .0; cr.inputs[2].default_value = .05; L.new(vo.outputs[0], cr.inputs[0])
        col = mixc(tuple(x * .3 for x in dark[:3]) + (1,), col, mth('ADD', mth('MULTIPLY', cr.outputs[0], .6), .4)); height = mth('ADD', height, mth('MULTIPLY', cr.outputs[0], .5))
    # each piece a little lighter or darker than its neighbour
    fr = mth('FRACT', mth('MULTIPLY', at.outputs['Fac'], 91.7)); br = mth('ADD', 1.0 - vary, mth('MULTIPLY', fr, vary * 2))
    hsv = nd('ShaderNodeHueSaturation'); L.new(br, hsv.inputs['Value']); L.new(col, hsv.inputs['Color'])
    L.new(mth('ADD', .5 - vary * .06, mth('MULTIPLY', mth('FRACT', mth('MULTIPLY', at.outputs['Fac'], 37.3)), vary * .12)), hsv.inputs['Hue']); col = hsv.outputs[0]
    ga = nd('ShaderNodeNewGeometry')
    if wear:
        pt = nd('ShaderNodeMapRange', interpolation_type='SMOOTHSTEP'); pt.inputs[1].default_value = .515; pt.inputs[2].default_value = .60; L.new(ga.outputs['Pointiness'], pt.inputs[0])
        col = mixc(col, wearc or tuple(min(1, x * 2.6 + .03) for x in base[:3]) + (1,), mth('MULTIPLY', mth('MULTIPLY', pt.outputs[0], wear), mth('ADD', .35, f1.outputs[0]), cl=True))
    bm = nd('ShaderNodeBump'); bm.inputs['Strength'].default_value = bump; bm.inputs['Distance'].default_value = .02; L.new(height, bm.inputs['Height'])
    aon = nd('ShaderNodeAmbientOcclusion'); aon.samples = 6; aon.inputs['Distance'].default_value = .45; L.new(bm.outputs[0], aon.inputs['Normal'])
    aos = nd('ShaderNodeMapRange'); aos.inputs[1].default_value = .30; aos.inputs[2].default_value = .95; L.new(aon.outputs['AO'], aos.inputs[0])
    gc = mixc(tuple(x * .22 for x in dark[:3]) + (1,), col, mth('ADD', mth('MULTIPLY', aos.outputs[0], grime), 1.0 - grime, cl=True))
    bs = nd('ShaderNodeBsdfPrincipled'); L.new(gc, bs.inputs['Base Color']); bs.inputs['Metallic'].default_value = metal
    L.new(mth('ADD', rough - .08, mth('MULTIPLY', n2.outputs[0], .16)), bs.inputs['Roughness']); L.new(bm.outputs[0], bs.inputs['Normal'])
    bs.inputs['Coat Weight'].default_value = coat; bs.inputs['Sheen Weight'].default_value = sheen
    if glow: bs.inputs['Emission Color'].default_value = glow; bs.inputs['Emission Strength'].default_value = glowe
    # mode 1: colour x openness
    e1 = nd('ShaderNodeEmission'); L.new(mixc((0, 0, 0, 1), col if not glow else mixc(col, glow, .9), aos.outputs[0]), e1.inputs[0])
    # mode 2: slope, shine
    e2 = nd('ShaderNodeEmission'); sx = nd('ShaderNodeSeparateXYZ'); L.new(bm.outputs[0], sx.inputs[0]); cb = nd('ShaderNodeCombineColor')
    L.new(mth('ADD', mth('MULTIPLY', sx.outputs[0], .5), .5), cb.inputs[0]); L.new(mth('ADD', mth('MULTIPLY', sx.outputs[2], -.5), .5), cb.inputs[1])
    L.new(mth('MULTIPLY', aos.outputs[0], gloss), cb.inputs[2]); L.new(cb.outputs[0], e2.inputs[0])
    # mode 3: only the painted part
    e3 = nd('ShaderNodeEmission'); e3.inputs[0].default_value = (1, 1, 1, 1) if paint else (0, 0, 0, 1)
    sw = nd('ShaderNodeValue'); sw.outputs[0].default_value = 0; MODE.append(sw)
    o = nd('ShaderNodeOutputMaterial'); prev = bs.outputs[0]
    for i, e in enumerate((e1, e2, e3)):
        mx = nd('ShaderNodeMixShader'); L.new(mth('COMPARE', sw.outputs[0], i + 1, .4), mx.inputs[0]); L.new(prev, mx.inputs[1]); L.new(e.outputs[0], mx.inputs[2]); prev = mx.outputs[0]
    L.new(prev, o.inputs[0])
    if paint: PAINT.append(m)
    _mats[name] = m; return m

def mode(i):
    for n in MODE: n.outputs[0].default_value = i

# ------------------------------------------------------------------ shapes
_seed = [0]
def ob(me, m, at=(0, 0, 0), rt=(0, 0, 0), sc=(1, 1, 1), seed=None, smooth=True, name='o'):
    o = bpy.data.objects.new(name, me); link(o); o.location = at; o.rotation_euler = rt; o.scale = sc if hasattr(sc, '__len__') else (sc,) * 3
    if m is not None and not me.materials: me.materials.append(m)
    _seed[0] += 1; o['seed'] = float((_seed[0] if seed is None else seed) * .618 % 1.0) + .001
    if smooth: me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    if me.get('wn'): md = o.modifiers.new('wn', 'WEIGHTED_NORMAL'); md.keep_sharp = False; md.weight = 90   # (flat faces stay flat beside their bevels)
    return o

def from_bm(bm, name='m'):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); return me

def slab(w, h, d, bev=.02, rough=.0, cuts=0, seed=0, freq=3.0, chip=0.0):
    """A block w x h (d deep, its face at y = -d/2) with rounded, uneven edges."""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts: v.co = (v.co.x * w, v.co.y * d, v.co.z * h)
    if cuts:
        n = max(max(w, h) / cuts, bev * 1.9)     # (a cut inside the bevel would fold it)
        for ax, ln_ in ((0, w), (2, h)):
            k = max(1, int(ln_ / n))
            for i in range(1, k):
                c = [0, 0, 0]; nn = [0, 0, 0]; c[ax] = -ln_ / 2 + ln_ * i / k; nn[ax] = 1
                bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=c, plane_no=nn)
    ed = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 1.0]
    if bev: bmesh.ops.bevel(bm, geom=ed, offset=bev, segments=3, affect='EDGES', profile=.6)
    if rough:
        P = np.array([v.co[:] for v in bm.verts], np.float32) + V(seed * 3.1, seed * 1.7, seed * 5.3)
        D = np.stack([fbm(P, freq, 11 * i + seed % 7, 3) - .5 for i in range(3)], -1) * rough * 2
        if chip:
            c = np.clip((fbm(P, freq * 1.8, 40, 2) - .62) / .2, 0, 1)
        for i, v in enumerate(bm.verts):
            v.co.x += D[i, 0]; v.co.y += D[i, 1]; v.co.z += D[i, 2]
            if chip and (abs(v.co.x) > w / 2 - bev * 3 or abs(v.co.z) > h / 2 - bev * 3): v.co.y += c[i] * chip; v.co.x *= 1 - c[i] * chip / w; v.co.z *= 1 - c[i] * chip / h
    me = from_bm(bm); me['wn'] = 1; return me

def rod(r, L, seg=20, ax='z', r2=None, bev=0.0, rough=0.0, cuts=0, seed=0):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=L)
    if cuts:
        for i in range(1, cuts): bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, -L / 2 + L * i / cuts), plane_no=(0, 0, 1))
    if bev:
        ed = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 1.0]; bmesh.ops.bevel(bm, geom=ed, offset=bev, segments=3, affect='EDGES', profile=.6)
    if rough:
        P = np.array([v.co[:] for v in bm.verts], np.float32) + V(seed, seed * 2, seed * 3)
        D = np.stack([fbm(P, 4.0, 11 * i, 3) - .5 for i in range(3)], -1) * rough * 2
        for i, v in enumerate(bm.verts): v.co.x += D[i, 0]; v.co.y += D[i, 1]
    if ax == 'x': bmesh.ops.rotate(bm, verts=bm.verts[:], cent=(0, 0, 0), matrix=__import__('mathutils').Matrix.Rotation(PI / 2, 3, 'Y'))
    if ax == 'y': bmesh.ops.rotate(bm, verts=bm.verts[:], cent=(0, 0, 0), matrix=__import__('mathutils').Matrix.Rotation(PI / 2, 3, 'X'))
    return from_bm(bm)

def ball(r=1.0, seg=24, sx=1, sy=1, sz=1):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=r)
    for v in bm.verts: v.co = (v.co.x * sx, v.co.y * sy, v.co.z * sz)
    return from_bm(bm)

def tube(pts, r, res=6, taper=None, cyc=False):
    """A bent rod through pts."""
    cu = bpy.data.curves.new('t', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = r; cu.bevel_resolution = res; cu.use_fill_caps = True
    sp = cu.splines.new('POLY'); sp.points.add(len(pts) - 1); sp.use_cyclic_u = cyc
    for i, p in enumerate(pts):
        sp.points[i].co = (*p, 1); sp.points[i].radius = 1 if taper is None else taper(i / max(1, len(pts) - 1))
    o = bpy.data.objects.new('t', cu); link(o); dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); bpy.data.objects.remove(o); return me

def ring(R, r, n=64, sx=1.0, sz=1.0, res=6):
    return tube([(R * sx * math.cos(a), 0, R * sz * math.sin(a)) for a in np.arange(n) * 2 * PI / n], r, res, cyc=True)

def lathe(prof, seg=64, ax='y'):
    """prof: (radius, height) pairs, turned round an axis (y: facing the camera; z: standing up)."""
    bm = bmesh.new(); rows = []
    for r, h in prof:
        row = []
        for i in range(seg):
            a = 2 * PI * i / seg
            c = (r * math.cos(a), h, r * math.sin(a)) if ax == 'y' else (r * math.cos(a), r * math.sin(a), h)
            row.append(bm.verts.new(c))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for i in range(seg): bm.faces.new((a[i], a[(i + 1) % seg], b[(i + 1) % seg], b[i]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return from_bm(bm)

def flat(pts, d, bev=.0, seg=2):
    """An outline in x, z with thickness d (front at y = -d/2)."""
    bm = bmesh.new(); vs = [bm.verts.new((x, -d / 2, z)) for x, z in pts]; f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f]); 
    for v in r['geom']:
        if isinstance(v, bmesh.types.BMVert): v.co.y += d
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    if bev: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > .8], offset=bev, segments=seg, affect='EDGES', profile=.5)
    return from_bm(bm)

def sdf(f, lo, hi, h, name='s'):
    v, t = K.mesh(f, lo, hi, h); me = bpy.data.meshes.new(name); me.from_pydata(v.tolist(), [], t.tolist()); me.update(); return me

# --- bones
def mir(q): q = q.copy(); q[..., 0] = np.abs(q[..., 0]); return q
def skull_d(q, jaw=True):
    """A stylised human skull about 1 across, looking along -y, its middle at the brow."""
    m = mir(q)
    d = ell(q, (0, .10, .14), (.47, .56, .46))                                   # the dome
    d = U(d, ell(m, (.17, -.30, .03), (.20, .16, .10)), .10)                      # brow
    d = U(d, ell(m, (.27, -.27, -.20), (.12, .15, .085)), .09)                    # cheekbones
    d = U(d, cap(m, (.33, -.14, -.19), (.42, .16, -.10), .045, .04), .05)         # the arch back to the ear
    d = U(d, box(q, (0, -.27, -.30), (.17, .17, .13), .07), .10)                  # upper jaw
    d = S(d, ell(m, (.185, -.42, -.035), (.125, .40, .115), rot(0, -.25, 0)), .03)  # eyes
    n = np.maximum(np.abs(q[..., 0]) * .85 + (q[..., 2] + .10) * .45, -(q[..., 2] + .245)) - .012
    d = S(d, np.maximum(n, np.abs(q[..., 1] + .40) - .24), .02)                    # nose
    d = S(d, ell(m, (.52, .02, .06), (.10, .24, .20)), .10)                       # temples pinched in
    d = S(d, ell(m, (.30, -.30, -.36), (.09, .20, .10)), .05)                     # hollow under the cheeks
    tx = np.abs(np.mod(q[..., 0] + .0325, .065) - .0325) - .0
    teeth = box(q, (0, -.33, -.445), (.155, .10, .055), .03) + sm(.012, .0, tx) * .02
    d = U(d, teeth, .015)
    if jaw:
        jb = U(box(q, (0, -.29, -.60), (.135, .11, .065), .05), cap(m, (.12, -.26, -.60), (.30, -.02, -.44), .055, .05), .06)
        jb = U(jb, cap(m, (.30, -.02, -.44), (.33, .05, -.24), .05, .04), .05)
        jt = box(q, (0, -.33, -.515), (.135, .085, .035), .025) + sm(.012, .0, tx) * .02
        d = U(d, U(jb, jt, .02), .0)
    w = fbm(q, 5.0, 3, 3) - .5
    return (d + w * .022) * .8
def femur_d(q, L=1.0, r=.085):
    """A long bone along x, L from knob to knob."""
    x = q[..., 0]; t = np.clip(np.abs(x) / (L * .5), 0, 1)
    rr = r * (.72 + .5 * t ** 3)
    d = np.maximum(np.sqrt(q[..., 1] ** 2 + (q[..., 2] + .02 * np.cos(x / L * PI)) ** 2) - rr, np.abs(x) - L * .5)
    for s in (-1, 1):
        d = U(d, sph(q, (s * L * .5, -.01, r * .75), r * 1.02), .06); d = U(d, sph(q, (s * L * .5, .01, -r * .75), r * .95), .06)
    return (d + (fbm(q, 9.0, 5, 2) - .5) * .012) * .85
_cache = {}
def skull(jaw=True, h=.014):
    k = ('sk', jaw, h)
    if k not in _cache:
        f = lambda p: skull_d(p, jaw)
        v, t = K.mesh(f, (-.62, -.62, -.78), (.62, .80, .70), h); _cache[k] = (v.tolist(), t.tolist())
    me = bpy.data.meshes.new('skull'); me.from_pydata(_cache[k][0], [], _cache[k][1]); me.update(); return me
def femur(L=1.0, r=.085, h=.012):
    k = ('fe', L, r, h)
    if k not in _cache:
        f = lambda p: femur_d(p, L, r)
        v, t = K.mesh(f, (-L * .5 - r * 1.4, -r * 1.6, -r * 2.2), (L * .5 + r * 1.4, r * 1.6, r * 2.2), h); _cache[k] = (v.tolist(), t.tolist())
    me = bpy.data.meshes.new('femur'); me.from_pydata(_cache[k][0], [], _cache[k][1]); me.update(); return me

# ------------------------------------------------------------------ usual surfaces
def BONE(n='bone', **k): return mat(n, **dict(dict(base=hexc('D8C7A0'), dark=hexc('8E7550'), hi=hexc('EFE4C6'), scale=2.6, rough=.62, bump=.22, vary=.10, grime=.85, gloss=.12), **k))
def IRON(n='iron', **k): return mat(n, **dict(dict(base=hexc('4A4A54'), dark=hexc('25232A'), hi=hexc('6B6A74'), scale=5, rough=.46, metal=.85, bump=.35, wear=.8, wearc=hexc('9FA0AC'), gloss=.7, grime=.6), **k))
def RUST(n='rust', **k): return mat(n, **dict(dict(base=hexc('5A4238'), dark=hexc('2A1D1A'), hi=hexc('8A5636'), scale=6, rough=.62, metal=.55, bump=.4, wear=.6, wearc=hexc('A89684'), gloss=.4, grime=.6), **k))
def GOLD(n='gold', **k): return mat(n, **dict(dict(base=hexc('D9A441'), dark=hexc('7A4E17'), hi=hexc('F7D98A'), scale=4, rough=.34, metal=.95, bump=.18, wear=.5, wearc=hexc('FFEDB0'), gloss=.9, grime=.7), **k))
def BRASS(n='brass', **k): return mat(n, **dict(dict(base=hexc('A87B38'), dark=hexc('4B3116'), hi=hexc('D9B061'), scale=5, rough=.42, metal=.9, bump=.25, wear=.7, wearc=hexc('F0CF86'), gloss=.7, grime=.75), **k))
def WOOD(n='wood', ax=2, **k):
    st = [1, 1, 1]; st[ax] = .09
    return mat(n, **dict(dict(base=hexc('7A5030'), dark=hexc('3A2214'), hi=hexc('9A6B40'), scale=7, stretch=tuple(st), rough=.72, bump=.5, wear=.35, wearc=hexc('B58A58'), vary=.22, grime=.7, gloss=.08, rings=1.6, ringax=(ax + 1) % 3 if ax != 2 else 0), **k))
def STONE(n='stone', **k): return mat(n, **dict(dict(base=hexc('8B8690'), dark=hexc('55505C'), hi=hexc('A9A4AC'), scale=2.4, rough=.88, bump=.6, vary=.14, wear=.35, wearc=hexc('BDB8C0'), grime=.6, gloss=.04), **k))
def CLOTH(n='cloth', **k): return mat(n, **dict(dict(base=hexc('7E1F26'), dark=hexc('3C0D14'), hi=hexc('9A3036'), scale=3, rough=.9, bump=.12, vary=.05, grime=.5, sheen=.5), **k))
def PAPER(n='paper', **k): return mat(n, **dict(dict(base=hexc('CDB384'), dark=hexc('8E6F42'), hi=hexc('E2CFA4'), scale=2.2, rough=.9, bump=.12, vary=.08, grime=.4), **k))
def WAX(n='wax', **k): return mat(n, **dict(dict(base=hexc('E3D2AC'), dark=hexc('B39A6C'), hi=hexc('F6EBCF'), scale=3, rough=.42, bump=.08, grime=.3, vary=.04), **k))

# ------------------------------------------------------------------ pictures
def cam(cx, cz, w, h, px):
    sc = bpy.context.scene; c = bpy.data.cameras.new('c'); o = bpy.data.objects.new('c', c); link(o); o.location = (cx, -20, cz); o.rotation_euler = (PI / 2, 0, 0)
    c.type = 'ORTHO'; c.ortho_scale = max(w, h); c.clip_end = 60; sc.camera = o
    k = px / max(w, h); sc.render.resolution_x = round(w * k); sc.render.resolution_y = round(h * k); sc.render.resolution_percentage = 100; return o

def shot(path, samples, view='Standard', alpha=False, den=True):
    sc = bpy.context.scene; sc.cycles.samples = samples; sc.cycles.use_denoising = den; sc.cycles.use_adaptive_sampling = True; sc.cycles.adaptive_threshold = .02
    sc.view_settings.view_transform = view; sc.view_settings.look = 'None'; sc.render.film_transparent = alpha
    sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA' if alpha else 'RGB'; sc.render.filepath = path
    sc.cycles.max_bounces = 4; sc.cycles.diffuse_bounces = 2; sc.cycles.glossy_bounces = 2
    if view == 'Raw': sc.cycles.pixel_filter_type = 'BOX' if False else 'BLACKMAN_HARRIS'
    t = time.time(); bpy.ops.render.render(write_still=True); print('SHOT', os.path.basename(path), f'{time.time() - t:.0f}s', flush=True)

def around(T, Tz=None):
    """Repeats what reaches over the edges of the T x Tz tile on its far side, so it repeats without a seam."""
    Tz = Tz or T; dg = bpy.context.evaluated_depsgraph_get(); dg.update()
    for o in [o for o in bpy.data.objects if o.type == 'MESH']:
        m = o.matrix_world; pts = [m @ __import__('mathutils').Vector(c) for c in o.bound_box]; x0 = min(p.x for p in pts); x1 = max(p.x for p in pts); z0 = min(p.z for p in pts); z1 = max(p.z for p in pts)
        for i in (-1, 0, 1):
            for j in (-1, 0, 1):
                if (i or j) and x1 + i * T > -.4 and x0 + i * T < T + .4 and z1 + j * Tz > -.4 and z0 + j * Tz < Tz + .4:
                    c = o.copy(); c['seed'] = o['seed']; link(c); c.location = (o.location.x + i * T, o.location.y, o.location.z + j * Tz)

def tile(name, T, px=1024, back=None, samples=24):
    """Pictures of the wall from (0,0) to (T,T)."""
    b = back or mat('back', hexc('15110F'), hexc('0A0808'), hexc('1C1815'), scale=2, bump=.3)
    ob(slab(T * 3, T * 3, .1, 0), b, (T / 2, .6, T / 2), seed=1)
    around(T); cam(T / 2, T / 2, T, T, px)
    mode(1); shot(f'{OUT}/{name}_c.png', samples); mode(2); shot(f'{OUT}/{name}_n.png', 12, 'Raw', den=False)
    c = Image.open(f'{OUT}/{name}_c.png').convert('RGB'); n = Image.open(f'{OUT}/{name}_n.png').convert('RGB')
    c.save(f'{OUT}/{name}_c.webp', quality=88, method=4); n.save(f'{OUT}/{name}_n.webp', quality=92, method=4)
    print('TILE', name, os.path.getsize(f'{OUT}/{name}_c.webp') // 1024, os.path.getsize(f'{OUT}/{name}_n.webp') // 1024, 'KB', flush=True)

def lights(key=(1, .86, .66), ke=5.0, fill=(.45, .42, .75), fe=.35, rim=(.55, .5, 1.0), re=2.0, warm=0.0, kd=(-.35, -1.0, .95)):
    """The menus' own light: from above and in front, cool shade, a rim from behind."""
    sc = bpy.context.scene; bg = sc.world.node_tree.nodes.get('Background') or sc.world.node_tree.nodes.new('ShaderNodeBackground')
    o = sc.world.node_tree.nodes.get('World Output') or sc.world.node_tree.nodes.new('ShaderNodeOutputWorld'); sc.world.node_tree.links.new(bg.outputs[0], o.inputs[0])
    bg.inputs[0].default_value = (*fill, 1); bg.inputs[1].default_value = fe
    def sun(d, c, e, ang):
        l = bpy.data.lights.new('l', 'SUN'); l.color = c; l.energy = e; l.angle = ang; q = bpy.data.objects.new('l', l); link(q)
        q.rotation_euler = __import__('mathutils').Vector(d).to_track_quat('Z', 'Y').to_euler(); return q
    sun(kd, key, ke, .25); sun((.8, -.25, .5), rim, re, .3); sun((-.9, .15, .2), key, re * .6, .3)

def prop(name, cx, cz, w, h, px, samples=48, paint=False, q=90, view='AgX'):
    cam(cx, cz, w, h, px); mode(0); shot(f'{OUT}/{name}.png', samples, 'Standard', True)
    im = Image.open(f'{OUT}/{name}.png'); im.save(f'{OUT}/{name}.webp', quality=q, method=4, exact=False)
    if paint:
        mode(3); shot(f'{OUT}/{name}_m.png', 8, 'Raw', True, den=False); m = np.asarray(Image.open(f'{OUT}/{name}_m.png').convert('RGBA')).astype(np.float32) / 255
        a = np.asarray(im).astype(np.float32) / 255; g = a[..., :3] @ np.array([.3, .59, .11]); mk = m[..., 0] * m[..., 3]
        out = np.stack([g, g, g, mk], -1); Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8), 'RGBA').save(f'{OUT}/{name}_paint.webp', quality=q, method=4)
    print('PROP', name, im.size, os.path.getsize(f'{OUT}/{name}.webp') // 1024, 'KB', flush=True)

def show(name, cz, s, tilt=.30, px=448, yaw=0.0, samples=48):
    """Looked at from a little above; the picture is cut square round the thing."""
    c = cam(0, cz, s, s, px); d = 18; c.location = (d * math.sin(yaw) * math.cos(tilt), -d * math.cos(yaw) * math.cos(tilt), cz + d * math.sin(tilt)); c.rotation_euler = (PI / 2 - tilt, 0, yaw); mode(0); shot(f'{OUT}/{name}.png', samples, 'Standard', True)
    im = Image.open(f'{OUT}/{name}.png'); b = im.getbbox(); w, h = b[2] - b[0], b[3] - b[1]; k = int(max(w, h) * 1.04); o = Image.new('RGBA', (k, k)); o.paste(im.crop(b), ((k - w) // 2, (k - h) // 2)); o = o.resize((320, 320), Image.LANCZOS); o.save(f'{OUT}/{name}.webp', quality=90, method=4); print('PRIZE', name, b, os.path.getsize(f'{OUT}/{name}.webp') // 1024, 'KB', flush=True)
