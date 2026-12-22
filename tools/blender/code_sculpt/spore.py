import sys; from build import *
pi=np.pi
# ---- skull ----
def skull(p):
    ax=np.abs(p[:,0]); q=np.stack([ax,p[:,1],p[:,2]],-1)      # left and right alike
    d=ell(q,(0,.03,1.68),(.31,.31,.27)); d=U(d,ell(q,(0,-.11,1.52),(.21,.18,.2)),.1)
    d=U(d,ell(q,(.185,-.16,1.5),(.085,.1,.055),rot(0,-.3,0)),.05)                                # cheekbones
    d=U(d,cap(q,(.04,-.292,1.612),(.225,-.215,1.705),.046,.046),.028)                             # stern brow
    d=S(d,ell(q,(.118,-.30,1.565),(.094,.13,.080),rot(0,-.34,0)),.022)                            # sockets
    d=S(d,ell(q,(.024,-.31,1.462),(.02,.08,.042),rot(0,.32,0)),.012)                             # nose
    d=S(d,ell(q,(.225,-.02,1.52),(.05,.12,.09)),.05)                                             # temples
    d=U(d,ell(q,(0,-.2,1.415),(.135,.105,.05)),.03)                                              # upper jaw
    j=tube(q,[(.2,-.02,1.47),(.185,-.1,1.35),(.1,-.225,1.29),(0,-.265,1.285)],[.045,.05,.048,.05],.03); d=U(d,j,.012)
    for i in range(4):
        t=.018+i*.037; a=t/.13; X=.138*np.sin(a*1.0); Y=-.165-.125*np.cos(a*1.0)
        d=U(d,box(q,(X,Y,1.387),(.0165,.016,.034),.012,rot(0,0,a*.9)),.004); d=U(d,box(q,(X*.95,Y+.006,1.325),(.0155,.015,.026),.011,rot(0,0,a*.9)),.004)
    d=S(d,cap(p,(.10,-.2,1.9),(.17,-.24,1.76),.006),.012); d=S(d,cap(p,(.17,-.24,1.76),(.14,-.25,1.71),.005),.012)      # an old crack
    return d+.003*(fbm(p,14,1)-.5)
def eyes(p): return ell(np.stack([np.abs(p[:,0]),p[:,1],p[:,2]],-1),(.112,-.235,1.567),(.042,.03,.036))
# ---- the great cap, worn tipped back so her face shows from above ----
CC=(0,.20,1.93); CR=rot(-.27,.06,0)
def cl(p):
    q=(p-V(*CC))@CR; a=np.arctan2(q[:,1],q[:,0]); w=1+.035*np.sin(5*a+1)+.018*np.sin(9*a+.4); return np.stack([q[:,0]/w,q[:,1]/w,q[:,2]+.025*np.sin(3*a+.6)*np.clip(ln(q[:,:2])/.8,0,1)**2],-1),a
DR=(.84,.84,.47)
rs=np.random.RandomState(4); WT=[]
for i in range(34):
    u=np.arccos(1-(i+.5)/34*.93); g=i*2.39996+rs.rand()*.5; WT.append(((DR[0]*np.sin(u)*np.cos(g),DR[1]*np.sin(u)*np.sin(g),DR[2]*np.cos(u)-.02),(.105-.055*(i/34))*(.75+.5*rs.rand()),u,g))
def wart(q):
    d=None
    for c,r,u,g in WT:
        R=rot(0,np.arctan2(np.sin(u)/DR[0],np.cos(u)/DR[2]),0); R=rot(0,0,g)@R; e=ell(q,c,(r,r*.86,r*.42),R); d=e if d is None else U(d,e)
    return d+.012*(noise(q,16)-.5)
def capp(p):
    q,a=cl(p); r=ln(q[:,:2]); top=ell(q,(0,0,-.02),DR); top=U(top,ell(q,(.02,.02,.36),(.3,.3,.2)),.22)
    gill=.010*np.cos(a*52)*sm(.2,.4,r)*sm(.74,.66,r)
    d=S(top,ell(q,(0,0,-.16),(.80,.80,.33))+gill,.03)
    d=U(d,np.sqrt((r-.80)**2+(q[:,2]+.035)**2)-.042,.05)                                         # rolled lip
    d=U(d,wart(q),.012); return (d+.006*(fbm(p,9,3)-.5))*.92
