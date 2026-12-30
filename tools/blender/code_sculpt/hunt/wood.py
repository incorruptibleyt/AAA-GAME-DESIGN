"""The Wildwood (Hunter's Week): a haunted wood grown through the crypt. A tree in two pieces (foot and trunk: the trunk falls when the Bone Stag runs into it),
roots and ivy for the walls, a standing stone, ferns, foxfire caps, a hunter's lantern, a drift of leaves.
Front -y, z up, metres; 0,0,0 = the foot of each piece (the trunk: the break)."""
from stag import *
STONE=C('8C9A98','4C5A60',7,3); IRON=metal('6E7080','2C2C38',4)
def bark(p,N,A,cv):
    a=np.arctan2(p[:,1],p[:,0]); g=fbm(p*V(1,1,.22),11,3,3); k=mix(rgb('2E2019'),rgb('8A6242'),sm(.28,.70,g)); k=mix(k,rgb('B08A60'),.5*sm(.2,1.,cv)); m=sm(.45,.68,fbm(p,4.5,21,3))*sm(-.2,.7,N[:,2]+.35*np.sin(a*2+1)); return mix(k,moss(p,N,A,cv)[0],m*.9),G0(p)
def heart(p,N,A,cv): r=ln(p[:,:2]); k=mix(rgb('F0C588'),rgb('B9803F'),.5+.5*np.sin(r*75)); return k,G0(p)
def ridg(p,k=9): a=np.arctan2(p[:,1],p[:,0]); return .020*np.abs(np.sin(a*k*.5+p[:,2]*1.7+1.3*fbm(p,2.5,4,2)))
HB=.52            # where it breaks
def trr(z): return .335+.17*np.exp(-z*5.2)-.045*np.clip(z,0,2.6)
def broke(p,s): a=np.arctan2(p[:,1],p[:,0]); return s*(p[:,2]-HB-.10*np.abs(np.modf(a/(2*PI)*7+10)[0]-.5)*2-.05*np.sin(a*3)+.05)
def cx(z): return .10*np.sin(z*1.5)
def trunkf(p): z=p[:,2]; r=np.hypot(p[:,0]-cx(z),p[:,1]-.05*np.sin(z*2.3)); return (r-trr(z)+ridg(p))*.80
ROOTS=[]
for i,(a,L) in enumerate(((.2,1.0),(1.25,.85),(2.3,1.05),(3.35,.90),(4.3,1.05),(5.35,.88))):
    d=V(np.cos(a),np.sin(a),0); e=V(-np.sin(a),np.cos(a),0)*(.14 if i%2 else -.12); pts=curve([tuple(d*.16+V(0,0,.42)),tuple(d*.42+V(0,0,.18)),tuple(d*.70*L+e*.6+V(0,0,.07)),tuple(d*1.0*L+e+V(0,0,-.03))],5); m=len(pts); rr=[.175-.135*(j/(m-1))**.8 for j in range(m)]; ROOTS.append((pts,rr))
