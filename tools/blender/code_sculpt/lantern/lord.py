"""Feast Lord (Bone Feast's own prize, build 975): the host of the dead's feast. EBody = a grape velvet doublet with puffed, slashed sleeves
and breeches, a pleated ruff and a napkin with a knife and fork sewn on it, EHat = a velvet hood that carries the whole roast on a silver
dish, candles lit round it, ECape = a chequered tablecloth with a gold hem for a cape, EFork = a great knife and fork crossed on the back,
ERing = six dishes that circle the hero (LanternLooks.LIVE, move 5). Uses the feast hall's own roast and goblet (../feast/feast.py)."""
import os,sys; sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","feast"))
import feast as FE
from yule import *
WINE=velv('5A2CA8','1A0A3E',4.); WIND=velv('42207E','14082E',6.); GLD=metal('FFD868','A8641A',5.); SLV=metal('F2F4FA','8A8FA8',7.); BON=bonec('FFF2D6','C9A676',5.)
CREAM=lambda s=3.:(lambda p,N,A,cv:(np.clip(mix(rgb('CDB490'),rgb('FFF8E8'),sm(-.55,.6,N[:,2]*.5-N[:,1]*.3+.5*cv+.5*(fbm(p,9,s,3)-.5)))*(.95+.08*fbm(p,70,s,2))[:,None],0,1),G0(p)))
def bothways(c): return lambda p,N,A,cv:c(p,np.stack([N[:,0],-np.abs(N[:,1]),N[:,2]],-1),A,cv)      # as bright behind as in front: a run's camera sees the back
CRM=CREAM(); GOLL=rgb('F4BE48')
def grid(S_,nu,nv,th,cu=False):
    """a thin sheet as a closed low mesh. S_(u,v)->(n,3); cu: u runs all the way round"""
    u=np.arange(nu)/(nu if cu else nu-1); v=np.linspace(0,1,nv); G=np.stack(np.meshgrid(u,v,indexing='ij'),-1).reshape(-1,2).astype(np.float32); P=S_(G[:,0],G[:,1]); e=1e-3
    n=np.cross(S_(G[:,0]+e,G[:,1])-S_(G[:,0]-e,G[:,1]),S_(G[:,0],G[:,1]+e)-S_(G[:,0],G[:,1]-e)); n/=np.maximum(ln(n)[:,None],1e-9); a,b=P+n*th,P-n*th; m=len(P); t=[]; ix=lambda i,j:(i%nu)*nv+j
    for i in range(nu if cu else nu-1):
        for j in range(nv-1): q=(ix(i,j),ix(i+1,j),ix(i+1,j+1),ix(i,j+1)); t+=[(q[0],q[1],q[2]),(q[0],q[2],q[3]),(m+q[0],m+q[2],m+q[1]),(m+q[0],m+q[3],m+q[2])]
        for j,s in ((0,1),(nv-1,-1)): q=(ix(i,j),ix(i+1,j)); t+=[(q[0],m+q[0],m+q[1])[::s],(q[0],m+q[1],q[1])[::s]]
    if not cu:
        for i,s in ((0,-1),(nu-1,1)):
            for j in range(nv-1): q=(ix(i,j),ix(i,j+1)); t+=[(q[0],m+q[0],m+q[1])[::s],(q[0],m+q[1],q[1])[::s]]
    return np.concatenate([a,b]).astype(np.float32),np.array(t,np.int32)
def lowed(s,m): s.low=fixn(m,s.f); return s
# ---- the clothes
def pan(a,n): x=a*n/(2*PI)+20; return np.abs(x-np.floor(x)-.5)*2            # 0 in a slash's middle .. 1 in a pane's
def slash(base,n,ax,w=.40):
    def c(p,N,A,cv): f=pan(ax(p),n); k=mix(CRM(p,N,A,cv)[0],base(p,N,A,cv)[0],sm(w-.04,w+.04,f)); return mix(k,GOLL,sm(.13,.07,np.abs(f-w-.12))*.95),G0(p)
    return c
