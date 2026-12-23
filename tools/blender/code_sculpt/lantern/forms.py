"""The Final Forms' great weapons (scripts/form_attack.gd), one sheet for the eight of them. All point along -y and are seen from above
(+z). FBolt = the Rogue's ballista bolt, FBlade = the Knight's titan blade (from his hand at 0,0,0 to its tip), FShield = his bouncing
aegis, FAxe = the Barbarian's Worldsplitter (spins round 0,0,0), FThunder = the bolt his Storm Caller brings down (its point at 0,0,0),
FIce = the ice the Mage's breath leaves on the floor, FHead = one head of the Warden's hydra (its neck at 0,0,0), FBall = his moon of bone."""
from star import *
def metal(h,h2,s=1.):
    """forged metal with only faint wear (seen from far above, spots read as dirt)"""
    a,b=rgb(h),rgb(h2)
    def c(p,N,A,cv):
        k=mix(b,a,sm(-.5,.75,N[:,2]*.7-N[:,1]*.35+.6*(fbm(p,6,s)-.5))); k=mix(k,np.minimum(a*1.35+.12,1),sm(.55,.95,N[:,2]-N[:,1]*.25+.25*(fbm(p*V(1,.15,1),9,s+1,2)-.5))*.7); k=mix(k,b*.7,sm(.66,.80,fbm(p*V(1,.3,1),15,s+3))*.22); return mix(k,np.minimum(a*1.5+.2,1),.6*sm(.45,.9,cv)),k*.05
    return c
BN=bonec('F6ECD2','A08558',4.); IR=metal('6E7690','1C2030',3.); IRD=metal('4A4E62','12141E',5.); ST=metal('D4DEF0','59627E',3.); GD=metal('FFD660','8C5010',4.); BRZ=metal('E0A04C','5A3010',6.)
YU=np.stack([V(1,0,0),V(0,-1,0),V(0,0,-1)],-1).astype(np.float32)      # x across, y forward (-y), z through (down)
UPR=np.stack([V(1,0,0),V(0,0,1),V(0,-1,0)],-1).astype(np.float32)
def sym(P): return P+[(-x,y) for x,y in P[::-1] if abs(x)>1e-6]
def glowc(hot,mid,g=1.): return glow(hot,mid,g)
def edged(P,body,lit,mid,w0,w1_,g=.9,run=None):
    """a forged plate whose edge burns: lit at the outline, mid, then the metal; run(q) = lit marks on its face"""
    L_,M_=rgb(lit),rgb(mid); Pn=np.array(P,np.float32)
    def col(p,N,A,cv):
        k,gl=body(p,N,A,cv); q=np.stack([p[:,0],-p[:,1]],-1); d=-poly2(Pn,q); a=sm(w1_,w0,d); b=sm(w0,w0*.25,d); k=mix(k,M_,a); k=mix(k,L_,b); gl=gl*(1-a)[:,None]+M_*(a*g*.75)[:,None]+L_*(b*g*.5)[:,None]
        if run is not None: r=run(q); k=mix(k,L_,r); gl=gl*(1-r)[:,None]+mix(M_,L_,r*.5)*(r*g)[:,None]
        return k,gl
    return col
