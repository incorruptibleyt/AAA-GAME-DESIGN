"""Frostbite (Feat): a snow yeti. FBody = deep white fur, blue hands and feet with ice claws, FHood = the yeti's head: ice horns, a
brow of icicles, a wild tuft, FBack = a block of ice tied on with rope, a fish frozen in it."""
from cloth import *
FWH=[(0,'78AADC'),(.22,'BADCF6'),(.55,'ECF7FF'),(.90,'FFFFFF')]; FRM=[(0,'BADCF6'),(.25,'E2F2FF'),(.7,'FFFFFF')]; FBL=[(0,'2F62A8'),(.35,'5E9ADA'),(.75,'A8D6F8'),(.98,'EAF8FF')]
SKB=hide('4F8FD0','1E4684',4.,9.); ROPE=lambda p,N,A,cv:(mix(rgb('8A6236'),rgb('F2D09A'),sm(-.4,.8,N[:,2]*.6-N[:,1]*.4))*(.70+.45*sm(.1,.5,np.abs(np.modf((p[:,0]+p[:,1]*.7+p[:,2])*34+60)[0]-.5)))[:,None],G0(p))
def ice(p,N,A,cv):
    F=np.round(N*2.4)/2.4; t=N[:,2]*.6-N[:,1]*.4+.35*np.sin(5*F[:,0]+7*F[:,2]+3*F[:,1])+.5*(fbm(p*V(1,1,.5),9,3,2)-.5); k=mix(rgb('2E7CC8'),rgb('A6E6FF'),sm(-.6,.7,t)); k=mix(k,rgb('FFFFFF'),.75*sm(.12,.55,cv)); k=mix(k,rgb('F4FCFF'),sm(.72,.9,t)*.7); return k,k*.30
def icec(p,N,A,cv,u): k,g=ice(p,N,A,cv); w=sm(.55,.0,u); k=mix(k,rgb('1E5CA8'),w*.55); f=sm(.25,.0,u+.3*(fbm(p,12,4,2)-.5)); return mix(k,rgb('F6FCFF'),f*.8),g*(1-f*.6)[:,None]
def shag(s_,a,r,row,wid,p,s=0.):
    """tufts that are not scales: each pulled out of its row, its end torn into strands"""
    st=fbm(np.stack([a*r*46,s_*4,p[:,0]*0+s],-1),1.,s+7,2); s2=s_+row*(1.7*(fbm(p,7.,s+1,2)-.5)+.95*(st-.5)); a2=a+(wid/r)*1.5*(fbm(p*V(1,1,.6),8.,s+5,2)-.5); return (*scale_uv(s2,a2,r,row,wid),st)
def furp(base,axis_f,row,wid,amp,s=0.):
    """a coat of fur: tufts laid over each other, drawn with strands"""
    def e_(p): s_,a,r=axis_f(p); return shag(s_,a,r,row,wid,p,s)
    def f(p): e,i,j,h,_=e_(p); return base(p)-amp*np.clip(e,0,1)**1.6*h-.004*fbm(p,40,s,2)
    def c(p,N,A,cv): e,i,j,h,st=e_(p); k=ramp(FWH,.30+.40*e+.80*(st-.5)+.16*hsh(i*7+j,4.)); return k*(.90+.16*sm(-.5,.8,N[:,2]))[:,None],G0(p)
    return f,c
tx=lambda p:(1.32-p[:,2],np.arctan2(p[:,0],-p[:,1]),.25)
def ax_(A,B,r): return lambda p:(lambda s,rr,a:(s,a,r))(*axis(mir(p),A,B))
def belly(p): q=p*V(1,1.10,1); return U(cap(q,(0,0,.60),(0,0,.98),.262,.225),tor(p)-.01,.03)
tf,tc=furp(belly,tx,.120,.085,.026,1.); af,ac=furp(lambda p:arms(p)-.012,ax_(*AS,.11),.105,.070,.022,2.); lf,lc=furp(lambda p:legs(p)-.014,ax_(*LS,.13),.105,.070,.022,3.)
def tummy(p,N,A,cv):
    k,g=tc(p,N,A,cv); q=p-V(0,-.25,.835); r=np.sqrt((q[:,0]/.150)**2+(q[:,2]/.175)**2)+.10*(fbm(p,16,3,2)-.5); m=sm(1.02,.94,r)*(p[:,1]<0); b,_=SKB(p,N,A,cv); b=mix(b,rgb('8FC4F0'),.7*sm(.5,.0,r)); f=np.abs(np.modf((q[:,2]+.02*np.cos(q[:,0]*14))/.075+20.5)[0]-.5); b=b*(1-.30*sm(.06,.02,f)*sm(.8,.6,r))[:,None]; return mix(k,b,m),g
