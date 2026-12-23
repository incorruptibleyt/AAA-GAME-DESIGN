"""What the code-sculpted outfits share: smooth suits, faceted crystal, hoses, folds (every outfit = a body on the heroes'
skeleton, a helmet on the head bone, a piece on the back)."""
from crowns import *
def fib(n,s=0.):
    i=np.arange(n)+.5; ph=np.arccos(1-2*i/n); th=PI*(1+5**.5)*i+s; return np.stack([np.cos(th)*np.sin(ph),np.sin(th)*np.sin(ph),np.cos(ph)],-1).astype(np.float32)
def symm(D): D=D[D[:,0]>=-.05]; return np.concatenate([D,D*V(-1,1,1)])
def gem(p,c,r,D,R=None):
    """a cut stone: an egg of radii r with one flat face for each direction in D"""
    q=loc(p,c,R); r=V(*r); o=np.sqrt(((D*r)**2).sum(-1)); d=None
    for n,w in zip(D,o): e=q@n-w; d=e if d is None else np.maximum(d,e)
    return d*.9
def frame_z(d,up=(0,-1,0)):
    d=V(*d); d/=np.linalg.norm(d); f=V(*up); f=f-d*(f@d)
    if np.linalg.norm(f)<.1: f=V(1,0,0); f=f-d*(f@d)
    f/=np.linalg.norm(f); return np.stack([np.cross(f,d),f,d],-1).astype(np.float32)
def shard(a,b,r,col,mirror=True,tip=.38,root=.72,s=0.,flat=1.,k=0.,up=(0,-1,0)):
    """a six-sided crystal from a to its point at b"""
    a,b=V(*a),V(*b); L=np.linalg.norm(b-a); R=frame_z(b-a,up); an=np.arange(6)*PI/3; D=np.stack([np.cos(an),np.sin(an)*1.],-1); w=np.array([1+.14*(hsh(np.array([i+s*7.]),3.)[0]-.5)*2 for i in range(6)])
    def Rz(z): t=z/L; return r*np.where(t<1-tip,root+(1-root)*np.clip(t/.30,0,1),np.clip((1-t)/tip,0,1))
    def f(p):
        q=mir(p) if mirror else p; q=(q-a)@R; x=q[:,:2]/V(1,flat); h=np.max(np.stack([x@D[i]/w[i] for i in range(6)],-1),-1); return np.maximum(np.maximum((h-Rz(q[:,2]))*.80*min(flat,1.),-q[:,2]),q[:,2]-L)
    c,h=bb([a,b],r*1.3+.01); sh=Shape(f,col,k,(0,c[1],c[2]),(abs(c[0])+h[0],h[1],h[2])) if mirror else Shape(f,col,k,c,h)
    g=1.10/np.cos(PI/6); v,t=lathe_mesh([(0,0.),(r*root*g,0.),(r*g,L*.30),(r*g,L*(1-tip)),(0,L*1.01)],6,ph=.5); v=(v*V(1,flat,1))@R.T+a; m=fixn((v.astype(np.float32),t),lambda p:(ln(((p-a)@R)[:,:2]/V(1,flat))-r)*.5+np.maximum(-((p-a)@R)[:,2],((p-a)@R)[:,2]-L)*.2); sh.low=join_([m,(m[0]*V(-1,1,1),m[1][:,::-1].copy())]) if mirror else m; return sh
def folds(P0,P1,where,amp=.006,f=62.,w=.06):
    """rings of creased cloth round the joint `where` (metres along P0-P1)"""
    def g(p): q=mir(p); s,r,a=axis(q,P0,P1); return amp*np.sin(s*f+1.2*np.sin(a*2))*np.exp(-((s-where)/w)**2)
    return g