def rootsf(p): return un([tube(p,a,b,.03) for a,b in ROOTS],.05)+.012*(fbm(p,13,3,2)-.5)
FOOT=[Shape(lambda p:np.maximum(U(trunkf(p),rootsf(p),.10),broke(p,1.)),lambda p,N,A,cv:(lambda b,h,w:(mix(b[0],h[0],w),G0(p)))(bark(p,N,A,cv),heart(p,N,A,cv),sm(-.035,-.012,broke(p,1.))*sm(.1,.5,np.abs(N[:,2]))))]
def shelf(c,r,a): R=rot(0,0,a); return Shape(lambda p:(lambda q:np.maximum(ell(q,(0,-.02,0),(r,r*.85,r*.42)),-q[:,2]-.01))(loc(p,c,R)),glowc(.85),0.,c,(r*1.2,)*3)
FOOT+=[shelf((.10,-.42,.30),.13,0.),shelf((-.10,-.43,.17),.10,-.2),shelf((.40,.10,.26),.11,1.6)]
BR=[([(.06,0,2.05),(.36,-.06,2.42),(.62,-.10,2.86)],.135),([(.02,0,1.75),(-.32,.05,2.05),(-.66,.02,2.36)],.125),([(.05,.02,2.1),(.0,.22,2.55),(-.12,.30,3.0)],.120),([(.10,0,1.35),(.34,-.16,1.55),(.52,-.24,1.86)],.085)]
def brf(p): return un([tube(p,curve(c,4),[r*(1-.62*(j/8.)) for j in range(9)],.02) for c,r in BR],.03)
def knot(p): return ell(p,(.06,-.33,1.10),(.115,.16,.165))      # a hollow with a light in it
TRUNK_=lambda p:S(np.maximum(U(np.maximum(trunkf(p),p[:,2]-2.25),brf(p),.10),broke(p,-1.)),knot(p),.04)
def trunk_c(p,N,A,cv): b,_=bark(p,N,A,cv); w=sm(-.035,-.012,broke(p,-1.))*sm(.1,.5,np.abs(N[:,2])); k=mix(b,heart(p,N,A,cv)[0],w); d=sm(.05,-.01,knot(p)); k=mix(k,rgb('123A34'),d); return k,mix(G0(p),GL,d*.55*sm(-.22,-.05,p[:,1]+0*d))
up=lambda sh:[_mv(s) for s in sh]
def _mv(s): # the trunk's own 0,0,0 is the break
    o=V(0,0,HB); f=s.f; col=s.col; t=Shape(lambda p:f(p+o),lambda p,N,A,cv:col(p+o,N,A,cv),s.k,None if s.c is None else tuple(V(*s.c)-o),s.h)
    if hasattr(s,'low'): t.low=(s.low[0]-o,s.low[1])
    return t
def bunch(c,n,sd,L=.30,sp=.24):     # a handful of leaves
    r=np.random.RandomState(sd); return [leaf(tuple(V(*c)+V(*(r.rand(3)*2-1))*sp*V(1,1,.6)),L*(.8+.4*r.rand()),L*.30,rot(r.rand()*1.6-.8,r.rand()*1.6-.8,r.rand()*6.3)) for _ in range(n)]
TR=[Shape(TRUNK_,trunk_c),Shape(lambda p:ell(p,(.06,-.24,1.08),(.06,.05,.09)),glowc(1.))]
TR+=[shelf((-.20,-.27,.86),.10,-.6),shelf((.26,-.18,1.52),.09,.9)]
for i,(c,_) in enumerate(BR): TR+=bunch(c[-1],8 if i<3 else 5,20+i)+bunch(c[1],3,40+i,.26,.18)
TRUNK=up(TR)
# ---- the wall's roots: hangs from the top edge at 0,0,2.2; back at y 0
RT=[]
rs=np.random.RandomState(9)
for i in range(7):
    x=-.70+1.4*i/6.; x2=x+.75*(rs.rand()-.5); x3=x2+.9*(rs.rand()-.5); pts=curve([(x*.8,-.04,2.25),(x,-.16,1.75),(x2,-.13,1.05),(x3,-.20,.42),(x3+.25*(rs.rand()-.5),-.34,-.03)],5); m=len(pts); w=.060+.075*rs.rand(); RT.append((pts,[w*(1.05-.35*np.sin(PI*j/(m-1))) for j in range(m)]))
