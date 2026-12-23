"""Silver Moon (event, Pass row): the wolf of the silver moon. YBody = a silver pelt under midnight armour, YHood = the wolf's head worn
over the hero's own, a new moon on its brow, YTail = a night-blue cape with the moon's phases on it and a great brush of a tail."""
from bat import *
SLV=[(0,'34447E'),(.26,'8298CC'),(.56,'D0DEF8'),(.85,'FFFFFF')]; SLD=[(0,'0A0E2C'),(.35,'1B2862'),(.70,'3A549E'),(.97,'A4BEF8')]; SLW=[(0,'A8BCE6'),(.30,'E2ECFF'),(.7,'FFFFFF')]
NAV=hide('2C4488','0A1230',3.,9.); NVD=hide('1C2A56','070B1C',5.,9.); STEEL=metal('DCE6FA','53648E',4.); ICE='9CD8FF'; LITE=glow('F6FBFF','9CC8FF',.85)
def edge_(base,F,w=.014,col='E4ECFF',g=0.):
    def c(p,N,A,cv): k,gl=base(p,N,A,cv); m=sm(w,w*.55,F(p)); return mix(k,rgb(col),m),gl+rgb(col)*(m*g)[:,None]
    return c
def furs(base,ax,row,wid,amp,s,st=SLV,lo=.18):
    def f(p): s_,a,r=ax(p); e,i,j,h,_=shag(s_,a,r,row,wid,p,s); return base(p)-amp*np.clip(e,0,1)**1.6*h-.004*fbm(p,40,s,2)
    def c(p,N,A,cv): s_,a,r=ax(p); e,i,j,h,sr=shag(s_,a,r,row,wid,p,s); return ramp(st,lo+.42*e+.75*(sr-.5)+.16*hsh(i*7+j,4.)+.12*sm(-.4,.8,N[:,2])),G0(p)
    return f,c
af_,ac_=furs(lambda p:arms(p)-.008,ax_(*AS,.11),.105,.070,.020,2.,SLD,.24); lf_,lc_=furs(lambda p:legs(p)-.010,ax_(*LS,.13),.105,.070,.020,3.,SLD,.24); tf_,tc_=furs(lambda p:tor(p)-.004,tx,.120,.085,.020,1.,SLW,.2)
def plate_(p):       # a breastplate cut high at the arms, its lower edge two crescents
    q=mir(p); d=ell(p,(0,-.004,.985),(.268,.246,.215)); lo=.835+.10*np.abs(q[:,0]-.0)*0-.075*np.sin(np.clip(q[:,0]/.22,0,1)*PI)+.0; d=np.maximum(d,(lo-p[:,2])*.9); d=np.maximum(d,p[:,2]-1.130); return np.maximum(d,-(ln((q-V(.300,0,1.10))*V(1,.8,1))-.130))-.014*sm(.05,.0,q[:,0])*(p[:,1]<0)
def plate_e(p): q=mir(p); lo=.835-.075*np.sin(np.clip(q[:,0]/.22,0,1)*PI); return np.minimum(np.minimum(p[:,2]-lo,np.abs(ln((q-V(.300,0,1.10))*V(1,.8,1))-.134)),1.130-p[:,2])
def faulds(p):       # the skirt: long pointed panels of night-blue cloth over the fur
    r,a=ang(p); n=7; u=a*n/(2*PI); f=u-np.floor(u+.5); z=p[:,2]; R=.258+.40*(.64-z)+.018*np.cos(f*PI); lo=.300+.17*(np.abs(f)*2)**1.4; return np.maximum(np.abs(r-R)-.015,np.maximum(np.maximum(z-.655,lo-z)*.8,(np.abs(f)-.475)*2*PI*.28/n))*.72
