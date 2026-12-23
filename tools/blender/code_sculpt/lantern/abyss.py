"""Abyssal (Bone Drop, epic): a thing from the deep. ABody on the skeleton (lit spots, a skirt of tentacles), AHood = an
anglerfish that bites down over the hero's head, its lure hung out in front, AArms = four octopus arms off the back."""
from suits import *
SKD,SKM,SKL='061826','165878','3FB2C4'; LITE=('E4FFF4','1CF0D0'); FNA=[(0,'06182A'),(.35,'0E5878'),(.72,'25CFE0'),(1.,'DCFFF6')]; IVY=silk_c('FBFFE8','A9B98C',9,3)
def skin(s=1.,belly=None):
    a,b,c_=rgb(SKD),rgb(SKM),rgb(SKL)
    def c(p,N,A,cv):
        n=fbm(p,6,s,3); k=mix(a,b,sm(.10,.85,N[:,2]*.40-N[:,1]*.22+n*.85)); k=mix(k,c_,.55*sm(.35,.95,cv)); w=sm(.62,.70,fbm(p,26,s+4,2)); k=mix(k,c_*.8,w*.5); k=mix(k,rgb('BFF6EE'),.35*sm(.84,.95,N[:,2]*.75-N[:,1]*.55)); return k,G0(p)
    return c
def dots(base,D,r=.014):
    """lit spots, D(p) = how far a point is from the nearest one"""
    def c(p,N,A,cv): k,g=base(p,N,A,cv); d=D(p); m=sm(r,r*.55,d); h=sm(r*3.4,r*.8,d); k=mix(k,rgb('16C8C0'),h*.45); k=mix(k,rgb('E8FFF6'),m); return k,g+rgb('28F0D8')*(h*.35)[:,None]+rgb('C8FFF0')*m[:,None]*.6
    return c
def line(s,o,step): return np.sqrt((np.modf(s/step+50)[0]-.5)**2*step*step+o*o)
def sdot(A,B,a0,step=.062):
    def D(p): s,r,a=axis(mir(p),A,B); x=(a-a0+PI)%(2*PI)-PI; return line(s,x*r,step)
    return D
def two(f,g): return lambda p:np.minimum(f(p),g(p))
def tent(ctrl,r0,r1,wt,mirror=True,n=6,step=2,sides=8,sk=13,out=(0,-1,0)):
    """a tentacle with two rows of pale suckers on the side `out`"""
    P=np.array(curve(ctrl,n),np.float32); L=np.concatenate([[0],np.cumsum(ln(P[1:]-P[:-1]))]); LL=L[-1]; L=L/LL; O=V(*out); O/=np.linalg.norm(O); base=skin(4.)
    def col(p,N,A,cv,u):
        q=mir(p) if mirror else p; c=np.stack([np.interp(u,L,P[:,i]) for i in range(3)],-1); T=np.stack([np.interp(np.minimum(u+.03,1),L,P[:,i])-np.interp(np.maximum(u-.03,0),L,P[:,i]) for i in range(3)],-1); T/=np.maximum(ln(T),1e-6)[:,None]; o=q-c; S_=np.cross(T,O); S_/=np.maximum(ln(S_),1e-6)[:,None]; R=r0+(r1-r0)*u; x=(o*S_).sum(-1)/R; f=(o@O)/R
        k,g=base(p,N,A,cv); k=mix(k,rgb('126A86'),sm(.35,1.,u)*.6); k=mix(k,rgb('4A3E74'),sm(.0,.5,f)*.55); cnt=np.maximum(sk*1.,3); w=(np.modf(u*cnt+20)[0]-.5)*LL/cnt; d=np.sqrt(w*w+((np.abs(x)-.44)*R)**2)/np.maximum(R*.40,.006); m=sm(1.,.82,d)*(f>.05); k=mix(k,rgb('FFD6E2'),m); k=mix(k,rgb('8A5A84'),m*sm(.45,.30,d)); t=sm(.86,1.,u); k=mix(k,rgb('BFFFF0'),t); return k,g+rgb('6CF8E0')*(t*.8)[:,None]+rgb('FFB0C8')*(m*.10)[:,None]
    h=rhorn(ctrl,r0,r1,col,0,0.,mirror,n,.85,sides,step); return P_(h,wt)
