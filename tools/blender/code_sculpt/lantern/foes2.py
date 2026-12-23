"""Lantern Night's two skeletons. The Lion Dancer: a dance lion's head, jaw, cloth back, and one bone leg in fur (worn four times). The Rocketeer's kit: hat, a frame of rockets for its back, a lit fuse stick.
Front -y, z up, metres."""
from comps import *
import sys, build
_ao=build.ao; _cur=[None]; _grad=build.grad
def alone(): build.paint.__globals__['ao']=lambda fs,P,N,ds=(.02,.05,.1,.18,.3):_ao([_cur[0]],P,N,ds)
def _g(f,P,e=.003): _cur[0]=f; return _grad(f,P,e)
build.paint.__globals__['grad']=_g
IV=bonec('FFF0CE','D8B988',2.)
def fur(a,b,f=30,s=1.):
    A_,B_=rgb(a),rgb(b)
    def c(p,N,A,cv): k=mix(B_,A_,sm(.25,.65,fbm(p*V(1,1,.35),f*.45,s,3))); k=k*(.80+.36*fbm(p*V(1,1,.3),f,s+3,2))[:,None]; return k,G0(p)
    return c
WHT=fur('FFFBEE','CDBFA0',34,2); YEL=fur('FFC02E','D07A12',26,5); PINK=C('FF6FA0','C03668',7,2); BLU=C('2F7FE0','174A9A',7,4)
def rufs(p,n,R,z0,y0,s,flat=.8,a0=-.35,a1=1.35): return un([ell(p,(np.cos(a)*R,y0,z0+np.sin(a)*R*flat),(s,s*.75,s)) for a in PI*(a0+(a1-a0)*np.arange(n)/(n-1))],.02)
# ---- the lion's head. 0,0,0 = the neck it turns on; the mouth is a wide square one
def lh(p):
    q=mir(p); d=U(ell(q,(0,-.20,.32),(.50,.42,.36)),ell(q,(0,-.52,.20),(.42,.26,.20)),.10); d=U(d,ell(q,(.17,-.62,.34),(.13,.10,.09)),.04); d=U(d,ell(q,(.25,-.44,.52),(.17,.15,.15)),.05)
    d=S(d,ell(p,(0,-.62,.02),(.37,.34,.13)),.03); d=S(d,ell(p,(0,.12,.10),(.38,.34,.30)),.04); return d+.006*(fbm(p,9,3,2)-.5)
def lh_c(p,N,A,cv):
    q=mir(p); k=mix(rgb('E8641C'),rgb('FFB422'),sm(-.1,.45,p[:,2]+.2*fbm(p,4,2))); r=ln((q-V(.25,-.52,.52))[:,[0,2]]); k=mix(k,rgb('FFF6DE'),sm(.23,.20,r)); k=mix(k,rgb('1F8E7C'),sm(.018,.010,abs(r-.225)))
    s=np.abs(np.sin(p[:,1]*17+np.abs(p[:,0])*8)); k=mix(k,rgb('D22A20'),sm(.90,.97,s)*sm(-.40,-.30,p[:,1])*sm(.20,.35,p[:,2])); k=mix(k,rgb('5A1210'),sm(.13,.05,p[:,2])*sm(-.95,-.7,-np.abs(p[:,0])*0-.8)); return k,G0(p)
def eyl(p,N,A,cv): r=ln((mir(p)-V(.255,-.62,.55))[:,[0,2]]); k=mix(rgb('0E0B12'),rgb('FFFFFF'),sm(.050,.060,r)); k=mix(k,rgb('FFFFFF'),sm(.022,.014,ln((mir(p)-V(.235,-.66,.58))[:,[0,2]]))); k=mix(k,rgb('FF9A2A'),sm(.014,.004,abs(r-.075))); return k,k*.45
def lteeth(p):
    q=mir(p); return un([box(q,(x,-.70+.55*x*x,.085),(.034,.022,.040),.012) for x in (.036,.108,.180)]+[cap(q,(.265,-.655,.12),(.275,-.69,-.02),.034,.008)])
