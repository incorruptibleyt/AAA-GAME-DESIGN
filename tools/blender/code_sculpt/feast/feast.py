"""The Bone Feast's hall: a banquet table under a red cloth, its food, chairs, a throne, wine kegs, a stew pot, a banner and what the Glutton eats.
Front -y, z up, metres; 0,0,0 = the foot of each piece."""
from comps import *
import sys, build
_ao=build.ao; _cur=[None]; _grad=build.grad
def alone(): build.paint.__globals__['ao']=lambda fs,P,N,ds=(.02,.05,.1,.18,.3):_ao([_cur[0]],P,N,ds)
def _g(f,P,e=.003): _cur[0]=f; return _grad(f,P,e)
build.paint.__globals__['grad']=_g
IV=bonec('FFF0D0','CDA878',5.); STEEL=metal('D4DCE8','69707E',3); IRON=metal('6E7080','2C2C38',4); SILV=metal('EDEFF4','8C8FA0',5)
def oak(ax,a='8A5630',b='4C2C18',s=0.): A_,B_=rgb(a),rgb(b); return lambda p,N,A,cv:(np.minimum(wood(p,ax,A_,B_,8.,s)*(1+.25*np.clip(cv,0,1))[:,None],1),G0(p))
RED,RED2=rgb('9A1E2E'),rgb('5A101E')
def ptorus(c,r,t): return lambda p:torus(p,c,r,t,None,2)
# ---- the cloth: over a table 1.30 wide, .80 high. The middle piece repeats every 1.333 m along y
LY=4/3.; TW=.62; TH=.80
def fold(p,s): return .026*np.sin(s*2*PI*3/LY)+.016*np.sin(s*2*PI*5/LY+1.)
def cloth(p,y1=None):   # y1: where the table ends (an end piece)
    x=np.abs(p[:,0]); y=p[:,1]; z=p[:,2]; hang=sm(TH,.35,z); wx=TW+.020+hang*(.055+fold(p,y)); d=np.stack([x-wx+.05,z-TH-.02+.05],-1)
    if y1 is not None: s=p[:,0]*1.; wy=y1+.020+hang*(.055+.026*np.sin(s*2*PI*2.2)); d=np.concatenate([d,(y-wy+.05)[:,None]],-1)
    o=ln(np.maximum(d,0))+np.minimum(d.max(-1),0)-.05; sc=.30+.045*np.cos(y*2*PI*3/LY)*(1 if y1 is None else sm(y1-.02,y1-.12,y))+(0 if y1 is None else .045*np.cos(p[:,0]*2*PI*2.4)*sm(y1-.12,y1-.02,y))
    return np.maximum(o,sc-z)*.8
def cloth_c(y1=None):
    def c(p,N,A,cv):
        x=np.abs(p[:,0]); y=p[:,1]; z=p[:,2]; k=mix(RED2,RED,sm(.2,.8,fbm(p*V(1,LY and 1,1),6,3))); k=k*(.93+.14*fbm(p,45,2,1))[:,None]; top=sm(.6,.8,N[:,2]); sc=.30+.045*np.cos(y*2*PI*3/LY)
        run=sm(.255,.235,x)*top; ch=((np.floor(x/.0785)+np.floor((y+9)/(LY/17)))%2); k=mix(k,mix(rgb('F6E6C6'),rgb('EAD2A4'),ch),run); k=mix(k,rgb('F0B43C'),sm(.020,.012,np.abs(x-.262))*top)
        if y1 is None: e=z-sc
        else: e=z-(.30+.045*np.cos(np.where(np.abs(N[:,1])>.5,p[:,0]*2*PI*2.4,y*2*PI*3/LY)))
        k=mix(k,rgb('F0B43C'),sm(.075,.055,e)*(1-top)); w=sm(.66,.71,fbm(p*V(1,1,.6),4.5,31,2)); k=mix(k,k*.55,w*.7); return k,G0(p)
    return c
