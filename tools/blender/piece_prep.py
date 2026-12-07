# Fix 5 of the v662 review: a centre piece's image-to-3D (Rodin) sculpt made ready for the game.
# $BPY piece_prep.py -- KIND SRC.glb OUTDIR  W H D  [turn_deg] [tex_px]
#   W H D: the code-built piece's size (x, height, z, before PIECE_SCALE): the sculpt is scaled
#   to fit inside it, stood on y = 0, centred, its front to +z (the game camera's side).
# Writes OUTDIR/piece_KIND.glb (WEBP textures, tex_px wide) and OUTDIR/piece_KIND.json: the
# size, and the "hot" places (glowing colours on its texture: coals, flames, crystals, the
# star...) the game hangs its moving part and light on.
import bpy, sys, json, math, colorsys, numpy as np
from mathutils import Vector, Matrix
a = sys.argv[sys.argv.index("--") + 1:]
KIND, SRC, OUT = a[0], a[1], a[2]
W, H, D = float(a[3]), float(a[4]), float(a[5])
TURN = float(a[6]) if len(a) > 6 else 0.0
TEX = int(a[7]) if len(a) > 7 else 1024
# hot colours per kind: [hue lo, hue hi (0-1), sat min, val min]
HOT = {
	"bone": [[0.06, 0.16, 0.45, 0.85]], "ember": [[0.0, 0.12, 0.6, 0.8]], "foundry": [[0.0, 0.1, 0.6, 0.8]],
	"fungus": [[0.45, 0.58, 0.35, 0.7]], "mine": [[0.72, 0.88, 0.3, 0.6]], "library": [[0.09, 0.16, 0.3, 0.85]],
	"abyss": [[0.1, 0.17, 0.5, 0.9]], "water": [[0.45, 0.58, 0.15, 0.85]], "ice": [[0.5, 0.62, 0.1, 0.9]],
	"sand": [[0.1, 0.16, 0.5, 0.9]], "furnace": [[0.0, 0.14, 0.55, 0.8]],
}
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
ms = [o for o in bpy.data.objects if o.type == 'MESH']
for o in list(bpy.data.objects):
	if o.type != 'MESH':
		bpy.data.objects.remove(o)
bpy.ops.object.select_all(action='DESELECT')
for o in ms:
	o.select_set(True)
bpy.context.view_layer.objects.active = ms[0]
if len(ms) > 1:
	bpy.ops.object.join()
ob = bpy.context.view_layer.objects.active
ob.name = "Piece_" + KIND
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = ob.data
co = np.array([v.co[:] for v in me.vertices])
if TURN:
	t = math.radians(TURN); c, s = math.cos(t), math.sin(t)
	co = co @ np.array([[c, s, 0], [-s, c, 0], [0, 0, 1]])
lo, hi = co.min(0), co.max(0)
size = hi - lo
# Blender z up; game y = blender z, game z = -blender y (glTF export does the swap)
k = min(max(W, D) / max(size[0], size[1]), H / size[2])
co = (co - [(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]]) * k
for v, p in zip(me.vertices, co):
	v.co = p
me.update()
size = size * k
# the hot places: vertices whose texture colour is in the kind's hot range
img = None
for m in ob.data.materials:
	if m and m.use_nodes:
		for n in m.node_tree.nodes:
			if n.type == 'BSDF_PRINCIPLED':
				l = n.inputs['Base Color'].links
				if l and l[0].from_node.type == 'TEX_IMAGE':
					img = l[0].from_node.image
hot = []
if img is not None and KIND in HOT:
	iw, ih = img.size
	px = np.array(img.pixels[:], np.float32).reshape(ih, iw, img.channels)
	uv = me.uv_layers.active.data
	vcol = np.zeros((len(me.vertices), 3), np.float32)
	for lp in me.loops:
		u, vv = uv[lp.index].uv
		x = min(iw - 1, max(0, int(u % 1.0 * iw))); y = min(ih - 1, max(0, int(vv % 1.0 * ih)))
		vcol[lp.vertex_index] = px[y, x, :3]
	hsv = np.array([colorsys.rgb_to_hsv(*c) for c in vcol])
	sel = np.zeros(len(hsv), bool)
	for h0, h1, s0, v0 in HOT[KIND]:
		hh = hsv[:, 0]
		hue = ((hh >= h0) & (hh <= h1)) if h0 <= h1 else ((hh >= h0) | (hh <= h1))
		sel |= hue & (hsv[:, 1] >= s0) & (hsv[:, 2] >= v0)
	pts = co[sel]
	if len(pts):
		# simple clusters: greedy, 0.35 m apart
		left = list(range(len(pts)))
		while left and len(hot) < 8:
			seed = pts[left[0]]
			d = np.linalg.norm(pts[left] - seed, axis=1)
			grp = [left[i] for i in range(len(left)) if d[i] < 0.35]
			cen = pts[grp].mean(0)
			if len(grp) >= 6:
				hot.append({"at": [round(float(cen[0]), 3), round(float(cen[2]), 3), round(float(-cen[1]), 3)], "n": len(grp)})
			left = [i for i in left if i not in set(grp)]
		hot.sort(key=lambda h: -h["n"])
# the texture smaller, for phones; named so Godot's import takes them out of the glb as
# piece_KIND_piece_KIND_diffuse.webp (and _normal, _orm), the names polish_tex.py writes
for im in bpy.data.images:
	if im.size[0] > TEX:
		im.scale(TEX, int(TEX * im.size[1] / im.size[0]))
	if not im.name.startswith("piece_"):
		im.name = "piece_%s_%s" % (KIND, im.name)
bpy.ops.object.select_all(action='DESELECT')
ob.select_set(True)
glb = "%s/piece_%s.glb" % (OUT, KIND)
bpy.ops.export_scene.gltf(filepath=glb, export_format='GLB', use_selection=True, export_animations=False,
		export_image_format='WEBP', export_image_quality=88)
json.dump({"kind": KIND, "size": [round(float(size[0]), 3), round(float(size[2]), 3), round(float(size[1]), 3)],
		"scale": round(float(k), 4), "tris": sum(len(p.vertices) - 2 for p in me.polygons), "hot": hot},
		open("%s/piece_%s.json" % (OUT, KIND), "w"), indent=1)
print("PREP", KIND, "size", size, "hot", len(hot))
