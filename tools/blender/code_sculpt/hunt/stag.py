"""The Bone Stag (Hunter's Week, the one-week event): a great stag of bone that charges through the Wildwood. Pieces: body (ribs round a spirit light, spine, hips,
a saddle of moss), neck (a mane of moss), head (skull), one antler (worn twice, each can snap off), jaw, front leg and shin, back leg and shin (worn twice each).
Front -y, z up, metres; each piece's 0,0,0 is the joint it turns on."""
from comps import *
import sys, build
_ao=build.ao; _cur=[None]; _grad=build.grad
def alone(): build.paint.__globals__['ao']=lambda fs,P,N,ds=(.02,.05,.1,.18,.3):_ao([_cur[0]],P,N,ds)
def _g(f,P,e=.003): _cur[0]=f; return _grad(f,P,e)
build.paint.__globals__['grad']=_g
BONE=bonec('FBF2DC','B79B72',2.); IV=bonec('FFFAEC','D6C199',5.); OLD=bonec('E2D0A8','8E7450',8.); GL=rgb('8CFFD6'); GL2=rgb('E4FFF4')
def glowc(s=1.): return lambda p,N,A,cv:(lambda k:(k,k*s))(mix(GL,GL2,sm(.35,.75,fbm(p,7,4,3))))
def moss(p,N,A,cv):
    f=fbm(p,9,3,3); k=mix(rgb('1E4A2C'),rgb('6FA43C'),sm(.25,.72,f)); k=mix(k,rgb('B9D65A'),.75*sm(.45,1.,N[:,2])*sm(.45,.7,fbm(p,22,8,2))); return k,G0(p)
def leafc(p,N,A,cv):
    f=fbm(p,6,13,2); k=mix(rgb('A8350F'),rgb('F08A22'),sm(.3,.7,f)); return mix(k,rgb('FFC85A'),.6*sm(.2,1.,cv)),G0(p)
def leaf(c,L,w,R): # a small pointed leaf along local y
    c=tuple(c)
    def f(p):
        q=loc(p,c,R); t=np.clip(q[:,1]/L+.5,0,1); wd=w*np.clip(np.sin(t*PI),0,1)**.8; return np.maximum(np.maximum(np.abs(q[:,0])-wd,np.abs(q[:,2]+.25*np.abs(q[:,0])-.05*L*np.sin(t*PI))-.010),np.abs(q[:,1])-L/2)*.75
    m=Shape(f,leafc,0.,c,(L*.62,)*3); v=[]; h=.012
    for y,x in ((-.5,0),(-.22,.80),(.12,1.),(.5,0)):      # its own clean low mesh: a folded blade
        z=.05*L*np.sin((y+.5)*PI)
        for sg in (1,-1): v+=[(-w*x,y*L,z-.25*w*x+sg*h),(0,y*L,z+sg*h),(w*x,y*L,z-.25*w*x+sg*h)]
    t=[]
    for i in range(3):
        a,b=i*6,(i+1)*6
        for o in (0,3):
            for k in (0,1): q=(a+o+k,a+o+k+1,b+o+k+1,b+o+k); t+=[(q[0],q[1],q[2]),(q[0],q[2],q[3])]
        for k in (0,2): q=(a+k,b+k,b+k+3,a+k+3); t+=[(q[0],q[1],q[2]),(q[0],q[2],q[3])]
    v=np.array(v,np.float32)@np.asarray(R).T+V(*c); m.low=fixn((v.astype(np.float32),np.array(t,np.int32)),f); return m