def faulds_c(p,N,A,cv):
    r,a=ang(p); u=a*7/(2*PI); i=np.floor(u+.5); f=u-i; z=p[:,2]; lo=.300+.17*(np.abs(f)*2)**1.4; k,g=NAV(p,N,A,cv); k=mix(k,rgb('E4ECFF'),sm(.020,.012,np.minimum(z-lo,(.475-np.abs(f))*.25))); x,y=f*2*PI*.33/7,z-.475; m=np.maximum(ln(np.stack([x,y],-1))-.036,-(ln(np.stack([x-.016,y-.010],-1))-.031)); w=sm(.003,-.002,m); return mix(k,rgb('F2F8FF'),w),g+rgb(ICE)*(w*.6)[:,None]
YB=[Part(tf_,tc_,apr),Part(af_,ac_,ARM),Part(lf_,lc_,leg_wt),Part(plate_,edge_(NAV,plate_e,.020),w1('chest')),Part(faulds,faulds_c,skirt),Part(lambda p:torus(p*V(1,1.13,1),(0,0,.668),.268,.028,None,2),NVD,w1('hips')),
 Part(lambda p:paw(p)-.014,lambda p,N,A,cv:(ramp(SLV,.30+.45*fbm(p,16,3,3)+.2*sm(-.3,.8,N[:,2])),G0(p)),HAND),Part(lambda p:pawc(p)-.004,NAIL,HAND),Part(lambda p:boot(p)-.010,lambda p,N,A,cv:(ramp(SLV,.30+.45*fbm(p,16,3,3)+.2*sm(-.3,.8,N[:,2])),G0(p)),FOOT),Part(lambda p:claw(p*V(1,.97,1))-.004,NAIL,FOOT)]
def vam(p): s,r,a=axis(mir(p),EL,WR); L=.055+.05*np.cos(a)**2; return np.maximum(np.abs(r-(.096+.05*sm(.10,.0,s)))-.014,np.maximum(L-.075-s,s-.150-.03*np.cos(a)))*.85
YB+=[Part(vam,edge_(STEEL,lambda p:(lambda s,r,a:.150+.03*np.cos(a)-s)(*axis(mir(p),EL,WR)),.022,'2C4488'),FORE),Part(lambda p:greave(p)-.012,edge_(STEEL,lambda p:np.minimum(.375-p[:,2],p[:,2]-.125),.022,'2C4488'),SHIN)]
# shoulders: a crescent-edged plate, and a mantle of long fur under it
def pdl(p): q=mir(p); return np.maximum(np.abs(ell(q,(.318,.0,1.040),(.172,.186,.138),rot(0,.42,0)))-.015,-(q[:,2]+.55*(q[:,0]-.318)-1.020))*.9
YB+=[Part(pdl,edge_(NAV,lambda p:mir(p)[:,2]+.55*(mir(p)[:,0]-.318)-1.020,.030),shoulder,0.,(0,0,1.05),(.52,.22,.18))]
STC2=lambda s,w,g=.6:cut(s,'5E86D8','DCEBFF','FFFFFF',w*.5,w,g)
F_f=np.stack([V(1,0,0),V(0,0,1),V(0,-1,0)],-1).astype(np.float32); F_b=np.stack([V(-1,0,0),V(0,0,1),V(0,1,0)],-1).astype(np.float32)
YB+=[STC2(slab(moon2(.092,14,.62,.40,2.35),(0,-.262,.985),F_f@rot(0,0,-.55) if False else F_f,.020,LITE,rd=.007,wt=w1('chest')),.035),P_(STC2(slab(star2(.034,4,.36),(0,-.268,1.030),F_f,.016,LITE,rd=.004),.012),w1('chest'))]
def pad_m(): 
    n=V(.62,-.40,.68); n/=np.linalg.norm(n); x=np.cross(V(0,0,1),n); x/=np.linalg.norm(x); return np.stack([x,np.cross(n,x),n],-1).astype(np.float32)
