"""Lantern Night's place, the red-lantern rooftop: pillar, great drum, big lantern, bone lion, rocket crate, small lantern, moon window, incense burner. z up, front -y, metres."""
from comps import *
import sys, build
_ao=build.ao
def alone():
    """each part shaded by itself: they are baked on one spot but never stand on it together"""
    build.paint.__globals__['ao']=lambda fs,P,N,ds=(.02,.05,.1,.18,.3):_ao([_cur[0]],P,N,ds)
_cur=[None]
_grad=build.grad
def _g(f,P,e=.003): _cur[0]=f; return _grad(f,P,e)
build.paint.__globals__['grad']=_g
RL,RD=rgb('D22A20'),rgb('8A0F12')
def lacq(p,N,A,cv): k=mix(RD,RL,sm(.25,.75,fbm(p*V(1,1,.25),5,3))); k=mix(k,rgb('FF7A58'),.35*sm(.3,1.,cv)); return k,G0(p)
STONE=C('8E93A8','5C6076',9,4); WOODD=C('4A2A1C','2A1610',14,3,0.,(1,1,.2)); INK=C('1E1622','120C16',7,2)
JADE=C('2E9A86','14564E',8,5); PAPER=lambda p,N,A,cv:(lambda k:(k,k))(rgb('FF5A2A')*np.ones((len(p),1)))
def cy(p,c,r,h,rd=.02): return cyl(p,c,r,h,rd)
def ptorus(z,r,t): return lambda p:torus(p,(0,0,z),r,t,None,2)
# ---- the pillar: a stone lotus foot, red lacquer, a gold dragon of bone winding up it, a bracket head
def helix(p,z0,z1,turns,R,r):
    a=np.arctan2(p[:,1],p[:,0]); L=(z1-z0)/turns; rr=np.sqrt(p[:,0]**2+p[:,1]**2); z=p[:,2]-z0; k=np.round((z/L)-a/(2*PI)); zc=(k+a/(2*PI))*L; dz=(z-zc)*.93; u=np.clip(zc/(z1-z0),0,1); w=r*(.45+.75*np.sin(PI*np.clip(u*.92+.06,0,1))); d=np.sqrt((rr-R)**2+dz**2)-w; return np.maximum(d,np.maximum(z0-.05-p[:,2],p[:,2]-z1))*.85
def ribh(p):   # the winding spine's ribs
    a=np.arctan2(p[:,1],p[:,0]); return .012*np.sin(a*22)
def proof_(p):   # its own little tiled roof
    x,y=np.abs(p[:,0]),np.abs(p[:,1]); m=np.maximum(x,y); t=np.minimum(x,y); rib=.030*np.sqrt(np.maximum(1-(2*np.abs((t/.145)%1-.5)*1.0-.0)**2,0)); hip=.045*sm(.05,.0,m-t); return np.maximum(np.maximum((m-.60)*.504+(p[:,2]-2.985)*.864-np.maximum(rib,hip),2.955-p[:,2]),m-.60)*.8
def proof_c(p,N,A,cv):
    x,y=np.abs(p[:,0]),np.abs(p[:,1]); m=np.maximum(x,y); t=np.minimum(x,y); k=mix(rgb('1C5A60'),rgb('2E9A92'),1-(2*np.abs((t/.145)%1-.5))**2); k=k*(.78+.3*sm(.0,.25,((m/.17)%1)))[:,None]; k=mix(k,rgb('E0A840'),sm(.05,.035,m-t)*.9); k=mix(k,rgb('E0A840'),sm(.565,.58,m)); return k,G0(p)
PIL=[Shape(lambda p:un([cy(p,(0,0,.10),.52,.10,.03),cy(p,(0,0,.24),.44,.06,.03)],.01)-.02*np.abs(np.sin(np.arctan2(p[:,1],p[:,0])*5))*sm(.16,.06,abs(p[:,2]-.13)),STONE),
 Shape(lambda p:cy(p,(0,0,1.50),.33,1.26,.02),lacq,.01),
 Shape(lambda p:un([ptorus(.36,.33,.045)(p),ptorus(2.42,.33,.045)(p)]),GOLD),
 Shape(lambda p:helix(p,.55,2.25,1.6,.345,.085)+ribh(p)*.5,metal('FFD25A','A8601C',3)),
 Shape(lambda p:un([box(p,(0,0,2.62),(.40,.40,.07),.02),box(p,(0,0,2.76),(.50,.17,.07),.02),box(p,(0,0,2.76),(.17,.50,.07),.02)],.0),JADE,0.,(0,0,2.70),(.52,.52,.16)),
 Shape(lambda p:un([box(p,(a*.44,b*.44,2.86),(.09,.09,.05),.02) for a in (-1,1) for b in (-1,1)]+[box(p,(0,0,2.92),(.56,.56,.045),.02)]),lacq,0.,(0,0,2.89),(.58,.58,.1)),
 Shape(proof_,proof_c,0.,(0,0,3.10),(.62,.62,.24)),
 Shape(lambda p:un([sph(p,(0,0,3.34),.075),cy(p,(0,0,3.27),.10,.03,.01)],.02),GOLD,0.,(0,0,3.32),(.14,.14,.14))]
