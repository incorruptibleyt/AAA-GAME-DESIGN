"""Ninelink, the bone dragon of Lantern Night: head, jaw, one link of the body, legs, tail. Front to -y, z up, metres as in the game.
A skull like a dragon dance's great head: long snout, antlers, a mane of silk flames, gold brows; the body a chain of ribbed bone hoops under red silk."""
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
IV=bonec('FFF0CE','D8B988',2.); IVD=bonec('EBD3A2','A67E50',5.); DARK=C('2A1020','160610',8,2)
RED=('8E0F12','FF5A2A'); FL=lambda o,L,s=1.: silk('A30E14','FFB43C',o,L,s,.18)
def eye(p,N,A,cv):
    q=mir(p); r=ln((q-V(.268,-.30,.50))[:,[1,2]]); k=mix(rgb('FFF7C0'),rgb('FF7A1C'),sm(.015,.07,r)); return k,k
def lac(p,N,A,cv): k=mix(rgb('A8141A'),rgb('E2342A'),sm(.3,.7,fbm(p,6,3))); return k,k*.06
# ---- the head
def skull(p):
    q=mir(p)
    cr=ell(q,(0,.02,.43),(.355,.40,.29)); sn=cap(q*V(1,1,1.18),(0,-.18,.36*1.18),(0,-.78,.285*1.18),.245,.185)
    d=U(cr,sn,.14); d=U(d,ell(q,(.10,-.90,.385),(.105,.12,.085)),.05)                       # nostril bulbs
    d=U(d,cap(q,(.26,-.22,.28),(.40,.16,.27),.085,.05),.06)                                # cheek bones
    d=U(d,cap(q,(.12,-.34,.545),(.33,-.02,.66),.055,.065),.05)
    for y in (-.62,-.50,-.38): d=U(d,ell(q,(0,y,.475+(.62+y)*.14),(.07,.06,.045)),.03)      # bumps down the snout
    d=S(d,ell(q,(.285,-.30,.485),(.13,.135,.095),rot(0,0,.35)),.03)                        # eye holes
    d=S(d,ell(q,(.085,-.985,.40),(.050,.07,.040)),.02)
    d=S(d,box(q,(0,-.52,.10),(.115,.40,.12),.05),.03)                                     # the roof of the mouth
    d=S(d,ell(q,(.17,-.55,.40),(.05,.16,.035),rot(0,0,-.05)),.03)                          # a hollow along the snout
    return d+.006*(fbm(p,11,4,2)-.5)*2
def teeth_up(p):
    q=mir(p); d=[cap(q,(.135,-.86,.24),(.150,-.93,.00),.040,.004)]
    for i,y in enumerate((-.74,-.63,-.52,-.41,-.30)): d.append(cap(q,(.175+.012*i,y,.225),(.190+.012*i,y-.012,.105-.012*(i%2)),.030,.004))
    for x in (.045,): d.append(cap(q,(x,-.925,.235),(x,-.955,.13),.022,.004))
    return un(d)
MANE=[]
_r=np.random.RandomState(4)
for ring,(n,R0,R1,z0,y0,L,w) in enumerate([(11,.31,.80,.44,.16,.52,.115),(9,.25,.52,.44,.32,.80,.12)]):
    for i in range(n):
        a=np.pi*(-.22+1.44*(i+.5*(ring%2)+.1)/(n-.4)); 
        c,s=np.cos(a),np.sin(a); j=_r.uniform(-.05,.05,3); up=.10+.06*ring
        P=[(c*R0,y0,z0+s*R0*.8),(c*(R0+R1)/2*1.05+j[0],y0+L*.42,z0+s*(R0+R1)/2*.95+j[1]*.6),(c*R1,y0+L*.78,z0+s*R1*.9+up*.5),(c*R1*.95+j[2],y0+L*1.05,z0+s*R1*.95+up*1.6)]
        MANE.append(flame(P,w,.030,FL((c*R0,y0,z0+s*R0*.8),L*1.1,i+ring*9.),.0,6,False,(-s,0,c)))
