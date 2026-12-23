"""Lantern Night's prizes to wear. Lion Dance: a white lion's head for a hood, its jaw, a fringed shawl and a tail down the back. Jade Dragon: two carved dragon heads on the shoulders, a scaled collar and a finned dragon's back. And the little paper dragon that circles its owner.
Front -y, z up, metres. HHead, HJaw: 0,0,0 = the lion's neck, over the hero's brow. HShawl, HTrain, JPads, JTrain: 0,0,0 = the chest bone (head radius .48, its chin .12 up)."""
from foes2 import *
import dance as D, build
from dance import hd,jw,scl,FL
# ---- white lion: plum face, gold and white fur, pink pompoms (the ones you fight are orange)
GLD=fur('FFD25A','C98A1E',26,5); PLUM=C('7A2C74','43123F',7,3); PNK=C('FF7FB4','C8427C',7,2); SNOW=fur('FFFFFA','D9D2E6',34,2)
def hh(p):
    d=U(lh(p),ell(p,(0,.14,.22),(.475,.40,.41)),.06); return S(d,ell(p,(0,.06,-.10),(.40,.52,.32)),.04)
def hh_c(p,N,A,cv):
    q=mir(p); k=mix(rgb('4A1648'),rgb('93388A'),sm(-.1,.45,p[:,2]+.2*fbm(p,4,2))); r=ln((q-V(.25,-.52,.52))[:,[0,2]]); k=mix(k,rgb('FFF8EC'),sm(.23,.20,r)); k=mix(k,rgb('FFC94A'),sm(.022,.012,abs(r-.225)))
    s=np.abs(np.sin(p[:,1]*17+np.abs(p[:,0])*8)); k=mix(k,rgb('FFC94A'),sm(.88,.96,s)*sm(-.40,-.30,p[:,1])*sm(.20,.35,p[:,2])); 
    b=sm(.02,.08,p[:,1]); az=np.arctan2(p[:,0],p[:,2]-.10); st=np.abs(np.modf(az/.52+20.5)[0]-.5); kb=mix(rgb('8A3482'),rgb('5A2058'),sm(.3,.7,fbm(p,7,3))); kb=mix(kb,rgb('FFC94A'),sm(.075,.045,st)); w=np.modf(p[:,1]/.13+8)[0]; kb=mix(kb,rgb('FFE9F4'),sm(.10,.07,ln(np.stack([(st-.5)*1.0,(w-.5)*.35],-1)))); k=mix(k,kb,b)
    return mix(k,rgb('2A0A2A'),sm(.10,.03,p[:,2])*(1-b)),G0(p)