fa,fl=folds(SH,HD,.25,.004),folds((.150,0,.56),(.170,0,.0),.27,.004,60.,.07)
def abel(p): return tor(p)-.008-.010*np.abs(np.sin(p[:,2]*46))*sm(.05,-.08,p[:,1])
def abel_c(p,N,A,cv):
    k,g=skin(2.)(p,N,A,cv); a=np.arctan2(p[:,0],-p[:,1]); w=.80-.55*np.clip(p[:,2]-.78,0,1); m=sm(w+.05,w-.05,np.abs(a)); b=mix(rgb('4E8C8A'),rgb('CFF0DC'),sm(.2,.9,np.abs(np.sin(p[:,2]*46)))); k=mix(k,b*(.85+.3*fbm(p,12,3,2))[:,None],m); d=line(p[:,2],(np.abs(a)-w-.16)*.24,.060); h=sm(.046,.012,d); q=sm(.014,.008,d); k=mix(k,rgb('16C8C0'),h*.4); k=mix(k,rgb('E8FFF6'),q); return k,rgb('28F0D8')*(h*.3)[:,None]+rgb('C8FFF0')*q[:,None]*.6
def apad(p): q=mir(p); return np.maximum(ell(q,(.310,.0,1.035),(.155,.175,.130),rot(0,.38,0))-.010*np.abs(np.sin(np.arctan2(q[:,1],q[:,0]-.18)*7)),-(q[:,2]+.45*(q[:,0]-.31)-1.025))
def barn(p,N,A,cv): k=mix(rgb('8E9C90'),rgb('E9F2DC'),sm(.3,.7,fbm(p,24,3,2))); return k,G0(p)
BN_=[(.300,-.120,1.125),(.385,-.070,1.110),(.345,-.040,1.155),(.300,.110,1.125),(.395,.075,1.095)]
def barnf(p): q=mir(p); return un([np.maximum(cap(q,b,tuple(V(*b)+V(.012,.0,.035)),.034,.022),-sph(q,tuple(V(*b)+V(.014,0,.050)),.020)) for b in BN_])
rope=lambda p,N,A,cv:(mix(rgb('5A4526'),rgb('E3C88C'),sm(.15,.6,np.abs(np.modf(np.arctan2(p[:,0],-p[:,1])*9+p[:,2]*22+30)[0]-.5)*2)),G0(p))
AB=[Part(lambda p:arms(p)+.004-fa(p),dots(skin(1.),two(sdot(*AS,-.7),sdot(*AS,1.5))),ARM),Part(lambda p:legs(p)+.0-fl(p),dots(skin(3.),sdot(*LS,.9)),leg_wt),Part(abel,abel_c,torso),
 Part(lambda p:hem(p,.226,.26,.400,.010,12),skin(6.),skirt),
 Part(lambda p:torus(p*V(1,1.16,1),(0,0,.668),.262,.022,None,2),rope,w1('hips')),Part(lambda p:torus(p*V(1,1.16,1),(0,0,.632),.266,.022,None,2),rope,w1('hips')),
 Part(lambda p:sph(p,(0,-.275,.650),.060),glow('F4FFFB','7CE8E0',.55),w1('hips'),0.,(0,-.275,.65),(.08,.08,.08)),Part(lambda p:torus(p,(0,-.262,.650),.066,.018,None,1),metal('D8C27A','6E5524',5.),w1('hips'),0.,(0,-.26,.65),(.10,.04,.10)),
 Part(apad,dots(skin(5.),lambda p:line(np.arctan2(p[:,1],np.abs(p[:,0])-.18)*.17,(ell(mir(p),(.310,.0,1.035),(.120,.140,.100),rot(0,.38,0))-.020)*.8,.058),.012),shoulder),Part(barnf,barn,shoulder,0.,(0,0,1.13),(.46,.18,.08)),
 Part(lambda p:un([sph(mir(p),tuple(V(*b)+V(.012,0,.030)),.017) for b in BN_]),glow('E8FFF6','28F0D8',.8),shoulder,0.,(0,0,1.15),(.44,.16,.06)),
 Part(paw,skin(7.),HAND),Part(pawc,IVY,HAND),Part(boot,dots(skin(8.),lambda p:line(p[:,1],(p[:,2]-.120-.10*np.clip(p[:,1]+.1,-.2,.1))*1.,.050),.011),FOOT),Part(claw,IVY,FOOT)]
