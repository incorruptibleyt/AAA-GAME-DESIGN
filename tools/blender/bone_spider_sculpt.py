"""The Bone Spider, sculpted (Dec 11 2026, Weave plan wave 1): the Rodin sculpt of the
spider's design picture, cut into rigid bone pieces and hung on the same node tree and
animations as tools/blender/bone_spider.py (Body, Head, Hip/Lift/Knee per leg), so the game
plays it exactly like the code-built spider.

    python tools/blender/bone_spider_sculpt.py -- SCULPT.glb [OUT.glb]

The sculpt has six legs (front, middle, back on each side); the middle leg is copied and
turned a little forward and back, so the spider walks on eight like the code one did.
Each leg piece goes to the upper or lower segment by where it lies along its leg (the knee
is the leg's highest point), the rest is the body. Blender is Z-up with the model facing -Y.
"""
import math
import os
import sys

import bpy
import bmesh  # (after bpy: the PyPI bpy module brings bmesh with it)
import numpy as np
from mathutils import Matrix, Vector

ARGS = sys.argv[sys.argv.index("--") + 1:]
SRC = ARGS[0]
OUT = ARGS[1] if len(ARGS) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art", "original", "Bone_Spider.glb")
TRIS = 14000
FPS = 30
# The middle leg's two copies turn this far forward / back (degrees round the body's centre).
MID_SPLIT = 15.0

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = FPS
bpy.ops.import_scene.gltf(filepath=SRC)
ai = [o for o in bpy.data.objects if o.type == "MESH" and o.name != "Icosphere"][0]
mw = ai.matrix_world.copy()
ai.parent = None
ai.matrix_world = Matrix()
me = ai.data
for v in me.vertices:
    v.co = mw @ v.co
for o in list(bpy.data.objects):
    if o != ai:
        bpy.data.objects.remove(o)
P = np.array([v.co[:] for v in me.vertices])
P[:, 2] -= P[:, 2].min()
P[:, 0] -= (P[:, 0].max() + P[:, 0].min()) / 2
for v, c in zip(me.vertices, P):
    v.co = c
me.update()

# fewer triangles (the islands stay apart)
tris = sum(len(p.vertices) - 2 for p in me.polygons)
d = ai.modifiers.new("dec", "DECIMATE")
d.ratio = min(1.0, TRIS / tris)
bpy.context.view_layer.objects.active = ai
ai.select_set(True)
bpy.ops.object.modifier_apply(modifier="dec")
me = ai.data
print("TRIS", sum(len(p.vertices) - 2 for p in me.polygons))

# ---------------------------------------------------------------- material: sharper, matte, glowing eyes
mat = me.materials[0]
nodes = mat.node_tree.nodes
bsdf = [n for n in nodes if n.type == "BSDF_PRINCIPLED"][0]
tex = [n.image for n in nodes if n.type == "TEX_IMAGE" and n.image and n.image.colorspace_settings.name == "sRGB"][0]
W, H = tex.size
px = np.array(tex.pixels[:]).reshape(H, W, 4)
rgb = px[..., :3].copy()
bl = rgb.copy()
for ax in (0, 1):
    acc = np.zeros_like(bl)
    for k in range(-3, 4):
        acc += np.roll(bl, k, axis=ax)
    bl = acc / 7
px[..., :3] = np.clip(rgb + 0.7 * (rgb - bl), 0, 1)
px[..., :3] = np.clip((px[..., :3] - 0.5) * 1.1 + 0.5, 0, 1)
tex.pixels = px.ravel().tolist()
tex.update()
# glow: the green eyes (bright, strongly green texels)
r, g, b = px[..., 0], px[..., 1], px[..., 2]
mx = px[..., :3].max(2)
mn = px[..., :3].min(2)
sat = (mx - mn) / (mx + 1e-6)
eye = ((g >= mx - 1e-6) & (sat > 0.45) & (mx > 0.45) & (g > r * 1.3)).astype(np.float32)
glow = bpy.data.images.new("Bone_Spider_glow", W, H)
gp = np.zeros((H, W, 4), np.float32)
gp[..., :3] = px[..., :3] * eye[..., None]
gp[..., 3] = 1.0
glow.pixels = gp.ravel().tolist()
glow.update()
print("GLOW texels", int(eye.sum()))
gt = nodes.new("ShaderNodeTexImage")
gt.image = glow
uvmap = [n for n in nodes if n.type == "TEX_IMAGE" and n.image == tex][0]
if uvmap.inputs["Vector"].links:
    mat.node_tree.links.new(uvmap.inputs["Vector"].links[0].from_socket, gt.inputs["Vector"])
mat.node_tree.links.new(gt.outputs["Color"], bsdf.inputs["Emission Color"])
bsdf.inputs["Emission Strength"].default_value = 1.6
# matte bone, like the heroes' paint: no plastic shine, no metal
for name in ("Metallic", "Roughness"):
    for l in list(bsdf.inputs[name].links):
        mat.node_tree.links.remove(l)
bsdf.inputs["Metallic"].default_value = 0.0
bsdf.inputs["Roughness"].default_value = 0.85

