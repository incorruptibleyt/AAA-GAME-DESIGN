"""Whole costumes for the five heroes, sculpted in code on their shared KayKit skeleton: cloth, scales, locks of fur,
skin weights worked out from which piece a point belongs to. Front -y, z up, metres; +x is the hero's left."""
from comps import *
import sys, build, os
_ao=build.ao; _cur=[None]; _grad=build.grad
def alone(): build.paint.__globals__['ao']=lambda fs,P,N,ds=(.02,.05,.1,.18,.3):_ao([_cur[0]],P,N,ds)
def _g(f,P,e=.003): _cur[0]=f; return _grad(f,P,e)
build.paint.__globals__['grad']=_g
# ---- the skeleton at rest
SH,EL,WR,HD=(.212,0,1.107),(.374,.001,.927),(.548,0,.734),(.640,.005,.640)
HP,KN,AN,TO=(.171,0,.519),(.171,-.008,.292),(.171,.019,.145),(.171,-.15,.05)
def seg(p,a,b):
    a,b=V(*a),V(*b); ab=b-a; return ((p-a)@ab)/(ab@ab)
def axis(p,A,B):
    """s = metres along A to B, r = metres off it, a = angle round it (0 faces the front)"""
    A,B=V(*A),V(*B); d=B-A; L=np.linalg.norm(d); d=d/L; q=p-A; s=q@d; o=q-s[:,None]*d
    f=V(0,-1,0); f=f-d*(f@d); f/=np.linalg.norm(f); e=np.cross(d,f); return s,ln(o),np.arctan2(o@e,o@f)
def ramp(stops,x):
    """colours along x: [(x0,hex),...]"""
    k=np.repeat(rgb(stops[0][1])[None],len(x),0)
    for (a,_),(b,h) in zip(stops[:-1],stops[1:]): k=mix(k,rgb(h),sm(a,b,x))
    return k
# ---- skin weights: rules give {bone: weights}
def w1(b): return lambda P:{b:np.ones(len(P),np.float32)}
def torso(P): z=P[:,2]; a=sm(.50,.66,z); b=sm(.86,1.02,z); return {'hips':1-a,'spine':a*(1-b),'chest':a*b}
def limb(sd,upper,lower,joint_a,joint_b,j,soft=.10):
    """bends at joint j (a point), from bone `upper` to `lower`"""
    def f(P):
        q=P.copy(); q[:,0]*=(1 if sd=='l' else -1); a,b=V(*joint_a),V(*joint_b); d=(b-a)/np.linalg.norm(b-a); t=sm(-soft,soft,(q-V(*j))@d); return {f'{upper}.{sd}':1-t,f'{lower}.{sd}':t}
    return f
def sided(f): 
    """f(side) -> rule, picked by the sign of x"""
    L,R=f('l'),f('r')
    def g(P):
        m=(P[:,0]>=0).astype(np.float32); o={}
        for k,v in L(P).items(): o[k]=o.get(k,0)+v*m
        for k,v in R(P).items(): o[k]=o.get(k,0)+v*(1-m)
        return o
    return g
ARM=sided(lambda s:limb(s,'upperarm','lowerarm',SH,HD,EL)); FORE=sided(lambda s:limb(s,'lowerarm','hand',EL,HD,WR,.05)); HAND=sided(lambda s:w1(f'hand.{s}'))
def shoulder(P):
    """cloth from the chest out over the arm"""
    x=np.abs(P[:,0]); t=sm(.20,.40,x)*.85; s=np.where(P[:,0]>=0,1.,0.); return {'chest':1-t,'upperarm.l':t*s,'upperarm.r':t*(1-s)}
LEG=sided(lambda s:limb(s,'upperleg','lowerleg',HP,AN,KN,.07)); SHIN=sided(lambda s:w1(f'lowerleg.{s}'))
def FOOT(P): 
    s=np.where(P[:,0]>=0,1.,0.); t=sm(.02,-.10,P[:,1]+.06)*0; u=sm(.12,.22,P[:,2]); return {'foot.l':s*(1-u),'foot.r':(1-s)*(1-u),'lowerleg.l':s*u,'lowerleg.r':(1-s)*u}
def skirt(P):
    """from the hips down, following the nearer leg a little"""
    t=sm(.50,.26,P[:,2])*.55; s=sm(-.10,.10,P[:,0]); return {'hips':1-t,'upperleg.l':t*s,'upperleg.r':t*(1-s)}
class Part(Shape):
    def __init__(s,f,col,wt,k=0.,c=None,h=None): super().__init__(f,col,k,c,h); s.wt=wt
