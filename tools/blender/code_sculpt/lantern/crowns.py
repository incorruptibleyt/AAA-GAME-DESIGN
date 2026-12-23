"""The Bone Drop's legendary heads: CAntler = a stag's pelt and its antlers, CPhantom = a ghost ram's horns and burning
mane, CMask = a cracked skull with a spine over its crown and ribs round it. (0,0,0 = the head bone; one sheet for the three.)"""
from jade import *
def rhorn(ctrl,r0,r1,col,ridges=0,amp=0.,mirror=True,n=7,pw=1.,sides=8,step=2,saw=True,k=.012):
    """a tapering horn with rings; col(p,N,A,cv,u) gets how far along it a point is (0 root .. 1 tip)"""
    P=np.array(curve(ctrl,n),np.float32); m=len(P); L=np.concatenate([[0],np.cumsum(ln(P[1:]-P[:-1]))]); L/=L[-1]; R=r0+(r1-r0)*L**pw; c,h=bb(P,max(r0,r1)+.02)
    def fu(p):
        q=mir(p) if mirror else p; d=np.full(len(q),9.,np.float32); u=np.zeros(len(q),np.float32)
        for i in range(m-1):
            a,b=P[i],P[i+1]; ab=b-a; s=np.clip(((q-a)@ab)/(ab@ab),0,1); e=ln(q-a-s[:,None]*ab)-(R[i]+(R[i+1]-R[i])*s); g=e<d; d=np.where(g,e,d); u=np.where(g,L[i]+(L[i+1]-L[i])*s,u)
        return d,u
    def f(p):
        d,u=fu(p)
        if ridges: w=np.modf(u*ridges)[0]; d=d+amp*(1-.7*u)*((1-w)**2 if saw else .5-.5*np.cos(w*2*PI))
        return d*.9
    def c_(p,N,A,cv): return col(p,N,A,cv,fu(p)[1])
    s=Shape(f,c_,k,(0,c[1],c[2]),(abs(c[0])+h[0],h[1],h[2])) if mirror else Shape(f,c_,k,c,h)
    ix=sorted(set(list(range(0,m,step))+[m-1])); lo=fixn(tube_mesh(P[ix],R[ix]*1.04,sides),lambda p:cap_min(p,P,R)); s.low=join_([lo,(lo[0]*V(-1,1,1),lo[1][:,::-1].copy())]) if mirror else lo; s.fu=fu; return s
def cap_min(p,P,R):
    d=None
    for i in range(len(P)-1): e=cap(p,tuple(P[i]),tuple(P[i+1]),R[i],R[i+1]); d=e if d is None else np.minimum(d,e)
    return d
def opening(p,d,w=.400,top=.330):
    """a hood: hollow, open at the face and underneath"""
    d=S(d,ell(p,(0,.02,.38),(.520,.525,.550)),.02); return S(d,U(box(p,(0,-.62,.33),(w,.62,top),.15),box(p,(0,-.05,-.24),(.80,.80,.20),.05)),.03)
def inside(p): return sm(.02,-.01,hdome(p)+.055)*sm(.70,.60,p[:,2])
def tufts(p,row=.105,wid=.120): e,i,j,h=scale_uv(p@DN+2.,p[:,0]/.30,.30,row,wid); return e,i,j,h
def rim(n,st,L,w,t,seed,back=.30,out=.34,z0=.36,r=.46,rz=.40,a0=-2.35,a1=2.35,y=-.34,J=.2):
    """locks round the face opening, combed out and back; angle 0 is straight up"""
    o=[]; rs=np.random.RandomState(seed)
    for i in range(n):
        a=a0+(a1-a0)*(i+.5)/n; d=V(np.sin(a),0,np.cos(a)); c=V(np.sin(a)*r,y,z0+np.cos(a)*rz); l=L*rs.uniform(1-J,1+J); side=V(np.cos(a),0,-np.sin(a))
        o.append(lk([tuple(c-d*.05),tuple(c+d*out*l+V(0,-.05,0)),tuple(c+d*(out*2.1)*l+V(0,.10*l/.3,-.03)),tuple(c+d*(out*2.5)*l+V(0,back,-.08))],w,t,st,seed*10.+i,False,tuple(side)))
    return o