RP=pad_m(); YB+=[STC2(slab(moon2(.066,12,.62,.40,2.3),tuple(V(.318,0,1.040)+RP[:,2]*.158),RP,.014,LITE,True,.005,wt=shoulder),.024)]
for i in range(14):
    a=2*PI*(i+.5)/14; d=V(np.sin(a),-np.cos(a)*.86,0); s=V(np.cos(a),np.sin(a),0); k_=.62+.38*abs(np.sin(a)); c=V(0,0,1.165)+d*.150; YB.append(P_(lk([tuple(c),tuple(c+d*.14*k_+V(0,0,.005)),tuple(c+d*.25*k_-V(0,0,.12))],.085,.034,SLW if i%2 else SLV,40.+i,False,tuple(s)),shoulder))
for A_,B_,t,r,n,L,w,wt,sd in ((EL,WR,.62,.080,8,.120,.046,FORE,1),((.170,0,.36),(.171,.012,.10),.55,.100,8,.120,.050,SHIN,2)):
    for l in ruff(A_,B_,t,r,n,L,w,wt,sd,SLW): YB.append(l)
# ================================================================ the wolf
def wo(p):
    d=hdome(p)-.012; d=U(d,ell(p,(0,-.36,.90),(.340,.260,.180)),.10); d=U(d,cap(p*V(1,1,1.15),(0,-.50,.86*1.15),(0,-.93,.775*1.15),.200,.125),.08); q=mir(p); d=U(d,ell(q,(.085,-.92,.755),(.085,.105,.075)),.04); d=U(d,ell(q,(.20,-.50,1.005),(.130,.120,.060),rot(-.25,.45,0)),.04); return opening(p,d,.405,.345)
def wo_s(p): return shag(p@DN+2.,p[:,0]/.30,.30,.155,.105,p,3.)
def wo_f(p): e,i,j,h,_=wo_s(p); q=mir(p); m=sm(-.30,-.05,p[:,1]); return wo(p)-.036*np.clip(e,0,1)**1.7*h*m-.005*fbm(p*V(1,.35,.35),34,3,2)+.014*sm(.012,.0,np.abs(p[:,2]-.700-.05*np.clip(-p[:,1]-.6,0,1)))*(p[:,1]<-.62)
def wo_c(p,N,A,cv):
    e,i,j,h,sr=wo_s(p); st=fbm(p*V(1,.22,.22),36,3,3); q=mir(p); t=.20+.36*e+.66*(sr-.5)+.18*hsh(i*7+j,4.)+.10*sm(-.4,.8,N[:,2]); k=ramp(SLD,t+.06); k=mix(k,ramp(SLV,t+.12),sm(.33,.45,q[:,0]+.14*(sr-.5)))      # midnight down the back, silver at the sides
    d_=p-V(0,.05,.46); d_=d_/np.maximum(ln(d_),1e-4)[:,None]; fi=np.arctan2(d_[:,1],d_[:,2]); xx=np.arcsin(np.clip(d_[:,0],-1,1)); G_=np.zeros(len(p),np.float32)
    for f0,rr,kind in ((.16,.085,1),(.52,.105,1),(.98,.150,0),(1.44,.105,-1),(1.80,.085,-1)):      # the moon's phases, burning in the fur
        Q=np.stack([xx,fi-f0],-1); D=ln(Q)-rr; D=D if kind==0 else np.maximum(D,-(ln(Q-V(0,kind*rr*.62))-rr*.92)); D=D+.018*(sr-.5); G_=np.maximum(G_,sm(.010,-.008,D)); k=mix(k,rgb('6FB4FF'),.55*sm(.075,.0,D)*(p[:,1]>-.2))
    G_=G_*(p[:,1]>-.2); k=mix(k,rgb('F6FCFF'),G_)
    ft=.45+.75*(st-.5)+.25*sm(-.2,.8,N[:,2]); fz=sm(-.36,-.46,p[:,1]); kf=ramp(SLV,ft+.10); kf=mix(kf,ramp(SLD,ft+.05),sm(.075,.035,q[:,0]+.05*(st-.5)-.03*np.clip(-p[:,1]-.5,0,1))*sm(.80,.86,p[:,2])); kf=mix(kf,rgb('FFFFFF'),.8*sm(.84,.78,p[:,2]+.10*(st-.5))); k=mix(k,kf,fz); ml=sm(.012,.005,np.abs(p[:,2]-.700-.05*np.clip(-p[:,1]-.6,0,1)))*(p[:,1]<-.62); k=mix(k,rgb('1C2850'),ml*.8); return mix(k,rgb('0E1634'),inside(p)),rgb('B8DCFF')*(G_*.85*(1-inside(p)))[:,None]
