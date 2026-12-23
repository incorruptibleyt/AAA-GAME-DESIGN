"""The Feats' three heads that were built of plain tubes and rods until Dec 23 2026 (Storm Halo, Star Circlet, Flame Horns).
FHalo = a ring of thundercloud with eight bolts standing out of it (0,0,0 = the ring's middle), FBand = a night-blue circlet with
seven gold stars on it and FComet = the comet that circles over it, FHorn = a charred iron band, two great horns of cooled lava and a
crown of fire (0,0,0 = the top of the hero's head, for the band and the horns)."""
from star import *
def billow(p,sc=11.,s=3.): return np.abs(fbm(p,sc,s,2)-.5)*2
def cloudf(B,k=.05,a=.030): b=puffs(B,k); return lambda p:b(p)+a*(1-billow(p))*.5
def ringpos(a,r,z=0.): return V(np.sin(a)*r,-np.cos(a)*r,z)          # angle 0 = the front, + to the hero's left
def outer(a): return V(np.sin(a),-np.cos(a),0)
def axes(up,face):
    """y = up, z = the way it faces"""
    y=V(*up); y/=np.linalg.norm(y); z=V(*face); z=z-y*(z@y); z/=np.linalg.norm(z); return np.stack([np.cross(y,z),y,z],-1).astype(np.float32)
# ================================================================ a star cut like a jewel: ten flat faces a side
def cstar(c,R,r,H,edge,mid,hi,g=.35,k=.46,n=5):
    P=np.array(star2(r,n,k),np.float32); m=len(P); c=V(*c); R=np.asarray(R,np.float32); A=[np.linalg.inv(np.stack([P[i],P[(i+1)%m]],-1)) for i in range(m)]
    def ga(q):
        G=np.full(len(q),9.,np.float32); w=np.zeros(len(q),np.int32)
        for i in range(m):
            s=q@A[i].T.astype(np.float32); on=(s[:,0]>=-1e-5)&(s[:,1]>=-1e-5); G=np.where(on,s.sum(-1),G); w=np.where(on,i,w)
        return G,w
    kk=np.cos(np.arctan(H/(r*k*.8)))*.55
    def f(p): q=(p-c)@R; G,_=ga(q[:,:2]); return np.maximum((np.abs(q[:,2])/H-(1.-G))*H*kk,ln(q)-r*1.05)
    E_,M_,H_=rgb(edge),rgb(mid),rgb(hi)
    def col(p,N,A_,cv):
        q=(p-c)@R; G,w=ga(q[:,:2]); s=(w%2==0).astype(np.float32); kx=mix(M_,H_,(.18+.82*s)*(.55+.45*sm(1.,.2,G))); kx=mix(kx,E_,sm(.86,.98,G)*.65); kx=mix(kx,V(1,1,1),.8*sm(.16,.02,G)); return kx,kx*(g*(.45+.55*s+.6*sm(.30,.0,G)))[:,None]
    v=np.concatenate([np.c_[P,np.zeros(m)],[[0,0,H],[0,0,-H]]]).astype(np.float32); t=[]
    for i in range(m): j=(i+1)%m; t+=[(i,j,m),(j,i,m+1)]
    sh=Shape(f,col,0.,tuple(float(x) for x in c),(r+.02,)*3); sh.low=fixn(((v@R.T+c).astype(np.float32),np.array(t,np.int32)),lambda p:((np.abs(((p-c)@R)[:,2]))-H*(1-ga(((p-c)@R)[:,:2])[0]))); return sh
def hoop(R,h,th,wv=0.,n=0,ph=0.):
    """a band round the head: radius R, half height h, half thickness th"""
    def f(p): r=np.sqrt(p[:,0]**2+p[:,1]**2); a=np.arctan2(p[:,0],-p[:,1]); z=p[:,2]-Z0-wv*np.cos(n*a+ph); d=np.stack([np.abs(r-R)-th+.012,np.abs(z)-h+.012],-1); return (ln(np.maximum(d,0))+np.minimum(d.max(-1),0)-.012)*.9
    return f