TABM=[Shape(lambda p:np.maximum(cloth(p),np.abs(p[:,1])-LY/2),cloth_c())]
TABE=[Shape(lambda p:np.maximum(cloth(p,.34),-p[:,1]-.0),cloth_c(.34))]
# ---- the roast: a great bird on a silver dish
def dish(p): r=np.sqrt((p[:,0]/1.35)**2+p[:,1]**2); return np.maximum(np.maximum(np.abs(p[:,2]-.035-.09*sm(.20,.36,r))-.018,r-.36),-9)*.75
def bird(p):
    q=mir(p); d=U(ell(p,(0,.02,.25),(.25,.30,.20)),ell(q,(.09,-.10,.31),(.15,.20,.15)),.08); d=U(d,ell(q,(.23,.16,.22),(.10,.17,.115),rot(.3,.2,-.35)),.04); d=U(d,ell(q,(.27,-.06,.24),(.055,.15,.07),rot(0,.2,.3)),.03); return d+.007*(fbm(p,16,3,2)-.5)
def bird_c(p,N,A,cv):
    k=mix(rgb('9A3E10'),rgb('F09A34'),sm(.2,.75,fbm(p,6,3,3)+.25*N[:,2])); k=mix(k,rgb('FFD98A'),.55*sm(.6,1.,N[:,2])); k=mix(k,rgb('5A1E0A'),.5*sm(.63,.72,fbm(p,13,8,2))); return k,k*.05
ROAST=[Shape(dish,SILV),Shape(bird,bird_c),Shape(lambda p:un([cap(mir(p),(.27,.28,.27),(.33,.42,.33),.032,.028),sph(mir(p),(.315,.45,.335),.043),sph(mir(p),(.365,.43,.345),.043)],.02),IV),
 Shape(lambda p:un([ell(p,(np.cos(a)*.40,np.sin(a)*.30,.10),(.085,.060,.030),rot(.2*np.sin(a*3),.25,a)) for a in 2*PI*np.arange(11)/11],.0),C('5FAE3C','2C6A24',9,2),.01),
 Shape(lambda p:un([sph(p,(np.cos(a)*.36,np.sin(a)*.265,.14),.055) for a in 2*PI*(np.arange(6)+.3)/6]),C('E8402A','A01C18',5,4))]
# ---- the cake: three rounds of icing with a sugar skull on top and lit candles
def tier(z,r,h): return lambda p:cyl(p,(0,0,z),r,h,.035)
def icing(p):
    a=np.arctan2(p[:,1],p[:,0]); d=[]
    for z,r,n in ((.215,.375,9),(.445,.265,7),(.635,.165,5)):
        dr=.075+.045*np.cos(a*n)+.02*np.sin(a*n*.5+1); q=np.sqrt(p[:,0]**2+p[:,1]**2); d.append(np.maximum(np.maximum(q-r-.018,np.abs(p[:,2]-z+.03)-.05-dr*.5+.02*0),-9)*.8-.006)
    return un(d)