# ---- the great drum, its skin tipped up to the camera
DR=rot(.95,0,0); DC=(0,.02,.62)
def dq(p): return loc(p,DC,DR)
def drum_b(p): q=dq(p); r=np.sqrt(q[:,0]**2+q[:,1]**2); return np.maximum(r-(.50+.07*np.cos(np.clip(q[:,2]/.34,-1,1)*PI/2)),abs(q[:,2])-.33)*.9-.008
def drum_s(p): q=dq(p); return cyl(q,(0,0,.335),.485,.022,.015)
def drum_sc(p,N,A,cv):
    q=dq(p); r=np.sqrt(q[:,0]**2+q[:,1]**2); a=np.arctan2(q[:,1],q[:,0]); k=mix(rgb('F4DDB0'),rgb('C99A60'),sm(.30,.49,r)+.3*(fbm(p,9,2,3)-.5))
    sw=np.cos(3*a-14*r); m=sm(-.05,.10,sw)*sm(.27,.25,r)*sm(.05,.07,r); k=mix(k,rgb('B3161A'),m*.95); k=mix(k,rgb('B3161A'),sm(.02,.012,abs(r-.32))); return k,G0(p)
def studs(p):
    q=dq(p); a=np.arctan2(q[:,1],q[:,0]); n=18; b=(np.round(a/(2*PI/n)))*(2*PI/n); r=np.sqrt(q[:,0]**2+q[:,1]**2); x=r*np.cos(a-b)-.515; y=r*np.sin(a-b); return un([np.sqrt(x*x+y*y+(q[:,2]-s)**2)-.032 for s in (.27,-.27)])*.9
DRUM=[Shape(drum_b,lacq),Shape(drum_s,drum_sc),Shape(studs,GOLD),
 Shape(lambda p:un([torus(dq(p),(0,0,s),.505,.026,None,2) for s in (.315,-.315)]),GOLD),
 Shape(lambda p:un([cap(mir(p),(.50,-.34,.05),(.44,.30,.55),.055),cap(mir(p),(.50,.42,.05),(.46,-.12,.62),.055),box(p,(0,-.34,.10),(.52,.045,.045),.015),box(p,(0,.42,.10),(.52,.045,.045),.015)]),WOODD),
 Shape(lambda p:un([box(mir(p),(.50,.04,.035),(.07,.50,.035),.02)]),INK),
 Shape(lambda p:un([cap(p,(.10,-.50,.98),(.42,-.12,1.18),.026),cap(p,(.10,-.50,.98),(.08,-.52,.97),.060)],.01),bonec('F2E3C2','B79A70'),0.,(.25,-.32,1.07),(.26,.28,.2))]
# ---- a paper lantern: ribbed, lit from inside
def lantern(R,H,z,n):
    def body(p):
        q=p-V(0,0,z); a=np.arctan2(q[:,1],q[:,0]); f=1-.045*np.abs(np.sin(a*n/2))**.6*0-.035*(1-np.abs(np.cos(a*n/2))**.5); return (ell(q/np.stack([f,f,np.ones(len(p))],-1),(0,0,0),(R,R,H)))*.85
    def bc(p,N,A,cv):
        q=p-V(0,0,z); a=np.arctan2(q[:,1],q[:,0]); u=q[:,2]/H; ri=np.abs(np.cos(a*n/2)); lit=np.exp(-(u/.62)**2); k=mix(rgb('C81810'),rgb('FF6A24'),lit); k=mix(k,rgb('FFC860'),.55*lit**3); k=k*(1-.45*sm(.93,.995,ri))[:,None]; b=sm(.09,.07,abs(np.abs(u)-.62)); k=mix(k,rgb('FFD46A'),b*.8); return k,k*(.55+.45*lit)[:,None]
    return body,bc