WE=(.170,-.655,.935); WX=rot(0,.42,0)
def weye(p,N,A,cv): q=mir(p); r=ln((q-V(.165,-.72,.930))[:,[0,2]]); k=mix(mix(rgb('F4FCFF'),rgb('3CA0FF'),sm(.0,.055,r)),rgb('123A8A'),sm(.052,.070,r)); k=mix(k,rgb('06102A'),sm(.024,.017,r)); k=mix(k,rgb('FFFFFF'),sm(.015,.009,ln((q-V(.150,-.72,.952))[:,[0,2]]))); return k,k*.70
YH=[Shape(wo_f,wo_c),Shape(lambda p:sph(mir(p),WE,.074),weye,0.,(0,WE[1],WE[2]),(.27,.09,.09)),
 Shape(lambda p:(lambda q:np.maximum(np.abs(sph(q,WE,.086))-.015,-(q[:,2]-.952-.52*(q[:,0]-.17))))(mir(p)),lambda p,N,A,cv:(ramp(SLD,.35+.5*sm(-.2,.9,N[:,2])),G0(p)),0.,(0,WE[1],WE[2]+.02),(.29,.12,.12)),
 Shape(lambda p:U(ell(p,(0,-1.045,.830),(.070,.052,.050)),ell(p,(0,-1.040,.790),(.030,.040,.040)),.02),lambda p,N,A,cv:(mix(rgb('0A1026'),rgb('6C82BC'),sm(.55,.95,N[:,2]*.8-N[:,1]*.4)),G0(p)),0.,(0,-1.045,.815),(.09,.07,.09))]
YH+=[rhorn([(x,y,.705),(x*1.03,y-.012,.705-l*.55),(x*.96,y+.008,.705-l)],r,.004,lambda p,N,A,cv,u:NAIL(p,N,A,cv),0,0,True,3,1.,6,2) for x,y,l,r in ((.120,-.900,.150,.032),(.045,-.985,.055,.019),(.155,-.800,.070,.022),(.165,-.715,.085,.024))]
YH+=[ear((.30,-.06,.90),(.50,.03,1.50),.150,(-.05,-1,.10),.085)]; YH[-1].col=(lambda c0:lambda p,N,A,cv:(lambda k:(mix(ramp(SLD,.30+.5*(k@V(.4,.4,.2))+.35*(p[:,2]-1.0)),mix(rgb('6A86D0'),rgb('DCE8FF'),(k@V(.6,.3,.1)-.25)*1.6),sm(.10,.25,k[:,0]-k[:,2])),G0(p)))(c0(p,N,A,cv)[0]))(YH[-1].col)
YH+=[lk([(.24,-.18,1.00),(.27,-.27,1.12),(.35,-.29,1.25)],.055,.026,SLW,70.,True,(1,.0,-.4)),lk([(.31,-.18,.98),(.36,-.27,1.08),(.44,-.27,1.20)],.050,.024,SLW,71.,True,(1,.0,-.4))]
YH+=[x for sd,a0,a1 in ((21,.80,2.55),(22,-2.55,-.80)) for x in rim(9,SLW,.285,.120,.050,sd,.14,.54,z0=.36,r=.45,rz=.42,a0=a0,a1=a1,y=-.33,J=.35)]
for i,(x,y,z,s) in enumerate([(0,-.20,1.05,1.),(-.10,-.14,1.04,.8),(.11,-.12,1.05,.85),(-.17,.02,1.03,.8),(.18,.04,1.03,.8)]): n_=V(x*1.2,y-.05,z-.45); n_/=np.linalg.norm(n_); ta=V(0,n_[2],-n_[1]); c=V(x,y,z); YH.append(lk([tuple(c-n_*.05),tuple(c+n_*.10*s+ta*.05),tuple(c+n_*.17*s+ta*.18),tuple(c+n_*.15*s+ta*.32)],.085,.036,SLD,80.+i,False,(1,.1,.1)))
YH+=nape(15,SLV,.36,.085,.036,23,1.85,.49,.17)+nape(10,SLD,.26,.080,.034,24,1.5,.46,.10)
BRW=np.stack([V(1,0,0),V(0,.34,.94),V(0,-.94,.34)],-1).astype(np.float32); YH+=[STC2(slab(moon2(.125,16,.62,.42,2.35),(0,-.575,1.120),BRW,.026,LITE,rd=.009),.045,.7)]
# ================================================================ cape and tail
def cap2(p):         # a short cape: wide at the hem, five folds, the hem cut in crescents
    y,z,x=p[:,1],p[:,2],p[:,0]; t=np.clip((.12-z)/.74,0,1); W=.17+.36*t**.9; u=x/W; Y=.205+.36*t**1.25-.10*u*u*(.3+t)+.030*np.sin(u*2.5*PI)*t; lo=-.62+.085*np.abs(np.cos(u*2.5*PI*.5*2/1.))*1.; return np.maximum(np.maximum(np.abs(y-Y)-.015,(np.abs(x)-W)*.8),np.maximum(z-.12,lo-z))*.72