# ================================================================ the storm
BZ=lambda s,w:cut(s,'2F62FF','7CD0FF','FFFFFF',w*.30,w*.75,.85)
rs=np.random.RandomState(4); RH=.47; HP_=[]
for i in range(13): a=2*PI*(i+rs.uniform(-.2,.2))/13; HP_.append((*ringpos(a,RH+rs.uniform(-.02,.03),rs.uniform(-.03,.02)),rs.uniform(.120,.165)))
for i in range(8): a=2*PI*(i+.5)/8; HP_.append((*ringpos(a,RH+.09,.10),rs.uniform(.085,.115)))
def stormc(p,N,A,cv):
    H,M,L=rgb('E4EEFF'),rgb('6E86CC'),rgb('1B2150'); t=N[:,2]*.80+.6*(fbm(p,8,2.,3)-.5); k=mix(L,M,sm(-.75,.05,t)); k=mix(k,H,sm(.10,.85,t)); r=np.sqrt(p[:,0]**2+p[:,1]**2); f=sm(.42,.36,r)+.8*sm(.56,.80,fbm(p,5.,9.,2))*sm(.45,-.5,N[:,2]); f=np.clip(f,0,1); return mix(k,rgb('9AD8FF'),f*.75),rgb('4FA8FF')*(f*.65)[:,None]
HA=[Shape(cloudf(HP_,.075,.050),stormc,0.,(0,0,0),(.76,.76,.26))]
for i in range(8):
    a=2*PI*i/8; big=i%2==0; L,w,ti=(.74,.270,.80) if big else (.46,.185,1.12); d=outer(a)*np.cos(ti)+V(0,0,np.sin(ti)); n=outer(a)*-np.sin(ti)+V(0,0,np.cos(ti)); R=axes(d,n); c=ringpos(a,RH+.03,.03); P=[(x*w,y*L) for x,y in bolt2(1.,1.)]; P=[(x,L-y) for x,y in P][::-1]; HA.append(BZ(slab(P,tuple(c),R,.044 if big else .034,C('5FBCFF'),False,.010),w*.30))
# ================================================================ the stars
Z0=-.13; BR=.505; ENA=night(3.,.7,.75); GD=metal('FFD863','8A5210',4.)
def bandc(p,N,A,cv): k,g=ENA(p,N,A,cv); e=np.abs(np.abs(p[:,2]-Z0)-.052); m=sm(.020,.015,e); b,_=GD(p,N,A,cv); return mix(k,b,m),g*(1-m)[:,None]
def bandf(p): r=np.sqrt(p[:,0]**2+p[:,1]**2); q=np.stack([r-BR,np.abs(p[:,2]-Z0)-.052],-1); return U(hoop(BR,.056,.020)(p),ln(q)-.021,.008)
BA=[Shape(bandf,bandc)]
SG=('B8741C','FFD04A','FFF8D0')
for i,(a,r) in enumerate([(0.,.205),(.80,.145),(-.80,.145),(1.60,.125),(-1.60,.125),(2.42,.145),(-2.42,.145)]):
    c=ringpos(a,BR+.045,Z0+.045+r*.62); BA.append(cstar(c,axes(V(0,0,1)+outer(a)*.16,outer(a)),r,r*.34,*SG,.32))