aarm=lambda p:axis(mir(p),SH,EL)[2]; aleg=lambda p:axis(mir(p),*LS)[2]
def puff(p): return ell(mir(p),(.306,0,1.004),(.176,.178,.150),RA)-.016*sm(.35,.55,pan(aarm(p),9))
def breech(p): return ell(mir(p),(.166,.0,.425),(.172,.190,.158))-.016*sm(.35,.55,pan(aleg(p),10))
def dia(p): a=np.arctan2(p[:,0],-p[:,1])*.26; z=p[:,2]; u,v=(a+z*.8)/.085,(a-z*.8)/.085; return np.minimum(np.abs(u-np.round(u)),np.abs(v-np.round(v)))
def dbl(p): return tor(p)-.022-.012*sm(.0,.35,dia(p))
def dbl_c(p,N,A,cv): k,_=WINE(p,N,A,cv); return mix(k,GOLL,sm(.085,.045,dia(p))*.9),G0(p)
def pep(p): a=np.arctan2(p[:,0],-p[:,1]); r=np.sqrt(p[:,0]**2+(p[:,1]*1.10)**2); lo=.455+.040*np.abs(np.sin(a*5)); return np.maximum(np.abs(r-(.262+.42*(.64-p[:,2])+.012*np.sin(a*20)))-.016,np.maximum(p[:,2]-.65,lo-p[:,2]))*.78
def pep_c(p,N,A,cv): a=np.arctan2(p[:,0],-p[:,1]); e=p[:,2]-.455-.040*np.abs(np.sin(a*5)); k,_=WIND(p,N,A,cv); return mix(k,GOLL,sm(.036,.026,e)),G0(p)
# the ruff, pleated all round
RFN=22
def rfz(r,a): return 1.196-.16*(r-.17)+.036*sm(.17,.36,r)*np.cos(a*RFN)
def ruff(p): r,a=ang(p,1.06); return np.maximum(np.abs(p[:,2]-rfz(r,a))-.013,np.maximum(r-.440,.165-r))*.52
def ruff_c(p,N,A,cv): r,a=ang(p,1.06); k,_=CRM(p,N,A,cv); k=k*(.78+.30*(.5+.5*np.cos(a*RFN)*np.sign(N[:,2]+1e-6)))[:,None]; return mix(np.minimum(k,1),GOLL,sm(.414,.424,r)),G0(p)
def rfS(u,v): a=u*2*PI; r=.168+.270*v; return np.stack([r*np.sin(a),-r*np.cos(a)/1.06,rfz(r,a)],-1)
RUFF=lowed(P_(Part(ruff,ruff_c,w1('chest')),w1('chest')),grid(rfS,RFN*4,3,.013,True))
# the napkin
def bw(z): return np.interp(z,[.70,.78,.95,1.06,1.14],[.150,.185,.190,.140,.085])
def seg2(q,a,b,w): a,b=np.array(a,np.float32),np.array(b,np.float32); t=np.clip(((q-a)@(b-a))/((b-a)@(b-a)),0,1); return ln(q-a-t[:,None]*(b-a))-w
def bed(p): x,z=p[:,0],p[:,2]; return np.maximum(np.maximum((np.abs(x)-bw(z))*.93,z-1.13),.715-.022*np.abs(np.cos(x*42))-z)
def bib(p): return np.maximum(np.maximum(np.abs(tor(p)-.056)-.012,bed(p)),p[:,1]+.03)*.9
def bib_c(p,N,A,cv):
    k,_=CRM(p,N,A,cv); q=p[:,[0,2]]-np.array([0,.905],np.float32); e=-bed(p); ch=(np.floor(p[:,0]/.026+40)+np.floor(p[:,2]/.026))%2; k=mix(k,mix(rgb('C8283C'),rgb('F0A0A0'),ch),sm(.040,.034,e))
    kn=np.minimum(seg2(q,(-.095,-.115),(.030,.030),.012),seg2(q,(.030,.030),(.100,.110),.021)); fk=seg2(q,(.095,-.115),(-.045,.045),.012)
    for o in (-.028,0,.028): fk=np.minimum(fk,seg2(q,(-.045+o*.72,.045+o*.72),(-.100+o*.72,.108+o*.72),.0075))
    fk=np.minimum(fk,seg2(q,(-.067,.023),(-.023,.067),.009)); return mix(k,rgb('B8761C'),sm(.004,-.003,np.minimum(kn,fk))),G0(p)
