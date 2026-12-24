"""The Bone Drop's chest and the hand that rises out of it (scripts/reliquary.gd, scripts/chest_show.gd), one sheet.
CBody = the box: dark oak planks between femur posts, a ribcage on the front, crossed bones on the sides, the skull's jaw, red velvet inside
(0,0,0 = the plinth's top under its middle). CLid = the barrel lid, bone hoops and a spine over it, the skull on its front (0,0,0 = its hinge).
CHorns goes with the lid. CBodyT / CLidT / CLock = the metal, painted grey: the game tints it from iron to gold with the drop's rarity.
CPlinth = the round stone stand (its top at z = 0). HArm / HWrist / HPalm / HBoneL / HBoneS / HTip = the hand: forearm (one unit long,
hanging from the wrist), wrist, palm, a long and a short finger bone and the claw, each standing on its own joint, the palm to the front.
TLuck (a four-leaved clover) and TLevel (a gold arrow up) = the prizes a Lucky Start and a free Armory level show on the palm.
Front -y, z up, metres. The sizes follow BODY, LID_R, LID_SQUASH in reliquary.gd."""
from forms import *
from envelope import P
BW_,BD_,Z0_,Z1_=.58,.37,.07,.63; LR,LQ=.37,.62
BN1=bonec('F3E4C2','B08E5E',3.); BN2=bonec('F8EED4','D2B684',6.); STL=metal('E2E2EA','55555F',4.)
def crk(p,f,s,w=.030): n=fbm(p,f,s,3); return sm(w,w*.25,np.abs(n-.5))*sm(.50,.62,fbm(p,f*.45,s+9.,2))      # hairline cracks
def bone(s=0.,base=BN1):
    def c(p,N,A,cv): k,g=base(p,N,A,cv); k=mix(k,rgb('5A3E22'),.62*crk(p,9.,s)); return mix(k,rgb('6A4A2C'),.45*sm(.55,.15,A)),g
    return c
def oak(q,ax,s=0.,n=1.):    # dark stained oak, its grain along axis ax
    st=[1.,1.,1.]; st[ax]=.08; g=fbm(q*V(*st),34.,s,3); r=.5+.5*np.sin(fbm(q*V(*st),9.,s+5,2)*46.); k=mix(rgb('2A1712'),rgb('6E4029'),sm(.28,.72,g)); return k*(.80+.30*r)[:,None]
VLV=lambda p,N,A,cv:(mix(rgb('3A0610'),rgb('A01626'),sm(.2,.8,.45+.35*N[:,2]+.4*(fbm(p,7,3)-.5)))*(.90+.2*noise(p,70.)[:,None]),G0(p))
# ---------------------------------------------------------------- the box
def grooves(u,n,off=0.): i,e=planks(u,n,off); return i,e
def walls(p):
    out=box(p,(0,0,.35),(BW_,BD_,.28),.012); inn=box(p,(0,0,.46),(BW_-.055,BD_-.055,.34),.012); i,e=grooves(p[:,2]-Z0_,1/.112); return S(out+.0060*sm(.010,.0,e)-.0022*fbm(p*V(1,1,.35),26.,1.,2),inn,.004)
def wallc(p,N,A,cv):
    inside=(np.abs(p[:,0])<BW_-.045)&(np.abs(p[:,1])<BD_-.045)&(p[:,2]>.10); i,e=grooves(p[:,2]-Z0_,1/.112); side=np.abs(N[:,0])>.7; k=np.where(side[:,None],oak(p+V(0,0,3.)*i[:,None],1,7.),oak(p+V(0,0,3.)*i[:,None],0,2.)); k=k*(.82+.36*hsh(i,2.))[:,None]*(.35+.65*sm(.0,.012,e))[:,None]
    k=mix(k,k*1.9+.03,.35*sm(.2,.9,cv)); k=k*(.66+.34*sm(.07,.40,p[:,2]))[:,None]; v,_=VLV(p,N,A,cv); return np.where(inside[:,None],v,k),G0(p)
def femur(a,b,r,R_=1.42,side=(1,0,0)):
    """a long bone: a waisted shaft and two knuckles at each end"""
    a,b=V(*a),V(*b); d=(b-a)/np.linalg.norm(b-a); s=V(*side); s=s-d*(s@d); s/=np.linalg.norm(s)
    def f(p):
        t=np.clip(((p-a)@d)/np.linalg.norm(b-a),0,1); q=ln(p-a-t[:,None]*(b-a)); e=q-r*(1.-.22*np.sin(PI*t)); o=None
        for c in (a,b):
            for m in (1,-1): k=ln(p-c-s*m*r*.78)-r*R_*.86; o=k if o is None else U(o,k,r*.35)
        return U(e,o,r*.95)*.9
    c,h=bb([a,b],r*2.6); return f,c,h