def nape(n,st,L,w,t,seed,spread=1.75,r=.50,z=.16,drop=1.):
    o=[]; rs=np.random.RandomState(seed)
    for i in range(n):
        a=(i-(n-1)/2)/((n-1)/2)*spread; l=L*rs.uniform(.86,1.12); d=V(np.sin(a)*.95,np.cos(a)*.95,0); c=V(0,.05,z)+d*r
        o.append(lk([tuple(c-d*.06+V(0,0,.05)),tuple(c+d*.12-V(0,0,.05)),tuple(c+d*.18-V(0,0,.55*l*drop)),tuple(c+d*.27-V(0,0,.95*l*drop))],w,t,st,seed*10.+i,False,(float(np.cos(a)),float(-np.sin(a)),0)))
    return o
# ================================================================ the stag
FU=[(0,'4A2A16'),(.35,'8A5226'),(.75,'C98A44'),(1.,'EBC484')]; FL=[(0,'8C7258'),(.35,'D9C3A2'),(.9,'FFF6E4')]; MO=[(0,'2C4A1C'),(.4,'5E8F2E'),(1.,'B9DB5E')]
def pelt(p): return opening(p,hdome(p)-.012)
def pelt_f(p): e,i,j,h=tufts(p); return pelt(p)-.026*np.clip(e,0,1)**2*h*sm(-.42,-.20,p[:,1])-.006*fbm(p*V(1,.35,.35),34,3,2)
def pelt_c(p,N,A,cv):
    e,i,j,h=tufts(p); st=fbm(p*V(1,.22,.22),36,3,3); k=ramp([(0,'53301A'),(.5,'97602E'),(1.,'D79B55')],.62*e+.55*(st-.5)+.22*hsh(i*7+j,4.)); q=mir(p); s=q[:,0]; k=mix(k,rgb('3A2012'),.75*sm(.13,.03,s+.03*fbm(p,14,2,2))*sm(-.45,-.2,p[:,1])); sp=[hsh(i*3+j,9.)>.72][0]; k=mix(k,rgb('FBE9C6'),.85*sp*sm(.55,.35,e)*sm(.0,.15,p[:,1])); k=mix(k,rgb('2A170F'),inside(p)); return k,G0(p)
def ant(p,N,A,cv,u):
    b=bonec('F6E6C2','B08A58',5.)(p,N,A,cv)[0]; g=fbm(p*V(1,1,.18),30,7,3); k=mix(rgb('5B3A22'),b,sm(.0,.34,u+.4*(g-.5))); k=k*(.78+.42*g)[:,None]; k=mix(k,rgb('FFFBEA'),sm(.70,1.,u)*.8)
    m=fbm(p,11,21,3); k=mix(k,mix(rgb('3E6A22'),rgb('9CC74A'),sm(.4,.7,fbm(p,40,3,2))),sm(.55,.60,m+.10*N[:,2]-.10*u)); return k,G0(p)
