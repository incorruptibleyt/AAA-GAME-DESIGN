"""Hunt Master (Hunter's Week's own prize, build 986): the lord of the wild hunt. QBody = a moss-green hunting coat laced in gold, two skirts of great
leaves, bracers and boots cuffed with fur, a small horn on the belt; QHood = a green hood with a stag's skull worn over the brow, its antlers lit at the
tips, a lantern hung on each; QCape = a cape of autumn leaves under a collar of fur; QBow = a horn bow with a string of light and a quiver; QPup, QHare =
a ghost pup and a Jackalope at full run: LanternLooks sets three pups after one hare, round the hero's feet. Skull, hound and hare: ../hunt/."""
from lord import *
sys.path.append('/home/user/s/hunt' if os.path.isdir('/home/user/s/hunt') else os.path.join(os.path.dirname(os.path.abspath(__file__)),'../hunt'))
import stag as ST, pack as PK
MOS=velv('4F9440','122E16',4.); MOD=velv('2E5E30','0A1D0E',6.); LEH=hide('A8642E','3A1C0C',3.,9.); LED=hide('5E3A24','1C0E08',5.,9.); GL,GL2=ST.GL,ST.GL2
FUZ=[(0,'3E2618'),(.28,'8A5E3C'),(.60,'D2A676'),(.95,'FFF0D0')]
L1=[(0,'14401C'),(.45,'4E9A34'),(1.,'CBE878')]; L2=[(0,'7A3208'),(.45,'EE9426'),(1.,'FFE490')]; L3=[(0,'5E120C'),(.45,'D43E1C'),(1.,'FFA848')]
def trim(base,F,w=.016,col='F4BE48'):
    def c(p,N,A,cv): k,g=base(p,N,A,cv); return mix(k,rgb(col)*(.72+.40*sm(-.3,.8,N[:,2]*.6-N[:,1]*.4))[:,None],sm(w,w*.6,F(p))),g
    return c
def ltile(x,y,ramp_,n=3.,lit=.0):
    """a leaf's paint: x across -1..1, y along 0..1 -> its midrib and side ribs, lighter at the rim"""
    m=sm(.085,.035,np.abs(x)); f=np.abs(np.modf(y*n*1.6-np.abs(x)*.75+20)[0]-.5); return np.maximum(m,.55*sm(.40,.47,f)*sm(1.,.8,np.abs(x)))
# ================================================================ the coat
def cutf(p): return cap(p,(0,-.30,1.19),(0,-.30,.60),.118,.070)
def cot(p): return S(tor(p)-.016,cutf(p),.012)
def vine(p):       # a gold creeper sewn up each side of the opening
    q=mir(p); e=cutf(p); z=p[:,2]; s=np.sin(z*46); d=np.abs(e-.050-.012*s)-.0042; f=np.modf(z/.0683+20)[0]-.5; sg=np.where(np.modf(z/.1366+20)[0]<.5,1,-1); u,v=f*.0683,e-.050-sg*.020; return np.minimum(d,np.sqrt((u/.021)**2+(v/.013)**2)*.013-.013)
def cot_c(p,N,A,cv): k,g=MOS(p,N,A,cv); fr=(p[:,1]<-.02); k=mix(k,rgb('F4BE48'),sm(.004,-.002,vine(p))*fr*(p[:,2]<1.12)); return mix(k,rgb('F4BE48'),sm(.020,.013,np.abs(cutf(p)-.004))*fr),g
def ves_c(p,N,A,cv):
    k,g=LEH(p,N,A,cv); x,z=p[:,0],p[:,2]; u=np.modf(z/.062+20)[0]*.062; a=np.minimum(np.abs(np.abs(x)-u*1.2-.004),np.abs(np.abs(x)-(.062-u)*1.2-.004)); k=mix(k,rgb('1E0E06'),.9*sm(.012,.007,np.abs(x))); k=mix(k,rgb('F6D890'),sm(.0085,.005,a)*(np.abs(x)<.078)*(p[:,1]<0)); return k,g