def hide(p,f): return f+.010*(fbm(p,14,3,2)-.5)
# ---- body: 0,0,0 = the floor under its middle. Shoulders at y -.62, hips at y .66
RC=(0,-.20,1.28); RR_=V(.355,.62,.40)
def hoops(p):
    q=p-V(*RC); x=np.abs(q[:,0]); d=[]
    for i,y in enumerate((-.44,-.27,-.09,.09,.26,.42)):
        k=np.sqrt(max(1-(y/.66)**2,.05)); rx,rz=RR_[0]*k,RR_[2]*k; yy=q[:,1]-y-.16*(q[:,2]/.40); r=np.sqrt((q[:,0]/rx)**2+(q[:,2]/rz)**2); e=(r-1)*(rx+rz)*.5; w=.046-.004*i
        g=sm(.17,.0,x)*sm(-.05,-.30,q[:,2])*.05*(i>2)      # (the last ribs do not meet below)
        d.append(np.sqrt((e*1.15)**2+yy**2)-w+g)
    return un(d)*.92
def spine(p): return un([ell(p,(0,y,1.69-.05*np.cos((y+.05)*2.2)+.02*(i%2)),(.075,.070,.085)) for i,y in enumerate(np.linspace(-.66,.80,13))]+[cap(p,(0,y,1.72),(0,y+.05,1.83-.05*abs(y+.35)),.032,.018) for y in np.linspace(-.60,.62,9)],.03)
def hips(p): q=mir(p); return un([ell(p,(0,.70,1.52),(.20,.21,.16)),ell(q,(.20,.66,1.44),(.12,.17,.15),rot(.3,.2,0)),cap(q,(.10,.55,1.62),(.24,.72,1.50),.075,.085)],.06)
def shoulder(p): q=mir(p); return un([ell(q,(.285,-.56,1.42),(.080,.17,.27),rot(-.25,-.12,0)),sph(q,(.29,-.60,1.20),.120)],.05)
def core(p): return ell(p,(0,-.20,1.28),(.265,.46,.285))+.03*(fbm(p,5,3,2)-.5)
def core_c(p,N,A,cv): f=fbm(p,5.,4,3); v=np.abs(fbm(p,7.,12,2)-.5); k=mix(rgb('1E8F7A'),GL,sm(.3,.7,f)); k=mix(k,GL2,sm(.07,.0,v)); return k,k
def saddle(p):   # moss grown over its back, hanging down the sides in tongues
    a=np.arctan2(p[:,0],p[:,2]-1.28); y=p[:,1]; r=np.sqrt((p[:,0]/.375)**2+((p[:,2]-1.28)/.455)**2); e=(r-1.03)*.40; L=.62+.24*np.sin(y*13+np.sign(p[:,0])*1.3)+.12*np.sin(y*29); d=np.maximum(np.abs(e)-.040-.022*fbm(p,16,5,2),(np.abs(a)-L)*.34)
    return np.maximum(d,np.abs(y-.02)-.56-.05*np.sin(a*9))*.8
def tailf(p): return un([ell(p,(0,.90,1.50),(.075,.10,.075)),ell(p,(0,.99,1.46),(.055,.09,.06))],.03)
BODY=[Shape(core,core_c),Shape(hoops,BONE),Shape(spine,IV,.02),Shape(hips,BONE,.03),Shape(shoulder,BONE,.02),
 Shape(lambda p:un([cap(p,(0,-.74,1.20),(0,-.20,.87),.050,.036)],.02),BONE,.02),Shape(saddle,moss),
 Shape(lambda p:un([ell(p,(0,1.02,1.40),(.085,.10,.16),rot(.5,0,0)),ell(p,(0,1.05,1.24),(.05,.06,.12))],.05)+.02*fbm(p,18,3,2),moss),Shape(tailf,OLD)]
rs=np.random.RandomState(4)
for i in range(13):
    y=-.46+.92*i/12.; s=1 if i%2 else -1; a=s*(.12+.62*rs.rand()); c=(.40*np.sin(a),y,1.28+.51*np.cos(a)); BODY.append(leaf(c,.27,.085,rot(0,a,rs.rand()*3)))