# ---------------------------------------------------------------- legs: where they are
P = np.array([v.co[:] for v in me.vertices])


def leg_axis(sx, lo, hi):
    """Foot, knee and hip of the leg on side sx whose angle (deg, atan2(y,|x|)) is in lo..hi."""
    a = np.degrees(np.arctan2(P[:, 1], np.abs(P[:, 0])))
    sel = (P[:, 0] * sx > 0.4) & (a > lo) & (a < hi)
    q = P[sel]
    foot = q[q[:, 2] < 0.06].mean(0)
    far = q[np.hypot(q[:, 0], q[:, 1]) > 0.45]
    knee = far[far[:, 2].argsort()[-20:]].mean(0)
    dirxy = Vector((foot[0], foot[1], 0)).normalized()
    hip = dirxy * 0.22
    hip.z = 0.48
    return Vector(foot), Vector(knee), hip


SECTORS = ((-60, -20), (-15, 15), (20, 60))   # front, middle, back
axes = {}
for sx in (1, -1):
    for k, (lo, hi) in enumerate(SECTORS):
        axes[(sx, k)] = leg_axis(sx, lo, hi)
        print("LEG", sx, k, [tuple(round(c, 2) for c in v) for v in axes[(sx, k)]])

# islands
bm = bmesh.new()
bm.from_mesh(me)
bm.verts.ensure_lookup_table()
seen = set()
islands = []
for v0 in bm.verts:
    if v0.index in seen:
        continue
    st = [v0]
    isl = []
    seen.add(v0.index)
    while st:
        v = st.pop()
        isl.append(v.index)
        for e in v.link_edges:
            w = e.other_vert(v)
            if w.index not in seen:
                seen.add(w.index)
                st.append(w)
    islands.append(isl)
bm.free()

part = np.full(len(P), -1)          # -1 body, else leg id*2 + (0 upper / 1 lower)
LEGS = [(sx, k) for sx in (1, -1) for k in range(3)]
for isl in islands:
    c = P[isl].mean(0)
    best = None
    for li, key in enumerate(LEGS):
        foot, knee, hip = axes[key]
        u = Vector((foot.x - hip.x, foot.y - hip.y, 0)).normalized()
        rel = Vector((c[0] - hip.x, c[1] - hip.y, 0))
        t = rel.dot(u)
        dist = (rel - u * t).length
        if c[0] * key[0] > 0.18 and dist < 0.14 and t > -0.1 and (best is None or dist < best[0]):
            best = (dist, li)
    if best is None:
        continue
    li = best[1]
    foot, knee, hip = axes[LEGS[li]]
    u = Vector((foot.x - hip.x, foot.y - hip.y, 0)).normalized()
    tk = Vector((knee.x - hip.x, knee.y - hip.y, 0)).dot(u)
    for i in isl:
        t = (P[i, 0] - hip.x) * u.x + (P[i, 1] - hip.y) * u.y
        part[i] = li * 2 + (0 if t < tk - 0.07 else 1)
print("BODY verts", int((part < 0).sum()), "LEG verts", int((part >= 0).sum()))


def piece(name, idx):
    """A new mesh object with only the faces whose vertices are all in idx."""
    keep = set(int(i) for i in idx)
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    gone = [v for v in bm.verts if v.index not in keep]
    bmesh.ops.delete(bm, geom=gone, context="VERTS")
    m = bpy.data.meshes.new(name)
    bm.to_mesh(m)
    bm.free()
    m.materials.append(mat)
    o = bpy.data.objects.new(name, m)
    bpy.context.collection.objects.link(o)
    return o


# ---------------------------------------------------------------- the node tree (as bone_spider.py)
def empty(name, loc=(0, 0, 0), parent=None, rot=(0, 0, 0)):
    o = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(o)
    o.parent = parent
    o.location = loc
    o.rotation_euler = rot
    return o


def hang(o, parent):
    """Parent o to parent, keeping where it is."""
    bpy.context.view_layer.update()
    o.parent = parent
    o.matrix_parent_inverse = parent.matrix_world.inverted()


root = empty("Bone_Spider")
body = empty("Body", (0, 0, 0.5), root)
head = empty("Head", (0, -0.3, 0.06), body)
bpy.context.view_layer.update()
hang(piece("Bone_Spider_Body", np.where(part < 0)[0]), body)

