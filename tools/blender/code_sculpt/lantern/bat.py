"""Blood Moon (event, free row): a lord of bats. MBody = a midnight coat with an ember waistcoat, a tall collar and a tail cut like
wings, MBat = the great bat worn as a hood, its fangs over the hero's brow, MWing = two bat wings with moonlight in the skin."""
from frost import *
FUR=[(0,'1C0A24'),(.30,'421C44'),(.65,'7A3A66'),(.95,'C88090')]; CHF=[(0,'5A2A34'),(.35,'B0685C'),(.75,'F0B48C'),(.98,'FFE6C4')]
STR_=[(0,'5E1C30'),(.35,'C24E3A'),(.70,'FF9A54'),(.98,'FFE0A8')]
RUF=[(0,'4A2048'),(.35,'8E3E62'),(.70,'E07858'),(.98,'FFC890')]
CLO=hide('3E2B52','130A1C',3.,8.); CLD=hide('2C2036','0C0712',5.,9.); EMB=silk_c('F0503A','7E1220',7.,4.); GLD=metal('FFCE6A','9A5312',3.); MOO=glow('FFE9B0','FF8A2A',.85); NAIL=bonec('FFEFD2','B98B66',4.)
fe,fk=folds(SH,HD,.25,.006),folds((.150,0,.56),(.170,0,.0),.27,.006,60.,.07)
def ang(p,k=1.12): return np.sqrt(p[:,0]**2+(p[:,1]*k)**2),np.arctan2(p[:,0],-p[:,1])
def coat_(p): d=tor(p)-.012; q=mir(p); return S(d,U(cap(p,(0,-.30,1.17),(0,-.30,.60),.165,.120),box(p,(0,-.40,.60),(.10,.2,.05),.02),.02),.012)
def coat__c(p,N,A,cv): k,g=CLO(p,N,A,cv); v=tor(p)-.012; e=np.abs(cap(p,(0,-.30,1.17),(0,-.30,.60),.165,.120)-.012); return mix(k,rgb('F2B04E'),sm(.012,.007,e)*(p[:,1]<-.05)),g
def vest(p,N,A,cv): k,g=EMB(p,N,A,cv); q=mir(p); u=np.abs(np.modf((p[:,2]+q[:,0]*1.)/.052+20)[0]-.5); w=np.abs(np.modf((p[:,2]-q[:,0]*1.)/.052+20)[0]-.5); k=mix(k,rgb('8C1626'),.55*sm(.42,.47,np.maximum(u,w))); return mix(k,rgb('3A0810'),sm(.010,.004,q[:,0])*.8),g
def tails_(p):       # the coat's skirt: a bat's wing, five ribs and a scalloped edge, open in front
    r,a=ang(p,1.10); z=p[:,2]; n=8; u=a*n/(2*PI); f=np.abs(np.modf(u+20.5)[0]-.5)*2; lo=.150+.115*(1-f**2)*1.0+.10*sm(1.2,.4,np.abs(a)); R=.248+.42*(.63-z)+.014*f; e=np.maximum(z-.645,lo-z); e=np.maximum(e,(.30+.30*np.clip(.60-z,0,1)-np.abs(a))*.24); return np.maximum(np.abs(r-R)-.013-.010*sm(.90,1.,f),e)*.70
def tails_c(p,N,A,cv):
    r,a=ang(p,1.10); z=p[:,2]; R=.248+.42*(.63-z); f=np.abs(np.modf(a*8/(2*PI)+20.5)[0]-.5)*2; inn=sm(.0,-.006,r-R); k,g=CLO(p,N,A,cv); lo=.150+.115*(1-f**2)+.10*sm(1.2,.4,np.abs(a)); t=sm(.55,.0,(z-lo)/.36); k=mix(k,rgb('8E2038'),.55*t); k=mix(k,rgb('E0803C'),sm(.020,.011,z-lo)); m,_=EMB(p,N,A,cv); return mix(k,m,inn),g
