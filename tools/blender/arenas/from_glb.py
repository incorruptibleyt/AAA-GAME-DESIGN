# Jan 2 2027 (fix 7 of the build 1002 review): an image-to-3D piece (Meshy through Higgsfield, one painted
# texture) made into an arena piece the way bake.py leaves them: one mesh, base on the floor, centred,
# HEIGHT metres tall, fewer triangles, the picture beside it as OUT/NAME.webp, and the faces whose picture
# matches --glow (OpenCV hue_lo,hue_hi,sat_min,val_min) on a second material named "Glow" (BossArena._paint).
#   /home/user/bpyenv/bin/python from_glb.py SRC.glb NAME OUTDIR --h 2.3 --tris 3400 --tex 512 [--glow 2,24,95,185] [--turn DEG]
import bpy, sys, os, argparse, numpy as np, mathutils, math
p = argparse.ArgumentParser(); A = p.add_argument
A("src"); A("name"); A("out"); A("--h", type=float, required=True); A("--tris", type=int, default=3400)
A("--tex", type=int, default=512); A("--glow", default=""); A("--turn", type=float, default=0)
a = p.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a.src)
ms = [o for o in bpy.data.objects if o.type == 'MESH']
for o in bpy.data.objects: o.select_set(o in ms)
bpy.context.view_layer.objects.active = ms[0]
if len(ms) > 1: bpy.ops.object.join()
o = bpy.context.view_layer.objects.active
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
o.rotation_euler[2] += math.radians(a.turn)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for e in [x for x in bpy.data.objects if x.type != 'MESH']: bpy.data.objects.remove(e)
n = len(o.data.polygons)
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.object.mode_set(mode='OBJECT')
n = len(o.data.polygons)
if n > a.tris:
    d = o.modifiers.new("dec", 'DECIMATE'); d.ratio = a.tris / n; bpy.ops.object.modifier_apply(modifier="dec")
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.object.mode_set(mode='OBJECT')
v = np.array([x.co[:] for x in o.data.vertices]); lo, hi = v.min(0), v.max(0)
s = a.h / (hi[2] - lo[2]); c = np.array([(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]])
for x in o.data.vertices: x.co = mathutils.Vector((np.array(x.co[:]) - c) * s)
# the picture
img = None
for m in bpy.data.materials:
    if m.use_nodes:
        for nd in m.node_tree.nodes:
            if nd.type == 'TEX_IMAGE' and nd.image is not None and img is None: img = nd.image
W, H = img.size; px = np.empty(W * H * 4, np.float32); img.pixels.foreach_get(px); px = px.reshape(H, W, 4)[..., :3]
import cv2
u = (np.clip(px, 0, 1) * 255).astype(np.uint8)[::-1, :, ::-1].copy()
u = cv2.resize(u, (a.tex, a.tex), interpolation=cv2.INTER_AREA)
os.makedirs(a.out, exist_ok=True)
cv2.imwrite(f"{a.out}/{a.name}.webp", u, [cv2.IMWRITE_WEBP_QUALITY, 88])
me = o.data
me.materials.clear(); me.materials.append(bpy.data.materials.new("Paint"))
glowing = 0
if a.glow:
    h0, h1, s0, v0 = [float(x) for x in a.glow.split(",")]
    hsv = cv2.cvtColor(u, cv2.COLOR_BGR2HSV); hh = hsv[..., 0]
    hot = ((hh >= h0) & (hh <= h1) & (hsv[..., 1] >= s0) & (hsv[..., 2] >= v0)).astype(np.float32)
    lv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get("uv", lv); lv = lv.reshape(-1, 3, 2)
    T = a.tex; hx = np.zeros(len(me.polygons))
    for k in range(3):
        hx = np.maximum(hx, hot[np.clip(((1 - lv[:, k, 1]) * T).astype(int), 0, T - 1), np.clip((lv[:, k, 0] * T).astype(int), 0, T - 1)])
    me.materials.append(bpy.data.materials.new("Glow")); mi = (hx > 0.5).astype(np.int32); me.polygons.foreach_set("material_index", mi); glowing = int(mi.sum())
me.update()
for m_ in bpy.data.materials: m_.use_nodes = False
bpy.ops.object.shade_smooth()
o.name = a.name
bpy.ops.export_scene.gltf(filepath=f"{a.out}/{a.name}.glb", export_format="GLB", use_selection=False, export_animations=False, export_materials="PLACEHOLDER")
print("PIECE", a.name, "tris", len(me.polygons), "glow", glowing, "glb", os.path.getsize(f"{a.out}/{a.name}.glb") // 1024, "KB")
