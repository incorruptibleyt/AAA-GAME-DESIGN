"""More shared pieces for the outfits you earn: flat cut shapes (bolts, stars, moons), clouds, rock with lit cracks, chains."""
from plague import *
def pip(P,q):
    """inside test of a flat outline"""
    x,y=q[:,0],q[:,1]; r=np.zeros(len(q),bool); n=len(P)
    for i in range(n):
        a,b=P[i],P[(i+1)%n]; m=((a[1]>y)!=(b[1]>y)); r^=m&(x<(b[0]-a[0])*(y-a[1])/((b[1]-a[1]) if abs(b[1]-a[1])>1e-9 else 1e-9)+a[0])
    return r
def poly2(P,q):
    P=np.array(P,np.float32); d=np.full(len(q),9.,np.float32)
    for i in range(len(P)):
        a,b=P[i],P[(i+1)%len(P)]; ab=b-a; s=np.clip(((q-a)@ab)/(ab@ab),0,1); d=np.minimum(d,ln(q-a-s[:,None]*ab))
    return np.where(pip(P,q),-d,d)
def ears(P):
    """triangles of a flat outline (ear cutting)"""
    P=[tuple(p) for p in P]; ar=sum(P[i][0]*P[(i+1)%len(P)][1]-P[(i+1)%len(P)][0]*P[i][1] for i in range(len(P))); ix=list(range(len(P))); ix=ix if ar>0 else ix[::-1]; T=[]
    cr=lambda a,b,c:(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]); g=0
    while len(ix)>3 and g<999:
        g+=1
        for k in range(len(ix)):
            i,j,l=ix[k-1],ix[k],ix[(k+1)%len(ix)]; a,b,c=P[i],P[j],P[l]
            if cr(a,b,c)<=1e-9: continue
            if any(cr(a,b,P[m])>=0 and cr(b,c,P[m])>=0 and cr(c,a,P[m])>=0 for m in ix if m not in (i,j,l)): continue
            T.append((i,j,l)); ix.pop(k); break
        else: break
    T.append(tuple(ix[:3])); return T
def slab(P,c,R,th,col,mirror=False,rd=.010,wt=None,puff=0.):
    """a flat outline P (metres) cut out th thick, standing at c with axes R (x across, y up, z = through); puff rounds it like a pillow"""
    R=np.asarray(R,np.float32); P=np.array(P,np.float32); c=V(*c)
    def f(p):
        q=((mir(p) if mirror else p)-c)@R; d=poly2(P,q[:,:2]); e=np.stack([d+rd,np.abs(q[:,2])-th+rd-puff*np.sqrt(np.clip(-d,0,.2))],-1); return ln(np.maximum(e,0))+np.minimum(e.max(-1),0)-rd
    r=float(ln(P).max())+th+.02; e=np.sqrt(np.maximum((np.abs(P).max(0)**2)@(R[:,:2]**2).T,0))+np.abs(R[:,2])*(th+puff*.3)+.02; e=np.minimum(e+.02,r)
    s=Shape(f,col,0.,(0,c[1],c[2]) if mirror else tuple(c),(abs(c[0])+e[0],e[1],e[2]) if mirror else tuple(e)); T=ears(P); n=len(P); tk=th+puff*.10; ar=sum(P[i][0]*P[(i+1)%n][1]-P[(i+1)%n][0]*P[i][1] for i in range(n)); v=np.concatenate([np.c_[P,np.full(n,tk)],np.c_[P,np.full(n,-tk)]]).astype(np.float32); t=[(a,b,d) for a,b,d in T]+[(n+a,n+d,n+b) for a,b,d in T]
    for i in range(n):
        j=(i+1)%n; t+=[(i,n+j,j),(i,n+i,n+j)] if ar>0 else [(i,j,n+j),(i,n+j,n+i)]
    v=v@R.T+c; t=np.array(t,np.int32); t=t if np.linalg.det(R)>0 else t[:,::-1].copy(); s.low=join_([(v,t),(v*V(-1,1,1),t[:,::-1].copy())]) if mirror else (v,t); s.wt=wt; s.raw2=(P,c,R); return s
def bolt2(w=.10,h=.40):
    """a lightning bolt standing on its point (0,0), h tall"""
    return [(0,0),(.62*w,.46*h),(.16*w,.43*h),(.95*w,h),(-.25*w,h),(-.80*w,.50*h),(-.24*w,.53*h)]
def star2(r,n=5,k=.45,a0=0.): return [(np.sin(a0+PI*i/n)*r*(1 if i%2==0 else k),np.cos(a0+PI*i/n)*r*(1 if i%2==0 else k)) for i in range(2*n)]
def moon2(r,n=14,b=.62,off=.42,a=2.45):
    """a crescent open upwards"""
    o=[(np.sin(t)*r,-np.cos(t)*r) for t in np.linspace(-a,a,n)]; R_=np.hypot(np.sin(a)*r,-np.cos(a)*r-off*r); t1=np.arctan2(np.sin(a)*r,-(-np.cos(a)*r-off*r)); return o+[(np.sin(t)*R_,off*r-np.cos(t)*R_) for t in np.linspace(t1,-t1,n)[1:-1]]
def puffs(B,k=.03): 
    """a cloud: balls (x,y,z,r) melted together"""
    def f(p):
        d=None
        for x,y,z,r in B: e=sph(p,(x,y,z),r); d=e if d is None else U(d,e,k)
        return d
    return f