def cuffl(p): s,r,a=axis(mir(p),EL,WR); return np.sqrt(((r-.100-.05*(s-.15)*2)*.9)**2+((s-.195)*.7)**2)-.030-.014*np.cos(a*13)
def bow(c,k,wt):
    o=[]; c=V(*c)
    for sg in (1,-1): o.append(P_(lk([tuple(c),tuple(c+V(sg*.045,-.02,.030)*k),tuple(c+V(sg*.095,-.015,.012)*k),tuple(c+V(sg*.075,-.005,-.030)*k)],.030*k,.016*k,[(0,'8A4A10'),(.4,'FFC84A'),(1.,'FFF0A8')],30.+sg,False,(0,-.5,1.)),wt))
    return o
EB=[Part(dbl,dbl_c,apr),Part(pep,pep_c,skirt),Part(lambda p:arms(p)-.006-fe(p),CREAM(5.),ARM),Part(puff,slash(WINE,9,aarm),ARM),Part(lambda p:legs(p)+.002-fk(p),lambda p,N,A,cv:(lambda s,r,a,k:(mix(k,rgb('5A2CA8'),sm(.30,.36,np.abs(np.modf(s/.085+20)[0]-.5))*.85),G0(p)))(*axis(mir(p),*LS),CRM(p,N,A,cv)[0]),leg_wt),
 Part(breech,slash(WIND,10,aleg),leg_wt),Part(lambda p:(lambda s,r,a:np.sqrt(((r-.128)*.9)**2+((s-.275)*.8)**2)-.022)(*axis(mir(p),*LS)),GLD,SHIN),
 Part(lambda p:(lambda s,r,a:np.sqrt(((r-.108)*.9)**2+((s-.215)*.8)**2)-.024)(*axis(mir(p),SH,EL)),GLD,ARM),Part(lambda p:cuffl(p)*.75,CRM,FORE),Part(mitt,LTR,HAND),
 Part(lambda p:wboot(p,.006),lambda p,N,A,cv:(lambda k:(mix(k,rgb('1E0F06'),sm(.034,.026,p[:,2])),G0(p)))(hide('6A2A3A','200A14',3.,9.)(p,N,A,cv)[0]),FOOT),
 Part(lambda p:(lambda q:np.sqrt((ln((q[:,:2]-V(.171,.012)))-.118)**2+((p[:,2]-.225)*.72)**2)-.030)(mir(p))*.85,GLD,SHIN),
 Part(lambda p:box(mir(p),(.171,-.190,.135),(.052,.014,.040),.012,rot(-.5,0,0)),GLD,FOOT,0.,(0,-.19,.135),(.24,.05,.07)),
 RUFF,Part(bib,bib_c,torso),
 Part(lambda p:np.maximum(np.abs(np.sqrt(p[:,0]**2+(p[:,1]*1.13)**2)-.292)-.017,np.abs(p[:,2]-.655)-.036)*.9-.004,LTR,w1('hips'))]
EB+=[cylR((0,-.285,.655),.088,.018,frame_z((0,-1,0),(0,0,1)),GLD,w1('hips'),.012,False),sk_((0,-.322,.660),.058,w1('hips'))]
EB+=[orb((0,-.268+.012*0,z),.0,GLD) for z in ()]+bow((.185,-.150,.300),1.,SHIN)+bow((-.185,-.150,.300),1.,SHIN)
# ================================================================ the hat: a hood, the dish, the roast, the candles
def hdv(p): return opening(p,hdome(p)-.004,.400,.330)
def hdv_c(p,N,A,cv):
    k,_=bothways(WINE)(p,N,A,cv); a=np.arctan2(p[:,0],p[:,1]-.05); z=p[:,2]; u,v=(a*.5+z)/.17,(a*.5-z)/.17; e=np.minimum(np.abs(u-np.round(u)),np.abs(v-np.round(v))); k=mix(k,GOLL,sm(.050,.026,e)*(p[:,1]>-.30)*(z>-.02)); k=mix(k,GOLL,sm(.050,.040,z+.05)); return mix(k,rgb('2A0616'),inside(p)),G0(p)
FR_=[]
for t in np.linspace(0,1,29)[:-1]:      # the gold cord round the face
    a=t*2*PI; x,z=.405*np.sign(np.sin(a))*abs(np.sin(a))**.62,.325-.345*np.sign(np.cos(a))*abs(np.cos(a))**.62
    if z<-.015: z=-.015
    y=.05-.585*np.sqrt(max(1-(x/.580)**2-((z-.46)/.605)**2,.02)); FR_.append((x,y-.012,z))
