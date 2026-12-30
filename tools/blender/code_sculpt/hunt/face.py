# the Bone Stag's badge (art/ui/bosses/BoneStag.png): its head and antlers, three quarters
import bpy,math
from mathutils import Vector,Matrix
bpy.ops.wm.open_mainfile(filepath='/home/user/s/hunt/out/stag.blend')
S=bpy.context.scene; D=bpy.data
for o in list(D.objects):
    if o.type!='MESH' or o.name not in('SBody','SNeck','SHead','SJaw','SAnt'): o.hide_render=True
def put(o,l,k,r=(0,0,0),sx=1): o.location=l; o.scale=(k*sx,k,k); o.rotation_euler=r
H=Vector((0,-1.02,2.12)); K=1.15
o=D.objects; put(o['SBody'],(0,0,0),1); put(o['SNeck'],(0,-.62,1.50),1); put(o['SHead'],H,K); put(o['SJaw'],H+K*Vector((0,-.06,-.02)),K,(.25,0,0)); put(o['SAnt'],H+K*Vector((.127,.022,.29)),K)
b=o['SAnt'].copy(); S.collection.objects.link(b); put(b,H+K*Vector((-.127,.022,.29)),K,sx=-1)
cam=D.objects.new('C',D.cameras.new('C')); S.collection.objects.link(cam); S.camera=cam
cam.location=(-1.7,-6.4,3.0); cam.rotation_euler=(Vector((.06,-1.10,2.60))-cam.location).to_track_quat('-Z','Y').to_euler(); cam.data.lens=104
for l,e,c,s in (((-2.6,-4.4,4.4),330,(.9,1,.95),1.2),((2.8,-2.4,3.0),190,(.25,1,.62),.8),((0,1.8,4.4),320,(.35,1,.75),1.0)):
    L=D.lights.new('l','AREA'); L.energy=e; L.color=c; L.size=s; q=D.objects.new('l',L); S.collection.objects.link(q); q.location=l; q.rotation_euler=(Vector((0,-1,2.4))-Vector(l)).to_track_quat('-Z','Y').to_euler()
w=D.worlds.new('w'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.10,.2,.18,1); w.node_tree.nodes['Background'].inputs[1].default_value=.8
S.render.engine='CYCLES'; S.cycles.samples=40; S.cycles.use_denoising=True; S.render.film_transparent=True; S.render.resolution_x=S.render.resolution_y=640; S.view_settings.view_transform='Standard'
S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.render.filepath='/tmp/sface.png'; bpy.ops.render.render(write_still=True)
