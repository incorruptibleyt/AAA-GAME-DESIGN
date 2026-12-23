"""Lantern Night's Red Envelope (instead of the bone chest) and what comes out of it. Built anew Dec 23 2026: a tall
hongbao of red silk paper, gold print and a gold coin for a seal; opened, its flap stands up gold behind it, coins and
gold boats crowd its mouth, and the prize stands on a cloud. Front -y, z up, metres.
PkBody, PkGold, PkBandF, PkBandB: 0,0,0 = the ground under its middle. PkFlap, PkSeal: 0,0,0 = the flap's hinge
(.105 back, .90 up). PkCloud: 0,0,0 = the middle of its top. Purse, PurseCord (purse.glb): 0,0,0 = .40 over its foot."""
from costume import *
def P(comps,lo,hi,h,tris,res=1.,cage=.03,locks=None,**kw): return PT(comps,lo,hi,h,tris,res,cage,**kw) | dict(locks=locks or comps)
W2,H2=.36,.90
RED,DRK,GO=rgb('E3222B'),rgb('8E0B1A'),rgb('FFCB52')
GOLD=metal('FFD66A','B8741E')
def prof(x): return np.sqrt(np.clip(1-(x/W2)**2,0,1))**.8
def thick(x,z): return .026+.122*prof(x)*(.70+.30*np.sin(PI*np.clip(z/H2,0,1)))
def plate(x,z,hw,z0,z1,r): 
    q=np.stack([np.abs(x)-hw+r,np.abs(z-(z0+z1)/2)-(z1-z0)/2+r],-1); return ln(np.maximum(q,0))+np.minimum(q.max(-1),0)-r
def solid(p): return -U(-(np.abs(p[:,1])-thick(p[:,0],p[:,2]))*.92,-plate(p[:,0],p[:,2],W2,0,H2,.030),.045)
def inside(p): return np.maximum((np.abs(p[:,1])-thick(p[:,0],p[:,2])+.020)*.92,np.maximum(np.abs(p[:,0])-W2+.035,.50-p[:,2]))
def scal(u,v,s):                       # rows of round waves, each with rings in it
    row=np.floor(v/(s*.5)); best=np.full(len(u),9.,np.float32)
    for k in (1,0,-1):
        r=row+k; x=(np.modf(u/s+.5*(r%2)+50)[0]-.5)*s; y=v-r*s*.5; e=np.sqrt(x*x+y*y); m=(e<s*.56)&(y<s*.6); best=np.where(m,e,best)
    return best/(s*.56)
def spiral(x,z,c,r,turn=1.,ph=0.,n=1.55):  # a curl of cloud: 0 on its line
    dx,dz=(x-c[0])*turn,z-c[1]; q=np.sqrt(dx*dx+dz*dz); a=np.arctan2(dz,dx)+ph; w=r/n; f=np.modf(q/w-a/(2*PI)+20)[0]; l=np.abs(f-.5)*w; return np.where(q<r,l,np.abs(q-r)),q
CLD=[((-.235,.205),.060,1.,0.),((-.150,.190),.042,-1.,.5),((-.290,.265),.036,-1.,2.),((.235,.205),.060,-1.,0.),((.150,.190),.042,1.,.5),((.290,.265),.036,1.,2.)]
def sea(x,z):                              # striped waves along the foot
    e=scal(x,z-.012,.120); return e