for x,y,z,r in ((.16,.30,1.735,.075),(.23,.20,1.68,.055),(-.19,-.06,1.735,.080),(-.26,-.16,1.66,.052)):    # foxfire caps on its back
    BODY+=[Shape(lambda p,x=x,y=y,z=z,r=r:U(cap(p,(x,y,z-.03),(x*1.15,y,z+r),r*.34),np.maximum(ell(p,(x*1.18,y,z+r),(r,r,r*.72)),(z+r*.8)-p[:,2]),.01),glowc(.9),0.,(x*1.1,y,z+.03),(r*1.5,r*1.5,r*2.2))]
# ---- neck: 0,0,0 = its foot (on the body at 0,-.62,1.50). It runs up and forward to 0,-.40,.62
NK=curve([(0,.06,-.02),(0,-.16,.12),(0,-.30,.34),(0,-.40,.62)],6)
def neckf(p): return un([ell(p,NK[i],(.092-.0012*i,.088,.072),rot(.9-.03*i,0,0)) for i in range(0,len(NK),2)]+[tube(p,NK,[.062]*len(NK))]+[cap(p,NK[i],tuple(V(*NK[i])+V(0,.13,.07)),.030,.016) for i in range(2,len(NK),3)],.02)
def tongue(c0,c1,c2,w,col=moss,k=0.): return flame([c0,c1,c2],w,w*.42,col,k,6,False,(0,-.5,1.) if abs(c0[0])<.02 else (0,1,.2),0.)
NECK=[Shape(neckf,IV)]
for i in range(9):          # the mane: tongues of moss down both sides and the chest
    t=i/8.; b=V(*NK[int(t*(len(NK)-1))])
    for s in (-1,1):
        o=V(s*(.075+.02*(i%2)),.02,0); NECK.append(tongue(tuple(b+o),tuple(b+o+V(s*.085,-.02,-.17)),tuple(b+o+V(s*(.05+.03*(i%3)),-.06-.02*(i%2),-.40-.06*(i%2))),.082))
for i in range(5):
    b=V(*NK[2+i*3]); x=.05*((i%2)*2-1); NECK.append(tongue(tuple(b+V(x,-.07,0)),tuple(b+V(x*1.5,-.17,-.15)),tuple(b+V(x*.6,-.17,-.40)),.085))
NECK+=[leaf(tuple(V(*NK[j])+V(s*.15,-.05,-.08)),.18,.058,rot(.6,s*.9,s*.7*j)) for j,s in ((3,1),(7,-1),(11,1),(15,-1),(16,1))]
# ---- head: 0,0,0 = the top of the neck. A deer's skull, long nose, great lit eyes
def skull(p):
    q=mir(p); d=U(ell(p,(0,-.10,.085),(.185,.225,.170)),ell(p,(0,-.40,-.005),(.108,.26,.098),rot(.24,0,0)),.12); d=U(d,ell(p,(0,-.625,-.055),(.082,.085,.066)),.05); d=U(d,cap(q,(.055,-.300,.120),(.225,-.120,.185),.046,.058),.035)
    d=U(d,cap(q,(.165,-.10,.02),(.095,-.36,-.045),.040,.030),.03); d=S(d,ell(q,(.150,-.215,.075),(.082,.088,.072),rot(0,0,.35)),.025); d=S(d,ell(q,(.036,-.665,-.015),(.026,.060,.030),rot(.3,0,.2)),.012); d=S(d,box(p,(0,-.40,-.150),(.055,.22,.055),.03),.03); return d+.006*(fbm(p,11,3,2)-.5)