def FM(a,b,r,k=.0,side=(1,0,0),col=None,s=0.): f,c,h=femur(a,b,r,1.42,side); return Shape(f,col or bone(s),k,c,h)
CB=[Shape(walls,wallc)]
for x in (1,-1):
    for y in (1,-1): CB.append(FM((x*.588,y*.378,Z0_+.012),(x*.588,y*.378,Z1_-.012),.044,.0,(1,.6*x*y,0),None,x+2*y))
FY=-BD_
CB.append(Shape(lambda p:un([cap(p,(0,FY-.030,z),(0,FY-.034,z-l),r,r*.92) for z,l,r in ((.435,.055,.040),(.355,.055,.034),(.275,.055,.031),(.200,.045,.028))]+[cap(p,(0,FY-.020,.44),(0,FY-.024,.14),.020,.016)],.012),bone(4.),.0,(0,FY-.03,.30),(.06,.06,.20)))
for i,(z,L,dr) in enumerate(((.428,.40,.052),(.350,.445,.066),(.272,.445,.074),(.200,.375,.070))):
    q=[(.012,FY-.034,z),(.10,FY-.060,z+.018),(.22,FY-.074,z+.016),(.33,FY-.058,z-.012),(L,FY-.020,z-dr)]; pts=curve(q,5); m=len(pts); rs=[.021+.005*np.sin(PI*k/(m-1))-.007*(k/(m-1))**2 for k in range(m)]; cc_,hh=bb(pts,.04)
    CB.append(Shape(lambda p,pts=pts,rs=rs:tube(mir(p)*V(1,1.0,1),pts,rs,.003),bone(6.+i),.010,(0,cc_[1],cc_[2]),(cc_[0]+hh[0],hh[1],hh[2])))
for x in (1,-1):
    for s in (1,-1): CB.append(FM((x*.606,s*.235,.185),(x*.606,-s*.235,.515),.024,.0,(0,1,1),bone(11.),0.))
# the jaw under the lid's skull
JW=[(.112,-.385,.572),(.112,-.415,.532),(.090,-.470,.506),(.047,-.506,.490),(0,-.516,.486)]
CB.append(Shape(lambda p:U(tube(mir(p)*V(1,1,.72)+V(0,0,.28*.50),curve(JW,5),[.026+.003*np.sin(PI*k/20) for k in range(21)],.004)*.9,ell(p,(0,-.522,.462),(.046,.022,.024)),.03),bone(12.,bonec('F8ECCF','B8935F',3.)),.004,(0,-.44,.53),(.18,.13,.11)))
def teeth(yc,z0,z1,R,n,w):
    def f(p):
        d=None; m=mir(p)
        for i in range(n):
            a=(i+.5)*w; c=(R*np.sin(a),yc-R*np.cos(a)); e=box(m,(c[0],c[1],(z0+z1)/2),(.0098,.0085,(z1-z0)/2*(1.-.06*i)),.006,rot(0,0,a)); d=e if d is None else np.minimum(d,e)
        return d
    return f
TTH=lambda p,N,A,cv:(mix(mix(rgb('8E6A3C'),rgb('FFF6DA'),sm(.15,.75,A)),rgb('FFFBEA'),.4*sm(.2,.9,cv)),G0(p))
CB.append(Shape(teeth(-.436,.488,.556,.074,5,.285),TTH,.0,(0,-.46,.52),(.09,.06,.05)))
# ---------------------------------------------------------------- its metal
def frame_(p,z,hx,hy,hz,t,r=.006): q=np.maximum(np.abs(p[:,0])-hx,np.abs(p[:,1])-hy); d=np.maximum(np.maximum(q,-q-t),np.abs(p[:,2]-z)-hz); return d
def band(z,hz,t=.030):
    def f(p):
        d=frame_(p,z,BW_+.014,BD_+.014,hz,t); g=np.abs(np.abs(p[:,2]-z)-hz*.62); return d+.0040*sm(.0055,.0,g)
    return f
def bandlow(z,hz,t=.030):
    X,Y=BW_+.016,BD_+.016; return [bmesh_((0,m*(Y-t/2),z),(X,t/2,hz+.001),None,.005) for m in (1,-1)]+[bmesh_((m*(X-t/2),0,z),(t/2,Y-t,hz+.001),None,.005) for m in (1,-1)]
