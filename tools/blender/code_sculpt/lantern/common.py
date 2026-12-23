from build import *
from PIL import Image, ImageDraw
PI=np.pi
[bpy.data.objects.remove(o) for o in list(bpy.data.objects)]
def cyl(p,c,r,h,rd=.008,R=None,ax=2):
    q=loc(p,c,R); o=[i for i in range(3) if i!=ax]; d=np.stack([np.sqrt(q[...,o[0]]**2+q[...,o[1]]**2)-r+rd,abs(q[...,ax])-h+rd],-1)
    return ln(np.maximum(d,0))+np.minimum(d.max(-1),0)-rd
def torus(p,c,r,t,R=None,ax=1):
    q=loc(p,c,R); o=[i for i in range(3) if i!=ax]; a=np.sqrt(q[...,o[0]]**2+q[...,o[1]]**2)-r; return np.sqrt(a*a+q[...,ax]**2)-t
def un(ds,k=0.0):
    d=ds[0]
    for e in ds[1:]: d=U(d,e,k)
    return d
def near(p,c,h,f,pad=.05):
    """f only where the point is near the box c,h: far points get the box's own distance."""
    b=box(p,c,tuple(x+.0 for x in h),.001); m=b<pad; d=b+pad*.5
    if m.any(): d=d.copy(); d[m]=f(p[m])
    return d
def blade(p,c,L,w,R,guard=.075,t=.012):
    """a sword: point along local -z, hilt up; c = the guard's middle. returns blade, hilt."""
    q=loc(p,c,R); x,y,z=q.T; ww=w*np.clip((z+L)/(w*2.2),0,1)
    b=np.maximum(np.maximum(abs(x)/1.0-ww,abs(y)+abs(x)*.28-t),np.maximum(z-.0,-z-L))*.8
    h=un([box(q,(0,0,.008),(guard,.018,.014),.008),cap(q,(0,0,.01),(0,0,.1),.014),sph(q,(0,0,.122),.024)],.006)
    return b,h
def planks(u,n,off=0): i=np.floor(u*n+off); f=u*n+off-i; return i,np.minimum(f,1-f)/n
def hsh(i,s=0.): return np.modf(np.abs(np.sin(i*12.9898+s*78.233)*43758.5453))[0].astype(np.float32)
def wood(p,ax,base,dark,f=9.,s=0.):
    st=[1.,1.,1.]; st[ax]=.07; g=fbm(p*V(*st),f*7,s,3); r=np.sin((fbm(p*V(*st),f*1.6,s+5,2)*9)*2*PI)*.5+.5
    return mix(mix(dark,base,sm(.25,.7,g)),base*1.22,.35*r*sm(.4,.7,g))
def light(P,N,ls,amb):
    """painted light for rooms that shine by themselves"""
    L=np.zeros((len(P),3),np.float32)+V(*amb)
    for at,col,e,rg in ls:
        d=V(*at)-P; r=ln(d); w=np.clip((N*d).sum(-1)/np.maximum(r,1e-4)*.8+.2,0,1); L+=(w*e/(1+(r/rg)**2))[:,None]*V(*col)
    return L
def finish(parts,tex,name,out,groups,edges=.75):
    """bake + paint; groups: glb name -> (list of parts, glow?)"""
    lo,maps,nrm=make(parts,tex); files=paint(parts,maps,tex,nrm,name,out,edges); m=material(list(lo.values()),files,name)
    bpy.ops.wm.save_as_mainfile(filepath=f'{out}/{name}.blend')
    print('TRIS',{n:len(o.data.polygons) for n,o in lo.items()},sum(len(o.data.polygons) for o in lo.values()),flush=True); return lo,files
def export(objs,path):
    sel(objs,objs[0]); bpy.ops.export_scene.gltf(filepath=path,use_selection=True,export_format='GLB',export_materials='NONE',export_tangents=True,export_yup=True,export_animations=False); print('EXPORTED',path,os.path.getsize(path),flush=True)

def bmesh_(c,h,R=None,bev=0.0):
    """a box as (v,t); bev > 0 cuts its edges (chamfer) so they catch the light"""
    import bmesh
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=2.0)
    for v in bm.verts: v.co=(v.co[0]*h[0],v.co[1]*h[1],v.co[2]*h[2])
    if bev>0: bmesh.ops.bevel(bm,geom=bm.edges[:]+bm.verts[:],offset=bev,segments=1,affect='EDGES',profile=.5)
    return _out(bm,c,R)
def cmesh_(c,r,h,n=16,ax=2,r2=None,R=None,cap=True):
    import bmesh
    bm=bmesh.new(); bmesh.ops.create_cone(bm,cap_ends=cap,segments=n,radius1=r,radius2=r if r2 is None else r2,depth=2*h)
    if ax==1: 
        for v in bm.verts: v.co=(v.co[0],-v.co[2],v.co[1])
    if ax==0:
        for v in bm.verts: v.co=(v.co[2],v.co[1],-v.co[0])
    return _out(bm,c,R)
def _out(bm,c,R):
    import bmesh
    bmesh.ops.triangulate(bm,faces=bm.faces[:]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]); bm.verts.ensure_lookup_table(); bm.verts.index_update()
    v=np.array([x.co[:] for x in bm.verts],np.float32); t=np.array([[q.index for q in f.verts] for f in bm.faces],np.int32); bm.free()
    if R is not None: v=v@np.asarray(R).T
    return v+V(*c),t
def join_(ms):
    vs,ts,n=[],[],0
    for v,t in ms: vs.append(v); ts.append(t+n); n+=len(v)
    return np.concatenate(vs),np.concatenate(ts)
def noback(m,ymax=.5):
    """drops the faces nobody sees: the ones turned away (+y)"""
    v,t=m; a=v[t]; n=np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]); n/=np.maximum(ln(n)[:,None],1e-9); t=t[n[:,1]<ymax]; u,i=np.unique(t,return_inverse=True); return v[u],i.reshape(-1,3).astype(np.int32)

def samp(im,u,v): h,w=im.shape[:2]; i=np.clip(((1-v)*h).astype(int),0,h-1); j=np.clip((u*w).astype(int),0,w-1); return im[i,j]