def skull_c(p,N,A,cv): k,g=BONE(p,N,A,cv); q=mir(p); e=ln((q-V(.150,-.205,.075))/V(1.05,1.1,.95)); k=mix(k,rgb('0C1C1C'),sm(.104,.080,e)); return k,g
HEAD=[Shape(skull,skull_c),Shape(lambda p:ell(mir(p),(.146,-.210,.070),(.046,.052,.036),rot(0,-.35,.4)),glowc(1.)),
 Shape(lambda p:(lambda q:un([box(q,(.062,-.32-.052*i,-.098+.004*i),(.018,.021,.024),.008) for i in range(5)]))(mir(p)),IV),
 Shape(lambda p:un([cap(mir(p),(.100,-.02,.20),(.125,.02,.285),.062,.055)],.02),OLD,.03),Shape(lambda p:torus(mir(p),(.127,.022,.290),.050,.022,rot(.25,.35,0),2),IV,.01),
 Shape(lambda p:ell(p,(0,.06,.185),(.15,.12,.055))+.02*fbm(p,15,3,2),moss)]
for s in (-1,1):       # ears of leaf and moss
    HEAD.append(flame([(s*.16,.03,.10),(s*.30,.06,.14),(s*.43,.06,.07)],.075,.030,moss,0.,6,False,(0,.3,1.)))
HEAD+=[leaf((s*.12,.10,.21),.20,.06,rot(.3,s*.5,s*.6)) for s in (-1,1)]
# ---- jaw: 0,0,0 its hinge (at 0,-.06,-.02 of the head)
JAW=[Shape(lambda p:(lambda q:un([cap(q,(.115,-.02,.0),(.105,-.14,-.075),.036,.032),cap(q,(.105,-.14,-.075),(.030,-.50,-.085),.032,.030),ell(p,(0,-.535,-.075),(.055,.055,.032))],.02))(mir(p)),BONE),
 Shape(lambda p:(lambda q:un([box(q,(.068-.006*i,-.27-.050*i,-.045),(.014,.019,.022),.007) for i in range(4)]+[box(q,(.018,-.565,-.045),(.015,.012,.026),.007)]))(mir(p)),IV)]
# ---- antler: 0,0,0 its root (at .127,.022,.29 of the head), leaning out to +x. Foxfire on the tips, moss in the crooks
BEAM=[(0,0,0),(.13,.13,.17),(.34,.21,.40),(.60,.15,.64),(.76,-.02,.93)]
TINES=[([(.05,.04,.06),(.09,-.16,.16),(.08,-.27,.34)],.042),([(.16,.14,.21),(.20,-.03,.37),(.17,-.10,.57)],.042),([(.36,.21,.42),(.33,.10,.65),(.24,.07,.86)],.044),([(.52,.17,.565),(.78,.17,.66),(.98,.08,.83)],.040),([(.64,.11,.72),(.52,.02,.95),(.47,-.05,1.13)],.038)]
def ant_c(p,N,A,cv):
    k,g=IV(p,N,A,cv); r=ln(p); k=mix(rgb('A9865A')*(.75+.5*fbm(p*V(1,1,.4),13,3,2))[:,None],k,sm(.05,.45,r)); e=np.min([ln(p-V(*t)) for t in TIPS],0); h=sm(.20,.03,e); k=mix(k,mix(GL,GL2,sm(.10,.02,e)),h); return k,k*h[:,None]
ANT=[]; TIPS=[]
def branch(c,r0,r1,n=6):
    pts=curve(c,n); m=len(pts); rs_=[r0+(r1-r0)*(i/(m-1))**1.15 for i in range(m)]; cc,h=bb(pts,r0+.01); TIPS.append(pts[-1]); S_=Shape(lambda p:tube(p,pts,rs_,.004)+.006*(fbm(p*V(1,1,.5),20,3,2)-.5),ant_c,.02,cc,h)
    j=np.unique(np.linspace(0,m-1,8 if c is BEAM else 5).round().astype(int)); S_.low=tube_mesh([pts[i] for i in j],[rs_[i]*1.06 for i in j],7 if c is BEAM else 6); return S_