# ---- hair of pale threads ----
HA=[]; rs=np.random.RandomState(11)
for i,a in enumerate(np.linspace(-.35,pi+.35,13)):
    x,y=np.cos(a),np.sin(a); L=.98+.12*rs.rand(); s=.03*rs.randn()
    HA.append((curve([(x*.2,.04+y*.2,1.78),(x*.33,.04+y*.31,1.58),(x*.36+s,.05+y*.34,1.36),(x*.41-s,.06+y*.36,1.17),(x*.39+s,.05+y*.40,L)],5),(.056,.02)))
for s in (-1,1): HA.append((curve([(s*.24,-.02,1.78),(s*.315,-.12,1.58),(s*.29,-.2,1.36),(s*.235,-.27,1.16),(s*.25,-.27,.96),(s*.215,-.285,.82)],5),(.05,.024)))
def hair(p):
    d=None
    for k,(c,(r0,r1)) in enumerate(HA):
        n=len(c); rr=[(r0+(r1-r0)*(i/(n-1))**1.2)*(1+.10*np.sin(i*1.3+k)) for i in range(n)]; e=tube(p,c,rr,.015); d=e if d is None else U(d,e,.012)
    return d+.004*np.sin(p[:,2]*62+21*np.arctan2(p[:,1],p[:,0]))
# ---- body ----
def torso(p):
    d=ell(p,(0,.01,1.03),(.2,.155,.19)); d=U(d,ell(p,(0,.0,.82),(.135,.115,.16)),.09); d=U(d,ell(p,(0,0,.66),(.2,.17,.14)),.08)
    d=U(d,cap(p,(0,0,1.12),(0,-.0,1.34),.075,.07),.05); d=U(d,cap(p,(-.21,0,1.12),(.21,0,1.12),.085),.05); return d
def ribs(p):
    q=np.stack([np.abs(p[:,0]),p[:,1],p[:,2]],-1); d=None
    for z,w,r in ((1.085,.2,.024),(1.0,.205,.024),(.915,.18,.022),(.84,.15,.02)):
        e=tube(q,curve([(w+.012,.02,z+.03),(w*.93,-.1,z+.012),(w*.6,-.17,z-.012),(.05,-.185+(.94-z)*-.05*0,z-.02)],4),[r*.8]*5+[r]*8,.01); d=e if d is None else U(d,e,.008)
    return d
def heart(p): return ell(p,(0,-.18,.955),(.058,.05,.07))+.006*np.sin(p[:,2]*90)*np.sin(p[:,0]*90)
def collar(p):
    q=(p-V(0,.015,1.215))@rot(.16,0,0); a=np.arctan2(q[:,1],q[:,0]); r=ln(q[:,:2]); t=np.clip(r/.37,0,1.2)
    zs=.03-.17*t**2.2+.035*np.sin(12*a)*t**2+.012*np.sin(29*a)*t**3; d=(np.abs(q[:,2]-zs)-(.024-.012*t))*.62
    return I(d,r-(.36+.02*np.sin(12*a+.7)+.012*np.sin(29*a)),.02)
def RZ(z): return np.interp(z,[.0,.06,.16,.3,.45,.6,.70,.78],[.615,.60,.545,.45,.345,.25,.195,.165]).astype(np.float32)
def sk(p):
    z=p[:,2]; a=np.arctan2(p[:,1],p[:,0]); r=ln(p[:,:2]); t=np.clip((.78-z)/.78,0,1); f=1+t*(.085*np.sin(9*a+.5)+.03*np.sin(19*a+2*z*4)); return z,a,r,t,f
