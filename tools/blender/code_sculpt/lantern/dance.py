"""Lantern Night's Dragon Dance: a paper dragon on poles, lit from inside. Head, one hoop of its body with its pole, tail. Front -y, z up, metres. 0,0,0 = the middle of the body.
Jade, white and gold paper, so nobody takes it for the red bone dragon."""
from comps import *
import sys, build
_ao=build.ao; _cur=[None]; _grad=build.grad
def alone(): build.paint.__globals__['ao']=lambda fs,P,N,ds=(.02,.05,.1,.18,.3):_ao([_cur[0]],P,N,ds)
def _g(f,P,e=.003): _cur[0]=f; return _grad(f,P,e)
build.paint.__globals__['grad']=_g
FL=lambda o,L,s=1.: silk('0E7C74','F6F2C8',o,L,s,.35)
FR=lambda o,L,s=1.: silk('E0552A','FFE27A',o,L,s,.35)
BAMB=C('D8B25A','8E6428',6,3,0.,(3,3,.6))
def paper(a,b,c,lit=.55,o=(0,0,0),R=.5):
    """thin paper over split bamboo, a candle inside: brightest in the middle, ribs dark"""
    A_,B_,C_=rgb(a),rgb(b),rgb(c)
    def f(p,N,A,cv):
        r=ln(p-V(*o))/R; k=mix(A_,B_,sm(.25,1.05,r)); k=mix(k,C_,.55*sm(.62,.75,fbm(p,13,5,2))); k=k*(.90+.2*fbm(p,24,2,2))[:,None]; return k,k*lit*(.55+.45*sm(1.2,.2,r))[:,None]
    return f
def scl(p,N,A,cv):    # the hoops' skin: overlapping paper scales, jade to white, gold edged
    a=np.arctan2(p[:,0],p[:,2]); v=np.abs(a)*.42; row=np.floor((p[:,1]+2)/.10); u=v/.125+.5*(row%2); cx=(u-np.floor(u)-.5)*.125; cy=(p[:,1]+2)-row*.10; e=np.sqrt(cx**2+cy**2)
    k=mix(rgb('2FC4AE'),rgb('0C6E70'),sm(.0,.07,e)); k=mix(k,rgb('F4F7E4'),sm(2.0,2.5,np.abs(a))); k=mix(k,rgb('FFD86A'),.85*sm(.013,.006,np.abs(e-.060))); k=mix(k,rgb('FFD86A'),sm(.40,.415,np.abs(p[:,1]))); r_=np.sqrt(p[:,0]**2+p[:,2]**2); en=sm(.428,.434,np.abs(p[:,1]))*sm(.34,.32,r_); k=mix(k,mix(rgb('E8843A'),rgb('5A1E1A'),sm(.05,.32,r_)),en)
    return k,k*(.42+.35*sm(1.2,2.6,np.abs(a)))[:,None]
def hd(p):
    q=mir(p); d=U(ell(q,(0,.05,.10),(.42,.40,.34)),ell(q,(0,-.40,-.02),(.30,.36,.20)),.10); d=U(d,ell(q,(.13,-.70,.07),(.13,.13,.12)),.05); d=U(d,ell(q,(.27,-.20,.33),(.15,.17,.14)),.05)
    d=S(d,box(p,(0,-.50,-.17),(.21,.40,.07),.05),.04); a=np.arctan2(p[:,0],p[:,2]); return d+.008*np.cos(a*22)*sm(-.4,.1,p[:,1])
def jw(p): return U(ell(p,(0,-.36,-.34),(.25,.36,.07)),ell(p,(0,-.62,-.31),(.17,.12,.07)),.04)
def eyeb(p,N,A,cv):
    q=mir(p); r=ln((q-V(.29,-.40,.37))[:,[0,2]]); k=mix(rgb('17120E'),rgb('FFFDF0'),sm(.045,.055,r)); k=mix(k,rgb('E0552A'),sm(.012,.004,abs(r-.075))); return k,k*.8
