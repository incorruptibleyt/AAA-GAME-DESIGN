"""The Lion Dance costume (Lantern Night's free set): a southern lion dancer from head to paw. LBody = the whole body on
the skeleton, LHood = the lion's head worn over the hero's own (0,0,0 = the head bone), LTrain = the lion's back hung
from the shoulders (0,0,0 = the chest bone)."""
from costume import *
WH=[(0,'F6CE98'),(.25,'FFF4E2'),(.7,'FFFFFF')]; GD=[(0,'C24A0E'),(.30,'FF9E1C'),(.9,'FFE672')]; RD=[(0,'6E0A14'),(.4,'D81E22'),(1.,'FF6A3A')]; TL=[(0,'07504E'),(.45,'12A08E'),(1.,'7CF0CF')]
def silk_c(a,b,f=7.,s=1.,g=0.,fold=None):
    A_,B_=rgb(a),rgb(b)
    def c(p,N,A,cv):
        k=mix(B_,A_,sm(-.6,.8,N[:,2]*.6-N[:,1]*.5+.7*(fbm(p,f,s)-.5))); k=mix(k,np.minimum(A_*1.25+.10,1),.7*sm(.25,.9,cv)); return k,k*g
    return c
RED=silk_c('F03A2C','A00E1C'); TEAL=silk_c('1CB7A0','0A5F62'); WHITE=silk_c('FFFFFA','D9C9C4'); GOLD2=metal('FFD465','B8691C')
IVO=silk_c('FFF8E2','D9BC8C',9,3)
ROW,WID=.072,.088
def limb_scales(f,A,B,inner='FFDD5C',outer='FF9F1E',rim='DE2E22',amp=.006,row=ROW,wid=WID,rr=.12):
    def d(p): s,r,a=axis(p,A,B); return f(p)-scale_h(s,a,rr,row,wid,amp)
    def c(p,N,A_,cv): s,r,a=axis(p,A,B); return scale_col(inner,outer,rim,s,a,rr,row,wid,p),G0(p)
    return d,c
def tor(p): 
    q=p*V(1,1.22,1); return U(cap(q,(0,0,.62),(0,0,.98),.232,.215),ell(q,(0,0,1.06),(.225,.215,.12)),.06)
def torw(p): s=p[:,2]; a=np.arctan2(p[:,0],-p[:,1]); return s,a
def tor_f(p): return tor(p)-scale_h(1.3-p[:,2],np.arctan2(p[:,0],-p[:,1]),.23,.080,.100,.006)
def tor_c(p,N,A,cv): return scale_col('FFDD5C','FF9F1E','DE2E22',1.3-p[:,2],np.arctan2(p[:,0],-p[:,1]),.23,.080,.100,p),G0(p)
def legs(p): q=mir(p); return U(U(cap(q,(.140,0,.50),(.166,0,.20),.128,.112),ell(p,(0,0,.52),(.262,.205,.12)),.05),cap(q,(.166,0,.24),(.171,0,.12),.105,.10),.03)
LS=((.150,0,.56),(.170,0,.0)); lf,lc=limb_scales(legs,*LS)
def legs_f(p): q=mir(p); s,r,a=axis(q,*LS); return legs(p)-scale_h(s,a,.12,ROW,WID,.006)
def legs_c(p,N,A,cv): q=mir(p); s,r,a=axis(q,*LS); return scale_col('FFDD5C','FF9F1E','DE2E22',s,a,.12,ROW,WID,p),G0(p)
AS=(SH,(.590,0,.690))
def arms(p): q=mir(p); return U(cap(q,(.200,0,1.085),(.374,0,.925),.108,.098),cap(q,(.374,0,.925),(.555,0,.728),.098,.088),.03)
def arms_f(p): q=mir(p); s,r,a=axis(q,*AS); return arms(p)-scale_h(s,a,.10,.068,.084,.006)
def arms_c(p,N,A,cv): q=mir(p); s,r,a=axis(q,*AS); return scale_col('FFDD5C','FF9F1E','DE2E22',s,a,.10,.068,.084,p),G0(p)
# a frame whose z runs back up a limb, so a Fringe's locks (dz<0) point down it
def frame_of(A,B):
    d=V(*A)-V(*B); d/=np.linalg.norm(d); f=V(0,-1,0); f=f-d*(f@d); f/=np.linalg.norm(f); y=-f; x=np.cross(y,d); return np.stack([x,y,d],-1).astype(np.float32)
