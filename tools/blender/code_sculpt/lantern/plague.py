"""Plaguebone (Bazaar): a plague doctor. KBody = the long leather coat with bone ribs buckled over it and a raven's collar,
KHat = the wide hat over a bird-skull mask with a long beak, KBack = a cloak of raven feathers and a lantern on a crook."""
from suits import *
CO,CD='586E4C','18210F'; YL=('F4FF8A','B6C81A'); BNE=bonec('F7EBC4','A68A54',4.)
RV=[(0,'0A0F0C'),(.40,'1C3328'),(.75,'2F6B4E'),(.95,'8ED08A')]; RV2=[(0,'0A0C12'),(.45,'1B2A34'),(.8,'35586A'),(.95,'A8D4C8')]
def hide(h,h2,s=1.,sc=8.):
    A_,B_=rgb(h),rgb(h2)
    def c(p,N,A,cv): n=fbm(p,sc,s,3); k=mix(B_,A_,sm(.12,.85,N[:,2]*.35-N[:,1]*.25+n*.85)); k=mix(k,A_*1.35+.05,.55*sm(.3,.9,cv)); k=k*(1-.35*sm(.66,.74,fbm(p,22,s+5,2)))[:,None]; return k,G0(p)
    return c
LEA=hide(CO,CD,3.); LEB=hide('5A3E24','20140A',5.); LEG_=hide('2E3626','0C100A',7.); BRS=metal('D9B45A','5E4212',6.)
fe,fk=folds(SH,HD,.25,.007),folds((.150,0,.56),(.170,0,.0),.27,.007,60.,.07)
def leaflet(sh,vein=None,g=0.,n=9.,k_=1.6,vw=.010,sp=None):
    """draws a feather's or leaf's ribs on a lock: vein colour, light g; sp(v, x) paints more (v along 0..1, x across -1..1)"""
    pts,ws,w,t,S_,mr=sh.raw; c0=sh.col; L=np.concatenate([[0],np.cumsum(ln(pts[1:]-pts[:-1]))]); L/=L[-1]; m=len(pts)
    def c(p,N,A,cv):
        k,gl=c0(p,N,A,cv); q=mir(p) if mr else p; d=np.full(len(q),9.,np.float32); v=np.zeros(len(q),np.float32); x=v.copy()
        for i in range(m-1):
            a,b=pts[i],pts[i+1]; ab=b-a; s=np.clip(((q-a)@ab)/(ab@ab),0,1); r=q-a-s[:,None]*ab; e=ln(r); u=e<d; d=np.where(u,e,d); v=np.where(u,L[i]+(L[i+1]-L[i])*s,v); x=np.where(u,(r@S_),x)
        W=np.interp(v,L,ws); y=x/np.maximum(W,1e-3)
        if vein: mm=sm(vw,vw*.4,np.abs(x)); f=np.abs(np.modf(v*n-np.abs(y)*k_*.6+20)[0]-.5); mm=np.maximum(mm,.75*sm(.42,.47,f)*sm(1.,.75,np.abs(y))*sm(.04,.10,v)); k=mix(k,rgb(vein),mm); gl=gl+rgb(vein)*(mm*g)[:,None]
        if sp: k,gl=sp(v,y,k,gl)
        return k,gl
    sh.col=c; return sh
def coat(p):
    d=tor(p)-.010-fe(p)*0; d=U(d,np.maximum(np.abs(p[:,2]-1.10)-.05,ln(p[:,:2])-.21),.03); return d
def coat_c(p,N,A,cv):
    k,g=LEA(p,N,A,cv); k=mix(k,rgb('0E120A'),sm(.010,.005,np.abs(p[:,0]))*(p[:,1]<0)); return k,g
def ribs(p):
    q=mir(p); r=np.sqrt(p[:,0]**2+(p[:,1]*1.2)**2); a=np.arctan2(q[:,0],-p[:,1]); d=np.full(len(p),9.,np.float32)
    for z0,w in ((1.045,.020),(.965,.021),(.885,.020),(.805,.018)):
        z=z0+.030*np.sin(a*1.6)-.10*np.clip(a-1.1,0,2)*.5; R=.252-.03*np.clip((z0-1.0)*6,0,1); e=np.sqrt((r-R)**2+(p[:,2]-z)**2)-w*(1-.40*sm(.9,1.8,a)); e=np.maximum(e,(.10-a)*.25); e=np.maximum(e,(a-1.95)*.25); d=np.minimum(d,e)
    st=box(p,(0,-.232,.925),(.026,.020,.155),.014); return U(d*.9,st,.02)
