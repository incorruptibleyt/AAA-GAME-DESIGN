# Rig an image-to-3D (Rodin) sculpt onto a KayKit skeleton armature (art overhaul).
# python rig_foe.py -- config.json      (see tools/blender/foes/*.json)
# The sculpt keeps its own rest pose (arms posed by IK to where the sculpt's hands are);
# the game's KayKit animations set absolute bone poses, so the rest pose does not matter.
import bpy, sys, json, math, numpy as np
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
ai=[o for o in bpy.data.objects if o.type=='MESH'][0]; ai.name=C.get("name","FoeAI")
for o in list(bpy.data.objects):
    if o not in (ai,arm): bpy.data.objects.remove(o)
me=ai.data
co=np.array([v.co[:] for v in me.vertices])
co=(co-[0,0,C.get("zmin",co[:,2].min())])*C["scale"]
if C.get("turn"):   # the sculpt faced the wrong way (Rodin turned a 3/4 input round)
    co[:,0]*=-1; co[:,1]*=-1
co[:,0]-=(co[:,0].max()+co[:,0].min())/2+C.get("dx",0)
co[:,1]-=C.get("dy",0)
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
tris=sum(len(p.vertices)-2 for p in me.polygons)
d=ai.modifiers.new("dec",'DECIMATE'); d.ratio=min(1.0,TRIS/tris)
bpy.context.view_layer.objects.active=ai; ai.select_set(True); bpy.ops.object.modifier_apply(modifier="dec")
print("TRIS", sum(len(p.vertices)-2 for p in ai.data.polygons))
# sharpen the soft AI texture a little
mat=ai.data.materials[0]
img=[n.image for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image]
tex=[i for i in img if i.colorspace_settings.name=='sRGB'][0]
W,H=tex.size; px=np.array(tex.pixels[:]).reshape(H,W,4)
rgb=px[...,:3].copy(); bl=rgb.copy()
for ax in (0,1):
    acc=np.zeros_like(bl)
    for k in range(-3,4): acc+=np.roll(bl,k,axis=ax)
    bl=acc/7
px[...,:3]=np.clip(rgb+C.get("sharpen",0.7)*(rgb-bl),0,1)
px[...,:3]=np.clip((px[...,:3]-0.5)*C.get("contrast",1.08)+0.5,0,1)
for hmin,hmax,nh,sm in C.get("recolor",[]):
    import colorsys
    r,g,b=px[...,0],px[...,1],px[...,2]
    mx=np.max(px[...,:3],axis=2); mn=np.min(px[...,:3],axis=2); d=mx-mn+1e-6
    h=np.where(mx==r,((g-b)/d)%6,np.where(mx==g,(b-r)/d+2,(r-g)/d+4))/6.0
    s_=np.where(mx>0,d/(mx+1e-6),0)
    sel=(((h>=hmin)&(h<=hmax)) if hmin<=hmax else ((h>=hmin)|(h<=hmax)))&(s_>0.12)
    print("RECOLOR",hmin,hmax,sel.sum())
    hh=np.full_like(h,nh); ss=np.clip(s_*sm,0,1); vv=mx
    i=np.floor(hh*6).astype(int)%6; f=hh*6-np.floor(hh*6)
    p=vv*(1-ss); q=vv*(1-f*ss); t=vv*(1-(1-f)*ss)
    rgb=np.stack([np.choose(i,[vv,q,p,p,t,vv]),np.choose(i,[t,vv,vv,q,p,p]),np.choose(i,[p,p,t,vv,vv,q])],-1)
    px[sel,:3]=rgb[sel]
tex.pixels=px.ravel().tolist(); tex.update(); tex.filepath_raw='//%s_diffuse.png'%ai.name; tex.file_format='PNG'; tex.save()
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
# "fallback": "nearest" (the vertices bone heat left unweighted) or "nearest_all" (every vertex):
# weights from the two nearest deforming bones (Weave wave 2: bone heat failed on most of
# Krampus's fur shells, and the rest fell to the chest, so his legs and arms never moved).
FB=C.get("fallback")
if FB in ("nearest","nearest_all"):
    M=armB.matrix_world
    segs=[(b.name,np.array((M@b.head_local)[:]),np.array((M@b.tail_local)[:])) for b in armB.data.bones if b.use_deform]
    P=np.array([v.co[:] for v in me.vertices]); D=np.zeros((len(P),len(segs)))
    for k,(n,a,b) in enumerate(segs):
        ab=b-a; t=np.clip(((P-a)@ab)/max(ab@ab,1e-9),0,1); D[:,k]=np.linalg.norm(P-(a+t[:,None]*ab),axis=1)
    pw=C.get("nearest_power",4); fixed=0
    for i,v in enumerate(me.vertices):
        if v.groups and FB=="nearest": continue
        o=np.argsort(D[i])[:2]; w=1/(D[i][o]+0.03)**pw; w/=w.sum()
        setw(v,{segs[o[j]][0]:float(w[j]) for j in range(2)}); fixed+=1
    print("NEAREST",fixed,"of",len(P))
