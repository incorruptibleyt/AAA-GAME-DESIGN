"""Cinder Ice (Feat, key magma): a golem of black rock with cold fire inside. CBody = split boulders with light in the cracks, CHead = a
stone helm crowned with basalt columns, CBack = a chimney of rock with the blue fire coming out."""
from cloth import *
ROK=lambda s,sc=4.2,g=1.,am=.62:rock('B4C0D4','2E3648','F2FFFF','38CCF0',sc,s,.075,g,am)
DARK=rock('4A5468','10141C','D6FAFF','22B0DC',11.,4.,.09,1.2,.36); D30=symm(fib(34,.7)); D20=symm(fib(22,1.9)); FIRE=lambda p,N,A,cv:(lambda t:(mix(rgb('20B4E0'),rgb('F2FCFF'),t),mix(rgb('20B4E0'),rgb('E0F6FF'),t)*.85))(sm(.30,.72,fbm(p,10,3,3)))
def boulder(c,r,D,R=None,s=0.,a=.018,mirror=True):
    f=lambda p:gem(mir(p) if mirror else p,c,r,D,R)-a*(fbm(p,8,s,2)-.5)*2; return f
def Bd(c,r,D,wt,s,R=None,mirror=True,col=None,a=.014):
    m=max(r)*1.25+.01; return Part(boulder(c,r,D,R,s,a,mirror),col or ROK(s),wt,0.,(0,c[1],c[2]) if mirror else c,((c[0] if mirror else 0)+m,m,m))
RF=frame_of(EL,WR); UA=frame_of(SH,HD) if False else rot(0,.65,0)
CB=[Part(lambda p:arms(p)+.018,FIRE,ARM),Part(lambda p:legs(p)+.012,FIRE,leg_wt),Part(lambda p:tor(p)+.006,FIRE,torso),
 # the body: a chest of two slabs, a belly of small stones, hips
 Bd((.115,-.030,1.000),(.165,.215,.150),D30,w1('chest'),1.,rot(0,-.15,0)),Part(lambda p:np.maximum(gem(p,(0,.060,.985),(.245,.200,.175),D30),-p[:,1]+.03),ROK(2.),w1('chest'),0.,(0,.06,.985),(.28,.26,.22)),
 Bd((.105,-.085,.800),(.115,.145,.075),D20,torso,3.),Bd((.0,-.120,.735),(.110,.130,.065),D20,torso,4.,None,False),Bd((.165,.055,.775),(.095,.150,.080),D20,torso,5.),Part(lambda p:np.maximum(gem(p,(0,0,.625),(.285,.255,.085),D30),-9),ROK(6.),w1('hips'),0.,(0,0,.625),(.33,.30,.12))]
# the heart: a hole with the fire in it
CB+=[Part(lambda p:S(gem(p,(0,-.235,.985),(.098,.052,.098),D20),sph(p,(0,-.300,.985),.075),.01),DARK,w1('chest'),0.,(0,-.235,.985),(.12,.09,.12)),Part(lambda p:sph(p,(0,-.225,.985),.066),FIRE,w1('chest'),0.,(0,-.225,.985),(.08,.08,.08))]
CB+=[Bd((.345,.0,1.085),(.185,.190,.150),D30,shoulder,7.,rot(0,.30,0)),Bd((.300,.02,.985),(.092,.100,.080),D20,ARM,8.),Bd(pt(EL,WR,.42),(.112,.115,.150),D30,FORE,9.,RF),Bd(pt(EL,WR,1.05),(.105,.110,.095),D20,HAND,10.,RF)]
for i,(dx,dy,dz) in enumerate(((.025,-.075,-.085),(.050,-.020,-.105),(.045,.045,-.095),(-.045,-.070,-.045))): c=V(*WR)+V(dx,dy,dz)*1.; CB.append(Bd(tuple(c),(.036,.038,.052),D20,HAND,11.+i,rot(0,.5,0),a=.004))
CB+=[Bd((.155,-.005,.500),(.118,.130,.095),D20,leg_wt,14.),Bd((.171,-.010,.300),(.138,.145,.120),D30,SHIN,15.),Bd((.172,-.060,.075),(.150,.215,.092),D30,FOOT,16.),Bd((.171,-.125,.345),(.060,.045,.055),D20,SHIN,17.)]
for i in range(9):       # loose slabs hanging round the hips
    a=2*PI*(i+.5)/9; c=(np.sin(a)*.300,-np.cos(a)*.275,.500-.02*(i%2)); CB.append(Part(boulder(c,(.078,.040,.092),D20,rot(0,0,a),20.+i,.008,False),ROK(20.+i,4.,1.,.80),skirt,0.,c,(.12,.12,.13)))
