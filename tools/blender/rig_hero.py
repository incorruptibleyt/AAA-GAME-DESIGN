# Rig an image-to-3D (Rodin) HERO sculpt onto the KayKit hero rig (fix 4 of the v686 review).
# python rig_hero.py -- config.json      (see tools/blender/heroes/*.json)
# Like rig_foe.py, plus: the sculpt's proportions are mapped onto the KayKit hero's (the chin
# to the KayKit chin, the head grown to the KayKit head), and the result is split into the
# KayKit part names (<Hero>_Body, <Hero>_Head) so the game's look code still finds them.
# "probe": true only prints landmarks (height, chin guess, hands) and stops.
# The sculpt keeps its own rest pose (arms posed by IK to where the sculpt's hands are);
# the game's KayKit animations set absolute bone poses, so the rest pose does not matter.
import bpy, sys, os, json, math, numpy as np
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import sculpt_tex
from mathutils import Vector, Matrix
C=json.load(open(sys.argv[sys.argv.index("--")+1]))
OUT=C["out"]; TRIS=C.get("tris",12000)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath="/home/user/AAA-GAME-DESIGN/art/kaykit/characters/%s.glb"%C["kaykit"])
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
for o in list(bpy.data.objects):
    if o.type!='ARMATURE': bpy.data.objects.remove(o)
if arm.animation_data: arm.animation_data.action=None
for pb in arm.pose.bones: pb.matrix_basis=Matrix()
bpy.ops.import_scene.gltf(filepath=C["src"])
ai=[o for o in bpy.data.objects if o.type=='MESH'][0]; ai.name=C.get("name","HeroAI")
for o in list(bpy.data.objects):
    if o not in (ai,arm): bpy.data.objects.remove(o)
me=ai.data
co=np.array([v.co[:] for v in me.vertices])
co=co-[0,0,C.get("zmin",co[:,2].min())]
H=co[:,2].max()
if C.get("turn"):   # the sculpt faced the wrong way (Rodin turned a 3/4 input round)
    co[:,0]*=-1; co[:,1]*=-1
co[:,0]-=(co[:,0].max()+co[:,0].min())/2+C.get("dx",0)
co[:,1]-=(co[:,1].max()+co[:,1].min())/2+C.get("dy",0)
if C.get("probe"):
    for f in np.linspace(0.3,0.75,19):
        band=co[np.abs(co[:,2]-f*H)<0.01*H]
        if len(band): print("PROBE z=%.3f width=%.3f depth=%.3f"%(f,band[:,0].max()-band[:,0].min(),band[:,1].max()-band[:,1].min()))
    for sx in (1,-1):
        side=co[co[:,0]*sx>0]; i=np.argmax(side[:,0]*sx); print("HAND",sx,np.round(side[i]/H,3))
    print("H",H); sys.exit(0)
# KayKit hero: chin 1.216, head top 2.315 (head 1.1 tall), the body below the chin.
CHIN_K=1.216
chin=C["chin"]*H
sb=CHIN_K/chin                      # the body, scaled so the chin lands on the KayKit chin
sh=sb*C.get("head_boost",1.0)       # the head, grown towards the KayKit's big head
band=C.get("blend",0.04)*H
yc=float(np.median(co[np.abs(co[:,2]-chin)<0.02*H][:,1])) if np.any(np.abs(co[:,2]-chin)<0.02*H) else 0.0
t=np.clip((co[:,2]-(chin-band))/(2*band),0,1); t=t*t*(3-2*t)
s=sb+(sh-sb)*t
out=co.copy()
out[:,0]=co[:,0]*s
out[:,1]=yc*sb+(co[:,1]-yc)*s
zb=co[:,2]*sb; zh=CHIN_K+(co[:,2]-chin)*sh
out[:,2]=np.where(co[:,2]<chin-band,zb,np.where(co[:,2]>chin+band,zh,zb+(zh-zb)*t))
co=out*C.get("scale",1.0)
print("REMAP sb=%.3f sh=%.3f top=%.3f"%(sb,sh,co[:,2].max()))
for v,c in zip(me.vertices,co): v.co=c
me.update()
def _islands(me):
    import bmesh
    bm=bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); seen=set(); out=[]
    for v0 in bm.verts:
        if v0.index in seen: continue
        st=[v0]; isl=[]; seen.add(v0.index)
        while st:
            v=st.pop(); isl.append(v.index)
            for e in v.link_edges:
                w=e.other_vert(v)
                if w.index not in seen: seen.add(w.index); st.append(w)
        out.append(isl)
    bm.free(); return out