def print_(x,z):
    """how much gold is printed at a place on the front, and how much darker the silk is there"""
    e=plate(x,z,W2-.030,.030,H2+.05,.03); g=sm(.0065,.0045,np.abs(e)); g=np.maximum(g,.8*sm(.0040,.0025,np.abs(e+.018)))
    w=scal(x,z,.105); dm=(sm(.09,.05,np.abs(w-.92))+.6*sm(.07,.04,np.abs(w-.52)))*(e<-.022)
    s=sea(x,z); top=.128+.022*np.cos(x/.06*PI); m=(z<top)&(e<-.020); gs=np.maximum(sm(.10,.06,np.abs(s-.92)),np.maximum(sm(.08,.05,np.abs(s-.62)),sm(.08,.05,np.abs(s-.30)))); g=np.where(m,np.maximum(gs*.95,.0),g); g=np.maximum(g,sm(.006,.003,np.abs(z-top))*(e<-.018)); dm=np.where(m,0,dm)
    for c,r,t,ph in CLD:
        l,q=spiral(x,z,c,r,t,ph); i=q<r+.007; g=np.where(i,np.maximum(sm(.0062,.0036,l),0),g); dm=np.where(i,0.,dm)
    return np.clip(g,0,1),np.clip(dm,0,1)
def bcol(p,N,A,cv):
    x,y,z=p.T; k=mix(DRK*1.05,RED,sm(-.10,.45,z+.10*(fbm(p,5,2)-.5))); g,dm=print_(x,z); f=sm(.45,.75,np.abs(N[:,1])); k=k*(1-.30*dm*f)[:,None]; au=mix(rgb('E39A2C'),rgb('FFE08C'),sm(.3,.7,fbm(p,16,4,2)+.25*(z-.3))); k=mix(k,au,g*f*(y<0)); k=mix(k,au,g*f*(y>0)*.8)
    i=sm(.012,-.004,inside(p)); k=mix(k,mix(rgb('E8A030'),rgb('FFE08A'),sm(.3,.7,fbm(p,9,3))),i); return k*(.94+.12*fbm(p,30,3,2))[:,None],k*(g*f*.10+i*.25)[:,None]
def rim(p): return np.maximum(np.abs(solid(p)+.008)-.015,np.maximum(np.abs(p[:,2]-H2+.004)-.013,-inside(p)-.030))
BODY=[Shape(lambda p:S(solid(p),inside(p),.006),bcol),Shape(rim,GOLD,.0,(0,0,H2),(W2+.03,.17,.05))]
HI=V(0,.105,H2)
# ---- the flap, shut: over the top and down the front to a round point
def tip(x): return .452+.395*(np.sqrt((x/.36)**2+.018)-.134)**1.12
def mask(q):                               # below 0 = in the flap's shape
    x,y,z=q.T; fr=(tip(x)-z)*.80; bk=y-.098; return np.maximum(np.where(y<.06,np.where(z>H2-.03,np.maximum(fr,-.05),fr),np.maximum(H2-.022-z,-.05)),np.maximum(bk,np.abs(x)-W2+.004))
def flap(p): q=p+HI; return np.maximum(np.abs(solid(q)-.017)-.0085,mask(q))
def fcol(p,N,A,cv):
    q=p+HI; x,y,z=q.T; o=sm(.013,.019,solid(q)); m=-mask(q); k=mix(rgb('B3121F'),rgb('F0343C'),sm(.45,.95,z+.10*(fbm(q,6,4)-.5))); fr=sm(.2,.5,-N[:,1])
    g=np.maximum(sm(.0065,.004,np.abs(m-.034)),.8*sm(.004,.0025,np.abs(m-.049))); w=scal(x,z-.02,.085); dm=(sm(.10,.05,np.abs(w-.92))+.6*sm(.08,.04,np.abs(w-.5)))*(m>.056)
    for s_ in (1,-1):
        for c,r,t,ph in (((.155*s_,.765),.052,-s_,.3),((.075*s_,.805),.034,s_,1.2),((.232*s_,.800),.036,s_,2.4)): l,qq=spiral(x,z,c,r,t,ph); i=qq<r+.006; g=np.where(i,sm(.006,.0035,l),g); dm=np.where(i,0,dm)
    k=k*(1-.26*np.clip(dm,0,1)*fr)[:,None]; au=mix(rgb('E39A2C'),rgb('FFE08C'),sm(.3,.7,fbm(q,16,4,2)+.1)); k=mix(k,au,np.clip(g,0,1)*np.maximum(fr,sm(.02,.0,m-.034)*.0))
    w2=scal(x,z,.10); inn=mix(rgb('F2AC38'),rgb('FFE795'),sm(.45,.95,z+.2*(fbm(q,8,3)-.5))); inn=mix(inn,rgb('D07A1C'),.75*np.clip(sm(.09,.05,np.abs(w2-.92))+.7*sm(.08,.04,np.abs(w2-.5)),0,1)); inn=mix(inn,rgb('C8202A'),sm(.030,.026,m)); k=mix(inn,k,o); return k,k*((1-o)*.22)[:,None]