BM=[(.21,-.02,.93),(.36,.10,1.20),(.62,.14,1.42),(.84,.04,1.68),(.86,-.14,2.02)]
CANT=[Shape(pelt_f,pelt_c)]
CANT+=[rhorn(BM,.105,.026,ant,0,mirror=True,n=6,pw=1.1,sides=8,step=2)]
for a,r in (([(.25,.01,.99),(.28,-.24,1.10),(.31,-.42,1.26),(.30,-.46,1.46)],.050),([(.42,.12,1.26),(.50,-.10,1.42),(.52,-.22,1.62),(.48,-.24,1.80)],.048),([(.66,.13,1.46),(.62,.02,1.66),(.60,.02,1.88),(.66,.06,2.06)],.044),([(.78,.08,1.60),(.98,.10,1.72),(1.10,.08,1.92),(1.10,.04,2.10)],.042),([(.60,.14,1.41),(.74,.34,1.44),(.84,.48,1.58),(.84,.52,1.76)],.040)): CANT.append(rhorn(a,r*1.25,.016,ant,0,mirror=True,n=5,sides=6,step=2))
# ears, and leaves of gold at the brow
CANT+=[lk([(.44,.02,.80),(.62,-.02,.90),(.82,.02,.92),(.98,.10,.84)],.125,.050,FU,1.,side=(.1,-.75,.9)),lk([(.47,-.045,.80),(.63,-.085,.885),(.80,-.05,.905),(.90,.02,.86)],.076,.030,FL,2.,side=(.1,-.75,.9))]
LEAF=[(0,'9A5A12'),(.4,'E8A62C'),(1.,'FFE99A')]
for i,x in enumerate((.055,.155,.255)): CANT.append(lk([(x,-.50+.25*x*x*4,.80-.10*x),(x*1.5+.02,-.60+.9*x*x,.90-.12*x),(x*2.1+.02,-.545+1.0*x*x,1.03-.25*x)],.062,.022,LEAF,5.+i,side=(1,.2,-.4)))
CANT+=[Shape(lambda p:ell(p,(0,-.585,.815),(.050,.034,.062)),glow('FFE08A','FF8A1C',.75),0.,(0,-.585,.815),(.06,.05,.07)),Shape(lambda p:torus(p,(0,-.560,.815),.060,.018,rot(-.12,0,0),1),GOLD2,0.,(0,-.56,.815),(.09,.05,.09))]
# lit berries hung in the antlers, moss and lichen
BR_=[(.52,-.02,1.33),(.74,.10,1.42),(.92,.04,1.60),(.34,-.30,1.10)]
CANT+=[Shape(lambda p:un([sph(mir(p),b,.050) for b in BR_]),glow('FFE890','FF7A1E',.9),0.,(0,-.08,1.36),(.98,.30,.32))]
for i,(c,l) in enumerate([((.40,.10,1.22),.30),((.70,.12,1.46),.34),((.86,.0,1.72),.26),((.56,.13,1.38),.20)]): CANT.append(lk([(c[0],c[1],c[2]+.04),(c[0]+.02,c[1]-.01,c[2]-l*.45),(c[0]-.01,c[1]+.02,c[2]-l)],.050,.024,MO,20.+i,side=(1,.3,0)))
CANT+=rim(15,FL,.30,.105,.050,3,back=.16)+nape(11,FU,.44,.125,.055,4)
# a mane down the back of the head, cream at the tips, and a wreath of leaves round the antlers' feet
MA=[(0,'5B3319'),(.40,'A96C34'),(.75,'EBC98C'),(1.,'FFF4D8')]
for i,(fi,L_,w) in enumerate([(.30,.40,.115),(.72,.48,.125),(1.15,.52,.125),(1.60,.50,.115)]):
    n_=V(0,np.sin(fi),np.cos(fi)); ta=V(0,np.cos(fi),-np.sin(fi)); c=DC+n_*V(0,.545,.58)
    CANT.append(lk([tuple(c-n_*.06-ta*.08),tuple(c+n_*.13),tuple(c+n_*.17+ta*.50*L_),tuple(c+n_*.27+ta*.95*L_)],w,.060,MA,40.+i,False,(1,0,0)))
    CANT.append(lk([(.15,*tuple((c-n_*.08)[1:])),(.21,*tuple((c+n_*.07+ta*.08)[1:])),(.25,*tuple((c+n_*.09+ta*.45*L_)[1:])),(.23,*tuple((c+n_*.17+ta*.80*L_)[1:]))],w*.85,.050,MA,50.+i,True,(1,0,.2)))