def tas(k):        # a skirt of nine great leaves; k 0 the long amber ones under, 1 the short green ones over
    n=9; z0=.660; L=(.400,.265)[k]
    def g(p):
        r,a=ang(p,1.10); u=a*n/(2*PI)+.5*k+20.; i=np.floor(u+.5); f=u-i; t=np.clip((z0-p[:,2])/L,0,1.2); hw=.60*np.clip(1-np.clip((t-.30)/.70,0,1)**2.0,0,1)**.8*(.80+.20*sm(0,.3,t)); return r,a,i,f,t,hw,L
    def f_(p):
        r,a,i,f,t,hw,L=g(p); R=.258+.46*(.64-p[:,2])+.020*k+.030*np.cos(f*PI)-.012*sm(.10,.0,np.abs(f))+.030*t**2; return np.maximum(np.abs(r-R)-.0145,np.maximum((np.abs(f)-hw)*2*PI*.32/n,np.maximum(p[:,2]-z0,(t-1.)*L)))*.70
    def c_(p,N,A,cv):
        r,a,i,f,t,hw,L=g(p); x=f/np.maximum(hw,.05); m=ltile(x,t,None,3.); K=ramp((L2 if k==0 else L1),.18+.46*t+.30*(fbm(p,9,4+k,3)-.5)+.22*(hsh(i*7,3.)-.5)+.12*sm(-.4,.8,N[:,2])); K2=ramp(L3,.55+.4*t); K=mix(K,K2,(.75 if k==0 else .0)*sm(.35,1.,t+.35*(hsh(i*3,5.)-.3)))
        K=mix(K,rgb('FFF0A8') if k==0 else rgb('E6F8A0'),m*.75); return mix(K,rgb('F4BE48'),sm(.80,.92,np.abs(x))*.8),G0(p)
    return f_,c_
t0,t1=tas(0),tas(1)
def brac(p): s,r,a=axis(mir(p),EL,WR); L_=.050+.050*np.cos(a)**2; return np.maximum(np.abs(r-(.098+.060*sm(.10,.0,s)))-.015,np.maximum(L_-.070-s,s-.160-.022*np.cos(a)))*.85
def brac_c(p,N,A,cv):
    s,r,a=axis(mir(p),EL,WR); k,g=LED(p,N,A,cv); e=np.minimum(.160+.022*np.cos(a)-s,s-.050*0-.050-.050*np.cos(a)**2+.070); k=mix(k,rgb('F4BE48'),sm(.020,.013,e)); x,y=a*.105,s-.070; lf=np.sqrt((x/.036)**2+(np.abs(y)/.062)**1.6)-1; k=mix(k,rgb('4E9A34'),sm(.04,-.04,lf)); k=mix(k,rgb('F4E08A'),sm(.05,-.02,np.abs(lf))+sm(.005,.002,np.abs(x))*(lf<0)); return np.clip(k,0,1),g
def furcuff(ax,s0,r0,w=.052):
    return lambda p:(lambda s,r,a:(np.sqrt(((r-r0)*.95)**2+((s-s0)*.80)**2)-w-.026*fbm(p*V(1,1,.6),24,3,3)+.013)*.85)(*axis(mir(p),*ax))
