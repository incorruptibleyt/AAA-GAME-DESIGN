"""Prism (Bone Drop, epic): armour cut from one crystal that splits the light. PBody on the skeleton, PCrown = the helmet with a
crown of shards, PWing = a fan of shards on the back."""
from suits import *
RAIN=['7A2CFF','2E62FF','12C8F4','4CF0B0','FFE070','FF7AB0','D03CFF']
RN=np.stack([rgb(x) for x in RAIN]+[rgb(RAIN[0])])
def rain(t): t=np.modf(t+20.)[0]*(len(RN)-1); i=np.floor(t).astype(int); f=(t-i)[:,None]; return RN[i]*(1-f)+RN[np.minimum(i+1,len(RN)-1)]*f
def crystal(s=0.,g=.34,dark=0.,spread=.55,dirv=(.5,.25,.8),span=None):
    """each flat face takes its own colour of the rainbow, running along to the next; white light on the cut edges"""
    D=V(*dirv)
    def c(p,N,A,cv):
        F=np.round(N*2.2)/2.2; t=s+(p@D)*spread+.23*F[:,0]+.31*F[:,1]+.17*F[:,2]; t=t if span is None else span[0]+(span[1]-span[0])*np.abs(np.modf(t*.5+20.)[0]*2-1); k=rain(t); lit_=sm(-.7,.9,N[:,2]*.7-N[:,1]*.35+.15*np.abs(N[:,0])); k=k*(.42+.72*lit_)[:,None]; k=mix(k,k*k,.35)
        st=fbm(p*V(3,3,.6),9,s*3+2,2); k=mix(k,np.minimum(k*1.5+.18,1),sm(.58,.70,st)*.55); k=mix(k,rgb('1A0E3A')*(.7+.6*lit_)[:,None],dark); e=sm(.18,.60,cv); k=mix(k,rgb('FFFFFF'),e*.62); return k,k*(g*(1-dark*.8)+.30*e)[:,None]
    return c
def suitc(p,N,A,cv):
    k,_=silk_c('33285E','120C28',9,5)(p,N,A,cv); a=np.arctan2(p[:,0],-p[:,1]); return k,G0(p)
def seam(base,F):
    """thin lines of light where F(p) is near 0"""
    def c(p,N,A,cv): k,g=base(p,N,A,cv); m=sm(.010,.004,np.abs(F(p))); r=rain(p[:,2]*1.3+p[:,0]*.4); return mix(k,mix(r,rgb('FFFFFF'),.35),m),g+r*m[:,None]*.9
    return c
def HEART(p,N,A,cv):
    """the clear stone the light goes in by"""
    F=np.round(N*2.)/2.; a=.5+.5*np.sin(7*F[:,0]+5*F[:,2]+3*F[:,1]); k=mix(rgb('4AA8F0'),rgb('E9FDFF'),a); k=mix(k,rgb('FFFFFF'),.8*sm(.2,.6,cv)); return k,k*.42
D26=symm(fib(46,.4)); D16=symm(fib(26,1.1)); DT=symm(fib(64,2.))
fa,fl=folds(SH,HD,.25,.004),folds((.150,0,.56),(.170,0,.0),.27,.004,60.,.07)
def cplate(p):
    d=gem(p,(0,-.005,.985),(.272,.262,.185),D26); d=np.maximum(d,-(p[:,2]-(.845-.12*np.abs(p[:,0])))); d=np.maximum(d,p[:,2]-1.140); return np.maximum(d,-(ln((mir(p)-V(.290,0,1.10))*V(1,.8,1))-.128))
RF=frame_of(EL,WR); MF=pt(EL,WR,.52)
def shell(f,lo_,hi_):
    return lambda p:np.maximum(f(p),np.maximum(lo_-p[:,2],p[:,2]-hi_))