def sponge(p,N,A,cv): z=p[:,2]; k=mix(rgb('F2B8C6'),rgb('D8829A'),sm(.3,.7,fbm(p,6,2))); s=sm(.018,.010,np.abs(z-.125))+sm(.018,.010,np.abs(z-.355)); return mix(k,rgb('8E2A3A'),np.clip(s,0,1)*.9),G0(p)
def sskull(p): q=mir(p); d=U(ell(p,(0,-.01,.775),(.105,.10,.095)),box(p,(0,-.045,.70),(.055,.05,.035),.02),.04); return S(S(d,sph(q,(.042,-.10,.775),.032),.008),ell(p,(0,-.115,.735),(.014,.03,.018)),.004)
def sskull_c(p,N,A,cv): k=C('FFFBF2','E4CFC0',9,2)(p,N,A,cv)[0]; q=mir(p); return mix(k,rgb('5A2030'),sm(.040,.028,ln(q-V(.042,-.095,.775)))),G0(p)
CN=[(np.cos(a)*.205,np.sin(a)*.205,.47) for a in 2*PI*(np.arange(6)+.5)/6]+[(np.cos(a)*.315,np.sin(a)*.315,.24) for a in 2*PI*(np.arange(7)+.2)/7]
CAKE=[Shape(lambda p:un([cyl(p,(0,0,.02),.46,.02,.012),cyl(p,(0,0,.045),.43,.012,.008)]),SILV),Shape(tier(.14,.36,.09),sponge),Shape(tier(.36,.25,.09),sponge),Shape(tier(.57,.15,.08),sponge),
 Shape(icing,C('FFF8EE','F0D8CC',8,2)),Shape(sskull,sskull_c),
 Shape(lambda p:un([sph(p,(np.cos(a)*r,np.sin(a)*r,z),.030) for r,z,n in ((.385,.06,16),(.275,.275,12)) for a in 2*PI*np.arange(n)/n]),C('D8283A','8E0F1E',4,3)),
 Shape(lambda p:un([cap(p,c,(c[0],c[1],c[2]+.12),.018) for c in CN]),lambda p,N,A,cv:(mix(rgb('FFF4D8'),rgb('E8505A'),sm(.45,.55,np.abs(np.modf((p[:,2]+p[:,0]*.4)/.045+9)[0]-.5)*2)),G0(p))),
 Shape(lambda p:un([ell(p,(c[0],c[1],c[2]+.165),(.020,.020,.042)) for c in CN]),C('FFE08A','FF9A2A',9,1,1.))]
# ---- small things for the table
def cup(p): r=np.sqrt(p[:,0]**2+p[:,1]**2); d=un([cyl(p,(0,0,.015),.085,.015,.01),cap(p,(0,0,.02),(0,0,.14),.022),ell(p,(0,0,.22),(.085,.085,.10))],.02); return np.maximum(S(d,ell(p,(0,0,.27),(.068,.068,.10)),.005),p[:,2]-.275)
GOB=[Shape(cup,GOLD),Shape(lambda p:cyl(p,(0,0,.235),.066,.012,.004),C('8E1430','4A0818',6,2,.1)),Shape(lambda p:un([sph(p,(np.cos(a)*.088,np.sin(a)*.088,.205),.017) for a in np.arange(6)*PI/3]),C('E8323C','8E101C',5,2,.2))]
PLATE=[Shape(lambda p:(lambda r:np.maximum(np.abs(p[:,2]-.018-.035*sm(.10,.18,r))-.012,r-.185)*.8)(np.sqrt(p[:,0]**2+p[:,1]**2)),SILV),
 Shape(lambda p:un([cap(p,(-.10,.02,.06),(.09,-.05,.065),.022),sph(p,(-.115,.045,.06),.031),sph(p,(-.12,.0,.06),.031),sph(p,(.105,-.025,.065),.031),sph(p,(.10,-.075,.065),.031)],.01),IV),
 Shape(lambda p:un([cap(p,(-.03,-.10,.055),(.05,.10,.075),.019),sph(p,(.04,.115,.075),.027),sph(p,(.072,.105,.075),.027),sph(p,(-.045,-.11,.055),.027),sph(p,(-.012,-.12,.055),.027)],.01),IV)]
def flm(x,y,z,s=1.): return flame([(x,y,z-.02*s),(x,y,z+.06*s),(x+.012*s,y,z+.15*s)],.036*s,.036*s,C('FFE9A0','FF9A2A',7,1,1.),0.,5)
CND=[(0,0,.58),(-.20,0,.47),(.20,0,.47)]
CANDLE=[Shape(lambda p:un([cyl(p,(0,0,.02),.13,.02,.012),cap(p,(0,0,.03),(0,0,.44),.026),sph(p,(0,0,.18),.045),tube(p,curve([(-.20,0,.35),(-.17,0,.25),(0,0,.22),(.17,0,.25),(.20,0,.35)],6),[.021]*25)]+[cyl(p,(c[0],c[1],c[2]-.135),.055,.018,.008) for c in CND],.02),GOLD),
 Shape(lambda p:un([cap(p,(c[0],c[1],c[2]-.12),(c[0],c[1],c[2]-.02),.033) for c in CND]),C('FFF6E0','E8CFA8',9,2,.15))]+[flm(*c,1.1) for c in CND]
