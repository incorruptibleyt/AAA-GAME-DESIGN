"""Bonecarved (Feat): armour cut from a dragon's bones. BBody = carved plates over leather, runes lit in the cuts, BSkull = the dragon's skull
worn as a helm, BSpine = its backbone and tail down the hero's back."""
from cloth import *
BN=bonec('FFF0CC','B8925C',4.); BO=bonec('F0D6A2','8E6636',7.); LTH=hide('6A4428','1E1008',3.,8.); LTD=hide('3E281A','120A06',6.,9.); TEAL='4CF0D0'; GLT=glow('C8FFF2','1FBFA2',.8); STR=lambda p,N,A,cv:(mix(rgb('3A2012'),rgb('9A6A3C'),sm(-.4,.8,N[:,2]*.6-N[:,1]*.4)),G0(p))
def carved(base,F,w=.009):
    """runes cut in bone: a dark cut with light in it"""
    def c(p,N,A,cv): k,g=base(p,N,A,cv); e=np.abs(F(p)); k=mix(k,rgb('5A3A1C'),sm(w*2.6,w,e)*.8); m=sm(w,w*.5,e); return mix(k,rgb('BFFFF0'),m),g+rgb(TEAL)*(m*.75)[:,None]
    return c
def spiral(u,v,r0,k=.018,n=2.2):
    """a spiral line round (0,0) out to r0"""
    r=np.hypot(u,v); a=np.arctan2(v,u); d=np.abs(np.modf((r/k-a/(2*PI))+40)[0]-.5)*k; return np.where((r<r0)&(r>k*.4),np.abs(d-.0),9.)
fe,fk=folds(SH,HD,.25,.006),folds((.150,0,.56),(.170,0,.0),.27,.006,60.,.07); RW=frame_of(EL,WR)
def bch(p):         # one breastplate cut from a shoulder blade: wide at the collar, a point over the belly
    q=mir(p); d=U(ell(p,(0,-.045,.985),(.262,.222,.215)),ell(p,(0,.055,.985),(.246,.200,.165)),.02); d=np.maximum(d,p[:,2]-1.140); d=np.maximum(d,(.800+.62*q[:,0]-p[:,2])*.8*(p[:,1]<0)+(.83-p[:,2])*(p[:,1]>=0)); return np.maximum(d,-(ln((q-V(.305,0,1.10))*V(1,.8,1))-.130))-.016*sm(.020,.0,q[:,0])*(p[:,1]<0)
def bch_r(p):
    q=mir(p); f=9.*(p[:,1]>0); z=p[:,2]; d=9.
    for z0,w in ((1.065,.150),(1.005,.120),(.945,.085)): d=np.minimum(d,np.abs(z-z0-.55*q[:,0]+.055)+9*(q[:,0]>w)+9*(q[:,0]<.030))
    d=np.minimum(d,np.abs(np.hypot(q[:,0]*1.,z-.890)-.020)); return np.minimum(d,np.abs(z-.838-.62*q[:,0]))+f
def ribr(p):        # two rib hoops under it
    q=mir(p); r=np.sqrt(p[:,0]**2+(p[:,1]*1.15)**2); a=np.arctan2(q[:,0],-p[:,1]); d=np.full(len(p),9.,np.float32)
    for z0,w in ((.835,.024),(.760,.022)): z=z0+.030*np.sin(a*1.4); e=np.sqrt((r-.242)**2+(p[:,2]-z)**2)-w*(1-.55*sm(.25,.0,a)); e=np.maximum(e,(.06-a)*.24); d=np.minimum(d,e)
    return d*.9
BB=[Part(lambda p:arms(p)+.002-fe(p),LTH,ARM),Part(lambda p:legs(p)-fk(p),LTD,leg_wt),Part(tor,LTH,torso),Part(lambda p:hem(p,.224,.30,.360,.012,9),LTD,skirt),Part(bch,carved(BN,bch_r,.0075),w1('chest')),Part(ribr,BO,torso),
 Part(lambda p:torus(p*V(1,1.14,1),(0,0,.672),.258,.030,None,2),STR,w1('hips')),Part(paw,LTH,HAND),Part(pawc,BN,HAND),Part(lambda p:wboot(p,.0),LTD,FOOT),
 Part(skullf((0,-.285,.672),.070),skull_c((0,-.285,.672),.070,None,TEAL),w1('hips'),0.,(0,-.285,.672),(.08,.08,.09))]
