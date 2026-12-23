"""Toxic (Bone Drop, epic): a potion brewer's rubber suit. TBody on the skeleton, THood = goggles, filters and a slop of
goo on top, TTank = two glass tanks of it on the back, one with a skull in it."""
from suits import *
LIME=('C8FF3A','4FB80E'); OL,OD='5B6A34','1C2414'; PU,PD='A045D8','3A1258'
RUB=gloss(OL,OD,3.); RUB2=gloss('3C4A2A','12180E',5.); GLV=gloss(PU,PD,7.); BRASS=metal('F2B84C','7C4A16',6.); STEEL=metal('B9C2B4','4A5348',8.)
def goo(p,N,A,cv):
    k=mix(rgb('3C9A0A'),rgb('B6FF2E'),sm(-.4,.8,N[:,2]*.7-N[:,1]*.35+.8*(fbm(p,7,2,3)-.5))); k=mix(k,rgb('F6FFC0'),.85*sm(.84,.95,N[:,2]*.8-N[:,1]*.45)); b=fbm(p,24,9,2); k=mix(k,rgb('E4FF7A'),sm(.70,.76,b)*.7); return k,k*.62
def splash(c0,zlo=None,s=0.,amt=.62):
    """a colour with goo splashed on it"""
    def c(p,N,A,cv): k,g=c0(p,N,A,cv); n=fbm(p,9,30+s,3); m=sm(amt,amt+.03,n); m=m if zlo is None else m*sm(zlo,zlo+.1,p[:,2]); gk,gg=goo(p,N,A,cv); return mix(k,gk,m),g*(1-m[:,None])+gg*m[:,None]*.8
    return c
fe,fk=folds(SH,HD,.25),folds((.150,0,.56),(.170,0,.0),.27,.007,60.,.07)
def tbelly(p): return tor(p)-.004-.004*np.sin(p[:,2]*70)*sm(.86,.78,p[:,2])
def apron(p):
    r=np.sqrt(p[:,0]**2+(p[:,1]*1.20)**2); a=np.arctan2(p[:,0],-p[:,1]); z=p[:,2]; R=.258+.42*np.clip(.62-z,0,1)+.02*np.exp(-((z-1.0)/.08)**2); w=np.where(z>.70,.60-.45*np.clip(z-.88,0,1)*2,.60); e=np.maximum(np.maximum(np.abs(a)-w,0)*.25+(np.abs(a)>w)*.0+np.where(np.abs(a)>w,.004,-.01),np.maximum(z-1.085,.335+.03*np.cos(a*4)-z)); return np.maximum(np.abs(r-R)-.013,e)*.75
def apron_c(p,N,A,cv):
    k=mix(rgb('4A2468'),rgb('241034'),sm(.35,.7,fbm(p,8,4,3))); a=np.arctan2(p[:,0],-p[:,1]); z=p[:,2]; w=np.where(z>.70,.60-.45*np.clip(z-.88,0,1)*2,.60); e=np.minimum((w-np.abs(a))*.25,np.minimum(1.085-z,z-.345)); st=sm(.006,.003,np.abs(e-.024))*(np.modf((z+a*.25)*32+50)[0]>.4); k=mix(k,rgb('D9FF7A'),st*.8); k=mix(k,rgb('6E3A96'),sm(.012,.006,e))
    x,y=p[:,0],z-.52; r=np.sqrt(x*x+y*y); b=np.modf(np.arctan2(x,y)/(2*PI/3)+3.25)[0]; m=((r>.030)&(r<.088)&(b<.5)|(r<.018))&(p[:,1]<0); g=m.astype(np.float32); k=mix(k,rgb('C8FF3A'),g); return k,rgb('9CF020')*g[:,None]*.7
def pad(p): q=mir(p); return np.maximum(ell(q,(.315,.0,1.030),(.150,.165,.130),rot(0,.35,0)),-(q[:,2]+.45*(q[:,0]-.315)-1.035))
def pgoo(p):
    q=mir(p); a=np.arctan2(q[:,1],q[:,0]-.30); r=np.sqrt((q[:,0]-.30)**2+q[:,1]**2); lim=.085+.060*(.5+.5*np.sin(a*5+1.))**2+.03*np.sin(a*2+2); return ell(q,(.315,.0,1.030),(.150,.165,.130),rot(0,.35,0))-.022*sm(.03,-.02,r-lim)+.010