BREAD=[Shape(lambda p:un([ell(p,(x,y,.095+.01*i),(.095,.24,.085),rot(0,0,a)) for i,(x,y,a) in enumerate(((-.13,0,.12),(.12,.02,-.10)))]+[ell(p,(0,-.02,.20),(.09,.22,.08),rot(0,0,.5))])-.010*np.abs(np.sin(p[:,1]*26)),lambda p,N,A,cv:(mix(mix(rgb('A8601E'),rgb('E8AE58'),sm(.2,.8,fbm(p,7,2)+.2*N[:,2])),rgb('FBE4B0'),sm(.35,.12,np.abs(np.sin(p[:,1]*26)))*sm(.3,.8,N[:,2])*.9),G0(p))),
 Shape(lambda p:np.maximum(np.abs(ell(p,(0,0,.10),(.33,.34,.12)))-.018,p[:,2]-.10)*.8,C('B98A48','6E4820',26,3))]
def wheel(p):
    a,b=np.radians(-105),np.radians(-45); c=lambda t:np.cos(t)*p[:,1]-np.sin(t)*p[:,0]; return S(cyl(p,(0,0,.115),.24,.10,.02),np.maximum(-c(a),c(b)),.006)
CHEESE=[Shape(wheel,lambda p,N,A,cv:(lambda r:(mix(mix(mix(rgb('FFC63A'),rgb('E89A1E'),sm(.3,.7,fbm(p,7,3))),rgb('B8740E'),sm(.70,.74,fbm(p,15,8,2))),rgb('C2371E'),sm(.225,.235,r)*.9),G0(p)))(np.sqrt(p[:,0]**2+p[:,1]**2))),
 Shape(lambda p:cyl(p,(0,0,.008),.30,.010,.006),oak(0))]
# ---- chairs. The throne: the Glutton's own, a rib cage for a back
def seat(p,w,d,h): q=mir(p); return un([box(p,(0,0,h),(w,d,.045),.02)]+[box(q,(w-.05,y,h/2),(.042,.042,h/2),.012) for y in (-d+.05,d-.05)])
CHAIR=[Shape(lambda p:seat(p,.25,.24,.44),oak(2)),Shape(lambda p:un([cap(mir(p),(.20,.21,.45),(.17,.27,1.02),.036,.030)]+[box(p,(0,.235+.025*i,.62+.16*i),(.18,.020,.045),.015) for i in range(3)]),oak(0,s=3.)),
 Shape(lambda p:box(p,(0,-.01,.50),(.215,.20,.035),.03),C('A8243A','5E1020',6,2)),Shape(lambda p:un([sph(mir(p),(.17,.28,1.06),.048),ell(p,(0,.285,1.02),(.075,.03,.065))]),IV)]
def thr(p):
    q=mir(p); return un([box(p,(0,.02,.30),(.56,.50,.30),.04),box(p,(0,.46,.95),(.52,.075,.72),.05),box(q,(.55,-.04,.70),(.085,.44,.07),.03),box(q,(.55,-.42,.45),(.07,.07,.30),.02)])
THRONE=[Shape(thr,oak(2,'6E3C20','361A10')),Shape(lambda p:un([box(p,(0,-.02,.635),(.44,.42,.055),.05),box(p,(0,.375,1.10),(.40,.030,.46),.04)]),C('A8243A','5E1020',6,2)),
 Shape(lambda p:un([tube(mir(p),curve([(.02,.34,z),(.22,.30,z+.05),(.40,.36,z-.04)],5),[.040]*11) for z in (.92,1.10,1.28,1.46)]+[cap(p,(0,.34,.82),(0,.34,1.58),.05)],.01),IV),
 Shape(lambda p:un([ell(p,(0,.40,1.86),(.19,.16,.17)),box(p,(0,.33,1.72),(.11,.10,.07),.03)],.05),IV),Shape(lambda p:sph(mir(p),(.075,.25,1.86),.055),C('2A1210','120606',5,1)),
 horn([(.14,.42,1.92),(.34,.42,2.02),(.44,.36,2.24)],.075,.015,IV,.02,6),
 Shape(lambda p:un([box(p,(0,.02,.12),(.575,.515,.030),.012),box(p,(0,.02,.52),(.575,.515,.026),.012)]+[sph(mir(p),(.55,-.50,.72),.085)]),GOLD),
 Shape(lambda p:un([sph(mir(p),(.52,.46,1.72),.10)]),GOLD)]
