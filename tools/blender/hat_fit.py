# Put a sculpted hat (image-to-3D) on a rigged sculpt hero, on the head bone (fix 4 of the
# 12-critic review of Version 686).
# python hat_fit.py -- config.json   (a hero config from tools/blender/heroes/ with a "hat")
# Opens the .blend rig_hero.py saved ("save_blend"), fits the hat to the sculpt's head and
# exports the hero again with the hat as <Hero>_Helmet / _Hat, a rigid mesh on the head bone
# like the KayKit hats, so the game's hat code (hide, borrow, dye) still finds it.
# "hat": {"src": hat.glb, "name": "Knight_Helmet", "tris": 9000,
#         "w": hat width / head width, "b": the hat's lowest point, 0 = chin, 1 = head top,
#         "y": forward (-) / back (+) offset in metres, "trim": cut away the part below this
#         fraction of the hat's height (the bear pelt hangs long), "rx": tilt in degrees,
#         "squash": [from, k] draws in what rises above `from` of its height (a plume)}
import bpy, sys, os, json, math, numpy as np
from mathutils import Matrix
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import sculpt_tex
C = json.load(open(sys.argv[sys.argv.index("--") + 1]))
HC = C["hat"]
OUT = C["out"]
bpy.ops.wm.open_mainfile(filepath=C["save_blend"])
arm = bpy.data.objects["Rig"]
head = bpy.data.objects[C["head_part"]]
hv = np.array([(head.matrix_world @ v.co)[:] for v in head.data.vertices])
CHIN = 1.216
hv = hv[hv[:, 2] > CHIN]
top = hv[:, 2].max()
hw = hv[:, 0].max() - hv[:, 0].min()
hy = (hv[:, 1].max() + hv[:, 1].min()) / 2
print("HEAD top=%.3f width=%.3f depth=%.3f ycen=%.3f" % (top, hw, hv[:, 1].max() - hv[:, 1].min(), hy))
before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=HC["src"])
new = [o for o in bpy.data.objects if o not in before]
hat = [o for o in new if o.type == 'MESH'][0]
for o in new:
    if o != hat:
        bpy.data.objects.remove(o)
hat.parent = None
me = hat.data
me.transform(hat.matrix_world); hat.matrix_world = Matrix()
co = np.array([v.co[:] for v in me.vertices])
co[:, 0] -= (co[:, 0].max() + co[:, 0].min()) / 2
co[:, 1] -= (co[:, 1].max() + co[:, 1].min()) / 2
co[:, 2] -= co[:, 2].min()
for v, c in zip(me.vertices, co):
    v.co = c
me.update()
sculpt_tex.weld(me, HC.get("weld", 1e-4))
if HC.get("trim"):
    import bmesh
    zc = HC["trim"] * co[:, 2].max()
    bm = bmesh.new(); bm.from_mesh(me)
    kill = [v for v in bm.verts if v.co.z < zc]
    bmesh.ops.delete(bm, geom=kill, context='VERTS'); bm.to_mesh(me); bm.free(); me.update()
    print("TRIM", len(kill))
tris = sum(len(p.vertices) - 2 for p in me.polygons)
d = hat.modifiers.new("dec", 'DECIMATE'); d.ratio = min(1.0, HC.get("tris", 9000) / tris)
bpy.ops.object.select_all(action='DESELECT')
bpy.context.view_layer.objects.active = hat; hat.select_set(True)
bpy.ops.object.modifier_apply(modifier="dec")
print("HAT TRIS", sum(len(p.vertices) - 2 for p in me.polygons))
co = np.array([v.co[:] for v in me.vertices])
co[:, 2] -= co[:, 2].min()
if HC.get("squash"):   # [from, k]: what rises above `from` of the hat's height (the Knight's
    zf, k = HC["squash"]   # plume) is drawn in by k, more towards its tip
    H0 = co[:, 2].max(); z0 = zf * H0; yc = (co[:, 1].max() + co[:, 1].min()) / 2
    up = co[:, 2] > z0; t = np.clip((co[:, 2] - z0) / (H0 - z0), 0, 1)
    co[up, 2] = z0 + (co[up, 2] - z0) * k
    co[up, 1] = yc + (co[up, 1] - yc) * (1 - (1 - k) * t[up])
    co[up, 0] = co[up, 0] * (1 - (1 - k) * 0.5 * t[up])
s = hw * HC.get("w", 1.2) / (co[:, 0].max() - co[:, 0].min())
co *= s
co[:, 1] *= HC.get("sy", 1.0)   # (deeper, over the sculpt's thick hair at the back)
a = math.radians(HC.get("rx", 0.0))
if a:
    y, z = co[:, 1].copy(), co[:, 2].copy()
    co[:, 1] = y * math.cos(a) - z * math.sin(a); co[:, 2] = y * math.sin(a) + z * math.cos(a)
    co[:, 2] -= co[:, 2].min()
co[:, 1] += hy + HC.get("y", 0.0)
co[:, 2] += CHIN + HC.get("b", 0.0) * (top - CHIN)
for v, c in zip(me.vertices, co):
    v.co = c
me.update()
print("HAT top=%.3f width=%.3f" % (co[:, 2].max(), co[:, 0].max() - co[:, 0].min()))
sculpt_tex.clean(me.materials[0], HC, HC["name"])
# The KayKit hat's own frame: the hat's points are kept in it, so in the game the sculpt only
# swaps the mesh and every shape the code hangs on a hat (a crest, an outfit's helm, a crown)
# still sits in the frame it was made in.
before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath="/home/user/AAA-GAME-DESIGN/art/kaykit/characters/%s.glb" % C["kaykit"])
kk = [o for o in bpy.data.objects if o not in before]
MK = [o for o in kk if o.name.startswith(HC["name"])][0].matrix_world.copy()
for o in kk:
    bpy.data.objects.remove(o)
print("KAYKIT HAT frame", [round(x, 3) for x in MK.to_translation()], [round(x, 3) for x in MK.to_scale()])
me.transform(MK.inverted()); hat.matrix_world = MK
hat.name = HC["name"]; me.name = HC["name"]
# Rigid on the head bone, where it is now.
bpy.ops.object.select_all(action='DESELECT')
hat.select_set(True); arm.select_set(True); bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='POSE')
arm.data.bones.active = arm.data.bones["head"]
bpy.ops.object.parent_set(type='BONE', keep_transform=True)
bpy.ops.object.mode_set(mode='OBJECT')
print("PARENT", hat.parent.name if hat.parent else None, hat.parent_bone)
for o in list(bpy.data.objects):
    if o.type not in ('MESH', 'ARMATURE'):
        bpy.data.objects.remove(o)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_animations=False, export_image_format='WEBP', export_image_quality=88)
print("DONE")
