# Hero portrait (art/ui/heroes/<id>.png, 600x600, transparent) of a sculpted hero on a pedestal.
# python hero_portrait.py -- <KayKit glb> <sculpt glb> <out.png> <prefix> <hide,list> <r,g,b ring> [keep_cape 0/1] [azimuth 22] [ortho 3.4] [centre z 1.2]
# Version 700 pictures: RING_E=0.8 TOP_E=0.05, azimuth 22, ortho 3.4, centre z 1.2, cape off for the Barbarian.
# The game crops the head from these with HeroBadge.HEAD / RaceScreen.HEAD (0.29, 0.19, 0.42, 0.42).
import bpy, sys, math
from mathutils import Vector
A=sys.argv[sys.argv.index("--")+1:]
SRC,GLB,OUT,PRE=A[0],A[1],A[2],A[3]; HIDE=A[4].split(",") if A[4] else []; RING=[float(x) for x in A[5].split(",")]
CAPE=A[6]=="1" if len(A)>6 else True; AZ=float(A[7]) if len(A)>7 else 22
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
src=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]; src.name="SRC"
body=[PRE+p for p in ("Body","ArmLeft","ArmRight","LegLeft","LegRight","Head","Head_Hooded","Helmet","Hat")]
for o in list(bpy.data.objects):
    if o.type!='MESH': continue
    n=o.name.split(".")[0]
    if n in body or n in HIDE or (n.endswith("_Cape") and not CAPE):
        bpy.data.objects.remove(o)
# WEAPON_GLB=<game weapon glb> WEAPON_PARTS=1H_Sword:1H_Sword,...: the sculpted weapon
# (tools/blender/weapon_fit.py) put into the KayKit weapon parts, as HeroSculpt.WEAPONS does
_wg=__import__("os").environ.get("WEAPON_GLB","")
if _wg:
    _before=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=_wg)
    _new=[o for o in bpy.data.objects if o not in _before]
    _wm={o.name.split(".")[0]:o for o in _new if o.type=='MESH'}
    for _pair in __import__("os").environ.get("WEAPON_PARTS","").split(","):
        _d,_s=_pair.split(":")
        for o in bpy.data.objects:
            if o.type=='MESH' and o not in _new and o.name.split(".")[0]==_d and _s in _wm:
                o.data=_wm[_s].data
    for o in _new:
        bpy.data.objects.remove(o)
bpy.ops.import_scene.gltf(filepath=GLB)
# HELM_TEX=<png>: swap the sculpted helmet's colour map (the game paints the Knight's helmet blued steel)
_ht=__import__("os").environ.get("HELM_TEX","")
if _ht:
    _im=bpy.data.images.load(_ht)
    for o in bpy.data.objects:
        if o.type=='MESH' and o.name.split(".")[0]==PRE+"Helmet":  # the KayKit helmet was removed above, so this is the sculpt
            for ms in o.material_slots:
                if ms.material and ms.material.use_nodes:
                    for nd in ms.material.node_tree.nodes:
                        if nd.type=='TEX_IMAGE': nd.image=_im
dst=[o for o in bpy.data.objects if o.type=='ARMATURE' and o!=src][0]
for pb in dst.pose.bones:
    if pb.name in src.pose.bones:
        c=pb.constraints.new('COPY_TRANSFORMS'); c.target=src; c.subtarget=pb.name
ac=bpy.data.actions.get("Idle") or [a for a in bpy.data.actions if a.name.startswith("Idle")][0]
src.animation_data_create(); src.animation_data.action=ac
sc=bpy.context.scene; fr=ac.frame_range; sc.frame_set(int(fr[0]+(fr[1]-fr[0])*0.3))
# pedestal: dark drum with a glowing ring of the hero's colour
bpy.ops.mesh.primitive_cylinder_add(radius=1.05, depth=0.5, location=(0,0,-0.25), vertices=96)
ped=bpy.context.object; m=bpy.data.materials.new("ped"); m.use_nodes=True
b=m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value=(0.03,0.027,0.03,1); b.inputs["Roughness"].default_value=0.75
ped.data.materials.append(m)
bpy.ops.mesh.primitive_torus_add(major_radius=0.93, minor_radius=0.06, location=(0,0,0.005), major_segments=128)
ring=bpy.context.object; rm=bpy.data.materials.new("ring"); rm.use_nodes=True
LIN=tuple(x**2.2 for x in RING)
rb=rm.node_tree.nodes["Principled BSDF"]; rb.inputs["Base Color"].default_value=(*LIN,1)
rb.inputs["Emission Color"].default_value=(*LIN,1); rb.inputs["Emission Strength"].default_value=float(__import__("os").environ.get("RING_E","1.4"))
ring.data.materials.append(rm)
bpy.ops.mesh.primitive_cylinder_add(radius=0.9, depth=0.01, location=(0,0,0.001), vertices=96)
top=bpy.context.object; tm=bpy.data.materials.new("top"); tm.use_nodes=True
tb=tm.node_tree.nodes["Principled BSDF"]; tb.inputs["Base Color"].default_value=(0.03,0.028,0.03,1); tb.inputs["Roughness"].default_value=0.85
tb.inputs["Emission Color"].default_value=(*LIN,1); tb.inputs["Emission Strength"].default_value=float(__import__("os").environ.get("TOP_E","0.12"))
top.data.materials.append(tm)
sc.render.engine='CYCLES'; sc.cycles.samples=48; sc.cycles.use_denoising=True
sc.render.threads_mode='FIXED'; sc.render.threads=1
sc.render.resolution_x=600; sc.render.resolution_y=600; sc.render.film_transparent=True
sc.view_settings.view_transform='Khronos PBR Neutral'
w=bpy.data.worlds.new("w"); sc.world=w; w.use_nodes=True; w.node_tree.nodes["Background"].inputs[0].default_value=(0.35,0.35,0.38,1)
c=Vector((0,0,float(A[9]) if len(A)>9 else 1.15))
def light(loc,e,col,size=2):
    ld=bpy.data.lights.new("l",'AREA'); ld.energy=e; ld.color=col; ld.size=size
    lo=bpy.data.objects.new("l",ld); sc.collection.objects.link(lo); lo.location=loc
    lo.rotation_euler=(c-Vector(loc)).to_track_quat('-Z','Y').to_euler()
light((-2.5,-3,4),800,(1,0.94,0.86)); light((3,-1.5,2),260,(0.8,0.85,1)); light((0.5,3,3.5),700,(*[0.6+0.4*x for x in RING],),1.5)
cam=bpy.data.objects.new("c",bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera=cam
cam.data.type='ORTHO'; cam.data.ortho_scale=float(A[8]) if len(A)>8 else 3.0
a=math.radians(AZ)
cam.location=c+Vector((math.sin(a),-math.cos(a),0.42))*8; cam.rotation_euler=(c-cam.location).to_track_quat('-Z','Y').to_euler()
from bpy_extras.object_utils import world_to_camera_view
bpy.context.view_layer.update()
hb=dst.pose.bones["head"]; hp=dst.matrix_world@hb.head
for dz in (0.0,0.35,0.8):
    v=world_to_camera_view(sc,cam,hp+Vector((0,0,dz))); print("HEADPROJ dz=%.2f u=%.3f v=%.3f"%(dz,v.x,1-v.y))
sc.render.filepath=OUT; bpy.ops.render.render(write_still=True)
print("PORTRAITDONE")