PB=[Part(lambda p:arms(p)+.010-fa(p),seam(suitc,lambda p:axis(mir(p),*AS)[2]-1.45),ARM),Part(lambda p:legs(p)+.004-fl(p),suitc,leg_wt),Part(lambda p:tor(p)+.004,seam(suitc,lambda p:np.modf(p[:,2]/.052+20)[0]*.052-.026+.15*p[:,0]**2),torso),
 Part(lambda p:hem(p,.228,.30,.330,.014,8),seam(silk_c('3A2A78','140C30',9,7),lambda p:p[:,2]-.352),skirt),Part(cplate,crystal(.05,.22,.12,.7,span=(-.16,.40)),w1('chest')),
 Part(lambda p:gem(p,(0,-.262,.985),(.078,.062,.092),D16),HEART,w1('chest'),0.,(0,-.262,.985),(.09,.08,.11)),
 Part(lambda p:np.maximum(np.abs(np.sqrt(p[:,0]**2+(p[:,1]*1.14)**2)-.258)-.022,np.abs(p[:,2]-.650)-.030)*.9-.006,metal('F4F0FF','6A5CA8',5.),w1('hips')),Part(lambda p:gem(p,(0,-.262,.650),(.062,.045,.062),D16),glow('FF9FE8','C020A8',.5),w1('hips'),0.,(0,-.262,.65),(.08,.06,.08)),
 Part(lambda p:np.maximum(np.abs(np.sqrt(p[:,0]**2+(p[:,1]*1.06)**2)-.190-.10*(p[:,2]-1.12))-.016,np.abs(p[:,2]-1.150)-.045)*.9-.006,crystal(.6,.2,.2,.7,span=(-.16,.40)),w1('chest'),0.,(0,0,1.15),(.24,.22,.08)),
 Part(lambda p:gem(mir(p),(.300,.0,1.045),(.150,.170,.120),D26,rot(0,.40,0)),crystal(.35,.22,.12,.7,span=(-.16,.40)),shoulder,0.,(0,0,1.045),(.48,.19,.17)),
 Part(lambda p:np.maximum(gem(mir(p),MF,(.112,.112,.200),D26,RF),np.maximum(-(axis(mir(p),EL,WR)[0]-.020),axis(mir(p),EL,WR)[0]-.235)),crystal(.75,.22,.12,.7,span=(-.16,.40)),FORE,0.,(0,0,.83),(.62,.18,.22)),
 Part(paw,seam(suitc,lambda p:p[:,2]*0+1.),HAND),Part(pawc,crystal(.2,.5),HAND),
 Part(shell(lambda p:gem(mir(p),(.171,-.010,.255),(.135,.140,.185),D26),.150,.385),crystal(.15,.18,.22,.7,span=(-.16,.40)),SHIN),Part(lambda p:np.maximum(gem(mir(p),(.172,-.062,.055),(.132,.205,.135),D26),-p[:,2]+.002),crystal(.55,.14,.35,.7,span=(-.16,.40)),FOOT)]
S=lambda a,b,r,s,wt,**k:P_(shard(a,b,r,crystal(s,.42,spread=.9),s=s,**k),wt)
PB+=[S((.30,.02,1.09),(.555,.06,1.42),.062,.10,shoulder),S((.36,-.05,1.07),(.665,-.10,1.24),.054,.35,shoulder),S((.35,.09,1.05),(.62,.24,1.20),.050,.60,shoulder),S((.24,-.06,1.11),(.34,-.16,1.36),.040,.80,shoulder),S((.40,.02,1.00),(.64,.03,1.03),.042,.95,shoulder),
 S(tuple(V(*pt(EL,WR,.55))+V(.06,.03,.05)),tuple(V(*pt(EL,WR,-.10))+V(.18,.10,.16)),.044,.2,FORE),S(tuple(V(*pt(EL,WR,.85))+V(.05,.02,.04)),tuple(V(*pt(EL,WR,.40))+V(.17,.05,.14)),.036,.5,FORE),
 S((.171,-.115,.27),(.185,-.185,.47),.042,.4,SHIN),S((.275,.02,.24),(.36,.07,.42),.036,.7,SHIN)]
for i in range(5):       # the skirt's hanging shards
    a=.02+i*.62; k_=1. if i%2==0 else .8; c=lambda R,z:(np.sin(a)*R,-np.cos(a)*R/1.12,z)
    PB.append(S(c(.262,.63),c(.385,.63-.34*k_),.066*k_+.004,.13*i,skirt,mirror=i>0,flat=.55,tip=.5,up=(np.sin(a),-np.cos(a),0)))
    if i<4: a+=.31; PB.append(S(c(.258,.62),c(.345,.44),.046,.13*i+.5,skirt,flat=.55,tip=.5,up=(np.sin(a),-np.cos(a),0)))