fuz=lambda p,N,A,cv:(ramp(FUZ,.18+.62*fbm(p*V(1,1,.5),26,3,3)+.30*sm(-.4,.7,N[:,2])),G0(p))
NB=V(.60,-.10,.79); NB=NB/np.linalg.norm(NB)       # the strap across the chest lies in this plane
def bald(p): q=(p-V(0,0,.900)); return np.maximum(np.abs(tor(p)-.026)-.013,np.abs(q@NB)-.036)*.9
def bald_c(p,N,A,cv): k,g=LED(p,N,A,cv); h=(p-V(0,0,.900))@NB; k=mix(k,rgb('F4BE48'),sm(.008,.005,np.abs(np.abs(h)-.026))); a=np.arctan2(p[:,0],-p[:,1])*.26; u=np.modf(a/.070+20)[0]-.5; return mix(k,rgb('FFE9A8'),sm(.012,.008,np.hypot(u*.070,h))),g
QB=[Part(lambda p:tor(p)+.002,ves_c,apr),Part(cot,cot_c,apr),Part(lambda p:arms(p)-.008-fe(p),MOD,ARM),Part(lambda p:legs(p)+.002-fk(p),LED,leg_wt),Part(t0[0],t0[1],skirt),Part(t1[0],t1[1],skirt),
 Part(lambda p:np.maximum(np.abs(np.sqrt(p[:,0]**2+(p[:,1]*1.13)**2)-.298)-.018,np.abs(p[:,2]-.655)-.036)*.9-.004,LED,w1('hips')),Part(bald,bald_c,torso),
 Part(brac,brac_c,FORE),Part(furcuff((EL,WR),-.012,.105,.034),fuz,FORE),Part(mitt,LEH,HAND),
 Part(lambda p:wboot(p,.006),lambda p,N,A,cv:(lambda k:(mix(k,rgb('140A05'),sm(.034,.026,p[:,2])),G0(p)))(LEH(p,N,A,cv)[0]),FOOT),
 Part(lambda p:(lambda q:np.sqrt((ln((q[:,:2]-V(.171,.012)))-.112)**2+((p[:,2]-.262)*.80)**2)-.048-.026*fbm(p*V(1,1,.6),24,3,3)+.013)(mir(p))*.85,fuz,SHIN),
 Part(lambda p:un([torus(mir(p),(.171,.012,z),.108,.014,rot(sg*.30,0,0),2) for z,sg in ((.165,1),(.165,-1))]),LED,SHIN,0.,(0,.0,.165),(.30,.14,.07))]
for sx in (1,-1): QB.append(P_(leaflet(lk([(sx*.171,-.125,.215),(sx*.171,-.160,.175),(sx*.171,-.172,.115),(sx*.171,-.205,.075)],.050,.014,L1,30.+sx,False,(1,0,0)),'E6F8A0',0.,5,1.4,.008),SHIN))
# the buckle: a stag's head in gold; the clasp: a gold leaf with foxfire in it; a small horn on the belt
QB+=[cylR((0,-.290,.655),.080,.018,frame_z((0,-1,0),(0,0,1)),GLD,w1('hips'),.012,False)]
def bstag(p): q=mir(p); return un([ell(q,(0,-.318,.645),(.026,.018,.040)),cap(q,(.012,-.316,.675),(.040,-.314,.705),.008,.007),cap(q,(.040,-.314,.705),(.044,-.314,.735),.007,.004),cap(q,(.028,-.314,.692),(.058,-.314,.700),.007,.004),ell(q,(.030,-.314,.668),(.018,.009,.010))],.008)
QB+=[Part(bstag,BON,w1('hips'),0.,(0,-.315,.685),(.08,.04,.09))]
MC_=V(0,-.292,1.075)
for a in np.linspace(-2.1,2.1,5): d=V(np.sin(a),0,np.cos(a)); QB.append(P_(leaflet(lk([tuple(MC_),tuple(MC_+d*.055+V(0,-.012,0)),tuple(MC_+d*.105+V(0,-.008,0)),tuple(MC_+d*.140)],.044,.013,[(0,'8A5210'),(.5,'F6C24A'),(1.,'FFF3B8')],60.+a,False,(float(np.cos(a)),0,float(-np.sin(a)))),'FFF6D0',0.,5,1.4,.006),w1('chest')))
QB+=[P_(orb(tuple(MC_+V(0,-.020,0)),.044,lambda p,N,A,cv:(lambda k:(k,k*.95))(mix(GL,GL2,sm(-.2,.9,N[:,2]-N[:,1]*.3))),None,10),w1('chest'))]
RH=np.stack([V(0,-1,0),V(1,0,0),V(0,0,1)],-1).astype(np.float32); QB+=placed(PK.HO,(.365,.02,.475),rot(.12,.0,.0)@RH,.255,False,w1('hips'))
# the mantle: fur round the neck and out over the shoulders, three leaves on each
for i in range(15):
    a=2*PI*(i+.5)/15; d=V(np.sin(a),-np.cos(a)*.88,0); s=V(np.cos(a),np.sin(a),0); k_=.55+.45*abs(np.sin(a)); c=V(0,0,1.170)+d*.150
    if abs(a-PI)>PI-.55: continue
    QB.append(P_(lk([tuple(c),tuple(c+d*.16*k_+V(0,0,.014)),tuple(c+d*.29*k_-V(0,0,.075)),tuple(c+d*.34*k_-V(0,0,.175))],.098,.040,FUZ,40.+i,False,tuple(s)),shoulder))
