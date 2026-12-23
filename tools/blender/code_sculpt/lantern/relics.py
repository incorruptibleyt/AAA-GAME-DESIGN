"""The twelve relics a hero can carry into a run (scripts/relic_fight.gd), one sheet for them all. Fronts face -y, up is z.
HBody/HHead/HJaw/HLegF/HLegB/HTail = the Grave Hound in parts (each part's joint at 0,0,0; the body's floor at z = 0), RSkull = the
Rolling Skull (rolls round 0,0,0), RKeg = the Powder Keg, RJar + RGhost = the Soul Jar and what comes out of it, RPost + RBow + RBolt = the
Siege Crossbow, RFist = the Giant's Fist (knuckles forward), RBell = the Grave Bell, RMirror = the Cracked Mirror, RSpider + RSLeg = the
Web Spinner, RBlade = the Guillotine (its edge forward, for the game to turn down), RGlass = the Hourglass, RDie = the Loaded Dice."""
from forms import *
Y=rot(0,0,0)
def ball(c,r,col,k=.006): return Shape(lambda p:sph(p,c,r),col,k,c,(r*1.05,)*3)
def egg(c,r,col,k=.02,R=None): m=max(r)*1.05; return Shape(lambda p:ell(p,c,r,R),col,k,c,(m,)*3 if R is not None else tuple(x*1.05 for x in r))
def meg(c,r,col,k=.02,R=None): m=max(r)*1.05; h=(m,)*3 if R is not None else tuple(x*1.05 for x in r); return Shape(lambda p:ell(mir(p),c,r,R),col,k,(0,c[1],c[2]),(abs(c[0])+h[0],h[1],h[2]))
def pipe(P,r,col,k=.006,n=6,mirror=False):
    Q=[tuple(x) for x in curve(P,n)]; m=len(Q); rs=list(np.interp(np.linspace(0,1,m),np.linspace(0,1,len(r)),r)) if isinstance(r,(list,tuple)) else [r]*m; c,h=bb(Q,max(rs)+.01)
    if mirror: return Shape(lambda p:tube(mir(p),Q,rs,.004),col,k,(0,c[1],c[2]),(abs(c[0])+h[0],h[1],h[2]))
    return Shape(lambda p:tube(p,Q,rs,.004),col,k,c,h)
def bone_(a,b,r,col=None,k=.010,kn=1.45,mirror=False):
    """a bone from a to b with its two knobs"""
    col=col or BN; c,h=bb([a,b],r*kn+.012)
    def f(p): q=mir(p) if mirror else p; d=cap(q,a,b,r); return U(U(d,sph(q,a,r*kn),r*.8),sph(q,b,r*kn),r*.8)
    return Shape(f,col,k,(0,c[1],c[2]) if mirror else c,(abs(c[0])+h[0],h[1],h[2]) if mirror else h)
def tooth(a,b,r,mirror=True): return rhorn([a,tuple((V(*a)+V(*b))/2),b],r,r*.18,lambda p,N,A,cv,u:(mix(rgb('C8AC72'),rgb('FFFBEA'),u),G0(p)),0,0.,mirror,3)
DKB=rgb('1B1422')
# ================================================================ 1. the Grave Hound
SP=('E8FBFF','46C0FF'); RAG=hide('D42E3E','5A0C1A',5.)
def chest(p): d=ell(p,(0,-.20,.60),(.172,.285,.200)); u=(p[:,1]+.30*(p[:,2]-.6)+3.)/.092; w=np.abs(np.modf(u)[0]-.5); return d+.020*sm(.22,.40,w)*sm(.76,.68,p[:,2])
def chest_c(p,N,A,cv):
    k,g=BN(p,N,A,cv); u=(p[:,1]+.30*(p[:,2]-.6)+3.)/.092; w=np.abs(np.modf(u)[0]-.5); m=sm(.27,.36,w)*sm(.755,.70,p[:,2])*sm(.0,.05,np.abs(p[:,0])+.6*np.clip(.55-p[:,2],0,1)-.03)*sm(-.47,-.42,p[:,1])*sm(.07,.02,p[:,1]); k=mix(k,rgb('123A66'),m); return k,rgb(SP[1])*(m*.55*sm(.36,.5,w))[:,None]