def pad_(p): q=mir(p); return np.maximum(ell(q,(.315,.0,1.045),(.165,.180,.130),rot(0,.40,0)),-(q[:,2]+.45*(q[:,0]-.315)-1.030))+.010*sm(.010,.0,np.abs(ln(q[:,1:2]-0)-.085))
BB+=[Part(pad_,carved(BN,lambda p:(lambda q:spiral(q[:,0]-.335,q[:,1],.085,.034))(mir(p))),shoulder,0.,(0,0,1.05),(.52,.21,.17))]
bh=lambda p,N,A,cv,u:(lambda k:(mix(k*(.55+.45*sm(.0,.35,u))[:,None],rgb('FFFBEA'),sm(.75,1.,u)*.6),G0(p)))(BN(p,N,A,cv)[0])
H_=lambda P,a,b,wt,m=True,n=5,sd=7,st=2:P_(rhorn(P,a,b,bh,0,0,m,n,1.,sd,st),wt)
BB+=[H_([(.32,-.05,1.12),(.40,-.10,1.27),(.50,-.10,1.42),(.62,-.04,1.50)],.048,.007,shoulder),H_([(.36,.04,1.12),(.48,.05,1.25),(.62,.09,1.34),(.75,.17,1.36)],.046,.007,shoulder),H_([(.31,.12,1.10),(.38,.21,1.22),(.47,.31,1.30),(.60,.39,1.30)],.040,.006,shoulder)]
for i in range(11): a=2*PI*(i+.5)/11; d=V(np.sin(a),-np.cos(a)*.9,0); c=V(0,0,1.160)+d*.170; BB.append(H_([tuple(c),tuple(c+d*.045-V(0,0,.030)),tuple(c+d*.055-V(0,0,.095))],.026,.004,shoulder,False,3,5,2))
for t in (0,1):      # the two long bones of the forearm, tied on with cord
    s_=1 if t else -1; off=RW@V(.055*s_,-.070,0); a,b=V(*pt(EL,WR,-.02))+off,V(*pt(EL,WR,.92))+off; BB.append(Part(lambda p,a=a,b=b:U(U(cap(mir(p),a,b,.030,.027),sph(mir(p),a,.043),.025),sph(mir(p),b,.038),.02),BN,FORE,0.,(0,(a[1]+b[1])/2,(a[2]+b[2])/2),((max(a[0],b[0]))+.06,.09,abs(a[2]-b[2])/2+.06)))
BB+=[Part(lambda p:(lambda s,r,a:np.minimum(np.abs(s-.055),np.abs(s-.175))*0+np.maximum(np.abs(r-.105-.018*np.cos(a))-.012,np.minimum(np.abs(s-.055),np.abs(s-.175))-.017))(*axis(mir(p),EL,WR))*.9,STR,FORE,0.,(0,0,.83),(.64,.18,.18))]
def grv(p): q=mir(p); return np.maximum(np.maximum(np.abs(ln((q[:,:2]-V(.171,.005))*V(1,1.05))-.118-.02*np.clip(p[:,2]-.2,0,1))-.020,np.abs(p[:,2]-.250)-.095+.35*np.abs(q[:,0]-.171)),p[:,1]-.03)*.85
BB+=[Part(grv,carved(BN,lambda p:(lambda q:np.minimum(np.abs(np.abs(q[:,0]-.171)-.5*np.abs(np.modf(p[:,2]/.07+20)[0]-.5)*.07-.012)+9*(p[:,1]>0),9.))(mir(p)),.007),SHIN)]
for sx in (1,-1): BB.append(Part(skullf((.171*sx,-.125,.385),.060),skull_c((.171*sx,-.125,.385),.060),SHIN,0.,(.171*sx,-.125,.385),(.07,.07,.08)))
BB+=[Part(lambda p:un([cap(mir(p),(.172+x,-.200+abs(x)*.3,.060),(.172+x*1.25,-.305+abs(x)*.4,.022),.026,.005) for x in (-.070,0,.070)]),BN,FOOT,0.,(0,-.24,.04),(.32,.09,.06))]
for i in range(10):      # ribs hung round the hips
    a=2*PI*(i+.5)/10; d=V(np.sin(a),-np.cos(a)*.92,0); s=V(np.cos(a),np.sin(a),0)*(1 if np.sin(a)>0 else -1); c=V(0,0,.640)+d*.268; l=.26 if i%2 else .20; BB.append(H_([tuple(c),tuple(c+d*.075-V(0,0,.42*l)),tuple(c+d*.095-V(0,0,.80*l)-s*.01),tuple(c+d*.060-V(0,0,1.12*l)-s*.03)],.030,.006,skirt,False,4,6,2))
