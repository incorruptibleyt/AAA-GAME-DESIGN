"""Nightbloom (Bazaar): a flower that opens at night. NBody = leaves and a skirt of petals, NHood = the great flower the hero
looks out of, NWing = four leaf wings with lit veins, like a moth's."""
from plague import *
PV=[(0,'2A0C4E'),(.30,'6A24B8'),(.68,'C06AF6'),(.95,'F6D8FF')]; PM=[(0,'3C0A48'),(.30,'A8269E'),(.68,'F47CD8'),(.95,'FFE6F6')]; LFG=[(0,'0C2A16'),(.35,'1F6A34'),(.75,'58B848'),(.98,'CFF08A')]; LFT=[(0,'08222A'),(.35,'14605A'),(.75,'3CB89A'),(.98,'B8FFDC')]
GLW='9CFFE4'; MOS=hide('4C9E4A','123C1E',3.,7.); BRKK=hide('6A4A30','281810',6.,9.); POL=glow('FFF6B0','FFB83A',.8)
VN=lambda s,g=.55,**k:leaflet(s,GLW,g,8,1.5,.011,**k); PT_=lambda s:leaflet(s,'FFD8FF',.35,6,2.2,.010)
def fine(s,us=(0,.12,.28,.45,.62,.77,.89),n=6,g=1.05):
    """a rounder low mesh for a petal that shows its edge"""
    pts,ws,w,t,S_,m=s.raw; v,tr=lock_mesh(pts,ws,w,t,S_,us,n,g); s.low=join_([(v,tr),(v*V(-1,1,1),tr[:,::-1].copy())]) if m else (v,tr); return s
def wing(pts,w,t,st,s,side):
    """a leaf wing: narrow at the shoulder, wide and round at the end"""
    f=flame(pts,w,t,lk(pts,w,t,st,s,True,side).col,0.,12,True,side,0.,4.); ws=f.raw[1]; u=np.linspace(0,1,len(ws)); ws[:]=w*(1.12*u**.85*np.sqrt(np.clip(1-u**5,0,1))+.10*(1-u)+.03); return fine(f,(0,.15,.32,.50,.66,.79,.89,.96,.99),8,.97)
def vines(base,f):
    def c(p,N,A,cv): k,g=base(p,N,A,cv); d=f(p); m=sm(.013,.007,d); k=mix(k,rgb('BFF08A'),m*.35); m2=sm(.006,.002,d); return mix(k,rgb(GLW),m2),g+rgb('48E8B8')*(m2*.6)[:,None]
    return c
def spir(A,B,k_=26.,ph=0.):
    def f(p): s,r,a=axis(mir(p),A,B); return np.abs(np.modf((s*k_+a+ph)/(2*PI)+20)[0]-.5)*2*PI/k_*.9
    return f
def bod(p): return tor(p)+.006
def bod_c(p,N,A,cv):      # leaves laid over each other like scales
    s,a=1.32-p[:,2],np.arctan2(p[:,0],-p[:,1]); e,i,j,h=scale_uv(s,a,.23,.090,.125); k=mix(rgb('7ED05A'),rgb('1A5A30'),sm(.05,.95,e)); k=k*(.85+.3*hsh(i*7+j,3.))[:,None]; n=np.maximum(np.round(2*PI*.23/.125),3); x=np.modf(a*n/(2*PI)+.5*np.mod(i,2)+50)[0]-.5; k=mix(k,rgb('D6FFB0'),sm(.05,.02,np.abs(x))*.7*sm(1.,.8,e)); return mix(k,rgb('0A2414'),sm(.88,.97,e)),G0(p)
