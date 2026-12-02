"""Finds a sculpt's painted eyes (bright yellow in its diffuse texture) in mesh space. Usage: python3 eye_spots.py NAME..."""
import json,struct,sys,numpy as np
from PIL import Image
G='/tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad/game/art/original/foes/'
for n in sys.argv[1:]:
    b=open(G+n+'.glb','rb').read(); L=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+L]); bin0=20+L+8
    def acc(i):
        a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]; off=bin0+bv.get('byteOffset',0)+a.get('byteOffset',0)
        comp={'VEC3':3,'VEC2':2,'SCALAR':1,'VEC4':4}[a['type']]; dt={5126:np.float32,5125:np.uint32,5123:np.uint16,5121:np.uint8}[a['componentType']]
        return np.frombuffer(b,dt,a['count']*comp,off).reshape(a['count'],comp) if comp>1 else np.frombuffer(b,dt,a['count'],off)
    p=j['meshes'][0]['primitives'][0]; P=acc(p['attributes']['POSITION']); UV=acc(p['attributes']['TEXCOORD_0']).astype(float); I=acc(p['indices']).reshape(-1,3)
    g=np.asarray(Image.open(G+f'{n}_{n}_diffuse.webp').convert('RGB')).astype(float)/255; H,W,_=g.shape
    import os
    yel=((g[...,1]>0.9)&(g[...,2]>0.65)&(g[...,0]<0.55)) if os.environ.get('TEAL') else ((g[...,0]>0.85)&(g[...,1]>0.78)&(g[...,2]<0.6))
    ys,xs=np.where(yel)
    A=UV[I[:,0]];B=UV[I[:,1]];C=UV[I[:,2]]; v0=B-A; v1=C-A
    d00=(v0*v0).sum(1); d01=(v0*v1).sum(1); d11=(v1*v1).sum(1); den=d00*d11-d01*d01; den[den==0]=1e-12
    pts=[]
    for y,x in list(zip(ys,xs))[::3]:
        v2=np.array([x/W,y/H])-A; d20=(v2*v0).sum(1); d21=(v2*v1).sum(1)
        bb=(d11*d20-d01*d21)/den; cc=(d00*d21-d01*d20)/den; aa=1-bb-cc
        ok=np.where((aa>=-1e-5)&(bb>=-1e-5)&(cc>=-1e-5))[0]
        for t in ok: pts.append(P[I[t,0]]*aa[t]+P[I[t,1]]*bb[t]+P[I[t,2]]*cc[t])
    pts=np.array(pts); top=pts[pts[:,1]>P[:,1].max()*0.5]
    if os.environ.get("DUMP"): np.save("/tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad/eyepts.npy", top)
    out=[]
    for s in (top[:,0]<0, top[:,0]>=0):
        q=top[s]
        if len(q)<5: continue
        c=q.mean(0); r=np.percentile(np.hypot(q[:,0]-c[0],q[:,1]-c[1]),90)
        out.append((round(float(c[0]),3),round(float(c[1]),3),round(float(q[:,2].max()),3),round(float(r),3)))
    print(n,len(yel.nonzero()[0]),len(top),out)