def studlow(L,r,ax,s=1): return [cmesh_(tuple(V(*c)+(V(0,-r*.30,0) if ax==1 else V(np.sign(c[0])*r*.30,0,0))),r*1.06,r*.42,8,ax,r*.62) if (ax==1 or c[0]>0) else cmesh_(tuple(V(*c)-V(r*.30,0,0)),r*.62,r*.42,8,ax,r*1.06) for c in L]
def studs(L,r,ax): return lambda p:un([ell(p,c,(r,r*.72,r) if ax==1 else (r*.72,r,r)) for c in L],0.)
BT_=[Shape(band(.112,.036),STL,.0,(0,0,.112),(.62,.41,.05)),Shape(band(.603,.027),STL,.0,(0,0,.603),(.62,.41,.04))]
BLOW=bandlow(.112,.036)+bandlow(.603,.027)
for z in (.112,.603):
    X=[-.48,-.36,-.24,-.12,0,.12,.24,.36,.48]; X=[x for x in X if not (z>.5 and abs(x)<.2)]
    BT_.append(Shape(studs([(x,-BD_-.018,z) for x in X],.0185,1),STL,.003,(0,-BD_-.018,z),(.52,.03,.03))); BLOW+=studlow([(x,-BD_-.018,z) for x in X],.0185,1)
    for s in (1,-1): BT_.append(Shape(studs([(s*(BW_+.018),y,z) for y in (-.25,-.125,0,.125,.25)],.0185,0),STL,.003,(s*(BW_+.018),0,z),(.03,.29,.03))); BLOW+=studlow([(s*(BW_+.018),y,z) for y in (-.25,-.125,0,.125,.25)],.0185,0)
# ---------------------------------------------------------------- the lid (0,0,0 = its hinge)
def arc(a,k=0.): return V(0,-LR-np.cos(a)*(LR+k),np.sin(a)*(LR*LQ+k))
def ebar(p,k=0.): y,z=(p[:,1]+LR)/(LR+k),p[:,2]/(LR*LQ+k); r=np.sqrt(y*y+z*z); g=np.sqrt((y/(LR+k))**2+(z/(LR*LQ+k))**2); return r*(r-1)/np.maximum(g,1e-5)
def barrel(p):
    a=np.arctan2(p[:,2]/LQ,-(p[:,1]+LR)); i,e=grooves(a/PI,7.); o=ebar(p)*.95+.0065*sm(.012,.0,e*PI*LR)-.0020*fbm(p*V(.35,1,1),26.,4.,2); o=np.maximum(np.maximum(o,np.abs(p[:,0])-.592),-p[:,2]-.002); inn=np.maximum(ebar(p,-.040),np.abs(p[:,0])-.550); return S(o,inn,.004)
def barrc(p,N,A,cv):
    a=np.arctan2(p[:,2]/LQ,-(p[:,1]+LR)); i,e=grooves(a/PI,7.); ins=(ebar(p,-.030)<0)&(np.abs(p[:,0])<.565); side=np.abs(N[:,0])>.7; j,e2=grooves(p[:,2]+1.,1/.076); k=np.where(side[:,None],oak(p+V(0,0,3.)*j[:,None],1,9.)*(.35+.65*sm(0.,.010,e2))[:,None],oak(p+V(0,3.,0)*i[:,None],0,3.)*(.35+.65*sm(0,.012,e*PI*LR))[:,None]*(.84+.34*hsh(i,5.))[:,None]); k=mix(k,k*1.9+.03,.35*sm(.2,.9,cv)); v,_=VLV(p,N,A,cv); return np.where(ins[:,None],v,k),G0(p)
LD=[Shape(barrel,barrc)]
for x in (.505,-.505):
    pts=[tuple(arc(a,.018)+V(x,0,0)) for a in np.linspace(.05,PI-.05,17)]; cc_,hh=bb(pts,.09)
    LD.append(Shape(lambda p,pts=pts,x=x:U(tube(p,pts,[.036-.007*np.sin(PI*k/16) for k in range(17)],.004),un([sph(p,tuple(V(*pts[j])+V(m*.026,0,.0)),.042) for j in (0,-1) for m in (1,-1)],.012),.03),bone(13.+x),.0,cc_,hh))
