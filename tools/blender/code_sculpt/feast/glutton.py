"""The Glutton (Bone Feast, the one-week event): a huge skeleton who eats the fallen dead. Pieces: body (hips, waistcoat, shoulders, napkin), belly
(ribs round a glowing stew: it swells as he eats), head (skull and a crown of cutlery), jaw, two arms (a great fork, a drumstick), one leg (worn twice).
Front -y, z up, metres; each piece's 0,0,0 is the joint it turns on."""
from comps import *
import sys, build
_ao=build.ao; _cur=[None]; _grad=build.grad
def alone(): build.paint.__globals__['ao']=lambda fs,P,N,ds=(.02,.05,.1,.18,.3):_ao([_cur[0]],P,N,ds)
def _g(f,P,e=.003): _cur[0]=f; return _grad(f,P,e)
build.paint.__globals__['grad']=_g
BONE=bonec('F4E4C2','B08E62',2.); IV=bonec('FFF3D4','D8B988',5.); OLD=bonec('DEC49A','8E6C46',8.)
STEEL=metal('D4DCE8','69707E',3); WOOD=C('8A5230','4A2816',12,3,0.,(1,1,.25)); RED=rgb('8C1C2C'); RED2=rgb('54101E')
def velvet(p,N,A,cv): k=mix(RED2,RED,sm(.2,.75,fbm(p,6,3))); k=mix(k,rgb('C8405A'),.35*sm(.2,1.,cv)); k=k*(.92+.16*fbm(p,40,2,1))[:,None]; return k,G0(p)
# ---- body: 0,0,0 = the floor between his feet
def vest(p):    # a waistcoat too small for him: open in front, over the shoulders and round the back
    d=np.abs(ell(p,(0,.03,1.10),(.72,.60,.50)))-.032; a=np.abs(np.arctan2(p[:,0],-p[:,1])); r=ln(p[:,:2]); op=(1.20+.30*sm(1.45,.85,p[:,2]))-a
    d=np.maximum(d,op*np.maximum(r,.12)*.8); d=np.maximum(d,.70+.05*np.sin(a*6)-p[:,2]); return np.maximum(d,p[:,2]-1.50+.0*a)
def vest_c(p,N,A,cv):
    k,g=velvet(p,N,A,cv); a=np.abs(np.arctan2(p[:,0],-p[:,1])); e=np.minimum(np.abs(a-(1.20+.30*sm(1.45,.85,p[:,2])))*ln(p[:,:2]),np.abs(p[:,2]-(.70+.05*np.sin(a*6)))); k=mix(k,rgb('FFC94E'),sm(.060,.045,e)*sm(.004,.012,e+.01)); s=np.abs(np.modf(a/.26+9)[0]-.5); k=mix(k,k*.62,sm(.46,.5,s)*.7); return k,g
def bib(p):     # the napkin round his neck
    x,z=p[:,0],p[:,2]; u=np.clip((1.42-z)/.40,0,1); yc=-.44-.38*np.sin(u*1.5); w=.15+.24*u-.12*sm(.55,1.,u); return np.maximum(np.maximum(np.abs(p[:,1]-yc-.45*x*x-.014*np.sin(x*24+u*3))-.016,np.abs(x)-w),np.maximum(z-1.44,1.02+.30*np.abs(x)-z))*.75
def bib_c(p,N,A,cv):
    x,z=p[:,0],p[:,2]; ch=(np.modf(x/.105+20)[0]>.5).astype(np.float32); cz=(np.modf(z/.105+20)[0]>.5).astype(np.float32); k=mix(rgb('FFF7E6'),rgb('E8505A'),ch*.55+cz*.45); k=mix(k,rgb('8E3A14'),.85*sm(.60,.66,fbm(p*V(1,.2,1),5.5,9,3))); return k,G0(p)
def ribs_up(p): # three ribs a side over the waistcoat's opening, a breastbone
    q=mir(p); d=[]
    for i,z in enumerate((1.36,1.27,1.18)): d.append(tube(q,curve([(.03,-.44-.03*i,z),(.20,-.45-.03*i,z+.03),(.36,-.32-.02*i,z+.01)],5),[.042-.002*j*.4 for j in range(11)]))
    return un(d+[cap(p,(0,-.43,1.40),(0,-.53,1.08),.05,.04)],.015)
