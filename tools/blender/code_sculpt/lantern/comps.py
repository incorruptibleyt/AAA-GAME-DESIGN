"""models put together from (shape, colour, blend) lists, each shape worked out only near itself"""
from lows import *
def mir(p): return np.stack([np.abs(p[:,0]),p[:,1],p[:,2]],-1)
def G0(p): return np.zeros((len(p),3),np.float32)
def C(h,h2=None,f=9.,s=1.,g=0.,st=(1,1,1)):
    a=rgb(h); b=rgb(h2) if h2 else a*.7
    def c(p,N,A,cv): k=mix(b,a,sm(.3,.68,fbm(p*V(*st),f,s))); return k,k*g
    return c
def metal(h,h2,s=1.):
    a,b=rgb(h),rgb(h2)
    def c(p,N,A,cv):
        k=mix(b,a,sm(-.5,.75,N[:,2]*.7-N[:,1]*.35+.5*(fbm(p,8,s)-.5))); k=mix(k,np.minimum(a*1.35+.12,1),sm(.55,.95,N[:,2]-N[:,1]*.25)*.8); return mix(k,b*.55,sm(.6,.75,fbm(p,19,s+3))*.45),k*.05
    return c
GOLD=metal('FFD060','B06A1E')
def bonec(a='F0E2C4',b='A98F6C',s=2.):
    A_,B_=rgb(a),rgb(b)
    def c(p,N,A,cv):
        k=mix(B_,A_,sm(.25,.62,fbm(p,7,s,3))); k=mix(k,rgb('6E5236'),.28*sm(.64,.76,fbm(p*V(1,.35,1),17,s+4,2))); return mix(k,np.minimum(A_*1.08,1),.5*sm(.2,.9,cv)),G0(p)
    return c
class Shape:
    def __init__(s,f,col,k=0.,c=None,h=None): s.f,s.col,s.k,s.c,s.h=f,col,k,c,h
    def __call__(s,p):
        if s.c is None: return s.f(p)
        return near(p,s.c,s.h,s.f,.09)
def model(comps):
    def pick(p):
        """only the shapes that come near this small group of points (all of them for a wide group)"""
        lo,hi=p.min(0),p.max(0)
        if (hi-lo).max()>.62: return comps
        r=[s for s in comps if s.c is None or max(np.max(np.abs((lo+hi)/2-V(*s.c))-V(*s.h)-(hi-lo)/2),0)<.46]; return r or comps[:1]
    def f(p):
        d=None
        for s in pick(p): e=s(p); d=e if d is None else U(d,e,s.k)
        return d
    def col(p,N,A,cv):
        D=np.stack([s(p) for s in comps],-1); w=D.argmin(-1); c=np.zeros((len(p),3),np.float32); g=c.copy()
        for i,s in enumerate(comps):
            m=w==i
            if m.any(): c[m],g[m]=s.col(p[m],N[m],A[m],cv[m])
        return c,g
    return f,col
def bb(pts,r):
    a=np.array(pts,float); lo=a.min(0)-r; hi=a.max(0)+r; return tuple((lo+hi)/2),tuple((hi-lo)/2)
def horn(ctrl,r0,r1,col,k=0.,n=8,mirror=True,pw=1.):
    pts=curve(ctrl,n); m=len(pts); rs=[r0+(r1-r0)*(i/(m-1))**pw for i in range(m)]; c,h=bb(pts,max(r0,r1)+.01)
    if mirror: return Shape(lambda p:tube(mir(p),pts,rs,.004),col,k,(0,c[1],c[2]),(abs(c[0])+h[0],h[1],h[2]))
    return Shape(lambda p:tube(p,pts,rs,.004),col,k,c,h)