for i,(a,l,st) in enumerate(((.95,.30,L2),(1.55,.34,L1),(2.15,.30,L3))):
    for sx in (1,-1):
        d=V(sx*np.sin(a),-np.cos(a)*.9,0); s=V(np.cos(a),sx*np.sin(a),0); c=V(0,0,1.190)+d*.185; QB.append(P_(leaflet(lk([tuple(c),tuple(c+d*l*.40+V(0,0,.030)),tuple(c+d*l*.78-V(0,0,.050)),tuple(c+d*l*1.0-V(0,0,.150))],.092,.017,st,70.+i*2+sx,False,tuple(s)),'FFF2B0',0.,6,1.5,.009),shoulder))
# ================================================================ the hood, the skull, the antlers
HP_=V(0,.80,.30)      # the hood runs out in a point that hangs at the back, creases gathering into it
def hdq(p):
    d=U(hdome(p)-.004,cap(p,(0,.42,.62),tuple(HP_),.330,.085),.22); q=p-V(0,.62,.44); a=np.arctan2(p[:,0],p[:,2]-.46); w=sm(-.05,.45,p[:,1]); cr=np.abs(np.sin(a*4.5+.55*np.sin(a*2.+1.)))**1.6; return opening(p,d+.020*w*(1-cr)-.004*w,.400,.330)
def seam(p): return np.abs(p[:,0])-.075+.016*np.sin(p[:,1]*9+p[:,2]*9)*0
def hd_c(p,N,A,cv):
    k=bothways(MOS)(p,N,A,cv)[0]; k=mix(k,MOD(p,N,A,cv)[0],.55*sm(.9,.1,fbm(p,4,3,2))); k=k*(1-.35*sm(.1,-.6,cv))[:,None]; bk=sm(-.20,-.12,p[:,1]); th=np.arctan2(p[:,1]+.30,p[:,2]-.30)*.62; x=p[:,0]        # a band of gold oak leaves up the middle and round the hem
    def band(u,v,w):
        c=np.abs(np.abs(v)-w)-.007; f=np.modf(u/.150+20)[0]-.5; lf=np.sqrt((f*.150/.060)**2+(v/(.040+.012*np.cos(f*30)))**2)-1; return np.maximum(sm(.006,.0,c),sm(.06,-.04,lf)-sm(.006,.002,np.abs(v))*(lf<0)*.8)
    a=np.arctan2(p[:,0],p[:,1]-.05)*.56; m=np.maximum(band(th,x,.078)*(np.abs(x)<.095),band(a,p[:,2]-.030,.074)*(np.abs(p[:,2]-.030)<.090)*(np.abs(x)>.095))*bk; return mix(k,mix(rgb('B8761C'),rgb('FFDF86'),sm(-.4,.8,N[:,2]*.6+np.abs(N[:,1])*.3)),m),G0(p)
QH=[Shape(hdq,hd_c),rhorn(FR_+[FR_[0]],.038,.038,cord,0,0,False,1,1.,6,1)]
SKC,SKR,SKK=V(0,.17,1.015),rot(.36,0,0),1.30
def sk(x,y,z): return SKC+SKR@V(x,y,z)*SKK
QH+=placed(ST.HEAD[:5],SKC,SKR,SKK)
def ivo(p,N,A,cv,u):
    b=bonec('FFF6DE','B98F5C',5.)(p,N,A,cv)[0]; g=fbm(p*V(1,1,.18),26,7,3); k=mix(rgb('6E4A2C'),b,sm(.0,.30,u+.4*(g-.5)))*(.80+.36*g)[:,None]; h=sm(.80,.97,u); K=mix(GL,GL2,sm(.93,1.,u)); return mix(k,K,h),K*(h*1.)[:,None]
