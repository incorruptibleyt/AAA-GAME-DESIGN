# Rig the Rodin AI King onto the KayKit Skeleton_Warrior armature.
import bpy, sys, math, numpy as np
from mathutils import Vector, Matrix
ARGS=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
OUT=ARGS[0] if ARGS else "king_ai.glb"
TRIS=int(ARGS[1]) if len(ARGS)>1 else 12000
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath="/home/user/AAA-GAME-DESIGN/art/kaykit/characters/Skeleton_Warrior.glb")
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
for o in list(bpy.data.objects):
    if o.type=='MESH': bpy.data.objects.remove(o)
arm.animation_data.action=None
for pb in arm.pose.bones: pb.matrix_basis=Matrix()
bpy.ops.import_scene.gltf(filepath="../ai/rodin.glb")
ai=bpy.data.objects["model"]; ai.name="KingAI"
# fit: feet to 0, scale so the chin meets the KayKit jaw line
S=1.55
me=ai.data
co=np.array([v.co[:] for v in me.vertices])
co=(co - [0,0,co[:,2].min()])*S
co[:,0]-= (co[:,0].max()+co[:,0].min())/2
# polish: a smaller crown so the face shows from the game's high camera
f=np.clip((co[:,2]-1.95)/0.30,0,1); f=f*f*(3-2*f)
co[:,0]*=1-0.12*f; co[:,1]=(co[:,1]+0.03)*(1-0.12*f)-0.03
hi=co[:,2]>2.0; co[hi,2]=2.0+(co[hi,2]-2.0)*(1-0.2*f[hi])
for v,c in zip(me.vertices,co): v.co=c
me.update()
# decimate
tris=sum(len(p.vertices)-2 for p in me.polygons)
d=ai.modifiers.new("dec",'DECIMATE'); d.ratio=min(1.0,TRIS/tris)
bpy.context.view_layer.objects.active=ai; ai.select_set(True)
bpy.ops.object.modifier_apply(modifier="dec")
print("TRIS", sum(len(p.vertices)-2 for p in ai.data.polygons))
bpy.ops.wm.save_as_mainfile(filepath=OUT.replace('.glb','.blend'))
# paint out the invented red dot on the back of the skull
mat=ai.data.materials[0]
img=[n for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image and 'ase' in (n.inputs[0].links[0].from_node.name if False else 'base')]
img=[n.image for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image]
for i in img: print("IMG",i.name,i.size[:],i.colorspace_settings.name)
tex=[i for i in img if i.colorspace_settings.name=='sRGB'][0]
W,H=tex.size; px=np.array(tex.pixels[:]).reshape(H,W,4)
uvl=ai.data.uv_layers.active.data
mask=np.zeros((H,W),bool)
for p in ai.data.polygons:
    c=p.center
    if p.normal.y>0.35 and 1.35<c.z<2.05 and abs(c.x)<0.45:
        uv=np.array([uvl[li].uv[:] for li in p.loop_indices])*[W,H]
        x0,y0=np.floor(uv.min(0)).astype(int); x1,y1=np.ceil(uv.max(0)).astype(int)
        mask[max(y0,0):y1+1,max(x0,0):x1+1]=True
r,g,b=px[...,0],px[...,1],px[...,2]
red=mask&(r>0.35)&(r>g*1.8)&(r>b*1.8)
for _ in range(4):
    d=red.copy(); d[1:]|=red[:-1]; d[:-1]|=red[1:]; d[:,1:]|=red[:,:-1]; d[:,:-1]|=red[:,1:]
    red=d&mask&(r>g*1.15)
keep=mask&~red
print("RED px",red.sum(),"skull px",keep.sum())
if True:
    rgb=px[...,:3].copy(); bl=rgb.copy()
    for ax in (0,1):
        acc=np.zeros_like(bl)
        for k in range(-3,4): acc+=np.roll(bl,k,axis=ax)
        bl=acc/7
    px[...,:3]=np.clip(rgb+0.7*(rgb-bl),0,1)
    px[...,:3]=np.clip((px[...,:3]-0.5)*1.08+0.5,0,1)
if red.sum():
    med=np.median(px[keep][:,:3],axis=0); print("MED",med)
    px[red,:3]=med
    tex.pixels=px.ravel().tolist(); tex.update(); tex.filepath_raw='//tex_diffuse.png'; tex.file_format='PNG'; tex.save()
    nrm=[i for i in img if 'normal' in i.name][0]; npx=np.array(nrm.pixels[:]).reshape(H,W,4)
    npx[red,:3]=(0.5,0.5,1.0); nrm.pixels=npx.ravel().tolist(); nrm.update(); nrm.filepath_raw='//tex_normal.png'; nrm.file_format='PNG'; nrm.save()
# pose arms down to the fists with a 2-bone IK
bpy.ops.object.select_all(action='DESELECT')
bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='POSE')
tg={}
for side,sx in (("l",1),("r",-1)):
    e=bpy.data.objects.new("t"+side,None); bpy.context.scene.collection.objects.link(e); e.location=(0.40*sx,-0.30,0.70)
    p=bpy.data.objects.new("p"+side,None); bpy.context.scene.collection.objects.link(p); p.location=(0.75*sx,0.45,0.95)
    c=arm.pose.bones["lowerarm."+side].constraints.new('IK'); c.target=e; c.pole_target=p; c.chain_count=2; c.pole_angle=0
    tg[side]=c
bpy.context.view_layer.update()
saved={}
for side in "lr":
    for b in ("upperarm.","lowerarm."):
        saved[b+side]=arm.pose.bones[b+side].matrix.copy()