def rwall(p): return un([tube(p,a,b,.02) for a,b in RT],.04)+.012*(fbm(p,12,3,2)-.5)
def rw_low(): return join_([tube_mesh([a[j] for j in range(0,len(a),3)]+[a[-1]],[b[j]*1.04 for j in range(0,len(b),3)]+[b[-1]*.8],6) for a,b in RT])
RWS=Shape(rwall,bark); RWS.low=rw_low()
WALL=[RWS]
for i in range(9): x=-.75+1.5*rs.rand(); z=2.2-.55*rs.rand(); L=.45+.5*rs.rand(); WALL.append(flame([(x,-.14,z),(x+.03,-.25,z-L*.5),(x-.02,-.20,z-L)],.085,.034,moss,0.,5,False,(1,0,0)))
WALL+=bunch((.35,-.24,1.65),5,71,.28,.26)+bunch((-.45,-.24,1.15),5,72,.28,.24)
WALL+=[shelf((-.30,-.24,.62),.12,0.),shelf((-.18,-.25,.44),.09,.1),shelf((.42,-.24,.95),.11,0.),shelf((.50,-.23,1.12),.08,0.)]
# ---- a standing stone with an antler cut into its face, lit from inside
def stonef(p): t=np.clip(p[:,2]/1.75,0,1); q=p*V(1,1.25,1); p=p-np.stack([.05*np.sin(t*2),0*t,0*t],-1).astype(np.float32); return np.maximum(box(p,(0,0,.84),(.40,.23,.92),.14,rot(.05,.04,0))+.05*(fbm(p,3.2,4,3)-.5)+.03*t,-p[:,2]-.02)
def ant2(x,z):   # the drawing: two antlers over a mark
    x=np.abs(x); q=np.stack([x,z],-1)
    def seg(a,b): a,b=np.array(a),np.array(b); t=np.clip(((q-a)@(b-a))/((b-a)@(b-a)),0,1); return np.sqrt(((q-a-t[:,None]*(b-a))**2).sum(-1))
    return np.min([seg(a,b) for a,b in (((0,.62),(.05,.80)),((.05,.80),(.17,.98)),((.17,.98),(.21,1.22)),((.075,.84),(.055,1.02)),((.15,.95),(.10,1.16)),((.19,1.08),(.27,1.16)),((0,.62),(.045,.52)),((.045,.52),(0,.40)))],0)
def stone_c(p,N,A,cv):
    k,_=STONE(p,N,A,cv); m=sm(.35,.62,fbm(p,4,8,3)+.35*N[:,2]); k=mix(k,moss(p,N,A,cv)[0],m*.85*(ant2(p[:,0],p[:,2])>.07)); h=sm(.032,.016,ant2(p[:,0],p[:,2]))*(N[:,1]<-.4); return mix(k,mix(GL,GL2,.4),h),mix(G0(p),GL,h)
STN=[Shape(stonef,stone_c)]
# ---- ferns: fronds round a middle
FE_=[]
for i in range(9):
    a=2*PI*i/9.+.2*(i%2); d=V(np.cos(a),np.sin(a),0); L=.52+.14*(i%3); FE_.append(flame([tuple(d*.03+V(0,0,.01)),tuple(d*L*.5+V(0,0,.36)),tuple(d*L+V(0,0,.20-.05*(i%2)))],.085,.018,silk('1C5230','A6D24C',(0,0,0),.75,3.+i),0.,6,False,tuple(np.cross(d,V(0,0,1)))))
FERN=FE_+[Shape(lambda p:ell(p,(0,0,.0),(.12,.12,.07)),moss)]
# ---- foxfire caps
def capm(x,y,r,h): return [Shape(lambda p:cap(p,(x*.9,y*.9,-.01),(x,y,h),r*.30,r*.24),C('E8F4E4','9FC2B0',9,2,.25),0.,(x,y,h/2),(r,r,h*.7)),Shape(lambda p:np.maximum(ell(p,(x,y,h),(r,r,r*.80)),h-r*.12-p[:,2]),glowc(.95),0.,(x,y,h+r*.3),(r*1.2,)*3)]
SHR=sum([capm(*c) for c in ((0,0,.15,.30),(.22,.08,.11,.19),(-.17,.13,.12,.22),(.09,-.19,.09,.13),(-.16,-.13,.08,.10))],[])
# ---- the hunter's lantern on a crook
LP=curve([(0,0,-.02),(.02,0,.9),(0,0,1.62),(-.10,0,1.90),(-.30,0,1.92),(-.38,0,1.74)],5)
def cage_(p): q=p-V(-.38,0,1.42); return un([cyl(q,(0,0,.17),.115,.022,.01),cyl(q,(0,0,-.17),.12,.022,.01),cap(q,(0,0,.18),(0,0,.30),.028),cap(q,(0,0,.20),(0,0,.24),.075,.03)]+[cap(q,(np.cos(a)*.10,np.sin(a)*.10,-.16),(np.cos(a)*.10,np.sin(a)*.10,.16),.013) for a in PI/4+np.arange(4)*PI/2])
LAN=[Shape(lambda p:tube(p,LP,[.052-.018*j/(len(LP)-1) for j in range(len(LP))]),lambda p,N,A,cv:(wood(p,2,rgb('8A5A34'),rgb('3E2416'),9.),G0(p))),Shape(cage_,IRON),
 Shape(lambda p:ell(p,(-.38,0,1.42),(.078,.078,.125)),C('FFE9A0','FF9A2A',7,1,1.)),Shape(lambda p:un([ell(p,(0,0,.02),(.20,.17,.07)),ell(p,(.12,.06,.03),(.10,.10,.07))],.03),moss)]