def rock(h,h2,lit1,lit2,sc=9.,s=0.,w=.10,g=1.,am=.55):
    """dark stone broken by glowing cracks (the seams between cells)"""
    A_,B_,L1,L2=rgb(h),rgb(h2),rgb(lit1),rgb(lit2)
    def cell(p):
        q=p*sc+s*7.3+.35*np.stack([fbm(p,sc*.9,s+i,2)-.5 for i in range(3)],-1)*2; b=np.floor(q); f1=np.full(len(p),9.,np.float32); f2=f1.copy()
        for i in (-1,0,1):
            for j in (-1,0,1):
                for k in (-1,0,1):
                    o=b+V(i,j,k); h_=np.stack([hsh(o[:,0]*3.1+o[:,1]*5.7+o[:,2]*9.2,m*1.7+s) for m in range(3)],-1); d=ln(q-o-h_); n=d<f1; f2=np.where(n,f1,np.minimum(f2,d)); f1=np.where(n,d,f1)
        return f2-f1
    def c(p,N,A,cv):
        e=cell(p); n=fbm(p,14,s,3); F=np.round(N*2.4)/2.4; k=mix(B_,A_,np.clip(.25+.55*(N[:,2]*.6-N[:,1]*.35)+.35*(n-.5)+.10*np.sin(9*F[:,0]+7*F[:,2]),0,1)); k=mix(k,A_*1.7+.08,.6*sm(.25,.8,cv)); on=sm(am-.10,am+.08,fbm(p,3.2,s+9,2)+.25); m=sm(w,w*.35,e)*on; m2=sm(w*.45,w*.1,e)*on; k=mix(k,L2,m); k=mix(k,L1,m2); return k,(L2*(m*.55)[:,None]+L1*(m2*.5)[:,None])*g
    return c
def link(c,R,r=.030,t=.010,l=.016):
    """one ring of a chain, long along local x"""
    def f(p): q=loc(p,c,R); q=np.stack([np.maximum(np.abs(q[:,0])-l,0),q[:,1],q[:,2]],-1); return np.sqrt((np.sqrt(q[:,0]**2+q[:,1]**2)-r)**2+q[:,2]**2)-t
    return f
def chain(P,col,r=.030,t=.010,l=.016,wt=None,n=8,mirror=False):
    """a chain along points P; low mesh = one flat tube a link"""
    C_=np.array(curve(P,n),np.float32); L=np.concatenate([[0],np.cumsum(ln(C_[1:]-C_[:-1]))]); st=2*(r+l)-2.2*t; m=max(int(L[-1]/st),1); o=[]
    for i in range(m):
        u=(i+.5)*L[-1]/m; at=lambda x:np.array([np.interp(x,L,C_[:,k]) for k in range(3)]); c=at(u); d=at(min(u+.02,L[-1]))-at(max(u-.02,0)); d/=np.linalg.norm(d); up=V(0,0,1) if abs(d[2])<.8 else V(0,1,0); a=np.cross(up,d); a/=np.linalg.norm(a); b=np.cross(d,a); R=np.stack([d,a,b] if i%2 else [d,b,-a],-1).astype(np.float32); e=r+l+t+.01
        s=Shape(link(tuple(c),R,r,t,l),col,0.,(0,c[1],c[2]) if mirror else tuple(c),(abs(c[0])+e,e,e) if mirror else (e,e,e))
        if mirror: f0=s.f; s.f=lambda p,f0=f0:f0(mir(p))
        rr=r+t; q=[( rr+l,.4*rr),(l+.4*rr,rr),(-l-.4*rr,rr),(-l-rr,.4*rr),(-l-rr,-.4*rr),(-l-.4*rr,-rr),(l+.4*rr,-rr),(l+rr,-.4*rr)]; iq=[((x-np.sign(x)*l)*(r-t)/rr+np.sign(x)*l,y*(r-t)/rr) for x,y in q]; v=[]; tr=[]
        for ring_i,(oo,z) in enumerate(((q,t*.8),(iq,t*.8),(iq,-t*.8),(q,-t*.8))): v+=[(x,y,z) for x,y in oo]
        for a_ in range(4):
            for k in range(8): i0,i1,j0,j1=a_*8+k,a_*8+(k+1)%8,((a_+1)%4)*8+k,((a_+1)%4)*8+(k+1)%8; tr+=[(i0,i1,j1),(i0,j1,j0)]
        v=np.array(v,np.float32)@R.T+c; tr=np.array(tr,np.int32); a3=v[tr[0]]; nn=np.cross(a3[1]-a3[0],a3[2]-a3[0]); tr=tr if nn@R[:,2]>0 else tr[:,::-1].copy(); s.low=join_([(v,tr),(v*V(-1,1,1),tr[:,::-1].copy())]) if mirror else (v,tr); s.wt=wt; o.append(s)
    return o
def cut(s,edge,mid,core,w0,w1_,g=.6,mirror=None):
    """colours a flat cut shape from its outline inward: a dark rim, the body colour, a bright heart"""
    P,c,R=s.raw2; E_,M_,C_=rgb(edge),rgb(mid),rgb(core); mr=s.c[0]==0 and abs(c[0])>1e-6 if mirror is None else mirror
    def col(p,N,A,cv):
        q=((mir(p) if mr else p)-c)@R; d=-poly2(P,q[:,:2]); d=np.where(np.abs(N@R[:,2] if not mr else np.where(p[:,0]<0,(N*V(-1,1,1))@R[:,2],N@R[:,2]))<.45,0,d); k=mix(E_,M_,sm(0.,w0,d)); k=mix(k,C_,sm(w0,w1_,d)); k=mix(k,np.minimum(M_*1.25+.1,1),.5*sm(.1,.6,cv)); return k,k*(g*(.55+.45*sm(0,w1_,d)))[:,None]
    s.col=col; return s
