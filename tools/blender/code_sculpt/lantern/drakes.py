"""Lantern Night's two dragons to run with, each laid out straight along y (its nose at 0, its tail at +y, the spine on
x=0,z=0): the game bends them along a path (LanternLooks.DRAKE). JDrake = the great dragon of jade; PDrake = the paper
dragon of the dance, red and gold on hoops, lit from inside."""
from jade import *
def lerp(x,xs,ys): return np.interp(x,xs,ys).astype(np.float32)
def tube_low(R,y0,y1,rings,n,ez=1.,pw=1.):
    """a tapering low tube along y"""
    v=[];t=[]; ys=y0+(y1-y0)*np.linspace(0,1,rings)**pw
    for y in ys:
        r=float(R(np.array([y]))[0])*1.03; v+=[(r*np.sin(2*PI*i/n),y,r*ez*np.cos(2*PI*i/n)) for i in range(n)]
    for i in range(rings-1):
        for k in range(n): a,b,c,d=i*n+k,i*n+(k+1)%n,(i+1)*n+k,(i+1)*n+(k+1)%n; t+=[(a,b,d),(a,d,c)]
    v+=[(0,ys[0]-.01,0),(0,ys[-1]+.02,0)]; m=rings*n
    for k in range(n): t+=[(m,(k+1)%n,k),(m+1,m-n+k,m-n+(k+1)%n)]
    v,t=np.array(v,np.float32),np.array(t,np.int32); a=v[t[0]]; nn=np.cross(a[1]-a[0],a[2]-a[0]); c=a.mean(0)*V(1,0,1); return v,(t if nn@c>0 else t[:,::-1].copy())
def small(s,us=(0,.30,.66),n=4):
    """a lighter low mesh for a small lock"""
    pts,ws,w,t,S_,m=s.raw; v,tr=lock_mesh(pts,ws,w,t,S_,us,n,1.10); s.low=join_([(v,tr),(v*V(-1,1,1),tr[:,::-1].copy())]) if m else (v,tr); return s
def legs_(y,k,cl,cw):
    """a pair of legs at y along the body, size k"""
    P0=(.22,0,-.04); 
    def f(p): q=mir(p); d=U(cap(q,P0,(.60,.20,.02),.140,.090),cap(q,(.60,.20,.02),(.78,-.14,-.26),.090,.062),.05); return U(d,ell(q,(.80,-.22,-.32),(.10,.13,.07)),.04)
    def g(p):
        q=mir(p); d=[]
        for a in (-.70,-.10,.55): c,s=np.sin(a),np.cos(a); d+=[cap(q,(.80+c*.06,-.26-s*.05,-.32),(.80+c*.22,-.26-s*.22,-.30),.044,.034),cap(q,(.80+c*.22,-.26-s*.22,-.30),(.80+c*.32,-.26-s*.33,-.42),.036,.004)]
        return un(d,.006)
    sh=[Shape(f,cl,0.,(0,.0,-.14),(.94,.38,.28)),Shape(g,cw,0.,(0,-.40,-.34),(1.12,.26,.12))]
    return placed(sh,(0,y,0),np.eye(3,dtype=np.float32),k)
# ---------------------------------------------------------------- jade
JL=5.6
def JR(y): return lerp(y,[.30,.62,1.3,2.3,3.2,4.2,5.0,5.45,5.6],[.150,.135,.170,.205,.190,.125,.065,.030,.012])
def ang(p): return np.arctan2(p[:,0],p[:,2])      # 0 = the back, PI = the belly
def jbody(p): 
    r=np.sqrt(p[:,0]**2+p[:,2]**2); a=np.abs(ang(p)); y=p[:,1]; R=JR(y); bel=sm(2.15,2.45,a); rib=np.abs(np.modf((y+.012)/.085)[0]-.5)*2
    return np.maximum(np.maximum(r-R-(1-bel)*scale_h(y,ang(p),lambda s:JR(s),.095,.105,.010)-bel*.007*(1-rib**3),.34-y),y-JL)*.85