SPN=[(0,.44,.70),(0,.22,.785),(0,-.08,.80),(0,-.34,.80),(0,-.49,.88),(0,-.58,1.00)]; SPQ=curve(SPN,6)
def spine(p): return tube(p,SPQ,[.046]*len(SPQ),.004)-.013*np.sin(p[:,1]*66)*sm(.0,.05,p[:,2]-.6)
HB=[Shape(chest,chest_c,0.,(0,-.20,.60),(.19,.30,.21)),Shape(spine,BN,.020,(0,-.07,.84),(.07,.57,.22)),egg((0,.40,.655),(.112,.135,.095),BN,.03),meg((.135,-.30,.655),(.048,.095,.125),BN,.015),meg((.105,.40,.640),(.045,.085,.095),BN,.02)]
for i in range(6): y=-.36+i*.135; HB.append(rhorn([(0,y,.82),(0,y+.018,.87),(0,y+.055,.915-.010*i)],.026,.006,lambda p,N,A,cv,u:(mix(rgb('A98A58'),rgb('FFF6DC'),u),G0(p)),0,0.,False,3))
NK=rot(-.72,0,0)
HB+=[Shape(lambda p:torus(p,(0,-.470,.865),.088,.036,NK,2)+.006*np.sin(np.arctan2(p[:,0],p[:,1]+.47)*7),RAG,.004,(0,-.47,.865),(.14,.14,.14)),slab([(-.125,.035),(.125,.035),(.030,-.175),(-.030,-.175)],(0,-.600,.800),np.stack([V(1,0,0),V(0,.35,.937),V(0,-.937,.35)],-1),.014,RAG)]
def hh(p):
    q=mir(p); d=U(ell(p,(0,-.105,.065),(.138,.155,.125)),cap(p,(0,-.20,.045),(0,-.425,.010),.090,.058),.07); d=U(d,ell(q,(.085,-.165,.030),(.050,.085,.055)),.04); d=U(d,ell(q,(.062,-.190,.150),(.050,.060,.026)),.03)
    d=S(d,ell(q,(.092,-.225,.092),(.046,.050,.046)),.012); d=S(d,ell(q,(.020,-.475,.030),(.016,.030,.020)),.008); return S(d,box(p,(0,-.33,-.075),(.2,.22,.050),.01),.01)
def hh_c(p,N,A,cv): k,g=BN(p,N,A,cv); q=mir(p); d=ln((q-V(.092,-.225,.092))); m=sm(.062,.045,d); k=mix(k,DKB,m); n=sm(.030,.018,ln((q-V(.020,-.475,.030))*V(1,.6,1))); k=mix(k,DKB,n); return k,g
EAR=hide('3E5A86','141E38',5.)
def earf(p): q=mir(p); R=rot(.30,.42,0); return np.maximum(ell(q,(.108,.005,.205),(.048,.026,.125),R),.0-9)
HH=[Shape(hh,hh_c,0.,(0,-.20,.04),(.17,.32,.17)),Shape(lambda p:sph(mir(p),(.088,-.222,.094),.029),glow(SP[0],SP[1],1.),0.,(0,-.222,.094),(.13,.04,.04)),Shape(earf,EAR,.010,(0,.0,.21),(.20,.12,.16))]
HH+=[tooth((.040,-.440,-.015),(.042,-.448,-.085),.017),tooth((.052,-.360,-.012),(.054,-.362,-.052),.013),tooth((.060,-.290,-.010),(.062,-.290,-.046),.013)]
HJ=[Shape(lambda p:U(cap(mir(p),(.062,.0,.0),(.030,-.250,-.020),.026,.022),ell(p,(0,-.262,-.020),(.044,.036,.024)),.02),BN,0.,(0,-.13,-.01),(.10,.18,.05)),egg((0,-.10,-.022),(.050,.120,.012),hide('A83A5A','5A1430',4.),.004),tooth((.026,-.262,-.004),(.028,-.268,.056),.013)]
def paw_(c): return [egg(c,(.052,.080,.036),BN,.02)]+[tooth((x,c[1]-.060,c[2]-.004),(x*1.1,c[1]-.112,c[2]-.020),.014,False) for x in (-.032,0,.032)]
LF=[bone_((0,0,0),(0,.040,-.25),.034),bone_((0,.040,-.25),(0,-.005,-.49),.026)]+paw_((0,-.030,-.535))
LB_=[bone_((0,0,0),(0,-.075,-.22),.042),bone_((0,-.075,-.22),(0,.100,-.39),.029),bone_((0,.100,-.39),(0,.030,-.55),.024)]+paw_((0,.005,-.585))
TLQ=[(0,0,0),(0,.13,.02),(0,.26,.11),(0,.33,.25),(0,.30,.38)]
HT=[Shape(lambda p:tube(p,curve(TLQ,6),list(np.linspace(.036,.013,len(curve(TLQ,6)))),.004)-.009*np.sin((p[:,1]+p[:,2])*62),BN,0.,(0,.16,.19),(.06,.22,.24))]
# ================================================================ 2. the Rolling Skull
RS=.52; RM=rot(-.25,0,0); LI=('F6FFD8','8CE81E')
def rsk(p): q=loc(p,(0,0,0),RM); return U(skullf((0,0,0),RS*1.0,RM)(p),ell(q,(0,.05,-.10),(RS*.84,RS*.86,RS*.86)),.10)
def rsk_c(p,N,A,cv):
    k,g=skull_c((0,0,0),RS,RM,LI[1])(p,N,A,cv); w=np.abs(fbm(p,3.4,9,3)-.5); c=sm(.018,.006,w)*sm(.1,.35,p[:,2]); k=mix(k,rgb('4A3420'),c*.8); q=loc(p,(0,0,0),RM)/RS; n=sm(.035,.005,np.maximum(np.abs(q[:,0])*1.5+(q[:,2]+.06)*.75-.0,-(q[:,2]+.34)))*(q[:,1]<-.4)*(np.abs(q[:,0])>.012); return mix(k,rgb('120E08'),n),g