def cuff(p): s,r,a=axis(mir(p),EL,WR); L=.055+.055*np.abs(np.sin(a*2.5)); return np.maximum(np.abs(r-(.088+.26*np.clip(.225-s,0,1)))-.013,np.maximum(L-s,s-.240))*.8
MB=[Part(lambda p:arms(p)-.004-fe(p),CLO,ARM),Part(lambda p:legs(p)-fk(p),CLD,leg_wt),Part(lambda p:tor(p)+.004,vest,apr),Part(coat_,coat__c,torso),Part(tails_,tails_c,skirt),
 Part(lambda p:torus(p*V(1,1.14,1),(0,0,.650),.258,.026,None,2),CLD,w1('hips')),Part(paw,CLD,HAND),Part(cuff,lambda p,N,A,cv:(lambda s,r,a,k:(mix(k,rgb('F2B04E'),sm(.018,.010,np.minimum(s-.055-.055*np.abs(np.sin(a*2.5)),9))),G0(p)))(*axis(mir(p),EL,WR),EMB(p,N,A,cv)[0]),FORE),Part(pawc,NAIL,HAND),
 Part(lambda p:wboot(p,.0),CLD,FOOT),Part(lambda p:np.maximum(np.abs(ln((mir(p)[:,:2]-V(.171,.008)))-.112-.10*np.clip(p[:,2]-.17,0,1))-.013,np.maximum(p[:,2]-.27-.035*np.cos(np.arctan2(mir(p)[:,0]-.171,-p[:,1]))*1.,.155-p[:,2]))*.85,EMB,SHIN),Part(lambda p:un([cap(mir(p),(.172+x,-.205,.050),(.172+x*1.2,-.292,.024),.026,.005) for x in (-.055,.055)]),NAIL,FOOT,0.,(0,-.25,.04),(.28,.08,.06))]
def pdb(k):
    c=V(.312+.040*k,0,1.080-.060*k); rr=.160-.014*k
    def f(p): q=mir(p); a=np.arctan2(q[:,1],q[:,0]-.22); lo=c[2]-.050+.030*np.abs(np.sin(a*3.+.0))-.42*(q[:,0]-c[0]); return np.maximum(np.abs(ell(q,tuple(c),(rr*1.10,rr*1.20,rr*.90),rot(0,.42,0)))-.014,lo-q[:,2])*.88
    def e(p): q=mir(p); a=np.arctan2(q[:,1],q[:,0]-.22); return q[:,2]-(c[2]-.050+.030*np.abs(np.sin(a*3.+.0))-.42*(q[:,0]-c[0]))
    return f,e
def lac(p,N,A,cv): t=N[:,2]*.7-N[:,1]*.35; k=mix(rgb('14081C'),rgb('5A3266'),sm(-.3,.8,t+.25*(fbm(p,8,2,2)-.5))); k=mix(k,rgb('F0B0B8'),.6*sm(.80,.94,t)); return k,G0(p)
def embr(base,F,w=.016):
    def c(p,N,A,cv): k,g=base(p,N,A,cv); e=F(p); m=sm(w,w*.55,e); h=sm(w*3.5,w,e); k=mix(k,rgb('C2361E'),h*.55); K=mix(rgb('FF7A28'),rgb('FFE09A'),sm(.5,1.,N[:,2])); return mix(k,K,m),g+rgb('FF5A1E')*(h*.22)[:,None]+K*(m*.55)[:,None]
    return c
for k_ in (1,0): f_,e_=pdb(k_); MB.append(Part(f_,embr(lac,e_),shoulder,0.,(0,0,1.07-.05*k_),(.56,.24,.20)))
MB+=[P_(rhorn(P,r0,.005,lambda p,N,A,cv,u:(lambda k:(mix(k,rgb('FF8A34'),sm(.55,1.,u)),rgb('FF6A20')*(sm(.55,1.,u)*.6)[:,None]))(lac(p,N,A,cv)[0]),0,0,True,5,1.,6,2),shoulder) for P,r0 in (([(.330,.02,1.19),(.400,.05,1.30),(.500,.05,1.38),(.620,-.01,1.42)],.042),([(.375,.09,1.15),(.460,.15,1.23),(.560,.18,1.27),(.670,.15,1.28)],.034),([(.375,-.08,1.14),(.455,-.13,1.20),(.545,-.17,1.22),(.640,-.23,1.21)],.032))]
# the moon that holds the coat shut, on a chain, and buttons down the waistcoat
MC_=(0,-.275,1.045); MB+=[Part(lambda p:np.maximum(ln((p-V(*MC_))[:,[0,2]])-.066,np.abs(p[:,1]-MC_[1])-.022)*.95-.004,lambda p,N,A,cv:(lambda q:(lambda k:(k,k*.8))(mix(mix(rgb('FF9A3A'),rgb('FFF0C4'),sm(.07,.0,ln(q-V(-.015,.018)))),rgb('D4581C'),.75*un([0-sm(.016,.010,ln(q-V(x,y))-r) for x,y,r in ((.022,-.018,.010),(-.030,-.010,.004),(.012,.032,.004))])*-1)))((p-V(*MC_))[:,[0,2]]),w1('chest'),0.,MC_,(.08,.04,.08)),
 Part(lambda p:torus(p,MC_,.074,.013,None,1),GLD,w1('chest'),0.,MC_,(.10,.03,.10)),Part(lambda p:un([sph(p,(0,-.262+.02*abs(i-1),.93-.085*i),.019) for i in range(4)]),GLD,apr,0.,(0,-.25,.80),(.03,.04,.17)),Part(lambda p:np.maximum(box(p,(0,-.248,.650),(.060,.026,.045),.012),-box(p,(0,-.275,.650),(.036,.03,.022),.006)),GLD,w1('hips'),0.,(0,-.25,.65),(.08,.04,.06))]