for a,b,r in (((.36,.03,1.17),(.47,.07,1.40),.052),((.43,-.05,1.13),(.60,-.08,1.30),.042),((.40,.11,1.10),(.52,.22,1.27),.040)): CB.append(P_(shard(a,b,r,ROK(30.+r*99,9.,1.,.3),tip=.14,root=.95,s=r*40),shoulder))
# ================================================================ the helm
DH=symm(fib(52,1.3))
def chd(p): return opening(p,U(gem(p,(0,.05,.46),(.590,.595,.615),DH),gem(mir(p),(.47,-.24,.22),(.140,.250,.270),D30),.0)-.022*(fbm(p,6,2,3)-.5)*2,.400,.325)
def chd_c(p,N,A,cv): k,g=ROK(40.,3.6,1.1,.52)(p,N,A,cv); i_=inside(p); return mix(k,rgb('0A1424'),i_),g*(1-i_)[:,None]
CH=[Shape(chd,chd_c)]
def col_(x,y,z0,z1,r,s,mirror=True,lean=0.):
    """a six-sided column, its top glowing"""
    a,b=(x,y,z0),(x*(1+lean),y+lean*.3,z1); sh=shard(a,b,r,None,mirror,tip=.02,root=1.,s=s*.3); rk=ROK(50.+s,3.4,1.,.74); D_=V(*b)
    def c(p,N,A,cv): k,g=rk(p,N,A,cv); q=mir(p) if mirror else p; t=sm(z1-.016,z1-.004,q[:,2]); e=ln((q-D_)[:,:2])/r; hot=t*sm(.95,.55,e); k=mix(k,rgb('0E1622'),t); k=mix(k,mix(rgb('2CC4EC'),rgb('F4FDFF'),sm(.7,.2,e)),hot); jt=sm(.05,.02,np.abs(np.modf(q[:,2]*7+s*.37+20)[0]-.5))*(1-t); k=k*(1-.5*jt)[:,None]; return k,g+rgb('7CE8FF')*(hot*.85)[:,None]
    sh.col=c; return sh
rs=np.random.RandomState(2)
for i,(x,y,h,r) in enumerate([(0,-.40,1.22,.105),(.185,-.35,1.30,.100),(.345,-.21,1.24,.098),(.420,-.03,1.36,.100),(.400,.16,1.26,.098),(.290,.32,1.44,.104),(.100,.41,1.34,.100)]): CH.append(col_(x,y,.60,h,r,float(i),x>0,.12))
FS=lambda P,w,s_,o,L,m=False:(lambda f:(setattr(f,'col',flamec(o,L)),f)[1])(lk(P,w,w*.6,RV,s_,m,(1,.25,0)))
def flamec(o,L):
    O=V(*o)
    def col(p,N,A,cv): q=np.stack([np.abs(p[:,0]),p[:,1],p[:,2]],-1); t=np.clip(ln(q-O)/L,0,1); k=mix(mix(rgb('F6FDFF'),rgb('8CF0FF'),sm(.05,.45,t)),rgb('1496D0'),sm(.45,.95,t)); return k,k*.85
    return col