def tfl(p): q=p-V(0,-.25,.835); r=np.sqrt((q[:,0]/.150)**2+(q[:,2]/.175)**2); m=sm(1.08,.96,r)*(p[:,1]<0); return tf(p)*(1-m)+(belly(p)-.004)*m
FB=[Part(tfl,tummy,apr),Part(af,ac,ARM),Part(lf,lc,leg_wt),Part(lambda p:paw(p)-.010,SKB,HAND)]
# big blue feet with three toes, a ruff of fur at the ankle
FB+=[Part(lambda p:np.maximum(U(ell(mir(p),(.172,-.050,.066),(.128,.180,.090)),un([ell(mir(p),(.172+x,-.205,.052),(.052,.062,.056)) for x in (-.080,.0,.080)]),.02),-p[:,2]+.002),SKB,FOOT)]
FB+=[Part(lambda p:un([cap(mir(p),(.172+x,-.250,.050),(.172+x*1.15,-.312,.026),.020,.004) for x in (-.080,.0,.080)]),ice,FOOT,0.,(0,-.28,.04),(.30,.06,.05))]
def ruff(A,B,t,r,n,L,w,wt,seed,st=FWH,up=.0,mir_=True):
    R=frame_of(A,B); o=[]; rs=np.random.RandomState(seed)
    for i in range(n):
        a=2*PI*(i+rs.uniform(-.2,.2))/n; d=R@V(np.sin(a),-np.cos(a),0); s=R@V(np.cos(a),np.sin(a),0); ax=(V(*B)-V(*A)); ax/=np.linalg.norm(ax); c=V(*pt(A,B,t))+d*r; l=L*rs.uniform(.85,1.15); o.append(P_(lk([tuple(c-ax*.03),tuple(c+d*.055+ax*.35*l),tuple(c+d*.050+ax*l)],w,.026,st,seed*10.+i,mir_,tuple(s)),wt))
    return o
FB+=ruff(EL,WR,.42,.085,8,.150,.052,FORE,1)+ruff((.170,0,.36),(.171,.012,.10),.15,.105,8,.150,.056,SHIN,2)
for i in range(13):      # a mantle of long fur
    a=2*PI*(i+.5)/13; d=V(np.sin(a),-np.cos(a)*.85,0); s=V(np.cos(a),np.sin(a),0); c=V(0,0,1.165)+d*.150; k_=.62+.38*abs(np.sin(a)); FB.append(P_(lk([tuple(c),tuple(c+d*.17*k_-V(0,0,.015)),tuple(c+d*.27*k_-V(0,0,.16))],.090,.034,FWH,40.+i,False,tuple(s)),shoulder))