for a in (.62,.92,1.22,2.0,2.28,2.56,2.84):
    c=arc(a,.012); t=arc(a+.02)-arc(a-.02); t/=np.linalg.norm(t); n=np.cross(V(1,0,0),t); n=n if n@V(0,-np.cos(a),np.sin(a))>0 else -n; R=np.stack([V(1,0,0),t,n],-1).astype(np.float32); s=.92+.12*np.sin(a*2)
    LD.append(Shape(lambda p,c=c,R=R,s=s:(lambda q:U(U(ell(q,(0,0,.008),(.056,.034,.034)),un([cap(mir(q),(.03,0,.012),(.098,.020,.012),.018,.0085)]),.018),cap(q,(0,.0,.02),(0,.022,.078),.017,.007),.018)*s)(loc(p,c,R)/s),bone(20.+a),.0,tuple(c),(.13,.12,.12)))
for sx in (1,-1):       # a fan of five bones on each end of the barrel
    for k in range(5):
        a=PI*(.12+.19*k); d=V(0,-np.cos(a),np.sin(a)*LQ); b=V(sx*.600,-LR,.030); LD.append(FM(tuple(b+d*.085),tuple(b+d*.275),.0165,.0,(0,1,.2),bone(30.+k)))
    LD.append(Shape(lambda p,sx=sx:ell(p,(sx*.598,-LR,.028),(.022,.070,.044)),bone(37.),.004,(sx*.598,-LR,.028),(.04,.09,.06)))
SC,SR=(0,-.722,.088),.218
def kskull(p):
    q=loc(p,SC)/SR; m=mir(q); d=ell(q,(0,.12,.30),(.80,.88,.74)); d=U(d,ell(q,(0,-.50,-.10),(.50,.36,.46)),.22); d=S(d,ell(m,(.93,-.16,.10),(.20,.40,.30)),.16)
    d=U(d,tube(m,[(0,-.80,.10),(.28,-.79,.225),(.56,-.58,.36),(.70,-.30,.36)],[.115,.120,.105,.06],.04),.10); d=U(d,tube(m,[(.24,-.76,-.26),(.50,-.66,-.24),(.70,-.38,-.16),(.80,.02,-.02)],[.10,.115,.090,.060],.03),.07)
    d=U(d,box(q,(0,-.56,-.44),(.31,.27,.17),.12),.10); d=S(d,ell(m,(.315,-.86,.005),(.225,.40,.185),rot(0,-.26,0)),.045); d=S(d,U(ell(m,(.055,-.92,-.255),(.062,.26,.105),rot(0,.22,0)),ell(q,(0,-.92,-.20),(.045,.24,.08)),.03),.025)
    d=S(d,ell(m,(.50,-.88,-.46),(.12,.12,.12)),.08); d=d+.010*crk(q,2.6,3.,.026); return d*SR
def kskullc(p,N,A,cv):
    q=loc(p,SC)/SR; m=mir(q); k,g=bone(3.,bonec('F8ECCF','B8935F',3.))(p,N,A,cv); e=ell(m,(.315,-.84,.005),(.235,.50,.195),rot(0,-.26,0)); deep=sm(.02,-.13,e)*(q[:,1]>-.86); k=mix(k,rgb('1C0D0A'),deep); n=ell(m,(.055,-.90,-.25),(.075,.30,.120),rot(0,.22,0)); k=mix(k,rgb('1C0D0A'),sm(.01,-.05,n)); k=mix(k,rgb('7A5230'),.55*sm(.55,.72,fbm(q,3.1,5.))*sm(.0,.8,q[:,2])); k=mix(k,rgb('3A2212'),.75*crk(q,2.6,3.,.030)); return k,g
LD.append(Shape(kskull,kskullc,.004,(0,-.74,.10),(.20,.22,.25)))
LD.append(Shape(teeth(-.806,-.074,.006,.077,5,.285),TTH,.004,(0,-.83,-.03),(.09,.06,.06)))
HR=[rhorn([(.105,-.690,.215),(.205,-.700,.262),(.310,-.735,.315),(.375,-.790,.405),(.370,-.830,.505),(.320,-.845,.590)],.056,.006,lambda p,N,A,cv,u:(lambda k:(mix(k,np.minimum(k*1.6+.05,1),.4*sm(.2,.9,cv)),G0(p)))(mix(mix(rgb('2E2320'),rgb('6B5546'),sm(.05,.55,u)),rgb('E2CDA6'),sm(.60,1.,u))*(.74+.5*fbm(p*V(1,1,3.),16.,2.,2))[:,None]),11,.0050)]
TP=LR*LQ
LT_=[Shape(lambda p:S(box(p,(0,-2*LR-.004,.020),(.604,.030,.026),.006),box(p,(0,-2*LR-.036,.020),(.62,.006,.009),.002),.002),STL,.0,(0,-2*LR,.02),(.63,.05,.04)),Shape(lambda p:box(p,(0,.004,.020),(.604,.026,.026),.006),STL,.0,(0,0,.02),(.63,.05,.04)),
 Shape(lambda p:box(mir(p),(.594,-LR,.016),(.016,LR,.018),.005),STL,.0,(0,-LR,.02),(.63,.40,.03)),
 Shape(lambda p:un([cyl(p,(0,-LR,TP+.012),.098,.018,.008,None,2),torus(p,(0,-LR,TP+.034),.082,.014,None,2)],.006),STL,.0,(0,-LR,TP+.02),(.13,.13,.05))]