def skirtf(p): 
    r=np.sqrt(p[:,0]**2+(p[:,1]*1.10)**2); a=np.arctan2(p[:,0],-p[:,1]); z=p[:,2]; gap=.10+.34*np.clip(.60-z,0,1); R=.246+.36*(.63-z)+.012*np.sin(a*9+z*4); e=np.maximum(z-.64,.175+.035*np.abs(np.sin(a*6.5+1))-z); e=np.maximum(e,(gap-np.abs(a))*.24); return np.maximum(np.abs(r-R)-.015,e)*.72
def skirt_c(p,N,A,cv):
    r=np.sqrt(p[:,0]**2+(p[:,1]*1.10)**2); a=np.arctan2(p[:,0],-p[:,1]); R=.246+.36*(.63-p[:,2])+.012*np.sin(a*9+p[:,2]*4); k,g=LEA(p,N,A,cv); inn=sm(.0,-.006,r-R); k=mix(k,rgb('C8D22E')*(.45+.5*fbm(p,9,3,2))[:,None],inn); e=np.minimum((np.abs(a)-.10-.34*np.clip(.60-p[:,2],0,1))*.24,9); k=mix(k,rgb('D9E04A'),sm(.022,.016,e)*(1-inn)); return k,g
def skullf(c,r,R=None):
    def f(p): q=loc(p,c,R)/r; d=U(ell(q,(0,0,.18),(.80,.86,.80)),box(q,(0,-.30,-.62),(.42,.44,.30),.12),.22); d=S(d,ell(mir(q),(.33,-.78,.10),(.24,.32,.26)),.05); d=S(d,ell(q,(0,-.85,-.24),(.10,.2,.14)),.03); return d*r
    return f
def skull_c(c,r,R=None,ey=None):
    def f(p,N,A,cv): q=loc(p,c,R)/r; k,g=BNE(p,N,A,cv); e=sm(.30,.20,ln((mir(q)-V(.33,-.62,.10))[:,[0,2]])*(1.))*(q[:,1]<-.20); k=mix(k,rgb('120E08'),e); t=(np.abs(np.modf(q[:,0]*5.5+20.5)[0]-.5)<.10)&(q[:,2]<-.62)&(q[:,1]<-.4); k=np.where(t[:,None],k*.35,k); g=g+(rgb(ey)*(sm(.13,.06,ln((mir(q)-V(.33,-.62,.10))[:,[0,2]]))*(q[:,1]<-.2))[:,None] if ey else 0); return (mix(k,rgb(ey),sm(.13,.06,ln((mir(q)-V(.33,-.62,.10))[:,[0,2]]))*(q[:,1]<-.2)) if ey else k),g
    return f
def sk_(c,r,wt,R=None,ey=None): return Part(skullf(c,r,R),skull_c(c,r,R,ey),wt,0.,c,(r*1.05,r*1.1,r*1.15))
KB=[Part(lambda p:arms(p)-.004-fe(p),LEA,ARM),Part(lambda p:legs(p)+.004-fk(p),LEG_,leg_wt),Part(coat,coat_c,torso),Part(skirtf,skirt_c,skirt),Part(ribs,BNE,torso),
 Part(lambda p:torus(p*V(1,1.16,1),(0,0,.655),.262,.026,None,2),LEB,w1('hips')),Part(lambda p:np.maximum(box(p,(0,-.262,.655),(.058,.020,.046),.010),-box(p,(0,-.28,.655),(.034,.03,.024),.005)),BRS,w1('hips'),0.,(0,-.26,.655),(.08,.04,.07)),
 Part(paw,LEB,HAND),Part(lambda p:(lambda s,r,a:np.maximum(np.abs(r-(.084+.20*np.clip(.215-s,0,1)))-.013,np.maximum(.075-s,s-.235)))(*axis(mir(p),EL,WR))*.8,LEB,FORE),Part(ring_(EL,WR,.62,.098,.012),BRS,FORE,0.,(0,0,.82),(.60,.18,.18)),
 Part(lambda p:wboot(p),lambda p,N,A,cv:(lambda k:(mix(k,rgb('0C0906'),sm(.034,.026,p[:,2])),G0(p)))(LEB(p,N,A,cv)[0]),FOOT),Part(lambda p:un([torus(mir(p)*V(1,1,.7),(.171,.012,z*.7),.106,.013,None,2) for z in (.165,.225)]),hide('2E1E10','0E0804',9.),SHIN,0.,(0,.01,.195),(.33,.16,.06)),
 Part(lambda p:un([box(mir(p),(.171,-.098,z),(.024,.012,.018),.005) for z in (.165,.225)]),BRS,SHIN,0.,(0,-.098,.195),(.22,.04,.06))]
