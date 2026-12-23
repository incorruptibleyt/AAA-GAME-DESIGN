"""The Jade Dragon armour (Lantern Night's Pass row): JBody = carved jade plate and scale over dark silk, on the heroes'
skeleton; JHelm = a dragon's head for a helmet (0,0,0 = the head bone); JBack = its tail down the wearer's back (the chest
bone). The base shapes of the body are the lion dancer's (lion.py)."""
from lion import *
JD,JM,JB,JP='0A4438','14A37C','6FF0C2','DDFFEC'
def jade(s=1.,g=0.,dark=0.):
    """polished jade: milky light through deep green, a few pale veins"""
    a,b,c_,d_=rgb(JD),rgb(JM),rgb(JB),rgb(JP)
    def c(p,N,A,cv):
        n=fbm(p,5.,s,3); k=mix(a,b,sm(.05,.75,N[:,2]*.42-N[:,1]*.30+n*.9-dark)); v=np.abs(fbm(p,7.,s+9,3)-.5); k=mix(k,c_,.55*sm(.035,.0,v)); k=mix(k,c_,.75*sm(.35,.95,cv)); k=mix(k,d_,.55*sm(.80,1.,cv)); return k,k*(g+.16*sm(.4,1.,cv)[:,None])
    return c
JADE=jade(); JADE2=jade(4.,.10,-.15); NIGHT=silk_c('1F4A55','0A1A22',9,5); NIGHT2=silk_c('2C6470','0E2830',9,7); HORN=metal('FFE08A','B8731C',4.); CORD=silk_c('E0402E','7E1018',9,8)
FIN=[(0,'0C6A54'),(.28,'22C498'),(.58,'9CFFD6'),(.85,'FFF3B0')]; MJ=[(0,'0A4438'),(.30,'16A07C'),(.65,'86F2CA'),(.90,'E8FFF0')]; AMB=[(0,'A85A12'),(.35,'FFB836'),(.85,'FFF2B4')]
def glow(h,h2,k_=1.): 
    a,b=rgb(h),rgb(h2)
    def c(p,N,A,cv): k=mix(b,a,sm(-.6,.8,N[:,2]*.6-N[:,1]*.6)); return k,k*k_
    return c
def jscale(A,B,rr,row,wid,mirror=True,rim='F2C14E'):
    def c(p,N,A_,cv):
        q=mir(p) if mirror else p; s,r,a=axis(q,A,B); e,i,j,h=scale_uv(s,a,rr,row,wid); k=mix(rgb(JB),rgb(JM),sm(.0,.55,e)); k=mix(k,rgb(JD),sm(.45,.95,e)*.8); k=k*(.88+.24*hsh(i*7+j,5.))[:,None]; k=mix(k,rgb(rim),sm(.80,.88,e)); return k*(.92+.16*fbm(p,20,3,2))[:,None],G0(p)
    return c
def placed(sh,c,R,k,mirror=False,wt=None,rad=1.25):
    """shapes made in a space of their own, put at c, turned by R, k times the size"""
    c_=V(*c); out=[]
    for s in sh:
        def f(p,s=s): q=mir(p) if mirror else p; return s(((q-c_)@R)/k)*k
        def col(p,N,A,cv,s=s): q=mir(p) if mirror else p; n=N.copy(); n[:,0]*=np.where(p[:,0]<0,-1,1) if mirror else 1; return s.col(((q-c_)@R)/k,n@R,A,cv)
        if s.c is not None: b=V(*s.c)@R.T*k+c_; h=np.abs(R)@V(*s.h)*k
        else: b,h=c_,V(1,1,1)*rad*k
        box_=((0,b[1],b[2]),(abs(b[0])+h[0],h[1],h[2])) if mirror else (tuple(b),tuple(h))
        o=Part(f,col,wt,s.k*k,*box_)
        if hasattr(s,'low'):
            v,t=s.low; v=(v*k)@R.T+c_; o.low=join_([(v,t),(v*V(-1,1,1),t[:,::-1].copy())]) if mirror else (v,t)
        out.append(o)
    return out