def hose(ctrl,r,col,wt,n=7,mirror=True,rings=17):
    h=rhorn(ctrl,r,r,col,rings,.007,mirror,n,sides=7,step=2,saw=False); return P_(h,wt)
def hosec(p,N,A,cv,u): w=np.modf(u*17)[0]; k,_=RUB2(p,N,A,cv); return k*(.7+.6*sm(.2,.6,np.abs(w-.5)*2))[:,None]*1.25,G0(p)
def vial(c,col,h=.058,r=.034,tilt=0.):
    R=rot(0,tilt,0); a=[Part(lambda p:cyl(p,c,r,h,.016,R),lambda p,N,A,cv:(lambda k,g:(mix(k,rgb('FFFFFF'),.8*sm(.012,.004,np.abs((p-V(*c))[:,0]+.014))*(np.abs((p-V(*c))[:,2])<h*.6)),g))(*col(p,N,A,cv)),w1('hips'),0.,c,(r+.02,r+.02,h+.02)),
     Part(lambda p:cyl(p,(c[0],c[1],c[2]+h+.008),r*.72,.016,.006,R),C('B98046','6E431E',20),w1('hips'),0.,(c[0],c[1],c[2]+h+.01),(r+.02,r+.02,.03)),Part(lambda p:torus(p,(c[0],c[1],c[2]+.012),r+.002,.008,R,2),BRASS,w1('hips'),0.,(c[0],c[1],c[2]+.012),(r+.03,r+.03,.02))]
    return a
def gauge(p,N,A,cv):
    k,_=BRASS(p,N,A,cv); r=ln(p[:,[0,2]]-V(0,1.0)); f=(r<.060)&(p[:,1]<-.26); k=np.where(f[:,None],rgb('F4F7DC'),k); a=np.arctan2(p[:,0],p[:,2]-1.0); k=np.where((f&(r>.040)&(a>.6))[:,None],rgb('E0402A'),k); k=np.where((f&(np.abs((p[:,0])*np.cos(.9)-(p[:,2]-1.0)*np.sin(.9))<.006)&(a>0)&(a<PI*.6))[:,None],rgb('1A1A12'),k); return k,k*f[:,None]*.25
TB=[Part(lambda p:arms(p)-.004-fe(p),splash(RUB,None,1.,.70),ARM),Part(lambda p:legs(p)-.006-fk(p),RUB,leg_wt),Part(tbelly,RUB,torso),Part(lambda p:hem(p,.232,.36,.315,.006,10),RUB2,skirt),Part(apron,apron_c,apr),
 Part(lambda p:torus(p*V(1,1.16,1),(0,0,.650),.268,.026,None,2),C('6E431E','3A2210',14),w1('hips')),Part(lambda p:box(p,(0,-.262,.65),(.050,.022,.040),.010),BRASS,w1('hips'),0.,(0,-.26,.65),(.07,.04,.06)),
 Part(pad,STEEL,shoulder),Part(pgoo,goo,shoulder,0.,(0,0,1.10),(.52,.22,.14)),Part(lambda p:np.abs(ell(mir(p),(.315,.0,1.030),(.156,.171,.136),rot(0,.35,0)))*0+np.maximum(np.abs(ell(mir(p),(.315,.0,1.030),(.150,.165,.130),rot(0,.35,0)))-.016,np.abs(mir(p)[:,2]+.45*(mir(p)[:,0]-.315)-1.045)-.018),BRASS,shoulder,0.,(0,0,1.04),(.54,.24,.16)),
 hose([(.13,.20,1.02),(.255,.12,1.165),(.225,-.12,1.155),(.13,-.235,1.06),(.05,-.265,1.0)],.030,hosec,w1('chest')),
 Part(lambda p:cyl(p,(0,-.262,1.0),.078,.026,.012,None,1),gauge,w1('chest'),0.,(0,-.262,1.0),(.10,.05,.10)),
 Part(paw,GLV,HAND),Part(lambda p:(lambda s,r,a:np.maximum(np.abs(r-(.080+.10*np.clip(.215-s,0,1)))-.013,np.maximum(.095-s,s-.235)))(*axis(mir(p),EL,WR))*.8,GLV,FORE),Part(ring_(EL,WR,.42,.102,.016),gloss('C77AF0','6A2A98',8.),FORE,0.,(0,0,.85),(.60,.18,.18)),
 Part(wboot,lambda p,N,A,cv:(lambda k:(mix(k,rgb('16120E'),sm(.034,.026,p[:,2])),G0(p)))(GLV(p,N,A,cv)[0]),FOOT),Part(lambda p:np.maximum(torus(mir(p)*V(1,1,.7),(.171,.012,.205*.7),.112,.024,None,2),-9),gloss('C77AF0','6A2A98',8.),SHIN,0.,(0,.01,.205),(.33,.16,.05)),
 Part(lambda p:ell(mir(p),(.171,-.090,.315),(.080,.055,.080)),STEEL,SHIN,0.,(0,-.09,.315),(.27,.07,.09)),Part(lambda p:torus(mir(p),(.171,-.118,.315),.058,.012,None,1),BRASS,SHIN,0.,(0,-.12,.315),(.26,.04,.09))]