AK=.66; AR=sk(.127,.022,.30)
def anp(P): return [tuple(AR+V(x,y,z)*AK) for x,y,z in P]
for P,r0,r1 in (([(0,0,0),(.20,.12,.14),(.46,.16,.34),(.66,.08,.62),(.68,-.08,.92),(.58,-.16,1.14)],.066,.012),([(.10,.07,.07),(.17,-.16,.12),(.17,-.32,.30),(.12,-.36,.46)],.042,.008),([(.34,.14,.25),(.36,-.04,.42),(.30,-.12,.64)],.040,.008),
    ([(.55,.13,.46),(.80,.12,.56),(.98,.04,.80)],.040,.008),([(.67,.02,.74),(.86,-.02,.90),(.92,-.08,1.12)],.036,.008)): QH.append(rhorn(anp(P),r0,r1,ivo,0,0,True,5,.85,6,2))
# leaves and berries where the skull sits on the hood
for i in range(9):
    a=(i-4)/4.*2.05; d=V(np.sin(a),np.cos(a)*.75,0); c=V(0,.10,1.03)+d*V(.25,.25,0)-V(0,0,.10*abs(np.sin(a))); u_=V(0,0,1); st=(L1,L2,L1,L3)[i%4]
    QH.append(leaflet(lk([tuple(c),tuple(c+d*.10+u_*.075),tuple(c+d*.22+u_*.060),tuple(c+d*.34-u_*.040)],.088,.018,st,90.+i,False,(float(np.cos(a)),float(-np.sin(a)*.75),0)),'FFF6B8',0.,6,1.5,.009))
for x,y,z in ((.27,-.02,1.085),(.33,.03,1.045),(.30,-.09,1.045)): QH.append(orb((x,y,z),.040,BER,None,7,True))
# a lantern hung on each antler
def lan(p,c): q=p-c; return np.maximum(ln(q[:,:2])-(.066-.018*np.abs(q[:,2]/.075)**2),np.abs(q[:,2])-.075)*.9
LC=AR+V(.93,.06,.70)*AK; LC=LC-V(0,0,.235); AMB,AM2=rgb('FFB040'),rgb('FFF3C0')
def lanc(p,N,A,cv): q=mir(p)-LC; a=np.arctan2(q[:,0],q[:,1]); b=np.abs(np.modf(a/(PI/3)+20)[0]-.5); K=mix(AMB,AM2,sm(.075,.0,np.abs(q[:,2]+.01))); f=np.maximum(sm(.40,.44,b),0); return mix(K,rgb('6A4216'),f),K*((1-f)*1.)[:,None]
lg=lathe_mesh([(0,-.075),(.050,-.075),(.068,0),(.050,.075),(0,.075)],8); lm=(lg[0]+LC,lg[1]); S_=Shape(lambda p:lan(mir(p),LC),lanc,0.,(0,LC[1],LC[2]),(abs(LC[0])+.08,.08,.09)); S_.low=join_([(lm[0].astype(np.float32),lm[1]),((lm[0]*V(-1,1,1)).astype(np.float32),lm[1][:,::-1].copy())]); QH.append(S_)
for dz,r,h in ((.090,.062,.016),(-.088,.056,.014)): QH.append(cylR(tuple(LC+V(0,0,dz)),r,h,np.eye(3,dtype=np.float32),GLD,None,.006,True))
QH.append(rhorn([tuple(LC+V(0,0,.10)),tuple(LC+V(.004,0,.17)),tuple(LC+V(0,0,.245))],.011,.011,lambda p,N,A,cv,u:GLD(p,N,A,cv),0,0,True,3,1.,5,1))
QH+=rim(21,FUZ,.205,.098,.048,21,.16,.46,z0=.35,r=.445,rz=.42,a0=-2.62,a1=2.62,y=-.34,J=.18)      # fur round the face
# ================================================================ the cape: leaves, green at the shoulders and red at the hem
NL,CT,CB=7,.150,-.84
def cw2(t): return .300+.400*t
def cy2(x,t): return .245+.190*t**.9+.030*sm(0,.45,t)*np.cos(x*13+t*1.6)-.10*(x/.55)**2*(1-.3*t)
def tip(x,t=1.): u=x/cw2(1.)*NL/2; f=np.abs(u-np.floor(u+.5)); return CB+.150*np.clip(f*2,0,1)**1.35
RW=.128
def leaves(p):
    """the leaf on top at a point: across -1..1, along 0..1, its row, its number, how near its rim"""
    x,z=p[:,0],p[:,2]; t=np.clip((CT-z)/(CT-CB),0,1.05); s=CT-z; best=None; R=np.floor(s/RW)
    for o in (1,0):
        i=R-o; y=(s-i*RW)/(RW*1.95); u=x/cw2(t)*NL/2+.5*np.mod(i,2); j=np.floor(u+.5); f=u-j; yy=np.clip(y,0,1); hw=.60*np.clip(np.sin(PI*yy**.62),0,1)**.72*(1-.10*yy)+.02; g=np.abs(f)/hw; inn=(g<1)&(y>=0)&(y<=1)&(i>=-1); cur=[f/hw,yy,i,j,inn]
        if best is None: best=cur
        else: m=best[4]; best=[np.where(m,b,c) for b,c in zip(best[:4],cur[:4])]+[m|inn]
    return best+[t]