CH+=[Shape(lambda p:ell(p,(0,.02,1.02),(.34,.33,.09)),FIRE,0.,(0,.02,1.02),(.36,.35,.11))]
CH+=[FS([(0,-.02,1.0),(.03,.0,1.28),(-.03,.06,1.52),(.03,.14,1.78)],.170,1.,(0,0,1.),.80),FS([(.13,-.08,1.0),(.19,-.09,1.22),(.15,-.03,1.42),(.22,.04,1.60)],.120,2.,(.13,-.08,1.),.62,True),FS([(.12,.16,1.0),(.19,.20,1.22),(.15,.27,1.42),(.23,.36,1.56)],.115,3.,(.12,.16,1.),.62,True)]
CH+=[Shape(lambda p:gem(mir(p),(.205,-.545,.790),(.185,.095,.085),D20,rot(0,.22,0)),ROK(70.),0.,(0,-.53,.80),(.40,.12,.14)),Shape(lambda p:gem(p,(0,-.565,.835),(.075,.060,.085),D20),FIRE,0.,(0,-.565,.835),(.09,.08,.10)),
 Shape(lambda p:gem(mir(p),(.300,-.420,-.060),(.130,.130,.085),D20,rot(0,-.35,0)),ROK(71.),0.,(0,-.42,-.06),(.46,.18,.14)),Shape(lambda p:gem(p,(0,-.555,-.110),(.125,.080,.070),D20),ROK(72.),0.,(0,-.555,-.11),(.15,.10,.09))]
# ================================================================ the chimney
CC=(0,.46,-.06); CR=rot(-.80,0,0); print('axis',CR[:,2])
def chim(p): q=loc(p,CC,CR); r=ln(q[:,:2]*V(1,1.05)); R=.215-.16*np.clip(q[:,2]+.28,0,1); d=np.maximum(np.abs(q[:,2])-.27,gem(q*V(1,1,0)+V(0,0,0),(0,0,0),(1,1,1),D20)*0+r-R); d=d-.030*(fbm(p,7,5,3)-.5)*2; return S(d,cap(q,(0,0,.12),(0,0,.5),.085),.02)
def chim_c(p,N,A,cv): k,g=ROK(80.,4.6,1.2,.50)(p,N,A,cv); q=loc(p,CC,CR); m=sm(.11,.08,ln(q[:,:2]))*sm(.10,.16,q[:,2]); f,fg=FIRE(p,N,A,cv); return mix(k,f,m),g*(1-m)[:,None]+fg*m[:,None]
CK=[Shape(chim,chim_c,0.,CC,(.34,.38,.38)),Shape(lambda p:gem(p,(0,.225,.02),(.20,.06,.19),D20),ROK(81.),0.,(0,.225,.02),(.24,.10,.23))]
DV=V(0,abs(CR[1,2]),CR[2,2]); o=tuple(V(*CC)+DV*.20); UPV=V(0,-DV[2],DV[1])
for i,(dx,dy,L,w) in enumerate([(0,0,.62,.125),(.10,.02,.44,.095),(-.10,.03,.48,.095),(.03,.10,.40,.085),(-.03,-.09,.36,.080)]):
    P=lambda k_,sx,up:tuple(V(*o)+DV*k_*L+V(dx*sx,0,0)+UPV*(dy*sx+up)); CK.append(FS([P(0,.7,0),P(.35,1.5,.01),P(.70,1.1+.3*(-1)**i,.05),P(1.,2.0,.13)],w,100.+i,o,L*1.05))
for i,(x,y,z,r) in enumerate([(.30,.62,.20,.044),(-.27,.76,.28,.036),(.20,.92,.40,.030)]): CK.append(Shape(boulder((x,y,z),(r*1.2,r,r*.9),D20,None,90.+i,.004,False),ROK(90.+i,14.),0.,(x,y,z),(r*1.6,)*3))
QC={'CBody':PT(CB,(-.88,-.46,-.01),(.88,.50,1.44),.0074,13500,1.12,.016,aow=.7,edge=.012,locks=CB),'CHead':PT(CH,(-.86,-.80,-.24),(.86,.86,1.76),.0118,3600,1.15,.024,aow=.7,edge=.016,locks=CH),'CBack':PT(CK,(-.42,.10,-.40),(.42,1.24,.80),.0090,1500,.95,.020,aow=.6,locks=CK)}
if __name__=='__main__': build_set(QC,'cinder',sys.argv,('hero_knight',),{'CHead':1.241,'CBack':.973},('CBody',))
