import bpy, sys, math
from mathutils import Vector
A=sys.argv[sys.argv.index("--")+1:]
GLB=A[0]; OUT=A[1]; ACTS=A[2].split(",")
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=GLB)
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.cycles.use_denoising=True
sc.render.resolution_x=420; sc.render.resolution_y=520
sc.view_settings.view_transform='Khronos PBR Neutral'
w=bpy.data.worlds.new("w"); sc.world=w; w.use_nodes=True; w.node_tree.nodes["Background"].inputs[0].default_value=(0.25,0.25,0.27,1)
c=Vector((0,0,1.25))
def light(loc,e,col):
    ld=bpy.data.lights.new("l",'AREA'); ld.energy=e; ld.color=col; ld.size=2
    lo=bpy.data.objects.new("l",ld); sc.collection.objects.link(lo); lo.location=loc
    lo.rotation_euler=(c-Vector(loc)).to_track_quat('-Z','Y').to_euler()
light((-2,-3,4),700,(1,0.9,0.8)); light((3,-1,2),250,(0.7,0.7,1)); light((0,3,3),400,(1,0.8,0.7))
cam=bpy.data.objects.new("c",bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera=cam
cam.data.lens=50
ang=math.radians(float(A[3]) if len(A)>3 else 25)
cam.location=c+Vector((math.sin(ang)*-1,-math.cos(ang),0.25))*7.2; cam.rotation_euler=(c-cam.location).to_track_quat('-Z','Y').to_euler()
for a in ACTS:
    name,_,f=a.partition("@")
    act=bpy.data.actions.get(name)
    if not act: print("NOACT",name); continue
    arm.animation_data.action=act
    fr=act.frame_range; t=float(f) if f else 0.5
    sc.frame_set(int(fr[0]+(fr[1]-fr[0])*t))
    sc.render.filepath=f"{OUT}_{name}_{int(t*100)}.png"; bpy.ops.render.render(write_still=True)