LV=[(0,'24481A'),(.45,'5D9A2C'),(1.,'CDE86A')]
for i,a in enumerate(np.linspace(-.9,3.6,7)):
    d=V(np.cos(a),np.sin(a),.35); d/=np.linalg.norm(d); c=V(.26,.02,.98); CANT.append(lk([tuple(c+d*.05),tuple(c+d*.15+V(0,0,.03)),tuple(c+d*.27)],.062,.018,LV,60.+i,True,(float(-np.sin(a)),float(np.cos(a)),0.)))
# ================================================================ the ghost ram
GH=[(0,'140C34'),(.30,'3A24A8'),(.62,'2FA6F0'),(.88,'C8FFFF')]
def lit(sh,k0=.25,k1=1.,pw=1.):
    """makes a lock glow, brighter towards its tip"""
    c0=sh.col
    def c(p,N,A,cv): k,_=c0(p,N,A,cv); l=k@V(.3,.55,.15); return k,k*(k0+(k1-k0)*sm(.12,.85,l))[:,None]
    sh.col=c; return sh
def veil(p): return opening(p,hdome(p)-.004,.395,.325)
def veil_f(p): w=np.sin(np.arctan2(p[:,0],p[:,2]-.3)*9+p[:,1]*5+3*fbm(p,3,2,2)); return veil(p)-.014*w*sm(-.40,.1,p[:,1])
def veil_c(p,N,A,cv):
    w=np.sin(np.arctan2(p[:,0],p[:,2]-.3)*9+p[:,1]*5+3*fbm(p,3,2,2)); k=mix(rgb('150E38'),rgb('3B2C92'),sm(-.8,1.,w)); v=np.abs(fbm(p,5.5,8,3)-.5); g=sm(.030,.0,v); k=mix(k,rgb('4FD0FF'),g*.8); i_=inside(p); k=mix(k,rgb('0A0720'),i_); return k,k*(g*.8*(1-i_)+.10)[:,None]
def ram(p,N,A,cv,u):
    R_=40; w=np.modf(u*R_*.5)[0]; k=ramp([(0,'2A1A86'),(.30,'5A3CE0'),(.62,'35B8F6'),(.88,'B8FFFF'),(1.,'FFFFFF')],u+.16*(fbm(p,9,3,3)-.5)); k=k*(.55+.55*w)[:,None]; v=np.abs(fbm(p,8,12,3)-.5); g=sm(.040,.0,v)*(1-.5*u); k=mix(k,rgb('BFFBFF'),g*.7); return k,k*(.30+.55*u+.4*g)[:,None]
SP=[]; 
for i in range(15):
    t=i/14; a=1.95-t*6.1; r=.47*(1-.60*t**.9); SP.append((.27+.10*min(t*4,1)+.50*t**1.15,.18-r*np.cos(a)*.95+.02,.80+r*np.sin(a)*.98))
SP=[(.17,.06,.86),(.24,.20,1.12)]+SP[1:]
CPH=[Shape(veil_f,veil_c),rhorn(SP,.165,.016,ram,20,.030,True,4,.85,9,2)]
def iron(p,N,A,cv): return metal('8C93B8','23264A',5.)(p,N,A,cv)
CPH+=[Shape(lambda p:np.maximum(np.maximum(np.abs(hdome(p)+.004)-.030,np.abs(p[:,2]-(.745+.05*np.cos(p[:,0]*5)))-.055),p[:,1]+.02)-.006,iron,0.,(0,-.30,.76),(.62,.34,.16)),
 Shape(lambda p:U(ell(p,(0,-.560,.845),(.085,.040,.120)),ell(mir(p),(.075,-.55,.80),(.05,.03,.05)),.02),iron,.0,(0,-.56,.83),(.16,.07,.15)),
 Shape(lambda p:ell(p,(0,-.598,.850),(.046,.030,.076)),glow('D8FFFF','35C4FF',1.),0.,(0,-.598,.85),(.06,.04,.09))]