RA=frame_of(SH,HD); RL=frame_of((.150,0,.56),(.170,0,.0))
def pt(A,B,t): return tuple(V(*A)+(V(*B)-V(*A))*t)
def paw(p):
    q=mir(p); d=ell(q,(.622,-.008,.655),(.078,.088,.100),RA)
    for i,(x,y,z) in enumerate([(.650,-.058,.605),(.672,-.012,.600),(.660,.040,.610)]): d=U(d,sph(q,(x,y,z),.044),.018)
    return U(d,sph(q,(.590,-.078,.655),.038),.02)
def pawc(p):
    q=mir(p); return un([cap(q,(x,y,z),(x2,y2,z2),.017,.003) for (x,y,z),(x2,y2,z2) in [((.668,-.082,.585),(.670,-.112,.548)),((.698,-.018,.580),(.712,-.030,.538)),((.682,.052,.590),(.695,.066,.548))]])
def boot(p):
    q=mir(p); d=U(ell(q,(.172,-.045,.078),(.112,.165,.082)),cap(q,(.171,.01,.10),(.171,.01,.17),.092,.098),.05)
    for x in (-.066,0,.066): d=U(d,ell(q,(.172+x,-.178+.35*x*x*10*.1,.058),(.044,.062,.054)),.016)
    return np.maximum(d,-p[:,2]+.002)
def claw(p):
    q=mir(p); return un([cap(q,(.172+x,-.222+abs(x)*.25,.052),(.172+x*1.1,-.262+abs(x)*.25,.020),.019,.004) for x in (-.066,0,.066)])
FURG=lambda p,N,A,cv:(lambda st:(mix(mix(rgb('D9660F'),rgb('FFC43A'),sm(.25,.7,st)),rgb('FFF0B0'),.6*sm(.3,1.,cv)),G0(p)))(fbm(p*V(1,1,.4),17,4,3))
def sash(p):
    r=np.sqrt(p[:,0]**2+(p[:,1]*1.18)**2); a=np.arctan2(p[:,0],-p[:,1]); z=p[:,2]-.655-.012*np.sin(a*2+.5); R=.262+.010*np.cos(z*2*PI/.045+a*3)*.6; return np.maximum(np.abs(r-R)-.020,np.abs(z)-.062)*.8-.008
def tails(p):       # two ends of the sash, from the knot at the left hip
    d=[]
    for (a,b,c,w) in [((.150,-.235,.62),(.175,-.300,.46),(.190,-.300,.30),.050),((.150,-.235,.62),(.090,-.290,.48),(.070,-.310,.36),.044)]:
        d.append(flame([a,b,c],w,.018,TEAL,0,6).f(p))
    return un(d)
LBODY=[Part(tor_f,tor_c,torso),Part(legs_f,legs_c,lambda P:(lambda t,A_,B_:{**{k:v*t for k,v in A_.items()},**{k:v*(1-t)+(0) for k,v in B_.items()}})(sm(.40,.52,P[:,2]),{'hips':np.ones(len(P))},LEG(P))),
 Part(arms_f,arms_c,ARM), Part(paw,FURG,HAND,.0), Part(pawc,IVO,HAND), Part(boot,FURG,FOOT), Part(claw,IVO,FOOT),
 Part(sash,TEAL,w1('hips')),Part(tails,lambda p,N,A,cv:(lambda k:(mix(k,rgb('FFD04A'),sm(.40,.37,p[:,2])),G0(p)))(TEAL(p,N,A,cv)[0]),skirt,0.,(.12,-.27,.46),(.14,.08,.22)),Part(lambda p:un([sph(p*V(1,1,1),(.150,-.262,.640),.048),ell(p,(.215,-.235,.665),(.050,.030,.038)),ell(p,(.095,-.275,.670),(.050,.030,.038))],.015),GOLD2,w1('hips'),0.,(.15,-.25,.65),(.13,.08,.08))]