if C.get("shift_islands") or C.get("rotate_islands") or C.get("list_islands") or C.get("set_islands_y") or C.get("delete_islands"):
    isl=_islands(me); P=np.array([v.co[:] for v in me.vertices])
    for ix in sorted(isl,key=len,reverse=True)[:40]:
        c=P[ix].mean(0); lo=P[ix].min(0); hi=P[ix].max(0)
        print("ISLAND",len(ix),"c",np.round(c,2),"lo",np.round(lo,2),"hi",np.round(hi,2))
    if C.get("delete_islands"):   # whole pieces whose centre matches (a prop lying apart)
        import bmesh
        kill=set()
        for ix in isl:
            x,y,z=P[ix].mean(0)
            if eval(C["delete_islands"]): kill.update(ix)
        bm=bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
        bmesh.ops.delete(bm,geom=[bm.verts[i] for i in kill],context='VERTS'); bm.to_mesh(me); bm.free(); me.update()
        print("DELETE_ISLANDS",len(kill))
        isl=_islands(me); P=np.array([v.co[:] for v in me.vertices])
    for cond,ty in C.get("set_islands_y",[]):   # move whole pieces to depth ty (Rodin's floating layers)
        n=0
        for ix in isl:
            x,y,z=P[ix].mean(0)
            if eval(cond):
                d=ty-y
                for i in ix: me.vertices[i].co.y+=d
                n+=len(ix)
        print("SETY",cond,n)
    for cond,dx,dy,dz in C.get("shift_islands",[]):
        n=0
        for ix in isl:
            x,y,z=P[ix].mean(0)
            if eval(cond):
                for i in ix: me.vertices[i].co+=__import__("mathutils").Vector((dx,dy,dz))
                n+=len(ix)
        print("SHIFT",cond,n)
    for cond,py,pz,deg in C.get("rotate_islands",[]):   # swing whole pieces round the x axis at (py,pz)
        a=math.radians(deg); ca,sa=math.cos(a),math.sin(a); n=0
        for ix in isl:
            x,y,z=P[ix].mean(0)
            if eval(cond):
                for i in ix:
                    v=me.vertices[i].co; dy,dz=v.y-py,v.z-pz
                    v.y=py+dy*ca-dz*sa; v.z=pz+dy*sa+dz*ca
                n+=len(ix)
        print("ROTATE",cond,n)
    me.update()
if C.get("delete"):
    import bmesh
    bm=bmesh.new(); bm.from_mesh(me)
    kill=[v for v in bm.verts if eval(C["delete"],{},{"x":v.co.x,"y":v.co.y,"z":v.co.z})]
    print("DELETE",len(kill)); bmesh.ops.delete(bm,geom=kill,context='VERTS'); bm.to_mesh(me); bm.free(); me.update()
sculpt_tex.weld(me,C.get("weld",1e-4))
tris=sum(len(p.vertices)-2 for p in me.polygons)
d=ai.modifiers.new("dec",'DECIMATE'); d.ratio=min(1.0,TRIS/tris)
bpy.context.view_layer.objects.active=ai; ai.select_set(True); bpy.ops.object.modifier_apply(modifier="dec")
print("TRIS", sum(len(p.vertices)-2 for p in ai.data.polygons))
if C.get("solidify"):   # (Dec 9) open one-sided sheets (Trellis robes): give them a back side,
    # or the screen-space outline hull drew the whole sheet in ink when seen from behind
    so=ai.modifiers.new("sol",'SOLIDIFY'); so.thickness=C["solidify"]; so.offset=-1.0; so.use_even_offset=False; so.use_quality_normals=True; so.thickness_clamp=C.get("solid_clamp",0.0); so.use_rim=True
    bpy.context.view_layer.objects.active=ai; ai.select_set(True); bpy.ops.object.modifier_apply(modifier="sol")
    print("SOLID", sum(len(p.vertices)-2 for p in ai.data.polygons))
sculpt_tex.clean(ai.data.materials[0],C,ai.name)
# arms to the sculpt's hands
bpy.ops.object.select_all(action='DESELECT')
bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='POSE')
for side,sx in (("l",1),("r",-1)):
    h=C.get("hand_"+side)
    if not h: continue
    e=bpy.data.objects.new("t"+side,None); bpy.context.scene.collection.objects.link(e); e.location=h
    pl=C.get("pole_"+side,[0.75*sx,0.45,0.95])
    p=bpy.data.objects.new("p"+side,None); bpy.context.scene.collection.objects.link(p); p.location=pl
    c=arm.pose.bones["lowerarm."+side].constraints.new('IK'); c.target=e; c.pole_target=p; c.chain_count=2; c.pole_angle=math.radians(C.get('pole_angle_'+side,180 if side=='l' else 0))
