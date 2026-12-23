"""What won coins look like on the palm (every chest, all year), sculpted. Purse: a fat leather pouch drawn shut with a
cord, a gold skull for a clasp, coins spilling from under it (0,0,0 = .40 over its foot); PurseCord is tinted by the game
in the drop's colour. Coin: one gold coin, a skull struck on both faces (its axis z), that the game heaps up and throws.
Lamp: a paper lantern for the Lantern Light glow (its middle).
Crown (0,0,0 = the middle of its foot) and Goblet (0,0,0 = the middle of its foot) for the richest heap.
Front -y, z up, metres."""
from costume import *
from envelope import P,cmesh_,metal
def GOLD(p,N,A,cv):
    a,b=rgb('FFD66A'),rgb('A8621A'); k=mix(b,a,sm(-.55,.70,N[:,2]*.7-N[:,1]*.40+.35*(fbm(p,8,1)-.5))); k=mix(k,rgb('FFF6C8'),sm(.55,.95,N[:,2]-N[:,1]*.25)*.75); return k,k*.05
Z0=-.40; CR_,CH_=.090,.0095
def rad(z): return np.interp(z,[-.41,-.395,-.34,-.24,-.12,-.02,.05,.095,.125,.165,.215,.250],[.06,.150,.232,.272,.258,.198,.128,.086,.080,.104,.150,.166]).astype(np.float32)
def pouch(p):
    x,y,z=p.T; a=np.arctan2(x,-y); r=np.sqrt(x*x+(y/.94)**2); f=.5+.5*np.cos(a*13+.7*np.sin(a*3)); up=sm(-.20,.07,z); am=.034*up*(1-.35*sm(.12,.24,z)); R=rad(z)*(1+.05*np.sin(a*2+1)*sm(-.1,-.3,z)); d=(r-R+am*(1-f)*1.0-.010*up)*.72
    d=np.maximum(d,z-.243-.014*np.cos(a*13)); d=np.maximum(d,Z0-z); return S(d,cap(p,(0,0,.17),(0,0,.40),.055,.150),.012)
def pc(p,N,A,cv):
    x,y,z=p.T; a=np.arctan2(x,-y); n=fbm(p,9,3,4); k=mix(rgb('6E2E12'),rgb('C9702E'),sm(.22,.78,n*.55+.45*(.5+.5*N[:,2])+.10*cv)); k=mix(k,rgb('F2A65A'),.55*sm(.2,.9,cv)); f=.5+.5*np.cos(a*13+.7*np.sin(a*3)); k=k*(1-.45*(1-f)*sm(-.16,.06,z))[:,None]
    m=sm(.012,.007,np.abs(z-.222-.014*np.cos(a*13))); k=mix(k,rgb('FFCB52'),m*.0); t=sm(.17,.05,ln(p-V(0,0,.24))); k=mix(k,rgb('3A160A'),t*.8)
    st=np.abs(np.abs(x)-.0-.17*np.sqrt(np.clip(1-((z+.20)/.19)**2,0,1))); return k,G0(p)
Zs=-.175; SKC=(0,-.262,Zs)
def plaque(p): q=loc(p,SKC,rot(-.10,0,0)); return U(cyl(p,SKC,.108,.018,.008,rot(-.10,0,0),1),torus(p,(0,-.276,Zs),.100,.011,rot(-.10,0,0),1),.006)
def skull(p):
    q=loc(p,SKC,rot(-.10,0,0)); m=mir(q); d=U(ell(q,(0,-.018,.018),(.062,.036,.052)),box(q,(0,-.018,-.040),(.032,.022,.022),.012),.022); d=S(d,ell(m,(.026,-.052,.010),(.0185,.022,.0195)),.006); d=S(d,ell(q,(0,-.054,-.018),(.008,.014,.012)),.003)
    for x in (-.018,-.006,.006,.018): d=S(d,box(q,(x,-.044,-.050),(.0018,.012,.014),.001),.001)
    return d
def skc(p,N,A,cv):
    q=loc(p,SKC,rot(-.10,0,0)); m=mir(q); k=mix(rgb('D8902A'),rgb('FFE59A'),sm(.2,.8,.5+.5*N[:,2]+.2*cv)); e=np.minimum(ell(m,(.026,-.052,.010),(.020,.028,.021)),ell(q,(0,-.054,-.018),(.010,.020,.014))); return mix(k,rgb('4A1608'),sm(.004,-.002,e)),G0(p)