for a in (.40,-.40,1.20,-1.20,2.0,-2.0,2.80,-2.80): c=ringpos(a,BR+.028,Z0+.075); BA.append(Shape(lambda p,c=c:sph(p,tuple(c),.030),glow('DDF4FF','4AA6FF',.8),0.,tuple(float(x) for x in c),(.04,.04,.04))); BA[-1].low=(lambda lm,c=c:(lm[0]+c,lm[1]))(lathe_mesh([(0,-.032),(.030,0),(0,.032)],6))
BA.append(Shape(lambda p:ell(p,(0,-BR-.030,Z0),(.052,.030,.046)),glow('CFF0FF','2C7CF0',.9),0.,(0,-BR-.03,Z0),(.07,.05,.06)))
# the comet: a jewel of a star, and its tail bent round the ring it flies on
CR=.68; TL=[ringpos(-t*4.1,CR+.05*np.sin(t*2.6),.12-.20*t) for t in np.linspace(0,1,12)]
def tailc(p,N,A,cv,u): st=fbm(np.stack([u*3.,p[:,2]*30,p[:,0]*0],-1),1.,3,2); k=ramp([(0,'FFF9DC'),(.16,'FFD65A'),(.42,'5CC4FF'),(.72,'6A4CE8'),(1.,'2C1C80')],u+.14*(st-.5)); return k,k*(.95-.70*u)[:,None]
CO=[rhorn([tuple(float(x) for x in t) for t in TL],.092,.008,tailc,0,0.,False,3,.75,7,2)]
c0=TL[0]; tg=V(-1,0,0); CO.append(cstar(c0,axes(V(0,0,1),outer(0.)+V(.0,0,.55)),.235,.085,'B8741C','FFD24E','FFFBE0',.6,.42)); 
SPK=[(.42,.085,.13,.055),(1.02,-.075,.10,.045),(1.75,.080,.02,.038),(2.55,-.06,-.02,.030)]
for a,dr,dz,r in SPK: c=ringpos(-a,CR+dr,dz); CO.append(cstar(c,axes(V(0,0,1),V(0,-.4,1)),r,r*.4,*SG,.7,.40,4))
CO.append(Shape(lambda p:sph(p,tuple(c0),.075),glow('FFFFFF','FFE27A',1.),0.,tuple(float(x) for x in c0),(.09,.09,.09)))
# ================================================================ the fire
FI=[(0,'FFE98A'),(.20,'FFB62E'),(.55,'FF7414'),(.95,'E8420A')]; LAVA=rock('3A3036','120C12','FFE27A','FF6A10',9.,3.,.13,1.1,.42); IRN=metal('5A5662','1C1A22',5.)
def ibc(p,N,A,cv): k,g=IRN(p,N,A,cv); a=np.arctan2(p[:,0],-p[:,1]); e=np.abs(np.abs(p[:,2]-Z0)-.058); k=k*(.75+.5*fbm(p,22,3,3))[:,None]; k=mix(k,rgb('8A8694'),.6*sm(.020,.012,e)); m=sm(.010,.004,np.abs(p[:,2]-Z0-.020*np.sin(a*16)))*sm(.1,.4,.5+.5*np.sin(a*5+1)); return mix(k,rgb('FF9A2C'),m),g+rgb('FF6A14')*m[:,None]
HO=[Shape(lambda p:U(hoop(BR,.064,.026)(p),ln(np.stack([np.sqrt(p[:,0]**2+p[:,1]**2)-BR,np.abs(p[:,2]-Z0)-.058],-1))-.026,.010),ibc)]
def lava(p,N,A,cv,u):
    k,g=LAVA(p,N,A,cv); w=np.modf(u*9)[0]; h=sm(.45,1.,u+.12*(fbm(p,7,5,2)-.5)); hot=ramp([(0,'C8380A'),(.5,'FF8A1E'),(1.,'FFF0A8')],h); k=mix(k,hot,h*.92); g=g*(1-h)[:,None]+hot*(h*.75)[:,None]; s=sm(.10,.02,w)*(1-h)*sm(.02,.10,u); return mix(k,rgb('FF8A24'),s*.85),g+rgb('FF6A14')*(s*.7)[:,None]