def mini(SK=JADE2,JW=JADE,HN=HORN,BR=AMB,FN=FIN,lip='F6C552',eye=('FFE68A','FF8A14'),er=.066,s0=0.):
    """a dragon's head, sleek: about 1.7 long, snout to -y"""
    def sk(p):
        q=mir(p); d=U(ell(q,(0,.06,.30),(.27,.34,.23)),cap(q*V(1,1,1.15),(0,-.12,.27*1.15),(0,-.74,.20*1.15),.205,.125),.14); d=U(d,ell(q,(.085,-.80,.255),(.075,.095,.065)),.05); d=U(d,cap(q,(.10,-.34,.40),(.29,.04,.50),.045,.065),.05); d=U(d,cap(q,(.24,-.16,.20),(.30,.20,.16),.10,.06),.06)
        return S(d,box(q,(0,-.50,.03),(.105,.46,.075),.04),.03)
    def skc(p,N,A,cv):
        k,g=SK(p,N,A,cv); q=mir(p); k=mix(k,rgb(lip),sm(.028,.014,np.abs(q[:,2]-(.105+.05*np.clip(-q[:,1]-.3,-.5,.6)*0)))*sm(-.02,-.12,q[:,1])*sm(.02,.06,q[:,0])); return k,g
    def jw(p): q=mir(p); return U(cap(q,(.20,.02,.08),(.10,-.62,-.17),.07,.05),cap(q,(.10,-.62,-.17),(0,-.70,-.17),.05,.06),.05)
    def te(p):
        q=mir(p); d=[cap(q,(.105,-.76,.15),(.115,-.80,-.03),.032,.004),cap(q,(.075,-.66,-.13),(.085,-.70,.02),.028,.004)]
        for y in (-.60,-.46,-.32): d.append(cap(q,(.150,y,.13),(.160,y-.01,.03),.026,.004))
        return un(d)
    L=[Shape(sk,skc,0.,(0,-.30,.28),(.38,.62,.30)),Shape(jw,JW,0.,(0,-.33,-.06),(.30,.48,.20)),Shape(te,IVO,0.,(0,-.55,.05),(.20,.30,.16)),
     Shape(lambda p:sph(mir(p),(.205,-.235,.365),er),lambda p,N,A,cv:(lambda k:(k,k*.6))(mix(rgb(eye[0]),rgb(eye[1]),sm(.02,er+.004,ln((mir(p)-V(.25,-.27,.375)))))),0.,(0,-.235,.365),(.29,.08,.08)),
     horn([(.13,.10,.48),(.22,.36,.72),(.20,.74,.86),(.30,1.02,1.02)],.070,.012,HN,.02,6),horn([(.20,.50,.78),(.34,.58,.90),(.42,.56,1.02)],.036,.008,HN,.015,5),
     lk([(.10,-.40,.42),(.24,-.30,.54),(.36,-.06,.60),(.44,.16,.74)],.060,.036,BR,11.+s0,side=(.2,.1,1))]
    for i,(a,b,c_) in enumerate([((.22,.10,.34),(.44,.34,.40),(.56,.62,.60)),((.24,.12,.20),(.48,.36,.20),(.62,.66,.26)),((.20,.12,.08),(.40,.36,.0),(.52,.62,-.06)),((.06,.26,.44),(.10,.56,.60),(.10,.92,.62))]): L.append(lk([a,b,c_],.105,.050,FN if isinstance(FN[0],tuple) else FN[i%len(FN)],20.+i+s0,side=(0,-.5,1) if i<3 else (1,0,0)))
    return L
MINI=mini()
# ================================================================ the body
def suit(f): return lambda p,N,A,cv:NIGHT(p,N,A,cv)
def plate(p):         # the breastplate, front and back
    q=p*V(1,1.16,1); d=U(ell(q,(0,0,.985),(.262,.262,.170)),ell(mir(q),(.10,-.14,1.0),(.145,.13,.125)),.05); d=np.maximum(d,-(p[:,2]-(.835-.10*np.abs(p[:,0])))); d=np.maximum(d,p[:,2]-1.135); return np.maximum(d,-(ln((mir(p)-V(.285,0,1.10))*V(1,.8,1))-.135))
