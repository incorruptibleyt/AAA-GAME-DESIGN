import sys; from build import *
f,pre=sys.argv[1:3]; bpy.ops.wm.open_mainfile(filepath=f)
for o in bpy.data.objects: o.hide_render=False
import json
for i,v in enumerate(json.loads(sys.argv[3])): shot(f'{pre}{i}.png',v[0],v[1],v[2],v[3],(v[5],v[6]),v[4],12)
