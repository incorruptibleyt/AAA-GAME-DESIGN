# Crypt King hands + jaw (art list from the 567 review): edit the shipped king_ai.glb in place.
# Run: python king_hands_jaw.py -- <king_ai.glb from before v571> <out.glb> [jaw line z]
import bpy,bmesh,sys,math,numpy as np
from mathutils import Vector,Matrix
A=sys.argv[sys.argv.index("--")+1:]
SRC,OUT=A[0],A[1]
JAWZ=float(A[2]) if len(A)>2 else 1.465
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
ai=bpy.data.objects["KingAI"]; rig=bpy.data.objects["Rig"]; me=ai.data
VG=ai.vertex_groups
def g(n): return VG.get(n) or VG.new(name=n)
def setw(idx,wd):
    for gg in list(me.vertices[idx].groups): VG[gg.group].remove([idx])
    for n,w in wd.items(): g(n).add([idx],w,'REPLACE')
def topname(v):
    return VG[max(v.groups,key=lambda q:q.weight).group].name if v.groups else "-"
# 1. pauldrons: smooth chest -> upper arm blend (no more chest/arm patches that tear)
np_=0
for v in me.vertices:
    x,y,z=v.co
    if ((0.84<z<1.34 and abs(x)>0.13) or (0.70<z<=0.84 and abs(x)>0.42)) and topname(v)!="head":
        side="l" if x>0 else "r"
        t=min(max((abs(x)-0.18)/0.45,0),1); t=t*t*(3-2*t); t=0.08+0.22*t
        setw(v.index,{"chest":1-t,"upperarm."+side:t}); np_+=1
print("PAULDRON verts",np_)
# 2. hand balls out (gauntlets replace them)
bm=bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
dl=bm.verts.layers.deform.active
names={gg.index:gg.name for gg in VG}
ball={"l":[],"r":[]}; kill=[]
for v in bm.verts:
    d=v[dl]
    if not d: continue
    gi,w=max(d.items(),key=lambda kv:kv[1]); n=names[gi]
    if (n.startswith("wrist.") or n.startswith("hand.")) and v.co.z<0.80:
        ball[n[-1]].append(v.co.copy()); kill.append(v)
cen={s:sum(ball[s],Vector())/max(len(ball[s]),1) for s in "lr"}
print("BALL",{s:(len(ball[s]),[round(c,3) for c in cen[s]]) for s in "lr"})
bmesh.ops.delete(bm,geom=kill,context='VERTS')
# 3. jaw: faces under the teeth line at the front, ripped free from the skull
bm.faces.ensure_lookup_table()
jawf=set()
for f in bm.faces:
    c=f.calc_center_median()
    if 1.31<c.z<JAWZ and c.y<-0.17 and abs(c.x)<0.36:
        d=f.verts[0][dl]
        if d and names[max(d.items(),key=lambda kv:kv[1])[0]]=="head": jawf.add(f)
edges=[e for e in bm.edges if len(e.link_faces)==2 and ((e.link_faces[0] in jawf)!=(e.link_faces[1] in jawf))]
bmesh.ops.split_edges(bm,edges=edges)
jv=set(v for f in jawf for v in f.verts)
print("JAW faces",len(jawf),"verts",len(jv),"cut edges",len(edges))
jz=[v.co.z for v in jv]; jy=[v.co.y for v in jv]
print("JAW z",min(jz),max(jz),"y",min(jy),max(jy))
jawidx=[v.index for v in jv] if False else None
for v in bm.verts: v.select=False
for v in jv: v.select=True
bm.to_mesh(me); bm.free()
jsel=[v.index for v in me.vertices if v.select]
for i in jsel: setw(i,{"jaw":1.0})
# 4. new parts
def mat(name,col,rough,metal=0.0,em=None):
    m=bpy.data.materials.get(name)
    if m: return m
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value=(*col,1); b.inputs["Roughness"].default_value=rough; b.inputs["Metallic"].default_value=metal
    if em: b.inputs["Emission Color"].default_value=(*em,1); b.inputs["Emission Strength"].default_value=2.0
    return m
GOLD=bpy.data.materials.get("kp_gold") or mat("kp_gold",(1.0,0.72,0.25),0.3,0.3)
IRON=mat("kp_iron",(0.16,0.14,0.19),0.35,0.2)
MOUTH=mat("kp_mouth",(0.06,0.0,0.01),0.9,em=(0.5,0.08,0.02))
parts=[]
def finish(o,m,group,M=None,bevel=0.0):
    if bevel:
        b=o.modifiers.new("b",'BEVEL'); b.width=bevel; b.segments=3; b.limit_method='NONE'
        bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier="b")
    o.data.materials.clear(); o.data.materials.append(m)
    if M is not None: o.matrix_world=M@o.matrix_world
    bpy.context.view_layer.objects.active=o; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    for p in o.data.polygons: p.use_smooth=True
    gg=o.vertex_groups.new(name=group); gg.add(list(range(len(o.data.vertices))),1.0,'REPLACE'); parts.append(o)