def lcape(p):
    x,y,z=p[:,0],p[:,1],p[:,2]; X,Y_,i,j,inn,t=leaves(p); h=np.where(inn,.016*(1-np.clip(np.abs(X),0,1)**3)*(.55+.45*Y_)+.012*Y_-.007*sm(.10,.0,np.abs(X)),-.004); e=np.abs(y-cy2(x,t))-.012; out=(y>cy2(x,t)); e=e-h*out
    return np.maximum(e,np.maximum((np.abs(x)-cw2(t))*.95,np.maximum(z-CT,tip(x)-z)))*.62
def lcape_c(p,N,A,cv):
    x,y,z=p[:,0],p[:,1],p[:,2]; X,Y_,i,j,inn,t=leaves(p); h_=hsh(i*7+j*3,4.); v=.34+.50*Y_+.30*(fbm(p,11,4,3)-.5)+.16*sm(-.2,.9,N[:,1]); T=t+.22*(h_-.5); k=ramp(L1,v); k=mix(k,ramp(L2,v+.04),sm(.24,.42,T)); k=mix(k,ramp(L3,v+.06),sm(.58,.80,T)); k=mix(k,ramp(L2,v+.1),(h_>.86)*sm(.6,.8,T))
    m=ltile(X,Y_,None,3.); k=mix(k,mix(rgb('E2F59A'),rgb('FFE9A0'),sm(.3,.6,T)),m*.70); k=k*(1-.55*sm(.86,1.,np.abs(X))*(Y_<.97))[:,None]; k=np.where(inn[:,None],k,rgb('0E1A0C')); inner=(y<cy2(x,t)); k=mix(k,MOD(p,N,A,cv)[0],inner*1.); hot=sm(.72,1.02,T)*m*(1-inner)*inn; return k,rgb('FF8A2A')*(hot*.55)[:,None]
def lcS(u,v): x=(u*2-1)*cw2(1.); z0=tip(x); z=CT+(z0-CT)*v; t=np.clip((CT-z)/(CT-CB),0,1); x=(u*2-1)*cw2(t); return np.stack([x,cy2(x,t)+.006,z],-1)
QC=[lowed(Shape(lcape,lcape_c),grid(lcS,43,9,.020))]
for i in range(11):      # the fur collar along its top, two rows
    a=(i-5)/5.; x=.34*a; c=V(x,.215-.10*a*a,.165); QC.append(lk([tuple(c),tuple(c+V(.05*a,.085,.045)),tuple(c+V(.09*a,.165,-.030)),tuple(c+V(.11*a,.185,-.165))],.080,.036,FUZ,200.+i,False,(1,-.35*a,0)))