HEAD=[Shape(skull,IV),
 Shape(teeth_up,bonec('FFF8E6','D8C49A',7.),.012,(0,-.62,.12),(.27,.36,.14)),
 Shape(lambda p:sph(mir(p),(.255,-.305,.488),.078),eye,0.,(0,-.305,.488),(.34,.09,.09)),
 # gold brows like flames over the eyes, a gold plate on the forehead, a gold nose ring
 flame([(.10,-.46,.52),(.24,-.38,.63),(.40,-.16,.70),(.50,.10,.86)],.070,.034,GOLD,.012,7,True,(.25,.1,1)),
 Shape(lambda p:U(ell(p,(0,-.14,.725),(.10,.15,.045),rot(-.12,0,0)),sph(p,(0,-.14,.765),.045),.02),GOLD,.012,(0,-.14,.73),(.12,.17,.09)),
 Shape(lambda p:sph(p,(0,-.155,.795),.040),C('FF4A30','C01818',5,2,.7),0.,(0,-.155,.795),(.05,.05,.05)),
 Shape(lambda p:torus(p,(0,-.965,.325),.075,.016,rot(.25,0,0)),GOLD,0.,(0,-.965,.325),(.10,.04,.10)),
 horn([(.17,.10,.66),(.25,.30,.92),(.31,.60,1.10),(.24,.92,1.32)],.075,.018,IVD,.03),
 horn([(.27,.40,.995),(.42,.44,1.12),(.55,.42,1.28)],.045,.010,IVD,.02),
 horn([(.305,.62,1.11),(.45,.74,1.20),(.52,.80,1.36)],.036,.008,IVD,.02),
 Shape(lambda p:un([torus(mir(p),(.185,.155,.735),.082,.018,rot(.62,.28,0),2),torus(mir(p),(.262,.345,.945),.066,.014,rot(.75,.2,0),2)]),GOLD,0.,(0,.25,.84),(.36,.20,.20)),
 # ears of bone with red silk in them, cheek spikes
 flame([(.36,.12,.50),(.56,.16,.56),(.74,.26,.66)],.085,.030,IV,.02,6,True,(0,1,.3)),
 horn([(.38,.12,.26),(.56,.26,.22),(.70,.44,.26)],.050,.008,IVD,.03),
 horn([(.33,.16,.16),(.46,.32,.08),(.54,.50,.10)],.042,.008,IVD,.03),
 # long whiskers curling off the snout
 horn([(.17,-.86,.36),(.42,-.98,.40),(.66,-.78,.34),(.80,-.46,.48),(1.00,-.30,.50)],.026,.007,GOLD,.01,8),
]+MANE
# ---- the jaw: hinge at 0,0,0 (put at 0,.06,.20 of the head)
def jawb(p):
    q=mir(p); d=U(cap(q,(.30,.02,.02),(.19,-.60,-.10),.062,.058),cap(q,(.19,-.60,-.10),(.0,-.90,-.09),.058,.075),.05); d=U(d,cap(q,(.30,.02,.02),(.31,.10,.14),.062,.045),.03); d=U(d,ell(q,(0,-.52,-.125),(.17,.36,.035)),.04); return d+.005*(fbm(p,11,9,2)-.5)*2
def teeth_dn(p):
    q=mir(p); d=[cap(q,(.10,-.885,-.06),(.115,-.93,.13),.034,.004)]
    for i,y in enumerate((-.72,-.60,-.48,-.36)): d.append(cap(q,(.178+.022*i,y,-.06),(.180+.022*i,y-.01,.055-.012*(i%2)),.027,.004))
    return un(d)
def tongue(p): return ell(p,(0,-.50,-.055),(.10,.36,.035),rot(-.10,0,0))
JAW=[Shape(jawb,IV),Shape(teeth_dn,bonec('FFF8E6','D8C49A',8.),.012,(0,-.62,.03),(.29,.34,.12)),Shape(tongue,C('E03A3A','8E1420',7,3),.01,(0,-.5,-.05),(.11,.37,.08)),
 flame([(0,-.86,-.14),(0,-.92,-.34),(0,-.78,-.50)],.10,.034,FL((0,-.86,-.14),.42,3.),.0,6),
 flame([(.11,-.74,-.14),(.15,-.76,-.30),(.13,-.62,-.44)],.075,.028,FL((.11,-.74,-.14),.36,5.),.0,6,True),
 flame([(.24,-.36,-.06),(.32,-.32,-.22),(.32,-.16,-.34)],.075,.028,FL((.24,-.36,-.06),.36,7.),.0,6,True)]