for side in "lr":
    lb=arm.pose.bones["lowerarm."+side]; lb.constraints.remove(lb.constraints[0])
bpy.context.view_layer.update()
for side in "lr":
    for b in ("upperarm.","lowerarm."):
        arm.pose.bones[b+side].matrix=saved[b+side]; bpy.context.view_layer.update()
for side in "lr":
    for b in ("upperarm.","lowerarm."):
        pb=arm.pose.bones[b+side]; print("POSE",pb.name,[round(x,3) for x in pb.head],[round(x,3) for x in pb.tail])
bpy.ops.object.mode_set(mode='OBJECT')
# store pose-space deform matrices S_i = pose @ rest^-1 (armature space)
Smat={pb.name: pb.matrix @ pb.bone.matrix_local.inverted() for pb in arm.pose.bones}
# B = posed copy with pose applied as rest, used for heat weights
armB=arm.copy(); armB.data=arm.data.copy(); bpy.context.scene.collection.objects.link(armB)
bpy.context.view_layer.objects.active=armB; bpy.ops.object.mode_set(mode='POSE')
bpy.ops.pose.select_all(action='SELECT'); bpy.ops.pose.armature_apply(selected=False)
bpy.ops.object.mode_set(mode='OBJECT')
DEF=["hips","spine","chest","head","upperarm.l","lowerarm.l","wrist.l","hand.l","upperarm.r","lowerarm.r","wrist.r","hand.r",
     "upperleg.l","lowerleg.l","foot.l","toes.l","upperleg.r","lowerleg.r","foot.r","toes.r"]
for b in armB.data.bones: b.use_deform = b.name in DEF
bpy.ops.object.select_all(action='DESELECT'); ai.select_set(True); armB.select_set(True); bpy.context.view_layer.objects.active=armB
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
groups={g.index:g.name for g in ai.vertex_groups}
empty=sum(1 for v in ai.data.vertices if not v.groups)
print("HEAT groups",len(groups),"unweighted",empty)
# cape / back plank and pauldron tips stay with the chest; crown and above-jaw stay with head
me=ai.data
def setw(v,wd):
    for g in list(v.groups): ai.vertex_groups[g.group].remove([v.index])
    for n,w in wd.items(): ai.vertex_groups.get(n) or ai.vertex_groups.new(name=n); ai.vertex_groups[n].add([v.index],w,'REPLACE')
for v in me.vertices:
    x,y,z=v.co
    if z>1.30: setw(v,{"head":1.0})
    elif not v.groups: setw(v,{"chest":1.0})
    elif y>0.22 and z<1.05: setw(v,{"spine":0.5,"chest":0.5})   # cape behind the body
    elif y>0.10 and z<1.36 and abs(x)<0.46: setw(v,{"chest":1.0})   # top of the cape across the back
# polish: velvet cap inside the crown (from above it was a dark hollow), gold orb on top, ember eyes
def mat(name,col,rough,metal=0.0,em=None):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value=(*col,1); b.inputs["Roughness"].default_value=rough; b.inputs["Metallic"].default_value=metal
    if em: b.inputs["Emission Color"].default_value=(*em,1); b.inputs["Emission Strength"].default_value=4.0
    return m
parts=[]
bpy.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=16,radius=1,location=(0,-0.03,2.08)); cap=bpy.context.object
cap.scale=(0.44,0.41,0.26); cap.data.materials.append(mat("kp_velvet",(0.40,0.02,0.055),0.8)); parts.append(cap)
bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=8,radius=0.065,location=(0,-0.03,2.36)); orb=bpy.context.object
orb.data.materials.append(mat("kp_gold",(1.0,0.72,0.25),0.3,0.3)); parts.append(orb)
bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=0.022,depth=0.13,location=(0,-0.03,2.46)); cr=bpy.context.object
cr.data.materials.append(orb.data.materials[0]); parts.append(cr)
bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=0.022,depth=0.11,location=(0,-0.03,2.47),rotation=(0,math.pi/2,0)); cr2=bpy.context.object
cr2.data.materials.append(orb.data.materials[0]); parts.append(cr2)
em=mat("kp_eye",(1.0,0.4,0.15),0.4,em=(1.0,0.35,0.1))
for sx in (-1,1):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=8,radius=0.05,location=(0.19*sx,-0.135,1.638)); e=bpy.context.object
    e.scale=(1,0.6,0.85); e.data.materials.append(em); parts.append(e)
for p in parts:
    bpy.context.view_layer.objects.active=p; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    g=p.vertex_groups.new(name="head"); g.add(list(range(len(p.data.vertices))),1.0,'REPLACE')
bpy.ops.object.select_all(action='DESELECT')
for p in parts: p.select_set(True)
ai.select_set(True); bpy.context.view_layer.objects.active=ai; bpy.ops.object.join()
me=ai.data
# normalise
for v in me.vertices:
    t=sum(g.weight for g in v.groups)
    if t>0:
        for g in v.groups: g.weight/=t
# keep the A pose as this mesh's rest: the game's animations set absolute bone poses
bpy.data.objects.remove(arm); armB.name="Rig"; armB.data.name="Rig"
armB.animation_data_clear()
for n in ("tl","tr","pl","pr"): bpy.data.objects.remove(bpy.data.objects[n])

for o in list(bpy.data.objects):
    if o.type=='MESH' and o!=ai: bpy.data.objects.remove(o)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_animations=False, export_image_format='WEBP', export_image_quality=88)
print("DONE")