# ---- two wine kegs, one on the other's shoulders, a tap and a mug under it
def keg1(p,c,r,L): q=p-V(*c); a=np.sqrt(q[:,0]**2+q[:,2]**2); w=r*(1-.16*(q[:,1]/L)**2); return np.maximum(a-w-.006*np.abs(np.sin(np.arctan2(q[:,2],q[:,0])*9)),np.abs(q[:,1])-L)*.9
KG=[((-.36,0,.42),.36,.44),((.38,.02,.40),.34,.42),((.0,.02,1.00),.35,.43)]
def kegc(p,N,A,cv):
    k=wood(p,1,rgb('A0622E'),rgb('56301A'),8.,1.); i=np.argmin([keg1(p,*g) for g in KG],0); c=np.array([g[0] for g in KG],np.float32)[i]; a=np.arctan2(p[:,2]-c[:,2],p[:,0]-c[:,0]); k=k*(1-.45*sm(.10,.0,np.abs(np.sin(a*9))))[:,None]; return k,G0(p)
KEGS=[Shape(lambda p:un([keg1(p,*g) for g in KG]),kegc),
 Shape(lambda p:un([np.maximum(np.abs(np.sqrt((p[:,0]-c[0])**2+(p[:,2]-c[2])**2)-r*(1-.16*(y/L)**2)-.014)-.014,np.abs(p[:,1]-c[1]-y)-.030) for c,r,L in KG for y in (-L*.80,-L*.32,L*.32,L*.80)]),IRON),
 Shape(lambda p:un([box(mir(p),(.74,y,.09),(.09,.05,.09),.015) for y in (-.25,.27)]+[box(p,(0,y,.045),(.78,.05,.045),.012) for y in (-.25,.27)]),oak(0,s=5.)),
 Shape(lambda p:un([un([cap(p,(c[0],-L+c[1],c[2]-.10),(c[0],-L+c[1]-.14,c[2]-.10),.032),cap(p,(c[0],-L+c[1]-.11,c[2]-.10),(c[0],-L+c[1]-.11,c[2]+.02),.018),box(p,(c[0],-L+c[1]-.11,c[2]+.03),(.055,.015,.018),.008),cap(p,(c[0],-L+c[1]-.13,c[2]-.10),(c[0],-L+c[1]-.14,c[2]-.17),.024)]) for c,r,L in KG]),GOLD)]
# ---- the stew pot on its coals
def pot(p):
    d=np.maximum(np.maximum(ell(p,(0,0,.52),(.50,.50,.40)),p[:,2]-.72),-ell(p,(0,0,.60),(.42,.42,.33))); d=U(d,torus(p,(0,0,.72),.465,.045,None,2),.01); return un([d]+[cap(p,(np.cos(a)*.30,np.sin(a)*.30,.24),(np.cos(a)*.40,np.sin(a)*.40,.02),.06,.045) for a in (PI/2,PI/2+2.09,PI/2-2.09)]+[torus(p,(s*.54,0,.62),.085,.024,rot(0,0,PI/2)) for s in (-1,1)],.02)