LST=[(s*x,-2*LR-.030,.020) for s in (1,-1) for x in (.24,.35,.46)]; NM=len(LT_)
LT_.append(Shape(studs(LST,.0185,1),STL,.003,(0,-2*LR-.03,.02),(.52,.04,.04)))
LLOW=[bmesh_((0,-2*LR-.005,.020),(.605,.031,.027),None,.006),bmesh_((0,.004,.020),(.605,.027,.027),None,.006)]+[bmesh_((m*.594,-LR,.016),(.017,LR-.026,.019),None,.005) for m in (1,-1)]+studlow(LST,.0185,1)
for i in range(5):
    a=2*PI*i/5+PI/2; at=lambda r,z:(np.cos(a)*r,-LR+np.sin(a)*r,TP+z); LT_.append(horn([at(.078,.030),at(.100,.080),at(.094,.130),at(.060,.170)],.0185,.0055,STL,.008,6,False))
def lidlow(): return join_(LLOW+[lower(*mesh(model([LT_[3]]+LT_[NM+1:])[0],(-.15,-LR-.15,TP-.03),(.15,-LR+.15,TP+.20),.0050),620)])
# ---------------------------------------------------------------- the padlock (0,0,0 = its middle)
def lockf(p):
    b=box(p,(0,0,0),(.064,.024,.056),.020); b=U(b,cyl(p,(0,-.022,-.002),.040,.006,.003,None,1),.003); d=np.minimum(cyl(p,(0,-.03,.010),.0125,.02,.002,None,1),box(p,(0,-.03,-.014),(.0060,.02,.020),.002)); return S(b,d,.002)
def lockc(p,N,A,cv): k,g=STL(p,N,A,cv); d=np.minimum(cyl(p,(0,-.03,.010),.0135,.03,.002,None,1),box(p,(0,-.03,-.014),(.0070,.03,.021),.002)); return mix(k,rgb('0C0608'),sm(.002,-.001,d)),g
LK=[Shape(lockf,lockc),Shape(lambda p:tube(p,[(-.036,0,.045)]+[(-.036*np.cos(a),0,.075+.036*np.sin(a)) for a in np.linspace(0,PI,11)]+[(.036,0,.045)],[.0125]*13,.0),STL,.004)]
# ---------------------------------------------------------------- the stone stand
def plin(p):
    r=ln(p[:,:2]); a=np.arctan2(p[:,1],p[:,0]); z=p[:,2]; w=.010*(fbm(p,5.,3.,3)-.5); up=cyl(p,(0,0,-.055),.925,.055,.020,None,2)+w*sm(.80,.92,r); i=np.floor(a/(2*PI)*10+100.); e=np.abs(np.modf(a/(2*PI)*10+100.)[0]-.5); g=(.5-e)*2*PI/10*r; up=up+.012*sm(.012,.0,g)*sm(.60,.66,r); up=up+.0075*(sm(.010,.0,np.abs(r-.640))+sm(.010,.0,np.abs(r-.868)))*(z>-.03)
    i2=np.abs(np.modf(a/(2*PI)*12+100.25)[0]-.5); g2=(.5-i2)*2*PI/12*r; lo=cyl(p,(0,0,-.165),1.005,.055,.022,None,2)+w*1.2+.014*sm(.013,.0,g2); c=.006*crk(p*V(1,1,.2),3.2,2.,.022)*(r<.62); return np.minimum(up+c,lo)*.9
def plinc(p,N,A,cv):
    r=ln(p[:,:2]); a=np.arctan2(p[:,1],p[:,0]); low=p[:,2]<-.108; i=np.where(low,np.floor(a/(2*PI)*12+100.25)+30,np.where(r>.64,np.floor(a/(2*PI)*10+100.),77.)); k=mix(rgb('2B2733'),rgb('6B6474'),sm(.25,.75,fbm(p,5.,1.,4)))*(.84+.30*hsh(i,3.))[:,None]; k=mix(k,rgb('15121A'),.8*crk(p*V(1,1,.2),3.2,2.,.026)*(r<.62)); k=mix(k,rgb('A79FA8'),.45*sm(.25,.95,cv)); return mix(k,rgb('4C5A3E'),.35*sm(.58,.70,fbm(p,4.,8.,3))*sm(.75,.95,r)),G0(p)