ANT.append(branch(BEAM,.078,.024,6))
for c,r in TINES: ANT.append(branch(c,r*1.25,.013,5))
def tipf(i): t=TIPS[i]; return Shape(lambda p,t=t:ell(p,(t[0],t[1],t[2]-.01),(.021,.021,.060)),glowc(1.),.02,tuple(t),(.05,.05,.08))
ANT+=[tipf(i) for i in range(len(TIPS))]
ANT+=[Shape(lambda p:un([ell(p,c,r) for c,r in (((.20,.17,.25),(.085,.060,.050)),((.46,.19,.50),(.095,.060,.050)),((.64,.11,.69),(.070,.055,.050)))])+.02*fbm(p,17,3,2),moss)]
for (x,y,z),L in (((.27,.19,.29),.26),((.50,.18,.49),.32),((.70,.05,.76),.24)): ANT.append(flame([(x,y,z),(x+.02,y+.01,z-L*.5),(x-.01,y,z-L)],.030,.016,moss,0.,5,False,(1,0,0)))    # lichen hanging from it
ANT+=[leaf((.40,.14,.52),.19,.06,rot(.4,.4,.8)),leaf((.58,.10,.72),.17,.055,rot(.2,-.5,-.6))]
# ---- front leg: 0,0,0 the shoulder; knee at 0,.02,-.52. Shin: 0,0,0 the knee, hoof's sole at z -.68
def knob(p,c,r): return sph(p,c,r)
LEGF=[Shape(lambda p:un([sph(p,(0,0,0),.112),cap(p,(0,0,-.02),(0,.05,-.26),.090,.062),cap(p,(0,.05,-.26),(0,.02,-.50),.060,.070),sph(p,(0,.02,-.52),.088)],.035),BONE),Shape(lambda p:ell(p,(0,.03,-.03),(.145,.15,.13))+.03*fbm(p,15,4,2)+np.maximum(0,.02-p[:,2]*.4)*.0,moss,.0,(0,.03,-.03),(.17,.18,.16))]
def hoof(p,z): q=p-V(0,-.045,z); x=np.abs(q[:,0]); return np.maximum(np.maximum(S(ell(q,(0,0,.02),(.115,.155,.145),rot(-.18,0,0)),box(q,(0,-.10,.0),(.013,.12,.12),.01),.01),-q[:,2]),q[:,2]-.13)
HOOFC=lambda z:(lambda p,N,A,cv:(lambda h,k:(mix(k,GL,h),mix(G0(p),GL,h)))(sm(z+.05,z+.0,p[:,2]),C('4A4038','221C1A',9,3)(p,N,A,cv)[0]))
def cannon(z,b=0.):     # the thin long bone, its fetlock and pastern
    return lambda p:un([cap(p,(0,0,-.02),(0,.03+b,z*.42),.066,.050),cap(p,(0,.03+b,z*.42),(0,.0,z*.78),.050,.055),sph(p,(0,.0,z*.79),.072),cap(p,(0,.0,z*.79),(0,-.045,z+.11),.056,.066)],.02)
def fetlock(z): return [flame([(s*.03,.05,z*.76),(s*.06,.13,z*.86),(s*.05,.12,z*.99)],.055,.025,moss,0.,5,False,(1,.2,0)) for s in (-1,1)]
SHF=[Shape(cannon(-.68),IV),Shape(lambda p:hoof(p,-.68),HOOFC(-.68),.0)]+fetlock(-.68)
# ---- back leg: 0,0,0 the hip; hock's bone at 0,.20,-.62 below it. Shin: from the hock, sole at z -.76
LEGB=[Shape(lambda p:un([sph(p,(0,0,0),.125),cap(p,(0,0,0),(0,-.20,-.32),.115,.085),sph(p,(0,-.21,-.34),.098),cap(p,(0,-.21,-.34),(0,.16,-.62),.080,.058),sph(p,(0,.18,-.64),.078),cap(p,(0,.18,-.62),(0,.28,-.56),.050,.036)],.035),BONE),
 Shape(lambda p:ell(p,(0,-.05,-.07),(.155,.19,.18),rot(-.4,0,0))+.03*fbm(p,15,4,2),moss,0.,(0,-.05,-.07),(.18,.22,.22))]