bB,bC=lantern(.43,.40,.68,16)
BIG=[Shape(bB,bC),Shape(lambda p:un([cy(p,(0,0,1.07),.19,.045,.012),cy(p,(0,0,.30),.19,.045,.012)]),GOLD),
 Shape(lambda p:un([cy(p,(0,0,.035),.36,.035,.015),cy(p,(0,0,.14),.10,.12,.02),cy(p,(0,0,.24),.23,.02,.01)],.02),INK),
 Shape(lambda p:un([cap(p,(np.cos(a)*.21,np.sin(a)*.21,.07),(np.cos(a)*.40,np.sin(a)*.40,.03),.04) for a in (PI/4,3*PI/4,5*PI/4,7*PI/4)]),INK),
 Shape(lambda p:un([ptorus(1.16,.055,.018)(p),cap(p,(0,0,1.10),(0,0,1.13),.03)]),GOLD)]
sB,sC=lantern(.17,.155,0.,12)
SMALL=[Shape(sB,sC),Shape(lambda p:un([cy(p,(0,0,.155),.075,.02,.006),cy(p,(0,0,-.155),.075,.02,.006)]),GOLD),Shape(lambda p:cap(p,(0,0,.17),(0,0,.26),.009),INK),
 Shape(lambda p:un([sph(p,(0,0,-.20),.022),cap(p,(0,0,-.22),(0,0,-.40),.012,.030)]),C('FFC24A','C8601C',20,2,.25))]
# ---- the lion that guards the roof: stone body, a skull for a face, a paw on a ball
def lion_body(p):
    q=mir(p); d=U(ell(p,(0,.16,.62),(.27,.34,.30),rot(-.45,0,0)),ell(p,(0,-.10,.82),(.27,.24,.28)),.12)
    d=U(d,cap(q,(.16,-.16,.76),(.19,-.34,.42),.105,.085),.05); d=U(d,ell(q,(.20,-.42,.37),(.105,.14,.075)),.03); d=U(d,ell(q,(.27,.20,.50),(.13,.24,.17)),.06); d=U(d,ell(q,(.29,-.02,.36),(.10,.17,.065)),.03)
    return d
def lion_head(p):
    q=mir(p); d=U(ell(p,(0,-.24,1.16),(.235,.23,.215)),ell(p,(0,-.44,1.06),(.155,.14,.11)),.07); d=U(d,ell(q,(.09,-.42,1.20),(.075,.06,.04)),.03); d=S(d,ell(q,(.105,-.435,1.155),(.056,.07,.045)),.015); d=S(d,ell(q,(.035,-.585,1.10),(.02,.04,.025)),.01); d=S(d,box(p,(0,-.52,.985),(.105,.10,.022),.012),.012); return d
def lion_curls(p):
    q=mir(p); d=[]
    for r,z,y,n,s in ((.25,1.18,-.12,7,.085),(.24,1.14,.02,7,.095),(.20,1.08,.14,5,.10)):
        for i in range(n):
            a=PI*(-.42+1.0*i/(n-1)*.92); d.append(sph(q,(np.cos(a)*r,y,z+np.sin(a)*r),s))
    return un(d)
def lion_c(p,N,A,cv): k,_=STONE(p,N,A,cv); k=mix(k,rgb('6FA08A'),.45*sm(.55,.7,fbm(p,6,9,3))); return k*1.05,G0(p)
LION=[Shape(lambda p:un([box(p,(0,0,.055),(.42,.55,.055),.02),box(p,(0,0,.17),(.36,.49,.07),.02),box(p,(0,0,.27),(.40,.53,.04),.015)]),C('6A6E84','454A60',9,4)),
 Shape(lambda p:box(p,(0,0,.17),(.37,.50,.028),.01),GOLD),Shape(lion_body,lion_c,.02),Shape(lion_head,bonec('EADCBE','A8926E',4),0.),Shape(lion_curls,lion_c,.01,(0,0,1.16),(.38,.28,.38)),
 Shape(lambda p:sph(p,(.20,-.47,.40),.115),GOLD),Shape(lambda p:sph(mir(p),(.105,-.40,1.155),.042),C('FF8A2A','FF5A10',4,1,1.)),
 Shape(lambda p:un([cap(p,(0,.42,.55),(0,.56,.86),.07,.09),sph(p,(0,.54,1.0),.11),sph(p,(.09,.55,.9),.08),sph(p,(-.09,.55,.9),.08)],.02),lion_c),
 Shape(lambda p:un([cap(mir(p),(0,-.36,.86),(.20,-.20,.98),.022),sph(p,(0,-.385,.84),.05)]),C('D8281E','8E1212',9,2))]