def bod_f(p): return bod(p)-scale_h(1.32-p[:,2],np.arctan2(p[:,0],-p[:,1]),.23,.090,.125,.009)
def blossom(c,r,wt,n=(0,-1,.25),st=PM,seed=1,m=6):
    """a small open flower at c looking along n"""
    R=frame_z(n,(0,0,1)); o=[]
    for i in range(m):
        a=2*PI*i/m; d=R[:,0]*np.cos(a)+R[:,1]*np.sin(a); s=-R[:,0]*np.sin(a)+R[:,1]*np.cos(a); C_=V(*c); o.append(P_(PT_(lk([tuple(C_+d*.08*r),tuple(C_+d*.62*r+R[:,2]*.22*r),tuple(C_+d*1.05*r+R[:,2]*.10*r)],.42*r,.13*r,st,seed*10.+i,False,tuple(s))),wt))
    o.append(Part(lambda p:sph(p,tuple(V(*c)+R[:,2]*.18*r),.26*r),POL,wt,0.,tuple(V(*c)+R[:,2]*.18*r),(.3*r,.3*r,.3*r))); return o
NB=[Part(lambda p:arms(p)-.002-fe(p)*.6,vines(MOS,spir(*AS)),ARM),Part(lambda p:legs(p)-.002-fk(p)*.6,vines(MOS,spir(*LS,30.,1.)),leg_wt),Part(bod_f,bod_c,torso),
 Part(lambda p:hem(p,.224,.24,.430,.010,10),MOS,skirt),Part(paw,hide('3C8A4C','123A20',8.,7.),HAND),Part(lambda p:wboot(p,-.004),vines(BRKK,lambda p:np.abs(p[:,2]-.10-.03*np.sin(p[:,1]*30))+.004),FOOT),
 Part(lambda p:torus(p*V(1,1.14,1),(0,0,.660),.262,.017,None,2),BRKK,w1('hips')),Part(lambda p:torus(p*V(1,1.14,1)+np.stack([p[:,0]*0,p[:,0]*0,.022*np.sin(np.arctan2(p[:,0],-p[:,1])*7)],-1),(0,0,.660),.274,.013,None,2),hide('58B848','1F6A34',9.),w1('hips'))]
# the toes curl up; leaves round the ankles, wrists and shoulders
NB+=[P_(rhorn([(.172,-.20,.055),(.172,-.27,.075),(.172,-.305,.13),(.172,-.27,.165)],.050,.016,lambda p,N,A,cv,u:BRKK(p,N,A,cv),0,0,True,5,sides=7),FOOT),Part(lambda p:sph(mir(p),(.172,-.262,.170),.026),POL,FOOT,0.,(0,-.262,.17),(.21,.04,.04))]
for i in range(5):
    a=2*PI*i/5+.5; d=V(np.sin(a),-np.cos(a),0); c=V(.171,.012,.185)+d*.085; NB.append(P_(VN(lk([tuple(c),tuple(c+d*.07+V(0,0,.05)),tuple(c+d*.13+V(0,0,.02))],.052,.018,LFG,20.+i,True,(float(np.cos(a)),float(np.sin(a)),0))),SHIN))
RW=frame_of(EL,WR)
for i in range(5):
    a=2*PI*i/5; d=RW@V(np.sin(a),-np.cos(a),0); up=RW[:,2]; s=RW@V(np.cos(a),np.sin(a),0); c=V(*pt(EL,WR,.80))+d*.070; NB.append(P_(VN(lk([tuple(c),tuple(c+d*.06+up*.07),tuple(c+d*.10+up*.17)],.050,.018,LFG,26.+i,True,tuple(s))),FORE))
for i,(d,l,w) in enumerate([((.75,-.45,.10),.27,.092),((.95,.10,.12),.30,.100),((.70,.62,.10),.26,.090),((.55,-.05,.62),.20,.080)]): 
    d=V(*d); d/=np.linalg.norm(d); c=V(.27,.0,1.075); s=np.cross(d,V(0,0,1)); NB.append(P_(VN(lk([tuple(c),tuple(c+d*.5*l+V(0,0,.05)),tuple(c+d*l+V(0,0,-.02))],w,.022,LFG if i%2 else LFT,32.+i,True,tuple(s))),shoulder))
