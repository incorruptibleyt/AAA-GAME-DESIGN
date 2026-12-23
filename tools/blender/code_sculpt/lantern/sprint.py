"""Crystal Sprint (Race): made of speed. VBody = a midnight runner's suit with light running through it and wings of crystal at the
ankles, VHelm = a long swept-back helmet with a blade of light over the brow, VFin = a core on the back that leaves ribbons of light."""
from cloth import *
from shade import FLK
NVY=gloss('244E94','0A1430',2.,'9CD8FF',.40); NVD=gloss('16305E','070C1E',5.,'7CC0FF',.35); ICE_='E8FBFF'; CY='35E6FF'
PLT=gloss('F2FBFF','7FA6D6',3.,'FFFFFF',.4)
def crys(s=0.,g=.45):
    """clear ice-blue crystal: pale at the cut edges, deep at the root"""
    def c(p,N,A,cv): F=np.round(N*2.)/2.; a=.5+.5*np.sin(5*F[:,0]+4*F[:,2]+3*F[:,1]+s); k=mix(rgb('0A6CF0'),rgb('5CEEFF'),a); k=mix(k,rgb('F0FFFF'),.55*sm(.25,.65,cv)); return k,k*g
    return c
def lines(base,F,w=.0085,g=.95,c1=CY):
    """bands of light where F(p) is near 0, with a soft glow beside them"""
    def c(p,N,A,cv): k,e=base(p,N,A,cv); d=np.abs(F(p)); m=sm(w+.004,w-.002,d); h=np.exp(-(d/(w*2.6))**2)*.45*(1-m); co=mix(rgb(c1),rgb('FFFFFF'),.55*sm(w*.55,.0,d)); k=mix(k,co,m); k=mix(k,rgb(c1),h*.6); return k,e+co*(m*g)[:,None]+rgb(c1)*(h*.55)[:,None]
    return c
fe,fk=folds(SH,HD,.25,.004),folds((.150,0,.56),(.170,0,.0),.27,.004,60.,.07)
def armL(p): s,r,a=axis(mir(p),*AS); return np.minimum(np.abs(a-1.45)*.09,np.abs(s-.215-.05*np.cos(a-1.45)))
def legL(p): q=mir(p); a=np.arctan2(q[:,0]-.165,-q[:,1]); return np.minimum(np.abs(a-1.55-.9*(p[:,2]-.45))*.11,np.abs(np.abs(p[:,2]-.455-.055*np.cos(a))-.0)+9*(p[:,1]>.05))
def torL(p):      # three arrows down the chest, a line down each side, an arrow up the back
    q=mir(p); a=np.arctan2(q[:,0],-p[:,1]); f=p[:,1]<0; d=np.abs(a-1.62)*.21
    for z0,w in ((1.045,.165),(.965,.125),(.895,.085)): d=np.where(f,np.minimum(d,(np.abs(p[:,2]-z0-.62*q[:,0]+.045)+9*(q[:,0]>w))*.75),d)
    return np.where(f,d,np.minimum(d,np.abs(p[:,2]-.95+.8*q[:,0]-.05)*.75+9*(q[:,0]>.15)))
