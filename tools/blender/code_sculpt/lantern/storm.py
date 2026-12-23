"""Thunder Garb (Feat): a walking thunderstorm. SBody = a storm-grey suit with a skirt and cuffs of cloud, SHood = a thunderhead round
the face with two bolts for horns, SBolt = wings of lightning."""
from cloth import *
def cloudc(s=0.,g=.0,hi='F4F7FF',lo='3A3F66',mid='98A2C8'):
    """a thundercloud: bright on top, bruise-dark under, lit from inside here and there"""
    H,M,L=rgb(hi),rgb(mid),rgb(lo)
    def c(p,N,A,cv): t=N[:,2]*.75-N[:,1]*.18+.7*(fbm(p,8,s,3)-.5); k=mix(L,M,sm(-.75,.05,t)); k=mix(k,H,sm(.0,.85,t)); f=sm(.56,.82,fbm(p,4.6,s+11,2))*sm(.35,-.65,N[:,2])*.9; k=mix(k,rgb('FFE27A'),f*.85); return k,rgb('FFC94A')*(f*(.55+g))[:,None]
    return c
def billow(p,sc=11.,s=3.): return np.abs(fbm(p,sc,s,2)-.5)*2
def cloudf(B,k=.05,a=.030): b=puffs(B,k); return lambda p:b(p)+a*(1-billow(p))*.5-a*.25*0
HOT=lambda s,w=.05:cut(s,'F08A00','FFD23A','FFFDE0',w*.45,w,.62)
CL=cloudc(1.); NVY=hide('3A4466','12162A',2.,7.); NVD=hide('262C48','0C0E1C',5.,8.); BLT=lambda p,N,A,cv:(lambda e,t:(mix(mix(rgb('FFB21E'),rgb('FFF27A'),t),rgb('FFFFFF'),e*.75),mix(rgb('E07800'),rgb('FFE060'),t)*.62+e[:,None]*.25))(sm(.1,.55,cv),sm(-.6,.8,N[:,2]*.6-N[:,1]*.5+.6*(fbm(p,8,3,2)-.5)))
GLD=metal('FFD04A','8A4C0C',4.)
fe,fk=folds(SH,HD,.25,.006),folds((.150,0,.56),(.170,0,.0),.27,.006,60.,.07)
def rainc(base,sc=1.):
    """fine slanted rain, lit"""
    def c(p,N,A,cv): k,g=base(p,N,A,cv); a=np.arctan2(p[:,0],-p[:,1]); u=(a*.24+p[:,2]*.35)*22*sc; i=np.floor(u); f=np.abs(u-i-.5); v=p[:,2]*5+hsh(i,3.)*7; j=np.floor(v); w=v-j; m=sm(.12,.05,f)*sm(0,.1,w)*sm(.42,.32,w)*(hsh(i*3+j*7,5.)>.45); return mix(k,rgb('9CC8FF'),m*.8),g+rgb('5C9CFF')*(m*.35)[:,None]
    return c
def ringb(c,R,r,n,rb,s,wob=.25,z=.02):
    rs=np.random.RandomState(s); R=np.asarray(R); o=[]
    for i in range(n): a=2*PI*(i+rs.uniform(-.15,.15))/n; q=V(*c)+R@V(np.sin(a)*r,-np.cos(a)*r,rs.uniform(-z,z)); o.append((*q,rb*rs.uniform(1-wob,1+wob)))
    return o
