"""Polar Night (event, Pass row): the king of the long night. OBody = armour cut from black ice over a robe the northern lights run down,
OCrown = a hood of night with a crown of ice, two great horns that nearly meet and the lights strung between them, OVeil = a cape
that is a curtain of the northern lights."""
from bat import *
AUS=[(0,'1A1060'),(.22,'6A30E8'),(.45,'2C8CFF'),(.62,'1FE0D0'),(.80,'46FF9C'),(1.,'E6FFD8')]
WFR=[(0,'B4D0F2'),(.20,'ECF6FF'),(.5,'FFFFFF')]; SIL=metal('E6F2FF','5470A8',4.)
def aur(t): return ramp(AUS,np.clip(t,0,1))
def nite(s=0.,h='26388C',l='070A2A'):
    """cloth of the night sky, a few stars in it"""
    b=hide(h,l,s,9.)
    def c(p,N,A,cv): k,g=b(p,N,A,cv); q=p*17+s; i=np.floor(q); o=np.stack([hsh(i[:,0]*3.1+i[:,1]*5.7+i[:,2]*9.2,m*1.7+s) for m in range(4)],-1); d=ln(q-i-.25-.5*o[:,:3]); m=sm(.17,.05,d)*(o[:,3]>.72); return mix(k,rgb('E6F6FF'),m),g+rgb('BFE4FF')*(m*.7)[:,None]
    return c
def bice(s=0.,lit=.55):
    """black ice: flat faces, each catching a different part of the lights"""
    def c(p,N,A,cv):
        F=np.round(N*2.6)/2.6; h_=.5+.5*np.sin(5.1*F[:,0]+7.3*F[:,2]+3.7*F[:,1]+s); t=N[:,2]*.6-N[:,1]*.45; k=mix(rgb('0A1240'),rgb('2E56B8'),sm(-.4,.8,t+.3*(h_-.5))); sh=sm(.55,.95,h_)*.75; a=aur(.35+.5*h_+.10*(fbm(p,4,s,2)-.5)); k=mix(k,a,sh*.75); e=sm(.10,.45,cv); k=mix(k,rgb('D8FFFA'),e*.85); return k,(a*(sh*.40)[:,None]+rgb('7CFFE8')*(e*.40)[:,None])*lit
    return c
def lice(o,L,a=.30,b=1.,g=.55):
    """clear ice lit from its foot: the lights climb from o, L metres"""
    O=V(*o)
    def c(p,N,A,cv): q=mir(p); t=np.clip(ln(q-O)/L,0,1); F=np.round(N*2.4)/2.4; f=.5+.5*np.sin(6*F[:,0]+8*F[:,2]+4*F[:,1]); k=aur(a+(b-a)*t+.10*(f-.5)); k=mix(k,rgb('F2FFFF'),.60*sm(.15,.55,cv)+.25*sm(.6,.9,N[:,2])); k=mix(rgb('143A9A'),k,np.clip(.55+.5*f+.2*t,0,1)); return k,k*g*(.35+.65*t)[:,None]
    return c
def SHD(a,b,r,s,L=None,m=True,**k): return shard(a,b,r,lice(a,L or float(np.linalg.norm(V(*b)-V(*a)))*1.05,**{x:k.pop(x) for x in ('g',) if x in k}),m,.55,.80,s=s,**k)
NIT=nite(1.); NID=nite(4.,'1A2766','05071E'); BIC=bice(1.)
fe,fk=folds((.200,0,1.085),HD,.25,.005),folds((.150,0,.56),(.170,0,.0),.27,.006,60.,.07)
DGM=symm(fib(46,.7))
def cuir(p): d=gem(p,(0,-.004,.965),(.292,.262,.262),DGM); return np.maximum(np.maximum(d,p[:,2]-1.135),np.maximum(.765-p[:,2]+.35*np.abs(p[:,0])*(1.),-(ln((mir(p)-V(.310,0,1.10))*V(1,.8,1))-.130)))
def robe(p):         # to the ankles, open in front, falling in deep folds
    r,a=ang(p,1.08); z=p[:,2]; t=np.clip((.66-z)/.56,0,1); R=.240+.215*t**1.1+.026*t*np.cos(a*11); lo=.105+.045*np.abs(np.sin(a*5.5)); gap=.16+.55*t**1.3; e=np.maximum(np.maximum(z-.66,lo-z),(gap-np.abs(a))*.26); return np.maximum(np.abs(r-R)-.015,e)*.68