def heyl(p,N,A,cv): r=ln((mir(p)-V(.255,-.62,.55))[:,[0,2]]); k=mix(rgb('1A0E1E'),rgb('FFFFFF'),sm(.050,.060,r)); k=mix(k,rgb('FFFFFF'),sm(.022,.014,ln((mir(p)-V(.235,-.66,.58))[:,[0,2]]))); k=mix(k,rgb('FF7FB4'),sm(.014,.004,abs(r-.075))); return k,k*.4
HHEAD=[Shape(hh,hh_c),Shape(lambda p:sph(mir(p),(.255,-.515,.54),.130),heyl,0.,(0,-.52,.54),(.40,.14,.14)),
 Shape(lteeth,IV,0.,(0,-.65,.06),(.32,.12,.11)),Shape(lambda p:ell(p,(0,-.76,.36),(.10,.075,.07)),PNK),
 Shape(lambda p:rufs(p,13,.50,.32,-.18,.115),SNOW,.02,(0,-.18,.32),(.66,.12,.56)), Shape(lambda p:rufs(p,12,.49,.29,.02,.12,.8,-.40,1.40),GLD,.02,(0,.02,.30),(.64,.13,.56)), Shape(lambda p:un([ell(p,(np.sin(a)*.47,.13+np.cos(a)*.36,-.055),(.085,.080,.095)) for a in PI*np.linspace(-.62,.62,13)],.02),SNOW,.02,(0,.30,-.05),(.58,.36,.12)),
 Shape(lambda p:un([ell(p,(0,.10+.115*i,.655-.02*i*i-.012*i),(.070,.080,.085)) for i in range(5)],.02),SNOW,.02,(0,.33,.50),(.10,.36,.28)),
 Shape(lambda p:un([ell(p,(x,-.735+.5*x*x,.215+.02*np.cos(x*30)),(.058,.045,.048)) for x in np.linspace(-.33,.33,9)],.015),SNOW,.01,(0,-.70,.22),(.42,.14,.08)),
 Shape(lambda p:un([ell(mir(p),(.10+.075*i,-.57+.03*i,.695+.03*np.sin(i*.9)),(.056,.05,.045)) for i in range(5)],.02),GLD,.01,(0,-.52,.70),(.48,.14,.09)),
 Shape(lambda p:cyl(p,(0,-.475,.72),.105,.020,.01,rot(-.55,0,0),1),lambda p,N,A,cv:(lambda k:(k,k*.35))(mix(rgb('F4FBFF'),rgb('B9A6E8'),sm(-.09,.10,p[:,0]+p[:,2]-.72))),0.,(0,-.475,.72),(.12,.08,.12)),
 Shape(lambda p:torus(p,(0,-.482,.722),.112,.024,rot(-.55,0,0)),GOLD,0.,(0,-.48,.72),(.15,.10,.15)), horn([(0,-.22,.66),(0,-.20,.88),(0,-.02,1.06)],.090,.018,GOLD,.02,7,False),
 Shape(lambda p:un([sph(mir(p),(.20,-.40,.98),.078),sph(mir(p),(.40,-.30,.90),.068)]),PNK,0.,(0,-.35,.94),(.50,.14,.13)), Shape(lambda p:un([cap(mir(p),(.16,-.32,.62),(.20,-.40,.98),.012),cap(mir(p),(.34,-.24,.56),(.40,-.30,.90),.012)]),GOLD,0.,(0,-.32,.78),(.42,.12,.24)),
 Shape(lambda p:ell(mir(p),(.54,-.10,.62),(.17,.055,.11),rot(0,.55,.2)),SNOW,.01,(0,-.1,.64),(.74,.13,.22)), Shape(lambda p:ell(mir(p),(.55,-.150,.62),(.11,.03,.065),rot(0,.55,.2)),PNK,0.,(0,-.15,.64),(.70,.08,.15))]
HJAW=[Shape(ljw,lambda p,N,A,cv:(mix(rgb('93388A'),rgb('5A1A3A'),sm(-.02,.02,p[:,2])*sm(.95,.80,ln((p-V(0,-.40,0))[:,[0,1]]/V(.35,.34)))),G0(p))),
 Shape(lambda p:un([box(mir(p),(x,-.70+.55*x*x,.045),(.034,.022,.036),.012) for x in (.036,.108,.180)]),IV,0.,(0,-.65,.045),(.24,.10,.06)),
 Shape(lambda p:un([ell(p,(np.cos(a)*.35,-.38-np.sin(a)*.34,-.04),(.075,.075,.06)) for a in PI*np.linspace(-.12,1.12,13)],.015),SNOW,.01),
 Shape(lambda p:un([ell(p,(x,-.68,-.15-.05*np.cos(x*9)),(.055,.06,.115)) for x in (-.16,-.08,0,.08,.16)],.02),GLD,.01,(0,-.68,-.18),(.24,.10,.16))]
# ---- cloth round the shoulders: cone shells (r out, z up) under one another, open at the front
def cone(p,r0,z0,r1,z1,t=.022,sy=.86,gap=.42,sc=0.,n=0):
    r=np.sqrt(p[:,0]**2+(p[:,1]/sy)**2); a=np.abs(np.arctan2(p[:,0],-p[:,1])); q=np.stack([r,p[:,2]],-1); A_=V(r0,z0); B_=V(r1,z1); ab=B_-A_; L=1.+(sc*np.abs(np.cos(a*n)) if n else 0.); s=np.clip(((q-A_)@ab)/(ab@ab),0,L)
    d=ln(q-A_-s[:,None]*ab)-t; return np.maximum(d*.86,(gap-a)*np.maximum(r,.1))
def edge(n,r,z,s,sy=.86,g=.46,fl=.8): return lambda p:un([ell(p,(np.sin(a)*r,-np.cos(a)*r*sy,z),(s,s*.9,s*fl)) for a in np.concatenate([np.linspace(g,PI,n),-np.linspace(g,PI,n)[:-1]])],.015)
def clo(a_,b_,c_,f=9,z0=.0):
    a,b,c=rgb(a_),rgb(b_),rgb(c_)
    def k_(p,N,A,cv):
        th=np.arctan2(p[:,0],-p[:,1]); u=th*f/PI*1.; row=np.floor((p[:,2]+2)/.075); x=(np.modf(u+.5*(row%2)+50)[0]-.5)*.12; y=(p[:,2]+2)-row*.075; e=np.sqrt(x**2+y**2); k=mix(a,b,sm(.0,.07,e)); k=mix(k,c,.9*sm(.012,.006,np.abs(e-.052))); return k*(.88+.24*fbm(p,16,3,2))[:,None],G0(p)
    return k_
