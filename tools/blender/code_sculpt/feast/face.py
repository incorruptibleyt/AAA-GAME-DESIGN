import bpy,math
from mathutils import Vector
bpy.ops.wm.open_mainfile(filepath='/home/user/s/feast/out/glutton.blend')
S=bpy.context.scene; D=bpy.data
for o in list(D.objects):
    if o.type!='MESH' or o.name not in('GHead','GJaw','GBody','GBelly','GArmR','GArmL'): o.hide_render=True
P={'GHead':((0,-.10,1.50),1.12,(0,0,0)),'GJaw':((0,-.167,1.645),1.12,(.42,0,0)),'GBody':((0,0,0),1,(0,0,0)),'GBelly':((0,-.12,.93),1,(0,0,0)),'GArmR':((-.74,-.02,1.38),1,(-1.2,0,0)),'GArmL':((.74,-.02,1.38),1,(-1.15,0,0))}
for n,(l,k,r) in P.items():
    o=D.objects[n]; o.location=l; o.scale=(k,)*3; o.rotation_euler=r
cam=D.objects.new('C',D.cameras.new('C')); S.collection.objects.link(cam); S.camera=cam
cam.location=(-.9,-3.6,2.55); cam.rotation_euler=(Vector((.02,-.1,1.86))-cam.location).to_track_quat('-Z','Y').to_euler(); cam.data.lens=66
for l,e,c,s in (((-2.4,-3.2,3.6),260,(1,.86,.68),1.2),((2.6,-1.2,2.6),130,(1,.45,.2),.8),((0,2.4,3.4),220,(1,.62,.3),1.0)):
    L=D.lights.new('l','AREA'); L.energy=e; L.color=c; L.size=s; o=D.objects.new('l',L); S.collection.objects.link(o); o.location=l; o.rotation_euler=(Vector((0,0,1.6))-Vector(l)).to_track_quat('-Z','Y').to_euler()
w=D.worlds.new('w'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.25,.14,.14,1); w.node_tree.nodes['Background'].inputs[1].default_value=.8
S.render.engine='CYCLES'; S.cycles.samples=48; S.cycles.use_denoising=True; S.render.film_transparent=True; S.render.resolution_x=S.render.resolution_y=768; S.view_settings.view_transform='Standard'
S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.render.filepath='/tmp/gface.png'; bpy.ops.render.render(write_still=True)