for i in range(8): a=(i-3.5)/3.5; x=.30*a; c=V(x,.205-.09*a*a,.185); QC.append(lk([tuple(c),tuple(c+V(.03*a,.06,.055)),tuple(c+V(.05*a,.13,.030)),tuple(c+V(.07*a,.17,-.065))],.074,.032,FUZ,230.+i,False,(1,-.35*a,0)))
# ================================================================ the bow and the quiver on the back
def ln2(P): return [tuple(V(*q)) for q in P]
BD=V(.66,.0,.75); BD=BD/np.linalg.norm(BD); BS=np.cross(BD,V(0,1,0)); BC=V(.02,.500,-.04)
def bp(s,o): return tuple(BC+BD*s+BS*o+V(0,.05*abs(s)*0,0))
limbc=lambda p,N,A,cv,u:(lambda k:(mix(k,rgb('3A2010'),.8*sm(.10,.0,u)),G0(p)))(bonec('F6E4BC','8E5E30',4.)(p,N,A,cv)[0])
QW=[]
for sg in (1,-1):
    QW.append(rhorn([bp(0,.115),bp(sg*.22,.165),bp(sg*.50,.090),bp(sg*.76,-.080),bp(sg*.90,-.075),bp(sg*.98,.020)],.036,.014,limbc,0,0,False,6,1.,6,2))
    QW.append(rhorn([bp(sg*.40,.120),bp(sg*.47,.215),bp(sg*.58,.245)],.022,.005,limbc,0,0,False,4,1.,5,2))
    QW.append(rhorn([bp(sg*.17,.150),bp(sg*.21,.157),bp(sg*.25,.156)],.044,.044,lambda p,N,A,cv,u:GLD(p,N,A,cv),0,0,False,2,1.,7,1))
QW.append(rhorn([bp(-.15,.146),bp(0,.115),bp(.15,.146)],.045,.045,lambda p,N,A,cv,u:LED(p,N,A,cv),0,0,False,4,1.,7,1)); QW.append(rhorn([bp(-.88,-.075),bp(0,-.082),bp(.88,-.075)],.010,.010,lambda p,N,A,cv,u:(lambda k:(k,k*1.))(np.repeat(GL2[None]*.6+GL[None]*.4,len(p),0)),0,0,False,3,1.,5,2))
QD=V(-.70,.02,.72); QD=QD/np.linalg.norm(QD); QO=V(.30,.420,-.46); QR=frame_z(QD,(0,1,0))
def qv(p): q=(p-QO)@QR; r=ln(q[:,:2]); return S(np.maximum(np.abs(q[:,2]-.36)-.36,r-.082-.040*q[:,2]),cap(q,(0,0,.70),(0,0,.95),.090,.10),.01)*.9
def qv_c(p,N,A,cv): q=(p-QO)@QR; k,g=LEH(p,N,A,cv); z=q[:,2]; a=np.arctan2(q[:,0],q[:,1]); e=np.minimum(np.minimum(np.abs(z-.05),np.abs(z-.66)),np.abs(z-.36)); k=mix(k,rgb('F4BE48'),sm(.026,.018,e)); w=np.abs(np.modf(a/(2*PI)*4+20)[0]-.5); lf=np.sqrt((w/.16)**2+((np.abs(np.modf(z/.31+.35)[0]-.5))/.26)**2)-1; return mix(k,rgb('6FB43C'),.9*sm(.08,-.05,lf)),g
ql=lathe_mesh([(0,0),(.086,0),(.114,.72),(.090,.72),(.086,.66),(0,.66)],10); Sq=Shape(qv,qv_c,0.,tuple(QO+QR@V(0,0,.36)),(.36,.16,.46)); Sq.low=((ql[0]@QR.T+QO).astype(np.float32),ql[1]); QW.append(Sq)
for i,(x,y,h) in enumerate(((.035,.03,.93),(-.040,.02,.88),(.0,-.045,.98),(.055,-.03,.86))):
    a=tuple(QO+QR@V(x,y,.60)); b=tuple(QO+QR@V(x*1.5,y*1.5,h+.02)); QW.append(rhorn([a,tuple((V(*a)+V(*b))/2),b],.010,.010,lambda p,N,A,cv,u:(np.repeat(rgb('D9A868')[None],len(p),0),G0(p)),0,0,False,2,1.,5,1)); st=(L1,L2,L1,L3)[i]
    for k_ in range(3):
        an=k_*2*PI/3+i; o=QR@V(np.cos(an),np.sin(an),0); c0=V(*b); QW.append(leaflet(lk([tuple(c0-QR[:,2]*.20),tuple(c0-QR[:,2]*.13+o*.030),tuple(c0-QR[:,2]*.04+o*.044),tuple(c0+QR[:,2]*.045+o*.050)],.038,.008,st,300.+i*5+k_,False,tuple(o)),'FFFFE0',0.,6,1.2,.005))