CLP=clo('8E3486','4A1648','FFC94A')
SHAWL=[Shape(lambda p:cone(p,.40,.03,.60,-.17),CLP),Shape(edge(12,.60,-.185,.072),SNOW,.01),
 Shape(lambda p:cone(p,.30,.11,.52,-.03),CLP),Shape(edge(11,.525,-.045,.068),GLD,.01),
 Shape(lambda p:cone(p,.20,.17,.42,.075),CLP),Shape(edge(10,.42,.065,.074),SNOW,.01),
 Shape(lambda p:un([sph(mir(p),(.27,-.42,-.06),.075),sph(mir(p),(.34,-.44,-.22),.062)]),PNK,0.,(0,-.43,-.14),(.44,.10,.18)),
 Shape(lambda p:torus(p,(0,-.36,.05),.085,.022,None,1) if 0 else ln(np.stack([np.sqrt(p[:,0]**2+(p[:,2]-.0)**2)-.085,p[:,1]+.345],-1))-.024,GOLD,0.,(0,-.345,.0),(.12,.04,.12)),
 Shape(lambda p:sph(p,(0,-.35,.0),.070),C('FFB4D2','E0588E',6,2,.15),0.,(0,-.35,0),(.08,.08,.08)),
 Shape(lambda p:un([cap(mir(p),(.08,-.35,.01),(.27,-.41,-.02),.016)]),GOLD,0.,(0,-.38,0),(.30,.05,.05))]
def strip(pts,ws,t):     # a cloth strip down the back: a run of (y,z) points with half widths
    P_=np.array(curve([(0,y,z) for y,z in pts],7),np.float32); m=len(P_); W_=np.interp(np.linspace(0,1,m),np.linspace(0,1,len(ws)),ws)
    def f(p):
        d=None
        for i in range(m-1):
            a,b=P_[i],P_[i+1]; ab=b-a; q=p.copy(); q[:,0]=0; s=np.clip(((q-a)@ab)/(ab@ab),0,1); o=ln(q-a-s[:,None]*ab); w=W_[i]+(W_[i+1]-W_[i])*s; e=np.maximum(np.abs(p[:,0])-w,0); x=np.sqrt(o*o+e*e)-t; d=x if d is None else np.minimum(d,x)
        return d
    return f,P_,W_
def along(P_,p):         # how far down the strip, 0..1
    d=np.stack([ln((p-q)[:,1:]) for q in P_],-1); return d.argmin(-1)/(len(P_)-1.)
TP=[(.30,.05),(.47,-.12),(.55,-.36),(.60,-.60),(.70,-.80)]; tf,tP,tW=strip(TP,[.20,.25,.27,.24,.15],.026)
def tr_c(p,N,A,cv):
    v=p[:,2]; s=np.modf((v+.05*np.abs(p[:,0])/.2+3)/.20)[0]; k=mix(rgb('8E3486'),rgb('4A1648'),sm(.0,.5,fbm(p,7,3))); k=mix(k,rgb('FFC94A'),sm(.36,.40,s)*sm(.62,.58,s)); k=mix(k,rgb('FFF6E6'),sm(.10,.06,np.abs(s-.49))); d=ln(np.stack([np.modf(p[:,0]/.12+9.5)[0]-.5,np.modf((v+3)/.20)[0]-.0],-1)*V(1,1.6)); return mix(k,rgb('FFC94A'),sm(.17,.13,d)*.9),G0(p)
def side_puffs(P_,W_,s,e=2): return lambda p:un([ell(mir(p),(W_[i]+.01,P_[i][1],P_[i][2]),(s,s*.8,s*1.15)) for i in range(2,len(P_),e)],.015)
TRAIN=[Shape(tf,tr_c),Shape(side_puffs(tP,tW,.062),SNOW,.01),Shape(lambda p:un([ell(p,(0,q[1]+.03,q[2]),(.045,.045,.05)) for q in tP[3:-3:2]],.02),GLD,.01),
 flame([(0,.68,-.76),(0,.84,-.93),(0,1.04,-.86),(0,1.12,-.62)],.10,.07,SNOW,.03,8,False)]