def lplate(p): d=U(ell(mir(p),(.171,-.030,.270),(.112,.118,.150)),ell(mir(p),(.171,-.100,.375),(.070,.050,.070)),.03); return np.maximum(np.maximum(d,p[:,1]-.045),-(p[:,2]-.145))
def shoe(p): q=mir(p); d=U(wboot(p,.004),ell(q,(.174,-.125,.055),(.098,.140,.060)),.03); d=U(d,ell(q,(.171,.105,.060),(.060,.080,.050),rot(-.35,0,0)),.02); return np.maximum(d,-p[:,2]+.004)
def shoe_c(p,N,A,cv): k,g=lines(NVY,lambda p:np.where(p[:,2]<.20,np.abs(p[:,2]-.040-.10*np.clip(p[:,1]+.02,0,1)),9.),.010)(p,N,A,cv); w,_=PLT(p,N,A,cv); q=mir(p); m=sm(.012,.0,ell(q,(.174,-.190,.060),(.092,.095,.075)))*(p[:,2]>.056); return mix(k,w,m),g*(1-m)[:,None]
RW=frame_of(EL,WR)
VB=[Part(lambda p:arms(p)-.002-fe(p),lines(NVY,armL),ARM),Part(lambda p:legs(p)-.000-fk(p),lines(NVY,legL),leg_wt),Part(lambda p:tor(p)-.008,lines(NVY,torL,.0105),torso),
 Part(lambda p:np.maximum(np.abs(np.sqrt(p[:,0]**2+(p[:,1]*1.08)**2)-.172-.08*(p[:,2]-1.12))-.016,np.abs(p[:,2]-1.150-.045*(p[:,1]>0))-.050)*.9-.006,lines(NVD,lambda p:np.abs(p[:,2]-1.185)+9*(p[:,1]>.1)),w1('chest'),0.,(0,0,1.15),(.24,.22,.12)),
 Part(lambda p:np.maximum(np.maximum(ell(mir(p),(.302,-.0,1.045),(.128,.150,.108),rot(0,.42,0)),-(mir(p)[:,2]+.45*(mir(p)[:,0]-.302)-1.028)),-9.),lines(PLT,lambda p:np.abs(p[:,1]*1.-.0)),shoulder,0.,(0,0,1.05),(.46,.18,.15)),
 Part(lambda p:np.maximum(np.abs(np.sqrt(p[:,0]**2+(p[:,1]*1.12)**2)-.245)-.020,np.abs(p[:,2]-.655-.05*(np.abs(p[:,0])-.1))-.028)*.9-.004,PLT,w1('hips')),
 Part(lambda p:gem(p,(0,-.248,.655),(.050,.036,.050),symm(fib(26,1.1))),crys(1.,.6),w1('hips'),0.,(0,-.248,.655),(.07,.05,.07)),
 Part(paw,NVD,HAND),Part(lambda p:(lambda s,r,a:np.maximum(np.abs(r-.094-.05*np.clip(.16-s,0,1))-.014,np.abs(s-.150)-.075+.03*np.cos(a-1.45)))(*axis(mir(p),EL,WR))*.9,lines(PLT,lambda p:np.abs(axis(mir(p),EL,WR)[0]-.150)),FORE,0.,(0,0,.82),(.64,.18,.2)),
 Part(lplate,lines(PLT,lambda p:np.abs(np.abs(mir(p)[:,0]-.171)-.030-.12*np.clip(p[:,2]-.2,0,1))+9*(p[:,2]>.40)),SHIN,0.,(0,-.05,.28),(.32,.17,.19)),Part(shoe,shoe_c,FOOT)]
W_=lambda a,b,r,s,wt,**k:P_(shard(a,b,r,crys(s,.55),s=s,flat=.38,tip=.62,up=(1,0,0),**k),wt)
for i,(o,e,r) in enumerate([((.262,.020,.185),(.420,.235,.480),.064),((.268,.045,.150),(.445,.300,.325),.056),((.262,.060,.115),(.425,.315,.190),.046)]): VB.append(W_(o,e,r,i*1.3,FOOT))
for i,(a_,b_,r) in enumerate([(.62,(.10,.17,.17),.036),(.40,(.12,.15,.07),.030)]): o=V(*pt(EL,WR,a_))+V(.05,.04,.04); VB.append(W_(tuple(o),tuple(o+V(*b_)),r,2.+i,FORE))
# ================================================================ the helmet: a drop of water at full speed
def vd(p): return U(ell(p,(0,.05,.46),(.585,.600,.605)),ell(p,(0,.52,.60),(.300,.520,.270),rot(.30,0,0)),.22)
def vh(p): q=mir(p); d=U(vd(p),ell(q,(.50,-.06,.32),(.115,.260,.210),rot(-.25,0,0)),.05); d=d-.022*sm(.030,.0,q[:,0])*sm(-.45,-.1,p[:,1]); return opening(p,d,.405,.335)
def vh_f(p):      # white over the crown, midnight below a line that sweeps up towards the tail
    q=mir(p); return p[:,2]-(.70+.05*np.cos(p[:,1]*2.)-.10*p[:,1])-.55*sm(.0,.5,q[:,0])*(-.35)