def plc(p,N,A,cv): q=loc(p,SKC,rot(-.10,0,0)); r=ln(q[:,[0,2]]); a,b=GOLD(p,N,A,cv); return mix(rgb('8E1420'),a,sm(.086,.092,r)),b
def coin(c,r,R):
    c=tuple(c); s=Shape(lambda p:one(loc(p,c,R)*(CR_/r))*(r/CR_),lambda p,N,A,cv:onec(loc(p,c,R)*(CR_/r),N@R,A,cv),0.,c,(r*1.1,)*3); s.low=cmesh_(c,r*1.02,.0105*r/CR_,18,2,None,R); return s
CS=[((.215,-.235,Z0+.016),(.05,.03,0)),((.300,-.150,Z0+.016),(-.04,.05,1)),((.255,-.215,Z0+.049),(.10,-.12,.5)),((.355,-.225,Z0+.030),(.05,.35,.2)),((.150,-.315,Z0+.016),(.04,0,2)),((.265,-.300,Z0+.026),(-.22,.10,1.3)),((.245,-.195,Z0+.082),(-.10,.10,.8)),
    ((-.255,-.215,Z0+.016),(.0,.04,.4)),((-.330,-.130,Z0+.018),(.05,-.05,1.)),((-.290,-.190,Z0+.050),(.12,.15,.3)),((-.215,-.285,Z0+.058),(1.10,.0,-.45)),((.02,-.345,Z0+.017),(.0,.05,.9)),((-.10,-.335,Z0+.030),(-.20,-.12,.1))]
LS=[Shape(pouch,pc),Shape(plaque,plc,0.,SKC,(.125,.045,.125)),Shape(skull,skc,0.,(0,-.285,Zs),(.08,.05,.08))]+[coin(c,.088,rot(*r)) for c,r in CS]
# ---- the cord: twice round the neck, a bow and two ends with gold beads
def rng_(z,r): return [(r*np.sin(a),-r*np.cos(a),z+.006*np.sin(a*2)) for a in np.linspace(0,2*PI,25)]
def cord(p):
    d=un([tube(p,rng_(z,.094),[.0165]*25) for z in (.098,.128)],.0)
    for s in (1,-1):
        d=U(d,tube(p,curve([(0,-.108,.112),(s*.070,-.150,.165),(s*.135,-.155,.150),(s*.120,-.150,.095),(0,-.112,.108)],6),[.0155]*25),.006); d=U(d,tube(p,curve([(0,-.112,.110),(s*.040,-.165,.060),(s*.075,-.215,-.02),(s*.085,-.262,-.075)],6),[.0145]*19),.006)
    return U(d,ell(p,(0,-.122,.112),(.030,.026,.030)),.008)
def cc(p,N,A,cv): q=np.modf((p[:,0]*.8+p[:,1]*.6+p[:,2])/.024+50)[0]; k=mix(rgb('FFFFFF'),rgb('8C8C8C'),sm(.28,.0,q)+sm(.72,1.,q)); return k,G0(p)
CD=[Shape(cord,cc)]
BD=[Shape(lambda p:un([ell(mir(p),(.087,-.270,-.092),(.024,.024,.026)),ell(mir(p),(.088,-.274,-.125),(.015,.015,.022))],.006),GOLD,0.,(0,-.27,-.10),(.13,.04,.06))]
# ---- one coin
CR_,CH_=.090,.0095
def cskull(p):
    q=np.stack([p[:,0],p[:,1],np.abs(p[:,2])],-1); m=mir(q); d=U(ell(q,(0,.010,.006),(.040,.036,.0075)),box(q,(0,-.030,.006),(.021,.014,.0055),.005),.012); d=S(d,ell(m,(.0165,.006,.013),(.0115,.0125,.011)),.003); d=S(d,ell(q,(0,-.013,.013),(.005,.008,.009)),.002)
    for x in (-.0105,0,.0105): d=S(d,box(q,(x,-.036,.012),(.0013,.009,.006),.0005),.0008)
    return d
def one(p):
    r=ln(p[:,:2]); z=np.abs(p[:,2]); a=np.arctan2(p[:,1],p[:,0]); d=cyl(p,(0,0,0),CR_,CH_,.004,None,2); d=S(d,np.maximum(r-CR_*.80,.0050-z),.003); st=np.abs(np.modf((a/(2*PI)+1)*20)[0]-.5)/20*2*PI*r; d=U(d,np.sqrt(st**2+(r-CR_*.70)**2+(z-.0050)**2)-.0030,.001); d=d+.0011*sm(CR_*.95,CR_,r)*np.cos(a*48); return U(d,cskull(p),.002)