LAN[0].low=tube_mesh([LP[j] for j in range(0,len(LP),2)],[(.052-.018*j/(len(LP)-1))*1.05 for j in range(0,len(LP),2)],6)
LAN+=[leaf((.05,-.05,1.02),.22,.07,rot(.6,.2,.5)),leaf((-.05,-.05,.90),.20,.065,rot(.6,-.3,2.4))]
# ---- a drift of leaves
LV=bunch((0,0,.31),22,5,.26,.52); 
for s in LV: s.low[0][:,2]=np.clip(s.low[0][:,2]*.35+.02,.006,.2)
def flat(s): f=s.f; c=s.c; t=Shape(lambda p:f(np.stack([p[:,0],p[:,1],(p[:,2]-.02)/.35],-1))*.35,s.col,0.,(c[0],c[1],c[2]*.35+.02),s.h); t.low=s.low; return t
LEAV=[flat(s) for s in LV]
QW={'WFoot':P(FOOT,(-1.12,-1.12,-.08),(1.12,1.12,.76),.0125,1000,.85),'WTrunk':P(TRUNK,(-1.10,-.72,-.12),(1.10,.80,2.90),.0135,1300,.85),
 'WWall':P(WALL,(-1.42,-.50,-.08),(1.42,.08,2.36),.0125,10,.85,.03),'WStone':P(STN,(-.56,-.42,-.04),(.56,.42,1.86),.0125,420,.9),
 'WFern':P(FERN,(-.80,-.80,-.02),(.80,.80,.55),.0095,40,.7,.02),'WShroom':P(SHR,(-.34,-.34,-.02),(.38,.32,.46),.0075,520,.7,.014),
 'WLantern':P(LAN,(-.56,-.24,-.03),(.26,.24,2.00),.0085,800,.7,.016),'WLeaves':P(LEAV,(-.80,-.80,-.02),(.80,.80,.22),.0085,10,.8,.03)}
for k in ('WLeaves','WWall'):      # (nothing but pieces with a low mesh of their own)
    c={'WLeaves':LEAV,'WWall':[s for s in WALL if hasattr(s,'low')]}[k]; f=QW[k]['f']; ex=[s for s in {'WLeaves':[],'WWall':WALL}[k] if not hasattr(s,'low')]; lo_,hi_=QW[k]['lo'],QW[k]['hi']
    QW[k]['low']=lambda c=c,f=f,ex=ex,lo_=lo_,hi_=hi_:join_([fixn(s.low,s.f) for s in c]+([lower(*mesh(model(ex)[0],lo_,hi_,.0125),300)] if ex else []))
POS=dict(WFoot=(0,0,0),WTrunk=(0,0,HB),WWall=(-2.4,.4,0),WStone=(2.0,.2,0),WFern=(1.3,-1.2,0),WShroom=(-1.1,-1.3,0),WLantern=(2.9,-.7,0),WLeaves=(0,-1.7,0))
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); only=sys.argv[2].split(',') if len(sys.argv)>2 else list(QW); q={k:QW[k] for k in only}; full=len(only)==len(QW)
    lo,files=finish(q,T,'wood' if full and T>1000 else 'wd','out',None,.8)
    if full and T>1000: export(list(lo.values()),'out/wood.glb')
    for n in lo: lo[n].location=POS[n]
    shot('/tmp/s1.png',(.2,-.3,1.2),9.5,12,16,(1000,700),45,8); shot('/tmp/s2.png',(.2,-.3,.9),9.5,-15,50,(1000,700),45,8)