def cap2_c(p,N,A,cv):
    y,z,x=p[:,1],p[:,2],p[:,0]; t=np.clip((.12-z)/.74,0,1); W=.17+.36*t**.9; u=x/W; lo=-.62+.085*np.abs(np.cos(u*2.5*PI)); back=N[:,1]>-.1; k,g=NAV(p,N,A,cv); k=mix(k,mix(rgb('132050'),rgb('3E62C4'),sm(.2,1.,t)),.55); sk=sm(.735,.76,fbm(p*V(1,.2,1),26,4,2)); k=mix(k,rgb('CFE2FF'),sk*.8); ed=np.minimum(z-lo,(W-np.abs(x))*.9); k=mix(k,rgb('E4ECFF'),sm(.024,.014,ed)); m=np.zeros(len(p),np.float32)
    q2=np.stack([u*7,t*7],-1); i2=np.floor(q2); o2=np.stack([hsh(i2[:,0]*3.1+i2[:,1]*7.7,w_*1.3+2) for w_ in range(3)],-1); m=sm(.12,.04,ln(q2-i2-.25-.5*o2[:,:2]))*(o2[:,2]>.55); K2=mix(rgb('0E1A48'),rgb('7FB0FF'),sm(.45,1.05,t+.5*(fbm(np.stack([u*4,t*.6,u*0],-1),2.,3,3)-.5))); k=mix(k,K2,.8)
    m=m*back; k=mix(k,rgb('F4FAFF'),m); return mix(k,rgb('16224E'),sm(0.,-.2,N[:,1])*.7),g+rgb('BFDcff'.upper())*(m*.70)[:,None]
YT=[Shape(cap2,cap2_c),Shape(lambda p:box(p,(0,.225,.115),(.185,.030,.030),.020),STEEL,0.,(0,.225,.115),(.21,.05,.05))]
TP=curve([(.0,.34,-.36),(.05,.56,-.50),(.16,.84,-.46),(.30,1.02,-.24),(.34,1.04,.04),(.24,.98,.26)],14); TP=np.array(TP,np.float32); TL_=np.concatenate([[0],np.cumsum(ln(TP[1:]-TP[:-1]))]); TL_/=TL_[-1]; TR=lambda u:.050+.155*np.sin(PI*np.clip(u*.88+.06,0,1))**1.2-.030*np.clip((u-.8)/.2,0,1)
def tail_u(p):
    d=np.full(len(p),9.,np.float32); U_=np.zeros(len(p),np.float32); r_=U_.copy()
    for i in range(len(TP)-1):
        a,b=TP[i],TP[i+1]; ab=b-a; s=np.clip(((p-a)@ab)/(ab@ab),0,1); r=ln(p-a-s[:,None]*ab); u=TL_[i]+(TL_[i+1]-TL_[i])*s; e=r-TR(u); g=e<d; d=np.where(g,e,d); U_=np.where(g,u,U_)
    return d,U_