def plate_c(p,N,A,cv):
    k,g=JADE(p,N,A,cv); q=mir(p); e=np.minimum(np.abs(p[:,2]-(.850-.10*np.abs(p[:,0]))),np.abs(ln((q-V(.285,0,1.10))*V(1,.8,1))-.150)); k=mix(k,rgb('F2BE4A'),sm(.022,.014,e))
    s=ln(q[:,[0,2]]-V(.145,1.045)); w=np.abs(s-.055)*(q[:,1]<0)+9*(q[:,1]>=0); w=np.minimum(w,np.abs(s-.018)+9*(q[:,1]>=0)); k=mix(k,rgb('F2BE4A'),sm(.011,.006,w)*.9); return k,g
def belly(p): q=p*V(1,1.2,1); return cap(q,(0,0,.62),(0,0,.86),.236,.232)-scale_h(1.3-p[:,2],np.arctan2(p[:,0],-p[:,1]),.23,.062,.085,.006)
def belly_c(p,N,A,cv): e,i,j,h=scale_uv(1.3-p[:,2],np.arctan2(p[:,0],-p[:,1]),.23,.062,.085); k=mix(rgb('2C6E74'),rgb('0F2C34'),sm(.0,.9,e)); return mix(k,rgb('E0AC40'),sm(.80,.88,e)),G0(p)
def tas(p,rows=False):       # six hanging plates of the skirt
    a=np.arctan2(p[:,0],-p[:,1]*1.12); r=np.sqrt(p[:,0]**2+(p[:,1]*1.12)**2); z=p[:,2]; m=(np.modf(a/(PI/3)+3.5)[0]-.5)*(PI/3); rt=.262+.36*(.63-z); lo=.345+1.1*(m*.3)**2*8*.12
    e=np.maximum(np.maximum(np.abs(m)*rt-(.095+.10*(.63-z)),z-.645),lo-z); return a,r,z,m,rt,e
def tas_f(p): a,r,z,m,rt,e=tas(p); row=np.modf((z+1)/.062)[0]; col=np.modf(m*rt/.060+10.5)[0]; b=.006*sm(0,.12,np.minimum(np.minimum(row,1-row),np.minimum(col,1-col))); q=np.stack([np.maximum(e,-.02),r-rt-.004*np.cos(m*6)],-1); return (np.sqrt(np.maximum(q[:,0],0)**2+np.maximum(np.abs(q[:,1])-.010,0)**2)-.010-b*(e<-.018))*.75
def tas_c(p,N,A,cv):
    a,r,z,m,rt,e=tas(p); row=np.modf((z+1)/.062)[0]; col=np.modf(m*rt/.060+10.5)[0]; i=np.floor((z+1)/.062); ed=np.minimum(np.minimum(row,1-row)*.062,np.minimum(col,1-col)*.060); k=mix(rgb(JM),rgb(JB),sm(.2,.95,row)); k=k*(.84+.3*hsh(i*3+np.floor(m*rt/.06),2.))[:,None]; k=mix(k,rgb('06231E'),sm(.007,.003,ed)); k=mix(k,rgb('D8402C'),sm(.010,.007,ln(np.stack([(col-.5)*.06,(row-.82)*.062],-1)))); k=mix(k,rgb('F2BE4A'),sm(-.022,-.016,e)); return k,G0(p)