# ---- a crate of rockets
RK=[(-.16,-.12,.10,-.12,'E03A2A'),(.14,-.14,-.14,.10,'2EA08A'),(0,.02,.03,.20,'F2B63A'),(-.17,.15,.22,.05,'F2B63A'),(.17,.13,-.05,-.20,'E03A2A'),(.02,-.20,.02,-.30,'8A4AE0')]
CRATE=[Shape(lambda p:S(box(p,(0,0,.21),(.32,.32,.20),.015),box(p,(0,0,.34),(.275,.275,.16),.01)),C('8A5A34','52301C',12,3,0.,(.2,1,1))),
 Shape(lambda p:un([box(p,(a*.31,b*.31,.215),(.035,.035,.215),.008) for a in (-1,1) for b in (-1,1)]+[box(p,(0,-.325,z),(.33,.012,.03),.006) for z in (.10,.33)]),INK),Shape(lambda p:sph(p*V(1,1,1),(0,-.335,.215),.085),C('D8281E','8E1212',9,2))]
for x,y,a,b,h in RK:
    R=rot(b,a,0); D=R@V(0,0,1); P0=V(x,y,.18); P1=P0+D*.42; P2=P1+D*.16
    CRATE+=[Shape(lambda p,a_=tuple(P0),b_=tuple(P1):cap(p,a_,b_,.070),(lambda h_,o_,D_:lambda p,N,A,cv:(lambda t:(mix(mix(rgb(h_)*.75,rgb(h_),sm(.2,.8,fbm(p,8,2))),rgb('FFE2A0'),sm(.02,.012,abs(np.modf(t*7+9)[0]-.5)*.14)),G0(p)))((p-V(*o_))@D_))(h,tuple(P0),D)),
        Shape(lambda p,a_=tuple(P1),b_=tuple(P2):cap(p,a_,b_,.095,.006),GOLD if h!='F2B63A' else C('D8281E','8E1212',9,2))]
# ---- the round moon window, hung on a wall (front -y, back at y 0)
def lattice(p):
    x,z=p[:,0],p[:,2]; r=np.sqrt(x*x+z*z); g=np.minimum(abs(np.modf(x/.15+20.5)[0]-.5),abs(np.modf(z/.15+20.5)[0]-.5))*.15; g=np.minimum(g,abs(r-.235)); return np.maximum(np.maximum(g-.016,r-.42),abs(p[:,1]+.05)-.018)*.9
def paper(p,N,A,cv): r=ln(p[:,[0,2]]); k=mix(rgb('FFE08A'),rgb('F07A24'),sm(.05,.44,r)+.25*(fbm(p,5,3,3)-.5)); return k,k*.95
WIN=[Shape(lambda p:cyl(p,(0,-.02,0),.42,.012,.004,None,1),paper),Shape(lattice,WOODD),Shape(lambda p:torus(p,(0,-.045,0),.45,.062,None,1),lacq),Shape(lambda p:un([torus(p,(0,-.09,0),.45,.020,None,1)]+[sph(p,(np.cos(a)*.45,-.10,np.sin(a)*.45),.040) for a in np.arange(8)*PI/4]),GOLD)]
# ---- the incense burner
def ding(p):
    r=np.sqrt(p[:,0]**2+p[:,1]**2); d=np.maximum(np.maximum(ell(p,(0,0,.68),(.40,.40,.30)),p[:,2]-.80),-(ell(p,(0,0,.74),(.33,.33,.22)))); d=U(d,torus(p,(0,0,.80),.385,.035,None,2),.01)
    for a in (-PI/2,PI/6,5*PI/6): c,s=np.cos(a),np.sin(a); d=U(d,tube(p,curve([(c*.24,s*.24,.50),(c*.36,s*.36,.34),(c*.30,s*.30,.16),(c*.36,s*.36,.03)],5),[.085-.004*i for i in range(16)],.0),.04)
    q=mir(p); d=U(d,near(p,(0,0,.92),(.50,.10,.20),lambda a:torus(mir(a),(.385,0,.91),.10,.030,rot(0,.0,PI/2),0)),.01); return d+.010*np.sin(np.arctan2(p[:,1],p[:,0])*12)*sm(.12,.02,abs(p[:,2]-.64))