tcol=lambda p,u,st:mix(ramp(SLV,.25+.8*(st-.5)+.35*u),rgb('FFFFFF'),.0*u)
TT_=np.gradient(TP,axis=0); TT_/=ln(TT_)[:,None]
def tail_ax(p):
    d,u=tail_u(p); c=np.stack([np.interp(u,TL_,TP[:,k]) for k in range(3)],-1); T=np.stack([np.interp(u,TL_,TT_[:,k]) for k in range(3)],-1); T/=ln(T)[:,None]; o=np.cross(T,V(1,0,0)); o/=np.maximum(ln(o),1e-3)[:,None]; w=np.cross(T,o); q=p-c; return d,u,np.arctan2((q*w).sum(-1),(q*o).sum(-1))
TLM=float(ln(TP[1:]-TP[:-1]).sum())
def tail_s(p):       # long fur that flows along the tail in clumps, with grooves between them (cells read as bricks)
    d,u,a=tail_ax(p); g=a+u*1.5; v=np.stack([np.cos(g),np.sin(g),u*TLM],-1).astype(np.float32); n=fbm(v*V(1,1,.50),2.7,7,2); e=np.clip(np.abs(n-.5)*7.5,0,1)**.7; sr=fbm(v*V(1,1,.16),9.,9,3); return d,u,e,sr
def tail_f(p): d,u,e,sr=tail_s(p); f=sm(.02,.18,u); return (d-(.050*e+.016*(sr-.5))*f)*.62
def tail_c(p,N,A,cv): d,u,e,sr=tail_s(p); t=.14+.52*e+.85*(sr-.5)+.12*sm(-.4,.8,N[:,2]); k=mix(ramp(SLD,t+.06),ramp(SLV,t+.05),sm(.34,.60,u+.30*(sr-.5)+.10*(e-.5))); w=sm(.58,.76,u+.30*(sr-.5)+.10*(e-.5)); K=ramp(SLW,t+.2); return mix(k,K,w),K*(w*.22)[:,None]
YT+=[Shape(tail_f,tail_c,0.,tuple((TP.min(0)+TP.max(0))/2),tuple((TP.max(0)-TP.min(0))/2+.26))]
rs=np.random.RandomState(5)
for i in range(6,13):
    u=(.22,.34,.46,.58,.70,.80,.86,.90,.92,.94,.95,.96,.97)[i]+rs.uniform(-.02,.02); at=lambda x:np.array([np.interp(x,TL_,TP[:,k]) for k in range(3)]); c=at(u); d=at(min(u+.04,1))-at(max(u-.04,0)); d/=np.linalg.norm(d); a=2.4*i; o=np.cross(d,V(1,0,0)); o/=np.linalg.norm(o); s_=np.cross(d,o); n_=o*np.cos(a)+s_*np.sin(a); R=TR(u)*.80; L=.24+.06*(i>6); YT.append(lk([tuple(c+n_*R*.65-d*.05),tuple(c+n_*(R+.035)+d*.35*L),tuple(c+n_*(R+.055)*(.62 if i>6 else 1.)+d*.80*L),tuple(c+n_*(R+.03)*(.02 if i>6 else 1.2)+d*(1.35+.05*(i%3))*L)],.095,.050,SLW if u>.62 else (SLV if u>.5 else SLD),90.+i,False,tuple(np.cross(d,n_))))