def robe_c(p,N,A,cv):
    r,a=ang(p,1.08); z=p[:,2]; t=np.clip((.66-z)/.56,0,1); R=.240+.215*t**1.1+.026*t*np.cos(a*11); k,g=NIT(p,N,A,cv); ray=fbm(np.stack([np.sin(a)*3.4,np.cos(a)*3.4,z*1.2],-1),2.4,3,3); w=sm(.30,1.,t+.55*(ray-.5)); K=aur(.15+.75*t+.35*(ray-.5)); K=K*(.55+.9*sm(.35,.7,ray))[:,None]; k=mix(k,np.clip(K,0,1),w*.92); g=g*(1-w)[:,None]+K*(w*.50)[:,None]; gap=.16+.55*t**1.3; e=(np.abs(a)-gap)*.26; m=sm(.030,.020,e); st=.5+.5*np.sin(z*60); k=mix(k,rgb('EAF4FF')*(.78+.22*st)[:,None],m); g=g*(1-m)[:,None]; inn=sm(.0,-.006,r-R); return mix(k,rgb('0A0E34'),inn),g*(1-inn)[:,None]
OB=[Part(lambda p:arms(p)-.002-fe(p),NIT,ARM),Part(lambda p:legs(p)+.002-fk(p),NID,leg_wt),Part(lambda p:tor(p)+.004,NID,torso),Part(cuir,BIC,w1('chest')),Part(robe,robe_c,skirt),
 Part(lambda p:np.maximum(np.abs(np.sqrt(p[:,0]**2+(p[:,1]*1.13)**2)-.262)-.016,np.abs(p[:,2]-.668)-.032)*.9-.004,SIL,w1('hips')),Part(lambda p:gem(p,(0,-.262,.668),(.062,.040,.062),symm(fib(18,.3))),lice((0,-.262,.60),.13,.5,.95),w1('hips'),0.,(0,-.262,.668),(.08,.06,.08)),
 Part(lambda p:paw(p)+.002,NID,HAND),Part(lambda p:U(wboot(p,.0),ell(mir(p),(.172,-.18,.060),(.070,.080,.050)),.03),NID,FOOT)]
# gauntlets and greaves of black ice, cut from flat faces
def fcut(A_,B_,L0,L1,r0,r1,n=6): 
    def f(p): s,r,a=axis(mir(p),A_,B_); w=2*PI/n; f_=np.abs(np.modf(a/w+20.5)[0]-.5)*w; h=r*np.cos(f_); R=r0+(r1-r0)*np.clip((s-L0)/(L1-L0),0,1); return np.maximum(np.maximum(h-R,.0+R-.034-r),np.maximum(L0-s+.030*np.cos(a*3),s-L1))*.85
    return f
OB+=[Part(fcut(EL,WR,-.010,.225,.128,.092),bice(3.),FORE),Part(fcut(KN,AN,-.03,.235,.128,.116),bice(7.9),SHIN)]
OB+=[P_(SHD(tuple(V(*pt(EL,WR,.55))+V(.055,.02,.07)),tuple(V(*pt(EL,WR,.0))+V(.20,.06,.24)),.040,1.),FORE),P_(SHD(tuple(V(*pt(EL,WR,.75))+V(.060,-.02,.06)),tuple(V(*pt(EL,WR,.45))+V(.17,-.04,.17)),.030,2.),FORE),P_(SHD((.172,-.105,.30),(.182,-.185,.47),.036,3.),SHIN),P_(SHD((.172,-.185,.050),(.176,-.330,.085),.040,4.),FOOT)]
# the shoulders: a crag of ice each, growing out and up
for i,(a,b,r) in enumerate([((.300,-.01,1.06),(.420,-.02,1.50),.074),((.345,-.03,1.04),(.600,-.08,1.38),.066),((.365,.02,1.01),(.700,.03,1.20),.056),((.330,.10,1.06),(.520,.26,1.40),.058),((.330,-.12,1.04),(.470,-.30,1.24),.046),((.240,.10,1.10),(.290,.26,1.42),.050)]): OB.append(P_(SHD(a,b,r,10.+i,g=.60),shoulder))
OB+=[Part(lambda p:np.maximum(gem(mir(p),(.318,0,1.030),(.170,.180,.120),fib(30,.2)),-(mir(p)[:,2]+.5*(mir(p)[:,0]-.318)-1.000)),bice(7.),shoulder,0.,(0,0,1.05),(.52,.21,.17))]
OB+=[cut(slab(star2(.098,4,.30),(0,-.272,.985),F_f if 'F_f' in globals() else np.stack([V(1,0,0),V(0,0,1),V(0,-1,0)],-1).astype(np.float32),.024,SIL,rd=.006,wt=w1('chest')),'46FFC0','C8FFF0','FFFFFF',.012,.030,.85)]
for i in range(13):  # a collar of white fur
    a=2*PI*(i+.5)/13; d=V(np.sin(a),-np.cos(a)*.88,0); s=V(np.cos(a),np.sin(a),0); c=V(0,0,1.150)+d*.150; k_=.80+.20*abs(np.sin(a)); OB.append(P_(lk([tuple(c),tuple(c+d*.12*k_+V(0,0,.020)),tuple(c+d*.22*k_+V(0,0,.0)),tuple(c+d*.27*k_-V(0,0,.09))],.080,.040,WFR,40.+i,False,tuple(s)),w1('chest')))
