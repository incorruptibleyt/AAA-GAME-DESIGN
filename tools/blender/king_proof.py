"""Crypt King head + shoulders: 'now' (the game's code primitives) vs 'proof' (modelled parts).
usage: python king.py now|proof out.png [cam]"""
import bpy, bmesh, math, sys
from mathutils import Vector, Matrix, Euler

MODE = sys.argv[1]
OUT = sys.argv[2]
CAM = sys.argv[3] if len(sys.argv) > 3 else "front"
SMOOTHBODY = "smooth" in sys.argv
NOBEARD = "beard" not in sys.argv   # (Jesse Dec 1: the bone beard read as teeth; removed)
KK = "/home/user/AAA-GAME-DESIGN/art/kaykit/characters/Skeleton_Warrior.glb"

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=KK)
for o in list(bpy.data.objects):
    if o.name in ("Icosphere", "Skeleton_Warrior_Helmet", "Skeleton_Warrior_Eyes"):
        bpy.data.objects.remove(o)
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
pb = arm.pose.bones
# the King's build (skeleton_king.gd look.shape)
pb["chest"].scale = (1.35, 1.1, 1.2)
pb["head"].scale = (0.9, 0.9, 0.9)
for s in ("upperarm.l", "upperarm.r"):
    pb[s].scale = (1.25, 1.25, 1.25)
# arms down a little (seated, like the intro film), not the T-pose
pb["upperarm.l"].rotation_mode = 'XYZ'; pb["upperarm.r"].rotation_mode = 'XYZ'
pb["upperarm.l"].rotation_euler = (-1.1, 0, 0)
pb["upperarm.r"].rotation_euler = (-1.1, 0, 0)
bpy.context.view_layer.update()


EXPORT = MODE == "export"


def bone_m(name):
    if EXPORT:
        return Matrix.Identity(4)   # export: parts are written in the bone's own frame (the game's BoneAttachment3D)
    return arm.matrix_world @ pb[name].matrix