bl=blossom((.150,-.235,.650),.105,w1('hips'),(.30,-1,.15),PM,4); NB+=bl
# the skirt: two rings of petals
for j,(n,L_,w,r0,z0,out,st) in enumerate([(9,.33,.098,.225,.655,.52,PV),(8,.235,.088,.235,.665,.66,PM)]):
    for i in range(n):
        a=2*PI*(i+.5*j)/n; d=V(np.sin(a),-np.cos(a)*.90,0); s=V(np.cos(a),np.sin(a),0); c=V(0,0,z0)+d*r0; u=d*out-V(0,0,np.sqrt(1-out*out)); NB.append(P_(PT_(lk([tuple(c-d*.02),tuple(c+u*.42*L_+d*.03),tuple(c+u*.80*L_+d*.03),tuple(c+u*L_+d*.085+V(0,0,.015))],w,.022,st,40.+j*12+i,False,tuple(s))),skirt))
# a collar of leaves
for i in range(9):
    a=2*PI*(i+.5)/9; d=V(np.sin(a),-np.cos(a)*.88,0); s=V(np.cos(a),np.sin(a),0); c=V(0,0,1.150)+d*.155; NB.append(P_(VN(lk([tuple(c),tuple(c+d*.10-V(0,0,.015)),tuple(c+d*.19-V(0,0,.085))],.066,.020,LFT if i%2 else LFG,70.+i,False,tuple(s))),shoulder))
# ================================================================ the flower
def cal(p): return opening(p,hdome(p)-.0,.400,.330)
def cal_f(p): e,i,j,h=scale_uv(p@DN+2.,p[:,0]/.30,.30,.170,.200); return cal(p)-.020*np.clip(e,0,1)**2*h*sm(-.35,-.15,p[:,1])
def cal_c(p,N,A,cv):
    e,i,j,h=scale_uv(p@DN+2.,p[:,0]/.30,.30,.170,.200); k=mix(rgb('8ADC5C'),rgb('17502C'),sm(.0,.95,e)); n=np.maximum(np.round(2*PI*.30/.200),3); x=np.modf(p[:,0]/.30*n/(2*PI)+.5*np.mod(i,2)+50)[0]-.5; v=sm(.045,.018,np.abs(x))*sm(1.,.85,e)*sm(-.2,0,p[:,1]); k=mix(k,rgb('EAFFC0'),v*.8); k=mix(k,rgb('0A2616'),sm(.90,.98,e)); i_=inside(p); return mix(k,rgb('2A0C3A'),i_),rgb('48E8B8')*(v*.20*(1-i_))[:,None]
NH=[Shape(cal_f,cal_c)]
# petals round the face, in two rings, wide open; more on top so it reads as a flower from above
FC=V(0,-.20,.44)
for j,(n,r0,L_,w,y0,lean,st,ph) in enumerate([(9,.40,.56,.215,.02,.30,PV,0.),(9,.38,.42,.180,-.06,.10,PM,.5)]):
    for i in range(n):
        a=2*PI*(i+ph)/n; 
        if np.cos(a)<-.80: continue
        d=V(np.sin(a),0,np.cos(a)); s=V(np.cos(a),0,-np.sin(a)); l=L_*(1+.10*np.cos(a)); c=FC+d*r0+V(0,y0,0); bk=V(0,1,0)
        NH.append(fine(PT_(lk([tuple(c-d*.06),tuple(c+d*.36*l-bk*.05),tuple(c+d*.75*l+bk*lean*.20),tuple(c+d*l+bk*lean*.62)],w,.032,st,80.+j*12+i,False,tuple(s)))))
for i,(fi,xs) in enumerate([(.34,(.0,)),(.62,(.27,)),(1.02,(.0,.36))]):      # petals lying back over the crown
    for j,x in enumerate(xs):
        k_=np.sqrt(1-(x/.62)**2); n_=V(x/.60*.9,np.sin(fi)*k_,np.cos(fi)*k_); n_/=np.linalg.norm(n_); ta=V(0,np.cos(fi),-np.sin(fi)); ta=ta-n_*(ta@n_); ta/=np.linalg.norm(ta); c=V(x,.05+.575*np.sin(fi)*k_,.46+.60*np.cos(fi)*k_)
        NH.append(PT_(lk([tuple(c-n_*.04-ta*.12),tuple(c+n_*.10+ta*.06),tuple(c+n_*.11+ta*.32),tuple(c+n_*.22+ta*.60)],.170,.030,PV if (i+j)%2==0 else PM,110.+i*4+j,x>0,tuple(np.cross(n_,ta)))))