def cord(p,N,A,cv,u): return mix(rgb('8A4A10'),rgb('FFE08A'),sm(.2,.75,.5+.5*np.sin(u*150)+.35*N[:,2]-.2*N[:,1])),G0(p)
EH=[Shape(hdv,hdv_c),rhorn(FR_+[FR_[0]],.040,.040,cord,0,0,False,1,1.,6,1)]
RP=rot(.07,0,0); PC=V(0,.045,1.040); RP=RP.astype(np.float32)
def at(x,y,z): return tuple(PC+RP@V(x,y,z))
def dsh(p): q=(p-PC)@RP; r=np.hypot(q[:,0],q[:,1]); return np.maximum(np.maximum(np.abs(q[:,2]-.030-.085*sm(.46,.70,r))-.018,r-.70),-9)*.8
def dsh_c(p,N,A,cv): q=(p-PC)@RP; r=np.hypot(q[:,0],q[:,1]); a=np.arctan2(q[:,0],q[:,1]); k,g=SLV(p,N,A,cv); k=mix(k,GOLL,sm(.655,.668,r)); return mix(k,rgb('6C7290'),sm(.012,.005,np.abs(r-.60+.018*np.abs(np.sin(a*12))))*.8),g
dl=lathe_mesh([(0,.012),(.46,.012),(.58,.055),(.70,.097),(.70,.133),(.58,.092),(.46,.048),(0,.048)],28); EH.append(lowed(Shape(dsh,dsh_c,0.,tuple(PC+V(0,0,.06)),(.72,.72,.16)),(dl[0]@RP.T+PC,dl[1])))
EH+=[Shape(lambda p:cap(p,(0,.05,.98),at(0,0,.03),.30,.20),GLD,0.,(0,.05,1.01),(.32,.32,.12))]
def bird_c(p,N,A,cv):
    """glazed skin: gold on top, deep brown where it turns under"""
    t=N[:,2]*.62-N[:,1]*.10+.30*(fbm(p,5,3,3)-.5)*2; k=ramp([(-.55,'6A220A'),(-.05,'C05A12'),(.40,'F29A30'),(.80,'FFCE6A')],t); k=mix(k,rgb('A8480E'),.45*sm(.58,.80,fbm(p,9,8,3))); return k,k*.05
K_=1.42; BC=at(0,-.035,-.030)
EH+=placed([Shape(FE.bird,bird_c,0.,(0,.03,.27),(.36,.40,.26))],BC,RP,K_)
def drum(p): q=mir(p); return un([cap(q,(.27,.28,.27),(.335,.43,.34),.034,.030),sph(q,(.318,.465,.345),.046),sph(q,(.372,.44,.355),.046)],.02)
EH+=placed([Shape(drum,BON,0.,(0,.38,.31),(.44,.18,.13)),Shape(lambda p:(lambda s,r,a:np.sqrt(((r-.046)*.9)**2+((s-.02)*.6)**2)-.020-.008*np.cos(a*9))(*axis(mir(p),(.285,.315,.285),(.335,.43,.34)))*.7,CRM,0.,(0,.33,.29),(.40,.10,.10))],BC,RP,K_)
GRN=[(0,'174A1C'),(.45,'4CB03A'),(1.,'D4F28A')]
for i in range(15):          # lettuce round it
    a=2*PI*(i+.5)/15; d=V(np.sin(a),np.cos(a),0); s_=V(np.cos(a),-np.sin(a),0); j=.02*((i*7)%3-1); EH.append(leaflet(lk([at(*(d*.36+V(0,0,.05))),at(*(d*.47+V(0,0,.115+j))),at(*(d*.57+V(0,0,.110))),at(*(d*(.655+j)+V(0,0,.150+j)))],.105,.030,GRN,90.+i,False,tuple(s_)),'EAFFB0',0.,7.))