PL=[Shape(plin,plinc)]
# ---------------------------------------------------------------- the hand
def phal(l,r,s):
    def f(p):
        x,y,z=p.T; t=np.clip(z/l,0,1); rr=r*(.70+.34*(1-t)**5+.0*t); q=np.stack([x,y*1.12],-1); d=np.maximum(ln(q)-rr,np.maximum(-z,z-l)); d=cap(p,(0,0,.006),(0,0,l-.006),r*.78,r*.64); d=U(d,ell(p,(0,0,.006),(r*1.30,r*1.10,r*.88)),r*.8); d=U(d,U(sph(mir(p),(r*.48,-.0,l-.004),r*.84),ell(p,(0,0,l-.012),(r*.9,r*.8,r*.7)),r*.3),r*.7); d=S(d,ell(p,(0,-.004,l+r*.98),(r*.30,r*1.5,r*.36)),r*.3); return d+.0012*crk(p,16.,s,.04)
    def c(p,N,A,cv): k,g=BN2(p*2.2,N,A,cv); t=p[:,2]/l; k=mix(k,rgb('8C6238'),.55*(sm(.20,.02,t)+sm(.80,.98,t))*sm(.35,.75,fbm(p,24.,s,2)+.12)); return mix(k,rgb('4A3018'),.6*crk(p,16.,s,.045)),g
    return f,c
HL=[Shape(*phal(.155,.0285,1.))]; HS=[Shape(*phal(.100,.0265,5.))]
CLW=[(0,.0,.0),(0,.002,.030),(0,-.002,.060),(0,-.016,.090),(0,-.038,.112)]
HT_=[Shape(lambda p:U(U(tube(p,curve(CLW,5),[.0205-.0175*(k/20)**1.25 for k in range(21)],.002),ell(p,(0,0,.004),(.034,.029,.023)),.018),ell(p,(0,-.012,.034),(.015,.012,.018)),.01),lambda p,N,A,cv:(lambda t:(mix(mix(BN2(p*2.2,N,A,cv)[0],rgb('8A6844'),sm(.25,.55,t)),rgb('2A1A14'),sm(.45,.9,t)),G0(p)))(p[:,2]/.112))]
KX=[(-.135,.25),(-.045,.275),(.045,.262),(.135,.225)]
def meta(a,b,r):
    a,b=V(*a),V(*b); d=(b-a)/np.linalg.norm(b-a); s=V(d[2],0,-d[0]); s/=np.linalg.norm(s)
    return lambda p:U(U((lambda t:ln(p-a-t[:,None]*(b-a))-r*(.92-.30*np.sin(PI*np.clip(t*1.05,0,1))))(np.clip(((p-a)@(b-a))/((b-a)@(b-a)),0,1)),un([sph(p,tuple(b-d*.006+s*m*r*.42),r*.90) for m in (1,-1)],r*.3),r*.9),sph(p,tuple(a+d*.01),r*1.18),r*.8)
HP_=[Shape(meta((x*.52,0,.012),(x,0,y),.0305),bone(40.+i,BN2),.006,(x*.76,0,y*.5),(.09,.07,.19)) for i,(x,y) in enumerate(KX)]+[Shape(meta((-.072,-.004,.004),(-.17,-.03,.06),.0325),bone(45.,BN2),.006,(-.12,-.02,.03),(.12,.08,.09))]
WR_=[Shape(lambda p,c=c,r=r:ell(p,c,(r*1.10,r*.95,r*.90)),bone(50.+i,BN2),.004,c,(.06,.06,.06)) for i,(c,r) in enumerate([((-.082,0,-.004),.036),((-.030,-.010,.004),.038),((.024,-.008,.0),.037),((.078,0,-.004),.035),((-.062,0,.046),.034),((-.010,-.008,.056),.037),((.044,-.002,.050),.035)])]
def fore(x0,x1,x2,r,s): pts=[(x2*1.25,0,-1.),(x1*1.15,.0,-.80),(x1,.006,-.50),(x0*.95,.004,-.22),(x0,0,-.045)]; pt=curve(pts,5); rs=[r*(1.12+.55*abs(2*k/20-1)**6-.10*np.sin(PI*k/20)) for k in range(21)]; c,h=bb(pt,.08); return Shape(lambda p:U(tube(p,pt,rs,.004),un([sph(p,(x0+m*r*.55,0,-.040),r*1.32) for m in (1,-1)],.01),.02),bone(s,BN2),.0,c,h)
HA=[fore(-.062,-.085,-.062,.0335,60.),fore(.066,.092,.070,.0300,61.)]
# ---------------------------------------------------------------- two prizes for the palm (0,0,0 = the middle)
GDL=metal('FFD45A','A8621A',5.); UPX=np.stack([V(1,0,0),V(0,0,1),V(0,-1,0)],-1).astype(np.float32)
def leaf(p,i):
    a=PI/4+i*PI/2; u=p@V(np.cos(a),0,np.sin(a)); v=np.abs(p@V(-np.sin(a),0,np.cos(a))); y=p[:,1]+.10*np.clip(u,0,1)**1.5-.012; return u,v,y