# ---- one link: 0,0,0 its middle, 1 m long, front to -y
RX,RZ=.37,.35
def ribs(p):
    a=np.arctan2(p[:,0],p[:,2]); d=[]
    for y in (-.27,0.,.27):
        r=np.sqrt((p[:,0]/RX)**2+(p[:,2]/RZ)**2)-(.10 if y==0 else .03); q=np.abs(p[:,1]-y-.05*np.cos(a)); d.append(np.sqrt(((r-1)*.36)**2+q**2)-(.052-.010*np.cos(a)))
    return un(d,.01)*.85
def spine(p):
    d=[]
    for y in (-.27,0.,.27): d+=[ell(p,(0,y,RZ+.02),(.10,.125,.085)),cap(p,(0,y,RZ+.05),(0,y+.10,RZ+.17),.05,.02)]
    return un(d,.03)
def lk_ring(p):       # the chain ring at its front: gold, an oval you could hook another through
    r=np.sqrt((p[:,0]/RX)**2+(p[:,2]/RZ)**2); return (np.sqrt(((r-1.06)*.36)**2+((p[:,1]+.43))**2)-.040)*.85
def saddle(p):        # silk over the back, hanging down both sides, its edge in scallops
    a=np.arctan2(p[:,0],p[:,2]); r=np.sqrt((p[:,0]/RX)**2+(p[:,2]/RZ)**2); y=p[:,1]; sc=.075*np.abs(np.sin(y*np.pi/.23)); lim=1.42-sc-.10*(y/.4)**2; rr=1.13+.10*np.cos(np.pi*np.clip(y/.86,-.5,.5))+.016*np.sin(a*9+1)+.16*np.clip(np.abs(a)-.9,0,1)
    return np.maximum(np.maximum(np.abs((r-rr)*.36)-.016,(np.abs(a)-lim)*.36),np.abs(y)-.395)*.8
def saddle_c(p,N,A,cv):
    a=np.arctan2(p[:,0],p[:,2]); y=p[:,1]; v=np.abs(a)*.42; u=y
    # scales: rows of gold-edged half rounds
    row=np.floor(v/.085); uu=(u/.115+.5*(row%2)); cx=(uu-np.floor(uu)-.5)*.115; cy=v-row*.085; e=np.sqrt(cx**2+(cy-.0)**2); sc=np.abs(e-.052)
    sca=.075*np.abs(np.sin(y*np.pi/.23)); lim=1.42-sca-.10*(y/.4)**2; ed=(lim-np.abs(a))*.42
    k=mix(rgb('A80F16'),rgb('E8322A'),sm(.0,.055,e)); k=k*(.86+.28*fbm(p,16,3,2))[:,None]; k=mix(k,rgb('F7B63E'),sm(.012,.006,sc)*.75)
    k=mix(k,rgb('FFD262'),sm(.062,.052,ed)); k=mix(k,rgb('1E6E62'),sm(.030,.024,ed)); k=mix(k,rgb('FFD262'),sm(.40,.372,.77-np.abs(y))*0+sm(.355,.37,np.abs(y)))
    return k,k*.05
def tass(p):
    q=mir(p); d=[]
    for i in range(3):
        y=-.23+.23*i; d+=[sph(q,(.475,y,.03),.034),cap(q,(.48,y,.0),(.50,y+.02,-.20),.022,.042)]
    return un(d)
LINK=[Shape(ribs,IV),Shape(spine,IVD,.02,(0,0,RZ+.05),(.14,.42,.17)),Shape(lk_ring,GOLD,0.,(0,-.43,0),(.46,.08,.44)),Shape(saddle,saddle_c),
 Shape(tass,C('FFC24A','C46A1C',20,2),0.,(0,0,-.08),(.56,.32,.17)),
 flame([(0,-.32,.42),(0,-.16,.74),(0,.16,.94)],.15,.032,FL((0,-.32,.42),.68,2.),.0,7,False,(0,1,.25)),
 flame([(0,.02,.42),(0,.18,.68),(0,.50,.84)],.135,.032,FL((0,.02,.42),.58,6.),.0,7,False,(0,1,.25))]
# ---- legs: a pair, spread, claws down and forward; 0,0,0 = the link's middle
def legs(p):
    q=mir(p); d=U(cap(q,(.30,0,-.05),(.66,.16,.02),.085,.060),cap(q,(.66,.16,.02),(.80,-.10,-.30),.060,.045),.03)
    d=U(d,ell(q,(.81,-.16,-.36),(.085,.10,.055)),.03); return d