LHEAD=[Shape(lh,lh_c),Shape(lambda p:sph(mir(p),(.255,-.515,.54),.130),eyl,0.,(0,-.52,.54),(.40,.14,.14)),
 Shape(lteeth,IV,0.,(0,-.65,.06),(.32,.12,.11)),Shape(lambda p:ell(p,(0,-.76,.36),(.10,.075,.07)),C('E8322A','8E1212',7,2)),
 Shape(lambda p:rufs(p,13,.50,.32,-.18,.115),WHT,.02,(0,-.18,.32),(.66,.12,.56)), Shape(lambda p:rufs(p,11,.46,.30,.02,.115),YEL,.02,(0,.02,.32),(.62,.12,.54)),
 Shape(lambda p:un([ell(p,(x,-.735+.5*x*x,.215+.02*np.cos(x*30)),(.058,.045,.048)) for x in np.linspace(-.33,.33,9)],.015),WHT,.01,(0,-.70,.22),(.42,.14,.08)),
 # brows of fur, the mirror on the forehead that scares spirits, a horn, pompoms on springs, ears
 Shape(lambda p:un([ell(mir(p),(.10+.075*i,-.57+.03*i,.695+.03*np.sin(i*.9)),(.056,.05,.045)) for i in range(5)],.02),WHT,.01,(0,-.52,.70),(.48,.14,.09)),
 Shape(lambda p:cyl(p,(0,-.475,.72),.105,.020,.01,rot(-.55,0,0),1),lambda p,N,A,cv:(lambda k:(k,k*.35))(mix(rgb('F4FBFF'),rgb('7FB8D8'),sm(-.09,.10,p[:,0]+p[:,2]-.72))),0.,(0,-.475,.72),(.12,.08,.12)),
 Shape(lambda p:torus(p,(0,-.482,.722),.112,.024,rot(-.55,0,0)),GOLD,0.,(0,-.48,.72),(.15,.10,.15)),
 horn([(0,-.22,.66),(0,-.20,.86),(0,-.05,1.02)],.085,.018,C('2FAE94','146A5E',6,3),.02,7,False),
 Shape(lambda p:un([sph(mir(p),(.20,-.40,.98),.070),sph(mir(p),(.40,-.30,.90),.060)]),PINK,0.,(0,-.35,.94),(.48,.14,.12)), Shape(lambda p:un([cap(mir(p),(.16,-.32,.62),(.20,-.40,.98),.012),cap(mir(p),(.34,-.24,.56),(.40,-.30,.90),.012)]),GOLD,0.,(0,-.32,.78),(.42,.12,.24)),
 Shape(lambda p:ell(mir(p),(.52,-.10,.60),(.15,.05,.10),rot(0,.55,.2)),YEL,.01,(0,-.1,.62),(.70,.12,.2)), Shape(lambda p:ell(mir(p),(.53,-.145,.60),(.10,.03,.06),rot(0,.55,.2)),PINK,0.,(0,-.14,.62),(.66,.08,.14)),
 flame([(0,-.60,.26),(0,-.60,.26),(0,-.61,.25)],.01,.01,WHT,.0,2)]
# ---- the jaw, hinged at 0,-.12,.06 of the head
def ljw(p): d=ell(p,(0,-.40,-.045),(.35,.34,.085)); d=S(d,ell(p,(0,-.40,.055),(.29,.27,.085)),.02); return d
LJAW=[Shape(ljw,lambda p,N,A,cv:(mix(rgb('FFB422'),rgb('B8241C'),sm(-.02,.02,p[:,2])*sm(.95,.80,ln((p-V(0,-.40,0))[:,[0,1]]/V(.35,.34)))),G0(p))),Shape(lambda p:ell(p,(0,-.44,.005),(.15,.24,.03),rot(-.12,0,0)),PINK),
 Shape(lambda p:un([box(mir(p),(x,-.70+.55*x*x,.045),(.034,.022,.036),.012) for x in (.036,.108,.180)]),IV,0.,(0,-.65,.045),(.24,.10,.06)),
 Shape(lambda p:un([ell(p,(np.cos(a)*.33,-.40-np.sin(a)*.32,-.05),(.066,.066,.055)) for a in PI*np.linspace(.02,.98,11)],.015),WHT,.01),
 Shape(lambda p:un([ell(p,(x,-.68,-.15-.05*np.cos(x*9)),(.055,.06,.115)) for x in (-.16,-.08,0,.08,.16)],.02),WHT,.01,(0,-.68,-.18),(.24,.10,.16))]
# ---- its back: striped cloth over two dancers, scalloped with fur. 0,0,0 = between the hips; 1.5 m long
def bk(p):
    y=p[:,1]; w=.36+.05*np.cos(y*2*PI/1.0); h=.30+.07*np.cos((y-.05)*2*PI/1.05); zc=.02; r=np.sqrt((p[:,0]/w)**2+((p[:,2]-zc)/h)**2); a=np.abs(np.arctan2(p[:,0],p[:,2]-zc)); lim=2.02+.10*np.cos(y*2*PI/.25)
    return np.maximum(np.maximum(np.abs((r-1.)*.30)-.028,(a-lim)*.30),np.abs(y-.02)-.76)*.75