def under(p): r=np.sqrt(p[:,0]**2+(p[:,1]*1.12)**2); a=np.arctan2(p[:,0],-p[:,1]); return np.maximum(np.abs(r-(.225+.30*(.63-p[:,2])+.010*np.sin(a*14)))-.014,np.maximum(p[:,2]-.63,.285-p[:,2]))*.8
def vamb(p): q=mir(p); s,r,a=axis(q,EL,WR); L=.260; rr=.098-.035*(s/L)+.012*np.cos(a); return np.maximum(r-rr-scale_h(s,a,.09,.066,.090,.007),np.maximum(-(s-.045),s-L+.005))
def greave(p): q=mir(p); s,r,a=axis(q,KN,AN); return np.maximum(U(r-.118-.012*np.cos(a),ell(q,(.171,-.075,.305),(.070,.060,.075)),.03),np.maximum(p[:,2]-.375,.125-p[:,2]))
def greave_c(p,N,A,cv): k,g=JADE(p,N,A,cv); q=mir(p); e=np.minimum(np.abs(p[:,2]-.140),np.abs(p[:,2]-.262)); k=mix(k,rgb('F2BE4A'),sm(.018,.011,e)); return k,g
def ring_(A,B,t,r,w): 
    c=pt(A,B,t); R=frame_of(A,B); return lambda p:torus(mir(p),c,r,w,R,2)
def boots_c(p,N,A,cv): k,g=JADE(p,N,A,cv); return mix(k,rgb('10282E'),sm(-.055,-.02,p[:,1])),g
JBODY=[Part(lambda p:arms(p)+.012,NIGHT2,ARM),Part(lambda p:legs(p)+.006,NIGHT,LBODY[1].wt),Part(belly,belly_c,torso),Part(plate,plate_c,w1('chest')),
 Part(under,NIGHT2,skirt),Part(tas_f,tas_c,skirt),
 Part(lambda p:np.maximum(np.abs(np.sqrt(p[:,0]**2+(p[:,1]*1.14)**2)-.262)-.022,np.abs(p[:,2]-.652)-.034)*.9-.008,GOLD2,w1('hips')),
 Part(lambda p:cyl(p,(0,-.262,.650),.082,.022,.012,None,1),GOLD2,w1('hips'),0.,(0,-.26,.65),(.10,.05,.10)),Part(lambda p:ell(p,(0,-.285,.650),(.052,.030,.052)),glow('9CFFD8','16C48C',.45),w1('hips'),0.,(0,-.285,.65),(.06,.04,.06)),
 Part(lambda p:cyl(p,(0,-.262,.985),.098,.026,.014,rot(-.10,0,0),1),GOLD2,w1('chest'),0.,(0,-.26,.985),(.12,.06,.12)),Part(lambda p:ell(p,(0,-.290,.985),(.060,.034,.060)),glow('9CFFD8','16C48C',.45),w1('chest'),0.,(0,-.29,.985),(.07,.05,.07)),
 Part(lambda p:np.maximum(np.abs(np.sqrt(p[:,0]**2+(p[:,1]*1.06)**2)-.185-.35*(1.20-p[:,2])*0-.10*(p[:,2]-1.12))-.016,np.abs(p[:,2]-1.150)-.050)*.9-.006,JADE2,w1('chest'),0.,(0,0,1.15),(.24,.22,.08)),Part(lambda p:torus(p*V(1,1.06,1),(0,0,1.205),.196,.016,None,2),GOLD2,w1('chest'),0.,(0,0,1.2),(.24,.22,.03)),
 Part(vamb,jscale(EL,WR,.09,.066,.090),FORE),Part(ring_(EL,WR,.20,.098,.020),GOLD2,FORE,0.,(0,0,.88),(.60,.16,.16)),Part(ring_(EL,WR,.96,.072,.020),GOLD2,FORE,0.,(0,0,.74),(.68,.14,.14)),
 Part(paw,lambda p,N,A,cv:NIGHT2(p,N,A,cv),HAND),Part(pawc,HORN,HAND),
 Part(greave,greave_c,SHIN),Part(boot,boots_c,FOOT),Part(claw,HORN,FOOT),
 Part(lambda p:cyl(mir(p),(.171,-.135,.310),.046,.018,.010,None,1),GOLD2,SHIN,0.,(0,-.135,.31),(.23,.04,.06))]
def pl(s,wt): s.wt=wt; return s
# blades of jade along the forearms and the shins
for i,t in enumerate((.25,.50,.75)):
    c=V(*pt(EL,WR,t)); n_=V(.62,.28,.50); d=V(*WR)-V(*EL); d/=np.linalg.norm(d); JBODY.append(pl(lk([tuple(c+n_*.04),tuple(c+n_*.13-d*.05),tuple(c+n_*.20-d*.17)],.050,.024,FIN,30.+i,side=tuple(d)),FORE))