# ================================================================ the chase: one ghost pup, one Jackalope, both in mid leap (front -y; the feet's floor is z 0)
def lit(sh,g): 
    o=[]
    for s in sh:
        def c(p,N,A,cv,s=s): k,gl=s.col(p,N,A,cv); return k,np.maximum(gl,k*g)
        q=Part(s,c,None,0.,s.c,s.h); q.k=s.k
        if hasattr(s,'low'): q.low=s.low
        o.append(q)
    return o
I3=np.eye(3,dtype=np.float32); mI=np.diag([-1.,1.,1.]).astype(np.float32)
def pose(body,head,jaw,hat,jat,legs,kh,ka,g,ky=None):
    o=placed(body,(0,0,0),I3,1.)
    h=rot(ka,0,0); o+=placed(head,hat,h,kh); o+=placed(jaw,tuple(V(*hat)+h@V(*jat)*kh),h@rot(.32,0,0),kh) if jaw else []
    for up,lo_,at,j,a,b in legs:
        for sx in (1,-1):
            R1=rot(a+sx*.10,0,0); f=(lambda S_,sx=sx:S_) ; A=V(at[0]*sx,at[1],at[2]); o+=placed(up,tuple(A),R1,1.)
            if lo_: o+=placed(lo_,tuple(A+R1@V(*j)),rot(b+sx*.10,0,0),1.)
    return lit(o,g)
QP=pose(PK.HB,PK.HH,PK.HJ,(0,-.56,1.00),(0,-.38,.22),[(PK.HF,PK.HG,(.150,-.50,.88),(0,.09,-.36),-1.05,-.72),(PK.HK,PK.HL,(.140,.54,.94),(0,.14,-.51),.80,1.10)],1.28,.10,.42)
QJ=pose(PK.JB,PK.JH,None,(0,-.26,.60),(0,0,0),[(PK.JF,None,(.115,-.20,.42),(0,0,0),-1.15,0),(PK.JK,None,(.150,.24,.42),(0,0,0),1.0,0)],1.0,.0,.10)
QE={'QBody':PT(QB,(-.88,-.50,-.01),(.88,.52,1.40),.0074,11500,1.2,.016,aow=.6,locks=QB),'QHood':PT(QH,(-.98,-1.02,-.36),(.98,.98,2.06),.0112,2600,1.35,.024,aow=.6,locks=QH),
 'QCape':PT(QC,(-.80,.02,-.96),(.80,.62,.32),.0090,300,1.15,.034,aow=.55,locks=QC),'QBow':PT(QW,(-.86,.30,-.90),(.92,.66,.92),.0090,200,.9,.02,aow=.5,locks=QW),
 'QPup':PT(QP,(-.56,-1.62,.20),(.56,1.36,1.80),.0180,1500,.8,.03,aow=.6,locks=QP),'QHare':PT(QJ,(-.50,-.86,.02),(.50,.82,1.52),.0130,1100,.7,.02,aow=.6,locks=QJ)}
if __name__=='__main__': build_set(QE,'hunter',sys.argv,('hero_knight',),{'QHood':1.241,'QCape':.973,'QBow':.973,'QPup':-4.,'QHare':-4.},('QBody',))