def jbody_c(p,N,A,cv):
    y=p[:,1]; a=np.abs(ang(p)); e,i,j,h=scale_uv(y,ang(p),lambda s:JR(s),.095,.105); k=mix(rgb('A6FFDC'),rgb(JM),sm(.0,.55,e)); k=mix(k,rgb(JD),sm(.42,.95,e)*.85); k=k*(.88+.24*hsh(i*7+j,5.))[:,None]; k=mix(k,rgb('EFCB62'),sm(.80,.88,e)); rib=np.abs(np.modf((y+.012)/.085)[0]-.5)*2
    b=mix(rgb('FFF2C2'),rgb('D99A3A'),sm(.45,1.,rib)); w=sm(2.15,2.35,a); k=mix(k,b,w); return k,k*(.16+.10*(1-e)*(1-w))[:,None]
JK=.50
JD_=[Shape(jbody,jbody_c)]; JD_[0].low=tube_low(JR,.40,JL,58,10)
JD_+=placed(mini(),(0,.87*JK,-.27*JK),rot(0,0,0),JK)+legs_(1.32,.52,JADE,HORN)+legs_(3.05,.50,JADE,HORN)
for i,y in enumerate(np.arange(.62,5.2,.165)):
    R=float(JR(np.array([y]))[0]); H=R*(1.05 if i%2 else .80)+.05; JD_.append(small(lk([(0,y-.06,R*.75),(0,y+.02,R+H*.55),(0,y+.14,R+H*.95),(0,y+.27,R+H*1.02)],.085*(.5+R*2.6),.026,FIN if i%2 else AMB,200.+i,False,(0,1,.35))))
for i,(y0,x,z,L_) in enumerate([(.62,.16,.05,.62),(.70,.13,-.10,.56),(.66,.10,.16,.66)]): JD_.append(lk([(x*.6,y0-.10,z*.6),(x*1.6,y0+.12,z*1.5),(x*2.2,y0+.32,z*1.9),(x*2.0,y0+L_*.95,z*2.4+.05)],.075,.034,MJ if i!=1 else FIN,240.+i,True,(z,0,-x) if i!=2 else (1,0,0)))
for i,(x,z,L_) in enumerate([(0,.10,.70),(.12,.02,.55),(-.12,.02,.55),(.20,-.06,.38),(-.20,-.06,.38)]): JD_.append(lk([(0,5.36,0),(x*.6,5.36+L_*.35,z*.5),(x*1.4,5.36+L_*.7,z),(x*1.3,5.36+L_,z*1.6)],.085,.030,AMB if i==0 else FIN,250.+i,False,(1,0,0)))
# ---------------------------------------------------------------- paper
PL=4.7
def paperc(a,b,g=.30,s=3.):
    A_,B_=rgb(a),rgb(b)
    def c(p,N,A,cv): k=mix(B_,A_,sm(.25,.75,fbm(p,9,s,3)*.6+.4*(.5+.5*N[:,2]))); return k,k*g
    return c
def PR(y): return lerp(y,[.30,.9,2.0,3.4,4.3,4.7],[.170,.185,.200,.180,.120,.060])
HP_=.36      # a hoop every so far
def pbody(p):
    r=np.sqrt(p[:,0]**2+p[:,2]**2); y=p[:,1]; u=np.abs(np.modf(y/HP_)[0]-.5)*2; R=PR(y)*(.93+.12*u**3); return np.maximum(np.maximum(r-R-scale_h(y,ang(p),lambda s:PR(s),.090,.125,.007)*(u<.86),.34-y),y-PL)*.8
def pbody_c(p,N,A,cv):
    y=p[:,1]; a=np.abs(ang(p)); u=np.abs(np.modf(y/HP_)[0]-.5)*2; e,i,j,h=scale_uv(y,ang(p),lambda s:PR(s),.090,.125); k=mix(rgb('FF9A3A'),rgb('F0382A'),sm(.05,.75,e)); k=mix(k,rgb('B3141E'),sm(.60,.95,e)*.7); k=mix(k,rgb('FFD65A'),sm(.78,.87,e)); w=sm(2.05,2.30,a); k=mix(k,mix(rgb('FFF6DC'),rgb('FFD488'),sm(.3,.9,u)),w)
    k=mix(k,rgb('FFC83C'),sm(.84,.90,u)); k=mix(k,rgb('A8421A'),sm(.030,.012,np.abs(u-.86))); return k,k*(.20+.26*(1-u)**.7)[:,None]