MB+=chain([(-.17,-.215,1.10),(-.10,-.262,1.050),(-.06,-.275,1.040)],GLD,.017,.006,.008,w1('chest'),6,True)
for i in range(11):      # a ruff of fur inside the collar's foot
    a=2*PI*(i+.5)/11; d=V(np.sin(a),-np.cos(a)*.88,0); s=V(np.cos(a),np.sin(a),0); c=V(0,0,1.150)+d*.150; k_=.75+.25*abs(np.sin(a))
    if abs(np.sin(a/2))>.35: MB.append(P_(lk([tuple(c),tuple(c+d*.12*k_+V(0,0,.012)),tuple(c+d*.24*k_-V(0,0,.09))],.075,.030,FUR,30.+i,False,tuple(s)),shoulder))
# ================================================================ the bat
def bh(p): d=hdome(p)-.006; d=U(d,ell(p,(0,-.40,.86),(.330,.230,.170)),.10); d=U(d,ell(p,(0,-.60,.805),(.170,.140,.105)),.06); return opening(p,d,.405,.330)
def bh_s(p): return shag(p@DN+2.,p[:,0]/.30,.30,.160,.115,p,3.)
def bh_f(p): e,i,j,h,_=bh_s(p); return bh(p)-.036*np.clip(e,0,1)**1.7*h*sm(-.40,-.15,p[:,1])-.006*fbm(p*V(1,.35,.35),34,3,2)
def bh_c(p,N,A,cv):
    e,i,j,h,sr=bh_s(p); st=fbm(p*V(1,.22,.22),36,3,3); q=mir(p); t=.16+.36*e+.66*(sr-.5)+.18*hsh(i*7+j,4.)+.10*sm(-.4,.8,N[:,2]); k=ramp(FUR,t); w_=.115+.05*np.sin((p@DN)*7)+.10*(sr-.5); k=mix(k,ramp(STR_,t+.10),sm(w_+.035,w_-.035,q[:,0])*sm(-.30,-.10,p[:,1]))      # a pale stripe down its back
    fz=ell(q,(.10,-.62,.86),(.235,.20,.155)); k=mix(k,ramp(CHF,.35+.7*(st-.5)+.25*sm(-.2,.8,N[:,2])),sm(.05,-.05,fz+.06*(st-.5))*(p[:,1]<-.34)); return mix(k,rgb('1A0A14'),inside(p)),G0(p)
BE=(.205,-.555,.955); BT=[Shape(bh_f,bh_c),Shape(lambda p:sph(mir(p),BE,.092),lambda p,N,A,cv:(lambda q,r:(lambda k:(mix(k,rgb('FFFFFF'),sm(.020,.013,ln(q-V(.180,1.000)))),mix(k,rgb('000000'),sm(.050,.042,np.abs((q[:,0]-.200)/.42)+0*r))*.75))(mix(mix(rgb('FFE070'),rgb('FF6A1E'),sm(.02,.085,r)),rgb('1A0608'),sm(.060,.050,np.sqrt(((q[:,0]-.200)/.42)**2+((q[:,1]-.950)/1.15)**2)))))(mir(p)[:,[0,2]],ln(mir(p)[:,[0,2]]-V(.200,.950))),0.,(0,BE[1],BE[2]),(.31,.10,.10)),
 Shape(lambda p:(lambda q:np.maximum(np.abs(sph(q,BE,.104))-.016,-(q[:,2]-.972-.55*(q[:,0]-.20))))(mir(p)),lambda p,N,A,cv:(ramp(FUR,.30+.5*sm(-.2,.9,N[:,2])),G0(p)),0.,(0,BE[1],BE[2]+.02),(.33,.13,.13)),
 Shape(lambda p:U(U(ell(p,(0,-.735,.850),(.058,.045,.045)),ell(p,(0,-.700,.925),(.040,.026,.085),rot(-.30,0,0)),.02),ell(mir(p),(.055,-.725,.842),(.036,.036,.030)),.012),lambda p,N,A,cv:(mix(rgb('8E3A46'),rgb('F59A86'),sm(-.4,.8,N[:,2]*.6-N[:,1]*.5)),G0(p)),0.,(0,-.72,.88),(.11,.08,.13))]