def leaff(i):
    def f(p):
        u,v,y=leaf(p,i); q=np.stack([u,v,y],-1); d=U(ell(q,(.225,.062,0),(.108,.090,.040)),cap(q,(.03,0,0),(.17,.02,0),.022,.052),.05); d=S(d,ell(q,(.360,0,0),(.050,.030,.10)),.03); return d+.010*sm(.014,.0,v)*sm(.02,.08,u)*sm(.33,.24,u)+.0016*sm(.010,.0,np.abs(np.modf((u-v*1.25)*15.+9.)[0]-.5)/15.)*sm(.02,.05,v)
    return f
def leafc(i):
    def c(p,N,A,cv):
        u,v,y=leaf(p,i); k=mix(rgb('0C5A2C'),rgb('3FE07A'),sm(.10,.95,.30+.45*N[:,2]*.6-N[:,1]*.35+1.2*(u-.18)+.3*(fbm(p,9.,i)-.5))); k=mix(k,rgb('C9FFB4'),.55*sm(.30,.95,cv)); return mix(k,rgb('073A1E'),.7*sm(.012,.002,v)),k*.10
    return c
TL_=[Shape(leaff(i),leafc(i),.0) for i in range(4)]+[Shape(lambda p:tube(p,curve([(0,.01,0),(.02,.015,-.14),(.075,.0,-.28),(.150,-.02,-.37)],6),[.020+.010*(k/18)**2 for k in range(19)],.004),GDL,.0,(.07,0,-.2),(.14,.06,.24)),
 Shape(lambda p:U(cyl(p,(0,-.045,0),.078,.022,.012,None,1),torus(p,(0,-.066,0),.068,.0085,None,1),.004),GDL,.0,(0,-.04,0),(.10,.06,.10)),skl((0,-.070,.004),.047,None,None)]
AP=np.array([(0,.385),(.325,.035),(.150,.035),(.150,-.135),(-.150,-.135),(-.150,.035),(-.325,.035)],np.float32); AQ=np.array([(0,-.110),(.190,-.300),(.190,-.385),(0,-.225),(-.190,-.385),(-.190,-.300)][::-1],np.float32)
def slab_(P,th,bev,rec):
    def f(p):
        q=np.stack([p[:,0],p[:,2]],-1); d=poly2(P,q); t=th*np.clip(-d/bev,.25,1.)-rec*sm(bev*1.25,bev*1.45,-d); return np.maximum(d,np.abs(p[:,1])-t)*.7
    return f
def slabc(P,bev,h1,h2):
    def c(p,N,A,cv): k,g=GDL(p,N,A,cv); d=poly2(P,np.stack([p[:,0],p[:,2]],-1)); m=sm(bev*1.30,bev*1.50,-d); e=mix(rgb(h2),rgb(h1),sm(-.2,.8,N[:,2]*.5+.6*p[:,2]/.35+.4*(fbm(p,8.,2.)-.3))); return mix(k,e,m),g+e*(.12*m)[:,None]
    return c
def cutg(p):      # a cut stone: a six-sided table and six slanted facets round it
    q=loc(p,(0,-.050,.130)); T=np.arange(6)*PI/3+PI/6; e=np.max(np.stack([q[:,0]*np.cos(t)+q[:,2]*np.sin(t) for t in T],-1),-1); return np.maximum(np.maximum(e-.054,(e*.62-q[:,1]*.785)-.0555),-q[:,1]-.043)