def net(a,z,t):       # the lace: a honeycomb of threads, wider toward the hem
    n=22; u=a/(2*pi)*n; v=np.log(np.clip(1-z*.75,.1,2))*-11.5 ; v=v*1.05
    row=np.floor(v); fu=u+.5*(row%2); du=fu-np.round(fu); dv=v-row-.5
    return np.sqrt((du*1.05)**2+(dv*1.0)**2)      # 0 mid-hole .. ~.6 at the threads
def veil_edge(a): return .30+.05*np.abs(np.sin(a*4.5+.8))+.02*np.sin(a*11)
def skirt(p):
    z,a,r,t,f=sk(p); R=RZ(z)*f; h=net(a,z,t); m=sm(-.0,.02,z-veil_edge(a)); th=sm(.40,.5,h); edge=sm(.028,.012,np.abs(z-veil_edge(a)-.012))
    R=R+m*(.006+.017*th)+edge*.02
    d=(r-R)*.72; d=I(d,z-.79,.03); hem=.035+.03*np.sin(9*a+2)+.018*np.sin(23*a); d=I(d,hem-z,.02); return S(d,ell(p,(0,0,-.05),(.5,.5,.3)),.03)
RT=[]; rs=np.random.RandomState(5)
for i in range(11):
    a=i/11*2*pi+.2*rs.randn(); L=.70+.13*rs.rand(); b=a+.35*rs.randn(); c=lambda r,g,z:(r*np.cos(g),r*np.sin(g),z)
    RT.append(curve([c(.30,a,.16),c(.47,a,.07),c(.60,(a+b)/2,.035),c(L,b,.03),c(L+.09,b+.16,.055+.05*rs.rand())],4))
def roots(p):
    d=None
    for c in RT: e=tube(p,c,list(np.linspace(.055,.011,len(c))),.01); d=e if d is None else U(d,e,.02)
    return d+.007*(fbm(p,28,4)-.5)
# ---- shelf-fungus shoulders, sleeves, bone arms ----
SH=[((.385,.0,1.15),(.235,.235,.046),.55),((.355,.01,1.245),(.185,.19,.042),.38),((.32,.02,1.33),(.13,.14,.036),.22)]
def shelf(p,ret=False):
    q=np.stack([np.abs(p[:,0]),p[:,1],p[:,2]],-1); d=None; best=np.full(len(p),9.,np.float32); rad=best.copy()
    for c,r,t in SH:
        R=rot(0,t,0); l=loc(q,c,R); a=np.arctan2(l[:,1],l[:,0]); w=1+.045*np.sin(7*a)+.03*np.sin(12*a+1); l2=l/np.stack([w,w,np.ones_like(w)],-1); l2[:,2]+=.012*np.sin(7*a)*np.clip(ln(l[:,:2])/r[0],0,1)
        e=ell(l2,(0,0,0),r)+.0035*np.sin(ln(l2[:,:2])*130); u=ln(l2[:,:2]/V(r[0],r[1])); rad=np.where(e<best,u,rad); best=np.minimum(best,e); d=e if d is None else U(d,e,.012)
    return rad if ret else d
def sleeve(p):
    q=np.stack([np.abs(p[:,0]),p[:,1],p[:,2]],-1); x=q[:,0]; t=np.clip((x-.2)/.42,0,1); c=np.stack([x*0,.012*t,1.107-.045*t**2],-1); v=q[:,1:]-c[:,1:]; a=np.arctan2(v[:,1],v[:,0]); r=ln(v)
    R=.088+.012*t+.085*t**3.2; R=R*(1+.10*t*np.sin(6*a+1)); end=.60+.03*np.sin(6*a)+.018*np.sin(13*a+2)
    d=(r-R)*.8; d=S(d,np.maximum((r-R+.02)*.8,.40-x),.01); return I(I(d,x-end,.012),.17-x,.02)