def apr(P): t=sm(.66,.56,P[:,2]); A_,B_=torso(P),skirt(P); return {k:A_.get(k,0)*(1-t)+B_.get(k,0)*t for k in set(A_)|set(B_)}
def leg_wt(P): t=sm(.40,.52,P[:,2]); B_=LEG(P); return {**{'hips':t},**{k:v*(1-t) for k,v in B_.items()}}
def wboot(p,g=0.):
    """a plain round-toed boot with a sole"""
    q=mir(p); d=U(ell(q,(.172,-.060,.074),(.116+g,.185+g,.088+g)),cap(q,(.171,.012,.10),(.171,.012,.185),.094+g,.104+g),.06); so=np.maximum(ell(q,(.172,-.060,.03),(.128+g,.198+g,.12)),q[:,2]-.032); return np.maximum(U(d,so,.008),-p[:,2]+.002)
def gloss(h,h2,s=1.,hi='FFFFFF',a=.35):
    """rubber: a soft body colour and a hard streak of light on the ridges"""
    A_,B_=rgb(h),rgb(h2)
    def c(p,N,A,cv): k=mix(B_,A_,sm(-.7,.7,N[:,2]*.7-N[:,1]*.3+.35*(fbm(p,6,s)-.5))); k=mix(k,rgb(hi),a*sm(.80,.95,N[:,2]*.75-N[:,1]*.55+.12*N[:,0])); return k,G0(p)
    return c
def hem(p,r0=.225,flare=.30,z1=.285,wv=.010,n=14): r=np.sqrt(p[:,0]**2+(p[:,1]*1.12)**2); a=np.arctan2(p[:,0],-p[:,1]); return np.maximum(np.abs(r-(r0+flare*(.63-p[:,2])+wv*np.sin(a*n)))-.014,np.maximum(p[:,2]-.63,z1-p[:,2]))*.8
def cylR(c,r,h,R,col,wt=None,rd=.012,mirror=True):
    """a drum: axis = local z of R"""
    R=np.asarray(R,np.float32); e=np.sqrt(np.maximum(r*r*(1-R[:,2]**2),0))+np.abs(R[:,2])*h+.01; f=lambda p:cyl(mir(p) if mirror else p,c,r,h,rd,R,2)
    o=Part(f,col,wt,0.,(0,c[1],c[2]) if mirror else c,(abs(c[0])+e[0],e[1],e[2]) if mirror else tuple(e)); lv=lathe_mesh([(0,-h),(r-rd*.6,-h),(r,-h+rd),(r,h-rd),(r-rd*.6,h),(0,h)],12); v=(lv[0]*V(1.03,1.03,1.02))@R.T+V(*c); t=lv[1]; o.low=join_([(v,t),(v*V(-1,1,1),t[:,::-1].copy())]) if mirror else (v,t); return o
def P_(sh,wt): sh.wt=wt; return sh
def build_set(Q_,name,argv,heroes_=('hero_knight',),z={},bodies=(),src=None):
    """argv: size, parts. Bakes, paints, writes the glbs and three looks at it"""
    alone(); T=int(argv[1]); only=argv[2].split(',') if len(argv)>2 and argv[2] else list(Q_); q={k:dict(Q_[k]) for k in only}
    if T<=1024:
        for v in q.values(): v['h']*=1.35
    for v in q.values(): v['low']=with_locks(v['locks'],v['lo'],v['hi'],v['h'],v['tris']); v['round']=True
    lo,files=finish(q,T,name if T>1024 else name+'t','out',None,.8)
    if T>1024:
        webp(files,f'out/{name}'); export([o for k,o in lo.items() if k not in bodies],f'out/{name}.glb')
        for k in bodies: skin_export(lo[k],Q_[k]['locks'],files,k,f'out/{name}_body.glb')
    for k,o in lo.items():
        if k in z: o.location=(0,0,z[k])
    heroes(list(heroes_)); sc=bpy.context.scene
    for o in bpy.data.objects:
        if o.name.startswith('Ico'): o.hide_render=True
    for n,(az,el) in dict(a=(22,8),b=(205,14),c=(180,50)).items(): shot(f'out/{name}_{n}.png',(0,.05,1.28),6.6,az,el,(760,900),62,10)