def bnd(ax,at,w):
    def f(p):
        q=loc(p,(0,0,0),RM); d=np.maximum(rsk(p)-.030,np.abs(q[:,ax]-at)-w)
        return (np.maximum(d,np.minimum(.24-q[:,2],-.02-q[:,1])) if ax==0 else d)*.9      # (the upright band leaves the face free)
    return f
def bnd_c(ax,at,n=14):
    o=[i for i in range(3) if i!=ax]
    def c(p,N,A,cv): k,g=BRZ(p,N,A,cv); q=loc(p,(0,0,0),RM); a=np.arctan2(q[:,o[0]],q[:,o[1]]); e=np.hypot((np.modf(a*n/(2*PI)+20)[0]-.5)*.21*14/n,q[:,ax]-at); return mix(k,rgb('FFF0B8'),sm(.034,.022,e)),g
    return c
SK=[Shape(rsk,rsk_c),Shape(bnd(0,0.,.062),bnd_c(0,0.),.003),Shape(bnd(2,.24,.055),bnd_c(2,.24),.003)]
# ================================================================ 3. the Powder Keg
PAINT=('2FA8B8','0C3E54')
def keg(p): r=np.hypot(p[:,0],p[:,1]); R=.355-.42*p[:,2]**2; a=np.arctan2(p[:,0],-p[:,1]); s=np.abs(np.modf(a*14/(2*PI)+20)[0]-.5); return np.maximum(r-R+.008*sm(.44,.5,s),np.abs(p[:,2])-.415)*.9
def sten(u):   # a skull and two bones, painted on: < 0 inside
    x=np.abs(u[:,0]); y=u[:,1]; d=np.minimum(np.hypot(x,(y-.045)*1.04)-.118,np.maximum(x-.062,np.abs(y+.085)-.045)); d=np.maximum(d,-(np.hypot(x-.050,y-.030)-.033)); d=np.maximum(d,-np.maximum(x*1.8+(y+.042),-(y+.042)-.0)-.012+.02) if False else d
    d=np.maximum(d,-np.maximum(np.abs(x-.024)-.006,np.abs(y+.105)-.026)); q=np.stack([u[:,0],y],-1); b=np.minimum(seg(q,(-.185,-.225),(.185,-.115)),seg(q,(-.185,-.115),(.185,-.225)))-.021; e=np.minimum(np.hypot(x-.195,y+.112)-.034,np.hypot(x-.195,y+.228)-.034); return np.minimum(d,np.minimum(b,e))
def seg(q,a,b): a=np.array(a,np.float32);b=np.array(b,np.float32); t=np.clip(((q-a)@(b-a))/((b-a)@(b-a)),0,1); return np.hypot(*(q-a-t[:,None]*(b-a)).T)
def keg_c(p,N,A,cv):
    a=np.arctan2(p[:,0],-p[:,1]); i=np.floor(a*14/(2*PI)+20.); s=np.abs(np.modf(a*14/(2*PI)+20)[0]-.5); k=mix(rgb(PAINT[1]),rgb(PAINT[0]),.35+.5*fbm(p*V(6,6,1),2.,3)+.22*hsh(i)); k=mix(k,rgb('7A5230'),.75*sm(.60,.72,fbm(p*V(1,1,.35),9.,8,3))); k=k*(1-.55*sm(.43,.49,s))[:,None]
    f=np.where(p[:,1]<0,p[:,0],-p[:,0]); d=sten(np.stack([f*1.02,p[:,2]+.02],-1)); m=sm(.006,-.004,d)*(np.hypot(p[:,0],p[:,1])>.26); k=mix(k,rgb('FFF4DC'),m*.95); t=np.abs(p[:,2])>.405; k=np.where(t[:,None],mix(rgb('4A2E18'),rgb('9A6A3A'),fbm(p*V(9,1.5,1),3.,5)),k); return k,k*(.10*m)[:,None]