def on(shape,wt): shape.wt=wt; return shape
# ---- locks of fur: a ring of pointed tufts that leave a line and bend down
class Fringe:
    """n tufts round the axis z at c (tilt R): they start r0,z0 off it, go along (dr,dz), bend by (br,bz) and are L long.
    sy squeezes the ring front to back; a0..a1 is the part of the circle it covers (0 = front, both ways)."""
    def __init__(s,c,r0,z0,d,L,n,bend=(0,-.0),t=.03,R=None,sy=1.,a0=0.,a1=PI,seed=1,wide=1.25,jit=.22,mir=False,sharp=1.6,rows=1):
        s.__dict__.update(locals()); s.d=V(*d)/np.linalg.norm(d); s.nr=V(-s.d[1],s.d[0])
        if s.nr@V(1,.35)<0: s.nr=-s.nr
        s.rm=max(r0,r0+s.d[0]*L+bend[0]); s.pad=.02
    def frame(s,p):
        q=p if not s.mir else mir(p); q=loc(q,s.c,s.R); y=q[:,1]/s.sy; r=np.sqrt(q[:,0]**2+y*y); a=np.arctan2(q[:,0],-y); return r,q[:,2],a
    def lock(s,r,z,a,off,k):
        w=2*PI/s.n; u=a/w+off; i=np.floor(u); f=u-i-.5; j=hsh(i+13*k,s.seed); j2=hsh(i+31*k,s.seed+2.); return i,f,j,j2,w
    def v(s,r,z): 
        q=np.stack([r-s.r0,z-s.z0],-1); v=np.clip((q@s.d),0,s.L*1.15); return v
    def __call__(s,p):
        r,z,a=s.frame(p); d=None
        for k in range(2):
            for o in (0.,):
                i,f,j,j2,w=s.lock(r,z,a,.5*k,k); L=s.L*(1-s.jit*j)*(1. if k==0 else .84); v=s.v(r,z); t=np.clip(v/L,0,1); b=t*t
                cr=s.r0+s.d[0]*v+s.bend[0]*b; cz=s.z0+s.d[1]*v+s.bend[1]*b
                lift=s.t*(.35*(1-k)+.5*(j2-.5)); cr=cr+s.nr[0]*lift; cz=cz+s.nr[1]*lift
                rr=np.maximum(cr,.02); hw=.5*w*rr*s.wide*np.maximum(1-t**s.sharp,0)**.75+1e-3; ft=(f+.18*(j2-.5)*t)*w*rr
                th=s.t*(1-.55*t)*np.maximum(1-t**3,0)**.5+1e-3; nd=np.sqrt((r-cr)**2+(z-cz)**2); e=np.sqrt((ft/hw)**2+(nd/th)**2); e=(e-1)*np.minimum(hw,th)*.75
                e=np.maximum(e,(v-L)*.8); ca=np.abs(a); e=np.maximum(e,np.maximum(s.a0-ca,ca-s.a1)*rr*.8) if (s.a0>0 or s.a1<PI) else e
                d=e if d is None else U(d,e,.012)
        return d
    def col(s,stops,strand=.34,glow=0.):
        def c(p,N,A,cv):
            r,z,a=s.frame(p); v=s.v(r,z)/s.L; st=fbm(np.stack([a*s.n*.9,v*1.6,r*0],-1),2.2,s.seed*3.,3); k=ramp(stops,v+.22*(st-.5)); k=k*(1-strand/2+strand*st)[:,None]
            k=k*(.92+.16*sm(-.2,1.,cv))[:,None]; return k,k*glow
        return c
def fr(F,stops,wt,k=.01,box=None,strand=.34): 
    s=Part(F,F.col(stops,strand),wt,k)
    if box: s.c,s.h=box
    return s
# ---- scales: overlapping half rounds in rows round a limb, raised a little so the light catches them
def scale_uv(s,a,r,row,wid):
    """nearest scale: e = 0 at its middle .. 1 at its rim (rims overlap down the limb), i = its row, j = which"""
    best=None; R_=np.floor(s/row); rf=r if callable(r) else None
    if rf is None: n=max(int(round(2*PI*r/wid)),3)
    for o in (1,0):      # the row above lies over the one below
        i=R_-o+0.
        if rf is not None: r=np.maximum(rf((i+.6)*row),.02); n=np.maximum(np.round(2*PI*r/wid),3.)
        u=a*n/(2*PI)+.5*(np.mod(i,2)); j=np.floor(u); x=(u-j-.5)*2*PI*r/n; y=s-i*row; e=np.sqrt((x/(wid*.56))**2+(y/(row*1.45))**2); h=np.where((e<1)&(y>=0),1.,0.)
        if best is None: best=[e,i,j,h]
        else:
            m=best[3]>.5; best=[np.where(m,best[0],e),np.where(m,best[1],i),np.where(m,best[2],j),np.maximum(best[3],h)]
    return best