# rules: [[python condition on x,y,z,  {bone: weight}], ...]; first match wins
rules=C.get("rules",[])+[["True",None]]
for v in me.vertices:
    x,y,z=v.co
    for cond,wd in rules:
        if eval(cond):
            if wd: setw(v,wd)
            elif not v.groups: setw(v,{"chest":1.0})
            break
IR=C.get("island_rules")   # [[condition on a whole piece's centre x,y,z, {bone: weight}]]: one bone for the whole
if IR:                     # piece (the z cut of "rules" split the Forgemaster's clock gear between head and chest)
    P=np.array([v.co[:] for v in me.vertices]); n=0
    for ix in _islands(me):
        x,y,z=P[ix].mean(0)
        for cond,wd in IR:
            if eval(cond):
                for i in ix:
                    v=me.vertices[i]
                    for g in list(v.groups): ai.vertex_groups[g.group].remove([i])
                    setw(v,wd)
                n+=len(ix); break
    print("ISLAND_RULES",n)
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
AI_=C.get("arm_islands")   # {"x":0.5,"zmax":1.15}: loose bits round the hands (fingers, chain links) that
if AI_:                    # the heat weights tied to a leg, foot or the chest float off the hand in play: give
    from mathutils import kdtree   # them the weights of the nearest vertex that follows that arm alone
    import bmesh
    gname={g.index:g.name for g in ai.vertex_groups}
    def _side_arm(n,s): return n.split(".")[0] in ("upperarm","lowerarm","wrist","hand") and n.endswith("."+s)
    bm=bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); seen=set(); isl=[]
    for v0 in bm.verts:
        if v0.index in seen: continue
        st=[v0]; I=[]; seen.add(v0.index)
        while st:
            v=st.pop(); I.append(v.index)
            for e in v.link_edges:
                w=e.other_vert(v)
                if w.index not in seen: seen.add(w.index); st.append(w)
        isl.append(I)
    bm.free()
    def _off(i,s):
        t=sum(g.weight for g in me.vertices[i].groups) or 1.0
        return sum(g.weight for g in me.vertices[i].groups if not _side_arm(gname[g.group],s))/t
    for s,sx in (("l",1),("r",-1)):
        good=[v.index for v in me.vertices if v.co.x*sx>AI_.get("x",0.5)-0.15 and v.groups and _off(v.index,s)<0.02]
        kd=kdtree.KDTree(len(good))
        for k,i in enumerate(good): kd.insert(me.vertices[i].co,k)
        kd.balance(); fixed=0
        for I in isl:
            c=sum((me.vertices[i].co for i in I),Vector())/len(I)
            if c.x*sx<AI_.get("x",0.5) or c.z>AI_.get("zmax",1.15): continue
            if sum(_off(i,s) for i in I)/len(I)<0.01: continue
            Is=set(I)
            for i in I:
                for co,k,d in kd.find_n(me.vertices[i].co,8):
                    j=good[k]
                    if j in Is: continue
                    setw(me.vertices[i],{gname[g.group]:g.weight for g in me.vertices[j].groups}); break
            fixed+=1
        print("ARM_ISLANDS",s,fixed)
for v in me.vertices:
    t=sum(g.weight for g in v.groups)
    if t>0:
        for g in v.groups: g.weight/=t
bpy.data.objects.remove(arm); armB.name="Rig"; armB.data.name="Rig"; armB.animation_data_clear()
for o in list(bpy.data.objects):
    if o not in (ai,armB): bpy.data.objects.remove(o)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_animations=False, export_image_format='WEBP', export_image_quality=88)
print("DONE")