def onec(p,N,A,cv):
    r=ln(p[:,:2]); z=np.abs(p[:,2]); k=mix(rgb('E08E1E'),rgb('FFDE7C'),sm(.15,.85,.5+.35*np.abs(N[:,2])+.25*cv+.2*(fbm(p,30,2,2)-.5))); sunk=sm(CR_*.82,CR_*.78,r)*sm(.0060,.0052,z); k=mix(k,rgb('B8621A'),sunk*.62); sk=sm(.0022,.0005,cskull(p)); k=mix(k,rgb('FFF0B4'),sk*.7); q=mir(p); e=np.minimum(ell(V(1,1,1)*np.stack([q[:,0],q[:,1],z],-1),(.0165,.006,.013),(.0125,.0135,.014)),9); k=mix(k,rgb('5A2408'),sm(.001,-.002,e)*.85); return k,k*.06
CN=[Shape(one,onec)]
# ---- the crown
def crown(p):
    x,y,z=p.T; r=np.sqrt(x*x+y*y); a=np.arctan2(x,-y); u=a/(2*PI)*8; f=np.abs(np.modf(u+100.5)[0]-.5)*2; i=np.round(u)%2; tip=.200-.030*i; top=.075+(tip-.075)*np.clip(1-f*1.25,0,1)**1.35; R=.158+.16*np.clip(z,0,.3)**1.25*1.2
    d=np.maximum(np.maximum(np.abs(r-R)-.0095,-z),(z-top)*.62); d=U(d,np.sqrt((r-.163)**2*1.0+np.maximum(np.abs(z-.012)-.006,0)**2)-.0125,.004); d=U(d,np.sqrt((r-.168)**2+(z-.068)**2)-.0095,.004); return d
def balls(p):
    d=None
    for i in range(8):
        a=i*PI/4; z=.200-.030*(i%2); R=.158+.192*z**1.25+.002; e=sph(p,(R*np.sin(a),-R*np.cos(a),z+.012),.0185 if i%2==0 else .0145); d=e if d is None else np.minimum(d,e)
    return d
GEM=[('FF2C3C','7A0416'),('3FA2FF','0B2C8C'),('38E07C','06603A'),('FFB52E','9A4204')]
def gemc(h,h2):
    a,b=rgb(h),rgb(h2)
    def c(p,N,A,cv): k=mix(b,a,sm(-.6,.6,N[:,2]*.8+N[:,0]*.3)); k=mix(k,V(1,1,1),sm(.80,.95,N[:,2]*.75-N[:,1]*.55)*.8); return k,a[None]*.30+k*0
    return c