BT+=[rhorn([(.110,-.655,.740),(.118,-.690,.660),(.104,-.672,.555)],.036,.005,lambda p,N,A,cv,u:NAIL(p,N,A,cv),0,0,True,4,1.,7,2),rhorn([(.045,-.700,.745),(.046,-.712,.70),(.044,-.704,.660)],.018,.004,lambda p,N,A,cv,u:NAIL(p,N,A,cv),0,0,True,3,1.,5,2)]
# its ears: huge, cupped, the skin inside lit like the moon through a wing
def ear(a,b,w,face,dp,th=.022,m=True):
    """a cupped leaf from a to its point b, w wide, hollow on the side `face` looks to"""
    a,b=V(*a),V(*b); L=np.linalg.norm(b-a); z=(b-a)/L; f=V(*face); f=f-z*(f@z); f/=np.linalg.norm(f); R=np.stack([np.cross(z,f),z,f],-1).astype(np.float32); W=lambda t:w*np.maximum(np.sin(PI*(.16+.84*np.clip(t,0,1))),0)**.75*(1-.10*t)+.004
    def f_(p): q=(mir(p)-a)@R; t=q[:,1]/L; ww=W(t); x=np.abs(q[:,0])/np.maximum(ww,.01); sh=np.abs(q[:,2]-dp*(np.minimum(x,1.2)**2-1)*np.clip(ww/w,0,1))-th*(1-.35*np.clip(x,0,1)); return np.maximum(np.maximum(sh*.62,(np.abs(q[:,0])-ww)*.62),np.maximum(-q[:,1],q[:,1]-L)*.9)
    def c(p,N,A,cv):
        q=(mir(p)-a)@R; t=q[:,1]/L; x=q[:,0]/np.maximum(W(t),.02); n=N.copy(); n[:,0]=np.where(p[:,0]<0,-n[:,0],n[:,0]); fr=sm(.02,.30,(n@R[:,2]))*sm(.98,.80,np.abs(x)); v=np.abs(np.modf((t*4.2+np.abs(x)*.9)+20)[0]-.5); ve=np.maximum(sm(.40,.47,v)*sm(.06,.20,np.abs(x)),sm(.06,.02,np.abs(x))); K=mix(rgb('7E2434'),rgb('FF9A54'),np.clip(1.15-.75*np.abs(x)-.35*np.abs(t-.45),0,1)); K=mix(K,rgb('7A1E30'),ve*.55); st=fbm(np.stack([x*9,t*2,x*0],-1),1.,5,3); k=ramp(FUR,.15+.55*t+.7*(st-.5)+.25*sm(-.2,.8,N[:,2])); return mix(k,K,fr),K*(fr*.34)[:,None]
    P=np.array([V(*a),V(*b),a+R[:,0]*w,a-R[:,0]*w,b+R[:,0]*w*.4,a+z*L*.5+R[:,0]*w,a+z*L*.5-R[:,0]*w,a+z*L*.5-R[:,2]*(dp+.03)]); lo,hi=P.min(0)-.05,P.max(0)+.05; return Shape(f_,c,0.,(0,(lo[1]+hi[1])/2,(lo[2]+hi[2])/2),(max(abs(lo[0]),abs(hi[0])),(hi[1]-lo[1])/2,(hi[2]-lo[2])/2))