# ================================================================ the hood and the crown
def oh(p): d=hdome(p)-.010; d=U(d,cap(p,(0,.36,.46),(0,.66,.26),.20,.05),.12); return opening(p,d,.400,.330)
def oh_f(p): return oh(p)-.012*np.sin(np.arctan2(p[:,0],p[:,2]-.25)*8+p[:,1]*4)*sm(-.30,.20,p[:,1])
def oh_c(p,N,A,cv):
    k,g=nite(8.)(p,N,A,cv); t=sm(-.10,.62,p[:,1]+.25*(.6-p[:,2])); ray=fbm(np.stack([p[:,0]*3.,p[:,2]*.8,p[:,1]*.8],-1),2.6,5,3); w=t*sm(.42,.62,ray); K=aur(.20+.65*t+.3*(ray-.5)); k=mix(k,K,w*.75); i_=inside(p); return mix(k,rgb('0A0C30'),i_),(g*(1-w)[:,None]+K*(w*.40)[:,None])*(1-i_)[:,None]
OC_=[Shape(oh_f,oh_c)]+rim(34,WFR,.165,.082,.046,11,.42,.16,z0=.36,r=.45,rz=.42,a0=-2.5,a1=2.5,y=-.31,J=.40)+rim(30,WFR,.120,.066,.040,12,.30,.20,z0=.36,r=.445,rz=.415,a0=-2.45,a1=2.45,y=-.36,J=.35)
def band_(p): r,a=ang(p*V(1,1,1)-V(0,.03,0),1.0); z=p[:,2]-.830-.06*np.cos(a)*-1*1.-.0; R=.560*np.sqrt(np.maximum(1-((p[:,2]-.46)/.64)**2,.05)); return np.maximum(np.abs(r-R-.020)-.022,np.abs(z)-.042)*.8-.004
OC_+=[Shape(band_,lambda p,N,A,cv:(lambda k,g,a:(mix(k,rgb('2A4AA0'),.7*sm(.30,.42,np.abs(np.modf(a*4.5/PI+20)[0]-.5))*0),g))(*SIL(p,N,A,cv),np.arctan2(p[:,0],-p[:,1])))]
for i,(a,l,r,o) in enumerate([(0.,.40,.095,.10),(.50,.27,.078,.15),(1.02,.33,.080,.21),(1.62,.22,.066,.23),(2.30,.26,.066,.22)]):      # the crown's points
    d=V(np.sin(a),-np.cos(a),0); c=V(0,.03,.83+.06*(-np.cos(a))*-1)+d*.475; e=c+V(0,0,l)+d*o; OC_.append(SHD(tuple(c-V(0,0,.03)),tuple(e),r,20.+i,m=a>0,g=.55))
OC_+=[Shape(lambda p:gem(p,(0,-.535,.800),(.070,.045,.080),symm(fib(20,.9))),lice((0,-.55,.72),.17,.55,1.,.8),0.,(0,-.535,.800),(.09,.06,.10))]
hc_=lambda s:(lambda p,N,A,cv,u:(lambda F:(lambda f:(lambda k:(k,k*(.12+.50*u)[:,None]))(mix(mix(rgb('0E2A80'),aur(.30+.72*u+.12*(f-.5)),np.clip(.30+.55*f+.35*u,0,1)),rgb('F0FFFF'),.55*sm(.15,.5,cv)+.6*sm(.85,1.,u))))(.5+.5*np.sin(6*F[:,0]+8*F[:,2]+4*F[:,1]+s)))(np.round(N*2.2)/2.2))
HB=[(.34,.02,.86),(.64,.06,.99),(.86,.09,1.23),(.88,.09,1.53),(.68,.05,1.80),(.44,.0,1.93)]      # the two great horns: a ring, nearly closed over the head
OC_+=[rhorn(HB,.105,.012,hc_(1.),9,.020,True,6,1.1,6,2)]
for i,(a,r) in enumerate([([(.70,.08,1.04),(.90,.04,1.00),(1.08,-.02,1.10),(1.15,-.06,1.27)],.058),([(.88,.09,1.30),(1.05,.12,1.35),(1.17,.12,1.50),(1.19,.10,1.69)],.054),([(.85,.09,1.60),(.98,.12,1.70),(1.03,.12,1.84),(1.00,.08,2.00)],.046),([(.70,.06,1.77),(.76,.08,1.90),(.73,.08,2.05)],.036)]): OC_.append(rhorn(a,r,.007,hc_(3.+i),0,0,True,5,1.,5,2))
def vlx(z): return np.interp(z,[.92,1.00,1.12,1.23,1.38,1.53,1.68,1.80,1.90],[.44,.62,.76,.83,.86,.85,.77,.66,.46])
def veil_(p):        # the lights between them
    x,y,z=p[:,0],p[:,1],p[:,2]; u=x*7.; Y=.08+.050*np.sin(u)+.020*np.sin(u*2.3+1); top=1.50+.13*np.sin(x*6.5+.9)+.035*np.sin(x*17.+2.)+.10*np.cos(x*2.4); return np.maximum(np.maximum(np.abs(y-Y)-.013,np.abs(x)-vlx(z)),np.maximum(z-top,.90-z))*.70