for i,(x,w) in enumerate([(.19,.03),(.33,.028)]): CPH.append(Shape(lambda p,x=x:sph(mir(p),(x,-.555+.55*x*x*1.6,.775-.02*(x>.3)),.026),glow('D8FFFF','35C4FF',1.),0.,(0,-.50,.77),(.40,.12,.05)))
CPH+=[lit(s,.15,.9) for s in rim(13,GH,.24,.090,.040,6,back=.20,out=.30,a0=-2.2,a1=2.2)]
# the burning mane: long tongues from the crown down the back
for i,(fi,L_,w) in enumerate([(-.10,.52,.120),(.30,.66,.135),(.72,.74,.140),(1.15,.76,.140),(1.60,.70,.130)]):
    n_=V(0,np.sin(fi),np.cos(fi)); ta=V(0,np.cos(fi),-np.sin(fi)); c=DC+n_*V(0,.545,.58)
    CPH.append(lit(lk([tuple(c-n_*.06-ta*.08),tuple(c+n_*.16+ta*.05),tuple(c+n_*.22+ta*.50*L_),tuple(c+n_*.40+ta*.98*L_)],w,.065,GH,40.+i,False,(1,0,0)),.15,1.))
    if i: 
        for sx in (1,): CPH.append(lit(lk([(.15,*tuple((c-n_*.08)[1:])),(.22,*tuple((c+n_*.10+ta*.10)[1:])),(.27,*tuple((c+n_*.14+ta*.45*L_)[1:])),(.24,*tuple((c+n_*.26+ta*.85*L_)[1:]))],w*.85,.050,GH,50.+i,True,(1,0,.2)),.15,.95))
CPH+=[lit(s,.12,1.) for s in nape(11,GH,.56,.110,.050,7)]
# ================================================================ the bone mask
# (Dec 23, second one: the first had a fan of long bones and painted signs, and read as a feather headdress, which belongs
# to real peoples. This one is the game's own bone chain: a skull with a spine over its crown and ribs that hold on tight.)
BN=bonec('FBEFD2','B4935F',3.); TEA=glow('B8FFF0','12C9A6',.9); COAL=metal('4A4D60','16171F',7.)
def leath(p): return opening(p,hdome(p),.42,.36)
def leath_c(p,N,A,cv): k,_=COAL(p,N,A,cv); k=k*(.72+.5*fbm(p,16,4,3))[:,None]; return mix(k,rgb('0C0B10'),inside(p)),G0(p)
def msk(p):
    q=mir(p); d=ell(q,(0,-.16,.44),(.520,.500,.520)); d=U(d,ell(q,(0,-.60,.35),(.175,.150,.260)),.10)              # the long face
    d=U(d,cap(q,(.02,-.665,.735),(.41,-.41,.945),.080,.090),.07)                                                     # brow
    d=U(d,ell(q,(.360,-.450,.355),(.125,.130,.100),rot(0,.0,.35)),.07); d=U(d,cap(q,(.05,-.655,.115),(.30,-.48,.105),.090,.085),.06)   # cheekbone, upper jaw
    d=S(d,ell(q,(.215,-.660,.545),(.138,.200,.095),rot(0,-.38,.10)),.045); d=S(d,ell(q,(.040,-.760,.350),(.034,.10,.075),rot(0,-.30,0)),.02)    # eyes, nose
    d=S(d,ell(p,(0,.02,.38),(.485,.510,.500)),.02); d=np.maximum(d,p[:,1]+.24+.10*np.cos(p[:,2]*7)); return np.maximum(d,-(p[:,2]-.045))