def stone(c,r,R): return lambda p:(lambda q:np.maximum(np.max(np.stack([np.abs(q@V(np.cos(t),0,np.sin(t))) for t in np.arange(4)*PI/4],-1),-1)-r,np.maximum(np.abs(q[:,1])*.8+ln(q[:,[0,2]])*.6-r*.95,np.abs(q[:,1])-r*.62)))(loc(p,c,R))
KR=[Shape(crown,GOLD),Shape(balls,GOLD,.004),Shape(lambda p:np.maximum(ell(p,(0,0,.065),(.150,.150,.085)),-p[:,2]+.02),C('C4182E','5E0716',11,3),0.,(0,0,.08),(.16,.16,.08))]
for i in range(8):
    a=i*PI/4+PI/8*0; R=.172; c=(R*np.sin(a),-R*np.cos(a),.040); KR.append(Shape(stone(c,.0205 if i%2==0 else .015,rot(0,0,a)),gemc(*GEM[(i//2)%3 if i%2==0 else 3]),0.,c,(.03,)*3))
def goblet(p):
    r=ln(p[:,:2]); z=p[:,2]; pr=np.interp(z,[0,.010,.022,.040,.075,.090,.105,.130,.170,.225,.250],[.074,.074,.050,.020,.015,.026,.018,.050,.078,.086,.092]).astype(np.float32); d=np.maximum(np.maximum((r-pr)*.75,-z),z-.250); return S(d,np.maximum((r-np.interp(z,[.135,.17,.225,.26],[.010,.062,.074,.082]).astype(np.float32))*.8,.135-z),.004)
GB=[Shape(goblet,GOLD),Shape(lambda p:torus(p,(0,0,.246),.089,.0075,None,2),GOLD,.003)]+[Shape(stone((.086*np.sin(a),-.086*np.cos(a),.190),.016,rot(0,0,a)),gemc(*GEM[i%3]),0.,(.086*np.sin(a),-.086*np.cos(a),.190),(.025,)*3) for i,a in enumerate(np.arange(6)*PI/3)]
# ---- a little paper lantern that hangs in the air round whoever wears the Lantern Light (0,0,0 = its middle)
def lamp(p): a=np.arctan2(p[:,1],p[:,0]); q=p*V(1,1,1.10); z=np.clip(p[:,2]/.085,-1,1); return (ln(q)-.100-.0045*np.abs(np.cos(a*6))**.6*np.sqrt(1-z*z*.9))*.85
def lampc(p,N,A,cv):
    a=np.arctan2(p[:,1],p[:,0]); rib=sm(.16,.05,np.abs(np.modf(a/(2*PI)*12+100.)[0]-.5)*2); z=p[:,2]; k=mix(rgb('FF7A2A'),rgb('E8201E'),sm(.0,.075,np.abs(z))); k=mix(k,rgb('FFC04A'),sm(.045,.0,np.abs(z+.012))*.55); u=np.modf(a/(2*PI)*3+100.)[0]-.5; e=np.abs(ln(np.stack([u*.21,z],-1))-.030); k=mix(k,rgb('FFE08A'),sm(.008,.004,e)*.9); k=k*(1-.35*rib)[:,None]; return k,k*(.85-.35*rib)[:,None]
LT=(0,0,-.112)
LM=[Shape(lamp,lampc),Shape(lambda p:np.minimum(cyl(p,(0,0,.090),.046,.012,.005),cyl(p,(0,0,-.090),.046,.012,.005)),GOLD),Shape(lambda p:torus(p,(0,0,.118),.016,.0055,None,1),GOLD,0.,(0,0,.118),(.03,.01,.03)),
 Shape(lambda p:un([cap(p,(0,0,-.10),(np.cos(a)*.022,np.sin(a)*.022,-.215),.010,.0085) for a in PI*np.arange(6)/3]+[cap(p,(0,0,-.10),(0,0,-.205),.014,.020)],.006),silk('C81624','FFB04A',(0,0,-.10),.12),0.,(0,0,-.16),(.045,.045,.075))]
Q={'Purse':P(LS+BD,(-.46,-.46,-.42),(.46,.29,.27),.0062,3600,1.2,.02,LS+BD),'PurseCord':P(CD,(-.18,-.30,-.10),(.18,.13,.21),.0046,900,.8,.012),
 'Coin':P(CN,(-.10,-.10,-.022),(.10,.10,.022),.0016,60,4.2,.006),'Crown':P(KR,(-.23,-.23,-.02),(.23,.23,.25),.0036,1300,1.3,.012),'Lamp':P(LM,(-.13,-.13,-.25),(.13,.13,.15),.0040,300,1.1,.012),'Goblet':P(GB,(-.12,-.12,-.02),(.12,.12,.28),.0036,460,1.0,.010)}
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); q={k:dict(v) for k,v in Q.items()}
    if T<=512:
        for v in q.values(): v['h']*=1.2
    v=q['Purse']; v['low']=with_locks(v['locks'],v['lo'],v['hi'],v['h'],v['tris']); v['round']=True; q['Coin']['low']=cmesh_((0,0,0),CR_*1.01,.0105,24,2); q['Coin']['round']=True
    q['Lamp']['low']=lathe_mesh([(0,-.228),(.034,-.216),(.017,-.125),(.046,-.103),(.046,-.080),(.080,-.058),(.1045,-.022),(.1045,.022),(.080,.058),(.046,.080),(.046,.103),(.020,.106),(0,.136)],12); q['Lamp']['round']=True
    lo,files=finish(q,T,'prizes' if T>512 else 'prizest','out',None,.8)
    if T>512: webp(files,'out/prizes',sz=(2048,1024,512)); export(list(lo.values()),'out/prizes.glb')
    lo['Crown'].location=(.62,0,-.25); lo['Goblet'].location=(.95,0,-.25); lo['Lamp'].location=(1.32,0,.05); lo['Lamp'].scale=(1.5,)*3; lo['Coin'].location=(.62,-.2,.18); lo['Coin'].rotation_euler=(1.3,0,0); lo['Coin'].scale=(1.5,)*3
    shot('/tmp/cos/u_a.png',(.35,0,-.08),2.6,-8,14,(1300,760),60,16); shot('/tmp/cos/u_b.png',(.95,0,-.05),1.5,10,12,(900,760),60,16)