FL_=lambda pts,w,t,s,**k:lit(lk(pts,w,t,FNA,s,**k),.0,.75)
for i,t in enumerate((.12,.38,.64)):
    c=V(*pt(EL,WR,t)); n_=V(.60,.42,.50); d=V(*WR)-V(*EL); d/=np.linalg.norm(d); l=1.15-.22*i; AB.append(pl(FL_([tuple(c+n_*.04),tuple(c+n_*.15*l-d*.05),tuple(c+n_*.25*l-d*.19)],.056,.020,30.+i,side=tuple(d)),FORE))
for i,z in enumerate((.33,.23)): AB.append(pl(FL_([(.245,.03,z),(.335,.09,z+.05),(.385,.17,z+.17)],.056,.020,35.+i,side=(0,0,1)),SHIN))
for i,(x,y,z,l) in enumerate([(.34,-.12,1.06,.9),(.42,-.02,1.05,1.1),(.38,.11,1.06,1.)]): AB.append(pl(FL_([(x,y,z),(x+.12*l,y*1.5,z+.07),(x+.21*l,y*1.9+.05,z+.20*l)],.066,.024,40.+i,side=(-.2,1,.0)),shoulder))
# the skirt of tentacles
for i,a in enumerate((.0,.62,1.24,1.86,2.52,PI)):
    c=lambda R,z,da=0.:(np.sin(a+da)*R,-np.cos(a+da)*R/1.10,z); l=1. if i%2==0 else .84; m=.10<a<3.1; sg=.16 if i%2 else -.16
    AB.append(tent([c(.235,.640),c(.300,.52),c(.345,.62-.24*l,sg*.5),c(.400,.62-.36*l,sg),c(.470,.62-.38*l,sg*1.2),c(.490,.62-.31*l,sg*1.1)],.062,.012,skirt,m,5,2,7,11,out=(np.sin(a),-np.cos(a),.2)))
# ================================================================ the anglerfish
def fdome(p): return ell(p,(0,.07,.47),(.600,.630,.600))
def fhood(p):
    q=mir(p); d=fdome(p); d=U(d,ell(q,(.30,-.36,.86),(.20,.22,.17)),.10)          # the brows over its eyes
    a=np.linspace(-.05,1.95,11); L=[(np.sin(t)*.455,-.60+.24*(t/1.95)**2,.33+np.cos(t)*.40) for t in a]; d=U(d,tube(q,L,[.080]*len(L)),.07)       # the thick lip round the bite
    d=S(d,ell(p,(0,.02,.38),(.520,.525,.550)),.02); return S(d,U(box(p,(0,-.62,.33),(.385,.70,.325),.17),box(p,(0,-.05,-.24),(.80,.80,.20),.05)),.03)
def fh_g(p): return fhood(p)-.010*sm(.58,.72,fbm(p,13,5,2))-.004*fbm(p,30,2,2)
def fh_dots(p): q=mir(p); s=p@DN; back=9*(p[:,1]<-.30); return np.minimum(line(s,(q[:,0]-.16)*1.,.105)+back,line(s,(q[:,0]-.40)*1.1,.095)+back)
def fh_c(p,N,A,cv):
    k,g=dots(skin(11.),fh_dots,.020)(p,N,A,cv); q=mir(p); a=np.arctan2(q[:,0],q[:,2]-.33); r=np.sqrt(q[:,0]**2+(q[:,2]-.33)**2); lip=sm(.055,.02,np.abs(r-.435))*sm(-.40,-.48,p[:,1]); k=mix(k,mix(rgb('3A5A6E'),rgb('8FD0C8'),sm(.2,.9,cv+.4)),lip*.6)
    gl=np.minimum.reduce([np.abs((q[:,1]-.10-.09*i)-.20*(q[:,2]-.30)**2*4) for i in range(3)])+9*(q[:,0]<.40)+9*(np.abs(q[:,2]-.26)>.17); k=mix(k,rgb('F08AA8'),sm(.022,.010,gl)); i_=inside(p); return mix(k,rgb('2A0F22'),i_),g*(1-i_)[:,None]