def frim(p): q=p+HI; return np.maximum(np.abs(solid(q)-.018)-.0145,np.where(q[:,1]<.05,np.abs(mask(q)+.006)-.0105,9.))
FLAP=[Shape(flap,fcol),Shape(frim,GOLD,.0)]
# ---- the seal: a great coin on a flower of silk, a jade ring and a tassel under it
zc=.520; yc=-float(thick(np.array([0.]),np.array([zc]))[0])-.040; CO=V(0,yc,zc)-HI
def coin(p):
    q=p-CO; r=ln(q[:,[0,2]]); sq=np.maximum(np.abs(q[:,0]),np.abs(q[:,2])); d=cyl(p,tuple(CO),.112,.020,.008,None,1); d=S(d,np.maximum(r-.090,-(q[:,1]+.010)),.005); d=U(d,np.maximum(sq-.046,np.abs(q[:,1])-.019),.004)
    a=np.arctan2(q[:,2],q[:,0]); u=np.abs(np.modf((a/(2*PI)+1)*4+.5)[0]-.5)/4*2*PI*r; d=U(d,np.maximum(np.maximum(u-.011,np.abs(r-.068)-.012),np.abs(q[:,1])-.018),.004); return S(d,np.maximum(sq-.028,-(q[:,1]+.002)),.003)
def ccol(p,N,A,cv):
    q=p-CO; a,b=GOLD(p,N,A,cv); h=sm(.031,.027,np.maximum(np.abs(q[:,0]),np.abs(q[:,2]))); return mix(a,rgb('A80F1C'),h),b
def petals(p): 
    q=p-CO; a=np.arctan2(q[:,2],q[:,0]); r=ln(q[:,[0,2]]); R=.142+.022*np.abs(np.cos(a*4)); return np.maximum((r-R)*.8,np.abs(q[:,1]-.014)-.011*sm(1.05,.4,r/R)-.004)
def pcol(p,N,A,cv): q=p-CO; r=ln(q[:,[0,2]]); k=mix(rgb('FF7A6A'),rgb('B30F20'),sm(.165,.10,r)); return k,G0(p)
TS=CO+V(0,-.004,-.150)
SEAL=[Shape(petals,pcol,0.,tuple(CO),(.18,.05,.18)),Shape(coin,ccol,0.,tuple(CO),(.13,.04,.13)),Shape(lambda p:torus(p,tuple(TS),.030,.0125,None,1),C('5AF0B8','12936C',14,3,.18),0.,tuple(TS),(.05,.02,.05)),
 Shape(lambda p:sph(p,tuple(TS-V(0,0,.050)),.019),GOLD,0.,tuple(TS-V(0,0,.05)),(.03,)*3),
 Shape(lambda p:un([cap(p,tuple(TS+V(np.cos(a)*.008,np.sin(a)*.006,-.060)),tuple(TS+V(np.cos(a)*.034,np.sin(a)*.020,-.205)),.0105,.0095) for a in PI*np.arange(7)/3.5]+[cap(p,tuple(TS-V(0,0,.06)),tuple(TS-V(0,0,.20)),.018,.028)],.006),silk('B3121F','FF9A4A',tuple(TS-V(0,0,.05)),.17),0.,tuple(TS-V(0,0,.135)),(.055,.045,.095))]