def arm(p):
    q=np.stack([np.abs(p[:,0]),p[:,1],p[:,2]],-1); d=cap(q,(.44,.0,1.107),(.54,.0,1.107),.04)
    d=U(d,cap(q,(.50,-.028,1.112),(.735,-.022,1.112),.024,.021),.02); d=U(d,cap(q,(.50,.03,1.10),(.735,.024,1.10),.022,.021),.02)
    d=U(d,sph(q,(.745,0,1.107),.044),.02); d=U(d,ell(q,(.81,0,1.105),(.07,.066,.032)),.025)
    for y,L,s in ((-.052,.95,0),(-.018,1.0,0),(.018,.98,0),(.052,.90,0)):
        y2=y*1.55; pts=[(.84,y,1.107),(.885+(L-1)*.3,y*1.3,1.118),(.955+(L-1)*.7,y2,1.09),(.995+(L-1),y2*1.08,1.04),(1.005+(L-1),y2*1.1,.985)]
        d=U(d,tube(q,pts,[.021,.024,.021,.017,.004],.006),.012); d=U(d,sph(q,pts[1],.0265),.008); d=U(d,sph(q,pts[2],.0235),.008)
    d=U(d,tube(q,[(.78,-.05,1.10),(.83,-.105,1.085),(.885,-.125,1.05),(.90,-.125,1.005)],[.022,.022,.018,.004],.006),.012); return d
def _sp(x,y): return (x,y,DR[2]*np.sqrt(max(1-(x*x+y*y)/DR[0]**2,0))-.03)
SP=[(_sp(.36,-.30),.105,.13,(.35,-.35)),(_sp(.52,-.14),.075,.09,(.6,-.2)),(_sp(.30,-.47),.06,.07,(.3,-.6)),(_sp(-.50,.05),.085,.11,(-.55,.05)),(_sp(-.40,.24),.06,.08,(-.4,.3))]
def sprout(p,ret=False):
    q=(p-V(*CC))@CR; d=None; tp=np.zeros(len(p),np.float32)+9; st=tp.copy()
    for c,r,h,(lx,ly) in SP:
        R=rot(-ly,lx,0); l=loc(q,c,R); s=cap(l,(0,0,-.06),(0,0,h),r*.26,r*.2); e=S(ell(l,(0,0,h),(r,r,r*.85)),ell(l,(0,0,h-r*.42),(r*1.1,r*1.1,r*.5)),r*.14)
        st=np.minimum(st,s); tp=np.minimum(tp,e); d=U(s,e) if d is None else U(d,U(s,e))
    return tp-st if ret else d
# ---- paint ----
BO0,BO1,BO2=rgb('E6CF9E'),rgb('BE9563'),rgb('6E4238'); LIME=rgb('D8FF4A'); G0=lambda p:np.zeros((len(p),3),np.float32)
def bone(p,A,k=1): c=mix(BO1,BO0,sm(.3,.62,fbm(p,7,5))); return mix(c,BO2,sm(.62,.75,fbm(p,16,8))*.35*k)
def c_skull(p,N,A,cv):
    c=bone(p,A); x=abs(p[:,0]); y,z=p[:,1],p[:,2]; sock=sm(1.02,.80,ln((np.stack([x,y,z],-1)-V(.118,-.30,1.565))/V(.098,.135,.086))); c=mix(c,rgb('1C0722'),sock); g=sock[:,None]*LIME*.14*sm(.2,.0,abs(y+.23))[:,None]
    ns=sm(1.05,.8,ln((np.stack([x,y,z],-1)-V(.024,-.31,1.462))/V(.021,.09,.044))); c=mix(c,rgb('2A0F2E'),ns)
    te=sm(1.425,1.41,z)*sm(1.29,1.302,z)*sm(-.2,-.24,y)*(x<.125); c=mix(c,rgb('FFF4D6'),te*.6); c=mix(c,rgb('3A1530'),sm(.007,.002,abs(z-1.3535))*sm(-.16,-.2,y)*(x<.14))
    c=mix(c,rgb('A06AA0'),sm(1.74,1.9,z)*.35); return c,g
def c_eye(p,N,A,cv):
    q=np.stack([np.abs(p[:,0]),p[:,1],p[:,2]],-1)-V(.112,-.235,1.567); r=ln(q[:,[0,2]]); c=mix(rgb('E9FF7A'),rgb('6FC400'),sm(.006,.036,r)); return c*.7,c*.5