def lock_mesh(pts,ws,w,t,S_,us=(0,.18,.40,.62,.82),n=6,grow=1.05):
    """the flame's own low mesh: rings of a lens shape and one clean point"""
    m=len(pts); u=np.linspace(0,1,m); v=[]; tr=[]; at=lambda x:np.array([np.interp(x,u,pts[:,i]) for i in range(3)])
    for x in us:
        c=at(x); T=at(min(x+.04,1))-at(max(x-.04,0)); T/=np.linalg.norm(T); W=np.interp(x,u,ws)*grow; o=np.cross(T,S_); o/=np.linalg.norm(o); s=np.cross(o,T); h=t*W/w+.004
        v+=[c+s*W*np.cos(a)+o*h*np.sin(a) for a in np.arange(n)*2*PI/n]
    v.append(at(1.)); r=len(us)
    for i in range(r-1):
        for k in range(n): a,b,c,d=i*n+k,i*n+(k+1)%n,(i+1)*n+k,(i+1)*n+(k+1)%n; tr+=[(a,b,d),(a,d,c)]
    for k in range(n): tr.append(((r-1)*n+k,(r-1)*n+(k+1)%n,r*n))
    v,tr=np.array(v,np.float32),np.array(tr,np.int32); a=v[tr]; nn=np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]); q=(nn[0]*(a[0].mean(0)-at(us[0]*.5+us[1]*.5))).sum()<0
    return v,(tr[:,::-1].copy() if q else tr)
def flame(ctrl,w,t,col,k=0.,n=8,mirror=False,side=(1,0,0),comb=0.,pw=2.):
    """a silk flame: a curved tongue, flat across `side`, wide in the middle and ending in a point"""
    pts=np.array(curve(ctrl,n),np.float32); m=len(pts); u=np.linspace(0,1,m); ws=w*(np.sin(np.pi*np.clip(u*.86+.14,0,1))**.8*.9+.02); c,h=bb(pts,w+.01); S_=V(*side)/np.linalg.norm(side)
    def f(p):
        q=mir(p) if mirror else p; d=None
        for i in range(m-1):
            a,b=pts[i],pts[i+1]; ab=b-a; s=np.clip(((q-a)@ab)/(ab@ab),0,1); r=q-a-s[:,None]*ab; W=ws[i]+(ws[i+1]-ws[i])*s
            x=r@S_; o=np.sqrt(np.maximum((r*r).sum(-1)-x*x,0)); e=np.sqrt((x/W)**2+(o/(t*W/w+.004))**2) if pw==2. else (np.abs(x/W)**pw+np.abs(o/(t*W/w+.004))**pw)**(1/pw); e=(e-1)*np.minimum(W,t*W/w+.004)*.9; e=e+comb*(1-np.cos(np.clip(x/W,-1,1)*3*PI))*(W/w) if comb else e; d=e if d is None else np.minimum(d,e)
        return d
    s=Shape(f,col,k,(0,c[1],c[2]),(abs(c[0])+h[0],h[1],h[2])) if mirror else Shape(f,col,k,c,h)
    s.raw=(pts,ws,w,t,S_,mirror); lv,lt=lock_mesh(pts,ws,w,t,S_); s.low=join_([(lv,lt),(lv*V(-1,1,1),lt[:,::-1].copy())]) if mirror else (lv,lt); return s
def with_locks(comps,lo,hi,h,tris):
    """low mesh: the solid shapes cut down to `tris`, every lock by its own clean low mesh"""
    L=[s for s in comps if hasattr(s,'low')]; B=[s for s in comps if not hasattr(s,'low')]; f,_=model(B) if B else (None,0); return join_(([lower(*mesh(f,lo,hi,h),tris)] if B else [])+[s.low for s in L])
def silk(base,tip,o,L,s=1.,g=0.):
    """dyed silk: dark at the root o, bright at the tip, L metres on"""
    a,b=rgb(base),rgb(tip); mid=mix(a,b,.45); o=V(*o)
    def c(p,N,A,cv):
        t=np.clip(ln(p-o)/L,0,1); k=mix(mix(a,mid,sm(.1,.6,t)),b,sm(.55,1.,t)); st=fbm(p*V(1,1,1),26,s,2); k=k*(.86+.28*st)[:,None]; return k,k*g*sm(.5,1.,t)[:,None]
    return c
