import bpy, sys
exec(open("poses.py").read().split("arm=[o")[0].replace("bpy.ops.import_scene.gltf(filepath=GLB)","bpy.ops.import_scene.gltf(filepath='/home/user/AAA-GAME-DESIGN/art/kaykit/characters/Skeleton_Warrior.glb')"))
src=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]; src.name="SRC"
for o in list(bpy.data.objects):
    if o.type=='MESH': bpy.data.objects.remove(o)
bpy.ops.import_scene.gltf(filepath=GLB)
dst=[o for o in bpy.data.objects if o.type=='ARMATURE' and o!=src][0]
for pb in dst.pose.bones:
    c=pb.constraints.new('COPY_TRANSFORMS'); c.target=src; c.subtarget=pb.name
arm=src
exec("sc=bpy.context.scene"+open("poses.py").read().split("sc=bpy.context.scene",1)[1])