def c_cap(p,N,A,cv):
    q,a=cl(p); r=ln(q[:,:2]); NL=N@CR; n=fbm(p,5,6); c=mix(rgb('A5141E'),rgb('E8431F'),sm(.15,.8,r+.25*(n-.5))); c=mix(c,rgb('FF8A3A'),sm(.70,.84,r)*.55); c=mix(c,rgb('6E0B22'),sm(.58,.72,fbm(p,9,3))*.22)
    under=sm(.05,-.12,NL[:,2])*sm(.80,.74,r); gl=.5-.5*np.cos(a*52); u=mix(rgb('F7D79A'),rgb('B5653F'),gl); u=mix(u,rgb('F2F27A'),sm(.35,.7,r)*.35); c=mix(c,u,under)
    w=sm(.013,.002,wart(q)); c=mix(c,mix(rgb('FFF3D2'),rgb('E3C396'),sm(.35,.7,fbm(p,22,2))),w*(1-under)); g=(under*(1-gl)*sm(.25,.6,r))[:,None]*rgb('E6D03A')*.22; return c,g
def c_hair(p,N,A,cv):
    z=p[:,2]; s=.5+.5*np.sin(z*62+21*np.arctan2(p[:,1],p[:,0])); c=mix(rgb('C9A6D6'),rgb('FFF0E4'),s*.6+.4*sm(1.5,1.1,z)); t=sm(1.02,.90,z); c=mix(c,rgb('D9F26A'),t*.8); return c,t[:,None]*LIME*.30
def c_torso(p,N,A,cv): c=mix(rgb('4E2468'),rgb('7D3E93'),sm(.3,.7,fbm(p*V(1,1,.4),16,2))); return c,G0(p)
def c_ribs(p,N,A,cv): return bone(p,A),G0(p)
def c_heart(p,N,A,cv): c=np.tile(rgb('E4FF6A'),(len(p),1)); return c,c*.95
def c_collar(p,N,A,cv):
    q=(p-V(0,.015,1.215))@rot(.16,0,0); r=ln(q[:,:2]); a=np.arctan2(q[:,1],q[:,0]); c=mix(rgb('B98AC0'),rgb('FFF0D6'),sm(.12,.3,r+.02*np.sin(a*36))); e=sm(.325,.355,r); c=mix(c,rgb('F28A3C'),e); return c,G0(p)
def c_skirt(p,N,A,cv):
    z,a,r,t,f=sk(p); c=mix(rgb('8A3FA0'),rgb('4B2070'),sm(.0,.62,z)); fold=.5+.5*np.sin(9*a+.5); c=mix(c*.72,mix(c,rgb('C062C0'),.25),fold); c=mix(c,rgb('2E1248'),sm(.55,.75,fbm(p*V(1,1,.35),12,4))*.35)
    m=sm(-.0,.02,z-veil_edge(a)); th=sm(.36,.46,net(a,z,t))*m*(z<.77); e=sm(.03,.016,np.abs(z-veil_edge(a)-.012)); lace=np.maximum(th,e); c=mix(c,mix(rgb('E7C9DC'),rgb('FFF3DC'),sm(.7,.3,z)),lace)
    hem=.035+.03*np.sin(9*a+2)+.018*np.sin(23*a); h=sm(.05,.02,z-hem); c=mix(c,rgb('F28A3C'),h*.85)
    n=22; dots=sm(.25,.18,ln(np.stack([(a/(2*pi)*18)%1-.5,(z-.165)*5.6],-1))); c=mix(c,rgb('D9F26A'),dots*(1-m)); return c,(dots*(1-m))[:,None]*LIME*.25
def c_roots(p,N,A,cv): r=ln(p[:,:2]); c=mix(rgb('6B3F3A'),rgb('B98A68'),sm(.35,.65,fbm(p,20,3))); t=sm(.72,.86,r); return mix(c,rgb('D9F26A'),t*.7),t[:,None]*LIME*.2
def c_shelf(p,N,A,cv):
    u=shelf(p,True); u=u+.05*(fbm(p,12,2)-.5); c=np.tile(rgb('7A2E1E'),(len(p),1))
    for e,h in ((.35,'B4461F'),(.52,'E8782A'),(.66,'8E351F'),(.76,'F6A43C'),(.89,'FFF0CC')): c=mix(c,rgb(h),sm(e-.02,e+.02,u))
    return mix(c,rgb('F3D9A8'),sm(-.2,-.6,N[:,2])*.7),G0(p)
