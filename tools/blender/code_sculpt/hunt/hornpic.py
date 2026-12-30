# the horn in the fight's ring (art/ui/hunt_horn.png)
import bpy
from mathutils import Vector
bpy.ops.wm.open_mainfile(filepath='/home/user/s/hunt/out/pack.blend'); S=bpy.context.scene; D=bpy.data
for o in list(D.objects):
    if o.type!='MESH' or o.name!='Horn': o.hide_render=True
h=D.objects['Horn']; h.location=(0,0,0); h.rotation_euler=(0,-.18,.0)
cam=D.objects.new('C',D.cameras.new('C')); S.collection.objects.link(cam); S.camera=cam; cam.location=(.5,-6,1.6); cam.rotation_euler=(Vector((.06,0,.05))-cam.location).to_track_quat('-Z','Y').to_euler(); cam.data.lens=118
for l,e,c,s in (((-2.6,-4.4,4.4),420,(1,.96,.88),1.2),((2.8,-2.4,1.0),160,(.35,1,.75),.8),((0,2.5,4.4),320,(.5,1,.8),1.0)):
    L=D.lights.new('l','AREA'); L.energy=e; L.color=c; L.size=s; q=D.objects.new('l',L); S.collection.objects.link(q); q.location=l; q.rotation_euler=(-Vector(l)).to_track_quat('-Z','Y').to_euler()
w=D.worlds.new('w'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.2,.24,.22,1); w.node_tree.nodes['Background'].inputs[1].default_value=.9
S.render.engine='CYCLES'; S.cycles.samples=40; S.cycles.use_denoising=True; S.render.film_transparent=True; S.render.resolution_x=S.render.resolution_y=512; S.view_settings.view_transform='Standard'
S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.render.filepath='/tmp/hornpic.png'; bpy.ops.render.render(write_still=True)
from PIL import Image,ImageFilter
im=Image.open('/tmp/hornpic.png').convert('RGBA'); al=im.getchannel('A'); ink=al.filter(ImageFilter.MaxFilter(15)).filter(ImageFilter.GaussianBlur(1.5)); o=Image.new('RGBA',im.size,(0,0,0,0)); o.paste((10,14,14,255),(0,0),ink); o.alpha_composite(im); o.resize((128,128),Image.LANCZOS).save('/tmp/hunt_horn.png')