# ================================================================ the dragon's skull
EYE=(.262,-.560,.925)
def bs(p):
    q=mir(p); d=hdome(p)-.004; d=np.maximum(d,.10+.030*np.abs(np.sin(np.arctan2(p[:,0],p[:,1])*5))-p[:,2]); d=U(d,cap(q*V(1,1,1.25),(.03,-.30,.90*1.25),(.045,-1.00,.735*1.25),.255,.120),.10)          # the snout
    d=U(d,ell(q,(.085,-1.04,.775),(.075,.090,.065)),.04); d=U(d,cap(q,(.30,-.62,1.035),(.42,-.20,1.09),.050,.070),.05); d=U(d,cap(q,(.10,-.60,1.030),(.31,-.63,1.030),.040,.050),.04)      # nose, brow ridges
    d=U(d,tube(q,[(.36,-.52,.80),(.52,-.34,.62),(.555,-.16,.40),(.50,-.10,.16)],[.070,.062,.066,.085],.03),.03)      # the cheekbone, down beside the face
    d=S(d,ell(q,EYE,(.115,.130,.090),rot(0,0,.5)),.02); d=S(d,ell(q,(.060,-1.095,.830),(.030,.060,.034)),.012); d=S(d,ell(p,(0,.02,.38),(.520,.525,.550)),.02)
    return S(d,U(box(p,(0,-.62,.33),(.400,.62,.330),.15),box(p,(0,-.05,-.24),(.80,.80,.20),.05)),.03)
def bs_c(p,N,A,cv):
    k,g=BN(p,N,A,cv); q=mir(p); n=fbm(p,5.,3,3); k=mix(k,rgb('B08C56'),.30*sm(.54,.74,n)); cr=sm(.010,.004,np.abs(fbm(p,4.2,21,3)-.5)*.4)*sm(.50,.60,fbm(p,2.4,8,2)); k=mix(k,rgb('4A2E16'),cr*.8); e=ell(q,EYE,(.115,.130,.090),rot(0,0,.5)); k=mix(k,rgb('2A170C'),sm(.03,.0,e)*.85)
    ru=np.minimum(spiral(q[:,0]-.27,(q[:,1]-.10)*1.0,.17,.075)+9*(p[:,2]<.75),np.abs(ln(np.stack([q[:,0]-.27,q[:,1]-.10],-1))-.200)+9*(p[:,2]<.72)); m=sm(.013,.007,ru); k=mix(k,rgb('5A3A1C'),sm(.028,.013,ru)*.7); k=mix(k,rgb('BFFFF0'),m); i_=inside(p); return mix(k,rgb('1C1008'),i_),(g+rgb(TEAL)*(m*.75)[:,None])*(1-i_)[:,None]
HDL=lambda p:opening(p,hdome(p)+.012,.405,.335)
BS_=[Shape(bs,bs_c),Shape(HDL,lambda p,N,A,cv:(lambda k:(mix(k,rgb('140A06'),inside(p)),G0(p)))(LTH(p,N,A,cv)[0])),Shape(lambda p:sph(mir(p),(.255,-.545,.915),.068),lambda p,N,A,cv:(lambda t:(mix(rgb('E8FFF8'),rgb('14A890'),t),mix(rgb('B8FFEE'),rgb('0E9C84'),t)*.9))(sm(.028,.066,ln(mir(p)-V(.275,-.605,.930)))),0.,(0,-.545,.915),(.34,.08,.08))]
for i in range(6):     # its upper teeth, along the snout
    t=i/5.; x,y,z=.185-.075*t*t*1.1,-.555-.50*t,.690-.045*t; l=.085+.055*(i in (3,4)); BS_.append(rhorn([(x+.02,y,z+.03),(x+.022,y-.006,z-l*.45),(x+.008,y+.006,z-l)],.030,.004,bh,0,0,True,3,1.,5,2))