legs = []   # (side, index, hip, lift, knee, yaw) as bone_spider.py
for sx in (1, -1):
    tag0 = "R" if sx > 0 else "L"
    li = {k: LEGS.index((sx, k)) for k in range(3)}
    # front, middle turned forward, middle turned back, back
    plan = [(li[0], 0.0), (li[1], -MID_SPLIT * sx), (li[1], MID_SPLIT * sx), (li[2], 0.0)]
    for i, (leg, turn) in enumerate(plan):
        tag = tag0 + str(i + 1)
        foot, knee, hip = axes[LEGS[leg]]
        R = Matrix.Rotation(math.radians(turn), 4, "Z")
        foot, knee, hip = R @ foot, R @ knee, R @ hip
        up = piece("Upper" + tag, np.where(part == leg * 2)[0])
        lo = piece("Lower" + tag, np.where(part == leg * 2 + 1)[0])
        if turn:
            for o in (up, lo):
                Rm = Matrix.Rotation(math.radians(turn), 4, "Z")
                for v in o.data.vertices:
                    v.co = Rm @ v.co
        yaw = math.atan2(foot.y - hip.y, foot.x - hip.x)
        hp = empty("Hip" + tag, hip - Vector((0, 0, 0.5)), body, (0, 0, yaw))
        lift = empty("Lift" + tag, (0, 0, 0), hp)
        bpy.context.view_layer.update()
        kn_local = lift.matrix_world.inverted() @ knee
        kn = empty("Knee" + tag, (kn_local.x, kn_local.y, kn_local.z), lift)
        bpy.context.view_layer.update()
        hang(up, lift)
        hang(lo, kn)
        legs.append((sx, i, hp, lift, kn, yaw))
        print("HANG", tag, "yaw", round(math.degrees(yaw), 1), "knee", [round(c, 2) for c in kn_local])
bpy.data.objects.remove(ai)

# ---------------------------------------------------------------- animations (bone_spider.py's own)
anim_objects = [body, head] + [o for leg in legs for o in leg[2:5]]


def rest_pose():
    body.location = (0, 0, 0.5)
    body.rotation_euler = (0, 0, 0)
    head.rotation_euler = (0, 0, 0)
    for side, i, hip, lift, knee, yaw in legs:
        hip.rotation_euler = (0, 0, yaw)
        lift.rotation_euler = (0, 0, 0)
        knee.rotation_euler = (0, 0, 0)


def bake(name, frames, pose_at, cyclic):
    for o in anim_objects:
        if o.animation_data:
            o.animation_data.action = None
    for f in frames:
        rest_pose()
        pose_at(f)
        for o in anim_objects:
            o.keyframe_insert("rotation_euler", frame=f)
            o.keyframe_insert("location", frame=f)
    for o in anim_objects:
        act = o.animation_data.action
        act.name = "%s_%s" % (name, o.name)
        track = o.animation_data.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, frames[0], act)
        strip.name = name
        o.animation_data.action = None
    rest_pose()


def gait_phase(side, i):
    return 0.0 if (i % 2 == 0) == (side > 0) else 0.5


def idle(f):
    t = f / 60.0 * math.tau
    body.location = (0, 0, 0.5 + math.sin(t) * 0.025)
    head.rotation_euler = (math.sin(t * 2) * 0.05, 0, math.sin(t) * 0.08)
    for side, i, hip, lift, knee, yaw in legs:
        knee.rotation_euler = (0, math.sin(t + i) * 0.05, 0)


def run(f):
    t = f / 16.0
    body.location = (0, 0, 0.52 + abs(math.sin(t * math.tau * 2)) * 0.04)
    body.rotation_euler = (0, math.sin(t * math.tau) * 0.06, 0)
    for side, i, hip, lift, knee, yaw in legs:
        p = (t + gait_phase(side, i)) * math.tau
        swing = math.cos(p) * 0.3
        up = max(0.0, math.sin(p)) * 0.4
        hip.rotation_euler = (0, 0, yaw - side * swing)
        lift.rotation_euler = (0, -up, 0)
        knee.rotation_euler = (0, up * 0.6, 0)


def attack(f):
    if f <= 8:
        k = f / 8.0
    elif f <= 12:
        k = 1.0 - (f - 8) / 4.0 * 1.3
    else:
        k = -0.3 * (1.0 - (f - 12) / 8.0)
    body.rotation_euler = (k * 0.55, 0, 0)
    body.location = (0, 0, 0.5 + max(k, 0) * 0.15)
    head.rotation_euler = (-k * 0.3, 0, 0)
    for side, i, hip, lift, knee, yaw in legs:
        if i < 2:
            lift.rotation_euler = (0, -max(k, 0) * 1.1, 0)
            knee.rotation_euler = (0, max(k, 0) * 0.9 - min(k, 0) * 0.5, 0)


def death(f):
    k = min(1.0, f / 18.0)
    body.location = (0, 0, 0.5 - k * 0.24)
    body.rotation_euler = (0, k * 0.35, 0)
    head.rotation_euler = (k * 0.4, 0, 0)
    for side, i, hip, lift, knee, yaw in legs:
        lift.rotation_euler = (0, -k * 0.7, 0)
        knee.rotation_euler = (0, k * (1.6 + i * 0.1), 0)


bake("Idle", list(range(0, 61, 5)), idle, True)
bake("Running_A", list(range(0, 17, 2)), run, True)
bake("Attack", list(range(0, 21, 2)), attack, False)
bake("Death", list(range(0, 31, 3)), death, False)

os.makedirs(os.path.dirname(os.path.abspath(OUT)), exist_ok=True)
bpy.ops.export_scene.gltf(
    filepath=OUT,
    export_format="GLB",
    export_animation_mode="NLA_TRACKS",
    export_yup=True,
    export_apply=False,
    export_image_format="WEBP",
    export_image_quality=88,
)
print("wrote", os.path.abspath(OUT))