def pelv(p): q=mir(p); return un([ell(p,(0,.02,.52),(.36,.28,.15)),ell(q,(.26,-.02,.52),(.17,.21,.15)),cap(p,(0,.34,.55),(0,.48,1.20),.075,.07)],.05)
BODY=[Shape(pelv,OLD),Shape(vest,vest_c),
 Shape(lambda p:un([cap(mir(p),(0,-.02,1.42),(.66,.0,1.36),.095,.11),cap(p,(0,.10,1.30),(0,-.04,1.52),.10,.095)],.04),BONE,.01),
 Shape(lambda p:ell(mir(p),(.66,.0,1.43),(.22,.24,.15),rot(0,.35,0)),velvet,.0),Shape(lambda p:torus(mir(p),(.68,.0,1.385),.205,.034,rot(0,.35,0),2),GOLD),
 Shape(lambda p:un([sph(mir(p),(.585+.03*i,-.415+.07*i,1.18-.14*i),.046) for i in range(3)]),GOLD),
 Shape(lambda p:torus(p*V(1,1.10,1),(0,.0,.60),.475,.055,rot(-.10,0,0),2),C('5A3A20','2E1C10',10,3)),Shape(lambda p:box(p,(0,-.45,.56),(.115,.035,.09),.025),GOLD),
 Shape(bib,bib_c),Shape(lambda p:un([ell(p,(0,-.35,1.445),(.07,.05,.05)),ell(mir(p),(.13,-.33,1.46),(.09,.035,.05),rot(0,-.5,0))],.02),C('FFF7E6','D8C4A8',9,2))]
# ---- belly: 0,0,0 its middle. A glowing stew behind a cage of ribs, bones and an eye socket floating in it
BR=V(.67,.62,.52)
def stew_c(p,N,A,cv):
    f=fbm(p,5.5,4,3); v=np.abs(fbm(p,8.,12,2)-.5); h=sm(-.42,.30,-p[:,2])*.35+sm(.25,.75,f); k=mix(rgb('9A2A08'),rgb('FF8A1E'),np.clip(h,0,1)); k=mix(k,rgb('FFE27A'),sm(.055,.0,v)*.9); bub=sm(.70,.76,fbm(p,17,7,2)); k=mix(k,rgb('FFF0A8'),bub); return k,k*(.55+.45*np.clip(h,0,1))[:,None]
def cage(p):
    q=p/BR; r=ln(q); d=[]; x=np.abs(p[:,0]); a=np.arctan2(np.abs(q[:,0]),-q[:,1])
    for i,z0 in enumerate((.33,.125,-.09,-.30)):
        zc=z0-.12*np.sin(a*.9)+.06*(a/PI); gap=.052*sm(.30,.12,a); d.append(np.maximum(np.sqrt(((r-1.03)*.56)**2+((p[:,2]-zc)*.95)**2)-(.055+.010*np.sin(a*3)-gap),-9))
    c=un(d); bst=np.maximum(np.sqrt(((r-1.05)*.56)**2+x**2)-.050,np.maximum(p[:,1],np.maximum(.02-p[:,2],p[:,2]-.24))); c=U(c,bst,.03); back=np.sqrt(((r-1.05)*.47)**2+(x)**2)-.062; back=np.maximum(back,-p[:,1]*0-1); return np.minimum(c,back)*.85
BELLY=[Shape(lambda p:ell(p,(0,0,0),tuple(BR*.965)),stew_c),Shape(cage,BONE)]
# ---- head: 0,0,0 the neck. A wide skull with small greedy eyes and a crown of forks, knives and spoons
def skull(p):
    q=mir(p); d=U(ell(p,(0,-.06,.36),(.42,.37,.31)),ell(p,(0,-.24,.20),(.37,.27,.17)),.10); d=U(d,ell(q,(.27,-.33,.25),(.13,.11,.09)),.05); d=U(d,cap(q,(.06,-.40,.455),(.30,-.28,.50),.055,.045),.05)
    d=S(d,ell(q,(.165,-.425,.36),(.105,.10,.080),rot(0,.25,0)),.03); d=S(d,un([ell(q,(.035,-.53,.235),(.032,.07,.055),rot(0,.25,0))]),.012); d=S(d,ell(p,(0,-.20,-.02),(.27,.34,.11)),.03); return d+.008*(fbm(p,8,3,2)-.5)