# mouth: a dark glowing hollow inside the skull, seen when the jaw drops
jy0=min(jy) if jy else -0.45
bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,radius=1,location=(0,jy0+0.14,JAWZ-0.01)); o=bpy.context.object
o.scale=(0.24,0.13,0.07); finish(o,MOUTH,"head")
# gauntlets
B=rig.data.bones
for s,sx in (("l",1),("r",-1)):
    H=rig.matrix_world@B["hand."+s].head_local; T=rig.matrix_world@B["hand."+s].tail_local
    u=(T-H).normalized(); f=Vector((0,-1,0)); f=(f-u*f.dot(u)).normalized(); side=u.cross(f).normalized()
    if side.x*sx<0: side=-side          # side points away from the body
    C=cen[s] if ball[s] else H
    K=1.3; M=Matrix(((side.x*K,f.x*K,u.x*K,C.x),(side.y*K,f.y*K,u.y*K,C.y),(side.z*K,f.z*K,u.z*K,C.z),(0,0,0,1)))
    # flared cuff over the wrist + gold rim
    bpy.ops.mesh.primitive_cone_add(vertices=16,radius1=0.072,radius2=0.112,depth=0.11,location=(0,0,-0.10)); o=bpy.context.object
    finish(o,IRON,"wrist."+s,M)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.112,minor_radius=0.016,major_segments=20,minor_segments=6,location=(0,0,-0.045)); o=bpy.context.object
    finish(o,GOLD,"hand."+s,M)
    # back of the hand: a rounded plate
    bpy.ops.mesh.primitive_cube_add(size=1,location=(0,-0.005,0.02)); o=bpy.context.object; o.scale=(0.19,0.15,0.11)
    finish(o,IRON,"hand."+s,M,bevel=0.035)
    # four curled fingers (two segments each) with gold knuckle studs
    for i in range(4):
        x=-0.066+0.044*i
        bpy.ops.mesh.primitive_cube_add(size=1,location=(x,0.035,0.098)); o=bpy.context.object; o.scale=(0.040,0.075,0.055)
        o.rotation_euler=(math.radians(-25),0,0); finish(o,IRON,"hand."+s,M,bevel=0.016)
        bpy.ops.mesh.primitive_cube_add(size=1,location=(x,0.078,0.062)); o=bpy.context.object; o.scale=(0.038,0.045,0.06)
        o.rotation_euler=(math.radians(30),0,0); finish(o,IRON,"hand."+s,M,bevel=0.014)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=10,ring_count=6,radius=0.017,location=(x,0.012,0.135)); o=bpy.context.object
        finish(o,GOLD,"hand."+s,M)
    # thumb across the front, on the inner side
    bpy.ops.mesh.primitive_cube_add(size=1,location=(-0.085,0.07,0.02)); o=bpy.context.object; o.scale=(0.045,0.05,0.085)
    o.rotation_euler=(0,math.radians(25),0); finish(o,IRON,"hand."+s,M,bevel=0.018)
    # gold crest plate on the back of the hand
    bpy.ops.mesh.primitive_cube_add(size=1,location=(0,-0.085,0.02)); o=bpy.context.object; o.scale=(0.09,0.02,0.08)
    finish(o,GOLD,"hand."+s,M,bevel=0.008)
bpy.ops.object.select_all(action='DESELECT')
for p in parts: p.select_set(True)
ai.select_set(True); bpy.context.view_layer.objects.active=ai; bpy.ops.object.join()
# 5. the jaw bone (child of head; hinge just behind the cheek bones)
bpy.ops.object.select_all(action='DESELECT'); rig.select_set(True); bpy.context.view_layer.objects.active=rig
bpy.ops.object.mode_set(mode='EDIT')
eb=rig.data.edit_bones.new("jaw"); eb.head=(0,-0.02,JAWZ+0.02); eb.tail=(0,-0.32,JAWZ+0.02); eb.roll=0; eb.parent=rig.data.edit_bones["head"]; eb.use_deform=True
bpy.ops.object.mode_set(mode='OBJECT')
for v in me.vertices:
    t=sum(q.weight for q in v.groups)
    if t>0:
        for q in v.groups: q.weight/=t
print("UNWEIGHTED",sum(1 for v in ai.data.vertices if not v.groups),"verts",len(ai.data.vertices))
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_animations=False, export_image_format='WEBP', export_image_quality=88)
print("DONE")
