"""Shadowflame (Feat): a black knight who burns blue. DBody = black lacquer plates lit along their edges, DHelm = a horned helm with a mane
of blue fire, DBack = a cape of it."""
from cloth import *
ED='3C78FF'
def blk(s=0.,e=.8,h='434C68',l='0A0C14'):
    A_,B_=rgb(h),rgb(l)
    def c(p,N,A,cv): t=N[:,2]*.7-N[:,1]*.4+.10*N[:,0]; k=mix(B_,A_,sm(-.3,.75,t+.25*(fbm(p,7,s,2)-.5))); k=mix(k,rgb('B8CCF4'),.75*sm(.78,.93,t)); m=sm(.30,.72,cv)*e; k=mix(k,rgb('6FA4FF'),m); return k,rgb(ED)*(m*.75)[:,None]
    return c
def lined(base,F,w=.010):
    """a line of blue fire where F(p) is near 0"""
    def c(p,N,A,cv): k,g=base(p,N,A,cv); e=np.abs(F(p)); m=sm(w,w*.45,e); h=sm(w*3.2,w*.8,e); k=mix(k,rgb('2348C8'),h*.55); k=mix(k,rgb('BCD8FF'),m); return k,g+rgb('3C78FF')*(h*.30)[:,None]+rgb('A8CCFF')*(m*.65)[:,None]
    return c
BLK=blk(1.); BLD=blk(4.,.35,'20242E'); UND=hide('1E2230','05060A',6.,9.); STL=metal('6E7C9C','161A26',5.)
FL=lambda o,L,a='1A3CE0',b='4C96FF',c_='EAF4FF':flame_c(o,L,a,b,c_)
def flame_c(o,L,a,b,c_):
    O=V(*o); A_,B_,C_=rgb(a),rgb(b),rgb(c_)
    def col(p,N,A,cv): q=mir(p); t=np.clip(ln(q-O)/L,0,1); n=fbm(p*V(1,1,.5),9,3,2)-.5; t=np.clip(t+.22*n,0,1); k=mix(mix(C_,B_,sm(.02,.42,t)),A_,sm(.45,1.,t)); return k,k*.80
    return col
def FLK(P,w,s,o,L,mirror=True,side=(1,.2,0),wt=None,th=.55,**k): f=lk(P,w,w*th,RV,s,mirror,side); f.col=FL(o,L,**k); f.wt=wt; return f
def gem_(p,N,A,cv): t=sm(-.5,.8,N[:,2]*.6-N[:,1]*.6); k=mix(rgb('1A3CE0'),rgb('BFE0FF'),t); return k,k*.7
fe,fk=folds(SH,HD,.25,.005),folds((.150,0,.56),(.170,0,.0),.27,.006,60.,.07)
def bplate(p):       # a sharp-keeled breastplate
    q=mir(p); d=np.maximum(ell(p,(0,-.005,.965),(.262,.250,.205)),.800-.10*q[:,0]*2-p[:,2]); d=np.maximum(d,p[:,2]-1.135); d=np.maximum(d,-(ln((q-V(.300,0,1.10))*V(1,.8,1))-.135)); k_=.022*sm(.10,.0,q[:,0])*(p[:,1]<0); g=.012*sm(.012,.0,np.abs(q[:,0]-.11-.25*(1.08-p[:,2])))*(p[:,1]<0); return d-k_+g
def tass(p):         # the skirt: pointed plates, each over the next
    r=np.sqrt(p[:,0]**2+(p[:,1]*1.12)**2); a=np.arctan2(p[:,0],-p[:,1]); n=7; u=a*n/(2*PI); i=np.floor(u+.5); f=u-i; z=p[:,2]; R=.250+.50*(.64-z)+.020*np.cos(f*PI); lo=.395+.17*np.abs(f)*2; e=np.maximum(np.maximum(z-.66,lo-z)*.8,(np.abs(f)-.47)*2*PI*.28/n); return np.maximum(np.abs(r-R)-.017,e)*.72