def skull_c(p,N,A,cv):
    k,g=BONE(p,N,A,cv); m=sm(.17,.10,p[:,2])*sm(-.12,-.3,p[:,1])*sm(.35,.62,fbm(p,7,21,3)); k=mix(k,rgb('A8321A'),m*.85); q=mir(p); e=ln((q-V(.165,-.40,.36))/V(1.15,1.,.85)); k=mix(k,rgb('2A1410'),sm(.115,.085,e)); return k,g
def eye_c(p,N,A,cv): k=mix(rgb('FF7A1A'),rgb('FFF2A0'),sm(.045,.015,ln(mir(p)-V(.165,-.425,.36)))); return k,k
def teeth_up(p): q=mir(p); return un([box(q,(x,-.505+.62*x*x*1.6,.105-.01*i),(.036,.030,.052),.016) for i,x in enumerate((.040,.118,.195))]+[cap(q,(.262,-.42,.12),(.272,-.445,.02),.036,.010)])
CR=rot(-.16,.14,0); CC=(0,.01,.565)
def crown_b(p): q=loc(p,CC,CR); r=np.sqrt(q[:,0]**2+(q[:,1]*1.06)**2); return np.maximum(np.abs(r-.30-.05*q[:,2])-.022,np.abs(q[:,2])-.055)*.9-.004
def cut_(p,i,n=7):
    a=2*PI*i/n-PI/2; q=loc(p,CC,CR); c,s=np.cos(a),np.sin(a); u=q[:,0]*c+q[:,1]*s*1.0-.31-.13*(q[:,2]-.05); v=-q[:,0]*s+q[:,1]*c; z=q[:,2]; kind=i%3; o=np.stack([v,u,z],-1)/1.45; h=cap(o,(0,0,0),(0,0,.255),.021,.019)
    K=1.45
    if kind==0:   # a fork
        t=un([cap(o,(x,0,.25),(x*1.05,0,.40),.0125,.007) for x in (-.045,0,.045)]+[cap(o,(-.045,0,.245),(.045,0,.245),.016)],.012); return U(h,t,.015)*K
    if kind==1:   # a knife
        return U(h,np.maximum(ell(o,(.012,0,.31),(.046,.016,.125)),-(o[:,0]+.032)),.01)*K
    return U(h,S(ell(o,(0,0,.31),(.062,.026,.085)),ell(o,(0,.030,.315),(.045,.025,.066)),.006),.012)*K
def crown_c(p,N,A,cv):
    q=loc(p,CC,CR); a=np.arctan2(q[:,1],q[:,0]); g,_=GOLD(p,N,A,cv); s,_=STEEL(p,N,A,cv); k=mix(g,s*1.05,sm(.045,.075,q[:,2])); return k,k*.06
def gems(p): q=loc(p,CC,CR); return un([sph(q,(np.cos(a)*.325,np.sin(a)*.315,0),.034) for a in (2*PI*(np.arange(9)+.5)/9-PI/2)])
HEAD=[Shape(skull,skull_c),Shape(lambda p:sph(mir(p),(.165,-.395,.36),.046),eye_c),Shape(teeth_up,IV),
 Shape(crown_b,GOLD),Shape(lambda p:un([cut_(p,i) for i in range(7)]),crown_c,.006,(0,0,.86),(.54,.54,.34)),Shape(gems,C('E8323C','8E101C',5,2,.25)),
 Shape(lambda p:cap(mir(p),(.10,-.02,.02),(.13,-.05,.18),.09,.10),OLD,.03)]
# ---- jaw: 0,0,0 its hinge (at 0,-.06,.13 of the head); a trough with tusks, a tongue lolling out of it
def jaw(p):
    d=U(ell(p,(0,-.28,-.085),(.355,.30,.125)),ell(p,(0,-.46,-.09),(.23,.13,.11)),.05); d=S(d,ell(p,(0,-.24,.055),(.275,.31,.115)),.03); q=mir(p); return U(d,cap(q,(.30,.0,.02),(.31,-.18,-.05),.055,.06),.04)