SPLIT=[[(-.02,1.05),(.045,.955),(-.01,.890),(.075,.815),(.050,.760),(.130,.690)],[(.045,.955),(.12,.985),(.17,.945)],[(-.315,.455),(-.355,.385),(-.305,.330),(-.345,.255)],[(.075,.815),(.160,.835),(.205,.795)]]
def split(p):
    """the cracks its soul light leaks through: down the brow into one eye, and over the other cheek"""
    q=p[:,[0,2]]+(.020*np.stack([fbm(p,17,5,2)-.5,fbm(p,17,9,2)-.5],1)).astype(np.float32); d=np.full(len(p),9.,np.float32)
    for L in SPLIT:
        for i in range(len(L)-1): a,b=V(*L[i]),V(*L[i+1]); ab=b-a; t=np.clip(((q-a)@ab)/(ab@ab),0,1); d=np.minimum(d,ln(q-a-t[:,None]*ab)+.006*(i/len(L)))
    return d
def msk_f(p): return msk(p)+.016*sm(.020,.004,split(p))*(p[:,1]<-.30)
def msk_c(p,N,A,cv):
    k,_=BN(p,N,A,cv); fr=p[:,1]<-.30; d=split(p); g=sm(.013,.007,d)*fr; k=mix(k,rgb('4A3018'),.8*sm(.040,.014,d)*fr); k=mix(k,rgb('7CFFE2'),g); crack=sm(.014,.0,np.abs(fbm(p,6,31,3)-.5))*(1-g); k=mix(k,rgb('5A3A22'),.7*crack)
    inn=sm(.03,.0,ell(p,(0,.02,.38),(.485,.510,.500)))*(p[:,1]>-.44); k=mix(k,rgb('1A0E0C'),inn); return k,(rgb('30F0C8')*g[:,None])*.9
def mteeth(p):
    q=mir(p); d=[]
    for i,(x,y,l) in enumerate([(.035,-.735,.10),(.105,-.715,.115),(.180,-.665,.190),(.250,-.610,.11),(.310,-.550,.09)]): d.append(cap(q,(x,y,.095),(x*1.02,y-.010,.080-l),.036,.006))
    return un(d,.01)
CMK=[Shape(leath,leath_c),Shape(msk_f,msk_c),Shape(mteeth,BN,.012,(0,-.65,.0),(.36,.14,.14)),
 Shape(lambda p:ell(mir(p),(.205,-.500,.555),(.150,.035,.130)),lambda p,N,A,cv:(lambda r:(mix(rgb('0B0808'),rgb('C8FFF0'),sm(.052,.030,r)),(rgb('2CF5C4')*sm(.095,.030,r)[:,None])))(ln((mir(p)-V(.205,0,.560))[:,[0,2]])),0.,(0,-.50,.555),(.37,.05,.14))]
def hb(p,N,A,cv,u): k,_=BN(p,N,A,cv); k=mix(rgb('4A2C1C'),k,sm(.0,.30,u)); b=np.abs(np.modf(u*9)[0]-.5); k=k*(.80+.20*sm(.05,.16,b))[:,None]; return mix(k,rgb('2A1712'),sm(.80,.97,u)),G0(p)
CMK+=[rhorn([(.36,-.30,.90),(.62,-.30,1.00),(.86,-.38,1.18),(.90,-.52,1.44),(.80,-.62,1.62)],.115,.012,hb,11,.016,True,6),rhorn([(.42,-.36,.24),(.60,-.42,.14),(.68,-.56,.06),(.62,-.70,.08)],.060,.010,hb,6,.010,True,5,sides=6)]
def dome(fi,th=0.,k=1.):
    """over the crown: fi 0 the top .. 1.6 the nape, th out to the side; the place and the way out of the head there"""
    n=V(np.sin(th),np.cos(th)*np.sin(fi),np.cos(th)*np.cos(fi)); return V(0,.05,.46)+n*V(.575,.580,.600)*k,n