def needles(p):
    q=mir(p); d=[]
    for i,t in enumerate((.10,.42,.74,1.06,1.36,1.64)):
        l=(.20,.13,.24,.15,.21,.13)[i]; c=V(np.sin(t)*.425,-.655+.24*(t/1.95)**2,.33+np.cos(t)*.375); e=c+V(-np.sin(t)*.25*l+.02,-.05,-l); d.append(cap(q,tuple(c),tuple(e),.027,.004))
    for i,t in enumerate((.14,.42,.70,.98,1.26)):
        l=(.09,.15,.11,.22,.16)[i]; c=V(np.sin(t)*.42,-.36-np.cos(t)*.36,-.02); d.append(cap(q,tuple(c),tuple(c+V(np.sin(t)*.05,-.05,l)),.028,.004))
    return un(d)
def fjaw(p): return S(ell(p,(0,-.34,-.070),(.500,.440,.125)),ell(p,(0,-.30,.045),(.395,.340,.120)),.02)
AEY=(.415,-.475,.900)
AH=[Shape(fh_g,fh_c),Shape(fjaw,dots(skin(12.),lambda p:line(np.arctan2(p[:,0],-(p[:,1]+.34))*.45,(p[:,2]+.075)*1.,.100),.018),0.,(0,-.34,-.07),(.52,.46,.14)),Shape(needles,IVY,0.,(0,-.50,.30),(.50,.36,.46)),
 Shape(lambda p:sph(mir(p),AEY,.098),lambda p,N,A,cv:(lambda r:(mix(mix(rgb('F4FFD0'),rgb('18D8C0'),sm(.045,.095,r)),rgb('03101A'),sm(.034,.026,r)),rgb('9CFFE0')*(.55*sm(.028,.040,r))[:,None]))(ln(mir(p)-V(*AEY)-V(.028,-.088,.020))),0.,(0,-.475,.90),(.53,.11,.11)),
 Shape(lambda p:torus(mir(p),AEY,.100,.028,frame_z((.30,-.93,.20),(0,0,1)),2),skin(13.),.02,(0,-.475,.90),(.56,.15,.15))]
AH+=[rhorn([(0,-.20,1.02),(0,-.22,1.30),(0,-.46,1.56),(0,-.78,1.60),(0,-.98,1.44)],.052,.018,lambda p,N,A,cv,u:(lambda k:(mix(k,rgb('5CF0D8'),sm(.75,1.,u)*.7),rgb('28F0D8')*(sm(.7,1.,u)*.5)[:,None]))(skin(14.)(p,N,A,cv)[0]*(.8+.4*(np.modf(u*12)[0]>.5))[:,None]),0,0.,False,6),
 Shape(lambda p:U(sph(p,(0,-1.01,1.33),.115),cap(p,(0,-1.01,1.33),(0,-1.01,1.45),.05,.03),.04),lambda p,N,A,cv:(lambda k:(k,k*.95))(mix(rgb('FFFFF0'),rgb('7CFFD0'),sm(.05,.14,ln((p-V(0,-1.05,1.36))*V(1,.6,1))))),.0,(0,-1.01,1.36),(.13,.13,.16))]
