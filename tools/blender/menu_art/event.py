"""The events' own things: what you gather in each (a cluster of moon crystal, a snowflake of
ice; Lantern Night's paper lantern is in props.py) and the points of the Hunt's crown.
python event.py NAME...   (see mkit.py)"""
from mkit import *

LOOK = {   # the glassy colours: body, hollows, light, the glow inside
    'blood': ('D0102C', '4A0412', 'FF8A80', 'FF2A30'),
    'frost': ('7CC4F4', '2468B4', 'F2FCFF', '5CC0FF'),
    'lamp': ('F2A41E', '8E4208', 'FFEFB0', 'FF9020'),
}

def GLASS(kind, n=None, glow=.9):
    """Ice: hard bright faces, lit from inside where you look straight into it."""
    b, d, h, g = LOOK[kind]; m = mat(n or 'gl_' + kind, hexc(b), hexc(d), hexc(h), scale=3.2, rough=.12, bump=.05, vary=.03, coat=1, wear=.7, wearc=hexc(h), grime=.3); nt = m.node_tree; N = nt.nodes; L = nt.links
    lw = N.new('ShaderNodeLayerWeight'); lw.inputs[0].default_value = .45; r = N.new('ShaderNodeValToRGB'); e = r.color_ramp.elements
    e[0].position = .05; e[0].color = hexc(g); e[1].position = .62; e[1].color = (0, 0, 0, 1); L.new(lw.outputs[1], r.inputs[0])
    p = next(x for x in N if x.type == 'BSDF_PRINCIPLED'); L.new(r.outputs[0], p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value = glow; return m

def CUT(kind):
    """Cut crystal: deep colour, each face its own shade, lighter towards the point, bright along the edges."""
    b, d, h, g = LOOK[kind]; m = mat('cut_' + kind, hexc(d), hexc(d), hexc(d), scale=1.0, rough=.14, bump=.0, vary=0, coat=.35, wear=1.0, wearc=hexc(h), grime=.2); nt = m.node_tree; N = nt.nodes; L = nt.links
    p = next(x for x in N if x.type == 'BSDF_PRINCIPLED'); ge = N.new('ShaderNodeNewGeometry'); sx = N.new('ShaderNodeSeparateXYZ'); L.new(ge.outputs['True Normal'], sx.inputs[0]); tc = N.new('ShaderNodeTexCoord'); sz = N.new('ShaderNodeSeparateXYZ'); L.new(tc.outputs['Generated'], sz.inputs[0])
    def mth(op, x, y):
        n = N.new('ShaderNodeMath'); n.operation = op
        for i, v in enumerate((x, y)):
            if isinstance(v, bpy.types.NodeSocket): L.new(v, n.inputs[i])
            else: n.inputs[i].default_value = v
        return n.outputs[0]
    face = mth('FRACT', mth('ADD', mth('MULTIPLY', sx.outputs[0], 1.37), mth('MULTIPLY', sx.outputs[2], 2.11)), 0.0); v = mth('ADD', mth('MULTIPLY', face, .42), mth('MULTIPLY', mth('POWER', sz.outputs[2], 1.6), .58))
    nz = N.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = 2.2; nz.inputs['Detail'].default_value = 2; st = N.new('ShaderNodeVectorMath'); st.operation = 'MULTIPLY'; st.inputs[1].default_value = (3, 3, .7); L.new(tc.outputs['Object'], st.inputs[0]); L.new(st.outputs[0], nz.inputs['Vector'])
    r = N.new('ShaderNodeValToRGB'); e = r.color_ramp.elements; e[0].position = .12; e[0].color = tuple(x * .35 for x in hexc(d)[:3]) + (1,); e[1].position = .98; e[1].color = hexc(h); k = e.new(.55); k.color = hexc(b); L.new(mth('ADD', v, mth('MULTIPLY', mth('SUBTRACT', nz.outputs[0], .5), .5)), r.inputs[0])
    L.new(r.outputs[0], p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value = 1.05; return m

def crystal(R, H, foot, seed, sides=6, lean=.0):
    """A six-sided crystal, `H` tall from its foot: uneven faces, a point off its middle."""
    r = random.Random(seed); bm = bmesh.new(); a0 = r.uniform(0, 1); rad = [R * r.uniform(.78, 1.12) for _ in range(sides)]; rows = []
    for z, k in ((0, foot), (H * .16, 1.0), (H * .60, .92)):
        rows.append([bm.verts.new((q * k * math.cos(a0 + 2 * PI * i / sides), q * k * math.sin(a0 + 2 * PI * i / sides), z + (r.uniform(-.09, .09) * H if z > H * .5 else 0))) for i, q in enumerate(rad)])
    t = bm.verts.new((R * r.uniform(-.25, .25), R * r.uniform(-.25, .25), H)); b = bm.verts.new((0, 0, -H * .10 * (foot > 0)))
    for u, v in zip(rows, rows[1:]):
        for i in range(sides): bm.faces.new((u[i], u[(i + 1) % sides], v[(i + 1) % sides], v[i]))
    for i in range(sides): bm.faces.new((rows[-1][i], rows[-1][(i + 1) % sides], t)); bm.faces.new((b, rows[0][(i + 1) % sides], rows[0][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bmesh.ops.bevel(bm, geom=bm.edges[:], offset=R * .07, segments=2, affect='EDGES', profile=.5); me = from_bm(bm); me['wn'] = 1; return me

def lit(): lights(key=(1, .93, .86), ke=4.6, fill=(.55, .50, .80), fe=.55, rim=(.85, .80, 1.0), re=3.4, kd=(-.5, -.9, .9))

def dim(): lights(key=(1, .92, .84), ke=2.4, fill=(.40, .34, .62), fe=.16, rim=(.95, .85, 1.0), re=2.6, kd=(-.5, -.9, .9))

def shard():
    dim(); g = CUT('blood')
    for i, (x, y, R, H, a, b) in enumerate(((0, 0, .24, 1.55, .04, .0), (.17, .10, .17, 1.10, .42, .0), (-.17, .06, .16, .98, -.46, .0), (.06, -.20, .13, .66, .20, .42), (-.10, -.18, .10, .52, -.30, .40))): ob(crystal(R, H, .72, 3 + i), g, (x, y, 0), (b, a, .5 * i))
    show('shard', .66, 2.0, .10, yaw=.2, px=512)

def point(kind='blood'):
    """One point of the crown round the Hunt's moon, standing up."""
    dim(); ob(crystal(.20, 1.5, .5, {'blood': 4, 'frost': 9, 'lamp': 6}[kind]), CUT(kind), (0, 0, 0)); show('point_' + kind, .7, 1.8, .0, px=448)

def flake():
    lit(); g = GLASS('frost', 'ice', .55)
    def f(p):
        x, z = p[..., 0], p[..., 2]; r = np.sqrt(x * x + z * z); a = np.arctan2(x, z); s = PI / 3; a = np.abs((a + s / 2) % s - s / 2); u = r * np.sin(a); v = r * np.cos(a)      # folded: one half arm
        arm = np.maximum(u - .052 * (1.15 - v * .35), v - 1.0 + u * .9)                                                                                                      # the arm, pointed
        for h, l, w in ((.38, .30, .046), (.62, .24, .040), (.80, .13, .032)):                                                                                               # its branches, 60 degrees out
            c, sn = math.cos(PI / 3), math.sin(PI / 3); q = (v - h) * c + u * sn; t = np.abs(-(v - h) * sn + u * c); arm = np.minimum(arm, np.maximum(np.maximum(t - w, q - l + t * .9), -q - .02))
        hx = r * np.cos(np.abs((np.arctan2(x, z) + s) % s - s / 2)) - .235; d2 = np.minimum(arm, hx); hole = np.abs(hx + .085) - .012; d2 = np.maximum(d2, np.where(hx < -.03, -hole, -1.0))
        return np.maximum(d2, np.abs(p[..., 1]) - np.clip(-d2 * 1.15, 0, .075) - .006) * .6
    me = sdf(f, (-1.05, -.12, -1.05), (1.05, .12, 1.05), .0095); ob(me, g, (0, 0, 0), smooth=False); show('flake', 0, 2.2, .16, yaw=-.2, px=512)

def globe():
    """The Snow Globe: a pine in deep snow under glass, on a turned gold foot."""
    dim(); g = GOLD(base=hexc('E0A83C'), metal=.75, rough=.3, grime=.4); wh = mat('snow', hexc('E4EEFA'), hexc('9FB8DC'), hexc('FFFFFF'), scale=4, rough=.8, bump=.2, vary=.02); R = random.Random(2)
    ob(lathe([(0, -.02), (.66, -.02), (.70, .04), (.66, .12), (.54, .17), (.50, .24), (.56, .30), (.58, .36), (.50, .40), (0, .40)], 72, 'z'), g); [ob(ball(.045, 14), g, (.60 * math.cos(a), .60 * math.sin(a), .20)) for a in np.arange(18) * 2 * PI / 18]
    ob(ball(.66, 48, 1, 1, .42), wh, (0, 0, .46)); pine = mat('pine', hexc('1F6B44'), hexc('0C3222'), hexc('3FA36C'), scale=9, rough=.7, bump=.5)
    for k in range(4):
        z = .62 + k * .19; r = .34 - k * .072; n = 13; me = lathe([(0, .30), (r * .45, .14), (r, .0), (r * .55, -.02), (0, .02)], n * 4, 'z')
        for v in me.vertices: a = math.atan2(v.co.y, v.co.x); q = math.hypot(v.co.x, v.co.y) / r; v.co.x *= 1 + .16 * q * math.sin(a * n + k); v.co.y *= 1 + .16 * q * math.sin(a * n + k); v.co.z -= .05 * q * q
        ob(me, pine, (0, 0, z)); ob(lathe([(0, .312), (r * .40, .165), (r * .62, .085), (r * .30, .12), (0, .14)], 26, 'z'), wh, (0, 0, z))
    ob(rod(.05, .2, 12), WOOD('tr', 2), (0, 0, .58))
    for i in range(46):
        a, b, r = R.uniform(0, 6.28), R.uniform(-.5, 1.4), .72 * R.random() ** .4; ob(ball(R.uniform(.012, .024), 10), wh, (r * math.cos(a) * math.cos(b), r * math.sin(a) * math.cos(b), 1.05 + r * math.sin(b) * .9))
    gl = bpy.data.materials.new('dome'); gl.use_nodes = True; nt = gl.node_tree; N = nt.nodes; L = nt.links; N.clear(); o = N.new('ShaderNodeOutputMaterial'); mx = N.new('ShaderNodeMixShader'); tr = N.new('ShaderNodeBsdfTransparent'); em = N.new('ShaderNodeEmission'); fr = N.new('ShaderNodeLayerWeight'); fr.inputs[0].default_value = .30
    em.inputs[0].default_value = hexc('A8D4FF'); mr = N.new('ShaderNodeMapRange'); mr.inputs[3].default_value = .06; mr.inputs[4].default_value = .80; L.new(fr.outputs[1], mr.inputs[0]); L.new(mr.outputs[0], mx.inputs[0]); L.new(tr.outputs[0], mx.inputs[1]); L.new(em.outputs[0], mx.inputs[2]); L.new(mx.outputs[0], o.inputs[0])
    hl = bpy.data.materials.new('hl'); hl.use_nodes = True; hl.node_tree.nodes['Principled BSDF'].inputs['Emission Color'].default_value = (1, 1, 1, 1); hl.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = 1      # the window's gleam on the glass
    ob(tube([(-.80 * math.cos(q) * .80, -.80 * .52, 1.06 + .80 * math.sin(q) * .80) for q in np.linspace(.35, 1.15, 14)], .028, 5, lambda k: .25 + .75 * math.sin(PI * k)), hl)
    me = ball(.80, 64); me.materials.append(gl); ob(me, None, (0, 0, 1.06)); show('globe', .9, 2.3, .10, px=512)

def disc():
    """The Jade Dragon's glow: a ring of carved jade, a gold sun in its middle."""
    dim(); j = mat('jade', hexc('2FB884'), hexc('0C5A42'), hexc('A8F2CC'), scale=2.6, rough=.16, bump=.06, vary=.0, coat=.6, wear=.9, wearc=hexc('C8FFE4'), grime=.6, glow=hexc('1FA070'), glowe=.35); g = GOLD(base=hexc('F0B43C'), metal=.7, rough=.28, grime=.4)
    def f(p):
        x, z = p[..., 0], p[..., 2]; r = np.sqrt(x * x + z * z); a = np.arctan2(x, z); d = np.sqrt(np.maximum(np.abs(r - .72) - .20, 0) ** 2 + np.maximum(np.abs(p[..., 1]) - .035, 0) ** 2) - .05
        wv = np.sin(a * 9 + 6.0 * (r - .72) / .2) * sm(.20, .10, np.abs(r - .72)); return (d + sm(.35, .8, wv) * .030) * .7         # a running wave cut round it
    ob(sdf(f, (-1.0, -.14, -1.0), (1.0, .14, 1.0), .0115), j)
    for R_ in (.985, .47): ob(ring(R_, .034, 96), g, (0, 0, 0))
    ob(lathe([(0, -.13), (.16, -.12), (.26, -.06), (.28, 0), (0, .04)], 48, 'y'), g)
    for k in range(12): a = k * PI / 6; ob(crystal(.055, .20 if k % 2 else .27, .5, k, 4), g, (.26 * math.sin(a), -.02, .26 * math.cos(a)), (0, a, 0))
    show('disc_jade', 0, 2.3, .14, yaw=-.16, px=512)

if __name__ == '__main__':
    for n in sys.argv[1:]:
        clear(); a = n.split(':'); globals()[a[0]](*a[1:])