KG=[Shape(keg,keg_c)]
for z in (-.36,-.215,.215,.36): R=.355-.42*z*z+.012; KG.append(Shape(lambda p,z=z,R=R:np.maximum(np.abs(np.hypot(p[:,0],p[:,1])-R)-.016,np.abs(p[:,2]-z)-.030)*.9,IR,.003,(0,0,z),(.40,.40,.05)))
KG+=[Shape(lambda p:cyl(p,(0,0,.43),.070,.030,.01),BRZ,.003,(0,0,.43),(.09,.09,.05)),pipe([(0,0,.44),(.02,-.01,.52),(.09,-.03,.57),(.16,-.02,.55)],.017,C('E8D8B0','8A744A',30.),.002),Shape(lambda p:sph(p,(.175,-.02,.545),.040),glow('FFFFE8','FFB020',1.),0.,(.175,-.02,.545),(.05,.05,.05))]
# ================================================================ 4. the Soul Jar
GH=('E6FFF6','2CE0B0')
def jar(p): r=np.hypot(p[:,0],p[:,1]); z=p[:,2]; R=np.interp(z,[-.31,-.29,-.22,.0,.14,.22,.27,.32],[.17,.215,.255,.265,.235,.165,.140,.140]); return np.maximum(r-R,np.maximum(-.30-z,z-.31))*.85
def gface2(x,z,s=1.): x=np.abs(x)/s; z=z/s; e=np.sqrt(((x-.072)/.038)**2+((z-.045)/.058)**2)-1; m=np.sqrt((x/.036)**2+((z+.062)/.048)**2)-1; return np.minimum(e,m)
def jar_c(p,N,A,cv):
    z=p[:,2]; sw=fbm(p*V(1,1,.6)+np.stack([z*0,z*0,.3*np.sin(np.arctan2(p[:,0],p[:,1])*2)],-1),6.,4,3); k=mix(rgb('0C6A5E'),rgb('5CF2C8'),sm(.30,.70,sw+.35*sm(-.3,.2,z)-.1)); fr=np.where(p[:,1]<0,p[:,0],-p[:,0]); hd=np.hypot(fr,(z+.01)*.95); k=mix(k,rgb('D8FFF0'),sm(.215,.13,hd)*.85); d=gface2(fr,z); m=sm(.10,-.06,d)*(hd<.2); k=mix(k,rgb('06332E'),m); hi=sm(.03,.0,np.abs(np.arctan2(p[:,0],-p[:,1])-.95))*sm(.24,.05,np.abs(z)); k=mix(k,rgb('FFFFFF'),hi*.8); return k,k*(.55*(1-m))[:,None]
JR=[Shape(jar,jar_c)]
for z,R in ((-.285,.235),(.0,.272),(.205,.195)): JR.append(Shape(lambda p,z=z,R=R:torus(p,(0,0,z),R,.021,None,2),IR,.003,(0,0,z),(R+.03,R+.03,.03)))
for i in range(4):
    a=2*PI*(i+.5)/4; o=lambda r,z,a=a:(np.sin(a)*r,-np.cos(a)*r,z); JR.append(pipe([o(.225,-.30),o(.275,-.20),o(.280,.0),o(.250,.14),o(.165,.25)],.017,IR,.003))
JR+=[Shape(lambda p:cyl(p,(0,0,.335),.178,.028,.012),GD,.003,(0,0,.335),(.20,.20,.04)),skl((0,-.01,.455),.125,None,GH[1])]
def gho(p): q=mir(p); d=U(ell(p,(0,-.02,.03),(.165,.160,.175)),tube(p,curve([(0,.02,-.06),(.02,.14,-.15),(-.03,.30,-.16),(.02,.46,-.08),(.0,.56,.02)],5),list(np.linspace(.140,.012,21)),.02),.06); return U(d,cap(q,(.12,-.02,-.05),(.235,-.13,-.02),.045,.028),.04)
def gho_c(p,N,A,cv):
    k=mix(rgb(GH[1]),rgb('F4FFFA'),sm(-.5,.7,N[:,2]*.6-N[:,1]*.5)*sm(.55,.0,p[:,1])); d=gface2(p[:,0],p[:,2]-.03,.92); m=sm(.10,-.06,d)*(p[:,1]<-.08); k=mix(k,rgb('053029'),m); return k,k*(.75*(1-m))[:,None]
GO_=[Shape(gho,gho_c)]
# ================================================================ 5. the Siege Crossbow
OAK_=lambda p,N,A,cv:(mix(rgb('3A2010'),rgb('9A642E'),.30+.60*fbm(p*V(14,1.2,14),1.,3)),G0(p)); AM=('FFF6D0','FFA81E')
PO=[Shape(lambda p:cyl(p,(0,0,.60),.095,.055,.015),IR,.004,(0,0,.60),(.11,.11,.07)),ball((0,0,.69),.070,BRZ)]
for i in range(3): a=2*PI*i/3+PI; d=V(np.sin(a),-np.cos(a),0); PO+=[bone_(tuple(d*.06+V(0,0,.57)),tuple(d*.36+V(0,0,.05)),.042,None,.01,1.4),]; PO+=[tooth(tuple(d*.36+V(0,0,.05)),tuple(d*.47+V(0,0,.005)),.040,False)]
PO+=[bone_((0,0,.54),(0,0,.22),.036,None,.01,1.5)]
LMB=[(.05,-.34,.02),(.24,-.36,.03),(.46,-.24,.03),(.60,-.02,.02),(.66,.06,.02)]
BW_=[Shape(lambda p:box(p,(0,.03,-.01),(.056,.46,.050),.018),OAK_,.0,(0,.03,-.01),(.07,.48,.07)),rhorn(LMB,.058,.022,lambda p,N,A,cv,u:(mix(rgb('8A3A1E'),rgb('FFF0CC'),sm(.05,.75,u)),G0(p)),6,.010,True),pipe([(.63,.02,.02),(.30,.12,.05),(.0,.20,.065)],.010,C('F4E6C0','A08A5A'),.002,4,True),
 Shape(lambda p:box(p,(0,-.34,.0),(.085,.055,.072),.015),BRZ,.004,(0,-.34,0),(.10,.07,.09)),Shape(lambda p:box(p,(0,.20,.045),(.060,.045,.050),.012),IR,.004,(0,.20,.045),(.08,.06,.07)),Shape(lambda p:cap(p,(0,.38,-.02),(0,.56,-.10),.042,.052),OAK_,.02,(0,.47,-.06),(.07,.16,.11)),skl((0,-.455,.015),.118,None,AM[1])]