HN_=[(.40,.03,-.10),(.66,.05,-.04),(.90,-.02,.14),(1.00,-.16,.42),(.90,-.30,.70),(.74,-.36,.88)]
HO.append(rhorn(HN_,.165,.014,lava,9,.030,True,6,.95,9,2))
def ibs(p): q=mir(p); return cyl(loc(q,(.455,.035,-.095),axes(V(1,.08,.18),V(0,0,1))),(0,0,0),.165,.045,.014,None,1)
HO.append(Shape(ibs,IRN,.02,(0,.035,-.095),(.56,.20,.20)))
def tongue(c,d,up,L,w,t,s,bend=(0,.12,0),mirror=False,side=(1,0,0)):
    c,d,up,b=V(*c),V(*d),V(*up),V(*bend); d=d/np.linalg.norm(d); sd=V(*side)*(.16*L*(1 if int(s)%2 else -1)); q=[c-d*.05,c+d*.22*L+up*.05*L+sd*.9,c+d*.50*L+b*.35-sd*.7,c+d*.78*L+b*.7+sd*.5,c+d*L+b*1.1+sd*1.6]; return lit(lk([tuple(float(x) for x in y) for y in q],w,t,FI,s,mirror,tuple(float(x) for x in side)),.55,1.)
for i,(a,L,w) in enumerate([(0.,.46,.100),(.42,.58,.110),(.92,.46,.105),(1.95,.56,.120),(2.45,.76,.135),(3.14159,.88,.145)]):
    o=outer(a); d=V(0,0,1)+o*(.10 if a<1.5 else .34); m=0<a<3.1; HO.append(tongue(ringpos(a,BR-.01,Z0+.05),d,o,L,w,.050,3.+i,o*(.02 if a<1.5 else .14)+V(0,.10,0),m,V(np.cos(a),np.sin(a),0)))
    if 0<a: HO.append(tongue(ringpos(a-.22,BR-.05,Z0+.05),d,o,L*.62,w*.78,.040,14.+i*3,V(0,.08,0)+o*.02,m,V(np.cos(a),np.sin(a),0)))
# flames that run along the horns' outer edge
for i,(p0,d,L,w) in enumerate([((.62,.10,.05),(.10,.65,.75),.44,.085),((.86,.06,.20),(.35,.70,.60),.48,.090),((1.02,-.05,.42),(.55,.62,.50),.42,.080),((.98,-.20,.66),(.45,.45,.75),.34,.064)]): HO.append(tongue(p0,d,V(*d),L,w,.036,23.+i,(0,.05,.09),True,(.8,-.5,.2)))
QF={'FHalo':PT(HA,(-1.15,-1.15,-.30),(1.15,1.15,.72),.0110,2600,1.,.022,aow=.5,locks=HA),'FBand':PT(BA,(-.80,-.80,-.24),(.80,.80,.26),.0085,1100,1.,.016,aow=.5,locks=BA),
 'FComet':PT(CO,(-.92,-.92,-.24),(.92,.92,.40),.0085,120,.9,.016,aow=.3,locks=CO),'FHorn':PT(HO,(-1.45,-.90,-.40),(1.45,1.30,1.45),.0110,2200,1.1,.022,aow=.5,locks=HO)}
Z={'FHalo':1.241+.98,'FBand':1.241+.74,'FComet':1.241+.86,'FHorn':1.241+.72}
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); only=sys.argv[2].split(',') if len(sys.argv)>2 and sys.argv[2] else list(QF); q={k:dict(QF[k]) for k in only}
    if T<=1024:
        for v in q.values(): v['h']*=1.35
    for v in q.values(): v['low']=with_locks(v['locks'],v['lo'],v['hi'],v['h'],v['tris']); v['round']=True
    lo,files=finish(q,T,'feats' if T>1024 else 'featst','out',None,.8)
    if T>1024: webp(files,'out/feats'); export(list(lo.values()),'out/feats.glb')
    at={'FHalo':0,'FBand':1,'FComet':1,'FHorn':2}; col=sorted({at[k] for k in only}); 
    for k in only: lo[k].location=(col.index(at[k])*2.5,0,Z[k])
    heroes(['hero_barbarian','hero_mage','hero_knight'][:len(col)],2.5,('Head','Body')); sc=bpy.context.scene
    for o in bpy.data.objects:
        if o.name.startswith('Ico'): o.hide_render=True
    w=len(col)-1
    for n,(az,el) in dict(a=(14,6),b=(205,14),c=(180,50)).items(): shot(f'out/f_{n}.png',(w*1.25,.05,1.70),5.2+w*3.2,az,el,(620+w*420,760),62,10)