I3=np.eye(3,dtype=np.float32); RW=frame_of(EL,WR)
skb=ringb((0,0,.585),I3,.285,11,.092,1,.2,.03)+ringb((0,0,.500),I3,.335,12,.100,2,.22,.03)+ringb((0,0,.425),I3,.350,11,.080,3,.3,.03)
shb=[(.30,-.06,1.09,.115),(.35,.07,1.10,.120),(.42,-.01,1.05,.100),(.27,.02,1.16,.095),(.40,-.10,1.00,.070),(.42,.10,.99,.075)]
wrb=ringb(pt(EL,WR,.62),RW,.080,7,.062,5,.2,.015); anb=ringb((.171,.012,.215),I3,.100,8,.064,6,.2,.015)
ccl=ringb((0,.0,1.155),I3,.175,9,.070,8,.2,.012)
def chestc(p,N,A,cv): k,g=rainc(NVY)(p,N,A,cv); return k,g
SB=[Part(lambda p:arms(p)-.006-fe(p),rainc(NVY),ARM),Part(lambda p:legs(p)-.004-fk(p),rainc(NVD),leg_wt),Part(lambda p:tor(p)-.008,chestc,torso),Part(lambda p:hem(p,.226,.26,.430,.008,10),NVD,skirt),
 Part(cloudf(skb,.035,.020),CL,skirt,0.,(0,0,.50),(.50,.50,.24)),Part(lambda p:cloudf(shb,.03,.020)(mir(p)),cloudc(3.),shoulder,0.,(0,0,1.07),(.56,.24,.24)),Part(lambda p:puffs(wrb,.02)(mir(p)),cloudc(5.),FORE,0.,(0,0,.82),(.66,.20,.20)),Part(lambda p:puffs(anb,.02)(mir(p)),cloudc(6.),SHIN,0.,(0,.012,.215),(.36,.20,.10)),Part(puffs(ccl,.02),cloudc(8.),shoulder,0.,(0,0,1.155),(.28,.28,.10)),
 Part(lambda p:torus(p*V(1,1.14,1),(0,0,.680),.262,.024,None,2),C('5A3A20','2A180C',12),w1('hips')),Part(paw,hide('4A5478','1A1E36',9.,7.),HAND),Part(lambda p:wboot(p,.002),hide('2A3052','0E1020',7.,9.),FOOT),
 Part(lambda p:np.maximum(np.abs(p[:,2]-.036)-.010,wboot(p,.012)),BLT,FOOT)]
R0=np.stack([V(1,0,0),V(0,0,1),V(0,-1,0)],-1).astype(np.float32)      # x across, y up, z to the front
def tilt(R,a): c,s=np.cos(a),np.sin(a); return R@np.array([[c,-s,0],[s,c,0],[0,0,1]],np.float32)
def face(n,up=(0,0,1),a=0.):
    n=V(*n); n/=np.linalg.norm(n); u=V(*up); u=u-n*(u@n); u/=np.linalg.norm(u); return tilt(np.stack([np.cross(u,n),u,n],-1).astype(np.float32),a)
SB+=[P_(HOT(slab([(x,y-.13) for x,y in bolt2(.120,.28)],(0,-.240,.960),R0,.030,BLT),.035),w1('chest')),Part(lambda p:cyl(p,(0,-.262,.680),.062,.022,.010,None,1),GLD,w1('hips'),0.,(0,-.262,.68),(.08,.04,.08)),P_(slab(bolt2(.050,.085),(0,-.288,.637),R0,.012,BLT,rd=.004),w1('hips')),
 P_(HOT(slab(bolt2(.080,.17),(.330,-.165,.930),face((.35,-1,.1),a=-.3),.020,BLT,True,.006),.022),shoulder)]
DROP=lambda p,N,A,cv:(lambda n:(mix(mix(rgb('1C4FB0'),rgb('7CC4FF'),sm(-.6,.7,n)),rgb('FFFFFF'),sm(.72,.86,n)),mix(rgb('1C4FB0'),rgb('7CC4FF'),sm(-.6,.7,n))*.35))(N[:,2]*.8-N[:,1]*.45)
def drops(P,r=.026,wt=None,mirror=True): return [Part(lambda p,c=c:U(sph(mir(p) if mirror else p,c,r),cap(mir(p) if mirror else p,c,(c[0],c[1],c[2]+r*2.6),r*.72,.003),.008),DROP,wt,0.,(0 if mirror else c[0],c[1],c[2]+r),((abs(c[0]) if mirror else 0)+r+.01,r+.01,r*2.6)) for c in P]
SB+=drops([(.10,-.36,.335),(.25,-.31,.320),(.37,-.13,.330),(.38,.08,.325),(.26,.28,.330),(.09,.37,.320)],.024,skirt)
# ================================================================ the thunderhead
rs=np.random.RandomState(5); HB=[]
for d in fib(44,.3):
    c=DC+d*V(.565,.565,.590); 
    if c[1]<-.02 and c[2]<.70 and abs(c[0])<.47: continue
    if c[2]<-.02: continue
    HB.append((*c,rs.uniform(.120,.185)*(1.12 if d[2]>.4 else 1.)))