def apple(p,N,A,cv): k=mix(rgb('8E0F1E'),rgb('FF4A36'),sm(-.4,.8,N[:,2]*.7-N[:,1]*.3+.4*(fbm(p,9,4,2)-.5))); return mix(k,rgb('FFE0C0'),sm(.86,.96,N[:,2]*.8-N[:,1]*.5)),G0(p)
def grape(p,N,A,cv): k=mix(rgb('3A1060'),rgb('A04AE0'),sm(-.4,.8,N[:,2]*.7-N[:,1]*.3)); return mix(k,rgb('F4DCFF'),sm(.80,.92,N[:,2]*.8-N[:,1]*.5)),G0(p)
EH+=[orb(at(np.sin(a)*.50,np.cos(a)*.50,.135),.078,apple,None,10) for a in (.55,1.65,2.55,3.75,4.70,5.85)]
rs=np.random.RandomState(5)
for sx,y0 in ((1,-.36),(-1,.10)):     # grapes over the rim
    for i in range(13): t=i/12.; w=.095*(1-.75*t); a=i*2.4; EH.append(orb(at(sx*(.615+.05*t+w*np.cos(a)*.7),y0+w*np.sin(a),.150-.36*t),.052-.010*t,grape,None,7))
    EH.append(leaflet(lk([at(sx*.55,y0,.15),at(sx*.62,y0-.07,.205),at(sx*.70,y0-.10,.17)],.075,.022,GRN,130.+sx,False,(0,.8,.6)),'EAFFB0'))
WAX=lambda p,N,A,cv:(lambda k,h:(mix(k,rgb('FFD890'),h*.7),rgb('FF9A3A')*(h*.45)[:,None]))(CREAM(8.)(p,N,A,cv)[0],sm(.12,.26,((p-PC)@RP)[:,2]))
for i,a in enumerate((.0,.30*PI,.62*PI,1.38*PI,1.70*PI)):
    c=V(np.sin(a+PI*.0)*.625,np.cos(a)*.625,.0); h=.27+.05*(i%2); m=lathe_mesh([(0,.09),(.088,.09),(.088,.125),(.050,.135),(.050,h-.012),(.036,h),(0,h)],9); f=lambda p,c=c,h=h:(lambda q:U(cyl(q,(0,0,.108),.086,.017,.008),cyl(q,(0,0,.11+(h-.11)/2),.049,(h-.11)/2,.010)))((p-PC)@RP-c)
    EH.append(lowed(Shape(f,lambda p,N,A,cv,c=c:(lambda r,z,k:(mix(k[0],GLD(p,N,A,cv)[0],np.maximum(sm(.054,.060,r),sm(.134,.126,z))),k[1]))(ln((((p-PC)@RP)-c)[:,:2]),((p-PC)@RP)[:,2],WAX(p,N,A,cv)),0.,at(c[0],c[1],h/2+.05),(.12,.12,.17)),((m[0]+c)@RP.T+PC,m[1])))
    b=c+V(0,0,h); EH.append(flame([at(*(b+V(0,0,-.015))),at(*(b+V(0,0,.075))),at(*(b+V(.012,.0,.200)))],.056,.056,C('FFF0B0','FF9A2A',7,1,1.),0.,5))
# ================================================================ the cape: a chequered tablecloth
CT,CB=.150,-.86
def cw(t): return .290+.410*t
def cy(x,t): return .235+.150*t**.8+.040*sm(0,.45,t)*np.cos(x*17+t*1.6)-.10*(x/.55)**2*(1-.3*t)
def clo(x,t=None): return CB+.050*np.abs(np.cos(x*13.5))
def capef(p): x,y,z=p[:,0],p[:,1],p[:,2]; t=np.clip((CT-z)/(CT-CB),0,1); return np.maximum(np.abs(y-cy(x,t))-.013,np.maximum((np.abs(x)-cw(t))*.95,np.maximum(z-CT,clo(x)-z)))*.80
def cape_c(p,N,A,cv):
    x,z=p[:,0],p[:,2]; t=np.clip((CT-z)/(CT-CB),0,1); u=x/cw(t)*5.0; v=(CT-z)/.112; a,b=np.abs(np.floor(u+20)%2),np.floor(v+20)%2; soft=.90+.14*fbm(p*V(1,.4,1),42,2,2); K=np.stack([rgb('FFF6E4'),rgb('E8707A'),rgb('B8142E')]); k=K[(a+b).astype(int)]*soft[:,None]
    k=k*(.80+.24*(.5+.5*np.cos(x*17+t*1.6)*np.sign(N[:,1])))[:,None]; e=np.minimum((cw(t)-np.abs(x)),z-clo(x)); k=mix(k,rgb('9A1028'),sm(.092,.084,e)); k=mix(k,GOLL,sm(.052,.044,e)); return np.minimum(k,1),G0(p)
def cpS(u,v):
    t=v; x=(u*2-1)*cw(t); z0=clo(x); z=CT+(CB-CT)*t; z=np.maximum(z,z0) if False else CT+(z0-CT)*v; t=np.clip((CT-z)/(CT-CB),0,1); x=(u*2-1)*cw(t); return np.stack([x,cy(x,t),z],-1)