def ash(p): return ell(p,(0,0,.70),(.33,.33,.05))+.012*(fbm(p,14,2,2)-.5)
def ash_c(p,N,A,cv): h=sm(.56,.70,fbm(p,10,6,3))*sm(.30,.16,np.sqrt(p[:,0]**2+p[:,1]**2)); k=mix(rgb('5A5058'),rgb('FF8A34'),h); return k,k*h[:,None]
BRZ=metal('C89A52','3E5A4C',4)
BURN=[Shape(ding,BRZ),Shape(ash,ash_c)]+[Shape(lambda p,x=x,y=y,a=a,b=b:cap(p,(x,y,.70),(x+a,y+b,1.18),.013),C('D8281E','A01818',9,2)) for x,y,a,b in ((0,0,0,0),(.07,.03,.05,.03),(-.07,.02,-.05,.02))]+[Shape(lambda p:un([sph(p,(a,b,1.19),.022) for a,b in ((0,0),(.12,.06),(-.12,.04))]),C('FF9A3A','FF6A1A',4,1,1.))]
W=dict(edge=.010,edge_k=.30,aow=.85)
def lion_low():
    f=model(LION[2:])[0]; v,t=mesh(f,(-.46,-.62,.27),(.46,.68,1.52),.0125); return join_([bmesh_((0,0,.055),(.42,.55,.055),None,.02),bmesh_((0,0,.17),(.365,.495,.07),None,.015),bmesh_((0,0,.27),(.40,.53,.04),None,.012),lower(v,t,2100)])
def rock_low():
    m=[bmesh_((0,s*.30,.21),(.32,.022,.20)) for s in (-1,1)]+[bmesh_((s*.30,0,.21),(.022,.32,.20)) for s in (-1,1)]+[bmesh_((0,0,.19),(.28,.28,.01))]+[bmesh_((a*.31,b*.31,.215),(.036,.036,.216)) for a in (-1,1) for b in (-1,1)]+[bmesh_((0,-.328,z),(.33,.012,.031)) for z in (.10,.33)]+[cmesh_((0,-.36,.215),.085,.058,10,1,.05)]
    for x,y,a,b,h in RK:
        R=rot(b,a,0); D=R@V(0,0,1); P0=V(x,y,.18); m+=[cmesh_(tuple(P0+D*.21),.071,.24,9,2,None,R),cmesh_(tuple(P0+D*.51),.098,.085,9,2,.008,R)]
    return fixn(join_(m),model(CRATE)[0])
def P(comps,lo,hi,h,tris,res=1.,cage=.025,low=None):
    f,c=model(comps); d=dict(f=f,col=c,lo=lo,hi=hi,h=h,tris=tris,res=res,cage=cage,**W)
    if low: d['low']=low(); d['round']=True
    return d
Q={'Pillar':P(PIL,(-.64,-.64,-.02),(.64,.64,3.46),.0145,1900,.85),
 'Drum':P(DRUM,(-.64,-.72,-.02),(.64,.68,1.34),.0125,1700,.9),
 'BigLantern':P(BIG,(-.48,-.48,-.02),(.48,.48,1.26),.011,1000,.9),
 'SmallLantern':P(SMALL,(-.20,-.20,-.44),(.20,.20,.28),.0065,260,1.0,.012),
 'Lion':P(LION,(-.46,-.62,-.02),(.46,.68,1.52),.0125,2300,.9,.02,lion_low),
 'Rockets':P(CRATE,(-.40,-.42,-.02),(.46,.40,.96),.009,900,.8,.02,rock_low),
 'Window':P(WIN,(-.55,-.16,-.55),(.55,.02,.55),.009,700,.8,.015),
 'Burner':P(BURN,(-.52,-.46,-.02),(.52,.46,1.24),.011,1500,.8)}
POS=dict(Pillar=(-2.1,.2,0),Drum=(-.75,0,0),BigLantern=(.55,.1,0),SmallLantern=(1.35,0,1.0),Lion=(1.75,.3,0),Rockets=(2.9,-.3,0),Window=(2.9,.9,1.3),Burner=(3.9,.2,0))
if __name__=='__main__':
    alone()
    which=sys.argv[2].split(',') if len(sys.argv)>2 and sys.argv[2]!='all' else list(Q); T=int(sys.argv[1]); q={k:Q[k] for k in which}; tag=sys.argv[3] if len(sys.argv)>3 else 'x'
    full=len(which)==len(Q); lo,files=finish(q,T,'roof' if full else 'rtest'+tag,'out',None,.85)
    if full: export(list(lo.values()),'out/roof.glb')
    for n in lo: lo[n].location=POS[n]
    c=np.mean([POS[n] for n in lo],0); shot(f'/tmp/r_{tag}.png',(float(c[0]),0,.9),3.2+1.55*len(which),12,38,(1500 if len(which)>2 else 900,800),50,10)