# ---- a band of gold silk round its foot
def band(s_):
    def f(p): return np.maximum(np.maximum(np.abs(solid(p)-.007)-.0065,np.abs(p[:,2]-.262)-.023),s_*p[:,1]-.002)
    return f
def dcol(p,N,A,cv):
    x,y,z=p.T; u=(x+(y>0)*.02)/.046; k=mix(rgb('D98A22'),rgb('FFE08C'),sm(.3,.7,fbm(p,14,5,2)+.12*N[:,2])); d=np.abs(np.modf(u+50)[0]-.5)*2+np.abs(z-.262)/.0175; k=mix(k,rgb('B5141F'),sm(.86,.78,d)*(d<1)); k=mix(k,rgb('FFF0B0'),sm(.35,.28,d)); k=mix(k,rgb('9A5A14'),sm(.0185,.0195,np.abs(z-.262))*sm(.0225,.0215,np.abs(z-.262))); return k,k*.08
BF,BB=[Shape(band(1),dcol)],[Shape(band(-1),dcol)]
# ---- what crowds its mouth
def disc(c,r,R,jade=False):
    c=tuple(c)
    def f(p): q=loc(p,c,R); a=ln(q[:,:2]); d=cyl(p,c,r,.0085,.004,R,2); d=S(d,np.maximum(a-r*.78,.0045-np.abs(q[:,2])),.002); d=U(d,np.maximum(np.maximum(np.abs(q[:,0]),np.abs(q[:,1]))-r*.42,np.abs(q[:,2])-.0080),.002); return S(d,np.maximum(np.abs(q[:,0]),np.abs(q[:,1]))-r*.25,.002)
    s=Shape(f,C('8AF6CC','1C9F78',12,3,.12) if jade else GOLD,0.,c,(r*1.1,)*3); s.low=cmesh_(c,r*1.03,.0105,14,2,None,R); return s
def boat(c,k,R):                          # yuanbao, a little boat of gold
    c=tuple(c)
    def f(p):
        q=loc(p,c,R)/k; x,y,z=q.T; h=.030+.115*np.abs(x/.16)**2.2; hull=np.maximum(ell(q,(0,0,.03),(.175,.078,.085)),z-h); wing=np.maximum(ell(q,(0,0,.05),(.20,.060,.12)),np.maximum(z-h-.012,-z+.0)); d=U(hull,np.maximum(wing,np.abs(x)*-1+.10),.02); return U(d,ell(q,(0,0,.040),(.072,.058,.052)),.012)*k
    return Shape(f,GOLD,0.,c,(.22*k,)*3)
r_=np.random.RandomState(5); GS=[]
def mound(x,y): return H2-.075+.115*np.clip(1-(x/.30)**2,0,1)**.7*np.clip(1-(y/.13)**2,0,1)**.5
GS.append(Shape(lambda p:ell(p,(0,0,H2-.085),(.315,.098,.075)),C('C8801E','7A4310',12,2),0.))
for i in range(32):
    x=r_.uniform(-.262,.262); y=r_.uniform(-1,1)*(float(thick(np.array([x]),np.array([H2]))[0])-.052); R=rot(r_.uniform(-1.,1.),r_.uniform(-.8,.8),r_.uniform(0,3)); GS.append(disc((x,y,mound(x,y)+.002+r_.uniform(0,.022)),.046,R,i in (7,19,26)))
GS+=[boat((-.165,-.030,.925),.62,rot(-.25,.30,.25)),boat((.150,-.045,.940),.66,rot(-.30,-.28,-.30))]
# ---- the cloud the prize stands on
PF=[(-.30,-.10,-.115,.135),(-.12,-.20,-.120,.150),(.10,-.21,-.125,.155),(.29,-.11,-.115,.135),(-.42,.02,-.135,.095),(.42,.02,-.135,.095),(-.22,.10,-.10,.15),(0,.12,-.10,.17),(.22,.10,-.10,.15)]
def cloud(p):
    d=un([ell(p,(x,y,z),(r,r*.86,r*.80)) for x,y,z,r in PF]+[ell(p,(0,-.03,-.13),(.36,.20,.115))],.035); d=I(d,p[:,2]+.004+.0*p[:,0],.05); tail=un([tube(p,curve([(s*.38,.02,-.15),(s*.52,.01,-.165),(s*.60,-.01,-.13),(s*.565,-.02,-.095),(s*.525,-.02,-.115)],5),np.interp(np.linspace(0,1,21),[0,.5,1],[.060,.036,.016]),.0) for s in (1,-1)],0); return U(d,tail,.03)