bpy.context.view_layer.update()
saved={n:arm.pose.bones[n].matrix.copy() for n in ("upperarm.l","lowerarm.l","upperarm.r","lowerarm.r")}
for side in "lr":
    lb=arm.pose.bones["lowerarm."+side]
    for c in list(lb.constraints): lb.constraints.remove(c)
bpy.context.view_layer.update()
for n in ("upperarm.l","lowerarm.l","upperarm.r","lowerarm.r"):
    arm.pose.bones[n].matrix=saved[n]; bpy.context.view_layer.update()
for n in ("upperarm.l","lowerarm.l","upperarm.r","lowerarm.r"):
    pb=arm.pose.bones[n]; print("POSE",n,[round(x,3) for x in pb.head],[round(x,3) for x in pb.tail])
bpy.ops.object.mode_set(mode='OBJECT')
armB=arm.copy(); armB.data=arm.data.copy(); bpy.context.scene.collection.objects.link(armB)
bpy.context.view_layer.objects.active=armB; bpy.ops.object.mode_set(mode='POSE')
bpy.ops.pose.select_all(action='SELECT'); bpy.ops.pose.armature_apply(selected=False)
bpy.ops.object.mode_set(mode='OBJECT')
DEF=["hips","spine","chest","head","upperarm.l","lowerarm.l","wrist.l","hand.l","upperarm.r","lowerarm.r","wrist.r","hand.r",
     "upperleg.l","lowerleg.l","foot.l","toes.l","upperleg.r","lowerleg.r","foot.r","toes.r"]
for b in armB.data.bones: b.use_deform = b.name in DEF
bpy.ops.object.select_all(action='DESELECT'); ai.select_set(True); armB.select_set(True); bpy.context.view_layer.objects.active=armB
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
print("HEAT unweighted",sum(1 for v in ai.data.vertices if not v.groups))
def setw(v,wd):
    for g in list(v.groups): ai.vertex_groups[g.group].remove([v.index])
    for n,w in wd.items(): (ai.vertex_groups.get(n) or ai.vertex_groups.new(name=n)).add([v.index],w,'REPLACE')
# rules: [[python condition on x,y,z,  {bone: weight}], ...]; first match wins
rules=C.get("rules",[])+[["True",None]]
for v in me.vertices:
    x,y,z=v.co
    for cond,wd in rules:
        if eval(cond):
            if wd: setw(v,wd)
            elif not v.groups: setw(v,{"chest":1.0})
            break
DA=C.get("damp_arms",0.0)
if DA>0:
    armset={g.index for g in ai.vertex_groups if g.name.split(".")[0] in ("upperarm","lowerarm","wrist","hand")}
    chest=(ai.vertex_groups.get("chest") or ai.vertex_groups.new(name="chest"))
    for v in me.vertices:
        aw=sum(g.weight for g in v.groups if g.group in armset)
        if aw>0:
            for g in v.groups:
                if g.group in armset: g.weight*=(1-DA)
            chest.add([v.index],aw*DA,'ADD')
for v in me.vertices:
    t=sum(g.weight for g in v.groups)
    if t>0:
        for g in v.groups: g.weight/=t
bpy.data.objects.remove(arm); armB.name="Rig"; armB.data.name="Rig"; armB.animation_data_clear()
HP=C.get("head_part")
if HP:
    hg=ai.vertex_groups.get("head"); hw=np.zeros(len(me.vertices))
    for v in me.vertices:
        for g in v.groups:
            if hg and g.group==hg.index: hw[v.index]=g.weight
    bpy.ops.object.select_all(action='DESELECT'); ai.select_set(True); bpy.context.view_layer.objects.active=ai
    bpy.context.tool_settings.mesh_select_mode=(False,False,True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='DESELECT'); bpy.ops.object.mode_set(mode='OBJECT')
    n=0
    for p in me.polygons:
        p.select=float(np.mean([hw[i] for i in p.vertices]))>=C.get("head_w",0.5); n+=p.select
    print("HEAD faces",n,"of",len(me.polygons))
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.separate(type='SELECTED'); bpy.ops.object.mode_set(mode='OBJECT')
    head=[o for o in bpy.data.objects if o.type=='MESH' and o!=ai][0]
    head.name=HP; head.data.name=HP
    ai.name=C["body_part"]; ai.data.name=C["body_part"]
    if C.get("drop_head"):   # (an outfit file: only the body is worn, the hero keeps their own head)
        bpy.data.objects.remove(head)
for o in list(bpy.data.objects):
    if o.type not in ('MESH','ARMATURE'): bpy.data.objects.remove(o)
if C.get("save_blend"):   # kept for hat_fit.py, which adds the hat on the head bone
    bpy.ops.wm.save_as_mainfile(filepath=C["save_blend"])
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_animations=False, export_image_format='WEBP', export_image_quality=88)
print("DONE")