for i,(x,L,c) in enumerate([(-.13,.9,GLD),(.13,.9,GLD),(-.22,.72,SNOW),(.22,.72,SNOW),(0,1.12,GLD)]): TRAIN.append(flame([(x*.3,.70,-.78),(x*.9,.70+.24*L,-.94),(x*1.4,.70+.46*L,-.84),(x*1.3,.70+.50*L,-.84+.34*L)],.062,.045,c,.012,7,False,(1,0,0)))
# ---- Jade Dragon
JAD=lambda s=1.: C('3FD9A0','0B6B4E',6,s,.05)
def jade(p,N,A,cv): k=mix(rgb('0A5B44'),rgb('46E0A6'),sm(-.4,.8,N[:,2]-.3*N[:,1]+.8*(fbm(p,9,4)-.5))); k=mix(k,rgb('C9FFE6'),.8*sm(.55,.95,cv)); return k,k*.10
JR=rot(-.10,0,.62); JK=.40; JC=(.50,-.10,.10)
def jl(f): return lambda p:f(((mir(p)-V(*JC))@JR)/JK)*JK
def jp(f): return lambda p,N,A,cv:f(((mir(p)-V(*JC))@JR)/JK,N,A,cv)
def jt(a,b=None): return lambda pts:[tuple(V(*JC)+JR@(V(*q)*JK)) for q in pts]
JT=jt(0)
def jey(p,N,A,cv): r=ln((p-V(.29,-.40,.37))[:,[0,2]]); k=mix(rgb('FF9A1E'),rgb('FFE9A0'),sm(.06,.10,r)); k=mix(k,rgb('1A0A04'),sm(.040,.030,r)); return k,k*.8
JBOX=((0,-.15,.12),(.86,.42,.40))
def jhd(p): return U(hd(p),ell(p,(0,.26,.10),(.36,.34,.32)),.08)
SCJ=clo('3FD9A0','0B6B4E','FFD06A',10)
PADS=[Shape(jl(jhd),jade,0.,*JBOX),Shape(jl(jw),jade,0.,*JBOX),Shape(jl(lambda p:un([cap(mir(p),(.17,-.76,-.10),(.19,-.82,-.27),.055,.012),cap(mir(p),(.215,-.56,-.10),(.225,-.56,-.20),.045,.012),cap(mir(p),(.215,-.36,-.10),(.225,-.36,-.20),.045,.012)])),GOLD,0.,*JBOX),
 Shape(jl(lambda p:sph(mir(p),(.285,-.315,.355),.125)),jp(jey),0.,*JBOX), Shape(jl(lambda p:un([ell(mir(p),(.20,-.38,.47),(.16,.10,.055),rot(0,-.3,-.5))])),GOLD,0.,*JBOX)]
for sx in (1,-1):
    PADS+=[horn(JT([(sx*.17,.06,.40),(sx*.27,.34,.70),(sx*.24,.74,.86),(sx*.40,1.02,1.10)]),.034,.009,GOLD,.01,6), horn(JT([(sx*.36,-.02,.0),(sx*.62,.10,.02),(sx*.78,.36,.16)]),.036,.008,C('2FC492','0B6B4E',8,2,.05),.01,5)]
for i,(x,z,L) in enumerate([(0,.42,.62),(.26,.28,.58),(-.26,.28,.58),(.36,.02,.52),(-.36,.02,.52)]):
    q=JT([(x,.26,z),(x*1.2,.52,z+.16),(x*1.4,.52+L*.6,z+.10)]); PADS.append(flame(q,.050,.018,silk('0E8A66','D8FFB0',q[0],.30,i*2.,.25),.01,5,True,tuple(JR@V(0,0,1)) if abs(x)>.3 else tuple(JR@V(1,0,0))))
PADS+=[Shape(lambda p:cone(p,.20,.17,.46,.02,.026),SCJ),Shape(lambda p:un([ln(np.stack([np.sqrt(p[:,0]**2+(p[:,1]/.86)**2)-.465,p[:,2]-.012],-1))-.024+0*p[:,0]]) if 1 else 0,GOLD,.0),
 Shape(lambda p:sph(p,(0,-.40,.0),.085),C('FFF6C8','FFC24A',6,2,.7),0.,(0,-.40,0),(.1,.1,.1)),Shape(lambda p:ln(np.stack([np.sqrt(p[:,0]**2+(p[:,2])**2)-.10,p[:,1]+.385],-1))-.026,GOLD,0.,(0,-.385,0),(.13,.05,.13))]