NH+=nape(9,LFT,.46,.120,.030,13,1.6,.49,.14)
# lit stamens, and the stem that curls up behind
for i,(a,b,c_) in enumerate([((.12,-.30,.98),(.26,-.56,1.30),(.44,-.86,1.34)),((.05,-.26,1.00),(.09,-.46,1.38),(.14,-.80,1.52))]):
    NH.append(rhorn([a,b,c_],.022,.014,lambda p,N,A,cv,u:(ramp([(0,'2C7A3A'),(1.,'E8FFB0')],u),G0(p)),0,0,True,6,sides=6)); NH.append(Shape(lambda p,c_=c_:ell(mir(p),c_,(.055,.055,.070)),POL,0.,(0,c_[1],c_[2]),(abs(c_[0])+.07,.07,.08)))
NH.append(rhorn([(0,.30,.92),(0,.42,1.18),(0,.62,1.36),(0,.84,1.34),(0,.90,1.16),(0,.78,1.08)],.080,.020,lambda p,N,A,cv,u:MOS(p,N,A,cv),0,0,False,6))
NH+=[VN(lk([(.02,.44,1.16),(.20,.46,1.30),(.40,.50,1.30)],.085,.024,LFG,130.,True,(0,1,.3))),Shape(lambda p:un([sph(mir(p),(x,y,z),.030) for x,y,z in ((.17,-.555,.80),(.30,-.485,.78),(.05,-.575,.83))]),POL,0.,(0,-.53,.80),(.34,.08,.07))]
# ================================================================ the wings
def spot(vc,yc,rv,ry,h1,h2):
    def sp(v,y,k,g):
        e=np.abs(y); k=mix(k,rgb('1A0C38'),sm(.72,.78,e)); d_=np.abs(np.modf(v*11)[0]-.5); k=mix(k,rgb('F4C8FF'),sm(.30,.20,d_+np.abs(e-.87)*3)*sm(.25,.3,v)); r=np.sqrt(((v-vc)/rv)**2+((y-yc)/ry)**2); m=sm(1.,.9,r); k=mix(k,rgb('12082A'),sm(1.18,1.1,r)); k=mix(k,rgb(h1),m); k=mix(k,rgb(h2),sm(.62,.52,r)); k=mix(k,rgb('FFFFFF'),sm(.24,.16,r)); return k,g*(1-m)[:,None]+rgb(h1)*(m*.65)[:,None]
    return sp
WG=[(0,'0C3A2A'),(.30,'1C8A62'),(.62,'5AD69A'),(.98,'B8F4B0')]
NW=[VN(wing([(.05,.22,.06),(.40,.40,.36),(.78,.48,.62),(1.12,.44,.90)],.360,.020,WG,1.,(.45,.15,-.85)),.7,sp=spot(.66,.0,.11,.42,'C06AF6','2A0C4E')),
 VN(wing([(.05,.22,.0),(.36,.40,-.12),(.66,.48,-.30),(.84,.46,-.56)],.280,.020,WG,2.,(.60,.1,.75)),.7,sp=spot(.66,.0,.12,.42,'F47CD8','3C0A48')),
 Shape(lambda p:ell(p,(0,.235,.02),(.085,.070,.170)),BRKK,0.,(0,.235,.02),(.10,.09,.19))]+blossom((0,.300,.06),.115,None,(0,1,.1),PM,9)
QN={'NBody':PT(NB,(-.86,-.52,-.01),(.86,.52,1.36),.0074,10500,1.15,.016,aow=.62,locks=NB),'NHood':PT(NH,(-1.10,-.98,-.44),(1.10,1.20,1.92),.0118,3600,1.2,.024,aow=.6,locks=NH),'NWing':PT(NW,(-1.36,.06,-.92),(1.36,.74,1.24),.0100,500,.95,.020,aow=.55,locks=NW)}
if __name__=='__main__': build_set(QN,'bloom',sys.argv,('hero_knight',),{'NHood':1.241,'NWing':.973},('NBody',))