# ================================================================ the ring of the moon's phases (it turns: LanternLooks)
RGR=.80
def disc(c,r,ph):    # ph -1..1: how much of it is lit, and from which side
    c=V(*c)
    def col(p,N,A,cv):
        q=(p-c)[:,[0,2]]; x,y=q[:,0]/r,q[:,1]/r; n=fbm(np.stack([x*1.6,y*1.6,x*0],-1),1.6,3+ph*5,3); k=mix(rgb('F8FCFF'),rgb('B4CCF4'),sm(.35,.75,n)); cr=np.maximum(sm(.26,.20,np.hypot(x-.25,y-.2)),np.maximum(sm(.18,.13,np.hypot(x+.35,y+.1)),sm(.22,.17,np.hypot(x-.05,y+.45)))); k=mix(k,rgb('86A4DC'),cr*.8); w=np.sqrt(np.clip(1-y*y,0,1)); T=(1-2*abs(ph))*w; lit=sm(-.06,.06,(x if ph>=0 else -x)-T) if abs(ph)<1 else np.ones(len(p)); lit=lit if abs(ph)>0 else lit*0; k=mix(rgb('16224E'),k,lit); rm_=sm(.84,.92,np.hypot(x,y)); k=mix(k,rgb('E8F2FF'),rm_*.9); return k,k*(.75*np.maximum(lit,rm_*.5))[:,None]
    s=Shape(lambda p:(lambda q:np.maximum(ln(q[:,[0,2]])-r,np.abs(q[:,1])-.016-.030*np.sqrt(np.clip(1-(ln(q[:,[0,2]])/r)**2,0,1)))*.85)(p-c),col,0.,tuple(c),(r+.02,.08,r+.02)); lv=lathe_mesh([(0,-.046),(r*.7,-.036),(r*1.02,-.012),(r*1.02,.012),(r*.7,.036),(0,.046)],14); s.low=((lv[0]@np.stack([V(1,0,0),V(0,0,1),V(0,-1,0)],-1).astype(np.float32).T+c).astype(np.float32),lv[1]); return s
YR_=[]
for i in range(8): a=2*PI*i/8; ph=(1.,.72,.5,.25,0.,-.25,-.5,-.72)[i]; rr=(.165,.125,.110,.090,.080,.090,.110,.125)[i]; YR_.append(disc((np.sin(a)*RGR,0,np.cos(a)*RGR),rr,ph))
YR_+=[rhorn([(np.sin(a)*RGR,0,np.cos(a)*RGR) for a in np.linspace(0,2*PI,17)],.017,.017,lambda p,N,A,cv,u:STEEL(p,N,A,cv),0,0,False,2,1.,5,2),rhorn([(np.sin(a)*(RGR-.13),0,np.cos(a)*(RGR-.13)) for a in np.linspace(0,2*PI,17)],.009,.009,lambda p,N,A,cv,u:(lambda k:(k,k*.5))(mix(rgb('9CC8FF'),rgb('FFFFFF'),sm(-.4,.8,N[:,2]))),0,0,False,2,1.,4,2)]
for i in range(8): a=2*PI*(i+.5)/8; YR_.append(STC2(slab(star2(.062,4,.32,-a if False else 0.),(np.sin(a)*RGR,0,np.cos(a)*RGR),F_f,.020,LITE,rd=.005),.022,.8))
del YR_[0].low
QY={'YBody':PT(YB,(-.86,-.48,-.01),(.86,.46,1.30),.0074,12000,1.15,.016,aow=.6,edge=.010,locks=YB),'YHood':PT(YH,(-1.0,-1.14,-.40),(1.0,1.0,1.56),.0118,4000,1.2,.024,aow=.55,locks=YH),'YTail':PT(YT,(-.62,.10,-.80),(.62,1.30,.52),.0092,2100,1.0,.020,aow=.45,locks=YT),'YRing':PT(YR_,(-1.0,-.08,-1.0),(1.0,.08,1.0),.0100,120,.95,.020,aow=.2,locks=YR_)}
if __name__=='__main__': build_set(QY,'wolf',sys.argv,('hero_knight',),{'YHood':1.241,'YTail':.973,'YRing':1.60},('YBody',))
