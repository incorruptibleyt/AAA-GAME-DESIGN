"""Code sculpting: smooth shapes as distance fields -> mesh -> low-poly + baked, painted textures."""
import numpy as np, time
from concurrent.futures import ThreadPoolExecutor
from skimage.measure import marching_cubes
V=lambda *a: np.array(a,np.float32)
def ln(p): return np.sqrt((p*p).sum(-1))
def sm(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def U(a,b,k=0.0):
    if k<=0: return np.minimum(a,b)
    h=np.maximum(k-np.abs(a-b),0)/k; return np.minimum(a,b)-h*h*k*.25
def S(a,b,k=0.0): return -U(-a,b,k)     # a minus b
def I(a,b,k=0.0): return -U(-a,-b,k)
def rot(ax,ay,az):
    cx,sx,cy,sy,cz,sz=np.cos(ax),np.sin(ax),np.cos(ay),np.sin(ay),np.cos(az),np.sin(az)
    return (np.array([[cz,-sz,0],[sz,cz,0],[0,0,1]])@np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]])@np.array([[1,0,0],[0,cx,-sx],[0,sx,cx]])).astype(np.float32)
def loc(p,c,R=None):
    q=p-V(*c); return q if R is None else q@R     # world -> local (R columns = local axes)
def sph(p,c,r): return ln(p-V(*c))-r
def ell(p,c,r,R=None):
    q=loc(p,c,R); r=V(*r); k0=ln(q/r); k1=ln(q/(r*r)); return k0*(k0-1)/np.maximum(k1,1e-6)
def box(p,c,h,r=0.01,R=None):
    q=np.abs(loc(p,c,R))-(V(*h)-r); return ln(np.maximum(q,0))+np.minimum(q.max(-1),0)-r
def cap(p,a,b,ra,rb=None):
    rb=ra if rb is None else rb; a=V(*a);b=V(*b); ab=b-a; t=np.clip(((p-a)@ab)/(ab@ab),0,1)
    return ln(p-a-t[...,None]*ab)-(ra+(rb-ra)*t)
def tube(p,pts,rs,k=0.0):
    d=None
    for i in range(len(pts)-1):
        e=cap(p,pts[i],pts[i+1],rs[i],rs[i+1]); d=e if d is None else U(d,e,k)
    return d
def curve(ctrl,n=10):          # Catmull-Rom through control points
    c=np.array(ctrl,float); c=np.vstack([2*c[0]-c[1],c,2*c[-1]-c[-2]]); out=[]
    for i in range(1,len(c)-2):
        for t in np.linspace(0,1,n,endpoint=False):
            a,b,d,e=c[i-1],c[i],c[i+1],c[i+2]
            out.append(.5*((2*b)+(-a+d)*t+(2*a-5*b+4*d-e)*t*t+(-a+3*b-3*d+e)*t**3))
    out.append(c[-2]); return [tuple(x) for x in out]
# cheap value noise
_rng=np.random.RandomState(7); _T=_rng.rand(64,64,64).astype(np.float32)
def noise(p,f=1.0,o=0.0):
    q=p*f+o+100; i=np.floor(q).astype(np.int32); t=(q-i).astype(np.float32); t=t*t*(3-2*t); i&=63; j=(i+1)&63
    x0,y0,z0=i[...,0],i[...,1],i[...,2]; x1,y1,z1=j[...,0],j[...,1],j[...,2]; a,b,c=t[...,0],t[...,1],t[...,2]
    L=lambda u,v,w:u+(v-u)*w
    return L(L(L(_T[x0,y0,z0],_T[x1,y0,z0],a),L(_T[x0,y1,z0],_T[x1,y1,z0],a),b),L(L(_T[x0,y0,z1],_T[x1,y0,z1],a),L(_T[x0,y1,z1],_T[x1,y1,z1],a),b),c)
def fbm(p,f=1.0,o=0.0,n=3): return sum(noise(p,f*2**i,o+17*i)*.5**i for i in range(n))/sum(.5**i for i in range(n))
_job=[None,None]
def _part(ix): f,P=_job; return [f(P[i]) for i in ix]
def run(f,P,chunk=200000):
    if len(P)>20000:      # in small neighbourhoods (a model then leaves out what is far away), shared out over four processes
        import multiprocessing as mp
        c_=np.floor((P-P.min(0))/.22).astype(np.int64); key=c_[:,0]*1000000+c_[:,1]*1000+c_[:,2]; o=np.argsort(key,kind='stable'); cut=np.nonzero(np.diff(key[o]))[0]+1; parts=np.split(o,cut); parts.sort(key=len,reverse=True); g=[parts[i::4] for i in range(4)]; _job[:]=[f,P]
        with mp.get_context('fork').Pool(4) as ex: r=ex.map(_part,g,1)
        out=np.empty((len(P),)+r[0][0].shape[1:],r[0][0].dtype)
        for ix,v in zip(g,r):
            for i,x in zip(ix,v): out[i]=x
        return out
    c=[P[i:i+chunk] for i in range(0,len(P),chunk)]
    with ThreadPoolExecutor(4) as ex: return np.concatenate(list(ex.map(f,c)))
def _one(i): return _job[0](i)
def mesh(f,lo,hi,h,B=24):
    """Surface of f in the box, only working out the blocks the surface can pass through."""
    lo=np.array(lo,float);hi=np.array(hi,float); n=(np.ceil((hi-lo)/h/B)*B).astype(int)+1
    F=np.ones(n,np.float32); bl=[(i,j,k) for i in range(0,n[0]-1,B) for j in range(0,n[1]-1,B) for k in range(0,n[2]-1,B)]
    C=np.array([[lo[a]+(b[a]+B/2)*h for a in range(3)] for b in bl],np.float32); fc=run(f,C)
    rad=B*h*.87*1.6+.01
    def one(ix):
        b=bl[ix]; s=tuple(slice(b[a],min(b[a]+B+1,n[a])) for a in range(3))
        if abs(fc[ix])>rad: return s,np.float32(fc[ix])
        g=np.stack(np.meshgrid(*[lo[a]+np.arange(s[a].start,s[a].stop)*h for a in range(3)],indexing='ij'),-1).astype(np.float32)
        return s,f(g.reshape(-1,3)).reshape(g.shape[:3])
    import multiprocessing as mp
    _job[:]=[one,None]
    with mp.get_context('fork').Pool(4) as ex: res=ex.map(_one,range(len(bl)),8)
    for s,v in res:
        if np.ndim(v)==0: F[s]=v
    for s,v in res:
        if np.ndim(v): F[s]=v
    v,t,_,_=marching_cubes(F,0.0); return (v*h+lo).astype(np.float32),t.astype(np.int32)
def grad(f,P,e=.003):
    E=np.eye(3,dtype=np.float32)*e
    g=np.stack([run(lambda q,i=i:f(q+E[i])-f(q-E[i]),P) for i in range(3)],-1); return g/np.maximum(ln(g)[:,None],1e-9)
def ao(fs,P,N,ds=(.02,.05,.1,.18,.3)):
    """How open each point is to the sky and its surroundings, 0..1."""
    occ=np.zeros(len(P),np.float32); w=1.0; tot=0
    for d in ds:
        q=P+N*d; m=np.full(len(P),9.,np.float32)
        for f in fs: m=np.minimum(m,run(f,q))
        occ+=w*np.clip((d-m)/d,0,1); tot+=w; w*=.8
    return 1-occ/tot
def rgb(h): return np.array([int(h[i:i+2],16)/255 for i in (0,2,4)],np.float32)
def mix(a,b,t): return a+(b-a)*np.asarray(t)[...,None]