# a lantern at the hip with a light in it, a string of small skulls across the belt
KB+=[Part(lambda p:cyl(p,(.265,-.115,.545),.052,.058,.014,None,2),glow(*YL,.85),w1('hips'),0.,(.265,-.115,.545),(.07,.07,.07)),Part(lambda p:un([cyl(p,(.265,-.115,.545+z),.060,.012,.005,None,2) for z in (-.062,.062)]+[cap(p,(.265+.054*np.cos(a),-.115+.054*np.sin(a),.49),(.265+.054*np.cos(a),-.115+.054*np.sin(a),.60),.008) for a in np.arange(5)*2*PI/5]+[torus(p,(.265,-.115,.632),.024,.007,None,1)]),BRS,w1('hips'),0.,(.265,-.115,.56),(.08,.08,.11))]
for x,y,z,r in ((-.235,-.165,.590,.046),(-.150,-.232,.570,.042)): KB.append(sk_((x,y,z),r,w1('hips'),rot(0,0,.0 if x>0 else -.6)))
KB+=[P_(rhorn([(-.20,-.20,.64),(-.235,-.185,.625),(-.235,-.170,.62)],.010,.010,lambda p,N,A,cv,u:LEB(p,N,A,cv),0,0,False,4),w1('hips'))]
# the raven's collar: two rings of feathers over the shoulders
def ringf(n,r,z,L,dz,w,st,seed,wt,out=.62,t=.026,sy=.86):
    o=[]
    for i in range(n):
        a=2*PI*(i+.5*(seed%2))/n; d=V(np.sin(a),-np.cos(a)*sy,0); l=L*(1.10 if i%2 else .92)*(1.+.12*abs(np.sin(a))); c=V(0,.0,z)+d*r; u=d*out-V(0,0,np.sqrt(1-out*out)); s=V(np.cos(a),np.sin(a),0)
        o.append(P_(leaflet(lk([tuple(c-d*.03),tuple(c+d*.10*l/.3+V(0,0,.02)),tuple(c+u*.62*l+V(0,0,.02)),tuple(c+u*l)],w,t,st if i%3 else RV2,seed*20.+i,False,tuple(s)),'0A100C',0.,11,1.6,.006),wt))
    return o
KB+=ringf(15,.170,1.120,.30,0,.072,RV,2,shoulder,.80)+ringf(13,.140,1.155,.20,0,.062,RV,3,w1('chest'),.90)
# ================================================================ the hat and the bird-skull mask
RH=rot(-.10,.05,0); HC=(0,.03,.80)
def hq(p): return loc(p,HC,RH)
def brimz(r,a): return .055*np.sin(a*2+.6)*sm(.45,.95,r)+.035*np.sin(a*3-1.)*sm(.5,.95,r)-.16*np.clip(r-.50,0,1)**1.3+.05*sm(.72,.95,r)*0
def hatf(p):
    q=hq(p); r=ln(q[:,:2]); a=np.arctan2(q[:,0],-q[:,1]); R=.90+.025*np.sin(a*5+1)-.09*sm(.10,.0,np.abs(np.modf(a/(2*PI)*3+.31)[0]-.5)*.6); br=np.maximum(np.abs(q[:,2]-brimz(r,a))-.022,r-R)*.8
    b=q.copy(); t=np.clip(q[:,2]/.62,0,1.3); b[:,1]-=.16*t*t; b[:,0]-=.05*t*t; rr=ln(b[:,:2]); cr=np.maximum(rr-(.555-.15*t+.02*np.sin(t*14)),q[:,2]-.56+.05*np.cos(rr*7))*.85; cr=np.maximum(cr,-q[:,2]-.10); d=U(br,cr-.02,.05); return S(d,ell(p,(0,.03,.42),(.500,.515,.50)),.02)
