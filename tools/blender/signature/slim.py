# Event-costume signature pieces (Higgsfield review item 8, Dec 31 2026): an image-to-3D piece
# made phone-light. python slim.py SRC.glb OUT.glb [tris] [tex]
# One mesh, centred on its middle, longest side 1 m (the game scales and places it, LanternLooks.SIGNATURE),
# fewer triangles, its picture shrunk and saved as WEBP inside the glb.
import bpy, sys, os
src, out = sys.argv[1], sys.argv[2]
tris = int(sys.argv[3]) if len(sys.argv) > 3 else 2400
tex = int(sys.argv[4]) if len(sys.argv) > 4 else 512
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
ms = [o for o in bpy.data.objects if o.type == 'MESH']
for o in bpy.data.objects:
    o.select_set(o in ms)
bpy.context.view_layer.objects.active = ms[0]
if len(ms) > 1:
    bpy.ops.object.join()
o = bpy.context.view_layer.objects.active
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for e in [x for x in bpy.data.objects if x.type != 'MESH']:
    bpy.data.objects.remove(e)
n = sum(len(p.vertices) - 2 for p in o.data.polygons)
if n > tris:
    d = o.modifiers.new("dec", 'DECIMATE'); d.ratio = tris / n
    bpy.ops.object.modifier_apply(modifier="dec")
import mathutils
bb = [o.matrix_world @ mathutils.Vector(c) for c in o.bound_box]
lo = mathutils.Vector([min(v[i] for v in bb) for i in range(3)]); hi = mathutils.Vector([max(v[i] for v in bb) for i in range(3)])
s = 1.0 / max(hi - lo)
for v in o.data.vertices:
    v.co = (v.co - (lo + hi) / 2) * s
for mat in bpy.data.materials:   # (opaque: Meshy pictures carry an alpha that left most of a piece see-through)
    mat.blend_method = 'OPAQUE'
    if mat.use_nodes:
        for nd in mat.node_tree.nodes:
            if nd.type == 'BSDF_PRINCIPLED':
                a = nd.inputs['Alpha']
                for l in list(a.links):
                    mat.node_tree.links.remove(l)
                a.default_value = 1.0
for im in bpy.data.images:
    im.alpha_mode = 'NONE'

    if im.size[0] > tex:
        im.scale(tex, tex)
bpy.ops.object.shade_smooth()
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', use_selection=False, export_animations=False, export_image_format='WEBP', export_image_quality=86)
print("SLIM", os.path.basename(out), sum(len(p.vertices) - 2 for p in o.data.polygons), "tris", os.path.getsize(out) // 1024, "KB")