MAGE=glow('FF8CF0','B01CC0',.6)
TB+=vial((-.155,-.240,.585),goo)+vial((-.235,-.175,.580),MAGE)+vial((.215,-.200,.585),glow('FFD27A','E0661A',.6))
# goo running down the chest pads: long drops
for i,(x,y,z,l) in enumerate([(.40,-.105,1.03,.13),(.31,-.165,1.01,.10),(.44,.02,1.02,.15),(.36,.135,1.01,.12)]): TB.append(Part(lambda p,x=x,y=y,z=z,l=l:U(cap(mir(p),(x,y,z),(x+.012,y*1.06,z-l),.017,.011),sph(mir(p),(x+.012,y*1.06,z-l),.021),.012),goo,shoulder,.0,(0,y,z-l/2),(x+.05,.05,l/2+.04)))
# ================================================================ the hood
def thood(p): d=opening(p,hdome(p)+.004); s=np.abs(p[:,0]); return d-.016*sm(.050,.030,s)*sm(-.30,-.15,p[:,1])
def thood_c(p,N,A,cv):
    k,_=RUB(p,N,A,cv); s=np.abs(p[:,0]); k=mix(k,rgb(PU)*(.7+.3*sm(-.5,.6,N[:,2]))[:,None],sm(.052,.042,s)*sm(-.32,-.28,p[:,1])); st=sm(.012,.006,np.abs(s-.075))*(np.modf((p[:,1]*.6-p[:,2]*.6)*18+30)[0]>.4)*sm(-.3,-.1,p[:,1]); k=mix(k,rgb('D9FF7A'),st*.7)
    ed=np.minimum(np.abs(np.abs(p[:,0])-.405)+9*(p[:,2]>.55),np.abs(p[:,2]-.665)+9*(np.abs(p[:,0])>.36))+9*(p[:,1]>-.25); k=mix(k,rgb(PU),sm(.035,.022,ed)); return mix(k,rgb('10140C'),inside(p)),G0(p)
BUB=[(.18,.20,.99,.085),(-.24,.02,1.00,.105),(.05,.44,.90,.070),(-.10,.34,.985,.055),(.34,.10,.885,.060),(-.36,.28,.80,.065),(.06,-.16,1.055,.060),(.26,.42,.75,.050)]
def topgoo(p):
    a=np.arctan2(p[:,0],-(p[:,1]-.05)); s=np.arccos(np.clip((p[:,2]-.46)/np.maximum(ln((p-V(0,.05,.46))),1e-4),-1,1)); u=a*11/(2*PI); j=np.floor(u); f=u-j-.5; h=hsh(j,6.); fr_=sm(1.05,.80,np.abs(a)); h=h*(1-.9*fr_); wd=.36+.12*hsh(j,8.); lim=.62+.10*np.sin(a*3+1.)*(1-fr_)+(.10+.95*h)*np.sqrt(np.clip(1-(np.abs(f)/wd)**2,0,1))*(1-fr_*.7)
    d=hdome(p)-.046*sm(-.012,.060,lim-s)-.020*sm(.11,.0,np.abs(lim-s-.05))*(lim>.80)-.010*fbm(p,5,5,2)+.014
    for x,y,z,r in BUB: d=U(d,sph(p,(x,y,z),r),.022)
    return S(d,box(p,(0,-.62,.33),(.42,.62,.365),.10),.02)
