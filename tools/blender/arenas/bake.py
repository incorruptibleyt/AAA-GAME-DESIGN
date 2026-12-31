"""One arena piece made ready for the game: a dense coloured sculpt (npz: v int16/30000 z-up, f, c)
becomes a light mesh with one painted texture, its front to the game's camera.
  python bake.py SRC.npz OUT_NAME OUTDIR  --turn DEG --h METRES|--w METRES --tris N --tex PX [--mirror] [--noback] [--glow hue_lo,hue_hi,smin,vmin] [--cut z]
"""
import bpy, sys, os, argparse, math, numpy as np, json
from mathutils.kdtree import KDTree
p = argparse.ArgumentParser(); A = p.add_argument
A("src"); A("name"); A("out"); A("--turn", type=float, default=0); A("--h", type=float); A("--w", type=float)
A("--tris", type=int, default=6000); A("--tex", type=int, default=512); A("--texh", type=int, default=0)
A("--mirror", action="store_true"); A("--noback", action="store_true"); A("--glow", default=""); A("--cut", type=float, default=0.0)
A("--sat", type=float, default=1.12); A("--gain", type=float, default=1.0); A("--squash", type=float, default=1.0); A("--only", action="store_true"); A("--part", type=int, default=0); A("--clean", type=int, default=0)
a = p.parse_args(sys.argv[1:])
d = np.load(a.src); v = d["v"].astype(np.float32) / 30000; f = d["f"].astype(np.int64); c = d["c"].astype(np.float32) / 255
t = math.radians(a.turn); R = np.array([[math.cos(t), -math.sin(t), 0], [math.sin(t), math.cos(t), 0], [0, 0, 1]], np.float32); v = v @ R.T
# loose bits and the grey plate some shadows left: keep parts of real size
import scipy.sparse as sp, scipy.sparse.csgraph as cg
g = sp.coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), shape=(len(v), len(v)))
n, lab = cg.connected_components(g, directed=False); cnt = np.bincount(lab, minlength=n); keep = cnt > max(300, len(v) * 0.0012)
keep = (cnt == cnt.max()) if a.only else (keep & (cnt > a.part))
kv = keep[lab]
if a.cut > 0: kv &= v[:, 2] > v[kv][:, 2].min() + a.cut
kf = kv[f].all(1); used = np.zeros(len(v), bool); used[f[kf].ravel()] = True; m = np.cumsum(used) - 1; v, c, f = v[used], c[used], m[f[kf]]
lo, hi = v.min(0), v.max(0); s = (a.h / (hi[2] - lo[2])) if a.h else (a.w / (hi[0] - lo[0])); sx = (a.w / (hi[0] - lo[0])) if a.w else s
v = (v - [(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]]) * np.array([sx, sx * a.squash, s], np.float32)
size = v.max(0) - v.min(0)
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
def mk(nm, v, f):
    me = bpy.data.meshes.new(nm); me.vertices.add(len(v)); me.vertices.foreach_set("co", v.astype(np.float32).ravel()); me.loops.add(len(f) * 3); me.loops.foreach_set("vertex_index", f.ravel().astype(np.int32))
    me.polygons.add(len(f)); me.polygons.foreach_set("loop_start", np.arange(0, len(f) * 3, 3, dtype=np.int32)); me.update(calc_edges=True); me.validate()
    o = bpy.data.objects.new(nm, me); sc.collection.objects.link(o); return o
hi_o = mk("hi", v, f)
ca = hi_o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT"); ca.data.foreach_set("color", np.c_[c ** 2.2, np.ones(len(c))].astype(np.float32).ravel())
for q in hi_o.data.polygons: pass
hi_o.data.polygons.foreach_set("use_smooth", np.ones(len(hi_o.data.polygons), bool))
lo_o = hi_o.copy(); lo_o.data = hi_o.data.copy(); lo_o.name = "Piece"; sc.collection.objects.link(lo_o)
bpy.context.view_layer.objects.active = lo_o; lo_o.select_set(True); hi_o.select_set(False)
def mod(ty, **k):
    md = lo_o.modifiers.new("m", ty)
    for x, y in k.items(): setattr(md, x, y)
    bpy.ops.object.modifier_apply(modifier=md.name)
mod("WELD", merge_threshold=0.0005 * s)
if a.mirror: mod("MIRROR", use_axis=(True, False, False), use_bisect_axis=(True, False, False), use_mirror_merge=False) if False else None
half = min(a.tris, 4300) if a.mirror else a.tris
mod("DECIMATE", ratio=min(1.0, half * (1.3 if a.noback else 1.0) * (2.0 if a.mirror else 1.0) / max(1, len(lo_o.data.polygons))))
import bmesh
bm = bmesh.new(); bm.from_mesh(lo_o.data); bm.normal_update()
if a.mirror:
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0), plane_no=(1, 0, 0), clear_outer=True)   # (keep the left half)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
if a.noback:   # faces the camera never sees: it stands to the south (-y) and high up
    bm.normal_update(); bad = [q for q in bm.faces if q.normal.y * 0.62 - q.normal.z * 0.78 > 0.35 and q.normal.y > 0.45]
    bmesh.ops.delete(bm, geom=bad, context="FACES")