def tass_c(p,N,A,cv):
    a=np.arctan2(p[:,0],-p[:,1]); u=a*7/(2*PI); f=u-np.floor(u+.5); lo=.395+.17*np.abs(f)*2; return lined(BLK,lambda p:np.minimum(np.abs(p[:,2]-lo-.034),np.abs(np.abs(f)*2*PI*.28/7-.095)+.5*np.maximum(p[:,2]-.60,0)),.009)(p,N,A,cv)
def pau(k): c=V(.300+.034*k,0,1.095-.052*k); r=(.150-.012*k); return lambda p:(lambda q:np.maximum(np.abs(ell(q,tuple(c),(r*1.08,r*1.18,r*.92),rot(0,.45,0)))-.014,(c[2]-.045+.35*(q[:,0]-c[0])*-1-q[:,2])))(mir(p))*.9
def gaunt(p): q=mir(p); s,r,a=axis(q,EL,WR); R=.092+.030*sm(.10,-.02,s)+.014*np.cos(a); return np.maximum(np.abs(r-R)-.013,np.maximum(-.030-s+.03*np.cos(a),s-.225))*.85
DB=[Part(lambda p:arms(p)+.004-fe(p),UND,ARM),Part(lambda p:legs(p)+.002-fk(p),UND,leg_wt),Part(lambda p:tor(p)+.002,UND,torso),Part(lambda p:hem(p,.224,.26,.400,.010,12),UND,skirt),
 Part(bplate,lined(BLK,lambda p:np.minimum(np.abs(p[:,2]-.835+.20*mir(p)[:,0]),np.minimum(np.abs(mir(p)[:,0]-.110-.25*(1.08-p[:,2]))+9*(p[:,1]>0)+9*(p[:,2]<.85),np.abs(ln((mir(p)-V(.300,0,1.10))*V(1,.8,1))-.150)))),w1('chest')),Part(tass,tass_c,skirt),Part(lambda p:np.maximum(np.abs(np.sqrt(p[:,0]**2+(p[:,1]*1.14)**2)-.256)-.018,np.abs(p[:,2]-.665)-.030)*.9-.005,STL,w1('hips')),
 Part(lambda p:gem(p,(0,-.265,.665),(.056,.040,.056),symm(fib(20,.3))),gem_,w1('hips'),0.,(0,-.265,.665),(.07,.06,.07)),Part(lambda p:np.maximum(ln(np.stack([np.abs(p[:,0])+.055,p[:,2]-.985],-1))-.105,np.abs(p[:,1]+.262)-.030)*.9,gem_,w1('chest'),0.,(0,-.262,.985),(.07,.05,.11))]
DB+=[Part(pau(k),lined(BLK,lambda p,k=k:(mir(p)[:,2]-(1.095-.052*k-.045)+.35*(mir(p)[:,0]-.300-.034*k))-.026,.009),shoulder,0.,(0,0,1.095-.05*k),(.52,.22,.18)) for k in range(3)]
DB+=[Part(gaunt,lined(BLK,lambda p:(lambda s,r,a:np.minimum(np.abs(s+.030-.03*np.cos(a)-.022),np.abs(s-.200)))(*axis(mir(p),EL,WR)),.009),FORE),Part(lambda p:paw(p)+.002,BLD,HAND),Part(greave,lined(BLK,lambda p:np.minimum(np.abs(p[:,2]-.355),np.minimum(np.abs(p[:,2]-.150),np.abs(mir(p)[:,0]-.171)+9*(p[:,1]>0))),.009),SHIN),Part(lambda p:U(wboot(p,.004),cap(mir(p),(.172,-.16,.055),(.172,-.305,.060),.055,.010),.03),BLK,FOOT)]
BL=lambda P,w,s,wt,side:(lambda f:(setattr(f,'col',blk(s,.8)),setattr(f,'wt',wt),f)[2])(lk(P,w,w*.30,RV,s,True,side))
DB+=[BL([(.330,.0,1.13),(.440,.04,1.24),(.500,.10,1.42)],.070,1.,shoulder,(0,1,.2)),BL([(.385,-.05,1.08),(.510,-.06,1.15),(.610,-.04,1.28)],.055,2.,shoulder,(0,1,.2)),BL([(.375,.09,1.08),(.480,.17,1.15),(.560,.27,1.26)],.052,3.,shoulder,(.3,1,.2)),
 BL([tuple(V(*pt(EL,WR,.62))+V(.075,.03,.07)),tuple(V(*pt(EL,WR,.25))+V(.13,.06,.12)),tuple(V(*pt(EL,WR,-.25))+V(.18,.10,.18))],.042,4.,FORE,(0,1,0)),BL([(.172,-.115,.33),(.178,-.165,.42),(.186,-.185,.53)],.045,5.,SHIN,(1,0,0)),BL([(.172,.110,.24),(.185,.19,.31),(.20,.27,.40)],.036,6.,SHIN,(1,0,0))]