RP=paperc('FF5A34','C81E22',.28); 
def poms(p): return un([sph(p,(0,-.40,.545),.085)]+[sph(p,(np.cos(a)*.115,-.40+.02*np.sin(a),.545+np.sin(a)*.115),.038) for a in np.arange(8)*2*PI/8])
PK=.56
PWH=[(0,'FFC060'),(.22,'FFF0CE'),(.6,'FFFFFF')]; PGD=[(0,'E06A14'),(.30,'FFB02A'),(.8,'FFF08A')]; PRD=[(0,'A01420'),(.35,'F0382A'),(.9,'FFA050')]
phead=mini(RP,paperc('FFD25A','F08A22',.28,6.),GOLD2,PWH,(PWH,PGD,PRD,PWH),lip='FFE27A',eye=('FFFFFF','FFF2C8'),er=.098,s0=300.)
phead+=[Shape(lambda p:un([sph(mir(p),(.262,-.300,.392),.050)]),lambda p,N,A,cv:(rgb('140A0C')[None].repeat(len(p),0),G0(p)),0.,(0,-.30,.392),(.32,.06,.06)),Shape(poms,lambda p,N,A,cv:(lambda k:(k,k*.45))(mix(rgb('FFF0A0'),rgb('28C4AC'),sm(.085,.095,ln(p-V(0,-.40,.545))))),0.,(0,-.40,.545),(.17,.10,.17))]
for i in range(9):      # a ruff of silk behind its head
    a=(i-4)/4*2.3; c,s=np.sin(a),np.cos(a); phead.append(lk([(c*.20,.20,.28+s*.18),(c*.44,.30,.28+s*.42),(c*.66,.48,.28+s*.64),(c*.74,.80,.28+s*.74)],.135,.055,(PWH,PGD,PRD)[i%3],320.+i,False,(s,0,-c)))
PD_=[Shape(pbody,pbody_c)]; PD_[0].low=tube_low(PR,.40,PL,53,10)
PD_+=placed(phead,(0,.87*PK,-.27*PK),rot(0,0,0),PK)
for i,y in enumerate(np.arange(.74,4.5,.18)):
    R=float(PR(np.array([y]))[0]); H=.14+R*.35; PD_.append(small(lk([(0,y-.07,R*.8),(0,y+.0,R+H*.5),(0,y+.10,R+H*.95),(0,y+.24,R+H*1.0)],.105,.036,(PGD,PWH)[i%2],340.+i,False,(0,1,.35))))
    if i%2==0:      # tassels of silk along its sides
        PD_.append(small(lk([(R*.92,y,-R*.30),(R*1.30,y+.03,-R*.75),(R*1.32,y+.09,-R*1.45)],.070,.028,(PWH,PRD)[(i//2)%2],370.+i,True,(0,1,0))))
for i,(x,z,L_) in enumerate([(0,.16,.72),(.18,.06,.60),(-.18,.06,.60),(.30,-.08,.42),(-.30,-.08,.42)]): PD_.append(lk([(0,4.50,0),(x*.7,4.50+L_*.35,z*.6),(x*1.5,4.50+L_*.7,z*1.2),(x*1.4,4.50+L_,z*2.0)],.120,.036,(PGD,PRD,PRD,PWH,PWH)[i],390.+i,False,(1,0,0)))
def lowof(comps,lo,hi,h,tris): return with_locks(comps,lo,hi,h,tris)
QD={'JDrake':PT(JD_,(-.70,-.10,-.42),(.70,6.25,.62),.0105,2600,1.0,.026,aow=.55,locks=JD_),'PDrake':PT(PD_,(-.60,-.10,-.48),(.60,5.35,.72),.0105,1500,1.0,.026,aow=.5,locks=PD_)}
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); only=[x for x in (sys.argv[2].split(',') if len(sys.argv)>2 else []) if x] or list(QD); q={k:dict(QD[k]) for k in only}
    if T<=1024:
        for v in q.values(): v['h']*=1.35
    for v in q.values(): v['low']=with_locks(v['locks'],v['lo'],v['hi'],v['h'],v['tris']); v['round']=True
    lo,files=finish(q,T,'drakes' if T>1024 else 'drakest','out',None,.8)
    if T>1024: webp(files,'out/drakes'); export(list(lo.values()),'out/drakes.glb')
    for i,n in enumerate(lo): lo[n].location=(1.6*i,0,0)
    heroes([]); sc=bpy.context.scene
    shot('/tmp/cos/d_a.png',(.8,2.6,0),9.5,70,30,(1300,620),50,10); shot('/tmp/cos/d_b.png',(.8,.5,.1),4.6,28,20,(900,620),50,10); shot('/tmp/cos/d_c.png',(.8,2.6,0),10.5,90,8,(1300,620),50,10)