SK=(0,0,0)
F1=Fringe(SK,.225,.625,(.62,-.78),.30,20,(-.03,-.0),.034,sy=.84,seed=2,wide=1.35); F2=Fringe(SK,.240,.630,(.75,-.66),.225,18,(-.02,-.035),.034,sy=.84,seed=5,wide=1.35); F3=Fringe(SK,.250,.630,(.85,-.52),.150,17,(-.01,-.04),.032,sy=.84,seed=8,wide=1.35)
LBODY+=[fr(F1,WH,skirt),fr(F2,RD,skirt),fr(F3,GD,skirt)]
# legs: two rings of fur under the knee, one over the boot
for z,r,L,st,n,sd in ((.375,.108,.125,RD,11,11),(.345,.106,.135,WH,12,12),(.215,.088,.115,GD,11,14)):
    LBODY.append(fr(Fringe((.168,0,z),r,0,(.62,-.78),L,n,(-.01,-.02),.026,seed=sd,mir=True,wide=1.35),st,SHIN if z<.3 else LEG,.008,((0,0,z-.05),(.36,.22,.12))))
# shoulders: a big puff of three; cuffs over the paws
sh=pt(SH,EL,.02)
for off,r,L,st,n,sd,dd in ((.0,.075,.250,WH,14,21,(.62,-.78)),(-.02,.070,.195,RD,13,23,(.78,-.62)),(-.035,.060,.140,GD,12,25,(.92,-.38))):
    c=pt(sh,EL,off/.24+.02); LBODY.append(fr(Fringe(c,r,0,dd,L,n,(-.02,-.03),.030,RA,seed=sd,mir=True,wide=1.4),st,shoulder,.008,((0,0,1.02),(.50,.30,.24))))
for t,r,L,st,n,sd in ((.70,.072,.140,WH,12,31),(.64,.074,.105,RD,11,33)):
    LBODY.append(fr(Fringe(pt(SH,HD,t),r,0,(.60,-.80),L,n,(-.0,-.02),.024,RA,seed=sd,mir=True,wide=1.4),st,FORE,.008,((0,0,.76),(.72,.22,.20))))
# the collar: white ruff, gold over it, a red cord with a bell
LBODY+=[fr(Fringe((0,0,0),.150,1.165,(.90,-.42),.270,20,(-.03,-.10),.036,sy=.90,seed=41,wide=1.35),WH,w1('chest'),.01),fr(Fringe((0,0,0),.140,1.185,(.92,-.36),.180,17,(-.02,-.06),.032,sy=.90,seed=43,wide=1.35),GD,w1('chest'),.01),
 Part(lambda p:torus(p*V(1,1.1,1),(0,0,1.185),.165,.026,None,2),RED,w1('chest')),
 Part(lambda p:U(sph(p,(0,-.300,1.02),.062),torus(p,(0,-.300,1.02),.062,.010,None,2),.005),lambda p,N,A,cv:(lambda k:(mix(k,rgb('3A1408'),sm(.012,.006,np.minimum(np.abs(p[:,0])+9*(p[:,2]>1.005),ln((p-V(0,-.345,.985))[:,[0,2]])-.004))),G0(p)))(GOLD2(p,N,A,cv)[0]),w1('chest'),0.,(0,-.30,1.02),(.09,.08,.08))]
# ================================================================ the head
Yb=V(0,.98,.20); Yb/=np.linalg.norm(Yb); Zd=np.cross(V(1,0,0),Yb); RM=np.stack([V(1,0,0),Zd*1.,Yb],-1)     # local z = back, local -y = down
if np.linalg.det(RM)<0: RM[:,0]*=-1
def dome(p): return ell(p,(0,.06,.45),(.600,.590,.625))
DN=V(0,.74,-.67)
def drad(s): return .60*np.sqrt(np.maximum(1-((s-1.06)/.59)**2,.0))
def hood_f(p):
    q=mir(p); d=dome(p); d=U(d,ell(q,(0,-.45,.77),(.42,.33,.175)),.10)            # the wide upper lip
    d=U(d,ell(q,(.0,-.72,.80),(.30,.13,.12)),.08); d=U(d,ell(q,(.25,-.40,.98),(.20,.20,.19)),.07); d=U(d,ell(p,(0,-.28,1.05),(.22,.20,.16)),.08)   # its curl, the eye sockets, the brow
    d=S(d,ell(p,(0,.03,.38),(.535,.545,.560)),.02); d=S(d,U(box(p,(0,-.50,.29),(.415,.42,.335),.16),box(p,(0,-.05,-.22),(.70,.72,.15),.05)),.04); return d
