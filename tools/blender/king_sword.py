# The Skeleton King's phase-2 sword (Dec 17 2026 remake): the Rodin sculpt decimated, stood point up
# (+Y in Godot), its crossguard at the origin and guard-to-point 1.0 long, so the fan can size it.
# Run: python king_sword.py -- <rodin sword.glb> <out.glb> [guard fraction from the pommel] [tris]
import bpy,sys,numpy as np
A=sys.argv[sys.argv.index("--")+1:]
SRC,OUT=A[0],A[1]; GF=float(A[2]) if len(A)>2 else 0.35; TRIS=int(A[3]) if len(A)>3 else 3000
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
o=[x for x in bpy.data.objects if x.type=='MESH'][0]
bpy.context.view_layer.objects.active=o; o.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
for x in list(bpy.data.objects):
    if x!=o: bpy.data.objects.remove(x)
o.parent=None
me=o.data
tris=sum(len(p.vertices)-2 for p in me.polygons)
d=o.modifiers.new("dec",'DECIMATE'); d.ratio=min(1.0,TRIS/tris); bpy.ops.object.modifier_apply(modifier="dec")
P=np.array([v.co[:] for v in me.vertices]); z0,z1=P[:,2].min(),P[:,2].max()
gz=z0+GF*(z1-z0); s=1.0/(z1-gz)
cx=(P[:,0].max()+P[:,0].min())/2; cy=(P[:,1].max()+P[:,1].min())/2
for v in me.vertices: v.co=((v.co.x-cx)*s,(v.co.y-cy)*s,(v.co.z-gz)*s)
me.update()
print("TRIS",sum(len(p.vertices)-2 for p in me.polygons),"pommel",-(gz-z0)*s)
o.name="KingSword"
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_image_format='WEBP', export_image_quality=88)
print("DONE")