def hat_c(p,N,A,cv):
    q=hq(p); k,g=LEA(p,N,A,cv); t=np.clip(q[:,2]/.62,0,1.3); rr=ln(q[:,:2]-np.stack([.05*t*t,.16*t*t],-1)); band=sm(.105,.090,np.abs(q[:,2]-.105))*(rr<.60); k=mix(k,rgb('C9D43A')*(.6+.6*fbm(p*V(1,1,.3),14,3,2))[:,None],band); k=mix(k,rgb('2A3010'),sm(.018,.010,np.abs(np.abs(q[:,2]-.105)-.085))*(rr<.60)*.8)
    r=ln(q[:,:2]); a=np.arctan2(q[:,0],-q[:,1]); st=sm(.012,.006,np.abs(r-.84))*(np.modf(a*14+90)[0]>.45); k=mix(k,rgb('D9E04A'),st*.75); pz=sm(.085,.080,ln((q-V(.36,.62,-.07))[:,:2]*V(1,1.2)))*(rr>.60)*(q[:,2]<.06); k=mix(k,hide('7A5A30','3A2812',11.)(p,N,A,cv)[0],pz); ps=sm(.012,.006,np.abs(ln((q-V(.36,.62,-.07))[:,:2]*V(1,1.2))-.088))*(np.modf(np.arctan2(q[:,0]-.36,q[:,1]-.62)*3+30)[0]>.5)*(rr>.60)*(q[:,2]<.06); return mix(k,rgb('EADFB0'),ps),g
def cowl(p): return S(U(ell(p,(0,.06,.44),(.555,.565,.565)),ell(mir(p),(.480,-.07,.27),(.130,.190,.220)),.05),ell(p,(0,.02,.38),(.515,.520,.525)),.02)
BK=curve([(0,-.40,.40),(0,-.74,.44),(0,-1.02,.34),(0,-1.22,.10)],5); BR_K=np.interp(np.linspace(0,1,len(BK)),[0,.35,.7,1.],[.265,.200,.125,.018])
def bmask(p):
    q=mir(p); d=ell(q,(0,-.20,.45),(.490,.440,.430)); d=U(d,tube(q*V(1,1,1),BK,BR_K,.02),.10); d=U(d,ell(q,(.24,-.52,.66),(.17,.13,.10),rot(0,.30,-.2)),.06); d=S(d,cylm(q),.02)
    d=S(d,ell(q,(.075,-.92,.415),(.020,.080,.030),rot(-.35,0,0)),.01); d=S(d,ell(p,(0,.02,.38),(.455,.490,.440)),.02); return np.maximum(np.maximum(d,p[:,1]+.18),-(p[:,2]-.04))
LR=frame_z((.38,-.92,.05),(0,0,1)); LC=(.215,-.600,.520)
def cylm(q): return cyl(q,LC,.112,.10,.01,LR,2)
def bmask_c(p,N,A,cv):
    k,g=BNE(p,N,A,cv); q=mir(p); s=np.abs(q[:,2]-(.30+.28*(p[:,1]+.62)-.9*np.clip(-p[:,1]-.9,0,1)**1.3)); k=mix(k,rgb('4E3A1E'),sm(.010,.004,s)*sm(-.60,-.66,p[:,1])); k=mix(k,rgb('3E3018'),.75*sm(-.98,-1.22,p[:,1])); cr=sm(.012,.0,np.abs(fbm(p,5,41,3)-.5)); k=mix(k,rgb('5A4322'),.6*cr); st=sm(.012,.006,np.abs(p[:,1]+.235))*(np.modf(p[:,2]*16+q[:,0]*6+30)[0]>.5); return mix(k,rgb('2A2414'),st),g
def eyel(p,N,A,cv): q=(mir(p)-V(*LC))@LR; r=ln(q[:,:2]); k=mix(rgb('FBFFB0'),rgb('8FA80E'),sm(.0,.10,r)); k=mix(k,rgb('FFFFFF'),.9*sm(.026,.016,ln(q[:,:2]-V(-.030,.035)))); return k,k*.8
KH=[Shape(hatf,hat_c),Shape(cowl,LEB),Shape(bmask,bmask_c),cylR(tuple(V(*LC)-LR[:,2]*.01),.104,.030,LR,eyel,rd=.02),Shape(lambda p:torus(mir(p),tuple(V(*LC)+LR[:,2]*.02),.108,.024,LR,2),BRS,0.,(0,-.60,.52),(.36,.12,.14)),
 Shape(lambda p:np.maximum(box(hq(p),(0,-.565,.105),(.10,.030,.095),.014),-box(hq(p),(0,-.60,.105),(.060,.05,.055),.008)),BNE,0.,(0,-.52,.95),(.13,.10,.13)),Shape(lambda p:box(hq(p),(.03,-.578,.105),(.070,.012,.012),.005),BNE,0.,(.03,-.52,.95),(.10,.06,.05)),
 sk_(tuple(V(*HC)+RH@V(.555,-.05,.12)),.105,None,rot(0,0,1.45),'D8FF4A')]