def stew(p): return ell(p,(0,0,.60),(.435,.435,.075))+.016*(fbm(p,9,3,2)-.5)
def stw_c(p,N,A,cv): k=mix(rgb('B8430E'),rgb('FFA62E'),sm(.3,.72,fbm(p,7,4,3))); k=mix(k,rgb('FFE690'),sm(.68,.74,fbm(p,15,7,2))); return k,k*.7
POT=[Shape(pot,IRON),Shape(stew,stw_c),Shape(lambda p:un([cap(p,(.10,.05,.62),(.34,.18,1.02),.030,.036),cap(p,(-.16,-.10,.62),(-.24,-.18,.82),.036),sph(p,(-.27,-.18,.85),.055),sph(p,(-.23,-.23,.85),.055)],.01),IV),
 Shape(lambda p:un([sph(p,(np.cos(a)*r,np.sin(a)*r,.05),.075) for a,r in ((0,.22),(1.1,.34),(2.2,.20),(3.1,.36),(4.2,.24),(5.3,.36),(.4,.05))]),lambda p,N,A,cv:(lambda h:(mix(rgb('2A1A18'),rgb('FF7A22'),h),mix(rgb('000000'),rgb('FF7A22'),h)))(sm(.45,.62,fbm(p,14,2,2))))]
# ---- the banner on the wall (hangs from 0,0,0; back at y 0): a skull over a crossed knife and fork
def flagf(p): x,z=p[:,0],p[:,2]; bot=-1.30+.16*np.abs(np.modf(x/.50+10.5)[0]-.5)*2; return np.maximum(np.maximum(np.abs(p[:,1]+.05+.020*np.sin(x*13+z*2))-.014,np.abs(x)-.44),np.maximum(z,bot-z))*.8
def flag_c(p,N,A,cv):
    x,z=p[:,0],p[:,2]; k=mix(RED2,RED,sm(.2,.8,fbm(p,6,3))); g=rgb('F4C050'); m=sm(.030,.022,np.abs(np.abs(x)-.385)); q=p[:,[0,2]]
    sk=np.minimum(np.sqrt((x/1.05)**2+(z+.42)**2)-.150,np.maximum(np.abs(x)-.085,np.abs(z+.575)-.06)); sk=np.maximum(sk,-(np.sqrt((np.abs(x)-.062)**2+(z+.43)**2)-.044)); m=np.maximum(m,sm(.008,-.004,sk))
    def seg(a,b,w): a,b=np.array(a),np.array(b); t=np.clip(((q-a)@(b-a))/((b-a)@(b-a)),0,1); return np.sqrt(((q-a-t[:,None]*(b-a))**2).sum(-1))-w
    c=np.minimum(seg((-.27,-1.06),(.14,-.78),.022),seg((.27,-1.06),(-.14,-.78),.022)); c=np.minimum(c,seg((.14,-.78),(.27,-.69),.040)); c=np.minimum(c,np.minimum(np.minimum(seg((-.12,-.76),(-.25,-.66),.012),seg((-.16,-.80),(-.28,-.71),.012)),seg((-.14,-.78),(-.27,-.68),.012))); m=np.maximum(m,sm(.008,-.004,c)); k=mix(k,g,m); return k,k*m[:,None]*.12
BANNER=[Shape(flagf,flag_c),Shape(lambda p:un([cap(p,(-.52,-.055,.0),(.52,-.055,.0),.035),sph(mir(p),(.54,-.055,0),.062)]),GOLD),Shape(lambda p:un([cap(mir(p),(.36,-.05,.0),(.30,-.01,.18),.014)]),IRON)]
# ---- what the fallen leave: a heap of marrow bones with a small skull
def mb(p,a,b,r=.050): a_,b_=V(*a),V(*b); D=(b_-a_)/np.linalg.norm(b_-a_); s=np.cross(D,V(0,0,1)); s/=np.linalg.norm(s)+1e-6; return un([cap(p,a,b,r)]+[sph(p,tuple(e+s*k*r*.95),r*1.18) for e in (a_,b_) for k in (-1,1)],.02)
BONES=[Shape(lambda p:un([mb(p,(-.27,-.12,.07),(.22,.10,.09)),mb(p,(-.18,.20,.07),(.26,-.16,.10)),mb(p,(-.02,-.26,.08),(.05,.24,.17),.044)]),IV),
 Shape(lambda p:(lambda q:S(S(U(ell(p,(.02,-.02,.30),(.155,.15,.14)),box(p,(.02,-.09,.20),(.085,.07,.05),.025),.05),sph(q,(.062,-.150,.30),.050),.01),ell(p,(.02,-.17,.235),(.02,.04,.028)),.006))(np.stack([np.abs(p[:,0]-.02),p[:,1],p[:,2]],-1)),lambda p,N,A,cv:(lambda k:(mix(k,rgb('2A1410'),sm(.060,.045,ln(np.stack([np.abs(p[:,0]-.02),p[:,1],p[:,2]],-1)-V(.062,-.135,.30)))),G0(p)))(IV(p,N,A,cv)[0]))]