FB+=[Part(lambda p:torus(p*V(1,1.05,1)+np.stack([p[:,0]*0,p[:,0]*0,.012*np.sin(np.arctan2(p[:,0],-p[:,1])*5)],-1),(0,0,.628),.292,.021,None,2),ROPE,w1('hips')),Part(lambda p:U(torus(p,(.05,-.310,.628),.036,.016,None,1),cap(p,(.05,-.318,.60),(.075,-.335,.50),.016,.013),.01),ROPE,w1('hips'),0.,(.05,-.32,.57),(.08,.05,.11))]
for i,(x,y,l) in enumerate([(-.10,-.300,.15),(-.17,-.270,.11),(.17,-.275,.13)]): FB.append(P_(shard((x,y,.615),(x*1.05,y*1.06,.615-l),.027,ice,False,.6,.8,s=i),skirt))
FB+=[Part(skullf((-.02,-.335,.632),.048),skull_c((-.02,-.335,.632),.048),w1('hips'),0.,(-.02,-.335,.63),(.06,.06,.07))]
# ================================================================ the head
def fh(p): return opening(p,hdome(p)-.016,.410,.335)
def fh_f(p): e,i,j,h,_=shag(p@DN+2.,p[:,0]/.30,.30,.150,.105,p,3.); return fh(p)-.034*np.clip(e,0,1)**1.7*h*sm(-.42,-.20,p[:,1])-.006*fbm(p*V(1,.4,.4),34,3,2)
def fh_c(p,N,A,cv): e,i,j,h,st=shag(p@DN+2.,p[:,0]/.30,.30,.150,.105,p,3.); k=ramp(FWH,.30+.40*e+.80*(st-.5)+.16*hsh(i*7+j,4.)); i_=inside(p); return mix(k,rgb('16305A'),i_),G0(p)
FH_=[Shape(fh_f,fh_c)]+rim(25,FRM,.215,.080,.040,11,.46,.24,z0=.36,r=.45,rz=.42,a0=-2.5,a1=2.5,y=-.33,J=.42)
FH_+=[rhorn([(.34,.0,.86),(.60,-.02,1.00),(.86,-.10,1.12),(.98,-.20,1.36),(.90,-.28,1.60)],.125,.012,icec,7,.016,True,7,1.05,8,2)]
FH_+=[rhorn([(.30,.26,.84),(.44,.44,.98),(.56,.62,1.00),(.62,.74,1.10)],.070,.010,icec,5,.010,True,5,1.,7,2)]
# the brow: a bar of blue hide, with icicles hanging off it
FH_+=[Shape(lambda p:U(ell(mir(p),(.200,-.505,.760),(.205,.085,.075),rot(0,.22,0)),ell(p,(0,-.545,.735),(.10,.06,.06)),.04),SKB,0.,(0,-.50,.76),(.44,.14,.13))]
for i,(x,l) in enumerate([(.055,.10),(.135,.15),(.215,.11),(.300,.17),(.375,.12)]): FH_.append(shard((x,-.560+.28*x*x*2.2,.735-.10*x),(x*1.03,-.590+.62*x*x,.735-.10*x-l),.030,ice,True,.75,.85,s=i))
FH_+=[lk([(x,y,1.00),(x+sx*.05,y-.05,1.10+.03*k),(x+sx*.14,y-.10-.04*k,1.13+.03*k),(x+sx*.24,y-.20-.05*k,1.07+.02*k)],.095,.044,FRM,60.+i,False,(.3,1,.1) if sx else (1,.1,.1)) for i,(x,y,sx,k) in enumerate(((.02,-.16,.35,1.),(-.09,-.08,-.9,.4),(.12,-.04,1.,.2),(-.03,.06,-.3,1.6),(.05,.18,.6,1.),(-.14,.14,-1.1,0.)))]   # a shock of hair flopping over, not a fan of spikes (that read as a feather headdress)+[lk([(.02,.30,1.0),(.05,.44,1.14),(.10,.66,1.16)],.110,.045,FWH,66.,True,(1,.1,.1))]
rs=np.random.RandomState(8)
for i in range(16):      # shaggy locks that break up the round of the head
    fi=.35+1.75*(i%4)/3.+rs.uniform(-.12,.12); x=(-.36,-.12,.13,.35)[i//4]+rs.uniform(-.06,.06)+.05*(i%2); n_=V(x*1.6,np.sin(fi),np.cos(fi)); n_/=np.linalg.norm(n_); ta=V(0,np.cos(fi),-np.sin(fi)); c=V(0,.05,.46)+n_*V(.55,.56,.58); l=rs.uniform(.17,.24)
    FH_.append(lk([tuple(c-ta*.04),tuple(c+n_*.075+ta*.4*l),tuple(c+n_*.085+ta*l),tuple(c+n_*(.05+rs.uniform(0,.08))+ta*l*1.55)],rs.uniform(.062,.085),.030,FRM,80.+i,False,(1,.0,.0)))
FH_+=nape(13,FRM,.30,.095,.036,17,1.75,.49,.14)
FH_+=[Shape(lambda p:cap(mir(p),(.300,-.500,-.050),(.340,-.560,.075),.036,.006),bonec('FFF6DE','C9B48A',3.),0.,(0,-.53,.01),(.39,.08,.12))]
# ================================================================ the block of ice
def blk(p): return box(p,(0,.445,.02),(.250,.185,.270),.035,rot(0,.10,0))-.012*fbm(p,5,4,2)
BR=rot(0,.10,0)
def blk_c(p,N,A,cv):
    q=(p-V(0,.445,.02))@BR; k,g=ice(p,N,A,cv); k=mix(k,rgb('5FB4EC'),.45); x,z=q[:,0],q[:,2]
    # a fish's bones, frozen in it: head, spine, ribs, tail
    b=(q[:,1]>.12); hd=ln(np.stack([(x-.115)/1.0,(z-.0)/.80],-1))-.062; hd=np.maximum(hd,-(ln(np.stack([x-.125,z-.018],-1))-.018)); hd=np.maximum(hd,-(np.maximum(np.abs(z+.012+.4*(x-.17))-.007,.13-x))); sp=np.maximum(np.abs(z-.006*np.sin(x*20))-.009,np.maximum(x-.08,-.150-x)); rb=9.+0*x
    for i in range(6): xi=.045-.034*i; L_=.072-.008*i; rb=np.minimum(rb,np.maximum(np.abs(x-xi+.35*np.abs(z))-.007,np.abs(z)-L_))
    tl=np.maximum(np.abs(np.abs(z)-(-.150-x)*.95)-.014,np.maximum(-x-.215,x+.145)); d=np.minimum(np.minimum(hd,sp),np.minimum(rb,tl)); m=sm(.004,-.004,d)*b; sh_=sm(.030,.0,d)*b; k=mix(k,rgb('1C5CA0'),sh_*.6); k=mix(k,rgb('FFF8E4'),m)
    cr=sm(.012,.004,np.abs(fbm(p,5.5,9,2)-.5)*.35); k=mix(k,rgb('FFFFFF'),cr*.55*(1-m)); fr_=sm(.17,.27,z+.05*(fbm(p,9,2,2)-.5)); k=mix(k,rgb('FFFFFF'),fr_*.75); bu=fbm(p,24,5,2); k=mix(k,rgb('E8FBFF'),sm(.70,.75,bu)*.6*(1-m)); return k,g+m[:,None]*.10
def rp(p): q=(p-V(0,.445,.02))@BR; a=np.maximum(np.abs(q[:,1])-.185,np.maximum(np.abs(q[:,2])-.270,np.abs(q[:,0])-.250)); return np.minimum(np.sqrt((np.abs(q[:,0])-.155)**2+(np.abs(a)-.012)**2),np.sqrt((q[:,2]+.17)**2+(np.abs(a)-.012)**2))-.020
def sn(p): q=(p-V(0,.445,.02))@BR; return ell(q,(0,0,.275),(.262,.200,.055))-.030*fbm(p,7,6,2)+.012
FK=[Shape(blk,blk_c),Shape(rp,ROPE,0.,(0,.445,.02),(.34,.26,.36)),Shape(sn,lambda p,N,A,cv:(mix(rgb('BFDDF4'),rgb('FFFFFF'),sm(-.4,.6,N[:,2])),G0(p)),0.,(0,.445,.30),(.34,.28,.12)),Shape(lambda p:box(p,(0,.235,.03),(.16,.04,.18),.03),ROPE,0.,(0,.235,.03),(.18,.06,.20))]
for i,(x,y,l) in enumerate([(-.18,.54,.16),(-.06,.60,.24),(.07,.58,.14),(.18,.52,.20)]): FK.append(shard((x,y,-.22),(x,y,-.24-l),.036,ice,False,.8,.9,s=i))
QF={'FBody':PT(FB,(-.86,-.48,-.01),(.86,.46,1.36),.0074,11500,1.15,.016,aow=.6,locks=FB),'FHood':PT(FH_,(-1.14,-.84,-.44),(1.14,1.00,1.74),.0118,3600,1.2,.024,aow=.55,locks=FH_),'FBack':PT(FK,(-.40,.14,-.56),(.40,.76,.44),.0090,1500,.95,.020,aow=.5,locks=FK)}
if __name__=='__main__': build_set(QF,'frost',sys.argv,('hero_knight',),{'FHood':1.241,'FBack':.973},('FBody',))