EC=[lowed(Shape(capef,cape_c),grid(cpS,31,10,.013))]
EC+=[orb((sx*.245,.150,.135),.060,GLD,None,9) for sx in (-1,1)]+[rhorn([(-.245,.165,.14),(-.12,.235,.125),(0,.255,.12),(.12,.235,.125),(.245,.165,.14)],.028,.028,cord,0,0,False,3,1.,6,2)]
for i in range(9): x=(i-4)/4.*.66; z=float(clo(np.array([x*.98]))[0]); EC.append(orb((x*.98,float(cy(np.array([x*.98]),np.array([1.]))[0]),z-.022),.030,GLD,None,7))
# ================================================================ the great knife and fork
def ut(sx,P,col,th,L0=.0):
    """a flat piece of cutlery along the line from low on one side to high on the other"""
    a=V(-sx*.76,.430,-.60); b=V(sx*1.02,.440,.80); d=(b-a)/np.linalg.norm(b-a); z_=V(0,1,0); z_=z_-d*(z_@d); z_/=np.linalg.norm(z_); R=np.stack([np.cross(d,z_),d,z_],-1).astype(np.float32); return slab(P,tuple(a+z_*(.022*sx)),R,th,col,rd=.012,puff=.12)
HAN=[(-.040,0),(.040,0),(.058,.05),(.052,.12),(.034,.30),(.040,.52),(-.040,.52),(-.034,.30),(-.052,.12),(-.058,.05)]
FER=[(-.054,.50),(.054,.50),(.062,.545),(.054,.60),(.036,.63),(-.036,.63),(-.054,.60),(-.062,.545)]
KNI=[(-.045,.62),(.045,.62),(.105,.70),(.112,1.50),(.090,1.70),(.030,1.86),(-.045,1.95),(-.045,.90)]
def tines(): 
    o=[(-.034,.62),(.034,.62),(.036,1.10),(.080,1.20),(.158,1.30),(.166,1.44),(.158,1.80),(.140,1.92),(.118,1.80),(.106,1.50),(.066,1.47),(.056,1.80),(.038,1.94)]
    r=o[2:]; pts=o[1:2]+r+[(.018,1.80),(.012,1.50)]; return pts+[(-x,y) for x,y in pts[::-1]]
BLD=lambda p,N,A,cv:(lambda k:(mix(k,rgb('FFFFFF'),.6*sm(.2,.8,cv)),k*.04))(SLV(p,N,A,cv)[0])
EF=[ut(1,KNI,bothways(BLD),.012),ut(-1,tines(),bothways(metal('FFE080','B87420',4.)),.016)]
for sx in (1,-1): EF+=[ut(sx,HAN,BON,.024),ut(sx,FER,bothways(GLD),.030)]
# ================================================================ the dishes that circle the hero (their own middle at 0,0,0; the hero's back is +y)
ER=[]; RR=.98
def put(i,sh,k,z=0.,R=None):
    a=2*PI*i/6; c=(np.sin(a)*RR,-np.cos(a)*RR,-.30+z); Rz=rot(0,0,a); ER.extend(placed(sh,c,(Rz if R is None else Rz@R).astype(np.float32),k))