def clcol(p,N,A,cv):
    x,y,z=p.T; k=mix(rgb('FFC49A'),rgb('FFF6E2'),sm(-.26,-.09,z+.03*N[:,2])); k=mix(k,rgb('FFFBF2'),sm(.6,.95,N[:,2])*.7); g=np.zeros(len(p),np.float32); own=np.full(len(p),9.,np.float32); best=np.zeros(len(p),np.float32)
    for i,(a,b,c,r) in enumerate(PF[:6]):
        e=ell(p,(a,b,c),(r,r*.86,r*.80)); l,q=spiral(x,z,(a+.0,c-.012),r*.80,1 if a>0 else -1,.6*i,1.7); v=sm(.0085,.0045,l)*(q<r*.80+.008); m=e<own; own=np.where(m,e,own); best=np.where(m,v,best)
    g=best*sm(-.15,-.45,N[:,1])*sm(.75,.5,N[:,2]); k=mix(k,rgb('F0A02E'),np.clip(g,0,1)*.95); return k,k*.30
CL=[Shape(cloud,clcol)]
Q={'PkBody':P(BODY,(-.42,-.20,-.03),(.42,.20,.95),.0062,1300,1.25,.02),'PkFlap':P(FLAP,(-.40,-.32,-.50),(.40,.05,.07),.0050,1500,1.35,.014),
 'PkSeal':P(SEAL,(-.20,-.36,-.79),(.20,-.17,-.18),.0036,1500,1.4,.012),'PkBandF':P(BF,(-.41,-.20,.22),(.41,.02,.31),.0046,260,1.1,.012),'PkBandB':P(BB,(-.41,-.02,.22),(.41,.20,.31),.0050,160,.6,.012),
 'PkGold':P(GS,(-.40,-.17,.72),(.40,.17,1.08),.0050,900,.9,.012,GS),'PkCloud':P(CL,(-.68,-.42,-.30),(.68,.32,.03),.0085,1500,1.0,.025)}
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); only=[x for x in (sys.argv[2].split(',') if len(sys.argv)>2 else []) if x] or list(Q); q={k:dict(Q[k]) for k in only}
    if T<=1024:
        for v in q.values(): v['h']*=1.3
    if 'PkGold' in q: v=q['PkGold']; v['low']=with_locks(v['locks'],v['lo'],v['hi'],v['h'],v['tris'])
    lo,files=finish(q,T,'packet' if T>1024 else 'packett','out',None,.8)
    if T>1024: webp(files,'out/packet'); export(list(lo.values()),'out/packet.glb')
    for n in lo:
        if n in ('PkFlap','PkSeal'): lo[n].location=tuple(HI)
        if n=='PkCloud': lo[n].location=(1.25,0,.5)
        if n=='PkGold': lo[n].location=(0,0,0)
    shot('/tmp/cos/k_a.png',(.0,0,.45),3.0,-14,12,(760,860),50,16)
    if 'PkFlap' in lo: 
        for n in ('PkFlap','PkSeal'):
            if n in lo: lo[n].rotation_euler=(-2.75,0,0)
        if 'PkSeal' in lo: lo['PkSeal'].location=(-1.0,0,1.0); lo['PkSeal'].rotation_euler=(0,0,0)
    shot('/tmp/cos/k_b.png',(.25,0,.70),4.4,-10,16,(1100,860),50,16)