def claws(p):
    q=mir(p); d=[]
    for a in (-.75,-.25,.25,.75): c,s=np.sin(a),np.cos(a); d+=[cap(q,(.81+c*.05,-.18-s*.05,-.36),(.81+c*.19,-.18-s*.19,-.34),.036,.028),cap(q,(.81+c*.19,-.18-s*.19,-.34),(.81+c*.27,-.18-s*.27,-.44),.030,.004)]
    d.append(cap(q,(.81,-.10,-.36),(.82,.06,-.44),.034,.004)); return un(d,.006)
def cuff(p):
    q=mir(p); return torus(q,(.745,.02,-.17),.070,.022,rot(.95,-.35,0),2)
LEGS=[Shape(legs,IV),Shape(claws,C('FFD878','A8641E',7,2),.02),Shape(cuff,GOLD,0.,(0,.02,-.17),(.86,.12,.12)),
 flame([(.62,.14,.05),(.74,.34,.12),(.80,.56,.26)],.085,.026,FL((.62,.14,.05),.50,4.),.0,6,True),flame([(.70,.10,-.05),(.86,.26,-.02),(.96,.44,.08)],.065,.022,FL((.7,.1,-.05),.44,8.),.0,6,True)]
# ---- the tail: a last bone and a fan of silk flames
TAIL=[Shape(lambda p:un([ell(p,(0,-.10,0),(.16,.20,.14)),cap(p,(0,.02,0),(0,.42,.05),.10,.035)],.05)+.004*(fbm(p,12,3,2)-.5),IV),
 Shape(lambda p:torus(p,(0,-.02,0),.155,.028),GOLD,0.,(0,-.02,0),(.2,.05,.2))]
for i,(x,z,L,w) in enumerate([(0,.10,1.05,.15),(.22,.06,.90,.125),(-.22,.06,.90,.125),(.40,-.02,.66,.10),(-.40,-.02,.66,.10),(0,-.14,.70,.10)]):
    TAIL.append(flame([(x*.15,.05,z*.4),(x*.75,.10+L*.35,z+.03),(x*1.15,.08+L*.72,z*1.2+.10),(x*.95,.08+L,z*1.2+.30*(z>0)+.05)],w,.028,FL((x*.15,.05,z*.4),L,i*3.),.0,7,False,(1,-.3*np.sign(x),0)))
W=dict(edge=.012,edge_k=.30,aow=.85)
def P(comps,lo,hi,h,tris,res=1.,cage=.03):
    f,c=model(comps); return dict(f=f,col=c,lo=lo,hi=hi,h=h,tris=tris,res=res,cage=cage,**W)
Q={'Head':P(HEAD,(-1.08,-1.12,-.06),(1.08,1.36,1.46),.0145,5600,1.0),
 'Jaw':P(JAW,(-.46,-1.04,-.60),(.46,.18,.24),.0125,1500,.8),
 'Link':P(LINK,(-.62,-.56,-.46),(.62,.70,1.08),.0125,2400,1.05,.022),
 'Legs':P(LEGS,(-1.12,-.54,-.54),(1.12,.66,.40),.0125,1300,.7),
 'Tail':P(TAIL,(-.66,-.36,-.36),(.66,1.24,.60),.0125,1200,.8)}
if __name__=='__main__':
    alone()
    which=sys.argv[2].split(',') if len(sys.argv)>2 and sys.argv[2]!='all' else list(Q); T=int(sys.argv[1]); q={k:Q[k] for k in which}
    lo,files=finish(q,T,'dragon' if len(which)==5 else 'dtest','out',None,.85)
    if len(which)==5: export(list(lo.values()),'out/dragon.glb')
    pos=dict(Head=(0,0,0),Jaw=(0,.06,.14),Link=(2.0,0,.4),Legs=(2.0,0,.4),Tail=(3.6,0,.4))
    for n in lo: lo[n].location=pos[n]
    if 'Jaw' in lo: lo['Jaw'].rotation_euler=(.35,0,0)
    if len(which)==1: 
        k=which[0]; lo[k].location=(0,0,0); shot('/tmp/dt.png',(0,0,.3),4.2,25,38,(900,800),50,10)
    else: shot('/tmp/d0.png',(1.5,0,.3),7.5,20,45,(1500,700),50,10); shot('/tmp/d1.png',(0,0,.4),4.6,28,30,(900,800),50,10)