for i,(x,y,z) in enumerate(((-.030,-.070,-.115),(.010,-.045,-.130),(.040,.000,-.125))): c=V(*WR)+V(x+.03,y,z*.72); DB.append(P_(rhorn([tuple(c),tuple(c+V(.018,-.012,-.040)),tuple(c+V(.020,-.030,-.075))],.017,.004,lambda p,N,A,cv,u:STL(p,N,A,cv),0,0,True,4,sides=5),HAND))
# small fires licking up at the shoulders and heels
for i,(x,y,z,L,w) in enumerate([(.27,.11,1.13,.22,.052),(.36,.13,1.08,.18,.044),(.20,.15,1.14,.17,.044)]): DB.append(FLK([(x,y,z),(x+.03,y+.05,z+.35*L),(x+.01,y+.08,z+.7*L),(x+.05,y+.13,z+L)],w,20.+i,(x,y,z),L*1.15,True,(1,.3,0),shoulder))
# ================================================================ the helm
def brow(p): return .735+.42*np.abs(p[:,0])-.55*sm(-.10,.55,p[:,1])       # the edge of the brow plate: a V over the eyes
def dh(p):
    q=mir(p); d=hdome(p)+.004; d=U(d,ell(q,(.450,-.250,.200),(.120,.240,.270)),.03); d=opening(p,d,.385,.330); sh=np.maximum(np.abs(hdome(p)-.006)-.026,(brow(p)-p[:,2])*.8); d=U(d,sh,.004); d=d-.030*sm(.060,.0,q[:,0])*sm(.0,-.3,p[:,1])*(p[:,2]>.7)
    return d+.012*sm(.012,.0,np.abs(q[:,0]-.21-.12*np.sin(p[:,1]*2.4)))*(p[:,2]>brow(p)+.03)
def dh_e(p): q=mir(p); o=box(p,(0,-.62,.33),(.385,.62,.330),.15); return np.minimum(np.abs(p[:,2]-brow(p)-.030)+9*(p[:,2]<.55),np.abs(o-.034)+9*(p[:,1]>-.16)+9*(p[:,2]>.66))
def dh_c(p,N,A,cv): k,g=lined(BLK,dh_e,.013)(p,N,A,cv); i_=inside(p); return mix(k,rgb('05070E'),i_),g*(1-i_)[:,None]
hc=lambda p,N,A,cv,u:(lambda k,g:(mix(k,rgb('3C78FF'),sm(.62,1.,u)*.9),g+rgb('3C78FF')*(sm(.62,1.,u)*.7)[:,None]))(*blk(9.,.8,'3A4054')(p,N,A,cv))
DH_=[Shape(dh,dh_c),rhorn([(.38,-.16,.84),(.62,-.18,1.02),(.80,-.04,1.24),(.82,.18,1.46),(.72,.36,1.60)],.120,.010,hc,8,.018,True,7,1.05,8,2),rhorn([(.50,-.10,.36),(.70,-.12,.42),(.86,-.24,.56),(.90,-.40,.74)],.070,.008,hc,6,.010,True,6,1.,7,2)]
DH_+=[rhorn([(0,-.555,.80),(0,-.70,.96),(0,-.70,1.20),(0,-.58,1.42)],.078,.008,hc,6,.010,False,6,1.,7,2),Shape(lambda p:np.maximum(ln(np.stack([mir(p)[:,0]+.040,p[:,2]-.835],-1))-.085,np.abs(p[:,1]+.600)-.030)*.9,gem_,0.,(0,-.60,.835),(.06,.05,.09))]
BLF=[Shape(lambda p:U(cap(mir(p),(.355,-.500,.10),(.250,-.590,-.075),.060,.022),cap(mir(p),(.250,-.590,-.075),(.13,-.60,-.10),.022,.008),.02),BLK,0.,(0,-.55,.01),(.44,.12,.18))]; DH_+=BLF
# the mane: fire from the brow over the top and down the back
rs=np.random.RandomState(4)
for i,(fi,L,w) in enumerate([(-.42,.52,.125),(.02,.66,.150),(.46,.74,.160),(.92,.74,.160),(1.38,.66,.150),(1.84,.54,.130)]):
    n_=V(0,np.sin(fi),np.cos(fi)); ta=V(0,np.cos(fi),-np.sin(fi)); c=DC+n_*V(0,.50,.54)
    DH_.append(FLK([tuple(c),tuple(c+n_*.30*L+ta*.10*L),tuple(c+n_*.58*L+ta*.42*L),tuple(c+n_*.72*L+ta*.95*L)],w,40.+i,tuple(c),L*1.25,False,(1,0,0)))
    if i<6: f2=fi+.20; n_=V(0,np.sin(f2),np.cos(f2)); ta=V(0,np.cos(f2),-np.sin(f2)); c=DC+n_*V(0,.46,.50)+V(.17,0,0); l=L*.80; DH_.append(FLK([tuple(c),tuple(c+n_*.28*l+ta*.12*l+V(.07,0,0)),tuple(c+n_*.52*l+ta*.45*l+V(.09,0,0)),tuple(c+n_*.60*l+ta*.95*l+V(.17,0,0))],w*.80,50.+i,tuple(c),l*1.25,True,(1,.0,.2)))