def c_sleeve(p,N,A,cv):
    x=abs(p[:,0]); a=np.arctan2(p[:,2]-1.08,p[:,1]); c=mix(rgb('5C2A7C'),rgb('9A50AE'),sm(.2,.6,x)*(.5+.5*np.sin(6*a+1))); q=ln(p[:,1:]-V(.01,1.07)); inn=sm(.0,.3,-(N[:,1]*(p[:,1]-.01)+N[:,2]*(p[:,2]-1.07))/np.maximum(q,.01))*(x>.42); c=mix(c,rgb('24103A'),inn)
    return mix(c,rgb('F28A3C'),sm(.565,.59,x)*(1-inn)),G0(p)
def c_arm(p,N,A,cv): x=abs(p[:,0]); c=bone(p,A); t=sm(1.05,.995,p[:,2])*(x>.86); return mix(c,rgb('5A2A50'),t),G0(p)
def c_sprout(p,N,A,cv): t=sprout(p,True); c=mix(rgb('F6A43C'),rgb('FFE9B8'),sm(-.004,.004,t)); return c,G0(p)
# ---- which bones move what ----
def W(**k): return k
def w_head(p): return {'head':np.ones(len(p))}
def w_hair(p): t=sm(1.45,1.02,p[:,2]); return {'head':1-.75*t,'chest':.75*t}
def w_chest(p): return {'chest':np.ones(len(p))}
def w_torso(p): z=p[:,2]; c=sm(.84,1.0,z); h=sm(.72,.58,z); return {'chest':c,'hips':h,'spine':1-c-h}
def w_skirt(p):
    z,x=p[:,2],p[:,0]; s=sm(.62,.78,z); l=sm(.45,.05,z)*.30; r=sm(-.18,.18,x); return {'spine':s*.6,'hips':1-s*.6-l,'upperleg.l':l*r,'upperleg.r':l*(1-r)}
def w_shelf(p): u=.45*sm(.2,.4,abs(p[:,0])); L=p[:,0]>0; return {'chest':1-u,'upperarm.l':u*L,'upperarm.r':u*~L}
def w_arm(p):
    x=abs(p[:,0]); L=p[:,0]>0; u=sm(.17,.27,x); e=sm(.40,.50,x); h=sm(.73,.79,x); o={'chest':1-u}
    for s,m in (('l',L),('r',~L)): o['upperarm.'+s]=u*(1-e)*m; o['lowerarm.'+s]=e*(1-h)*m; o['hand.'+s]=h*m
    return o