HR=lambda P,a,b,k,am:rhorn(P,a,b,lambda p,N,A,cv,u:(lambda K:(mix(mix(rgb('6A4826'),K,sm(.0,.35,u)),rgb('3A2412'),sm(.72,1.,u)*.85),G0(p)))(BN(p,N,A,cv)[0]),k,am,True,7,1.,8,2)
BS_+=[HR([(.36,-.04,.96),(.56,.16,1.16),(.72,.46,1.30),(.80,.80,1.32),(.78,1.06,1.22)],.115,.010,10,.014),HR([(.46,.10,.72),(.68,.30,.80),(.84,.56,.82),(.88,.78,.76)],.085,.008,8,.011),HR([(.50,-.02,.40),(.68,.12,.38),(.80,.30,.32),(.82,.46,.24)],.060,.007,6,.009)]
for i,(fi,l) in enumerate([(-.25,.15),(.12,.20),(.52,.21),(.94,.20),(1.36,.17)]): n_=V(0,np.sin(fi),np.cos(fi)); ta=V(0,np.cos(fi),-np.sin(fi)); c=DC+n_*V(0,.52,.56); BS_.append(rhorn([tuple(c),tuple(c+n_*l*.7+ta*.04),tuple(c+n_*l*1.1+ta*.17)],.060,.008,bh,0,0,False,4,1.,6,2))
# ================================================================ the backbone
BP=curve([(0,.255,.30),(0,.300,.10),(0,.300,-.14),(0,.360,-.40),(.02,.560,-.64),(.05,.840,-.74),(.04,1.10,-.62),(.0,1.24,-.38)],4); BP=np.array(BP,np.float32); BL_=np.concatenate([[0],np.cumsum(ln(BP[1:]-BP[:-1]))]); KP=[]
nv=13
for i in range(nv):
    u=(i+.5)*BL_[-1]/nv; at=lambda x:np.array([np.interp(x,BL_,BP[:,k]) for k in range(3)]); c=at(u); d=at(min(u+.03,BL_[-1]))-at(max(u-.03,0)); d/=np.linalg.norm(d); o=np.cross(d,V(1,0,0)); o/=np.linalg.norm(o); o=o if (o[1]>0 or o[2]>0) and o@V(0,1,.3)>0 else -o; r=.072*(1-.62*i/nv); R=np.stack([V(1,0,0),o,np.cross(V(1,0,0),o)],-1).astype(np.float32); k_=1-.45*i/nv
    def vf(p,c=tuple(c),R=R,r=r,k_=k_): q=loc(p,c,R)/k_; d_=U(ell(q,(0,0,0),(.074,.060,.056)),cap(mir(q),(.03,.0,0),(.150,.020,-.030),.030,.012),.02); return U(d_,cap(q,(0,.04,0),(0,.170,-.050),.034,.010),.02)*k_
    KP.append(Shape(vf,BN if i%2 else BO,0.,tuple(c),(.20*k_+.02,)*3))
KP+=[rhorn([tuple(x) for x in BP[::4]],.030,.012,lambda p,N,A,cv,u:(mix(rgb('0E6A5C'),rgb('9CFFE8'),sm(.2,.8,fbm(p,14,3,2))),mix(rgb('0E6A5C'),rgb('4CF0D0'),sm(.2,.8,fbm(p,14,3,2)))*.8),0,0,False,4,1.,5,2),rhorn([tuple(BP[-1]),(0,1.27,-.22),(0,1.18,-.06)],.050,.005,bh,0,0,False,4,1.,6,2)]
for i,(z,L) in enumerate(((.20,.40),(.06,.34),(-.08,.26))): KP.append(rhorn([(.03,.275,z),(.17,.345,z+.02),(.17+L*.55,.350,z-.02),(.17+L*.85,.27,z-.12)],.034,.008,bh,0,0,True,4,1.,6,2))
QB={'BBody':PT(BB,(-.86,-.46,-.01),(.86,.48,1.54),.0074,12000,1.15,.016,aow=.65,edge=.010,locks=BB),'BSkull':PT(BS_,(-1.0,-1.18,-.24),(1.0,1.14,1.48),.0118,4200,1.2,.024,aow=.6,edge=.012,locks=BS_),'BSpine':PT(KP,(-.62,.16,-.90),(.62,1.36,.44),.0085,2200,.95,.018,aow=.55,locks=KP)}
if __name__=='__main__': build_set(QB,'bonek',sys.argv,('hero_knight',),{'BSkull':1.241,'BSpine':.973},('BBody',))