def scale_col(inner,outer,rim,s,a,r,row,wid,p,rw=.13):
    e,i,j,h=scale_uv(s,a,r,row,wid); k=mix(rgb(inner),rgb(outer),sm(.05,.95,e)); k=k*(.90+.20*hsh(i*7+j,3.))[:,None]; k=mix(k,rgb(rim),sm(1-rw-.06,1-rw,e)); return k*(.90+.20*fbm(p,22,3,2))[:,None]
def scale_h(s,a,r,row,wid,amp=.006):
    e,i,j,h=scale_uv(s,a,r,row,wid); return amp*np.clip(e,0,1)**2*h
# ---- skinning + export
def weights(comps,P):
    D=np.stack([s(P) for s in comps],-1); w=D.argmin(-1); W={}
    for i,s in enumerate(comps):
        m=w==i
        if not m.any(): continue
        for b,x in s.wt(P[m]).items():
            if b not in W: W[b]=np.zeros(len(P),np.float32)
            W[b][m]=x
    t=sum(W.values()); return {b:x/np.maximum(t,1e-6) for b,x in W.items()}
def smooth_w(W,F,n=2):
    """lets neighbours share a little, so pieces that touch do not tear apart"""
    e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); e=np.concatenate([e,e[:,::-1]]); N=len(next(iter(W.values()))); c=np.bincount(e[:,0],minlength=N)
    for _ in range(n): W={b:.5*x+.5*np.bincount(e[:,0],x[e[:,1]],minlength=N)/np.maximum(c,1) for b,x in W.items()}
    t=sum(W.values()); return {b:x/t for b,x in W.items()}
HEROES=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../../art/original/heroes/')
RIG=HEROES+'hero_knight.glb'
def skin_export(o,comps,files,name,path,tex_q=88):
    """hangs mesh object o on the heroes' skeleton and writes it as a glb with one part called `name`"""
    had=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=RIG); new=set(bpy.data.objects)-had; arm=[x for x in new if x.type=='ARMATURE'][0]
    for x in new:
        if x is not arm: bpy.data.objects.remove(x)
    arm.name=arm.data.name='Rig'; arm.animation_data_clear(); arm.data.pose_position='REST'
    me=o.data; P_=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',P_); P_=P_.reshape(-1,3); F=np.array([p.vertices[:] for p in me.polygons]); W=smooth_w(weights(comps,P_),F)
    for b in arm.data.bones:
        x=W.get(b.name); g=o.vertex_groups.new(name=b.name)
        if x is None: continue
        q=np.round(x,2)
        for v in np.unique(q):
            if v>.02: g.add(np.nonzero(q==v)[0].tolist(),float(v),'REPLACE')
    o.name=me.name=name; o.parent=arm; m=o.modifiers.new('Armature','ARMATURE'); m.object=arm
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); arm.select_set(True); bpy.context.view_layer.objects.active=arm
    bpy.ops.export_scene.gltf(filepath=path,use_selection=True,export_format='GLB',export_materials='NONE',export_tangents=True,export_yup=True,export_animations=False,export_skins=True); print('EXPORTED',path,os.path.getsize(path),sorted(W),flush=True); return arm
W_=dict(edge=.012,edge_k=.30,aow=.85)
def PT(comps,lo,hi,h,tris,res=1.,cage=.03,**kw):
    f,c=model(comps); d=dict(f=f,col=c,lo=lo,hi=hi,h=h,tris=tris,res=res,cage=cage,**W_); d.update(kw); return d
def heroes(names,dx=1.9,parts=('Head',),R=HEROES):
    """the heroes' own heads, for a look at the costume on them"""
    for i,n in enumerate(names):
        b=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{R}{n}.glb')
        for o in set(bpy.data.objects)-b:
            if o.type=='ARMATURE': o.data.pose_position='REST'; o.location.x+=i*dx
            elif not any(k in o.name for k in parts): bpy.data.objects.remove(o)
def webp(files,to,q=(90,90,86),sz=(2048,1024,512)):
    """the sheet as the game's three pictures: colour, normals, glow"""
    for f,k,s,n in zip((files[0],files[2],files[1]),('diffuse','normal','glow'),sz,q):
        im=Image.open(f).convert('RGB'); im=im.resize((s,s),Image.LANCZOS) if s<im.width else im; im.save(f'{to}_{k}.webp',quality=n,method=6); print(to,k,os.path.getsize(f'{to}_{k}.webp'))