for i,(x,l) in enumerate([(.0,.20),(.05,.15)]): AH.append(FL_([(x,-1.01,1.24),(x*2.0,-1.03,1.24-l*.5),(x*2.6,-.99,1.24-l)],.026,.016,50.+i,mirror=x>0,side=(0,1,0) if x else (1,0,0)))
# fins: a fan at each side, a sail down the back
for i,(a,b,c_) in enumerate([((.50,.0,.74),(.80,.10,.98),(1.02,.24,1.30)),((.54,.0,.60),(.90,.12,.72),(1.18,.32,.92)),((.55,.0,.44),(.90,.14,.42),(1.16,.40,.46)),((.52,.0,.28),(.80,.14,.16),(.98,.40,.06))]): AH.append(FL_([a,b,c_],.115,.030,60.+i,side=(.1,-.5,1) if i<2 else (.1,.5,1)))
for i,(fi,L_,w) in enumerate([(.06,.42,.125),(.46,.50,.135),(.88,.52,.135),(1.30,.48,.125),(1.70,.38,.110)]):
    n_=V(0,np.sin(fi),np.cos(fi)); ta=V(0,np.cos(fi),-np.sin(fi)); c=V(0,.07,.47)+n_*V(0,.605,.58); AH.append(FL_([tuple(c-n_*.06-ta*.06),tuple(c+n_*.18+ta*.02),tuple(c+n_*.34+ta*.16),tuple(c+n_*(L_)+ta*.36)],w,.034,70.+i,mirror=False,side=(0,float(ta[1]),float(ta[2]))))
for i in range(7):
    a=(i-3)/3*1.45; d=V(np.sin(a)*.95,np.cos(a)*.95,0); c=V(0,.06,.12)+d*.50; l=.40 if i%2 else .50; AH.append(tent([tuple(c-d*.04+V(0,0,.06)),tuple(c+d*.12-V(0,0,.08)),tuple(c+d*.17-V(0,0,.60*l)),tuple(c+d*.30-V(0,0,.92*l)),tuple(c+d*.40-V(0,0,.80*l))],.070,.014,None,False,5,2,6,8,out=tuple(d)))
# ================================================================ the arms off the back
AA=[Shape(lambda p:U(ell(p,(0,.235,.02),(.190,.095,.215)),ell(p,(0,.30,.04),(.11,.07,.13)),.04),dots(skin(15.),lambda p:line(np.arctan2(p[:,0],p[:,2]-.03)*.13,np.sqrt(p[:,0]**2+(p[:,2]-.03)**2)-.135,.058),.013),0.,(0,.25,.02),(.21,.14,.23)),Shape(lambda p:ell(p,(0,.365,.04),(.050,.030,.050)),glow('F4FFFB','28F0D8',.9),0.,(0,.365,.04),(.07,.05,.07)),
 tent([(.07,.24,.10),(.24,.42,.20),(.48,.48,.34),(.70,.42,.56),(.72,.34,.78),(.58,.30,.86),(.50,.32,.76)],.088,.016,None,True,5,2,8,16,out=(.35,.75,-.3)),
 tent([(.09,.24,-.02),(.32,.44,-.06),(.60,.52,-.06),(.86,.46,.08),(.92,.40,.28),(.80,.38,.36),(.72,.40,.28)],.084,.016,None,True,5,2,8,16,out=(.2,.85,-.3)),
 tent([(.05,.24,-.12),(.18,.44,-.28),(.36,.54,-.44),(.54,.56,-.62),(.66,.60,-.62),(.68,.62,-.52)],.076,.014,None,True,5,2,8,14,out=(.1,.9,.2))]
QA={'ABody':PT(AB,(-.86,-.56,-.01),(.86,.56,1.40),.0074,11500,1.15,.016,aow=.65,locks=AB),'AHood':PT(AH,(-1.24,-1.18,-.46),(1.24,1.20,1.66),.0120,4600,1.2,.024,aow=.6,locks=AH),'AArms':PT(AA,(-1.02,.10,-.72),(1.02,.74,.96),.0100,500,.85,.020,aow=.6,locks=AA)}
if __name__=='__main__': build_set(QA,'abyss',sys.argv,('hero_knight',),{'AHood':1.241,'AArms':.973},('ABody',))
