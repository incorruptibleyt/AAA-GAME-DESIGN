# The Skeleton King's jaw on any rigged King sculpt (Dec 17 2026 remake): cuts the faces under the
# teeth line at the front of the skull free, gives them a "jaw" bone (child of "head") and puts a
# dark glowing mouth behind them, so KingJaw can open it on roars and swings.
# Run: python king_jaw.py -- <rigged.glb> <out.glb> <teeth line z> <chin z> [front y] [half width]
import bpy,bmesh,sys
A=sys.argv[sys.argv.index("--")+1:]
SRC,OUT,JAWZ,CHIN=A[0],A[1],float(A[2]),float(A[3])
FY=float(A[4]) if len(A)>4 else -0.12; HW=float(A[5]) if len(A)>5 else 0.22
MD=float(A[6]) if len(A)>6 else 0.13; MW=float(A[7]) if len(A)>7 else 0.85   # mouth depth behind the jaw front, width share
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
rig=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
ai=max([o for o in bpy.data.objects if o.type=='MESH'],key=lambda o:len(o.data.vertices)); me=ai.data
VG=ai.vertex_groups
def g(n): return VG.get(n) or VG.new(name=n)
bm=bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); bm.faces.ensure_lookup_table()
dl=bm.verts.layers.deform.active; names={q.index:q.name for q in VG}
M=ai.matrix_world
jawf=set()
for f in bm.faces:
    c=M@f.calc_center_median()
    if CHIN<c.z<JAWZ and c.y<FY and abs(c.x)<HW:
        d=f.verts[0][dl]
        if d and names[max(d.items(),key=lambda kv:kv[1])[0]]=="head": jawf.add(f)
edges=[e for e in bm.edges if len(e.link_faces)==2 and ((e.link_faces[0] in jawf)!=(e.link_faces[1] in jawf))]
bmesh.ops.split_edges(bm,edges=edges)
jv=set(v for f in jawf for v in f.verts)
for v in bm.verts: v.select=v in jv
print("JAW faces",len(jawf),"verts",len(jv),"cut",len(edges))
ys=[(M@v.co).y for v in jv] or [FY]
bm.to_mesh(me); bm.free()
for v in me.vertices:
    if v.select:
        for q in list(v.groups): VG[q.group].remove([v.index])
        g("jaw").add([v.index],1.0,'REPLACE')
mo=bpy.data.materials.new("kp_mouth"); mo.use_nodes=True; b=mo.node_tree.nodes["Principled BSDF"]
b.inputs["Base Color"].default_value=(0.06,0,0.01,1); b.inputs["Roughness"].default_value=0.9
b.inputs["Emission Color"].default_value=(0.5,0.08,0.02,1); b.inputs["Emission Strength"].default_value=0.35
bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,radius=1,location=(0,min(ys)+MD,JAWZ-0.02)); o=bpy.context.object
o.scale=(HW*MW,0.08,0.05); bpy.ops.object.transform_apply(scale=True)
o.data.materials.append(mo); o.vertex_groups.new(name="head").add(list(range(len(o.data.vertices))),1.0,'REPLACE')
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); ai.select_set(True); bpy.context.view_layer.objects.active=ai; bpy.ops.object.join()
bpy.ops.object.select_all(action='DESELECT'); rig.select_set(True); bpy.context.view_layer.objects.active=rig
bpy.ops.object.mode_set(mode='EDIT')
eb=rig.data.edit_bones.new("jaw"); eb.head=(0,-0.02,JAWZ+0.02); eb.tail=(0,-0.32,JAWZ+0.02); eb.roll=0; eb.parent=rig.data.edit_bones["head"]; eb.use_deform=True
bpy.ops.object.mode_set(mode='OBJECT')
ai.name="KingAI"; rig.name="Rig"
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_animations=False, export_image_format='WEBP', export_image_quality=88)
print("DONE")