bad = [q for q in bm.faces if q.normal.z < -0.92 and q.calc_center_median().z < 0.04 * s]   # (its flat foot)
bmesh.ops.delete(bm, geom=bad, context="FACES"); bmesh.ops.delete(bm, geom=[x for x in bm.verts if not x.link_faces], context="VERTS")
bm.to_mesh(lo_o.data); bm.free()
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.006, area_weight=0.2); bpy.ops.uv.pack_islands(rotate=True, margin=0.006); bpy.ops.object.mode_set(mode="OBJECT")
lo_o.data.polygons.foreach_set("use_smooth", np.ones(len(lo_o.data.polygons), bool)); 
bpy.ops.object.shade_smooth_by_angle(angle=math.radians(48)) if hasattr(bpy.ops.object, "shade_smooth_by_angle") else None
sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 1; sc.render.bake.use_selected_to_active = True; sc.render.bake.cage_extrusion = 0.03 * s; sc.render.bake.max_ray_distance = 0.08 * s; sc.render.bake.margin = 6
hm = bpy.data.materials.new("hi"); hm.use_nodes = True; nt = hm.node_tree; nt.nodes.clear(); at = nt.nodes.new("ShaderNodeVertexColor"); at.layer_name = "Col"; em = nt.nodes.new("ShaderNodeEmission"); ou = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(at.outputs[0], em.inputs[0]); nt.links.new(em.outputs[0], ou.inputs[0]); hi_o.data.materials.append(hm)
W = a.tex; H = a.texh or a.tex; ss = 2
lm = bpy.data.materials.new("Paint"); lm.use_nodes = True; lo_o.data.materials.clear(); lo_o.data.materials.append(lm); tn = lm.node_tree.nodes.new("ShaderNodeTexImage"); lm.node_tree.nodes.active = tn
def bake(kind, spp, noncol=False):
    im = bpy.data.images.new(kind, W * ss, H * ss, float_buffer=True); tn.image = im; sc.cycles.samples = spp
    hi_o.select_set(True); lo_o.select_set(True); bpy.context.view_layer.objects.active = lo_o
    bpy.ops.object.bake(type=kind); x = np.empty(W * ss * H * ss * 4, np.float32); im.pixels.foreach_get(x); x = x.reshape(H * ss, W * ss, 4); return x.reshape(H, ss, W, ss, 4).mean((1, 3))
col = bake("EMIT", 1)[..., :3]; ao = bake("AO", 24)[..., :1]
col = np.clip(col, 0, 1) ** (1 / 2.2)
import cv2
u = (col * 255).astype(np.uint8)[..., ::-1].copy(); u = cv2.pyrMeanShiftFiltering(u, a.clean, a.clean * 2.2) if a.clean else u; u = cv2.bilateralFilter(u, 5, 22, 3);   # (--clean, Dec 31: flattens the sculpt's speckled colours)
bl = cv2.GaussianBlur(u, (0, 0), 1.6); u = cv2.addWeighted(u, 1.55, bl, -0.55, 0)
hsv = cv2.cvtColor(u, cv2.COLOR_BGR2HSV).astype(np.float32); hot = np.zeros(hsv.shape[:2], np.float32)
if a.glow:
    for g_ in a.glow.split("/"):
        q_ = [float(x) for x in g_.split(",")]; h0, h1, s0, v0 = q_[:4]; s9 = q_[4] if len(q_) > 4 else 256; hh = hsv[..., 0]; sel = (hsv[..., 1] <= s9) & ((hh >= h0) & (hh <= h1) if h0 <= h1 else (hh >= h0) | (hh <= h1)) & (hsv[..., 1] >= s0) & (hsv[..., 2] >= v0); hot = np.maximum(hot, sel)
hot = cv2.GaussianBlur(hot, (0, 0), 1.0)
aa = np.clip(ao[..., 0], 0, 1); aa = 0.45 + 0.55 * aa ** 0.8; aa = aa * (1 - hot) + hot
hsv[..., 1] = np.clip(hsv[..., 1] * a.sat, 0, 255); hsv[..., 2] = np.clip(hsv[..., 2] * a.gain, 0, 255)
u = (cv2.cvtColor(hsv.astype(np.uint8), cv2.COLOR_HSV2BGR).astype(np.float32) * aa[..., None]).clip(0, 255).astype(np.uint8)
os.makedirs(a.out, exist_ok=True); tex = f"{a.out}/{a.name}.png"; cv2.imwrite(tex, u[::-1])   # (Blender's pictures start at the bottom)
me = lo_o.data; uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 3, 2).mean(1) if len(uv) == len(me.polygons) * 6 else None
glowing = 0
if a.glow and uv is not None:
    hx = hot[np.clip((uv[:, 1] * H).astype(int), 0, H - 1), np.clip((uv[:, 0] * W).astype(int), 0, W - 1)]
    lv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get("uv", lv); lv = lv.reshape(-1, 3, 2)
    for k in range(3): hx = np.maximum(hx, hot[np.clip((lv[:, k, 1] * H).astype(int), 0, H - 1), np.clip((lv[:, k, 0] * W).astype(int), 0, W - 1)])
    gm = bpy.data.materials.new("Glow"); me.materials.append(gm); mi = (hx > 0.35).astype(np.int32); me.polygons.foreach_set("material_index", mi); glowing = int(mi.sum())
me.update()
hi_o.select_set(False); bpy.data.objects.remove(hi_o)
for m_ in bpy.data.materials: m_.use_nodes = False
if a.mirror: 
    mod("MIRROR", use_axis=(True, False, False), use_mirror_merge=True, merge_threshold=0.002)
bpy.ops.object.select_all(action="DESELECT"); lo_o.select_set(True); lo_o.name = a.name
bpy.ops.export_scene.gltf(filepath=f"{a.out}/{a.name}.glb", export_format="GLB", use_selection=True, export_animations=False, export_materials="PLACEHOLDER")
print("BAKED", a.name, "size", np.round(size, 2), "tris", len(lo_o.data.polygons), "glow", glowing, "glb", os.path.getsize(f"{a.out}/{a.name}.glb"))