BP=sym([(0,.42),(.085,.24),(.030,.27)]); BT=[plate_(BP,.034,edged(BP,IR,AM[0],AM[1],.014,.034,1.),.03),Shape(lambda p:cap(p,(0,.34,0),(0,-.26,0),.022),OAK_,.01,(0,.04,0),(.04,.34,.04))]
for m in (1,-1): P=[(.012*m,-.18),(.085*m,-.28),(.085*m,-.40),(.012*m,-.32)]; P=P if m<0 else P[::-1]; BT.append(plate_(P,.012,edged(P,hide('D42E3E','5A0C1A',5.),AM[0],AM[1],.008,.018,.8),.02))
# ================================================================ 6. the Giant's Fist
FS=[]
for i,x in enumerate((-.285,-.098,.092,.275)):
    s=(.92,1.04,1.02,.90)[i]; a=(x,-.06,.27); b=(x*1.02,-.38*s,.25); c=(x*1.0,-.40*s,.02); d=(x*.96,-.16,-.04); FS+=[bone_(a,b,.090*s,None,.012,1.16),bone_(b,c,.080*s,None,.012,1.16),bone_(c,d,.064*s,None,.012,1.12)]
FS+=[egg((0,.14,.13),(.335,.215,.165),BN,.05),bone_((.350,.16,.02),(.360,-.15,-.10),.070,None,.02,1.3),bone_((.360,-.15,-.10),(.06,-.34,-.13),.060,None,.012,1.3)]
FS+=[bone_((.115,.34,.11),(.125,.86,.10),.078,None,.02,1.3,True)]
FS+=[Shape(lambda p:np.maximum(np.abs(np.sqrt((p[:,0]/1.18)**2+(p[:,2]-.10)**2)-.225)-.034,np.abs(p[:,1]-.62)-.100)*.85,lambda p,N,A,cv:(lambda k:(mix(k,rgb('FFD660'),sm(.026,.018,np.abs(np.abs(p[:,1]-.62)-.078))),G0(p)))(IR(p,N,A,cv)[0]),.004,(0,.62,.10),(.32,.12,.28)),egg((0,.62,.10),(.23,.05,.19),C('241A2C'),.0)]
FS+=[Shape(lambda p:torus(p,(-.098,-.21,.262),.094,.026,None,1),GD,.002,(-.098,-.21,.262),(.13,.04,.13)),Shape(lambda p:gem(p,(-.098,-.21,.372),(.060,.052,.046),symm(fib(26))),glow('FFC8D4','F01E46',.7),.0,(-.098,-.21,.372),(.07,.06,.06))]
FS+=chain([(.31,.62,.02),(.40,.66,-.12),(.42,.74,-.26),(.36,.84,-.36)],IR,.050,.019,.026,None)
# ================================================================ 7. the Grave Bell
GN=('E8FFD8','4EE86A')
def bell(p): r=np.hypot(p[:,0],p[:,1]); z=p[:,2]; R=np.interp(z,[0,.05,.14,.30,.44,.52,.58,.60],[.385,.360,.290,.238,.215,.185,.110,.02]); o=np.maximum(r-R,np.maximum(-z,z-.60)); return S(o,np.maximum(r-np.interp(z,[-.1,.05,.14,.30],[.345,.315,.245,.19]),z-.34),.01)*.8
def bell_c(p,N,A,cv):
    k,g=metal('D8A050','4A2A0E',4.)(p,N,A,cv); n=fbm(p,8.,5,3); k=mix(k,rgb('3FA088'),.70*sm(.55,.72,n+.15*sm(.5,.0,p[:,2]))); a=np.arctan2(p[:,0],-p[:,1]); u=a*10/(2*PI)+20.; i=np.floor(u); f=np.modf(u)[0]-.5; y=(p[:,2]-.215)/.075; x=f*1.9; ru=np.minimum(np.abs(np.abs(x)+np.abs(y)*.8-.62),np.abs(x+(hsh(i,3.)-.5)*y*1.2)); m=sm(.17,.08,ru)*(np.abs(y)<.72); l=sm(.012,.006,np.minimum(np.abs(p[:,2]-.130),np.abs(p[:,2]-.300))); k=mix(k,rgb('FFE6A0'),l*.8); k=mix(k,rgb(GN[0]),m); r=np.hypot(p[:,0],p[:,1]); inn=(p[:,2]<.33)&(r<np.interp(p[:,2],[-.1,.05,.14,.30],[.352,.322,.252,.20])); k=np.where(inn[:,None],k*.25,k); return k,rgb(GN[1])*(m*.9*(~inn))[:,None]