def tee(p):
    q=mir(p); d=[cap(q,(.17,-.76,-.10),(.19,-.80,-.25),.045,.006)]+[cap(q,(.215-.0*i,y,-.10),(.225,y,-.185),.036,.008) for i,y in enumerate((-.62,-.50,-.38,-.26))]+[cap(q,(.05,-.80,-.09),(.05,-.82,-.17),.032,.008)]; return un(d)
HEAD=[Shape(hd,paper('EFFFF0','28B49E','0C7A74',.5,(0,-.2,.1),.62)),
 Shape(jw,paper('FFF3D0','E8603A','C03A20',.45,(0,-.4,-.33),.4)),
 Shape(tee,C('FFFDF2','F0DDB0',9,2,.35),0.,(0,-.52,-.16),(.28,.36,.12)),
 Shape(lambda p:sph(mir(p),(.285,-.315,.355),.115),eyeb,0.,(0,-.33,.36),(.42,.13,.14)),
 flame([(.18,-.46,.47),(.32,-.34,.55),(.46,-.14,.56),(.56,.10,.70)],.085,.030,FR((.18,-.46,.47),.75,3.),.0,7,True,(.2,.1,1)),
 Shape(lambda p:torus(mir(p),(.13,-.80,.10),.055,.022),GOLD,0.,(0,-.80,.10),(.24,.04,.09)),
 Shape(lambda p:sph(p,(0,-.34,.46),.085),C('FFF2B0','FFB03A',6,2,.9),0.,(0,-.34,.46),(.09,.09,.09)),
 Shape(lambda p:un([sph(p,(np.cos(a)*.125,-.345,.46+np.sin(a)*.125),.036) for a in np.arange(9)*2*PI/9]),C('F07A3A','C0401C',8,2,.4),0.,(0,-.345,.46),(.17,.05,.17)),
 horn([(.17,.06,.42),(.24,.30,.66),(.22,.62,.84),(.34,.84,1.08)],.060,.020,GOLD,.02), horn([(.23,.44,.75),(.38,.50,.90),(.46,.44,1.06)],.036,.010,GOLD,.01),
 horn([(.10,-.80,.02),(.40,-.96,.02),(.66,-.72,.10),(.74,-.40,.34),(.94,-.22,.38)],.024,.010,GOLD,.01,8),
 flame([(0,-.66,-.36),(0,-.78,-.54),(0,-.62,-.76)],.10,.030,FL((0,-.66,-.36),.42,2.),.0,6), flame([(.15,-.52,-.38),(.18,-.56,-.56),(.16,-.42,-.70)],.075,.026,FL((.15,-.52,-.38),.36,4.),.0,6,True)]
_r=np.random.RandomState(9)
for ring,(n,R0,R1,y0,L,w) in enumerate([(9,.34,.66,.10,.42,.13),(8,.28,.46,.28,.62,.12)]):
    for i in range(n):
        a=PI*(-.24+1.48*(i+.5*(ring%2)+.1)/(n-.4)); c,s=np.cos(a),np.sin(a); j=_r.uniform(-.04,.04,2); o=(c*R0,y0,.08+s*R0*.85)
        HEAD.append(flame([o,(c*(R0+R1)/2*1.06+j[0],y0+L*.42,.08+s*(R0+R1)/2),(c*R1,y0+L*.75,.12+s*R1+j[1]),(c*R1*.9,y0+L*1.05,.24+s*R1)],w,.028,(FL if (i+ring)%2 else FR)(o,L*1.15,i+ring*7.),.0,6,False,(-s,0,c)))
# ---- a hoop: a ribbed paper drum, silk flames down its back, a fringe, and the pole it dances on
def drum(p): 
    y=p[:,1]; r=np.sqrt((p[:,0]/.37)**2+(p[:,2]/.36)**2); R=1.-.10*np.abs(np.cos(y*PI/.29))**3*0+.07*np.abs(np.cos(y*PI/.29)); return np.maximum((r-R)*.34,np.abs(y)-.435)*.85