BT+=[ear((.34,-.02,.86),(.86,-.02,1.62),.235,(-.25,-1,.18),.13)]
BT+=[lk([(.36,-.16,.96),(.40,-.24,1.10),(.52,-.24,1.24)],.060,.028,CHF,70.,True,(1,.0,-.5)),lk([(.30,-.13,1.00),(.32,-.21,1.12),(.38,-.22,1.22)],.050,.024,CHF,71.,True,(1,.0,-.5))]
BT+=[x for sd,a0,a1 in ((21,.80,2.5),(22,-2.5,-.80)) for x in rim(9,RUF,.195,.095,.042,sd,.16,.48,z0=.36,r=.45,rz=.42,a0=a0,a1=a1,y=-.33,J=.35)]
for i,(x,y,z,s) in enumerate([(0,-.30,1.04,1.),(-.09,-.24,1.03,.8),(.10,-.22,1.04,.85),(.02,-.08,1.07,1.),(-.12,-.04,1.05,.8),(.14,.02,1.05,.8),(.0,.14,1.06,.9)]): BT.append(lk([(x,y,z-.04),(x*1.4,y+.02,z+.12*s),(x*1.9,y+.14,z+.20*s),(x*2.1,y+.28,z+.18*s)],.075,.034,STR_ if abs(x)<.05 else FUR,80.+i,False,(1,.1,.1)))
MOC=V(0,.10,1.415); MOR=.300
def moon_c(p,N,A,cv):
    q=(p-MOC)[:,[0,2]]; r=ln(q)/MOR; n=fbm(np.stack([q[:,0],q[:,1],q[:,0]*0],-1),5.,3,4); k=mix(rgb('FFF0B8'),rgb('FF9A34'),sm(.05,.85,r+.55*(n-.5))); k=mix(k,rgb('E0401C'),sm(.70,1.02,r+.35*(n-.5))); cr=np.zeros(len(p),np.float32); hi=cr.copy()
    for x,y,R in ((.10,.09,.062),(-.13,.05,.045),(.03,-.12,.070),(-.09,-.13,.028),(.17,-.06,.030),(-.05,.17,.036),(-.19,-.06,.024),(.13,.19,.022)): d=ln(q-V(x,y)); cr=np.maximum(cr,sm(R,R*.72,d)); hi=np.maximum(hi,sm(.012,.0,np.abs(d-R*1.05))*sm(-.3,.8,-(q[:,1]-y)/R))
    k=mix(k,rgb('B8401E'),cr*.62); k=mix(k,rgb('FFFBE0'),hi*.6); cl=sm(.60,.68,fbm(np.stack([q[:,0]*.45,q[:,1]*2.2,q[:,0]*0],-1),4.,8,3)); k=mix(k,rgb('5A1226'),cl*.75); f=sm(.35,.55,np.abs(N[:,1])); k=mix(rgb('8E2016'),k,f); return k,k*(.82-.35*cl)[:,None]
MO_S=Shape(lambda p:(lambda q:np.maximum(ln(q[:,[0,2]])-MOR,np.abs(q[:,1])-.030-.050*np.sqrt(np.clip(1-(ln(q[:,[0,2]])/MOR)**2,0,1)))*.85)(p-MOC),moon_c,0.,tuple(MOC),(MOR+.03,.12,MOR+.03)); lv=lathe_mesh([(0,-.080),(MOR*.55,-.068),(MOR*.90,-.045),(MOR*1.015,-.018),(MOR*1.015,.018),(MOR*.90,.045),(MOR*.55,.068),(0,.080)],24); MO_S.low=((lv[0]@np.stack([V(1,0,0),V(0,0,1),V(0,-1,0)],-1).astype(np.float32).T+MOC).astype(np.float32),lv[1]); BT.append(MO_S)
gh=lambda p,N,A,cv,u:GLD(p,N,A,cv)
BT+=[rhorn([(.0,.10,1.045),(.16,.10,1.08),(.300,.10,1.19),(.372,.10,1.36),(.365,.10,1.53),(.300,.10,1.67)],.050,.006,gh,0,0,True,5,1.,7,2),rhorn([(0,.0,1.04),(0,-.045,1.12),(0,-.055,1.22)],.050,.010,gh,0,0,False,4,1.,6,2)]
BT+=nape(15,FUR,.31,.080,.034,23,1.8,.49,.17)
# ================================================================ the wings
def wingpt(u,v): return V(u,.235+.30*u-.10*max(u-.55,0),v)      # the sheet the wing lies in
SHO,WRI=(.06,.02),(.62,.62); TIP=[(.84,1.10),(1.20,.66),(1.24,.06),(.94,-.46),(.48,-.66)]; ROOT=(.05,-.40)
PO=[SHO,(.30,.40),WRI]+TIP+[ROOT]
def wing_f(p):
    q=mir(p); uv=q[:,[0,2]]; d=poly2(PO,uv)
    for a,b,k in [(TIP[i],TIP[i+1],.60) for i in range(4)]+[(TIP[4],ROOT,.55)]: a,b=np.array(a),np.array(b); m=(a+b)/2; h=np.linalg.norm(b-a)/2; n=np.array([b[1]-a[1],-(b[0]-a[0])])/(2*h); n=n if n@(m-np.array([.45,.1]))>0 else -n; c=m+n*h*k; r=np.hypot(h,h*k); d=np.maximum(d,r-ln(uv-V(*c)))
    y=.235+.30*uv[:,0]-.10*np.maximum(uv[:,0]-.55,0); return np.maximum(np.abs(q[:,1]-y)-.013,d)*.90