W=dict(edge=.010,edge_k=.30,aow=.85)
def P(comps,lo,hi,h,tris,res=1.,cage=.025):
    f,c=model(comps); d=dict(f=f,col=c,lo=lo,hi=hi,h=h,tris=tris,res=res,cage=cage,**W)
    if callable(tris): d['low']=tris; d['round']=True
    return d
def each(comps,lo,hi,h,n):
    """every solid cut down by itself (thin or touching solids fold up when they are cut as one)"""
    return lambda:join_([lower(*mesh(c,lo,hi,h),k) for c,k in zip(comps,n)])
def table_low(y0,y1,ny,end=False):
    ys=np.linspace(y0,y1,ny); zs=(.30,.44,.62,TH-.03,TH+.012); v=[];t=[]
    def wx(y,z): return TW+.022+float(sm(TH,.35,np.float32(z)))*(.055+float(fold(None,np.float32(y))))
    def zb(y): return .30+.045*np.cos(y*2*PI*3/LY)*(1 if not end else float(sm(y1-.02,y1-.12,np.float32(y))))
    for y in ys:
        L=[(-wx(y,z)+(.03 if z>TH else 0),y,zb(y) if z==.30 else z) for z in zs]; v+=L+[(-.26,y,TH+.022),(.26,y,TH+.022)]+[(-a,b,c) for a,b,c in L[::-1]]
    m=len(zs)*2+2
    for i in range(ny-1):
        for k in range(m-1): a,b,c,d=i*m+k,i*m+k+1,(i+1)*m+k,(i+1)*m+k+1; t+=[(a,b,d),(a,d,c)]
    return np.array(v,np.float32),np.array(t,np.int32)
def keg_low():
    m=[]
    for c,r0,L in KG:
        R=lambda y:r0*(1-.16*(y/L)**2)
        m.append(lathe_mesh([(0,-L),(R(L),-L)]+[(R(y)+.004,y) for y in (-L*.5,0,L*.5)]+[(R(L),L),(0,L)],14,1,c))
        for y in (-L*.80,-L*.32,L*.32,L*.80): m.append(lathe_mesh([(R(y)-.02,y-.032),(R(y)+.030,y-.032),(R(y)+.030,y+.032),(R(y)-.02,y+.032)],14,1,c))
    lo_,hi_=(-.88,-.66,-.01),(.88,.52,1.42)
    m+=[bmesh_((sx*.74,y,.09),(.092,.052,.092)) for sx in (-1,1) for y in (-.25,.27)]+[bmesh_((0,y,.045),(.78,.052,.046)) for y in (-.25,.27)]+[lower(*mesh(KEGS[3],lo_,hi_,.0125),150)]
    return fixn(join_(m),model(KEGS)[0])
def chair_low():
    m=[bmesh_((0,0,.44),(.252,.242,.046),None,.012)]+[bmesh_((sx*.20,y,.20),(.043,.043,.205)) for sx in (-1,1) for y in (-.19,.19)]+[cmesh_((sx*.185,.24,.735),.040,.30,6,2,.034,rot(-.105,0,0)) for sx in (-1,1)]
    m+=[bmesh_((0,.235+.025*i,.62+.16*i),(.18,.021,.046)) for i in range(3)]+[bmesh_((0,-.01,.50),(.216,.201,.036),None,.018)]
    m+=[lower(*mesh(CHAIR[3],(-.32,.10,.9),(.32,.40,1.14),.0085),90)]; return fixn(join_(m),model(CHAIR)[0])