# ================================================================ the cape
DK=[Shape(lambda p:box(p,(0,.215,.10),(.20,.035,.06),.03),BLK,0.,(0,.215,.10),(.23,.06,.09))]
def cape(P,w,s,mirror):
    f=lk(P,w,.024,RV,s,mirror,(1,.1,0)); O=V(*P[0]); L=sum(np.linalg.norm(V(*b)-V(*a)) for a,b in zip(P,P[1:]))
    def c(p,N,A,cv): q=mir(p) if mirror else p; t=np.clip(ln(q-O)/L,0,1.2)+.25*(fbm(p*V(1,1,.5),8,s,2)-.5); k=mix(rgb('07080E'),rgb('16245C'),sm(.10,.40,t)); k=mix(k,rgb('2E5CF4'),sm(.38,.66,t)); k=mix(k,rgb('8CC4FF'),sm(.66,.92,t)); return k,k*(.75*sm(.30,.75,t))[:,None]
    f.col=c; return f
DK+=[cape([(0,.23,.10),(0,.36,-.16),(0,.48,-.46),(.03,.68,-.70),(-.02,.86,-.72)],.150,60.,False),cape([(.10,.22,.10),(.17,.35,-.16),(.23,.48,-.46),(.27,.70,-.70),(.36,.88,-.66)],.140,61.,True),cape([(.18,.19,.09),(.32,.30,-.14),(.43,.44,-.38),(.50,.64,-.54),(.62,.80,-.48)],.125,62.,True)]
DK+=[FLK([(x,y,z),(x*1.2,y+.06,z+.3*L),(x*1.1+.02,y+.13,z+.62*L),(x*1.5+.02,y+.24,z+L)],w,70.+i,(x,y,z),L*1.15,x>0,(1,.1,0)) for i,(x,y,z,L,w) in enumerate([(0,.30,.0,.34,.085),(.12,.30,-.02,.30,.075),(.24,.27,.02,.26,.062)])]
QD={'DBody':PT(DB,(-.86,-.46,-.01),(.86,.46,1.48),.0074,12500,1.15,.016,aow=.6,edge=.010,locks=DB),'DHelm':PT(DH_,(-1.0,-.84,-.24),(1.0,1.36,1.76),.0118,3800,1.2,.024,aow=.55,locks=DH_),'DBack':PT(DK,(-.76,.10,-.90),(.76,1.0,.44),.0090,500,.95,.020,aow=.5,locks=DK)}
if __name__=='__main__': build_set(QD,'shade',sys.argv,('hero_knight',),{'DHelm':1.241,'DBack':.973},('DBody',))