def bk_c(p,N,A,cv):
    y=p[:,1]; a=np.abs(np.arctan2(p[:,0],p[:,2]-.02)); s=np.modf(y/.36+8+.09*np.sin(a*6))[0]; k=mix(rgb('FFB422'),rgb('E8501C'),sm(.44,.48,s)*sm(1.0,.96,s)); k=mix(k,rgb('FFF1CC'),sm(.030,.018,np.abs(s-.46))*1.); k=mix(k,rgb('1F9A86'),sm(.030,.018,np.abs(s-.98)))
    d=ln(np.stack([np.modf(y/.18+9)[0]-.5,(np.modf(a/.42+.5)[0]-.5)],-1)); k=mix(k,rgb('FFE27A'),sm(.16,.12,d)*.8); k=mix(k,rgb('C3331C'),.25*sm(.5,.8,fbm(p,6,3))); return k,G0(p)
LBACK=[Shape(bk,bk_c)]
for sx in (-1,1): LBACK.append(Shape(lambda p,sx=sx:un([ell(p,(sx*(.355+.03*np.cos((y+.0)*6.28)),y,-.145),(.050,.066,.085)) for y in np.linspace(-.70,.74,12)],.015),WHT,.01,(sx*.36,.02,-.145),(.12,.84,.12)))
LBACK+=[Shape(lambda p:un([ell(p,(0,y,.35+.05*np.cos((y-.05)*5.98)),(.055,.075,.065)) for y in np.linspace(-.62,.70,10)],.02),WHT,.01,(0,.04,.36),(.10,.84,.14)),
 flame([(0,.70,.24),(0,1.00,.44),(0,1.02,.80),(0,.80,.98)],.15,.07,fur('FFC02E','D07A12',22,8),.02,7,False),flame([(0,.98,.62),(0,.98,.84),(0,.74,1.06)],.12,.08,WHT,.02,6,False)]
# ---- one leg: 0,0,0 the hip, foot down at z -.62
LLEG=[Shape(lambda p:un([cap(p,(0,0,0),(0,-.05,-.27),.060,.045),cap(p,(0,-.05,-.27),(0,.03,-.52),.045,.036)],.02),IV,.0),
 Shape(lambda p:un([ell(p,(np.cos(a)*.075,-.02+np.sin(a)*.075,z),(.055,.055,.062)) for z in (-.10,-.18) for a in np.arange(6)*PI/3+z*9],.02),YEL,.01),Shape(lambda p:un([ell(p,(np.cos(a)*.065,.01+np.sin(a)*.065,-.44),(.050,.050,.055)) for a in np.arange(7)*2*PI/7],.02),WHT,.01),
 Shape(lambda p:U(ell(p,(0,-.045,-.575),(.090,.150,.058)),ell(p,(0,.03,-.54),(.066,.075,.07)),.03),YEL,.01),Shape(lambda p:un([cap(p,(x,-.15,-.585),(x*1.25,-.215,-.615),.024,.006) for x in (-.055,0,.055)]),IV)]
# ---- the Rocketeer: a wide straw hat with a burnt brim, a frame of rockets, a lit punk stick
def hat(p): r=np.sqrt(p[:,0]**2+p[:,1]**2); z=.30-.50*r; return np.maximum(np.abs(p[:,2]-z)*.88-.020,r-.52)-.008+.006*np.cos(r*120)*0
def hat_c(p,N,A,cv):
    r=np.sqrt(p[:,0]**2+p[:,1]**2); a=np.arctan2(p[:,1],p[:,0]); w=np.sin(r*95)*np.sin(a*30); k=mix(rgb('B07A34'),rgb('EBC873'),sm(-.5,.6,w)*.7+.3*fbm(p,9,2)); k=mix(k,rgb('C3261E'),sm(.018,.010,np.abs(r-.36))); k=mix(k,rgb('C3261E'),sm(.11,.10,r))
    b=sm(.44,.53,r+.10*fbm(p,5,7,3)); k=mix(k,rgb('2A1A14'),b*sm(.2,.9,np.sin(a*2+1.2)+.5)); return k,G0(p)
HAT=[Shape(hat,hat_c),Shape(lambda p:un([sph(p,(0,0,.315),.045)]),GOLD),Shape(lambda p:torus(p,(0,0,.045),.505,.020,None,2),C('C3261E','7A1210',7,2)),
 Shape(lambda p:un([cap(mir(p),(.30,0,.12),(.17,-.10,-.24),.014)]),C('C3261E','7A1210',7,2))]