def bread_low():
    b=lathe_mesh([(0,-.02),(.17,-.012),(.30,.05),(.342,.10),(.31,.10),(.26,.055),(0,.018)],16); L=[]
    for g in (lambda p:BREAD[0](p),): L.append(lower(*mesh(g,(-.38,-.38,-.02),(.38,.38,.30),.008),300))
    return fixn(join_([b]+L),model(BREAD)[0])
def tabm(): return fixn(table_low(-LY/2,LY/2,13),model(TABM)[0])
Q={'FTable':P(TABM,(-.80,-.70,.20),(.80,.70,.86),.0125,tabm,.9,.03),'FTableEnd':P(TABE,(-.80,-.04,.20),(.80,.54,.86),.0125,420,.9),
 'FRoast':P(ROAST,(-.54,-.44,-.01),(.54,.54,.52),.0095,1500,1.1,.02),'FCake':P(CAKE,(-.50,-.50,-.02),(.50,.50,.92),.0085,2000,1.1,.015),
 'FGoblet':P(GOB,(-.12,-.12,-.01),(.12,.12,.30),.0055,260,1.,.012),'FPlate':P(PLATE,(-.20,-.20,-.01),(.20,.20,.12),.0055,320,1.,.012),'FCandle':P(CANDLE,(-.28,-.15,-.01),(.28,.15,.78),.0065,560,1.,.012),
 'FBread':P(BREAD,(-.38,-.38,-.02),(.38,.38,.30),.008,bread_low,1.,.015),'FCheese':P(CHEESE,(-.32,-.32,-.01),(.32,.32,.24),.0075,each(CHEESE,(-.32,-.32,-.01),(.32,.32,.24),.0075,(150,60)),1.,.015),
 'FChair':P(CHAIR,(-.32,-.30,-.01),(.32,.36,1.14),.0085,chair_low,.85,.02),'FThrone':P(THRONE,(-.70,-.62,-.01),(.70,.62,2.30),.0135,1700,.85),
 'FKegs':P(KEGS,(-.88,-.66,-.01),(.88,.52,1.42),.0125,keg_low,.85),'FPot':P(POT,(-.68,-.54,-.01),(.68,.60,1.10),.0115,1000,.85),
 'FBanner':P(BANNER,(-.62,-.13,-1.34),(.62,.02,.22),.0095,420,.9,.015),'FBones':P(BONES,(-.38,-.36,-.01),(.38,.36,.46),.0085,520,1.,.015)}
POS=dict(FTable=(0,0,0),FTableEnd=(0,.667,0),FRoast=(0,-.15,.82),FCake=(1.6,-.3,.0),FGoblet=(.42,-.45,.82),FPlate=(-.40,-.45,.82),FCandle=(0,.62,.82),FBread=(2.5,-.5,0),FCheese=(2.5,.4,0),FChair=(-1.3,-.1,0),FThrone=(-2.7,.2,0),FKegs=(4.0,.3,0),FPot=(5.6,.1,0),FBanner=(6.9,.2,1.5),FBones=(6.9,-.5,0))
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); only=sys.argv[2].split(',') if len(sys.argv)>2 else list(Q); q={k:Q[k] for k in only}; full=len(only)==len(Q)
    lo,files=finish(q,T,'feast' if full and T>1000 else 'ft','out',None,.85)
    if full and T>1000: export(list(lo.values()),'out/feast.glb')
    for n in lo: lo[n].location=POS[n]
    shot('/tmp/f1.png',(-.7,0,.9),9.4,10,32,(1500,800),50,10); shot('/tmp/f2.png',(4.6,0,.7),10.5,10,32,(1500,800),50,10)