def tgoo_c(p,N,A,cv):
    k,g=goo(p,N,A,cv); a=np.arctan2(p[:,0],-(p[:,1]-.05)); s=np.arccos(np.clip((p[:,2]-.46)/np.maximum(ln((p-V(0,.05,.46))),1e-4),-1,1)); k=mix(k,rgb('2E8406'),.55*sm(.45,.75,fbm(p*V(1,1,.5),5.5,14,3))); 
    for x,y,z,r in BUB:
        q=p-V(x,y,z); d=ln(q)/r; m=sm(1.06,.98,d); n=q/np.maximum(ln(q),1e-5)[:,None]; k=mix(k,mix(rgb('E9FF9A'),rgb('8FE01C'),sm(.2,.9,n@V(-.3,.35,.88))),m*.85); k=mix(k,rgb('FFFFFF'),m*sm(.93,.965,n@V(-.35,.25,.90)))
    return k,k*.50
def lens(p,N,A,cv):
    q=mir(p)-V(.225,-.545,.905); r=ln(q@GR[:,:2] if False else np.stack([q@GR[:,0],q@GR[:,1]],-1)); x,y=q@GR[:,0],q@GR[:,1]; k=mix(rgb('E8FF8A'),rgb('3FA00A'),sm(.0,.16,r)); k=mix(k,rgb('FFFFFF'),.9*sm(.030,.018,ln(np.stack([x+.045,(y-.05)*1.6],-1)))); return k,k*.75
GR=frame_z((.16,-.93,.34),(0,0,1))
TH=[Shape(thood,thood_c),Shape(topgoo,tgoo_c,0.,(0,.05,.80),(.66,.66,.50)),
 Shape(lambda p:np.maximum(np.maximum(np.abs(hdome(p)+.004)-.028,np.abs(p[:,2]-.72-.10*p[:,1])-.045),-p[:,1]-.44)-.004,C('5A341A','2E190C',14),0.,(0,.0,.80),(.66,.66,.16)),
 cylR((.225,-.500,.890),.172,.075,GR,BRASS),cylR(tuple(V(.225,-.500,.890)+GR[:,2]*.075),.132,.022,GR,lens,rd=.018),Shape(lambda p:box(p,(0,-.585,.905),(.075,.030,.030),.012),BRASS,0.,(0,-.585,.905),(.09,.05,.05))]
FR=frame_z((.80,-.55,-.10),(0,0,1))
def filt(p,N,A,cv): q=mir(p)-V(.555,-.34,.135); r=ln(np.stack([q@FR[:,0],q@FR[:,1]],-1)); k,_=RUB2(p,N,A,cv); w=np.modf(np.arctan2(q@FR[:,0],q@FR[:,1])/(PI/5)+20)[0]; f=(q@FR[:,2]>.045); k=mix(k,rgb('B6FF2E'),(sm(.10,.18,np.abs(w-.5))*sm(.030,.038,r)*sm(.092,.084,r)*f)); g=(sm(.10,.18,np.abs(w-.5))*sm(.030,.038,r)*sm(.092,.084,r)*f); return k,rgb('9CF020')*g[:,None]*.6
TH+=[cylR((.520,-.315,.140),.118,.090,FR,filt),Shape(lambda p:un([torus(mir(p),tuple(V(.520,-.315,.140)+FR[:,2]*t),.118,.017,FR,2) for t in (-.05,.075)]),BRASS,0.,(0,-.33,.14),(.70,.22,.17)),
 Shape(lambda p:tube(mir(p),[(0,-.585,-.035),(.17,-.560,-.030),(.34,-.46,.010),(.47,-.35,.09)],[.062,.058,.054,.050],.02)-.005*np.sin(np.abs(p[:,0])*95),RUB2,0.,(0,-.47,.02),(.55,.21,.16)),
 cylR((0,-.625,-.035),.092,.052,frame_z((0,-1,.0),(0,0,1)),filt if False else STEEL,mirror=False),Shape(lambda p:torus(p,(0,-.672,-.035),.074,.014,None,1),BRASS,0.,(0,-.67,-.035),(.10,.03,.10)),
 cylR((0,.30,1.02),.060,.075,frame_z((0,.42,.90)),BRASS,mirror=False),Shape(lambda p:torus(p,(0,.335,1.10),.070,.018,frame_z((0,.42,.90)),2),STEEL,0.,(0,.335,1.10),(.10,.10,.08))]