def swirl(p,c,n,k=9.): r=ln((mir(p)-V(*c))[:,[0,2]]); return r
def hood_c(p,N,A,cv):
    q=mir(p); az=np.arctan2(p[:,0],p[:,2]-.45); back=sm(-.12,.10,p[:,1]); k=mix(rgb('F58A14'),rgb('FFD44E'),sm(.45,1.0,p[:,2]+.25*(fbm(p,4,2)-.5))); 
    r=ln(q-V(.245,-.55,1.0)); k=mix(k,rgb('FFF7E6'),sm(.245,.225,r)); k=mix(k,rgb('D5201E'),sm(.022,.012,np.abs(r-.262))); k=mix(k,rgb('0F9C8A'),sm(.016,.008,np.abs(r-.305)))
    lip=p[:,2]-(.70+.35*np.clip(-p[:,1]-.55,0,1)); fz=(p[:,1]<-.35); k=mix(k,rgb('D5201E'),sm(.045,.020,np.abs(lip+.03))*fz); k=mix(k,rgb('FFF7E6'),sm(.018,.008,np.abs(lip-.032))*fz)
    ck=ln((q-V(.40,-.42,.80))[:,[1,2]]); w=np.abs(np.modf(ck/.075)[0]-.5); k=mix(k,rgb('D5201E'),sm(.16,.24,w)*sm(.20,.17,ck)*sm(.36,.42,q[:,0])*(1-back))
    e,i,j,h=scale_uv(p@DN+2.,p[:,0]/.30,.30,.105,.140); kb=mix(rgb('3FE0C0'),rgb('0B8C84'),sm(.1,.95,e)); kb=mix(kb,rgb('FFD04A'),sm(.80,.88,e)); k=mix(k,kb,back)
    ins=sm(.02,-.01,dome(p)+.055)*sm(.75,.62,p[:,2]); k=mix(k,rgb('8E1020'),ins); return k*(.90+.2*fbm(p,18,6,2))[:,None],G0(p)
def hood_g(p): az=np.arctan2(p[:,0],p[:,2]-.45); return hood_f(p)-scale_h(p@DN+2.,p[:,0]/.30,.30,.105,.140,.008)*sm(-.10,.06,p[:,1])
EY=(.245,-.555,.995); ER=.150
def eye_c(p,N,A,cv):
    q=mir(p); r=ln((q-V(.232,-.69,.985))[:,[0,2]]); k=mix(rgb('120A12'),rgb('FFB31E'),sm(.066,.074,r)); k=mix(k,rgb('B5470C'),sm(.092,.100,r)); k=mix(k,rgb('FFFDF4'),sm(.100,.108,r)); k=mix(k,rgb('FFFFFF'),sm(.030,.022,ln((q-V(.262,-.70,1.030))[:,[0,2]]))); k=mix(k,rgb('C9E8FF'),sm(.016,.010,ln((q-V(.205,-.70,.945))[:,[0,2]]))); return k,k*.22
RT=rot(.10,.0,0); LN=V(-.34,-.16,.92); LN/=np.linalg.norm(LN)       # the lids slope down towards the nose
def lid(p): q=mir(p); return np.maximum(np.abs(sph(q,EY,ER+.018))-.020,-((q-V(*EY))@LN)+.045)
def lidrim(p): q=mir(p); d=q-V(*EY); h=d@LN-.045; r=np.sqrt(np.maximum((d*d).sum(-1)-(h+.045)**2,0)); return np.sqrt(h*h+(r-(ER+.013))**2)-.021
def teeth(p):
    q=mir(p); d=[]
    for x in (.045,.133,.216): y=-.785+1.05*x*x; d.append(box(q,(x,y,.655),(.040,.024,.050),.014))
    d.append(cap(q,(.300,-.665,.66),(.310,-.70,.50),.042,.008)); return un(d)