JTP=[(.30,.06),(.47,-.10),(.56,-.34),(.62,-.58),(.74,-.80)]; jf,jP,jW=strip(JTP,[.19,.25,.24,.17,.05],.034)
def jt_c(p,N,A,cv):
    row=np.floor((p[:,2]+3)/.085); x=(np.modf(p[:,0]/.11+.5*(row%2)+50)[0]-.5)*.11; y=(p[:,2]+3)-row*.085; e=np.sqrt(x**2+y**2); k=mix(rgb('1FB47C'),rgb('07432F'),sm(.0,.07,e)); k=mix(k,rgb('FFC24A'),.95*sm(.012,.005,np.abs(e-.055))); return k*(.88+.24*fbm(p,16,3,2))[:,None],k*.06
JTRAIN=[Shape(jf,jt_c),Shape(lambda p:un([cap(mir(p),(jW[i]+.01,jP[i][1],jP[i][2]),(jW[i+1]+.01,jP[i+1][1],jP[i+1][2]),.024) for i in range(len(jP)-1)]),GOLD,0.)]
for i,k in enumerate(range(3,len(jP)-3,4)): 
    q=jP[k]; h=.26-.025*i; JTRAIN.append(flame([(0,q[1]+.01,q[2]-.03),(0,q[1]+h*.55,q[2]+.04),(0,q[1]+h*.9,q[2]+.17)],.095-.008*i,.016,metal('FFD66A','B8741E'),.01,5,False,(0,.3,1)))
JTRAIN+=[flame([(0,.72,-.76),(0,.88,-.92),(0,1.08,-.84),(0,1.16,-.58)],.13,.030,silk('0E8A66','D8FFB0',(0,.72,-.76),.55,2.,.3),.02,7,False)]
# ---- the paper dragon, off its poles
AHOOP=[Shape(D.drum,scl),Shape(D.hoops,GOLD,0.)]+[s for s in D.SEG[4:6]]
ATAIL=[D.TAIL[0],D.TAIL[1]]+D.TAIL[3:]
W=dict(edge=.012,edge_k=.28,aow=.85)
def P(comps,lo,hi,h,tris,res=1.,cage=.03):
    f,c=model(comps); return dict(f=f,col=c,lo=lo,hi=hi,h=h,tris=tris,res=res,cage=cage,**W)
Q={'HHead':P(HHEAD,(-.80,-.92,-.30),(.80,.56,1.14),.0125,2600,1.1),'HJaw':P(HJAW,(-.50,-.86,-.36),(.50,.06,.12),.0105,600,.8),'HShawl':P(SHAWL,(-.74,-.62,-.32),(.74,.66,.26),.0115,2200,1.),'HTrain':P(TRAIN,(-.40,.20,-1.10),(.40,1.34,.16),.0115,1100,.9),
 'JPads':P(PADS,(-.96,-.64,-.20),(.96,.64,.66),.0095,3000,1.1,.02),'JTrain':P(JTRAIN,(-.36,.20,-1.10),(.36,1.34,.16),.0105,1100,.9,.02),
 'AHead':P(D.HEAD,(-1.02,-1.08,-.84),(1.02,1.12,1.18),.0175,1300,.7),'AHoop':P(AHOOP,(-.50,-.52,-.46),(.50,.62,.90),.0155,420,.6),'ATail':P(ATAIL,(-.66,-.52,-.40),(.66,1.32,.62),.0165,420,.55)}
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); lo,files=finish(Q,T,'looks' if T>400 else 'lookst','out',None,.8)
    if T>400: export(list(lo.values()),'out/looks.glb')
    for n,x in dict(HHead=(0,0,1.60),HJaw=(0,-.1,1.24),HShawl=(0,0,.973),HTrain=(0,0,.973),JPads=(2.4,0,.973),JTrain=(2.4,0,.973),AHead=(4.5,0,.9),AHoop=(6.0,0,.9),ATail=(7.0,0,.9)).items(): lo[n].location=x
    shot('/tmp/l1.png',(3.2,0,1.2),8.8,12,30,(1700,620),50,10); shot('/tmp/l2.png',(1.4,0,1.2),4.6,35,205,(1300,800),50,10)