for z in (.30,.21): JBODY.append(pl(lk([(.245,.02,z),(.315,.06,z+.05),(.345,.12,z+.16)],.050,.022,FIN,35.+z,side=(0,0,1)),SHIN))
# the red cord round the belt and its tassels
JBODY+=[Part(lambda p:torus(p*V(1,1.14,1),(0,0,.612),.272,.015,None,2),CORD,w1('hips')),pl(lk([(.10,-.275,.61),(.135,-.315,.50),(.130,-.325,.36)],.036,.030,[(0,'7E1018'),(.4,'E0402E'),(1.,'FFB45A')],38.,side=(1,0,0)),skirt)]
# the shoulders: two dragons looking out over the arms
JBODY+=placed(MINI,(.330,-.04,1.045),rot(-.05,.34,.78),.400,True,shoulder)
# ================================================================ the helmet
def hdome(p): return ell(p,(0,.05,.46),(.575,.580,.600))
def helm(p):
    q=mir(p); d=hdome(p); d=U(d,cap(q*V(1,1,1.30),(0,-.30,.93*1.3),(0,-.98,.80*1.3),.270,.150),.12); d=U(d,ell(q,(.100,-1.03,.845),(.085,.110,.070)),.05); d=U(d,cap(q,(.12,-.52,1.055),(.36,-.10,1.12),.055,.085),.06)
    d=U(d,ell(q,(.47,-.20,.35),(.14,.26,.34),rot(.12,0,-.12)),.06)         # cheek guards
    d=S(d,ell(p,(0,.02,.38),(.520,.525,.550)),.02); d=S(d,U(box(p,(0,-.62,.33),(.400,.62,.330),.15),box(p,(0,-.05,-.24),(.80,.80,.20),.05)),.03); return d
def helm_g(p): return helm(p)-scale_h(p@DN+2.,p[:,0]/.30,.30,.125,.155,.010)*sm(-.12,.06,p[:,1])
def helm_c(p,N,A,cv):
    k,g=JADE2(p,N,A,cv); q=mir(p); back=sm(-.14,.06,p[:,1]); e,i,j,h=scale_uv(p@DN+2.,p[:,0]/.30,.30,.125,.155); b=mix(rgb(JB),rgb(JM),sm(.0,.5,e)); b=mix(b,rgb(JD),sm(.45,.95,e)*.85); b=mix(b,rgb('F2BE4A'),sm(.82,.89,e)); k=mix(k,b,back)
    lip=p[:,2]-(.665+.02*np.cos(q[:,0]*9)); k=mix(k,rgb('F2BE4A'),sm(.034,.022,np.abs(lip-.020))*sm(-.25,-.40,p[:,1])); ed=np.abs(q[:,0]-.415)+9*(p[:,1]>-.22)+9*(p[:,2]>.62); k=mix(k,rgb('F2BE4A'),sm(.030,.018,ed))
    ins=sm(.02,-.01,hdome(p)+.055)*sm(.70,.60,p[:,2]); k=mix(k,rgb('0A2A2C'),ins); return k,g*(1-ins)[:,None]
def hteeth(p):
    q=mir(p); d=[cap(q,(.135,-.985,.72),(.150,-1.02,.50),.040,.005)]
    for i,(x,y) in enumerate([(.045,-1.06),(.190,-.86),(.225,-.74),(.262,-.62),(.300,-.52)]): d.append(cap(q,(x,y,.70),(x*1.03,y-.01,.585-.02*(i%2)),.032,.004))
    return un(d)