BE=[Shape(bell,bell_c),Shape(lambda p:U(cap(p,(0,0,.34),(0,0,.04),.028),sph(p,(0,0,-.01),.075),.02),BN,.0,(0,0,.16),(.09,.09,.27)),skl((0,-.015,.715),.150,None,GN[1])]
BE.append(rhorn([(.10,.0,.74),(.22,.02,.80),(.30,.03,.92),(.26,.03,1.02)],.050,.008,lambda p,N,A,cv,u:(mix(rgb('5A4030'),rgb('FFF0CC'),sm(.1,.8,u)),G0(p)),6,.010,True))
# ================================================================ 8. the Cracked Mirror
MRX,MRZ=.300,.370; CYM=('FFFFFF','8FD8FF')
def ovr(p): return (np.sqrt((p[:,0]/MRX)**2+(p[:,2]/MRZ)**2)-1)*.33
def mglass(p): return np.maximum(ovr(p),np.abs(p[:,1])-.022)
def mgl_c(p,N,A,cv):
    x,z=p[:,0],p[:,2]; k=mix(rgb('2C5C9A'),rgb('BFEFFF'),sm(-.35,.40,z+.6*x*np.sign(-p[:,1])+.12*np.sin(z*9))); o=V(.07,.09); d=np.stack([x-o[0],z-o[1]],-1); r=ln(d); a=np.arctan2(d[:,1],d[:,0]); w=a*7/(2*PI)+20.+.22*np.sin(r*22+3.)*.6; f=np.abs(np.modf(w)[0]-.5); c=np.abs(.5-f)*r*.9; c=np.where(hsh(np.floor(w+.5),2.)>.15,c,9.); ri=np.abs(r-.13-.03*np.sin(a*3))+.02*(np.sin(a*5)>.3); e=np.minimum(c,ri*.8); m=sm(.009,.003,e); k=mix(k,rgb('16305A'),sm(.024,.006,e)*.6); k=mix(k,rgb('FFFFFF'),np.maximum(m,sm(.030,.012,r))); s=sm(.05,.03,np.abs(z-x*np.sign(-p[:,1])*1.1+.12))+.6*sm(.022,.010,np.abs(z-x*np.sign(-p[:,1])*1.1+.21)); k=mix(k,rgb('FFFFFF'),np.clip(s,0,1)*.55*(1-m)); return k,k*.42
def mrim(p): e=np.sqrt(ovr(p)**2+p[:,1]**2); a=np.arctan2(p[:,0]/MRX,p[:,2]/MRZ); return (e-.050-.012*np.abs(np.sin(a*9)))*.9
MI=[Shape(mglass,mgl_c,0.,(0,0,0),(.33,.04,.40)),Shape(mrim,BN,.002,(0,0,0),(.40,.08,.47)),skl((0,-.035,.440),.115,None,CYM[1]),bone_((0,0,-.43),(0,0,-.86),.050,None,.015,1.5),Shape(lambda p:cyl(p,(0,0,-.50),.072,.030,.010),GD,.003,(0,0,-.50),(.09,.09,.045)),Shape(lambda p:cyl(p,(0,0,-.74),.066,.022,.010),GD,.003,(0,0,-.74),(.08,.08,.035))]
MI.append(rhorn([(.24,.0,.33),(.36,.0,.40),(.42,.0,.52)],.040,.008,lambda p,N,A,cv,u:(mix(rgb('8A6A3A'),rgb('FFF4D8'),u),G0(p)),0,0.,True))
# ================================================================ 9. the Web Spinner
VI=('FBE6FF','B45CFF'); SPD=hide('4A3A66','171022',5.)
SD=[egg((0,-.08,.25),(.150,.175,.105),SPD),skl((0,.265,.335),.235,rot(-.55,0,PI),VI[1]),Shape(lambda p:cap(p,(0,.0,.26),(0,.16,.30),.075),SPD,.03,(0,.08,.28),(.09,.17,.10)),egg((0,-.235,.250),(.110,.090,.085),BN,.02)]
for x,z,r in ((.030,.285,.024),(.072,.270,.020),(.024,.238,.016),(.066,.228,.014)): SD.append(Shape(lambda p,x=x,z=z,r=r:sph(mir(p),(x,-.312+.35*x,z),r),glow(VI[0],VI[1],1.),0.,(0,-.30,z),(x+r+.01,.05,r+.01)))
SD.append(rhorn([(.045,-.300,.190),(.060,-.345,.130),(.028,-.335,.070)],.028,.005,lambda p,N,A,cv,u:(mix(rgb('E8D0A0'),rgb('6A2A9A'),u),G0(p)),0,0.,True,3))
LG=[bone_((0,0,0),(.20,0,.20),.030,None,.01,1.4),bone_((.20,0,.20),(.42,0,.0),.024,None,.01,1.4),tooth((.42,0,.0),(.505,0,-.25),.028,False)]
# ================================================================ 10. the Guillotine
RE=('FFE2DC','FF3A4E'); GP=[(-.62,-.16),(.62,-.16),(.62,.72),(-.62,.26)]
WD=lambda p,N,A,cv:(mix(rgb('2E1A10'),rgb('8A5428'),.30+.60*fbm(p*V(1.2,14,14),1.,6)),G0(p))
def bl_l(q): e=np.abs(q[:,1]-(.49+.371*q[:,0])+.17); return .0*e
GU_=[plate_(GP,.060,edged(GP,ST,RE[0],RE[1],.022,.070,.9),.16),Shape(lambda p:box(p,(0,.22,0),(.70,.105,.110),.020),WD,.004,(0,.22,0),(.73,.13,.13))]
for x in (-.60,.60): GU_.append(Shape(lambda p,x=x:box(p,(x,.22,0),(.050,.122,.126),.014),IR,.003,(x,.22,0),(.07,.14,.15)))
GU_+=[skl((0,.205,.135),.165,UPF,RE[1])]
for x in (-.36,.36): GU_+=[Shape(lambda p,x=x:torus(p,(x,.365,0),.052,.017,None,2),IR,.003,(x,.365,0),(.08,.08,.03)),pipe([(x,.40,0),(x*.98,.66,.01),(x*1.0,.92,0)],.026,C('D8BC84','6E5430',24.),.004,4)]
# ================================================================ 11. the Hourglass
SA=('FFF6C8','FFB41E')
def hgr(z): a=np.abs(z); return .038+.200*sm(.0,.165,a)*(1-.28*sm(.24,.36,a))
def hglass(p): return np.maximum(np.hypot(p[:,0],p[:,1])-hgr(p[:,2]),np.abs(p[:,2])-.36)*.62
def hg_c(p,N,A,cv):
    z=p[:,2]; k=mix(rgb('2A5A74'),rgb('A8E4F0'),.35+.5*fbm(p,5.,2,2)); r=np.hypot(p[:,0],p[:,1]); th=np.arctan2(p[:,0],p[:,1]); s=np.maximum(sm(.006,-.006,z-.165-.010*np.sin(th*3))*(z>-.02),sm(.006,-.006,z+.215-.018*np.sin(th*2))); n=noise(p,70.,3.); ks=mix(rgb(SA[1]),rgb(SA[0]),sm(.3,.8,n)); k=mix(k,ks,s); a=np.arctan2(p[:,0],-p[:,1]); hi=sm(.10,.03,np.abs(a-.75))*sm(.30,.24,np.abs(np.abs(z)-.18)*2.4); k=mix(k,rgb('FFFFFF'),hi*.75); return k,ks*(s*.55)[:,None]+k*.10