def nose(p): q=mir(p); return U(U(ell(p,(0,-.845,.915),(.085,.070,.066)),ell(q,(.082,-.815,.895),(.055,.055,.050)),.02),ell(p,(0,-.80,.93),(.05,.06,.05)),.02)
LHOOD=[Shape(hood_g,hood_c),Shape(lambda p:sph(mir(p),EY,ER),eye_c,0.,(0,-.555,.995),(.42,.17,.17)),Shape(lid,TEAL,0.,(0,-.555,1.02),(.44,.19,.19)),Shape(lidrim,GOLD2,0.,(0,-.555,1.02),(.46,.21,.21)),
 Shape(teeth,IVO,0.,(0,-.72,.62),(.37,.13,.14)),Shape(nose,RED,0.,(0,-.83,.91),(.15,.09,.09)),
 Shape(lambda p:cyl(p,(0,-.485,1.215),.095,.018,.008,rot(-.62,0,0),1),lambda p,N,A,cv:(lambda k:(k,k*.35))(mix(rgb('FFFFFF'),rgb('7FC4E8'),sm(-.09,.10,p[:,0]*.8+p[:,2]-1.215))),0.,(0,-.485,1.215),(.11,.08,.11)),
 Shape(lambda p:torus(p,(0,-.490,1.215),.104,.026,rot(-.62,0,0)),GOLD2,0.,(0,-.49,1.215),(.14,.10,.14)),
 horn([(0,-.28,1.10),(0,-.26,1.34),(0,-.15,1.50),(0,.03,1.60)],.085,.010,GOLD2,.015,9,False),Shape(lambda p:un([torus(p,(0,-.275,1.20),.080,.020,rot(-.1,0,0),2),torus(p,(0,-.262,1.29),.068,.018,rot(-.25,0,0),2),torus(p,(0,-.225,1.375),.055,.015,rot(-.55,0,0),2)]),RED,.0,(0,-.25,1.29),(.12,.12,.16))]
def lk(pts,w,t,st,s,mirror=True,side=(1,0,0),k=.01):
    """one big combed lock"""
    f=flame(pts,w,t,None,k,9,mirror,side,.0045,1.6); o=V(*pts[0]); L=sum(np.linalg.norm(V(*b)-V(*a)) for a,b in zip(pts,pts[1:])); D=V(*pts[-1])-o; D/=np.linalg.norm(D); S_=V(*side)/np.linalg.norm(side)
    def c(p,N,A,cv): q=mir(p) if mirror else p; t_=np.clip(((q-o)@D)/L,0,1.2); g=fbm(np.stack([(q@S_)*26,t_*2.,q[:,1]*0],-1),1.,s,3); k_=ramp(st,t_+.25*(g-.5)); return k_*(.83+.34*g)[:,None]*(.92+.16*sm(-.2,1.,cv))[:,None],G0(p)
    f.col=c; return f
# brows, moustache, cheek pompoms, ears
LHOOD+=[lk([(.07,-.62,1.150),(.20,-.62,1.235),(.38,-.50,1.265),(.54,-.32,1.36)],.085,.045,WH,1.,side=(0,.3,1)),lk([(.10,-.58,1.19),(.24,-.52,1.32),(.40,-.36,1.42)],.060,.036,RD,2.,side=(0,.3,1)),
 lk([(.05,-.86,.835),(.20,-.84,.800),(.36,-.72,.790),(.50,-.56,.90)],.062,.040,WH,3.,side=(0,.2,1)),lk([(.10,-.84,.790),(.24,-.80,.735),(.38,-.66,.700),(.52,-.52,.74)],.050,.036,GD,4.,side=(0,.2,1)),
 Shape(lambda p:un([sph(mir(p),(.545,-.40,.62),.078)]),RED,0.,(0,-.40,.62),(.64,.09,.09)),
 lk([(.44,-.12,.98),(.60,-.16,1.12),(.70,-.12,1.30)],.110,.036,GD,6.,side=(1,0,-.6)),lk([(.465,-.155,1.00),(.60,-.195,1.12),(.675,-.155,1.24)],.066,.026,RD,7.,side=(1,0,-.6))]