# ================================================================ the tanks
TC=(.155,.345,.035)
def tank_c(p,N,A,cv):
    x,y,z=p[:,0],p[:,1],p[:,2]-TC[2]; k=mix(rgb('2F8A08'),rgb('B4FF2C'),sm(-.24,.20,z+.10*(fbm(p,6,3,3)-.5))); b=np.zeros(len(p),np.float32); rs=np.random.RandomState(4)
    for i in range(16): c=V((rs.rand()-.5)*.22,(rs.rand()-.5)*.36); r=.010+.016*rs.rand(); q=np.stack([np.abs(x)-TC[0]-c[0],z-c[1]],-1); d=ln(q); b=np.maximum(b,sm(.006,.0,np.abs(d-r))*.9)
    k=mix(k,rgb('F2FFB8'),b*(y>.2)); u,v=x-TC[0],z+.015; s=np.minimum(ln(np.stack([u,(v-.035)*1.05],-1))-.075,np.maximum(np.abs(u)-.042,np.abs(v+.055)-.035)); m=sm(.006,-.004,s)*(y>TC[1]); hol=np.minimum(ln(np.stack([np.abs(u)-.030,v-.025],-1))-.022,ln(np.stack([u*1.4,v+.012],-1))-.012); t_=np.where((v<-.045)&(np.abs(np.modf(u*50+20.5)[0]-.5)<.12),-.01,1.); m2=m*(1-sm(.004,-.004,np.minimum(hol,t_))); k=mix(k,rgb('274A10'),m); k=mix(k,rgb('FFFBE0'),m2)
    a=np.arctan2(np.abs(x)-TC[0],y-TC[1]); k=mix(k,rgb('FFFFFF'),.65*sm(.14,.08,np.abs(a+.95))*sm(.20,.16,np.abs(z))); return k,k*.72
ZF=np.eye(3,dtype=np.float32)
TT=[cylR(TC,.128,.215,ZF,tank_c,rd=.03),cylR((TC[0],TC[1],TC[2]+.235),.140,.040,ZF,BRASS,rd=.02),cylR((TC[0],TC[1],TC[2]-.235),.140,.040,ZF,BRASS,rd=.02),
 Shape(lambda p:un([torus(mir(p),(TC[0],TC[1],TC[2]+z),.133,.012,None,2) for z in (-.10,.10)]),STEEL,0.,(0,TC[1],TC[2]),(.31,.16,.13)),
 Shape(lambda p:box(p,(0,.235,.03),(.20,.045,.20),.03),RUB2,0.,(0,.235,.03),(.21,.06,.21)),Shape(lambda p:tube(p,[(-.155,.345,.31),(-.10,.36,.40),(.10,.36,.40),(.155,.345,.31)],[.030]*4,.02),BRASS,0.,(0,.35,.36),(.20,.05,.09)),
 Shape(lambda p:un([torus(p,(0,.395,.452),.080,.017,None,2),cap(p,(-.08,.395,.452),(.08,.395,.452),.011),cap(p,(0,.315,.452),(0,.475,.452),.011),cap(p,(0,.37,.38),(0,.395,.46),.018)]),metal('FF6A3A','8E1E12',3.),0.,(0,.39,.44),(.11,.11,.07)),
 hose([(.155,.36,-.24),(.17,.42,-.36),(.06,.44,-.44),(-.06,.44,-.44)],.026,hosec,None,mirror=False,rings=14)]
for i,(x,y,l) in enumerate([(.20,.455,.17),(.11,.465,.11),(-.16,.475,.20),(-.22,.44,.12)]): TT.append(Shape(lambda p,x=x,y=y,l=l:U(cap(p,(x,y,.26),(x,y+.012,.26-l),.020,.013),sph(p,(x,y+.012,.26-l),.025),.012),goo,.0,(x,y,.26-l/2),(.05,.05,l/2+.05)))
QT={'TBody':PT(TB,(-.86,-.46,-.01),(.86,.46,1.30),.0074,13500,1.15,.016,aow=.65,locks=TB),'THood':PT(TH,(-.86,-.86,-.20),(.86,.76,1.26),.0112,5200,1.2,.024,aow=.6,locks=TH),'TTank':PT(TT,(-.36,.12,-.52),(.36,.56,.54),.0085,2400,.85,.018,aow=.55,locks=TT)}
if __name__=='__main__': build_set(QT,'toxic',sys.argv,('hero_knight',),{'THood':1.241,'TTank':.973},('TBody',))