SHB=[Shape(cannon(-.72,-.01),IV),Shape(lambda p:hoof(p,-.72),HOOFC(-.72),0.)]+fetlock(-.72)
W=dict(edge=.012,edge_k=.28,aow=.85)
def P(comps,lo,hi,h,tris,res=1.,cage=.03):
    f,c=model(comps); d=dict(f=f,col=c,lo=lo,hi=hi,h=h,tris=tris,res=res,cage=cage,**W)
    if any(hasattr(s,'low') for s in comps): d['low']=lambda:fixn(with_locks(comps,lo,hi,h,tris),f); d['round']=True
    return d
Q={'SBody':P(BODY,(-.62,-1.0,.74),(.62,1.22,2.02),.0125,2700,.9),'SNeck':P(NECK,(-.36,-.66,-.46),(.36,.28,.80),.0105,900,.8,.022),'SHead':P(HEAD,(-.48,-.76,-.20),(.48,.24,.40),.0085,1500,1.1,.018),
 'SJaw':P(JAW,(-.18,-.62,-.16),(.18,.06,.06),.0075,300,.9,.014),'SAnt':P(ANT,(-.10,-.36,-.10),(1.06,.32,1.22),.0088,500,.9,.016),
 'SLegF':P(LEGF,(-.18,-.16,-.64),(.18,.22,.18),.0095,420,.8,.02),'SShinF':P(SHF,(-.15,-.22,-.70),(.15,.20,.10),.0085,460,.8,.016),
 'SLegB':P(LEGB,(-.20,-.34,-.76),(.20,.34,.20),.0095,480,.8,.02),'SShinB':P(SHB,(-.15,-.22,-.74),(.15,.20,.10),.0085,460,.8,.016)}
AT=dict(SBody=(0,0,0),SNeck=(0,-.62,1.50),SHead=(0,-1.02,2.12),SJaw=(0,-1.08,2.10),SAnt=(.127*1.15,-1.0,2.45),SLegF=(.29,-.60,1.20),SShinF=(.29,-.58,.68),SLegB=(.22,.68,1.40),SShinB=(.22,.86,.76))
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); only=sys.argv[2].split(',') if len(sys.argv)>2 else list(Q); q={k:Q[k] for k in only}; full=len(only)==len(Q)
    lo,files=finish(q,T,'stag' if full and T>1000 else 'st_'+only[0],'out',None,.8)
    if full and T>1000: export(list(lo.values()),'out/stag.glb')
    import bpy
    for n in lo: lo[n].location=AT[n]
    if len(only)>1:
        for n in ('SHead','SJaw','SAnt'):
            if n in lo: lo[n].scale=(1.15,)*3
        for n in ('SAnt','SLegF','SShinF','SLegB','SShinB'):
            if n in lo: o=lo[n].copy(); bpy.context.collection.objects.link(o); o.location=(-AT[n][0],AT[n][1],AT[n][2]); s=lo[n].scale[0]; o.scale=(-s,s,s)
        c,d=(0,-.1,1.6),8.2
        a=[('/tmp/s1.png',c,d,28,14),('/tmp/s2.png',c,d,-32,48),('/tmp/s3.png',c,d,150,30)]
    else: c=tuple(np.array(AT[only[0]])+(np.array(q[only[0]]['lo'])+np.array(q[only[0]]['hi']))/2); d=3.0*max(np.array(q[only[0]]['hi'])-np.array(q[only[0]]['lo'])); a=[('/tmp/s1.png',c,d,28,14),('/tmp/s2.png',c,d,-32,48),('/tmp/s3.png',c,d,150,30)]
    for x in a: shot(*x,(700,700),50,8)