HG=[Shape(hglass,hg_c)]
for z in (-.40,.40): HG.append(Shape(lambda p,z=z:cyl(p,(0,0,z),.325,.045,.018),GD,.003,(0,0,z),(.35,.35,.06)))
for z in (-.352,.352): HG.append(Shape(lambda p,z=z:torus(p,(0,0,z),.215,.026,None,2),BRZ,.003,(0,0,z),(.26,.26,.04)))
for i in range(3): a=2*PI*(i+.5)/3+PI/3*0; o=(np.sin(a)*.268,-np.cos(a)*.268); HG.append(bone_((o[0],o[1],-.34),(o[0],o[1],.34),.034,None,.004,1.55))
HG+=[skl((0,-.02,.520),.110,None,SA[1])]
# ================================================================ 12. the Loaded Dice
PU=('FDEBFF','C24CFF'); DH=.26
def die(p):
    d=box(p,(0,0,0),(DH,)*3,.055); return d+.016*sm(.012,-.010,pips(p)[0])
PIP={1:[(0,0)],2:[(-1,1),(1,-1)],3:[(-1,1),(0,0),(1,-1)],4:[(-1,1),(1,1),(-1,-1),(1,-1)],5:[(-1,1),(1,1),(0,0),(-1,-1),(1,-1)],6:[(-1,1),(1,1),(-1,0),(1,0),(-1,-1),(1,-1)]}
def pips(p):
    a=np.abs(p); ax=a.argmax(-1); sg=np.sign(p[np.arange(len(p)),ax]); d=np.full(len(p),9.,np.float32)
    for x in range(3):
        for s,n in ((1,{0:3,1:5,2:1}[x]),(-1,{0:4,1:2,2:6}[x])):
            m=(ax==x)&(sg==s)
            if not m.any(): continue
            o=[i for i in range(3) if i!=x]; u=p[m][:,o]
            if n==1: e=sten(u*1.05/1.05+np.array([0,.0],np.float32)*0)*1.; e=np.minimum(e,9.) 
            else: e=np.min(np.stack([np.hypot(u[:,0]-i*.128,u[:,1]-j*.128) for i,j in PIP[n]],-1),-1)-.044
            d[m]=e
    return d,ax
def die_c(p,N,A,cv):
    k,g=bonec('FFF4DC','C8AC78',5.)(p,N,A,cv); d,_=pips(p); m=sm(.006,-.004,d); k=mix(k,rgb('6A2AA0'),sm(.022,.004,d)*.55); k=mix(k,rgb(PU[1]),m); k=mix(k,rgb(PU[0]),sm(-.012,-.030,d)); e=np.sort(np.abs(p),-1)[:,1]; k=mix(k,rgb('E8B84A'),sm(.222,.236,e)*.85); return k,rgb(PU[1])*(m*.85)[:,None]