VT=[]   # the spine's bones: place, out, along, size
for i in range(11): fi=-.24+.195*i; c,n=dome(fi,0,1.055); VT.append((c,n,V(0,np.cos(fi),-np.sin(fi)),1.14-.020*i))
for c,sz,t in [((0,.715,.235),.80,.25),((0,.755,.115),.72,.35),((0,.805,.005),.64,.50),((0,.865,-.090),.56,.70)]: VT.append((V(*c),V(0,np.cos(t),np.sin(t)),V(0,np.sin(t),-np.cos(t)),sz))
def vert(c,n,ta,sz):
    R=np.stack([V(1,0,0),ta,n],1).astype(np.float32)
    def f(p):
        q=loc(p,c,R)/sz; m=mir(q); d=ell(m,(0,0,0),(.088,.054,.070)); d=U(d,cap(m,(.05,.0,.010),(.155,.026,.0),.034,.022),.03); d=U(d,cap(m,(0,.0,.05),(0,.078,.150),.038,.014),.03); return d*sz*.9
    return Shape(f,BN,.0,tuple(float(x) for x in c),(.17*sz,.17*sz,.17*sz))
CMK+=[vert(*v) for v in VT]
JN=[(VT[i][0]+VT[i+1][0])*.5-(VT[i][1]+VT[i+1][1])*.5*.004 for i in range(len(VT)-1)]   # soul light in every joint
CMK+=[Shape(lambda p:un([sph(p,tuple(j),.050 if i<11 else .036) for i,j in enumerate(JN)]),glow('C8FFF2','12D9B0',1.),0.,(0,.36,.50),(.09,.62,.66))]
def rb(p,N,A,cv,u): k,_=BN(p,N,A,cv); k=mix(k,rgb('8A6A42'),.55*sm(.72,1.,u)+.35*sm(.10,.0,u)); return k,G0(p)
for i,(fi,ln_) in enumerate([(-.045,.86),(.345,1.02),(.735,1.10),(1.125,1.12),(1.515,1.00)]):
    CMK.append(rhorn([tuple(dome(fi+.30*t*t,.10+ln_*t,1.05+.055*np.sin(PI*min(t*1.15,1.)))[0]) for t in np.linspace(0,1,6)],.056,.030,rb,0,0.,True,3,1.,6,2))
QC={'CAntler':PT(CANT,(-1.20,-.80,-.46),(1.20,1.02,2.16),.0125,3600,1.,.024,aow=.6,locks=CANT),'CPhantom':PT(CPH,(-1.10,-.80,-.56),(1.10,1.25,1.56),.0120,3200,1.,.024,aow=.6,locks=CPH),'CMask':PT(CMK,(-1.12,-.92,-.44),(1.12,.98,1.92),.0120,4200,1.05,.024,aow=.6,locks=CMK)}
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); only=sys.argv[2].split(',') if len(sys.argv)>2 and sys.argv[2] else list(QC); q={k:dict(QC[k]) for k in only}
    if T<=1024:
        for v in q.values(): v['h']*=1.35
    for v in q.values(): v['low']=with_locks(v['locks'],v['lo'],v['hi'],v['h'],v['tris']); v['round']=True
    lo,files=finish(q,T,'crowns' if T>1024 else 'crownst','out',None,.8)
    if T>1024: webp(files,'out/crowns'); export(list(lo.values()),'out/crowns.glb')
    for i,k in enumerate(only): lo[k].location=(i*2.5,0,1.241)
    heroes(['hero_knight','hero_rogue','hero_mage'][:len(only)],2.5,('Head','Body')); sc=bpy.context.scene
    for o in bpy.data.objects:
        if o.name.startswith('Ico'): o.hide_render=True
    w=len(only)-1
    for n,(az,el) in dict(a=(14,6),b=(205,14),c=(180,50)).items(): shot(f'out/c_{n}.png',(w*1.25,.05,1.55),5.6+w*3.4,az,el,(620+w*420,760),62,10)