HB+=[(0,-.42,.93,.135),(.20,-.40,.90,.120),(-.20,-.40,.90,.120),(.41,-.26,.80,.115),(-.41,-.26,.80,.115),(.53,-.20,.52,.110),(-.53,-.20,.52,.110),(.54,-.16,.27,.115),(-.54,-.16,.27,.115),(.47,-.10,.05,.110),(-.47,-.10,.05,.110),(0,.10,1.20,.190),(.21,.16,1.13,.155),(-.20,.02,1.15,.160),(.05,.34,1.10,.165)]
def cl(p): return S(U(cloudf(HB,.060,.045)(p),hdome(p)+.02,.04),U(ell(p,(0,.02,.36),(.505,.510,.540)),U(box(p,(0,-.62,.30),(.400,.62,.300),.16),box(p,(0,-.05,-.24),(.80,.80,.20),.05)),.02),.03)
def cl_c(p,N,A,cv): k,g=cloudc(2.)(p,N,A,cv); i_=sm(.03,-.01,ell(p,(0,.02,.36),(.505,.510,.540))); return mix(k,rgb('1A1E38'),i_),g*(1-i_)[:,None]
SH_=[Shape(cl,cl_c)]
for x,z,y,a,h,w in ((.30,.98,-.12,-.42,.84,.20),(.53,.74,-.02,-.95,.54,.145)): SH_.append(HOT(slab([(q*w,v*h) for q,v in bolt2(1.,1.)],(x,y,z),face((-.05,-1,.18),(0,0,1),a),.034,BLT,True,.012),w*.34))
SH_.append(HOT(slab([(x,y-.14) for x,y in bolt2(.140,.32)],(0,-.590,.935),face((0,-1,.25)),.034,BLT,rd=.010),.04))
SH_+=[Shape(d.f,d.col,0.,d.c,d.h) for d in drops([(.60,-.22,.02),(.52,.12,-.13),(.30,.42,-.13),(.62,.00,-.06),(.10,.52,-.14)],.034)]
# ================================================================ wings of lightning
SW=[Shape(puffs([(0,.27,.06,.115),(.10,.27,.12,.085),(-.10,.27,.12,.085),(.09,.28,-.03,.085),(-.09,.28,-.03,.085),(0,.29,-.09,.075)],.03),cloudc(9.),0.,(0,.27,.03),(.24,.16,.24))]
for (x,z,y),(ex,ez,ey),w in (((.08,.10,.30),(.92,.74,.46),.24),((.10,.04,.30),(.98,.16,.50),.21),((.08,-.02,.30),(.72,-.36,.46),.17)):
    d=V(ex-x,ey-y,ez-z); L=np.linalg.norm(d); d/=L; n=V(-.10,1,.05); n=n-d*(n@d); n/=np.linalg.norm(n); X=np.cross(d,n); R=np.stack([X,d,n],-1).astype(np.float32); P=[(a*w,b*L) for a,b in bolt2(1.,1.)]; P=[(a,L-b) for a,b in P][::-1]; SW.append(HOT(slab(P,(x,y,z),R,.026,BLT,True,.010),w*.30))
QS={'SBody':PT(SB,(-.86,-.50,-.01),(.86,.50,1.30),.0074,12500,1.15,.016,aow=.6,locks=SB),'SHood':PT(SH_,(-1.10,-.80,-.24),(1.10,.86,1.74),.0118,5200,1.2,.024,aow=.6,locks=SH_),'SBolt':PT(SW,(-1.12,.10,-.50),(1.12,.64,.92),.0090,900,.95,.020,aow=.4,locks=SW)}
if __name__=='__main__': build_set(QS,'storm',sys.argv,('hero_knight',),{'SHood':1.241,'SBolt':.973},('SBody',))