def rk(p0,d,L,h):
    D=V(*d)/np.linalg.norm(d); a=V(*p0); b=a+D*L; c=b+D*.20; col=rgb(h)
    def bc(p,N,A,cv): t=(p-a)@D; k=mix(col*.72,col,sm(.2,.8,fbm(p,8,2))); u=np.abs(np.modf(t/.16+9)[0]-.5)*.16; k=mix(k,rgb('FFE7B0'),sm(.020,.012,u)); return k,G0(p)
    return [Shape(lambda p,a=tuple(a),b=tuple(b):cap(p,a,b,.092),bc),Shape(lambda p,a=tuple(b),b=tuple(c):cap(p,a,b,.128,.008),GOLD if h!='F2B63A' else C('D8281E','8E1212',9,2)),Shape(lambda p,a=tuple(a-D*.02),b=tuple(a-D*.13):cap(p,a,b,.030,.016),C('3A2A20','1A1210',9,2)),
            Shape(lambda p,a=tuple(a-D*.13),b=tuple(a-D*.17):cap(p,a,b,.026,.010),C('FFD070','FF7A1A',4,1,1.))]
PACK=[Shape(lambda p:un([cap(mir(p),(.27,.05,-.32),(.30,.12,.46),.028),cap(p,(-.30,.07,-.22),(.30,.07,-.22),.026),cap(p,(-.31,.10,.26),(.31,.10,.26),.026),box(p,(0,.06,.02),(.24,.022,.24),.02)]),C('7A4A28','3E2414',12,3,0.,(1,1,.3))),
 Shape(lambda p:un([torus(p,(0,.17,z),.25,.018,None,2)*1.0 for z in (-.10,.18)]),C('E8CF9A','9A7A46',14,3))]
PACK+=rk((-.20,.19,-.26),(-.10,.06,1),.50,'E03A2A')+rk((.20,.19,-.26),(.10,.06,1),.50,'2EA08A')+rk((0,.24,-.22),(0,.10,1),.58,'F2B63A')
STICK=[Shape(lambda p:un([cap(p,(0,0,-.30),(0,0,.52),.026),torus(p,(0,0,.10),.032,.014,None,2),torus(p,(0,0,-.12),.032,.014,None,2)]),C('8E1A16','4A0E0C',8,3)),Shape(lambda p:un([cap(p,(0,0,.50),(0,0,.66),.044,.036)]),C('4A3A30','1E1612',14,3)),Shape(lambda p:sph(p,(0,0,.68),.052),C('FFE08A','FF6A1A',4,1,1.)),
 flame([(.02,0,.06),(.10,.02,-.10),(.07,.02,-.30)],.05,.016,silk('C3261E','FFC24A',(.02,0,.06),.4,3.),.0,5,False,(1,0,0))]
W=dict(edge=.012,edge_k=.28,aow=.85)
def P(comps,lo,hi,h,tris,res=1.,cage=.03):
    f,c=model(comps); return dict(f=f,col=c,lo=lo,hi=hi,h=h,tris=tris,res=res,cage=cage,**W)
Q={'LHead':P(LHEAD,(-.74,-.92,-.30),(.74,.20,1.10),.0125,3000,1.),'LJaw':P(LJAW,(-.44,-.84,-.36),(.44,.0,.12),.0105,800,.9),'LBack':P(LBACK,(-.46,-.86,-.28),(.46,1.16,1.14),.0125,2200,1.),'LLeg':P(LLEG,(-.16,-.25,-.66),(.16,.16,.08),.0075,420,.8,.015),
 'RHat':P(HAT,(-.56,-.56,-.28),(.56,.56,.38),.010,700,.9,.02),'RPack':P(PACK,(-.48,-.02,-.48),(.48,.48,.72),.0105,1100,1.,.02),'RStick':P(STICK,(-.08,-.08,-.36),(.16,.08,.76),.0065,300,.7,.012)}
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); lo,files=finish(Q,T,'foes2' if T>400 else 'foes2t','out',None,.8)
    if T>400: export(list(lo.values()),'out/foes2.glb')
    lo['LHead'].location=(0,-.72,.82); lo['LJaw'].location=(0,-.84,.88); lo['LJaw'].rotation_euler=(.42,0,0); lo['LBack'].location=(0,0,.92)
    lo['LLeg'].location=(.2,-.5,.66)
    for n,x in dict(RHat=(1.7,0,1.6),RPack=(1.7,0,.7),RStick=(2.6,0,.6)).items(): lo[n].location=x
    import bpy
    for x,y in ((-.2,-.5),(.2,.5),(-.2,.5)):
        o=lo['LLeg'].copy(); bpy.context.collection.objects.link(o); o.location=(x,y,.66)
    shot('/tmp/f2.png',(1.0,0,.85),5.2,12,38,(1500,900),50,10); shot('/tmp/f2b.png',(1.0,0,.85),5.2,40,215,(1500,900),50,10)