def skin_c(p,N,A,cv):
    q=mir(p); uv=q[:,[0,2]]; r=ln(uv-V(*WRI)); a=np.arctan2(uv[:,1]-WRI[1],uv[:,0]-WRI[0]); rim_=np.clip(r/1.16,0,1); n=fbm(np.stack([uv[:,0],uv[:,1],uv[:,0]*0],-1),7.,3,3); w_=a*3.1+.16*np.sin(r*11+a*3)+.10*np.sin(r*23+a*7); f_=np.abs(np.modf(w_+20.5)[0]-.5); f2=np.abs(np.modf(w_+.22*sm(.45,1.,r)+.50+20.5)[0]-.5); vn=np.maximum(sm(.050,.018,f_*np.maximum(r,.15)),.8*sm(.040,.014,f2*np.maximum(r,.15))*sm(.42,.60,r)); k=mix(rgb('2E1026'),rgb('A62A34'),sm(.10,.62,rim_+.25*(n-.5))); k=mix(k,rgb('FF8E3C'),sm(.55,1.02,rim_+.22*(n-.5))); k=mix(k,rgb('5A1426'),vn*.55); g=sm(.30,1.,rim_)*(1-.5*vn); return k,k*(g*.55)[:,None]
WG=[Shape(wing_f,skin_c,0.,(0,.46,.24),(1.32,.36,.98))]
bone=lambda p,N,A,cv,u:(ramp(FUR,.12+.42*sm(-.5,.9,N[:,2]*.7+N[:,1]*.3)+.35*(fbm(p,16,3,2)-.5)),G0(p)); w3=lambda *a:[tuple(wingpt(u,v)) for u,v in a]
WG+=[rhorn([(.04,.20,.0)]+w3((.12,.12),(.30,.41),(.46,.49),WRI),.056,.034,bone,0,0,True,5,1.,6,2)]
for i,t in enumerate(TIP): t=np.array(t); w=np.array(WRI); m=(t+w)/2+np.array([.05,.03])*(1 if i<3 else .2); e=t+(t-w)/np.linalg.norm(t-w)*.045; WG.append(rhorn(w3(tuple(w),tuple(m),tuple(t),tuple(e)),.030,.008,bone,0,0,True,5,1.,5,3))
WG+=[rhorn([tuple(wingpt(.61,.62)),tuple(wingpt(.57,.77)+V(0,-.04,0)),tuple(wingpt(.46,.86)+V(0,-.09,0))],.036,.005,lambda p,N,A,cv,u:NAIL(p,N,A,cv),0,0,True,4,1.,6,2),Shape(lambda p:box(p,(0,.215,.02),(.10,.045,.13),.035),CLD,0.,(0,.215,.02),(.13,.07,.16))]
QM={'MBody':PT(MB,(-.86,-.50,-.01),(.86,.52,1.52),.0074,12000,1.15,.016,aow=.6,edge=.010,locks=MB),'MBat':PT(BT,(-1.10,-.86,-.30),(1.10,.90,1.76),.0118,4000,1.2,.024,aow=.55,locks=BT),'MWing':PT(WG,(-1.34,.10,-.80),(1.34,.72,1.24),.0105,3000,1.10,.020,aow=.4,locks=WG)}
if __name__=='__main__': build_set(QM,'bat',sys.argv,('hero_knight',),{'MBat':1.241,'MWing':.973},('MBody',))