def jaw_c(p,N,A,cv): k,g=BONE(p,N,A,cv); k=mix(k,rgb('A8321A'),.85*sm(-.06,.02,p[:,2])*sm(.4,.62,fbm(p,7,21,3))); k=mix(k,rgb('5A1410'),sm(-.10,-.03,-ell(p,(0,-.24,.055),(.285,.32,.125)))*.0); return k,g
def low_teeth(p): q=mir(p); return un([box(q,(x,-.545+.62*x*x*1.7,.030),(.034,.028,.050),.016) for x in (.038,.112,.183)]+[tube(q,curve([(.262,-.42,.0),(.300,-.47,.09),(.290,-.485,.205)],5),[.048-.0040*j for j in range(11)])])
JAW=[Shape(jaw,jaw_c),Shape(low_teeth,IV),Shape(lambda p:un([ell(p,(0,-.30,-.015),(.15,.24,.045)),ell(p,(.03,-.55,.03),(.115,.10,.036),rot(-.35,0,0)),ell(p,(.05,-.635,-.035),(.095,.045,.085))],.05),C('E0505E','9A2434',6,2))]
# ---- arms: 0,0,0 the shoulder; the hand at z -.70, what it holds points forward (-y) and up
def arm(p,s=1):
    return un([cap(p,(0,0,0),(s*.07,.02,-.34),.105,.080),sph(p,(s*.07,.02,-.36),.105),cap(p,(s*.07,.02,-.36),(s*.03,-.12,-.66),.082,.070),cap(p,(s*.10,.00,-.38),(s*.075,-.12,-.64),.05,.045)],.03)
def fist(p,s,c,R): q=loc(p,c,R); return un([ell(q,(0,0,0),(.115,.12,.105))]+[cap(q,(s*-.085,-.075+.052*i,.075),(s*.055,-.080+.052*i,.112),.036,.032) for i in range(4)]+[cap(q,(s*-.10,-.06,-.02),(s*.02,-.115,.075),.036,.03)],.02)
def cuff(p): return torus(p,(0,0,-.10),.115,.045,None,2)
HR=(-.03,-.16,-.70); FD=V(0,-.92,.39); FR_=rot(1.17,0,0)   # the fork's own up = along FD
def fork(p):
    q=loc(p,HR,FR_); z=q[:,2]; t=un([tube(q,curve([(x*.7,0,.80),(x,.0,.92),(x*1.02,-.035,1.28)],4),[.032,.032,.031,.030,.029,.027,.024,.018,.012]) for x in (-.165,-.055,.055,.165)]+[cap(q,(-.12,0,.80),(.12,0,.80),.040)],.02); return U(t,U(ell(q,(0,0,.74),(.135,.034,.10)),cap(q,(0,0,.45),(0,0,.72),.030,.034),.03),.02)
def fork_h(p): q=loc(p,HR,FR_); return un([cap(q,(0,0,-.52),(0,0,.45),.042,.036),sph(q,(0,0,-.55),.062)],.01)
def fork_g(p): q=loc(p,HR,FR_); return un([torus(q,(0,0,z),.045,.017,None,2) for z in (.46,.20,-.22,-.47)])
ARMR=[Shape(lambda p:arm(p,-1),BONE),Shape(cuff,velvet),Shape(lambda p:fist(p,-1,HR,FR_),IV,.02),Shape(fork,STEEL),Shape(fork_h,WOOD),Shape(fork_g,GOLD)]
HL=(.03,-.16,-.70); LR=rot(1.05,0,0)
def meat(p): q=loc(p,HL,LR); d=U(ell(q,(0,0,.62),(.225,.205,.27)),ell(q,(0,0,.36),(.115,.11,.20)),.10); b=sph(q,(-.02,-.20,.80),.155); d=S(d,U(b,un([sph(q,(x,-.245,.71+.02*i),.055) for i,x in enumerate((-.10,-.02,.07))]),.02),.02); return d+.010*(fbm(p,13,5,2)-.5)
def meat_c(p,N,A,cv):
    q=loc(p,HL,LR); k=mix(rgb('7A3010'),rgb('D8772A'),sm(.25,.75,fbm(p,6,3,3))); k=mix(k,rgb('FFC06A'),.5*sm(.35,.95,N[:,2])); k=mix(k,rgb('4A1A0A'),.55*sm(.62,.72,fbm(p,14,8,2))); b=sm(.205,.170,ln(q-V(-.02,-.20,.80))); k=mix(k,rgb('F2A08A'),b); return k,k*.06