DI=[Shape(die,die_c)]
# ================================================================ the stand in the tavern they rest on
VEL=lambda p,N,A,cv:(mix(rgb('3A0F4E'),rgb('8E35B4'),np.clip(.25+.55*fbm(p,5.,1,3)+.35*sm(.62,.74,p[:,2]),0,1)),G0(p))
SN=[Shape(lambda p:cyl(p,(0,0,.035),.330,.035,.016),GD,.004,(0,0,.035),(.36,.36,.06)),Shape(lambda p:cyl(p,(0,0,.605),.345,.030,.014),GD,.004,(0,0,.605),(.38,.38,.05)),egg((0,0,.700),(.335,.335,.105),VEL,.004),
 Shape(lambda p:torus(p,(0,0,.668),.325,.024,None,2),BRZ,.003,(0,0,.668),(.37,.37,.04)),skl((0,-.215,.290),.150,None,'FFB41E')]
for i in range(3): a=2*PI*i/3+PI/3; o=(np.sin(a),-np.cos(a)); SN.append(bone_((o[0]*.255,o[1]*.255,.085),(o[0]*.215,o[1]*.215,.560),.046,None,.006,1.5))
B_=lambda c,lo,hi,h,tr,res,cage=.024,**kw:PT(c,lo,hi,h,tr,res,cage,aow=.6,**kw)
QR={'HBody':B_(HB,(-.24,-.80,.36),(.24,.60,1.12),.0085,1000,1.05,.020),'HHead':B_(HH,(-.27,-.54,-.14),(.27,.16,.40),.0068,900,1.35,.016),'HJaw':B_(HJ,(-.12,-.34,-.09),(.12,.07,.10),.0055,220,1.1,.014),
 'HLegF':B_(LF,(-.10,-.17,-.60),(.10,.13,.08),.0065,260,1.,.014),'HLegB':B_(LB_,(-.10,-.16,-.65),(.10,.18,.09),.0065,280,1.,.014),'HTail':B_(HT,(-.08,-.07,-.07),(.08,.40,.46),.0065,170,.9,.014),
 'RSkull':B_(SK,(-.60,-.66,-.62),(.60,.60,.62),.0110,900,1.0,.024),'RKeg':B_(KG,(-.41,-.41,-.44),(.41,.41,.62),.0128,620,1.1,.020),
 'RJar':B_(JR,(-.32,-.32,-.33),(.32,.32,.62),.0080,900,1.25,.018),'RGhost':B_(GO_,(-.32,-.26,-.36),(.32,.62,.26),.0095,420,.95,.018),
 'RPost':B_(PO,(-.52,-.52,-.01),(.52,.52,.78),.0135,520,.75,.018),'RBow':B_(BW_,(-.72,-.62,-.20),(.72,.64,.20),.0085,1000,1.05,.018),'RBolt':B_(BT,(-.12,-.45,-.06),(.12,.43,.06),.0060,200,.9,.016,locks=BT),
 'RFist':B_(FS,(-.52,-.54,-.46),(.52,1.02,.46),.0100,1500,.95,.020),'RBell':B_(BE,(-.41,-.41,-.10),(.41,.41,1.06),.0090,1100,1.0,.018),
 'RMirror':B_(MI,(-.48,-.18,-.96),(.48,.14,.62),.0085,900,1.1,.018),'RSpider':B_(SD,(-.30,-.40,.03),(.30,.56,.62),.0080,900,1.05,.018),'RSLeg':B_(LG,(-.06,-.06,-.27),(.53,.06,.27),.0065,170,.85,.014),
 'RBlade':B_(GU_,(-.80,-.80,-.18),(.80,.98,.36),.0110,700,.95,.022,locks=GU_),'RGlass':B_(HG,(-.36,-.36,-.46),(.36,.36,.66),.0085,1100,1.1,.018),'RDie':B_(DI,(-.28,-.28,-.28),(.28,.28,.28),.0065,420,1.15,.016),
 'RStand':B_(SN,(-.40,-.44,-.01),(.40,.40,.83),.0110,1000,.95,.020)}
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); only=sys.argv[2].split(',') if len(sys.argv)>2 and sys.argv[2] else list(QR); q={k:dict(QR[k]) for k in only}
    if T<=1024:
        for v in q.values(): v['h']*=1.35
    for v in q.values():
        if 'locks' in v: v['low']=with_locks(v['locks'],v['lo'],v['hi'],v['h'],v['tris'])
        v['round']=True
    lo,files=finish(q,T,'relics' if T>1024 else 'relicst','out',None,.8)
    if T>1024: webp(files,'out/relics',(88,88,84),(1536,1024,512)); export(list(lo.values()),'out/relics.glb')
    n=len(only); c_=int(np.ceil(np.sqrt(n*1.4))); st=1.55
    for i,k in enumerate(only): lo[k].location=((i%c_-(c_-1)/2)*st,0,((n-1)//c_-i//c_)*st)
    w=c_*st; hgt=((n-1)//c_+1)*st
    for nm,(az,el) in dict(a=(-24,16),b=(150,18)).items(): shot(f'out/rl_{nm}.png',(0,0,(hgt-st)/2+.1),max(w,hgt*1.25)*1.75+1.,az,el,(1500,1150),62,10)