JHELM=[Shape(helm_g,helm_c),Shape(hteeth,IVO,0.,(0,-.78,.62),(.36,.32,.16)),
 Shape(lambda p:ell(mir(p),(.262,-.520,.985),(.075,.110,.060),rot(.15,.30,-.30)),lambda p,N,A,cv:(lambda k:(k,k*.55))(mix(mix(rgb('FFE27A'),rgb('FF8A14'),sm(.02,.10,ln((mir(p)-V(.32,-.55,.985))*V(1,.8,1.5)))),rgb('2A0E06'),sm(.024,.014,np.abs(p[:,1]+.545+.0*p[:,2])))),0.,(0,-.52,.985),(.36,.13,.09)),
 lk([(.10,-.74,.985),(.27,-.60,1.075),(.44,-.34,1.12),(.62,-.06,1.30)],.088,.050,AMB,50.,side=(.35,.1,1)),
 Shape(lambda p:U(ell(p,(0,-.44,1.140),(.095,.150,.050),rot(-.22,0,0)),0+ell(p,(0,-.44,1.17),(.05,.07,.05)),.02),HORN,0.,(0,-.44,1.14),(.12,.18,.09)),Shape(lambda p:ell(p,(0,-.455,1.195),(.045,.060,.035)),glow('9CFFD8','16C48C',.5),0.,(0,-.455,1.195),(.06,.07,.05)),
 horn([(.20,-.12,1.10),(.34,.16,1.34),(.36,.52,1.50),(.50,.84,1.72)],.092,.014,HORN,.02,9),horn([(.35,.34,1.43),(.52,.40,1.55),(.62,.34,1.72)],.050,.010,HORN,.015,6),horn([(.37,.58,1.53),(.26,.72,1.66),(.24,.74,1.82)],.040,.008,HORN,.015,5),
 Shape(lambda p:un([torus(mir(p),(.235,-.06,1.155),.098,.024,rot(-.72,.42,0),2),torus(mir(p),(.300,.07,1.265),.090,.018,rot(-.85,.40,0),2)]),JADE2,0.,(0,0,1.21),(.44,.20,.18)),
 horn([(.15,-1.02,.83),(.38,-1.10,.86),(.60,-.90,.78),(.78,-.62,.90)],.026,.006,HORN,.01,7)]
# finned frills at the cheeks, a crest of fins down the back, and a mane under it
for i,(a,b,c_) in enumerate([((.50,-.05,.80),(.76,.10,.98),(.98,.34,1.24)),((.53,-.05,.62),(.84,.12,.70),(1.10,.40,.82)),((.53,-.05,.44),(.80,.14,.40),(1.02,.42,.38)),((.50,-.04,.28),(.70,.14,.14),(.84,.38,.02))]): JHELM.append(lk([a,b,c_],.120,.040,FIN,60.+i,side=(.1,-.6,1) if i<2 else (.1,.6,1)))
for i,(fi,L_,w) in enumerate([(-.10,.30,.120),(.32,.38,.130),(.74,.42,.135),(1.16,.42,.130),(1.58,.38,.115)]):
    n_=V(0,np.sin(fi),np.cos(fi)); ta=V(0,np.cos(fi),-np.sin(fi)); c=DC+n_*V(0,.565,.60); JHELM.append(lk([tuple(c-n_*.06-ta*.10),tuple(c+n_*.16-ta*.0),tuple(c+n_*.26+ta*.40*L_),tuple(c+n_*.28+ta*.95*L_)],w,.045,FIN if i%2 else AMB,70.+i,False,(0,float(ta[1]),float(ta[2]))))
rs=np.random.RandomState(9)
for i in range(11):
    a=(i-5)/5*1.75; l=.46*(1.12 if i%2 else .92); d=V(np.sin(a)*.95,np.cos(a)*.95,0); c=V(0,.05,.14)+d*.50; JHELM.append(lk([tuple(c-d*.06+V(0,0,.05)),tuple(c+d*.12-V(0,0,.05)),tuple(c+d*.18-V(0,0,.55*l)),tuple(c+d*.26-V(0,0,.95*l))],.110,.055,MJ,80.+i,False,(float(np.cos(a)),float(-np.sin(a)),0)))