# the mane: three rings of locks like a sun, white in front, then gold, then red
MC=(0,.02,.50)
def ring(yo,r,L,n,st,w,t_,a0,lean,sd,ph=0.,lift=.20,hang=0.):
    """locks round the head: lean 0 = straight out like a sun .. 1 = swept straight back; the points lift like flames,
    or fall with lift < 0; hang makes the ones underneath longer, towards the back cloth"""
    rs=np.random.RandomState(sd); la=lean*PI/2; cu=lambda a:np.array([np.cos(a),np.sin(a)])
    for i in range(n):
        a=(a0+(2*PI-2*a0)*(i+.5+ph)/n) if a0>0 else 2*PI*(i+ph)/n; rad=RM@V(np.sin(a),-np.cos(a),0); tan=RM@V(np.cos(a),np.sin(a),0); l=L*(1.10 if i%2==0 else .88)*rs.uniform(.95,1.05)*(1+hang*np.cos(a)); c=V(*MC)+Yb*yo+rad*r; up=np.sin(a)*(1 if np.cos(a)<.75 else 0)
        d0,d1,d2=[rad*x+Yb*y for x,y in (cu(la-.25),cu(la),cu(la+.45))]; k=tan*up
        q=[c-rad*.08,c+d0*.32*l-k*lift*.15*l,c+d0*.34*l+d1*.34*l+k*lift*.15*l,c+d0*.34*l+d1*.34*l+d2*.40*l+k*lift*l]
        LHOOD.append(lk([tuple(x) for x in q],w,t_,st,sd*10.+i,False,tuple(tan),.012))
ring(-.13,.52,.31,17,WH,.098,.060,.55,.14,51); ring(.03,.55,.39,15,GD,.122,.068,.40,.38,53,.5); ring(.20,.53,.44,14,RD,.132,.072,.0,.60,55,0.,-.35,.34); ring(.36,.46,.38,10,WH,.112,.060,.0,.76,57,.5,-.45,.45)
# the crest down the back of the head: big flames, one over the other
DC=V(0,.06,.45)
for i,(fi,L_,w) in enumerate([(-.02,.34,.120),(.42,.40,.140),(.88,.42,.145),(1.34,.42,.140),(1.78,.40,.125)]):
    n_=V(0,np.sin(fi),np.cos(fi)); ta=V(0,np.cos(fi),-np.sin(fi)); c=DC+n_*V(0,.585,.62)
    LHOOD.append(lk([tuple(c-n_*.06-ta*.04),tuple(c+n_*.11+ta*.10*L_),tuple(c+n_*.15+ta*.55*L_),tuple(c+n_*.20+ta*1.0*L_)],w,.075,RD if i%2==0 else GD,8.+i,False,(1,0,0)))
# the jaw under the hero's chin, with teeth and a beard
def jaw(p): d=ell(p,(0,-.40,-.045),(.385,.355,.085)); return S(d,ell(p,(0,-.38,.06),(.325,.300,.10)),.02)
LHOOD+=[Shape(jaw,lambda p,N,A,cv:(mix(rgb('FFC23A'),rgb('A8141E'),sm(-.015,.015,p[:,2]+.02)*sm(1.02,.92,ln((p-V(0,-.40,0))[:,[0,1]]/V(.37,.34)))),G0(p))),
 Shape(lambda p:un([box(mir(p),(x,-.725+.62*x*x,.035),(.038,.022,.038),.012) for x in (.042,.126,.206)]),IVO,0.,(0,-.68,.035),(.26,.10,.06)),
 fr(Fringe((0,-.33,-.045),.30,0,(.55,-.84),.30,16,(-.05,-.02),.040,seed=61,wide=1.35,a1=1.75),WH,None,.012,((0,-.45,-.17),(.62,.42,.24))),fr(Fringe((0,-.33,-.030),.315,0,(.80,-.60),.17,15,(-.02,-.05),.034,seed=63,wide=1.35,a1=1.85),GD,None,.012,((0,-.45,-.10),(.62,.42,.20)))]
# ================================================================ the back
def strip(pts,ws,t):
    P_=np.array(curve([(0,y,z) for y,z in pts],7),np.float32); m=len(P_); W0=np.interp(np.linspace(0,1,m),np.linspace(0,1,len(ws)),ws)
    def f(p):
        d=None
        for i in range(m-1):
            a,b=P_[i],P_[i+1]; ab=b-a; q=p.copy(); q[:,0]=0; bow=.10*(p[:,0]/.3)**2; q[:,1]+=bow; s=np.clip(((q-a)@ab)/(ab@ab),0,1); o=ln(q-a-s[:,None]*ab); w=W0[i]+(W0[i+1]-W0[i])*s; e=np.maximum(np.abs(p[:,0])-w,0); x=np.sqrt(o*o+e*e)-t; d=x if d is None else np.minimum(d,x)
        return d*.9
    return f,P_,W0