def ears2(P):
    """triangles of a flat outline, always cutting the roundest ear first (no slivers: a sliver gets no texels and turns black)"""
    P=[tuple(map(float,p)) for p in P]; ar=sum(P[i][0]*P[(i+1)%len(P)][1]-P[(i+1)%len(P)][0]*P[i][1] for i in range(len(P))); ix=list(range(len(P))); ix=ix if ar>0 else ix[::-1]; T=[]; cr=lambda a,b,c:(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
    def ang(a,b,c):
        r=[]
        for u,v,w in ((a,b,c),(b,c,a),(c,a,b)): x=np.subtract(v,u); y=np.subtract(w,u); r.append(np.arccos(np.clip(x@y/max(np.linalg.norm(x)*np.linalg.norm(y),1e-9),-1,1)))
        return min(r)
    while len(ix)>3:
        best=None
        for k in range(len(ix)):
            i,j,l=ix[k-1],ix[k],ix[(k+1)%len(ix)]; a,b,c=P[i],P[j],P[l]
            if cr(a,b,c)<=1e-9 or any(cr(a,b,P[m])>=0 and cr(b,c,P[m])>=0 and cr(c,a,P[m])>=0 for m in ix if m not in (i,j,l)): continue
            q=ang(a,b,c)
            if best is None or q>best[0]: best=(q,k,(i,j,l))
        if best is None: break
        T.append(best[2]); ix.pop(best[1])
    T.append(tuple(ix[:3])); return T
def fill(Q_,gap):
    """triangles over a flat outline with points inside it, `gap` apart, every edge of the outline kept: (points, triangles)"""
    from mathutils.geometry import delaunay_2d_cdt; from mathutils import Vector
    Q_=np.asarray(Q_,np.float32); n=len(Q_); lo,hi=Q_.min(0),Q_.max(0); G=np.array([(x+(j%2)*gap/2,y) for j,y in enumerate(np.arange(lo[1]+gap*.5,hi[1],gap*.87)) for x in np.arange(lo[0]+gap*.25,hi[0],gap)],np.float32).reshape(-1,2); G=G[-poly2(Q_,G)>gap*.42] if len(G) else G
    V,_,F,o,_,_=delaunay_2d_cdt([Vector(map(float,p)) for p in Q_]+[Vector(map(float,p)) for p in G],[(i,(i+1)%n) for i in range(n)],[list(range(n))],1,1e-5)
    if len(V)!=n+len(G): print('FILL: outline crosses itself',len(V),n+len(G)); return Q_,np.array(ears2(Q_))
    A_=np.array([tuple(v) for v in V],np.float32); t=np.array([f for f in F if len(f)==3]); a=A_[t]; s_=(a[:,1,0]-a[:,0,0])*(a[:,2,1]-a[:,0,1])-(a[:,1,1]-a[:,0,1])*(a[:,2,0]-a[:,0,0]); t=np.where((s_>0)[:,None],t,t[:,::-1])
    w=[o[i][0] for i in range(len(V))]; bk=np.empty(len(V),int); bk[w]=np.arange(len(V)); return A_[bk],np.array(w)[t]
def inset(P,bev):
    """the outline pulled in by bev; a corner that would cross another side is pulled in less"""
    n=len(P); O=[]; k=np.ones(n)
    for i in range(n): e1=P[i]-P[i-1]; e2=P[(i+1)%n]-P[i]; n1=np.array([-e1[1],e1[0]])/np.linalg.norm(e1); n2=np.array([-e2[1],e2[0]])/np.linalg.norm(e2); O.append((n1+n2)/max(1+n1@n2,.35)*bev)
    O=np.array(O); cr=lambda a,b,c:(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
    hit=lambda a,b,c,d:cr(a,b,c)*cr(a,b,d)<0 and cr(c,d,a)*cr(c,d,b)<0
    for _ in range(40):
        Q=P+O*k[:,None]; bad=set()
        for i in range(n):
            j=(i+1)%n
            if (Q[j]-Q[i])@(P[j]-P[i])<=.05*((P[j]-P[i])@(P[j]-P[i])): bad|={i,j}
            for l in range(n):
                m=(l+1)%n
                if hit(P[i],Q[i],Q[l],Q[m]) and i not in (l,m): bad|={i,l,m}
                if len({i,j,l,m})==4 and hit(Q[i],Q[j],Q[l],Q[m]): bad|={i,j,l,m}
        if not bad: break
        k[list(bad)]*=.86
    return Q.astype(np.float32)
def ground_low(P,th,bev,z,gap=.34):
    """its own low mesh: a thin edge, a ground bevel and a flat face, both sides"""
    P=np.array(P,np.float32); n=len(P); ar=sum(P[i][0]*P[(i+1)%n][1]-P[(i+1)%n][0]*P[i][1] for i in range(n)); P=P if ar>0 else P[::-1]; Q_=inset(P,bev)
    F_,T=fill(Q_,gap); m=len(F_); h=th*np.clip(-poly2(P,F_.astype(np.float32))/bev,.14,1.); a0,a1,b0,b1=0,n,n+m,2*n+m; v=np.concatenate([np.c_[P,np.full(n,th*.14)],np.c_[F_,h],np.c_[P,np.full(n,-th*.14)],np.c_[F_,-h]]).astype(np.float32); t=[(a1+a,a1+b,a1+c) for a,b,c in T]+[(b1+a,b1+c,b1+b) for a,b,c in T]
    for i in range(n): j=(i+1)%n; t+=[(i,j,a1+j),(i,a1+j,a1+i),(b0+i,b1+j,b0+j),(b0+i,b1+i,b1+j),(i,b0+j,j),(i,b0+i,b0+j)]
    return np.stack([v[:,0],-v[:,1],v[:,2]+z],-1).astype(np.float32),np.array(t,np.int32)[:,::-1].copy()
def plate_(P,th,col,bev=.05,z=0.):
    """a flat plate cut to P, thinning to its edge like a ground blade"""
    Pn=np.array(P,np.float32)
    def f(p): d=poly2(Pn,np.stack([p[:,0],-p[:,1]],-1)); t=np.maximum(th*np.clip(-d/bev,.12,1.),0); return np.maximum(d,np.abs(p[:,2]-z)-t)*.62
    s=slab(P,(0,0,z),YU,th*.8,col); s.f=f; s.col=col; s.low=ground_low(P,th,bev,z,max(.12,bev*1.2)); return s
def skl(c,r,R=None,ey=None): return Shape(skullf(c,r,R),skull_c(c,r,R,ey),.010,c,(r*1.15,)*3)
UPF=rot(-1.15,0,0)     # a skull on its back, looking up at the camera
# ---------------------------------------------------------------- the ballista bolt (2.9 m)
HB_=sym([(0,1.62),(.10,1.34),(.30,1.00),(.52,.60),(.36,.70),(.20,.76),(.13,.52)]); CY=('F2FEFF','3FC4FF')
def tw(p): return .012*np.sin(p[:,1]*42+np.arctan2(p[:,0],p[:,2])*2)
BO=[plate_(HB_,.085,edged(HB_,IR,CY[0],CY[1],.020,.075,1.,lambda q:sm(.020,.010,np.abs(np.abs(q[:,0])-.055*np.clip((1.45-q[:,1])/.4,0,1)))*sm(.62,.72,q[:,1])*sm(1.40,1.28,q[:,1])),.13),
 Shape(lambda p:cap(p,(0,-.66,0),(0,1.10,0),.085,.070)+tw(p),BN,.02,(0,.22,0),(.12,1.0,.12))]
for y in (-.50,.05,.62): BO.append(Shape(lambda p,y=y:cyl(p,(0,y,0),.112,.050,.015,None,1),GD,.004,(0,y,0),(.14,.07,.14)))
for i,(y,s) in enumerate([(.56,1.),(.78,.86),(.98,.70)]):
    F_=[(.06,0),(.44*s,-.20),(.50*s,-.34),(.06,-.13)]; F_=[(x,-y+b) for x,b in F_]
    for m in (1,-1): P=[(x*m,b) for x,b in F_]; P=P if m>0 else P[::-1]; BO.append(plate_(P,.026,edged(P,BN,CY[0],CY[1],.012,.040,.9),.05))
BO.append(skl((0,-.62,.055),.150,UPF@np.eye(3,dtype=np.float32),CY[1]))
# ---------------------------------------------------------------- the titan blade (5.2 m)
BL_=sym([(0,5.20),(.16,4.70),(.27,4.10),(.31,3.0),(.30,1.6),(.36,1.05)]); GO=('FFFBE2','FFC23A')
def runes(q): y=(q[:,1]-1.35)/.42; i=np.floor(y); f=y-i-.5; x=q[:,0]/.12; a=np.abs(np.abs(x)+np.abs(f)*1.6-.62); b=np.abs(x+(hsh(i,1.)-.5)*1.2); r=np.minimum(a,np.where(np.abs(f)<.30,b*1.1,9)); return sm(.15,.07,r)*(np.abs(x)<.85)*(i>=0)*(i<7)
def fuller(q): return sm(.016,.008,np.abs(np.abs(q[:,0])-.145))*sm(1.1,1.3,q[:,1])*sm(4.75,4.4,q[:,1])
BD=[plate_(BL_,.080,edged(BL_,ST,GO[0],GO[1],.030,.085,.95,lambda q:np.maximum(runes(q),.7*fuller(q))),.15)]
GU=sym([(0,1.16),(.26,1.10),(.62,1.22),(.92,1.52),(.86,1.14),(.60,.92),(.24,.86)]); BD.append(plate_(GU,.120,edged(GU,GD,'FFF2B8','E08A1C',.016,.035,.12),.07))
BD.append(Shape(lambda p:cap(p,(0,-.86,0),(0,-.10,0),.085)+tw(p),hide('7A2430','2A0A12',4.),.01,(0,-.48,0),(.12,.5,.12))); BD.append(Shape(lambda p:sph(p,(0,-.02,0),.150),GD,.01,(0,-.02,0),(.17,)*3)); BD.append(skl((0,-1.03,.085),.215,UPF,'FFB02E'))
# ---------------------------------------------------------------- the aegis (2.4 m across)
RA=.98
def dome_(p): r=np.hypot(p[:,0],p[:,1]); R_=2.6; d=ln(p-V(0,0,-R_+.26))-R_; return np.maximum(np.maximum(np.abs(d+.05)-.05,r-RA)*.95,-p[:,2]-.16)
def aeg(p,N,A,cv):
    r=np.hypot(p[:,0],p[:,1]); a=np.arctan2(p[:,0],-p[:,1]); k,g=ST(p,N,A,cv); red=metal('C8283A','4A0A16',7.); kr,_=red(p,N,A,cv); w=np.abs(np.modf(a*8/(2*PI)+20.5)[0]-.5); s=sm(.0,.02,(.30-w*.9)-(np.abs(r-.58)/.30)*.30); m=sm(.34,.36,r)*sm(.86,.84,r); k=mix(k,kr,m*(1-s)); k=mix(k,rgb('FFD660'),m*sm(.02,.0,np.abs((.30-w*.9)-(np.abs(r-.58)/.30)*.30))); l=sm(.022,.010,np.abs(r-.35))+sm(.022,.010,np.abs(r-.85)); l=np.clip(l,0,1); return mix(k,rgb('FFE28A'),l),g+rgb('FFB02E')*(l*.8)[:,None]
SH=[Shape(dome_,aeg,0.,(0,0,.06),(1.02,1.02,.26)),Shape(lambda p:torus(p,(0,0,.075),RA,.075,None,2)+.010*np.sin(np.arctan2(p[:,0],p[:,1])*28),GD,.02,(0,0,.075),(1.10,1.10,.12))]
SH[1].low=(lambda m:m)(None) if False else None
def ring_low(R,t,z,n=28,k=5):
    v=[];tr=[]
    for i in range(n):
        a=2*PI*i/n
        for j in range(k): b=2*PI*j/k; v.append(((R+t*np.cos(b))*np.cos(a),(R+t*np.cos(b))*np.sin(a),z+t*np.sin(b)))
    for i in range(n):
        for j in range(k): a,b,c,d=i*k+j,((i+1)%n)*k+j,((i+1)%n)*k+(j+1)%k,i*k+(j+1)%k; tr+=[(a,b,c),(a,c,d)]
    return np.array(v,np.float32),np.array(tr,np.int32)
SH[1].low=ring_low(RA,.080,.075)
for i in range(8):
    a=2*PI*(i+.5)/8; o=outer(a) if 'outer' in globals() else V(np.sin(a),-np.cos(a),0); c=o*(RA+.02)+V(0,0,.06); t=V(-o[1],o[0],0); P=[(-.13,0),(.13,0),(.05,.20),(0,.40),(-.05,.20)]; R=np.stack([t,o,np.cross(t,o)],-1).astype(np.float32); SH.append(cut(slab(P,tuple(c),R,.036,C('FFFFFF')),'A8741E','FFE08A','FFFDEE',.03,.07,.5))
SH.append(skl((0,-.02,.235),.300,UPF,'FFC23A'))
for m in (1,-1): SH.append(rhorn([(m*.20,.10,.28),(m*.40,.16,.34),(m*.52,.02,.36),(m*.50,-.14,.34)],.080,.014,lambda p,N,A,cv,u:(mix(rgb('8A6236'),rgb('FFF4D8'),sm(.0,.7,u)),G0(p)),6,.012,False))
# ---------------------------------------------------------------- Worldsplitter (3.0 m)
RD=('FFF0B0','FF5A14')
BX=[(.14,.26),(.42,.30),(.70,.50),(.90,.86),(1.06,1.10),(1.22,.80),(1.33,.40),(1.36,.0),(1.33,-.40),(1.22,-.80),(1.06,-1.10),(.90,-.86),(.70,-.50),(.42,-.30),(.14,-.26)]
def cracks_(q):
    p=np.stack([q[:,0],q[:,1],q[:,0]*0],-1); a=np.arctan2(q[:,1],np.abs(q[:,0])); r=np.hypot(q[:,0],q[:,1]); w=a*2.6+2.2*(fbm(p,2.6,3,3)-.5)+.25; e=np.abs(np.modf(w+20)[0]-.5)*r*.40; return sm(.018,.006,e)*sm(.45,.75,r)*sm(.52,.60,fbm(p,2.2,8,2)+.25*(r-.6))
AXB=metal('565B72','191B26',5.)
def axc(P):
    c0=edged(P,AXB,RD[0],RD[1],.030,.115,1.,cracks_)
    def col(p,N,A,cv):
        k,g=c0(p,N,A,cv); k2,_=AXB(p,N,A,cv); r=np.hypot(p[:,0],p[:,1]*.92); q=np.stack([np.abs(p[:,0]),-p[:,1]],-1); r=np.hypot(q[:,0]-.30,q[:,1]*.96); o=sm(.80,.90,r); cr=cracks_(np.stack([p[:,0],-p[:,1]],-1)); m=np.maximum(o,cr); k2=k2*(1.-.35*sm(.02,.0,np.abs(r-.74)))[:,None]; b=sm(.030,.012,np.abs(np.hypot(q[:,0]-.1,q[:,1])-.52)); k2=mix(k2,rgb('B07A34'),b*.9)
        return mix(k2,k,m),g*m[:,None]
    return col
AX=[]
for m in (1,-1): P=[(x*m,y) for x,y in BX]; P=P[::-1] if m>0 else P; AX.append(plate_(P,.115,axc(P),.20))
AX+=[Shape(lambda p:cap(p,(0,-.62,0),(0,1.52,0),.095,.080)+tw(p),wood_ if 'wood_' in globals() else hide('6A4226','24120A',5.),.02,(0,.45,0),(.13,1.2,.13))]
for y in (-.40,.40,.95,1.40): AX.append(Shape(lambda p,y=y:cyl(p,(0,y,0),.130,.055,.015,None,1),BRZ,.004,(0,y,0),(.15,.07,.15)))
TP=sym([(0,1.12),(.10,.82),(.13,.56)]); AX.append(plate_(TP,.075,edged(TP,IRD,RD[0],RD[1],.016,.050,1.),.09)); AX.append(skl((0,0,.10),.300,UPF,'FF7A1E'))
for m in (1,-1): AX.append(rhorn([(m*.20,.12,.12),(m*.44,.24,.20),(m*.60,.12,.26),(m*.62,-.06,.26)],.085,.014,lambda p,N,A,cv,u:(mix(rgb('4A3A34'),rgb('E8D8B8'),sm(.1,.8,u)),G0(p)),6,.012,False))
# ---------------------------------------------------------------- the thunder (4.6 m)
def tz(P,x0=0.,y0=0.,y=0.,s=1.,m=1): return [(x0+a*s*m,y0+b*s) for a,b in (P if m>0 else P[::-1])]
T1=[(0,0),(.34,1.02),(.10,.98),(.52,2.02),(.20,1.96),(.66,3.10),(.30,3.02),(.72,4.60),(.02,4.60),(-.16,2.74),(.10,2.84),(-.26,1.72),(.04,1.80),(-.22,.80),(.02,.86)]
BZ=lambda s,w:cut(s,'2A5CFF','8EE0FF','FFFFFF',w*.22,w*.62,1.)
def zt(P,y,w,R=UPR): return BZ(slab(P,(0,y,0),R,.055,C('BFE8FF'),False,.012),w)
TH=[zt(T1,0,.30),zt(tz([(0,0),(.30,.42),(.16,.44),(.60,1.02),(.02,.66),(.14,.62)],.20,1.10,0,1.),-.05,.16),zt(tz([(0,0),(.34,.40),(.18,.44),(.66,.96),(.04,.66),(.16,.60)],-.10,2.05,0,1.1,-1),.05,.17),zt(tz([(0,0),(.26,.36),(.14,.38),(.52,.86),(.02,.56),(.12,.52)],.42,2.60,0,1.),.04,.14)]
# ---------------------------------------------------------------- the ice (1.3 m)
def icec(p,N,A,cv): F=np.round(N*2.2)/2.2; t=np.clip(.35+.45*F[:,2]-.25*F[:,1]+.20*np.sin(9*F[:,0]+5*F[:,2]),0,1); z=np.clip(p[:,2]/1.2,0,1); k=mix(rgb('1E6CE0'),rgb('A8ECFF'),t); k=mix(k,rgb('FFFFFF'),.75*sm(.35,1.,z)*t+.4*sm(.3,.9,cv)); return k,mix(rgb('1E7CFF'),rgb('BFF6FF'),z)*(.25+.45*z)[:,None]
IC=[shard((0,0,-.06),(.06,-.10,1.28),.190,icec,False,.42,.80,1.,1.,.0),shard((.10,.02,-.06),(.60,-.06,.92),.140,icec,False,.42,.80,2.),shard((-.10,.0,-.06),(-.56,-.16,.86),.135,icec,False,.42,.80,3.),shard((.02,.10,-.06),(.22,.52,.74),.120,icec,False,.42,.80,4.),shard((-.04,-.06,-.06),(-.16,-.56,.66),.115,icec,False,.42,.80,5.),shard((.06,-.04,-.06),(.40,-.46,.50),.090,icec,False,.42,.80,6.),shard((-.08,.08,-.06),(-.40,.40,.56),.095,icec,False,.42,.80,7.)]
# ---------------------------------------------------------------- a hydra's head (1.2 m)
TL_=('EAFFF6','1EE6BC'); SCL=hide('2E8A78','0A2A2C',3.)
def scaly(p,N,A,cv):
    k,g=SCL(p,N,A,cv); e,i,j,h=scale_uv(p[:,1]+3.,p[:,0]/.20,.20,.075,.085); k=k*(.62+.55*sm(0,.8,e))[:,None]; b=sm(-.2,-.7,N[:,2]); return mix(k,rgb('D8C89A'),b*.8),g
def headf(p):
    q=mir(p); d=U(ell(p,(0,-.30,.05),(.250,.300,.165)),ell(p,(0,-.66,.045),(.165,.330,.095)),.10); d=U(d,cap(p,(0,.05,0),(0,-.20,.02),.165,.19),.08); d=U(d,ell(q,(.150,-.36,.150),(.075,.150,.050)),.04); d=S(d,ell(q,(.170,-.44,.118),(.040,.085,.050)),.02); d=S(d,ell(q,(.050,-.945,.085),(.022,.030,.022)),.01); return d
def jawf(p): q=loc(p,(0,-.22,-.06),rot(.42,0,0)); return U(ell(q,(0,-.38,-.05),(.150,.400,.060)),cap(q,(0,-.05,0),(0,-.25,-.03),.12,.10),.05)
def jawc(p,N,A,cv): k,g=scaly(p,N,A,cv); q=loc(p,(0,-.22,-.06),rot(.42,0,0)); m=sm(-.03,.0,q[:,2]); return mix(k,rgb('8A1E3A'),m*.9),g
HY=[Shape(headf,scaly,0.,(0,-.42,.05),(.30,.62,.26)),Shape(jawf,jawc,.01,(0,-.50,-.22),(.20,.52,.30)),Shape(lambda p:ell(mir(p),(.172,-.44,.118),(.036,.070,.040)),glow(TL_[0],TL_[1],1.),0.,(0,-.44,.12),(.22,.09,.06))]
for i,(x,y,l) in enumerate([(.082,-.90,.16),(.125,-.76,.11),(.138,-.62,.10),(.030,-.955,.09)]): HY.append(rhorn([(x,y,.03),(x*1.02,y-.02,-l*.6),(x*.98,y+.02,-l)],.026,.004,lambda p,N,A,cv,u:(mix(rgb('B89A60'),rgb('FFFBEA'),u),G0(p)),0,0.,True,3))
for (a,b,c,r) in [((.12,-.16,.16),(.24,.10,.30),(.26,.42,.34),.060),((.20,-.14,.06),(.34,.08,.10),(.42,.32,.08),.045)]: HY.append(rhorn([a,b,c],r,.008,lambda p,N,A,cv,u:(mix(rgb('5A4630'),rgb('FFF0CC'),sm(.1,.9,u)),rgb('1EE6BC')*(.25*sm(.7,1.,u))[:,None]),7,.010,True))
for i in range(4): y=-.50+i*.19; HY.append(rhorn([(0,y,.13+.03*(i>0)),(0,y+.07,.24+.02*i),(0,y+.18,.27+.02*i)],.040,.006,lambda p,N,A,cv,u:(mix(rgb('0E6A5C'),rgb('9CFFE4'),u),rgb('1EE6BC')*(.7*u)[:,None]),0,0.,False,3))
HY.append(Shape(lambda p:torus(p,(0,.10,0),.165,.050,None,1),GD,.01,(0,.10,0),(.23,.07,.23)))
# ---------------------------------------------------------------- the moon of bone (1.7 m)
BR_=.64; MU=rot(-.95,0,0)
def moonc(p,N,A,cv):
    k,g=skull_c((0,0,0),BR_,MU,'2EF2CC')(p,N,A,cv); q=loc(p,(0,0,0),MU)/BR_; a=np.arctan2(q[:,0],q[:,2]-.5); r=np.hypot(q[:,0]*1.,(q[:,1]+.2)); w=np.abs(fbm(q,2.6,4,3)-.5); c=sm(.022,.008,w)*sm(.25,.55,q[:,2]); k=mix(k,rgb('EFFFFA'),c); return k,g+rgb('1EE6BC')*(c*.9)[:,None]
MB=[Shape(skullf((0,0,0),BR_,MU),moonc)]
def brow(p): q=mir(loc(p,(0,0,0),MU)/BR_); return U(cap(q,(.10,-.80,.26),(.62,-.66,.52),.115,.075),cap(q,(.44,-.70,-.22),(.70,-.42,.02),.110,.090),.02)*BR_*.95
MB.append(Shape(brow,lambda p,N,A,cv:(BNE(p,N,A,cv)[0]*.96,G0(p)),.020))
def bandm(p): q=loc(p,(0,0,0),MU)/BR_; d=skullf((0,0,0),BR_,MU)(p)-.028; return np.maximum(d,(np.abs(q[:,2]-.56)-.075)*BR_)*.9
def bandk(p,N,A,cv): k,g=IR(p,N,A,cv); q=loc(p,(0,0,0),MU)/BR_; a=np.arctan2(q[:,0],-q[:,1]); e=np.hypot((np.modf(a*14/(2*PI)+20)[0]-.5)*.42,(q[:,2]-.56)); return mix(k,rgb('FFD660'),sm(.050,.035,e)),g
MB.append(Shape(bandm,bandk,.004))
for i in range(9):
    a=2*PI*i/9; o=MU@V(np.sin(a)*.80,-np.cos(a)*.86,.56)*BR_; d=MU@V(np.sin(a),-np.cos(a),.30); d/=np.linalg.norm(d); MB.append(shard(tuple(o),tuple(o+d*.36),.085,lambda p,N,A,cv:ST(p,N,A,cv),False,.86,1.,i))
for a,b in ((.55,.95),(-.55,.95),(0.,.98)): o=MU@V(np.sin(a)*.60,.10,b)*BR_; d=MU@V(np.sin(a),.1,1.); d/=np.linalg.norm(d); MB.append(shard(tuple(o),tuple(o+d*.32),.080,lambda p,N,A,cv:ST(p,N,A,cv),False,.86,1.,3.+a))
QM={'FBolt':PT(BO,(-.62,-1.70,-.18),(.62,1.42,.30),.0130,700,1.,.034,aow=.5,locks=BO),'FBlade':PT(BD,(-1.0,-5.28,-.32),(1.0,.12,.42),.0170,620,.80,.022,aow=.4,locks=BD),
 'FShield':PT(SH,(-1.52,-1.52,-.20),(1.52,1.52,.66),.0150,1300,.95,.024,aow=.6,locks=SH),'FAxe':PT(AX,(-1.46,-1.24,-.24),(1.46,1.66,.52),.0155,1000,.95,.022,aow=.5,locks=AX),
 'FThunder':PT(TH,(-1.0,-.16,-.06),(1.3,.16,4.70),.0150,260,.40,.020,aow=.2,locks=TH),'FIce':PT(IC,(-.78,-.74,-.08),(.80,.74,1.34),.0110,320,.75,.045,aow=.5,locks=IC),
 'FHead':PT(HY,(-.52,-1.06,-.56),(.52,.60,.50),.0095,1300,1.05,.018,aow=.6,locks=HY),'FBall':PT(MB,(-1.08,-1.08,-1.08),(1.08,1.08,1.12),.0140,1300,1.,.026,aow=.6)}
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); only=sys.argv[2].split(',') if len(sys.argv)>2 and sys.argv[2] else list(QM); q={k:dict(QM[k]) for k in only}
    if T<=1024:
        for v in q.values(): v['h']*=1.35
    for v in q.values():
        if 'locks' in v and all(hasattr(x,'low') for x in v['locks']): v['low']=join_([x.low for x in v['locks']])
        elif 'locks' in v: v['low']=with_locks(v['locks'],v['lo'],v['hi'],v['h'],v['tris'])
        v['round']=True
    lo,files=finish(q,T,'forms' if T>1024 else 'formst','out',None,.8)
    if T>1024: webp(files,'out/forms'); export(list(lo.values()),'out/forms.glb')
    at={'FBolt':(-4.6,.4),'FBlade':(-2.6,2.0),'FShield':(-.2,1.5),'FAxe':(2.9,1.2),'FThunder':(5.4,1.4),'FIce':(-.9,-1.6),'FHead':(1.1,-1.3),'FBall':(3.2,-1.7)}
    for k in only: lo[k].location=(at[k][0],at[k][1],0)
    if len(only)==1: lo[only[0]].location=(0,0,0)
    d=dict(FBolt=5,FBlade=9,FShield=5,FAxe=5,FThunder=8,FIce=3.4,FHead=3,FBall=4)[only[0]] if len(only)==1 else 17
    for n,(az,el) in dict(a=(0,55),b=(35,25)).items(): shot(f'out/fm_{n}.png',{'FThunder':(0,0,2.2),'FBlade':(0,-2.5,0)}.get(only[0] if len(only)==1 else '',(0,0,0)),d,az,el,(1100,800),62,10)
