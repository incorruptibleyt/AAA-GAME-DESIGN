# blender -b -P tools/blender/foe_eyes.py -- rigged.glb diffuse.png zlo zhi hue_lo hue_hi : find the glowing eyes from the front, print UV spots (1024 grid)
# (the eye spots go into polish.json "spots" for polish_tex.py; Weave wave 1, Dec 2026)
import bpy, sys, numpy as np, colorsys
from mathutils import Vector
from mathutils.geometry import barycentric_transform
a=sys.argv[sys.argv.index("--")+1:]; glb,tex=a[0],a[1]; zlo,zhi,hl,hh=map(float,a[2:6])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
o=[o for o in bpy.data.objects if o.type=='MESH' and o.name!='Icosphere'][0]
o.modifiers.clear(); dgx=bpy.context.evaluated_depsgraph_get()
img=bpy.data.images.load(tex); W,H=img.size; px=np.array(img.pixels[:]).reshape(H,W,4)
me=o.data; uvl=me.uv_layers.active.data
dg=bpy.context.evaluated_depsgraph_get()
M=o.matrix_world; Mi=M.inverted()
hits=[]
XM=float(a[6]) if len(a)>6 else 0.35
for x in np.arange(-XM,XM,0.006):
    for z in np.arange(zlo,zhi,0.006):
        ok,loc,nor,fi=o.ray_cast(Mi@Vector((x,-3,z)),(Mi.to_3x3()@Vector((0,1,0))).normalized(),depsgraph=dgx)
        if not ok: continue
        p=me.polygons[fi]; vs=[me.vertices[i].co for i in p.vertices]; uvs=[Vector((*uvl[li].uv,0)) for li in p.loop_indices]
        uv=barycentric_transform(loc,vs[0],vs[1],vs[2],uvs[0],uvs[1],uvs[2])
        u,v=uv.x%1,uv.y%1; c=px[int(v*(H-1)),int(u*(W-1)),:3]
        h,s,val=colorsys.rgb_to_hsv(*c)
        hue_ok=(hl<=h*360<=hh) if hl<=hh else (h*360>=hl or h*360<=hh)
        score=s*val if hue_ok else 0
        hits.append((x,z,u,v,score,c))
hits.sort(key=lambda t:-t[4])
for side in (1,-1):
    best=[t for t in hits if t[0]*side>0.02][:12]
    if not best: print("NONE",side); continue
    x=np.mean([t[0] for t in best]); z=np.mean([t[1] for t in best]); u=np.median([t[2] for t in best]); v=np.median([t[3] for t in best])
    c=np.mean([t[5] for t in best],0)
    print("EYE side %d x %.3f z %.3f  spot [%d, %d] score %.2f col #%02x%02x%02x"%(side,x,z,u*1024,(1-v)*1024,best[0][4],*(np.clip(c*255,0,255).astype(int))))
