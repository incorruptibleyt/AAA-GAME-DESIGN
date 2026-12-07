# Fit a sculpted weapon (image-to-3D) into the frame of the KayKit weapon it replaces
# (fix 2 part c of the review of Version 708: each hero's signature weapon sculpted).
# python weapon_fit.py -- config.json   (configs in tools/blender/weapons/)
# "src": the sculpt .glb, "out": the game file, "name": the KayKit part ("1H_Sword"),
# "grip": the point of the sculpt the hand closes on (sculpt space, metres),
# "rot": [x, y, z] degrees turned about the grip, "scale": size, "at": where the grip goes in
# the KayKit part's own space (the hand slot is its origin), "tris": triangles kept,
# "tex": colour texture size. Only the colour texture is kept: the game draws weapons with
# its own weapon material (LookFx.weapon), which reads the colour alone.
import bpy, sys, json, math
from mathutils import Matrix, Vector
C = json.load(open(sys.argv[sys.argv.index("--") + 1]))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=C["src"])
obs = [o for o in bpy.data.objects if o.type == 'MESH']
for o in obs:
    o.data.transform(o.matrix_world)
    o.matrix_world = Matrix.Identity(4)
bpy.ops.object.select_all(action='DESELECT')
for o in obs:
    o.select_set(True)
bpy.context.view_layer.objects.active = obs[0]
if len(obs) > 1:
    bpy.ops.object.join()
o = bpy.context.view_layer.objects.active
for n in [n for n in bpy.data.objects if n.type != 'MESH']:
    bpy.data.objects.remove(n)
r = [math.radians(v) for v in C.get("rot", [0, 0, 0])]
R = Matrix.Rotation(r[2], 4, 'Z') @ Matrix.Rotation(r[1], 4, 'Y') @ Matrix.Rotation(r[0], 4, 'X')
M = Matrix.Translation(Vector(C.get("at", [0, 0, 0]))) @ Matrix.Scale(C.get("scale", 1.0), 4) @ R @ Matrix.Translation(-Vector(C.get("grip", [0, 0, 0])))
o.data.transform(M)
# weld the seams first or the decimated mesh cracks
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.remove_doubles(threshold=1e-4); bpy.ops.object.mode_set(mode='OBJECT')
tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
d = o.modifiers.new("dec", 'DECIMATE'); d.ratio = min(1.0, C.get("tris", 6000) / tris)
bpy.ops.object.modifier_apply(modifier="dec")
for m in o.data.materials:
    nt = m.node_tree
    bsdf = [n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'][0]
    for n in list(nt.nodes):
        if n.type == 'TEX_IMAGE':
            if any(l.to_socket.name == 'Base Color' for out in n.outputs for l in out.links):
                n.image.scale(C.get("tex", 1024), C.get("tex", 1024))
            else:
                nt.nodes.remove(n)
    for n in list(nt.nodes):
        if n.type in ('NORMAL_MAP', 'SEPARATE_COLOR', 'SEPARATE_RGB'):
            nt.nodes.remove(n)
    bsdf.inputs['Metallic'].default_value = 0.0
    bsdf.inputs['Roughness'].default_value = 0.55
    m.name = "W_" + C["name"]
o.name = C["name"]; o.data.name = C["name"]
lo = [min(v.co[i] for v in o.data.vertices) for i in range(3)]
hi = [max(v.co[i] for v in o.data.vertices) for i in range(3)]
print("weapon", C["name"], "tris", sum(len(p.vertices) - 2 for p in o.data.polygons), "min", [round(v, 3) for v in lo], "max", [round(v, 3) for v in hi])
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=C["out"], export_format='GLB', use_selection=True, export_animations=False,
    export_image_format='WEBP', export_image_quality=88)