def hoops(p): return un([torus(p,(0,y,0),.385,.024) for y in (-.435,-.145,.145,.435)])
def crk(p):          # a string of firecrackers under it on each side
    q=mir(p); d=[]
    for i in range(6): z=-.34-.085*i; s=1 if i%2 else -1; d.append(cap(q,(.24+.012*s,-.02,z),(.24+.075*s,.0,z-.075),.030))
    return un(d)
def crk_c(p,N,A,cv): k=mix(rgb('B3161A'),rgb('F0402A'),sm(.3,.7,fbm(p,12,3))); k=mix(k,rgb('FFD86A'),sm(.012,.006,np.abs(np.modf((p[:,2]+3.0)/.085)[0]-.5)*.085)); return k,k*.12
SEG=[Shape(drum,scl),Shape(hoops,GOLD,0.),Shape(crk,crk_c,0.,(0,0,-.60),(.36,.06,.32)),
 Shape(lambda p:un([cap(p,(0,.0,-.34),(0,.0,-1.32),.026),sph(p,(0,0,-1.33),.045),cap(p,(-.26,0,-.36),(.26,0,-.36),.022)]),BAMB,0.,(0,0,-.84),(.30,.05,.56)),
 flame([(0,-.30,.36),(0,-.16,.62),(0,.12,.80)],.16,.030,FR((0,-.30,.36),.62,2.),.0,7,False,(0,1,.3)), flame([(0,.04,.36),(0,.18,.58),(0,.46,.72)],.14,.030,FL((0,.04,.36),.55,6.),.0,7,False,(0,1,.3))]
for i in range(4): x=(-.30+.20*i); SEG.append(flame([(.355,x,-.10),(.44,x+.03,-.26),(.40,x+.06,-.44)],.085,.022,(FL if i%2 else FR)((.355,x,-.10),.36,i*3.),.0,5,True,(0,1,0)))
TAIL=[Shape(lambda p:ell(p,(0,-.06,0),(.27,.40,.26))-.008*np.cos(np.arctan2(p[:,0],p[:,2])*14),scl),Shape(lambda p:un([torus(p,(0,-.32,0),.20,.024),torus(p,(0,.22,0),.17,.024)]),GOLD),
 Shape(lambda p:un([cap(p,(0,-.05,-.22),(0,-.05,-1.32),.026),sph(p,(0,-.05,-1.33),.045)]),BAMB,0.,(0,-.05,-.78),(.06,.06,.62))]
for i,(x,z,L,w) in enumerate([(0,.10,1.00,.17),(.24,.05,.84,.14),(-.24,.05,.84,.14),(.40,-.04,.60,.11),(-.40,-.04,.60,.11),(0,-.12,.62,.11)]):
    o=(x*.2,.22,z*.5); TAIL.append(flame([o,(x*.8,.26+L*.33,z+.05),(x*1.2,.22+L*.7,z*1.2+.16),(x,.22+L,z*1.2+.34*(z>0)+.05)],w,.026,(FL if i%2 else FR)(o,L,i*3.),.0,7,False,(1,-.3*np.sign(x),0)))
W=dict(edge=.012,edge_k=.22,aow=.6)
def P(comps,lo,hi,h,tris,res=1.,cage=.03):
    f,c=model(comps); return dict(f=f,col=c,lo=lo,hi=hi,h=h,tris=tris,res=res,cage=cage,**W)
Q={'PHead':P(HEAD,(-1.02,-1.08,-.84),(1.02,1.12,1.18),.0155,3200,1.),'PHoop':P(SEG,(-.50,-.52,-1.40),(.50,.62,.90),.0135,1500,1.),'PTail':P(TAIL,(-.66,-.52,-1.40),(.66,1.32,.62),.0145,1000,.8)}
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); lo,files=finish(Q,T,'dance' if T>400 else 'dancet','out',None,.7)
    if T>400: export(list(lo.values()),'out/dance.glb')
    for n,x in dict(PHead=(0,0,0),PHoop=(1.9,0,0),PTail=(3.4,0,0)).items(): lo[n].location=x
    shot('/tmp/pd.png',(1.6,0,-.1),6.6,14,40,(1500,800),50,10)
