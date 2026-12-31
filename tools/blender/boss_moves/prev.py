import bpy, sys, math
p, outp = sys.argv[-2:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=p)
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
act=arm.animation_data.action if arm.animation_data else None
acts=[a.name for a in bpy.data.actions]; print("actions",acts)
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=6; sc.world=bpy.data.worlds.new('w'); sc.world.color=(0.6,0.6,0.6); bpy.ops.object.light_add(type='SUN',rotation=(0.6,0.3,0.4)); bpy.context.object.data.energy=4; sc.render.resolution_x=sc.render.resolution_y=300

cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam
cam.location=(0,-4.2,1.1); cam.rotation_euler=(math.radians(86),0,0); cam.data.lens=50
f0,f1=[int(x) for x in act.frame_range]
import os; os.makedirs(outp,exist_ok=True)
for i,f in enumerate(range(f0,f1+1,max(1,(f1-f0)//7))):
    sc.frame_set(f); sc.render.filepath=f"{outp}/{i:02d}.png"; bpy.ops.render.render(write_still=True)
print("frames",f0,f1)