gb=lathe_mesh([(0,0),(.090,0),(.090,.028),(.028,.045),(.024,.115),(.070,.150),(.092,.200),(.088,.275),(.070,.275),(.066,.240),(0,.238)],10)
WNE=C('E02858','8E1430',6,2,.35)
put(0,[lowed(Shape(FE.cup,GLD,0.,(0,0,.14),(.10,.10,.15)),(lambda m:(m[0],m[1]))(gb)),Shape(lambda p:cyl(p,(0,0,.240),.068,.010,.004),WNE,0.,(0,0,.24),(.08,.08,.02))],1.25,-.16)
def leg(p): return U(U(ell(p,(0,0,.17),(.105,.100,.125)),cap(p,(0,0,.08),(0,0,-.02),.050,.036),.05),ell(p,(0,0,.24),(.080,.080,.070)),.03)
put(1,[Shape(leg,bird_c,0.,(0,0,.13),(.13,.13,.20)),Shape(lambda p:un([cap(p,(0,0,.0),(0,0,-.13),.024),sph(p,(.028,0,-.145),.034),sph(p,(-.028,0,-.145),.034)],.01),BON,0.,(0,0,-.09),(.08,.05,.11))],1.15,.02,rot(0,.75,0))
cu=lathe_mesh([(0,0),(.085,0),(.115,.110),(.128,.150),(.112,.200),(.070,.245),(0,.275)],11)
put(2,[lowed(Shape(lambda p:(lambda r:U(np.maximum(np.maximum(r-.085-.27*p[:,2]-.004*np.cos(np.arctan2(p[:,0],p[:,1])*16),p[:,2]-.115),-p[:,2])*.9,ell(p,(0,0,.150),(.130,.130,.120))-.008*np.sin(np.arctan2(p[:,0],p[:,1])+p[:,2]*46),.01))(np.hypot(p[:,0],p[:,1])),lambda p,N,A,cv:(mix(mix(rgb('8E1430'),rgb('F0C060'),(np.floor(np.arctan2(p[:,0],p[:,1])*8/PI)%2)),mix(rgb('F0B8C8'),rgb('FFF6F0'),sm(-.5,.7,np.sin(np.arctan2(p[:,0],p[:,1])+p[:,2]*46)*.5+N[:,2]*.6)),sm(.105,.115,p[:,2])),G0(p)),0.,(0,0,.14),(.15,.15,.16)),cu),orb((0,0,.300),.044,apple,None,8)],1.15,-.13)
put(3,[Shape(FE.cup,GLD,0.,(0,0,.14),(.10,.10,.15))][:0]+[Shape(lambda p:cyl(p,(0,0,.018),.120,.014,.008),GLD,0.,(0,0,.02),(.14,.14,.03)),Shape(lambda p:cyl(p,(0,0,.13),.050,.105,.010),lambda p,N,A,cv:(lambda k,h:(mix(k,rgb('FFD890'),h*.7),rgb('FF9A3A')*(h*.5)[:,None]))(CRM(p,N,A,cv)[0],sm(.10,.23,p[:,2])),0.,(0,0,.13),(.07,.07,.13)),flame([(0,0,.220),(0,0,.310),(.012,0,.420)],.052,.052,C('FFF0B0','FF9A2A',7,1,1.),0.,5)],1.15,-.16)
WT=[(0,.10),(-.135,-.14),(-.07,-.165),(0,-.173),(.07,-.165),(.135,-.14)]
def chs(p,N,A,cv): k=mix(rgb('E89A1E'),rgb('FFD65A'),sm(.3,.7,fbm(p,7,3)+.2*N[:,2])); h=fbm(p,14,8,2); k=mix(k,rgb('B8740E'),sm(.66,.71,h)); return mix(k,rgb('C2371E'),sm(-.112,-.124,p[:,1])),G0(p)
put(4,[slab(WT,(0,0,.075),np.eye(3,dtype=np.float32),.075,chs,rd=.010)],1.35,-.10,rot(.35,0,.6))
put(5,[orb((0,0,.10),.120,apple,None,11),leaflet(lk([(0,0,.20),(.05,-.01,.26),(.12,-.02,.27)],.045,.016,GRN,150.,False,(0,1,.2)),'EAFFB0'),rhorn([(0,0,.18),(.0,0,.24),(-.02,0,.29)],.014,.011,lambda p,N,A,cv,u:(rgb('6A3C18')*(.7+.5*sm(-.4,.8,N[:,2]))[:,None],G0(p)),0,0,False,2,1.,5,1)],1.15,-.10)
QE={'EBody':PT(EB,(-.88,-.46,-.01),(.88,.50,1.40),.0074,11000,1.2,.016,aow=.6,locks=EB),'EHat':PT(EH,(-.86,-.80,-.10),(.86,.90,1.86),.0112,2600,1.35,.024,aow=.6,locks=EH),
 'ECape':PT(EC,(-.80,.02,-.96),(.80,.56,.24),.0095,300,1.0,.034,aow=.55,locks=EC),'EFork':PT(EF,(-1.14,.30,-.76),(1.14,.60,.96),.0095,200,1.,.02,aow=.5,locks=EF),'ERing':PT(ER,(-1.20,-1.20,-.60),(1.20,1.20,.32),.0085,900,1.,.014,aow=.6,locks=ER)}
if __name__=='__main__': build_set(QE,'lord',sys.argv,('hero_knight',),{'EHat':1.241,'ECape':.973,'EFork':.973,'ERing':.973},('EBody',))