def veil_c(p,N,A,cv):
    x,y,z=p[:,0],p[:,1],p[:,2]; ray=fbm(np.stack([x*4.2,x*0,z*.35],-1),2.6,7,3); t=np.clip((z-.92)/.75,0,1); k=aur(1.0-.92*t+.30*(ray-.5)); k=np.clip(k*(.55+1.0*sm(.32,.66,ray))[:,None],0,1); return k,k*.72
OC_+=[Shape(veil_,veil_c,0.,(0,.08,1.42),(.92,.12,.62))]
OC_+=[cut(slab(star2(.150,4,.28),(0,.02,1.86),np.stack([V(1,0,0),V(0,0,1),V(0,-1,0)],-1).astype(np.float32),.030,SIL,rd=.008),'5CFFD0','D8FFF4','FFFFFF',.016,.045,.95)]      # the pole star, where they nearly meet
# ================================================================ the curtain of lights
def cY(u,t): return .215+.62*t**1.35-.16*u*u*(.25+t)+(.030+.055*t)*np.sin(u*4.2*PI+.6)+.018*np.sin(u*9.3*PI)*t
def cur(p):
    x,y,z=p[:,0],p[:,1],p[:,2]; t=np.clip((.13-z)/.98,0,1); W=.20+.56*t**.85; u=x/W; lo=-.80+.075*np.sin(u*17+1)+.055*np.sin(u*41+2)+.10*u*u; return np.maximum(np.maximum(np.abs(y-cY(u,t))-.015,(np.abs(x)-W)*.8),np.maximum(z-.13,lo-z))*.62
def cur_c(p,N,A,cv):
    x,y,z=p[:,0],p[:,1],p[:,2]; t=np.clip((.13-z)/.98,0,1); W=.20+.56*t**.85; u=x/W; ray=fbm(np.stack([u*3.6,u*0,t*.45],-1),2.4,3,3); fine_=fbm(np.stack([u*16,u*0,t*.8],-1),2.,9,2); k=aur(.06+.94*t+.32*(ray-.5)); br=.42+.85*sm(.30,.66,ray)+.35*(fine_-.5); k=np.clip(k*br[:,None],0,1); q=np.stack([u*9,t*11],-1); i=np.floor(q); o=np.stack([hsh(i[:,0]*3.1+i[:,1]*7.7,m*1.3+2) for m in range(3)],-1); m=sm(.13,.04,ln(q-i-.25-.5*o[:,:2]))*(o[:,2]>.62)*sm(.75,.35,t); k=mix(k,rgb('F4FFFF'),m); return k,k*(.30+.50*sm(.05,.7,t)+.3*m)[:,None]
OV=[Shape(cur,cur_c),Shape(lambda p:box(p,(0,.215,.125),(.205,.030,.032),.018),SIL,0.,(0,.215,.125),(.23,.05,.05)),SHD((.150,.235,.10),(.260,.330,.40),.050,31.,g=.55),SHD((.055,.245,.10),(.080,.360,.34),.044,32.,g=.55)]
QO={'OBody':PT(OB,(-.88,-.46,-.01),(.88,.52,1.54),.0074,12500,1.15,.016,aow=.55,edge=.010,locks=OB),'OCrown':PT(OC_,(-1.26,-.80,-.34),(1.26,.86,2.10),.0125,4600,1.25,.024,aow=.5,edge=.012,locks=OC_),'OVeil':PT(OV,(-.82,.10,-.94),(.82,1.02,.44),.0092,2600,1.05,.020,aow=.35,locks=OV)}
if __name__=='__main__': build_set(QO,'polar',sys.argv,('hero_knight',),{'OCrown':1.241,'OVeil':.973},('OBody',))