def vh_c(p,N,A,cv):
    kw,_=PLT(p,N,A,cv); kn,_=NVY(p,N,A,cv); F=vh_f(p); m=sm(-.01,.01,F); k=mix(kn,kw,m); d=np.abs(F); L=sm(.024,.014,d); h=np.exp(-(d/.055)**2)*.5*(1-L); co=mix(rgb(CY),rgb('FFFFFF'),.5*sm(.012,0,d)); k=mix(k,co,L); k=mix(k,rgb(CY),h*.5*(1-m)); g=co*(L*.95)[:,None]+rgb(CY)*(h*.4*(1-m))[:,None]; i_=inside(p); return mix(k,rgb('0A1024'),i_),g*(1-i_)[:,None]
VH=[Shape(vh,vh_c)]
def blade(p):     # the light over the brow: a visor worn high, coming to a point
    q=mir(p); d=np.maximum(np.abs(ell(p,(0,.05,.46),(.632,.652,.650)))-.020,np.abs(p[:,2]-(.800+.16*q[:,0]-.22*q[:,0]**2))-(.088-.075*q[:,0])); return np.maximum(d,p[:,1]+.02)*.9
def blade_c(p,N,A,cv): q=mir(p); t=np.abs(p[:,2]-(.800+.16*q[:,0]-.22*q[:,0]**2))/(.088-.075*q[:,0]+1e-3); k=mix(rgb('E8FFFF'),rgb('18C8F4'),sm(.10,.75,t)); e=sm(.78,.90,t); k=mix(k,rgb('0C2450'),e); return k,k*(.85*(1-e))[:,None]
VH.append(Shape(blade,blade_c))
Z_=lambda a,b,r,s,m=True,up=(1,0,0),fl=.34: shard(a,b,r,crys(s,.50),s=s,mirror=m,flat=fl,tip=.66,root=.8,up=up)
VH+=[cut(slab([(-.30,.98),(.12,1.20),(.62,1.44),(1.10,1.60),(.90,1.34),(1.28,1.30),(1.00,1.12),(1.22,.98),(.80,.86),(.30,.90)],(0,0,0),np.stack([V(0,1,0),V(0,0,1),V(1,0,0)],-1),.030,None,False,.012),'F2FFFF','2FD4FF','0C5CE8',.020,.120,.55),
 Z_((.52,.02,.52),(.86,.86,.98),.120,.7),Z_((.54,.06,.36),(.88,.92,.56),.100,1.9),Z_((.50,.08,.20),(.76,.78,.18),.080,2.8),
 cylR((.612,-.03,.345),.105,.034,frame_z((1,0,0),(0,0,1)),lines(PLT,lambda p:np.abs(np.hypot(p[:,1]+.03,p[:,2]-.345)-.062),.013))]
# ================================================================ the core and its ribbons
CO=V(0,.315,.055)
VF=[Shape(lambda p:np.maximum(ell(p,(0,.245,.045),(.205,.075,.180)),-9.),lines(PLT,lambda p:np.abs(np.hypot(p[:,0],p[:,2]-.055)-.125),.010),0.,(0,.245,.045),(.23,.09,.20)),Shape(lambda p:gem(p,tuple(CO),(.092,.055,.092),symm(fib(30,.7))),crys(.4,.8),0.,tuple(CO),(.11,.075,.11))]
for i,(x,z,dx,L,w) in enumerate([(.085,.10,.34,1.00,.062),(.075,.01,.17,1.18,.066)]):
    o=V(x,.300,z); P=[tuple(o),tuple(o+V(dx*.30,.20*L,.05-.05*i)),tuple(o+V(dx*.72,.40*L,-.16*L)),tuple(o+V(dx*.88,.50*L,-.42*L)),tuple(o+V(dx*1.12,.72*L,-.60*L))]
    VF.append(FLK(P,w,30.+i,tuple(o),L*1.05,True,(1,0,.1),th=.22,a='1B55F2',b=CY,c_='F2FFFF'))
QV={'VBody':PT(VB,(-.86,-.46,-.01),(.86,.46,1.30),.0074,12000,1.15,.016,aow=.6,locks=VB),'VHelm':PT(VH,(-1.0,-.80,-.20),(1.0,1.40,1.62),.0125,4600,1.2,.024,aow=.6,locks=VH),'VFin':PT(VF,(-.60,.12,-.78),(.60,1.24,.40),.0088,500,.95,.020,aow=.5,locks=VF)}
if __name__=='__main__': build_set(QV,'sprint',sys.argv,('hero_knight',),{'VHelm':1.241,'VFin':.973},('VBody',))