def cutc(p,N,A,cv): f=sm(-.7,.9,N[:,2]*.75+N[:,0]*.45); t=sm(.85,.97,-N[:,1]); k=mix(mix(rgb('0B4E9A'),rgb('8FE6FF'),f),rgb('5CC4F5'),t); return k,k*.30
TV_=[Shape(slab_(AP,.062,.045,.016),slabc(AP,.045,'E8283A','5A0818')),Shape(slab_(AQ,.050,.034,.0),GDL,.0,(0,0,-.25),(.21,.08,.16)),Shape(cutg,cutc,.0,(0,-.05,.13),(.07,.05,.07)),
 Shape(lambda p:torus(p,(0,-.050,.130),.062,.0095,None,1),GDL,.0,(0,-.05,.13),(.09,.04,.09))]
QC={'CBody':P(CB,(-.70,-.58,-.01),(.70,.47,.72),.0078,4800,.80,.026),'CBodyT':P(BT_,(-.63,-.42,.06),(.63,.42,.65),.0070,1300,.75,.014),'CLid':P(LD,(-.66,-.96,-.10),(.66,.07,.37),.0072,5200,.88,.018),'CLidT':P(LT_,(-.63,-.80,-.02),(.63,.05,.43),.0068,1200,.80,.014),
 'CHorns':P(HR,(-.46,-.92,.14),(.46,-.60,.62),.0058,700,.90,.014),'CLock':P(LK,(-.08,-.05,-.07),(.08,.05,.14),.0032,360,1.10,.008),'CPlinth':P(PL,(-1.04,-1.04,-.24),(1.04,1.04,.02),.0125,1500,.42,.022,aow=.5),
 'HArm':P(HA,(-.20,-.09,-1.09),(.20,.09,.03),.0066,420,.60,.014),'HWrist':P(WR_,(-.14,-.07,-.05),(.14,.07,.11),.0044,420,1.10,.010),'HPalm':P(HP_,(-.23,-.10,-.05),(.21,.07,.33),.0050,1100,1.15,.012),
 'HBoneL':P(HL,(-.05,-.05,-.04),(.05,.05,.20),.0030,260,1.30,.008),'HBoneS':P(HS,(-.05,-.05,-.04),(.05,.05,.15),.0028,240,1.25,.008),'HTip':P(HT_,(-.05,-.06,-.03),(.05,.05,.14),.0028,220,1.25,.008),
 'TLuck':P(TL_,(-.38,-.16,-.44),(.38,.10,.38),.0062,1500,.85,.014),'TLevel':P(TV_,(-.36,-.11,-.42),(.36,.09,.42),.0062,760,.80,.014)}
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); only=sys.argv[2].split(',') if len(sys.argv)>2 and sys.argv[2] else list(QC); q={k:dict(QC[k]) for k in only}
    if T<=1024:
        for v in q.values(): v['h']*=1.3
    for v in q.values(): v.pop('locks',None); v['round']=True
    if 'CBodyT' in q: q['CBodyT']['low']=join_(BLOW); q['CBodyT']['round']=False
    if 'CLidT' in q: q['CLidT']['low']=lidlow()
    if 'CPlinth' in q: q['CPlinth']['low']=lathe_mesh([(0,-.235),(1.0,-.235),(1.012,-.222),(1.012,-.126),(.992,-.108),(.932,-.105),(.930,-.022),(.908,.001),(.62,.001),(.30,.001),(0,.001)],36)
    lo,files=finish(q,T,'chest' if T>1024 else 'chestt','out',None,.8)
    if T>1024: webp(files,'out/chest',(88,88,84),(1536,1024,256)); export(list(lo.values()),'out/chest.glb')
    H=lambda n:n in lo
    for n in ('CLid','CLidT','CHorns'):
        if H(n): lo[n].location=(0,.37,.63)
    if H('CLock'): lo['CLock'].location=(.36,-.45,.42)
    dx=1.35
    for n,at,k in (('HArm',(dx,0,.3),1),('HWrist',(dx,0,.3),1),('HPalm',(dx,0,.35),1)):
        if H(n): lo[n].location=at
    for i,n in enumerate(('HBoneL','HBoneS','HTip')):
        if H(n): lo[n].location=(dx-.25+.25*i,-.1,.75)
    for n,x in (('TLuck',-.45),('TLevel',.45)):
        if H(n): lo[n].location=(x,-3.,.45)
    if H('TLuck'): shot('out/ch_d.png',(0,-3.,.45),2.2,-12,8,(1100,700),50,12)
    shot('out/ch_a.png',(0,0,.42),3.1,-22,17,(1100,900),50,12)
    shot('out/ch_b.png',(0,-.3,.62),1.5,14,8,(1100,900),50,12)
    if H('HPalm'): shot('out/ch_c.png',(dx,0,.45),1.9,-10,8,(700,900),50,12)