def shank(p): q=loc(p,HL,LR); return un([cap(q,(0,0,-.16),(0,0,.95),.045,.04),sph(q,(.045,0,-.20),.062),sph(q,(-.045,0,-.20),.062)],.02)
ARML=[Shape(lambda p:arm(p,1),BONE),Shape(cuff,velvet),Shape(lambda p:fist(p,1,HL,LR),IV,.02),Shape(meat,meat_c),Shape(shank,IV)]
# ---- leg: 0,0,0 the hip, sole at z -.50
LEG=[Shape(lambda p:un([cap(p,(0,0,-.01),(.02,-.02,-.22),.150,.105),sph(p,(.02,-.03,-.24),.118),cap(p,(.02,-.03,-.24),(.02,.02,-.42),.095,.090)],.03),BONE),
 Shape(lambda p:np.maximum(un([ell(p,(.02,-.10,-.45),(.150,.225,.085)),ell(p,(.02,.03,-.42),(.115,.12,.09))],.04),-.50-p[:,2]),OLD,.02),
 Shape(lambda p:un([np.maximum(ell(p,(.02+x,-.30-.10*(.11-abs(x))*2,-.455),(.047,.085,.050)),-.50-p[:,2]) for x in (-.095,0,.095)]),IV,.01),
 Shape(lambda p:torus(p,(.02,.01,-.33),.105,.034,None,2),C('6E6A78','34323E',9,3))]
W=dict(edge=.012,edge_k=.28,aow=.85)
def P(comps,lo,hi,h,tris,res=1.,cage=.03): f,c=model(comps); return dict(f=f,col=c,lo=lo,hi=hi,h=h,tris=tris,res=res,cage=cage,**W)
Q={'GBody':P(BODY,(-.94,-.84,.32),(.94,.70,1.64),.0125,2300,.85),'GBelly':P(BELLY,(-.78,-.73,-.62),(.78,.73,.62),.0125,1500,.9),
 'GHead':P(HEAD,(-.58,-.62,-.12),(.58,.58,1.26),.0100,3400,1.1,.02),'GJaw':P(JAW,(-.42,-.72,-.26),(.42,.10,.26),.0095,1000,1.,.02),
 'GArmR':P(ARMR,(-.36,-1.52,-1.06),(.30,.46,.16),.0105,1700,.8,.02),'GArmL':P(ARML,(-.30,-1.14,-.98),(.36,.24,.16),.0115,1300,.8,.025),
 'GLeg':P(LEG,(-.18,-.42,-.52),(.22,.18,.14),.0100,600,.8,.02)}
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); only=sys.argv[2].split(',') if len(sys.argv)>2 else list(Q); q={k:Q[k] for k in only}; full=len(only)==len(Q)
    lo,files=finish(q,T,'glutton' if full and T>1000 else 'gt','out',None,.8)
    if full and T>1000: export(list(lo.values()),'out/glutton.glb')
    import bpy
    at=dict(GBody=(0,0,0),GBelly=(0,-.12,.93),GHead=(0,-.10,1.50),GJaw=(0,-.167,1.645),GArmR=(-.74,-.02,1.38),GArmL=(.74,-.02,1.38),GLeg=(.24,0,.50))
    for n in lo: lo[n].location=at[n]
    for n in ('GHead','GJaw'):
        if n in lo: lo[n].scale=(1.12,)*3
    if 'GJaw' in lo: lo['GJaw'].rotation_euler=(.30,0,0)
    if 'GArmR' in lo: lo['GArmR'].rotation_euler=(-.55,0,0)
    if 'GArmL' in lo: lo['GArmL'].rotation_euler=(-.75,0,0)
    if 'GLeg' in lo: o=lo['GLeg'].copy(); bpy.context.collection.objects.link(o); o.location=(-.24,0,.50); o.scale=(-1,1,1)
    shot('/tmp/g1.png',(0,-.2,1.05),5.2,18,20,(900,900),50,12); shot('/tmp/g2.png',(0,-.2,1.05),5.2,-28,48,(900,900),50,12); shot('/tmp/g3.png',(0,-.2,1.05),5.2,160,30,(900,900),50,12)