B=lambda f,lo,hi,h,t,c,w,**k:dict(f=f,lo=lo,hi=hi,h=h,tris=t,col=c,w=w,**k)
P={'Skull':B(skull,(-.36,-.4,1.2),(.36,.4,2.0),.0065,2400,c_skull,w_head,res=1.7,cage=.018,edge=.014,open=.88,aow=1.0,edge_k=.22),
 'Eyes':B(eyes,(-.2,-.3,1.5),(.2,-.17,1.64),.005,160,c_eye,w_head,cage=.01),
 'Cap':B(capp,(-1.02,-.75,1.3),(1.02,1.25,2.75),.0095,3200,c_cap,w_head,res=.95,cage=.03,edge=.018),
 'Sprouts':B(sprout,(-.85,-.6,1.8),(.85,.85,2.75),.007,450,c_sprout,w_head,res=.8,cage=.012),
 'Hair':B(hair,(-.55,-.4,.76),(.55,.56,1.9),.0075,2400,c_hair,w_hair,res=.8,cage=.02),
 'Torso':B(torso,(-.35,-.25,.5),(.35,.25,1.45),.01,300,c_torso,w_torso,res=.7),
 'Ribs':B(ribs,(-.27,-.26,.77),(.27,.08,1.17),.0065,500,c_ribs,w_chest,res=.9,cage=.012),
 'Heart':B(heart,(-.09,-.26,.85),(.09,-.1,1.07),.006,120,c_heart,w_chest,cage=.01),
 'Collar':B(collar,(-.5,-.5,.95),(.5,.5,1.36),.0075,1000,c_collar,w_chest,cage=.012),
 'Skirt':B(skirt,(-.78,-.78,-.03),(.78,.78,.82),.0085,2300,c_skirt,w_skirt,res=1.15,cage=.03,edge=.014),
 'Roots':B(roots,(-1.05,-1.05,-.06),(1.05,1.05,.26),.009,800,c_roots,lambda p:{'hips':np.ones(len(p))},res=.6,cage=.02),
 'Shelves':B(shelf,(-.68,-.3,.95),(.68,.32,1.42),.0075,1000,c_shelf,w_shelf,cage=.016),
 'Sleeves':B(sleeve,(-.68,-.28,.85),(.68,.28,1.3),.0075,900,c_sleeve,w_arm,res=.85,cage=.012),
 'Arms':B(arm,(-1.06,-.2,.96),(1.06,.17,1.17),.006,1700,c_arm,w_arm,cage=.014,edge=.01)}
if __name__=='__main__':
    T=int(sys.argv[1]) if len(sys.argv)>1 else 1024
    bpy.ops.wm.read_factory_settings(use_empty=True)
    lo,maps,nrm=make(P,T,.003); import pickle; pickle.dump((maps,nrm),open('out/spore_maps.pkl','wb'))
    files=paint(P,maps,T,nrm,'spore','out'); material(lo.values(),files,'sporemother')
    bpy.ops.wm.save_as_mainfile(filepath='out/spore.blend')
    # ---- skeleton: the game's own bones, exact weights by construction ----
    ob=list(lo.values())
    for n,o in lo.items():
        c=np.empty(len(o.data.vertices)*3,np.float32); o.data.vertices.foreach_get('co',c); c=c.reshape(-1,3); w=P[n]['w'](c); ks=[k for k in w]; A=np.stack([np.asarray(w[k],np.float32) for k in ks],-1); A/=A.sum(1,keepdims=True)
        for j,k in enumerate(ks):
            g=o.vertex_groups.new(name=k)
            for i in np.nonzero(A[:,j]>.004)[0]: g.add([int(i)],float(A[i,j]),'REPLACE')
    sel(ob,ob[0]); bpy.ops.object.join(); m=bpy.context.view_layer.objects.active; m.name=m.data.name='sporemother'
    os.system('cp out/spore_diffuse.png out/sporemother_diffuse.png; cp out/spore_normal.png out/texture_normal.png'); material([m],['out/sporemother_diffuse.png','out/spore_glow.png','out/texture_normal.png'],'sporemother')
    nt=m.data.materials[0].node_tree; bs=[x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'][0]
    for l in list(bs.inputs['Emission Color'].links): nt.links.remove(l)
    before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath='/home/user/AAA-GAME-DESIGN/art/kaykit/characters/Skeleton_Mage.glb'); arm=None
    for o in set(bpy.data.objects)-before:
        if o.type=='ARMATURE': arm=o
        else: bpy.data.objects.remove(o)
    arm.animation_data_clear(); arm.name=arm.data.name='Rig'
    for a in list(bpy.data.actions): bpy.data.actions.remove(a)
    for b in arm.pose.bones: b.matrix_basis.identity()
    m.parent=arm; md=m.modifiers.new('Armature','ARMATURE'); md.object=arm
    print('TRIS',len(m.data.polygons)); sel([m,arm],arm); bpy.ops.export_scene.gltf(filepath='out/sporemother.glb',export_format='GLB',use_selection=True,export_animations=False,export_image_format='WEBP',export_image_quality=88)
    Image.open('out/spore_glow.png').resize((512,512),Image.LANCZOS).save('out/sporemother_glow.webp',quality=90); print('EXPORTED')