# ================================================================ the tail down the back
JP_=[(.20,.08),(.34,-.04),(.44,-.24),(.50,-.48),(.60,-.70),(.80,-.84)]; jf,jP,jW=strip(JP_,[.15,.215,.215,.185,.13,.05],.040)
def jb_c(p,N,A,cv):
    e,i,j,h=scale_uv(1.-p[:,2]+.4*p[:,1],p[:,0]/.30,.30,.090,.118); k=mix(rgb(JB),rgb(JM),sm(.0,.5,e)); k=mix(k,rgb(JD),sm(.45,.95,e)*.85); k=k*(.88+.24*hsh(i*7+j,5.))[:,None]; return mix(k,rgb('F2BE4A'),sm(.81,.89,e)),G0(p)
JBACK=[Shape(lambda p:jf(p)-scale_h(1.-p[:,2]+.4*p[:,1],p[:,0]/.30,.30,.090,.118,.009),jb_c)]
for i,n in enumerate(range(3,len(jP)-2,4)):
    y,z=jP[n][1:]; t_=jP[min(n+1,len(jP)-1)]-jP[n-1]; t_/=np.linalg.norm(t_); n_=V(0,-t_[2],t_[1]); n_=n_ if n_[1]>0 else -n_; k_=1-.45*n/len(jP); c=V(0,y,z); JBACK.append(lk([tuple(c-t_*.05),tuple(c+n_*.13*k_),tuple(c+n_*.24*k_+t_*.10*k_),tuple(c+n_*.30*k_+t_*.26*k_)],.095*k_+.02,.036,FIN if i%2 else AMB,90.+i,False,(0,float(t_[1]),float(t_[2]))))
for i,n in enumerate(range(5,len(jP)-6,5)):
    y,z=jP[n][1:]; w=jW[n]; JBACK.append(lk([(w-.03,y-.04,z+.03),(w+.10,y-.02,z-.02),(w+.17,y+.04,z-.16)],.066,.030,FIN,100.+i,True,(0,.2,1)))
e_=V(*jP[-1])
for i,(x,L_) in enumerate([(0,.42),(.10,.32),(-.10,.32),(.17,.22),(-.17,.22)]): JBACK.append(lk([tuple(e_-V(0,.06,-.01)),tuple(e_+V(x*.6,L_*.35,.02)),tuple(e_+V(x*1.4,L_*.75,.10)),tuple(e_+V(x*1.6,L_,.24))],.075,.034,AMB if i==0 else FIN,110.+i,False,(1,0,.0)))
QJ={'JBody':PT(JBODY,(-.86,-.56,-.01),(.86,.52,1.50),.0074,13000,1.15,.016,aow=.65,locks=JBODY),'JHelm':PT(JHELM,(-1.16,-1.20,-.46),(1.16,1.10,1.92),.0120,5200,1.25,.024,aow=.6,locks=JHELM),'JBack':PT(JBACK,(-.50,.02,-1.05),(.50,1.35,.24),.0105,1300,.75,.022,aow=.6,locks=JBACK)}
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); only=sys.argv[2].split(',') if len(sys.argv)>2 else list(QJ); q={k:dict(QJ[k]) for k in only}
    if T<=1024:
        for v in q.values(): v['h']*=1.35
    for v in q.values(): v['low']=with_locks(v['locks'],v['lo'],v['hi'],v['h'],v['tris']); v['round']=True
    lo,files=finish(q,T,'jade' if T>1024 else 'jadet','out',None,.8)
    if T>1024:
        webp(files,'out/jade'); export([lo['JHelm'],lo['JBack']],'out/jade.glb'); skin_export(lo['JBody'],JBODY,files,'JBody','out/jade_body.glb')
    if 'JHelm' in lo: lo['JHelm'].location=(0,0,1.241)
    if 'JBack' in lo: lo['JBack'].location=(0,0,.973)
    heroes(['hero_knight']); sc=bpy.context.scene
    for o in bpy.data.objects:
        if o.name.startswith('Ico'): o.hide_render=True
    for n,(az,el) in dict(a=(22,8),b=(205,14),c=(180,50)).items(): shot(f'/tmp/cos/j_{n}.png',(0,.05,1.28),6.6,az,el,(760,900),62,10)