# feathers stuck in the band, swept back
for i,(x,y,l,dx) in enumerate([(-.42,-.05,.70,-.34),(-.44,.08,.84,-.22),(-.42,.20,.66,-.08)]): KH.append(leaflet(lk([(x,y,.84),(x-.07+dx*.2,y+.12,1.02),(x-.05+dx*.6,y+.42*l+.1,1.22),(x+dx,y+.95*l,1.20)],.085,.026,RV if i!=1 else [(0,'EFE6C0'),(.6,'D8E04A'),(1.,'6E7A12')],30.+i,False,(.25,.25,.9)),'14180C' if i!=1 else '6E7A12',0.,12,1.6,.007))
KH+=nape(9,RV,.40,.105,.034,12,1.55,.48,.10)
# ================================================================ the back: a cloak of feathers, the lantern on its crook
KK=[]
for j,(z,y,n,L,w,R_) in enumerate([(-.42,.30,5,.36,.095,.30),(-.18,.30,5,.38,.095,.27),(.06,.27,4,.36,.095,.22)]):
    for i in range(n):
        u=(i-(n-1)/2)/((n-1)/2); x=u*R_; yy=y-.10*u*u; KK.append(leaflet(lk([(x,yy-.05,z+.08),(x*1.08,yy+.05,z-.01),(x*1.20,yy+.085,z-L*.55),(x*1.34,yy+.12,z-L)],w,.026,RV if (i+j)%2 else RV2,60.+j*8+i,False,(1,.25*u,0)),'0A100C',0.,12,1.6,.006))
PL=[(.10,.30,-.42),(-.20,.36,-.05),(-.52,.44,.34),(-.76,.50,.62),(-.92,.50,.74),(-1.05,.46,.68),(-1.06,.44,.56)]
KK+=[rhorn(PL,.030,.022,lambda p,N,A,cv,u:(wood(p,2,rgb('8A6238'),rgb('3A2412')),G0(p)),0,0,False,5,sides=7),Shape(lambda p:un([torus(p,(-.20+.0-.83*z,.36+.21*z,-.05+z),.040,.014,rot(0,-.70,0),2) for z in (.0,.14)]),BRS,0.,(-.26,.37,.02),(.13,.08,.14))]
LN_=(-1.06,.44,.33)
KK+=[Shape(lambda p:cyl(p,LN_,.085,.095,.022,None,2),glow(*YL,.95),0.,LN_,(.10,.10,.12)),Shape(lambda p:un([cyl(p,(LN_[0],LN_[1],LN_[2]+z),.102,.016,.006,None,2) for z in (-.105,.105)]+[cap(p,(LN_[0]+.092*np.cos(a),LN_[1]+.092*np.sin(a),LN_[2]-.10),(LN_[0]+.092*np.cos(a),LN_[1]+.092*np.sin(a),LN_[2]+.10),.010) for a in np.arange(6)*2*PI/6]+[torus(p,(LN_[0],LN_[1],LN_[2]+.185),.032,.010,None,1)]+[S(ell(p,(LN_[0],LN_[1],LN_[2]+.11),(.10,.10,.065)),box(p,(LN_[0],LN_[1],LN_[2]+.02),(.2,.2,.09),.0),0.)]),BRS,0.,(LN_[0],LN_[1],LN_[2]+.03),(.12,.12,.20))]
QK={'KBody':PT(KB,(-.86,-.46,-.01),(.86,.46,1.30),.0074,12500,1.15,.016,aow=.65,locks=KB),'KHat':PT(KH,(-1.02,-1.28,-.34),(1.02,1.10,1.50),.0118,5200,1.2,.024,aow=.6,locks=KH),'KBack':PT(KK,(-1.22,.0,-.86),(.62,.62,.86),.0095,1700,.85,.018,aow=.6,locks=KK)}
if __name__=='__main__': build_set(QK,'plague',sys.argv,('hero_knight',),{'KHat':1.241,'KBack':.973},('KBody',))