# ================================================================ the helmet
def pdome(p): return gem(p,(0,.05,.46),(.590,.595,.615),DT)
def phelm(p): d=U(pdome(p),gem(mir(p),(.49,-.22,.30),(.110,.240,.300),D26),.0); return opening(p,d,.400,.325)
def phelm_c(p,N,A,cv):
    k,g=crystal(.0,.24,.45,.35)(p,N,A,cv); i_=inside(p); return mix(k,rgb('120A26'),i_),g*(1-i_)[:,None]
PH=[Shape(phelm,phelm_c)]
T_=lambda a,b,r,s,**k:shard(a,b,r,crystal(s,.45,spread=.8),s=s,**k)
PH+=[T_((0,-.46,.86),(0,-.70,1.62),.098,.05,mirror=False,tip=.45),T_((.15,-.45,.86),(.30,-.62,1.44),.080,.22,tip=.45),T_((.30,-.38,.84),(.56,-.46,1.30),.070,.40,tip=.45),T_((.43,-.26,.78),(.78,-.26,1.12),.060,.58,tip=.45),
 T_((.50,-.08,.62),(.94,.06,.86),.066,.76,tip=.45),T_((.52,.0,.42),(.92,.24,.46),.058,.92,tip=.45),T_((.48,.02,.24),(.74,.30,.08),.048,.12,tip=.45),
 Shape(lambda p:gem(p,(0,-.555,.800),(.100,.065,.130),D16),HEART,0.,(0,-.555,.80),(.11,.08,.15))]
for i,(fi,L_,r) in enumerate([(.10,.62,.092),(.48,.70,.100),(.88,.70,.098),(1.30,.62,.088),(1.72,.50,.074)]):      # the ridge down the back
    n_=V(0,np.sin(fi),np.cos(fi)); ta=V(0,np.cos(fi),-np.sin(fi)); c=DC+n_*V(0,.50,.52); PH.append(T_(tuple(c),tuple(c+n_*L_*.62+ta*L_*.62),r,.15*i+.1,mirror=False,tip=.5))
    if i<4: f2=fi+.18; n_=V(0,np.sin(f2),np.cos(f2)); c=DC+n_*V(0,.44,.46); PH.append(T_((.22,c[1],c[2]),(.50,*tuple((c+n_*L_*.55+V(0,np.cos(f2),-np.sin(f2))*L_*.42)[1:])),r*.78,.15*i+.55,tip=.5))
# ================================================================ the back
PW=[Shape(lambda p:gem(p,(0,.235,.03),(.150,.090,.190),D26),crystal(.4,.3),0.,(0,.235,.03),(.17,.11,.21)),Shape(lambda p:gem(p,(0,.320,.04),(.062,.050,.090),D16),HEART,0.,(0,.32,.04),(.08,.07,.11))]
for i,(a,b,r) in enumerate([((.07,.25,.13),(.38,.52,.66),.066),((.09,.26,.08),(.62,.56,.44),.074),((.10,.26,.02),(.72,.56,.13),.074),((.09,.26,-.05),(.64,.54,-.20),.064),((.06,.25,-.10),(.42,.50,-.44),.054)]): PW.append(shard(a,b,r,crystal(.15*i,.48,spread=.9),s=i+.3,flat=.6,tip=.45,up=(0,1,0)))
PW.append(shard((0,.25,-.10),(0,.50,-.58),.060,crystal(.8,.45,spread=.9),mirror=False,flat=.6,tip=.5,up=(0,1,0)))
QP={'PBody':PT(PB,(-.86,-.46,-.01),(.86,.46,1.46),.0074,12500,1.15,.016,aow=.7,edge=.010,locks=PB),'PCrown':PT(PH,(-1.0,-.86,-.20),(1.0,1.30,1.66),.0115,3600,1.15,.024,aow=.7,edge=.014,locks=PH),'PWing':PT(PW,(-.80,.10,-.62),(.80,.64,.70),.0085,900,.85,.020,aow=.7,edge=.010,locks=PW)}
if __name__=='__main__': build_set(QP,'prism',sys.argv,('hero_knight',),{'PCrown':1.241,'PWing':.973},('PBody',))