def place(obj, bone, pos=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    """pos/rot/scale in the bone's frame, written like the game's Godot code (x, y up, z front)."""
    loc = Matrix.Translation(Vector(pos)) @ Euler(rot, 'XYZ').to_matrix().to_4x4() @ Matrix.Diagonal((*scale, 1))
    obj.matrix_world = bone_m(bone) @ loc
    obj["bone"] = bone
    return obj


def link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def smooth(obj, subdiv=0, bevel=0.0, seg=3, autosmooth=True):
    if bevel > 0:
        m = obj.modifiers.new("bev", 'BEVEL'); m.width = bevel; m.segments = seg; m.limit_method = 'ANGLE'
    if subdiv:
        m = obj.modifiers.new("sub", 'SUBSURF'); m.levels = subdiv; m.render_levels = subdiv
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


# ---------------------------------------------------------------- materials
def mat(name, color, rough=0.8, metal=0.0, emit=0.0, emit_col=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m["flat"] = list(color); m["rough"] = rough; m["metal"] = metal; m["emit"] = emit
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit > 0:
        b.inputs["Emission Color"].default_value = (*(emit_col or color), 1)
        b.inputs["Emission Strength"].default_value = emit
    return m


def srgb(c):
    return tuple(((v + 0.055) / 1.055) ** 2.4 if v > 0.04045 else v / 12.92 for v in c)


def gradient_mat(name, low, high, rough, metal, zmin, zmax, edge=None):
    """A painted-look material: dark at the bottom of the part, light at the top, plus
    a bright edge wear term from the geometry (pointiness), the way hand-painted game art is."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m["grad"] = [*srgb(low), *srgb(high), zmin, zmax]; m["edge"] = list(srgb(edge)) if edge else []
    m["rough"] = rough; m["metal"] = metal
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = zmin
    mr.inputs["From Max"].default_value = zmax
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*srgb(low), 1)
    ramp.color_ramp.elements[1].color = (*srgb(high), 1)
    nt.links.new(tc.outputs["Object"], sep.inputs[0])
    nt.links.new(sep.outputs["Y"], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], ramp.inputs["Fac"])
    col = ramp.outputs["Color"]
    if edge:
        geo = nt.nodes.new("ShaderNodeNewGeometry")
        er = nt.nodes.new("ShaderNodeMapRange")
        er.inputs["From Min"].default_value = 0.52
        er.inputs["From Max"].default_value = 0.6
        mix = nt.nodes.new("ShaderNodeMix"); mix.data_type = 'RGBA'
        mix.inputs["B"].default_value = (*srgb(edge), 1)
        nt.links.new(geo.outputs["Pointiness"], er.inputs["Value"])
        nt.links.new(er.outputs["Result"], mix.inputs["Factor"])
        nt.links.new(col, mix.inputs["A"])
        col = mix.outputs["Result"]
    nt.links.new(col, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m


# ---------------------------------------------------------------- primitives
def prim(kind, mat_, bone, pos, size, rot=(0, 0, 0), seg=16):
    if kind == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=8, radius=size)
    elif kind == "box":
        bpy.ops.mesh.primitive_cube_add(size=1)
        bpy.context.object.scale = size
        bpy.ops.object.transform_apply(scale=True)
    elif kind == "cone":   # size = (radius, height, top)
        r, h, t = size
        bpy.ops.mesh.primitive_cone_add(vertices=seg, radius1=r, radius2=t, depth=h)
        bpy.ops.transform.translate(value=(0, 0, h / 2))
        bpy.ops.object.transform_apply(location=True)
    elif kind == "cyl":
        r, h = size
        bpy.ops.mesh.primitive_cylinder_add(vertices=seg, radius=r, depth=h)
        bpy.ops.transform.translate(value=(0, 0, h / 2))
        bpy.ops.object.transform_apply(location=True)
    o = bpy.context.object
    # Blender primitives are Z-up; the game's are Y-up: turn them into the bone frame (Y along bone)
    o.data.transform(Matrix.Rotation(-math.pi / 2, 4, 'X'))
    o.data.materials.append(mat_)
    place(o, bone, pos, rot)
    return o


def build_now():
    """The parts as the game builds them today (character_visual._boss_crown, boss_bodies._king,
    _king_face), with the game's materials (U.mat: colour, roughness, glow)."""
    gold = mat("gold", srgb((1.0, 0.76, 0.22)), 0.25, 0, 0.5)
    gold2 = mat("gold2", srgb((1.0, 0.76, 0.25)), 0.25, 0, 0.2)
    velvet = mat("velvet", srgb((0.45, 0.04, 0.06)), 0.9)
    vel = mat("vel", srgb((0.62, 0.06, 0.1)), 0.8)
    veld = mat("veld", srgb((0.38, 0.03, 0.07)), 0.85)
    red = mat("red", srgb((1.0, 0.1, 0.12)), 0.2, 0, 0.6)
    blue = mat("blue", srgb((0.25, 0.7, 1.0)), 0.2, 0, 0.6)
    ruby = mat("ruby", srgb((1.0, 0.12, 0.15)), 0.2, 0, 0.7)
    ermine = mat("ermine", srgb((0.96, 0.95, 0.92)), 0.9)
    bone = mat("bone", srgb((0.92, 0.88, 0.78)), 0.8)
    sock = mat("sock", srgb((0.05, 0.02, 0.03)), 0.6)
    eye = mat("eye", (0, 0, 0), 1, 0, 6, srgb((1.0, 0.25, 0.15)))
    s, y, tk = 0.85, 0.92, 1.6
    o = prim("sphere", velvet, "head", (0, y + s * 0.12, 0), s * 0.42); o.scale = (1, 0.55, 1)
    prim("cone", gold, "head", (0, y, 0), (s * 0.5, s * 0.26, s * 0.56))
    for i in range(5):
        a = i / 5 * math.tau + math.pi * 0.5
        at = Vector((math.cos(a) * s * 0.47, y + s * 0.2, math.sin(a) * s * 0.47))
        tall = (0.62 if i == 0 else 0.46) * tk
        prim("cone", gold, "head", at, (s * 0.15, s * tall, 0), seg=12)
        prim("sphere", gold, "head", at + Vector((0, s * (tall + 0.03), 0)), s * 0.075)
    prim("sphere", red, "head", (0, y + s * 0.13, s * 0.55), s * 0.09)
    for side in (-1, 1):
        prim("sphere", blue, "head", (side * s * 0.44, y + s * 0.13, s * 0.33), s * 0.06)
    # face
    o = prim("box", veld, "head", (0, 0.62, 0.36), (0.78, 0.13, 0.2), (0.25, 0, 0))
    for side in (-1, 1):
        o = prim("sphere", sock, "head", (side * 0.17, 0.5, 0.38), 0.12); o.scale = (1.2, 0.85, 0.5)
        o = prim("sphere", eye, "head", (side * 0.17, 0.5, 0.43), 0.07); o.scale = (1.2, 0.8, 0.5)
        prim("box", gold2, "head", (side * 0.42, 0.34, 0.2), (0.1, 0.36, 0.3), (0.2, 0, side * 0.15))
    for k in range(5):
        x = (k - 2) * 0.11
        bl = 0.42 - 0.08 * abs(k - 2)
        prim("cone", bone, "head", (x, 0.16 - bl, 0.36), (0.06, bl, 0), (math.pi - 0.45, 0, x * 0.8), seg=12)
    # pauldrons, collar
    for side in (-1, 1):
        o = prim("sphere", gold2, "chest", (side * 0.5, 0.16, 0), 0.25); o.scale = (1.1, 0.85, 1.1)
        o = prim("sphere", veld, "chest", (side * 0.5, 0.1, 0), 0.27); o.scale = (1.1, 0.4, 1.1)
        o = prim("sphere", gold2, "chest", (side * 0.62, 0.02, 0), 0.2); o.scale = (1.0, 0.6, 1.1)
        prim("sphere", ruby, "chest", (side * 0.52, 0.34, 0.05), 0.075)
        o = prim("sphere", ermine, "chest", (side * 0.47, 0.24, -0.04), 0.27); o.scale = (1.05, 0.25, 1.05)
    o = prim("cyl", ermine, "chest", (0, 0.14, -0.12), (0.44, 0.14)); o.scale = (1, 1, 0.75)
    o = prim("cone", vel, "chest", (0, -0.85, -0.3), (0.78, 1.05, 0.36)); o.scale = (1, 1, 0.16)


# ---------------------------------------------------------------- the proof: modelled parts
def mesh_obj(name, bm, mat_, bone):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    o = link(bpy.data.objects.new(name, me))
    o.data.materials.append(mat_)
    place(o, bone)
    return o


def crown_mesh(s, y, tk):
    """One piece of metal: a flared band whose top edge rises into five leaf-shaped points.
    Built as a lathe ring (outer wall, lip, inner wall) with the top row lifted by a peak curve."""
    bm = bmesh.new()
    N = 160
    peaks = 5

    def top_h(a):
        # each point: a soft fleur shape (wide shoulders, sharp tip), the front one tallest
        best = 0.0
        for i in range(peaks):
            c = i / peaks * math.tau + math.pi * 0.5
            d = math.atan2(math.sin(a - c), math.cos(a - c))
            w = 0.30
            if abs(d) < w:
                t = 1 - abs(d) / w
                tall = (0.62 if i == 0 else 0.46) * tk * s * 0.82
                best = max(best, tall * (t ** 1.15) * (0.7 + 0.3 * t))
            # small scallops between the points
            d2 = math.atan2(math.sin(a - c - math.pi / peaks), math.cos(a - c - math.pi / peaks))
            if abs(d2) < 0.16:
                best = max(best, s * 0.07 * (1 - abs(d2) / 0.16) ** 1.2)
        return best

    r0, r1 = s * 0.5, s * 0.56     # bottom / top radius (the band flares)
    band = s * 0.24
    thick = s * 0.045
    # rows: (radius, height) along the profile, outer wall bottom -> top, then inner wall top -> bottom
    rows = []
    prof_out = [(r0 + thick * 0.3, 0.0), (r0 + thick * 0.55, band * 0.08), (r0 + thick * 0.35, band * 0.16),
                (r0 + (r1 - r0) * 0.5, band * 0.55), (r1, band * 0.86), (r1 + thick * 0.4, band * 0.94), (r1 + thick * 0.2, band)]
    verts_rows = []
    for (r, h) in prof_out + [("top", None)] + [(r1 - thick, band), (r0 - thick, 0.0)]:
        row = []
        for j in range(N):
            a = j / N * math.tau
            if r == "top":
                rr, hh = r1 - thick * 0.15 + (top_h(a) > 0.0) * 0.0, band + top_h(a)
                # the points lean in a touch as they rise
                rr -= top_h(a) * 0.12
            else:
                rr, hh = r, h
                if h == band and r >= r1 - thick:   # rows at the band top also follow the points a little
                    hh = band + top_h(a) * (0.0 if r < r1 else 0.0)
            row.append(bm.verts.new((math.cos(a) * rr, y + hh, math.sin(a) * rr)))
        verts_rows.append(row)
    # inner top row follows the top too
    for j in range(N):
        a = j / N * math.tau
        v = verts_rows[-2][j]
        v.co.y = y + band + top_h(a) * 0.96
        rr = r1 - thick - top_h(a) * 0.12
        v.co.x, v.co.z = math.cos(a) * rr, math.sin(a) * rr
    for k in range(len(verts_rows) - 1):
        A, B = verts_rows[k], verts_rows[k + 1]
        for j in range(N):
            bm.faces.new((A[j], A[(j + 1) % N], B[(j + 1) % N], B[j]))
    A, B = verts_rows[-1], verts_rows[0]
    for j in range(N):
        bm.faces.new((A[j], A[(j + 1) % N], B[(j + 1) % N], B[j]))
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def gem(name, mat_, bone, pos, r, normal, setting):
    """A cut stone in a gold bezel: faceted (not a glossy ball), sitting in the metal."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=r)
    g = bpy.context.object; g.name = name
    g.data.transform(Matrix.Diagonal((1, 1, 0.55, 1)))
    g.data.materials.append(mat_)
    bpy.ops.mesh.primitive_torus_add(major_radius=r * 1.02, minor_radius=r * 0.22, major_segments=32, minor_segments=10)
    t = bpy.context.object
    t.data.materials.append(setting)
    smooth(t)
    n = Vector(normal).normalized()
    q = Vector((0, 0, 1)).rotation_difference(n)
    for o in (g, t):
        o.data.transform(q.to_matrix().to_4x4())
        place(o, bone, pos)
    return g


def build_proof():
    gold = gradient_mat("gold", (0.5, 0.26, 0.05), (1.0, 0.82, 0.4), 0.33, 0.8, 0.72, 1.55, edge=(1.0, 0.96, 0.75))
    gold_s = gradient_mat("gold_s", (0.6, 0.34, 0.07), (1.0, 0.78, 0.34), 0.4, 0.75, -0.25, 0.35, edge=(1.0, 0.95, 0.7))
    velvet = gradient_mat("velvet", (0.14, 0.01, 0.03), (0.5, 0.05, 0.08), 0.75, 0.0, 0.85, 1.3)
    if EXPORT:   # the game's top-down light has no reflections for metal: paint the gold brighter, and the cap (seen from above) red
        gold = gradient_mat("gold", (0.72, 0.42, 0.08), (1.0, 0.9, 0.5), 0.33, 0.8, 0.72, 1.55, edge=(1.0, 0.97, 0.8))
        gold_s = gradient_mat("gold_s", (0.72, 0.42, 0.08), (1.0, 0.88, 0.48), 0.4, 0.75, -0.25, 0.35, edge=(1.0, 0.97, 0.8))
        vel_d = gradient_mat("vel_d", (0.07, 0.015, 0.02), (0.2, 0.035, 0.045), 0.55, 0.0, -0.08, 0.06)   # (no bright edge: from above it read as a gem)
        velvet = gradient_mat("velvet", (0.42, 0.04, 0.08), (0.85, 0.13, 0.17), 0.75, 0.0, -0.25, 0.35)
    vel_d = gradient_mat("vel_d", (0.08, 0.015, 0.02), (0.26, 0.04, 0.05), 0.55, 0.0, -0.08, 0.06, edge=(0.55, 0.22, 0.15))
    ruby = mat("ruby", srgb((0.85, 0.05, 0.1)), 0.05, 0.0)
    ruby.node_tree.nodes["Principled BSDF"].inputs["Transmission Weight"].default_value = 0.6
    ruby.node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = (*srgb((1, 0.1, 0.12)), 1)
    ruby.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.35
    sapph = mat("sapph", srgb((0.1, 0.45, 0.95)), 0.05)
    sapph.node_tree.nodes["Principled BSDF"].inputs["Transmission Weight"].default_value = 0.6
    sapph.node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = (*srgb((0.2, 0.6, 1)), 1)
    sapph.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.3
    bone_m_ = gradient_mat("bone", (0.55, 0.47, 0.36), (0.97, 0.93, 0.83), 0.6, 0.0, -0.35, 0.15)
    sock = mat("sock", srgb((0.03, 0.01, 0.015)), 0.7)
    eye = mat("eye", srgb((1.0, 0.3, 0.05)), 1, 0, 14, srgb((1.0, 0.3, 0.04)))
    ermine = mat("ermine", srgb((0.93, 0.91, 0.86)), 0.95)

    s, y, tk = 0.85, (0.64 if EXPORT else 0.72), 1.45
    # velvet cap with soft folds
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=s * 0.47)
    cap = bpy.context.object
    for v in cap.data.vertices:
        if v.co.z < 0: v.co.z *= 0.3
        a = math.atan2(v.co.y, v.co.x)
        k = 1 + 0.05 * math.sin(a * 10) * max(0.0, v.co.z / (s * 0.47))
        v.co.x *= k; v.co.y *= k
    cap.data.transform(Matrix.Rotation(-math.pi / 2, 4, 'X'))
    cap.data.transform(Matrix.Diagonal((1, 0.95 if EXPORT else 0.62, 1, 1)))
    cap.data.materials.append(velvet); smooth(cap, 1)
    place(cap, "head", (0, y + s * 0.16, 0))
    # the crown: one piece
    c = mesh_obj("crown", crown_mesh(s, y, tk), gold, "head")
    smooth(c, 2)
    # small finials on the real tips (after subdivision pulls them in)
    dg = bpy.context.evaluated_depsgraph_get()
    ev = c.evaluated_get(dg).to_mesh()
    inv = c.matrix_world.inverted()
    for i in range(5):
        a = i / 5 * math.tau + math.pi * 0.5
        best = None
        for v in ev.vertices:
            va = math.atan2(v.co.z, v.co.x)
            if abs(math.atan2(math.sin(va - a), math.cos(va - a))) < 0.05 and (best is None or v.co.y > best.y):
                best = v.co.copy()
        bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=s * 0.04)
        f = bpy.context.object
        for v in f.data.vertices:
            if v.co.z > 0: v.co.z *= 1.7
        f.data.transform(Matrix.Rotation(-math.pi / 2, 4, 'X'))
        f.data.materials.append(gold); smooth(f)
        place(f, "head", (best.x, best.y + s * 0.03, best.z))
    c.evaluated_get(dg).to_mesh_clear()
    # stones set in the band
    gem("ruby_front", ruby, "head", (0, y + s * 0.12, s * 0.565), s * 0.085, (0, 0, 1), gold)
    for side in (-1, 1):
        a = math.pi * 0.5 + side * 0.95
        gem("sapph", sapph, "head", (math.cos(a) * s * 0.555, y + s * 0.12, math.sin(a) * s * 0.555), s * 0.055,
            (math.cos(a), 0, math.sin(a)), gold)

    # face: a heavy brow ridge (a bent, bevelled bar hugging the skull) + sockets + eyes
    bm = bmesh.new()
    NS, NR = 28, 10
    rings = []
    for i in range(NS + 1):
        t = i / NS * 2 - 1
        cx, cy, cz = t * 0.4, -0.08 * (1 - abs(t)) ** 1.4 + 0.03 * t * t, -0.16 * t * t
        h = 0.09 + 0.07 * (1 - abs(t))   # thick in the middle, thin at the temples
        d = 0.1 + 0.05 * (1 - abs(t))
        ring = []
        for k in range(NR):
            q = k / NR * math.tau
            ring.append(bm.verts.new((cx, cy + math.sin(q) * h * 0.5, cz + math.cos(q) * d * 0.5 + d * 0.3)))
        rings.append(ring)
    for i in range(NS):
        for k in range(NR):
            bm.faces.new((rings[i][k], rings[i][(k + 1) % NR], rings[i + 1][(k + 1) % NR], rings[i + 1][k]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    brow = mesh_obj("brow", bm, vel_d, "head")
    smooth(brow, 2)
    place(brow, "head", (0, 0.525, 0.36), (0.2, 0, 0))
    for side in (-1, 1):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=0.12)
        so = bpy.context.object; bpy.data.objects.remove(so)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=0.05)
        e = bpy.context.object; e.data.materials.append(eye); smooth(e)
        place(e, "head", (side * 0.115, 0.40, 0.25), (0, 0, side * 0.2), (1.25, 0.85, 0.5))
        gl = bpy.data.lights.new("eyeglow", 'POINT'); gl.energy = 6; gl.color = (1.0, 0.3, 0.08); gl.shadow_soft_size = 0.05
        glo = link(bpy.data.objects.new("eyeglow", gl)); place(glo, "head", (side * 0.115, 0.40, 0.33))
        # cheek guard: a curved, rimmed plate (a slice of a shell), not a block
        bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=0.5)
        sh = bpy.context.object
        bm = bmesh.new(); bm.from_mesh(sh.data)
        kill = [f for f in bm.faces if not (f.calc_center_median().x * side > 0.3 and abs(f.calc_center_median().z) < 0.2 and f.calc_center_median().y > -0.05)]
        bmesh.ops.delete(bm, geom=kill, context='FACES')
        bm.to_mesh(sh.data); bm.free()
        sol = sh.modifiers.new("sol", 'SOLIDIFY'); sol.thickness = 0.035
        sh.data.materials.append(gold); smooth(sh, 1, 0.006)
        sh.data.transform(Matrix.Rotation(-math.pi / 2, 4, 'X'))
        place(sh, "head", (-side * 0.09, 0.34, 0.1), (0.15, 0, 0), (1.0, 1.0, 1.0))
    # bone beard: curved, tapered tusks growing from under the jaw (curves with a taper)
    tap = bpy.data.curves.new("taper", 'CURVE'); tap.dimensions = '2D'
    tsp = tap.splines.new('BEZIER'); tsp.bezier_points.add(1)
    tsp.bezier_points[0].co = (0, 1, 0); tsp.bezier_points[1].co = (1, 0.05, 0)
    for p in tsp.bezier_points: p.handle_left_type = p.handle_right_type = 'AUTO'
    tapo = link(bpy.data.objects.new("taperobj", tap))
    for k in (range(0) if NOBEARD else range(5)):
        x = (k - 2) * 0.11
        bl = 0.42 - 0.08 * abs(k - 2)
        cd = bpy.data.curves.new("tusk", 'CURVE'); cd.dimensions = '3D'
        spl = cd.splines.new('BEZIER'); spl.bezier_points.add(1)
        bl *= 0.75
        spl.bezier_points[0].co = (0, 0, 0); spl.bezier_points[0].handle_right = (0, -bl * 0.5, -0.02)
        spl.bezier_points[0].handle_left = (0, bl * 0.2, 0.02)
        spl.bezier_points[1].co = (-x * 0.3, -bl, bl * 0.25); spl.bezier_points[1].handle_left = (-x * 0.2, -bl * 0.8, 0.0)
        spl.bezier_points[1].handle_right = (-x * 0.35, -bl * 1.1, bl * 0.4)
        cd.bevel_depth = 0.045; cd.bevel_resolution = 4; cd.taper_object = tapo; cd.resolution_u = 16
        cd.use_fill_caps = True
        to = link(bpy.data.objects.new("tusk", cd))
        to.data.materials.append(bone_m_)
        place(to, "head", (x * 0.85, 0.0, 0.33))
    tapo.hide_render = True

    # pauldrons: layered, rimmed plates (three lames), a stone in a bezel, a fur roll under
    for side in (-1, 1):
        for li, (yy, rad, sc) in enumerate([(0.14, 0.3, 1.0), (0.04, 0.27, 0.92), (-0.05, 0.24, 0.84)][::-1]):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=rad)
            pl = bpy.context.object
            bm = bmesh.new(); bm.from_mesh(pl.data)
            bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -rad * 0.05], context='VERTS')
            bm.to_mesh(pl.data); bm.free()
            sol = pl.modifiers.new("sol", 'SOLIDIFY'); sol.thickness = 0.03; sol.offset = -1
            pl.data.materials.append(gold_s); smooth(pl, 1, 0.008)
            pl.data.transform(Matrix.Rotation(-math.pi / 2, 4, 'X'))
            place(pl, "chest", (side * (0.5 + 0.06 * (2 - li)), yy, 0), (0, 0, -side * (0.35 + 0.15 * (2 - li))), (0.92, 0.65 * sc, 0.95))
            # rolled rim on each lame
            bpy.ops.mesh.primitive_torus_add(major_radius=rad * 1.0, minor_radius=0.022, major_segments=64, minor_segments=12)
            rim = bpy.context.object; rim.data.materials.append(gold_s); smooth(rim)
            rim.data.transform(Matrix.Rotation(-math.pi / 2, 4, 'X'))
            place(rim, "chest", (side * (0.5 + 0.06 * (2 - li)), yy, 0), (0, 0, -side * (0.35 + 0.15 * (2 - li))), (0.92, 1, 0.95))
        gem("ruby_p", ruby, "chest", (side * 0.56, 0.27, 0.12), 0.07, (side * 0.5, 0.9, 0.45), gold_s)
    # ermine collar: a fat soft roll, lumpy, with black tails
    bpy.ops.mesh.primitive_torus_add(major_radius=0.4, minor_radius=0.08, major_segments=64, minor_segments=16)
    col = bpy.context.object
    for v in col.data.vertices:
        a = math.atan2(v.co.y, v.co.x)
        v.co *= 1 + 0.06 * math.sin(a * 13) * math.cos(a * 5)
    col.data.transform(Matrix.Rotation(-math.pi / 2, 4, 'X'))
    col.data.materials.append(ermine); smooth(col, 1)
    place(col, "chest", (0, 0.2, -0.08), (0.18, 0, 0), (1.15, 1, 0.8))
    tail = mat("tail", srgb((0.05, 0.05, 0.06)), 0.9)
    for i in range(0):
        ang = math.pi * (0.1 + 0.8 * i / 6)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, radius=0.028)
        t = bpy.context.object; t.data.materials.append(tail); smooth(t)
        place(t, "chest", (math.cos(ang) * 0.46, 0.27, -0.08 + math.sin(ang) * 0.36), (0, 0, 0), (1, 1.8, 1))
    # the cape behind: a draped sheet with folds
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=40, y_subdivisions=20, size=1)
    cp = bpy.context.object
    for v in cp.data.vertices:
        u, w = v.co.x + 0.5, v.co.y + 0.5    # u across, w down
        x = (u - 0.5) * (0.9 + 0.9 * w)
        z = -0.25 - 0.08 * math.cos((u - 0.5) * 3.0) - 0.05 * math.sin(u * 22) * w
        v.co = (x, -w * 1.1, z)
    cp.data.materials.append(gradient_mat("cape", (0.12, 0.01, 0.03), (0.55, 0.05, 0.09), 0.7, 0, -1.1, 0.1))
    sol = cp.modifiers.new("sol", 'SOLIDIFY'); sol.thickness = 0.03
    smooth(cp, 1)
    place(cp, "chest", (0, 0.25, 0))


if MODE == "now":
    build_now()
else:
    build_proof()

if EXPORT:
    import os
    os.makedirs(OUT, exist_ok=True)
    dg = bpy.context.evaluated_depsgraph_get()
    groups = {}
    for o in list(bpy.data.objects):
        if o.type not in ('MESH', 'CURVE') or "bone" not in o.keys() or o.hide_render:
            continue
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg)
        m = o.material_slots[0].material if o.material_slots else None
        for ca in list(me.color_attributes):
            me.color_attributes.remove(ca)
        bm = bmesh.new(); bm.from_mesh(me)
        bm.normal_update()
        cl = bm.loops.layers.color.new("Col")
        for v in bm.verts:
            if m is not None and "grad" in m.keys():
                g = list(m["grad"])
                t = min(1.0, max(0.0, (v.co.y - g[6]) / (g[7] - g[6] + 1e-6)))
                c = [g[i] + (g[3 + i] - g[i]) * t for i in range(3)]
                e = list(m["edge"])
                if e and v.link_edges:
                    conv = sum((v.co - ed.other_vert(v).co).normalized().dot(v.normal) for ed in v.link_edges) / len(v.link_edges)
                    k = min(1.0, max(0.0, (conv - 0.06) / 0.18))
                    c = [c[i] + (e[i] - c[i]) * k for i in range(3)]
            elif m is not None and "flat" in m.keys():
                c = list(m["flat"])
            else:
                c = [1, 1, 1]
            v[cl] if False else None
            c = [1.055 * x ** (1 / 2.4) - 0.055 if x > 0.0031308 else 12.92 * x for x in c]   # byte colours are sRGB
            for l in v.link_loops:
                l[cl] = (*c, 1.0)
        bm.transform(o.matrix_world)
        bm.to_mesh(me); bm.free()
        me.color_attributes.active_color = me.color_attributes["Col"]
        me.color_attributes.render_color_index = me.color_attributes.active_color_index
        mname = m.name.split(".")[0] if m else "gold"
        groups.setdefault(o["bone"], []).append((me, mname))
    for bone, items in groups.items():
        bpy.ops.wm.read_factory_settings(use_empty=True) if False else None
        objs = []
        for me, mname in items:
            mm = bpy.data.materials.get("kp_" + mname) or bpy.data.materials.new("kp_" + mname)
            me.materials.clear(); me.materials.append(mm)
            ob = link(bpy.data.objects.new("kp_" + mname, me))
            objs.append(ob)
        # one mesh per material, so the game sets each material once
        bymat = {}
        for ob in objs:
            bymat.setdefault(ob.name.split(".")[0], []).append(ob)
        keep = []
        for name, obs in bymat.items():
            bpy.ops.object.select_all(action='DESELECT')
            for ob in obs: ob.select_set(True)
            bpy.context.view_layer.objects.active = obs[0]
            if len(obs) > 1: bpy.ops.object.join()
            obs[0].name = name
            keep.append(obs[0])
        bpy.ops.object.select_all(action='DESELECT')
        # phone budget: about 7,000 triangles per bone, shared by size
        allt = sum(sum(len(p.vertices) - 2 for p in ob.data.polygons) for ob in keep)
        for ob in keep:
            t = sum(len(p.vertices) - 2 for p in ob.data.polygons)
            goal = max(200, 7000 * t / allt)
            if t > goal:
                d = ob.modifiers.new("dec", 'DECIMATE'); d.ratio = goal / t
                bpy.context.view_layer.objects.active = ob
                ob.select_set(True)
                bpy.ops.object.modifier_apply(modifier="dec")
                ob.select_set(False)
        tris = 0
        for ob in keep:
            ob.select_set(True)
            tris += sum(len(p.vertices) - 2 for p in ob.data.polygons)
        path = os.path.join(OUT, "king_%s.glb" % bone.replace(".", "_"))
        bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_yup=False, export_apply=True,
                                  export_vertex_color='ACTIVE', export_materials='EXPORT', export_normals=True)
        print("EXPORTED", path, "parts", [o.name for o in keep], "tris", tris)
        for ob in keep: ob.hide_render = True; ob.select_set(False)
    sys.exit(0)

# ---------------------------------------------------------------- KayKit body: slightly softer look in the proof
if MODE == "proof":
    # polish: the KayKit texture a touch deeper and richer (the red cloth read pink under the warm key)
    for m in bpy.data.materials:
        if not m.use_nodes: continue
        nt = m.node_tree
        tex = [n for n in nt.nodes if n.type == 'TEX_IMAGE']
        bsdf = nt.nodes.get("Principled BSDF")
        if tex and bsdf:
            hs = nt.nodes.new("ShaderNodeHueSaturation")
            hs.inputs["Saturation"].default_value = 1.0
            hs.inputs["Value"].default_value = 0.8
            if "Body" in m.name or "skeleton" in m.name.lower(): hs.inputs["Hue"].default_value = 0.51
            nt.links.new(tex[0].outputs["Color"], hs.inputs["Color"])
            nt.links.new(hs.outputs["Color"], bsdf.inputs["Base Color"])
    for o in bpy.data.objects:
        if o.type == 'MESH' and o.name.startswith("Skeleton_Warrior"):
            if SMOOTHBODY:
                b = o.modifiers.new("sub", 'SUBSURF'); b.levels = b.render_levels = 1
                o.modifiers.move(len(o.modifiers) - 1, 0)
                for p in o.data.polygons: p.use_smooth = True
            elif o.name.endswith(("Head", "Jaw", "Body")):
                b = o.modifiers.new("bev", 'BEVEL'); b.width = 0.012; b.segments = 2; b.limit_method = 'ANGLE'
                o.modifiers.move(len(o.modifiers) - 1, 0)

# ---------------------------------------------------------------- stage: the intro's throne room light
sc = bpy.context.scene
sc.render.engine = 'CYCLES'
sc.cycles.samples = 160
sc.cycles.use_denoising = True
sc.cycles.device = 'CPU'
sc.render.resolution_x, sc.render.resolution_y = 720, 900
sc.view_settings.view_transform = 'Khronos PBR Neutral'
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.02, 0.012, 0.03, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 1.0
# backdrop
bpy.ops.mesh.primitive_plane_add(size=12, location=(0, 3, 2), rotation=(math.pi / 2, 0, 0))
bd = bpy.context.object; bd.data.materials.append(mat("bd", (0.025, 0.015, 0.05), 0.9))


def light(kind, loc, energy, color, size=1.0, rot=None, target=None):
    ld = bpy.data.lights.new(kind, kind); ld.energy = energy; ld.color = color
    if kind == 'AREA': ld.size = size
    lo = link(bpy.data.objects.new(kind, ld)); lo.location = loc
    if target is not None:
        d = Vector(target) - Vector(loc)
        lo.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    return lo


head_w = bone_m("head").translation
tgt = head_w + Vector((0, 0, 0.55))
light('AREA', (-2.0, -3.0, 3.6), 600, (1.0, 0.82, 0.62), 2.5, target=tgt)     # warm key (torches)
light('AREA', (2.6, -1.8, 2.2), 260, (0.55, 0.45, 1.0), 2.0, target=tgt)      # cool fill (the crypt)
light('AREA', (0.5, 2.5, 3.2), 900, (1.0, 0.45, 0.25), 1.5, target=tgt)
bg = light('POINT', (0, 2.6, 2.0), 60, (0.9, 0.3, 0.15)); bg.data.shadow_soft_size = 1.5       # rim from behind
cam_d = bpy.data.cameras.new("cam"); cam_d.lens = 50
cam = link(bpy.data.objects.new("cam", cam_d)); sc.camera = cam
if CAM == "full":   # the whole body, plain, for image-to-3D
    cam.location = tgt + Vector((0.0, -6.2, -0.6))
    sc.render.resolution_x, sc.render.resolution_y = 1024, 1024
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.6, 0.6, 0.62, 1)
    bd.hide_render = True
elif CAM == "front":
    cam.location = tgt + Vector((0.0, -3.9, -0.1))
else:
    cam.location = tgt + Vector((-2.6, -3.6, 0.6))
d = tgt - Vector((0, 0, 0.85 if CAM == 'full' else 0.2)) - cam.location
cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = OUT
bpy.ops.render.render(write_still=True)
print("WROTE", OUT)