TP=[(.20,.10),(.36,-.02),(.47,-.22),(.54,-.46),(.62,-.70)]; tf,tP,tW=strip(TP,[.17,.27,.31,.33,.30],.024)
def tr_c(p,N,A,cv):
    e,i,j,h=scale_uv(1.-p[:,2],p[:,0]/.30,.30,.095,.118); k=mix(rgb('FFCF44'),rgb('EE8514'),sm(.1,.95,e)); k=mix(k,rgb('D5201E'),sm(.80,.88,e)); b=np.abs(np.modf((p[:,2]+3-.25*np.abs(p[:,0]))/.285)[0]-.5); k=mix(k,rgb('D5201E'),sm(.10,.085,b)); k=mix(k,rgb('FFF4DC'),sm(.020,.012,np.abs(b-.105))); return k*(.90+.2*fbm(p,20,6,2))[:,None],G0(p)
LTRAIN=[Shape(lambda p:tf(p)-scale_h(1.-p[:,2],p[:,0]/.30,.30,.095,.118,.007),tr_c)]
for i in range(2,len(tP),4):
    y,z=tP[i][1:]; w=tW[i]; LTRAIN.append(lk([(w-.02,y-.08,z+.03),(w+.07,y-.05,z-.05),(w+.09,y+.0,z-.19)],.062,.036,WH if (i//4)%2==0 else GD,20.+i,True,(0,1,.3)))
for i,x in enumerate(np.linspace(-.27,.27,7)): LTRAIN.append(lk([(x,.60-.10*(x/.3)**2,-.66),(x*1.1,.67-.10*(x/.3)**2,-.80),(x*1.15,.76,-.93+.05*abs(x))],.062,.034,[WH,RD,GD][i%3],40.+i,False,(1,0,0)))
for i,n in enumerate(range(3,len(tP)-3,5)):
    y,z=tP[n][1:]; LTRAIN.append(lk([(0,y,z+.02),(0,y+.10,z+.07),(0,y+.22,z+.02)],.070,.050,WH if i%2==0 else RD,60.+i,False,(1,0,0)))
LTRAIN+=[lk([(0,.58,-.60),(0,.80,-.62),(0,.96,-.40),(0,.92,-.16)],.100,.075,GD,71.,False),lk([(.03,.80,-.58),(.10,.98,-.40),(.10,1.02,-.14)],.075,.055,WH,72.,True)]
Q={'LBody':PT(LBODY,(-.80,-.46,-.01),(.80,.46,1.26),.0076,15000,1.15,.016,aow=.65),'LHood':PT(LHOOD,(-1.06,-.98,-.48),(1.06,1.06,1.66),.0120,4600,1.25,.024,aow=.55,locks=LHOOD),'LTrain':PT(LTRAIN,(-.50,.10,-1.05),(.50,1.12,.20),.0105,1100,.75,.022,aow=.6,locks=LTRAIN)}
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); only=sys.argv[2].split(',') if len(sys.argv)>2 else list(Q); q={k:dict(Q[k]) for k in only}
    if T<=1024:
        for v in q.values(): v['h']*=1.35
    for v in q.values():
        if "locks" in v: v["low"]=with_locks(v["locks"],v['lo'],v['hi'],v['h'],v['tris']); v['round']=True
    lo,files=finish(q,T,'lion' if T>1024 else 'lion2t','out',None,.8)
    if T>1024:
        webp(files,'out/lion'); export([lo['LHood'],lo['LTrain']],'out/lion.glb'); skin_export(lo['LBody'],LBODY,files,'LBody','out/lion_body.glb'); lo['LBody'].location.x+=0
    if 'LHood' in lo: lo['LHood'].location=(0,0,1.241)
    if 'LTrain' in lo: lo['LTrain'].location=(0,0,.973)
    heroes(['hero_rogue']); sc=bpy.context.scene
    for o in bpy.data.objects:
        if o.name.startswith('Ico'): o.hide_render=True
    for n,(az,el) in dict(a=(20,8),b=(205,14),c=(180,50)).items(): shot(f'/tmp/cos/l_{n}.png',(0,.05,1.28),6.6,az,el,(760,900),62,10)
