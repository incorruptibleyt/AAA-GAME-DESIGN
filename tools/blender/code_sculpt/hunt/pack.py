"""Hunter's Week, second of the three: the Jackalope (a bone hare with lit antlers: the prey), a hound of the ghost pack, and the hunting horn.
Pieces and joints as in stag.py: front -y, z up, metres; each piece's 0,0,0 is the joint it turns on."""
from stag import *
GO=rgb('FFB63A'); GO2=rgb('FFF3C4'); IRON=metal('6B6470','2C2830'); GOLDM=metal('FFCF5E','9A5A14')
def goldc(s=1.): return lambda p,N,A,cv:(lambda k:(k,k*s))(mix(GO,GO2,sm(.35,.75,fbm(p,9,4,3))))
FUR=bonec('F6E8CC','A58862',4.); EAR=bonec('EBD6B0','8E6B49',6.)
# ---- the Jackalope. Body: 0,0,0 = the floor under its middle
def jhoops(p):
    d=[]
    for i,y in enumerate((-.17,-.07,.03,.12)):
        k=np.sqrt(max(1-(y/.34)**2,.05)); rx,rz=.205*k,.215*k; r=np.sqrt((p[:,0]/rx)**2+((p[:,2]-.45)/rz)**2); d.append(np.sqrt(((r-1)*(rx+rz)*.5*1.1)**2+(p[:,1]-y-.12*(p[:,2]-.45))**2)-.030)
    return un(d)*.92
JB=[Shape(lambda p:ell(p,(0,-.02,.44),(.150,.235,.155))+.02*(fbm(p,8,3,2)-.5),goldc(.85)),Shape(jhoops,FUR),
 Shape(lambda p:un([ell(p,(0,y,.655-.35*(y-.02)**2),(.050,.046,.052)) for y in np.linspace(-.24,.34,8)],.01),IV),
 Shape(lambda p:un([ell(p,(0,.26,.47),(.165,.15,.165)),ell(mir(p),(.125,.24,.44),(.085,.15,.15))],.06),FUR,.03),
 Shape(lambda p:un([ell(p,(0,-.22,.47),(.135,.10,.14))],.03),FUR,.03),
 Shape(lambda p:sph(p,(0,.43,.52),.105)+.035*(fbm(p,17,3,3)-.5),lambda p,N,A,cv:(mix(rgb('D9C8A2'),rgb('FFFBEA'),sm(.3,.7,fbm(p,17,3,3))),G0(p)))]
for i in range(5):  # a ruff of moss and a few leaves: it lives in the same wood
    a=(i-2)*.62; JB.append(flame([(.13*np.sin(a),-.25,.56+.03*np.cos(a)),(.19*np.sin(a),-.31,.47),(.17*np.sin(a),-.30,.34)],.062,.030,moss,0.,6,False,(np.cos(a),-.5*np.sin(a),.2),0.))
JB+=[leaf((.10,.10,.66),.17,.055,rot(.1,.6,.7)),leaf((-.12,.0,.655),.16,.05,rot(.1,-.6,-.9))]
# head: 0,0,0 the neck (at 0,-.26,.60 of the body)
def jskull(p):
    q=mir(p); d=U(ell(p,(0,-.08,.115),(.172,.190,.160)),ell(p,(0,-.255,.045),(.098,.130,.090),rot(.25,0,0)),.09); d=U(d,ell(q,(.105,-.17,.045),(.062,.095,.055)),.04)
    d=S(d,ell(q,(.128,-.155,.130),(.070,.074,.068),rot(0,0,.45)),.02); d=S(d,ell(q,(.022,-.375,.075),(.014,.030,.020)),.01); return d
def jskull_c(p,N,A,cv): k,g=IV(p,N,A,cv); q=mir(p); e=ln((q-V(.128,-.148,.130))/V(1.05,1.05,1.)); return mix(k,rgb('1C120C'),sm(.092,.070,e)),g
JH=[Shape(jskull,jskull_c),Shape(lambda p:ell(mir(p),(.122,-.155,.128),(.040,.042,.040)),goldc(1.)),
 Shape(lambda p:box(mir(p),(.021,-.355,-.055),(.018,.016,.050),.007,rot(-.12,0,0)),IV),Shape(lambda p:ell(p,(0,-.385,.050),(.026,.018,.018)),C('8A4A3A','5A2A22')),
 Shape(lambda p:un([cap(mir(p),(.072,-.06,.22),(.085,-.06,.275),.034,.030)],.01),OLD,.02)]
for s in (-1,1):   # ears: long, laid back, one bent at the tip
    JH.append(flame([(s*.075,.06,.215),(s*.13,.16,.42),(s*.17+(0 if s<0 else .05),.26,.62),(s*.19+(0 if s<0 else .17),.33,.74 if s<0 else .66)],.088,.026,EAR,0.,8,False,(1,-.25,0),0.))
    JH.append(flame([(s*.078,.040,.255),(s*.128,.135,.42),(s*.165+(0 if s<0 else .045),.232,.59)],.046,.016,lambda p,N,A,cv:(mix(rgb('7A3B2E'),rgb('C0705A'),sm(.3,.7,fbm(p,12,3,2))),G0(p)),0.,6,False,(1,-.25,0),0.))
JT=[]
def jant_c(p,N,A,cv):
    k,g=IV(p,N,A,cv); e=np.min([ln(p*V(np.sign(t[0]),1,1)-V(abs(t[0]),t[1],t[2])) if False else ln(p-V(*t)) for t in JT],0); h=sm(.22,.05,e); k=mix(k,mix(GO,GO2,sm(.10,.02,e)),h); return k,k*h[:,None]
for s in (-1,1):
    for c,r in (([(.085,-.07,.26),(.19,-.09,.38),(.25,-.06,.53),(.22,-.05,.68)],.030),([(.18,-.09,.37),(.30,-.13,.42),(.36,-.14,.53)],.023),([(.245,-.065,.50),(.34,-.05,.58),(.37,-.04,.70)],.021)):
        q=[(s*x,y,z) for x,y,z in c]; pts=curve(q,5); m=len(pts); rs_=[r*1.15+(.010-r)*(i/(m-1)) for i in range(m)]; JT.append(pts[-1]); cc,h_=bb(pts,r+.01); S_=Shape(lambda p,pts=pts,rs_=rs_:tube(p,pts,rs_,.004),jant_c,.0,cc,h_)
        j=np.unique(np.linspace(0,m-1,5).round().astype(int)); S_.low=tube_mesh([pts[i] for i in j],[rs_[i]*1.06 for i in j],6); JH.append(S_)
JH+=[Shape(lambda p,t=t:sph(p,(t[0],t[1],t[2]),.030),goldc(1.),0.,tuple(t),(.05,.05,.05)) for t in JT]
# legs: front 0,0,0 the shoulder (.115,-.20,.40), paw's sole at z -.40; back 0,0,0 the hip (.17,.22,.40), its long foot flat at z -.40
JF=[Shape(lambda p:un([sph(p,(0,0,0),.068),cap(p,(0,0,0),(0,.05,-.18),.052,.034),cap(p,(0,.05,-.18),(0,-.03,-.34),.034,.032),ell(p,(0,-.065,-.360),(.050,.085,.042))],.02),FUR)]
JK=[Shape(lambda p:un([ell(p,(0,-.03,-.06),(.080,.150,.140),rot(-.35,0,0)),cap(p,(0,-.13,-.16),(0,.14,-.30),.046,.036),ell(p,(0,.00,-.355),(.055,.215,.045)),ell(p,(0,-.17,-.345),(.062,.080,.050))],.025),FUR)]
# ---- the hound: a sleek ghost of one (its fur is light; ghost_hound.gd's own material keeps the colours). Body: 0,0,0 the floor under its middle
LIT,DEEP,EARC=rgb('E6FFF6'),rgb('2FA58C'),rgb('14705F')
def furc(p,N,A,cv): f=fbm(p*V(1.6,.5,1.),9,5,3); k=mix(DEEP,LIT,sm(-.55,.65,N[:,2]+.9*(f-.5))); return k,G0(p)
def earc(p,N,A,cv): return mix(EARC,rgb('4FD0B0'),.5*sm(.3,.7,fbm(p,10,3,2))),G0(p)
def GCOL(p,N,A,cv): k,g=GOLDM(p,N,A,cv); return k,k*.35
def hhull(p):
    d=un([ell(p,(0,-.32,.87),(.190,.33,.265)),ell(p,(0,.06,.955),(.135,.36,.150)),ell(p,(0,.50,.955),(.165,.225,.185))],.14)
    d=U(d,un([ell(mir(p),(.135,-.46,.90),(.075,.155,.21),rot(-.2,0,0)),ell(mir(p),(.130,.50,.88),(.085,.18,.20))]),.06)
    return d-.010*sm(.45,.7,fbm(p*V(1,.35,1),13,3,2))
HB=[Shape(hhull,furc),flame([(0,.62,1.05),(0,.86,1.06),(0,1.08,1.24),(0,1.16,1.56)],.080,.075,furc,0.,9,False,(1,0,0),0.)]
for i in range(6):     # its hackles, blown back
    y=-.46+.18*i; HB.append(flame([(0,y,1.09),(.03*(i%2*2-1),y+.13,1.20),(0,y+.30,1.26-.012*i)],.060,.036,glowc(.7),0.,6,False,(1,0,0),0.))
# neck and head: 0,0,0 the neck's foot (0,-.58,1.02)
HN=curve([(0,.10,-.06),(0,-.10,.09),(0,-.24,.24)],6)
_n=V(*HN[7])-V(*HN[5]); _n=_n/ln(_n)
def hskull(p):
    q=mir(p); d=U(ell(p,(0,-.31,.34),(.165,.180,.145)),ell(p,(0,-.52,.285),(.092,.160,.088),rot(.12,0,0)),.08); d=U(d,cap(q,(.04,-.44,.425),(.115,-.36,.430),.030,.036),.03); d=U(d,ell(mir(p),(.075,-.40,.270),(.070,.10,.060)),.05); return d
def hskull_c(p,N,A,cv): k,g=furc(p,N,A,cv); e=ln((mir(p)-V(.112,-.440,.375))/V(1.,1.1,.9)); k=mix(k,rgb('0A3A34'),sm(.062,.046,e)); return mix(k,rgb('0C2A28'),sm(-.635,-.665,p[:,1])),g
HH=[Shape(lambda p:tube(p,HN,[.150-.0045*i for i in range(len(HN))],.03),furc,.05),Shape(hskull,hskull_c,.04),Shape(lambda p:sph(p,(0,-.675,.325),.042),C('123C36','0A2220')),
 Shape(lambda p:ell(mir(p),(.108,-.448,.378),(.034,.036,.034)),glowc(1.)),
 Shape(lambda p:(lambda q:np.maximum(np.abs(ln(q-((q@_n)[:,None])*_n)-.137)-.020,np.abs(q@_n)-.036))(p-V(*HN[6]))*.9,GCOL),Shape(lambda p:sph(p,tuple(V(*HN[6])+V(0,-.125,-.115)),.042),GCOL)]
for s in (-1,1): HH.append(flame([(s*.105,-.24,.435),(s*.245,-.215,.440),(s*.320,-.215,.320),(s*.310,-.235,.130)],.125,.036,earc,0.,8,False,(.1,1,0),0.))
HJ=[Shape(lambda p:un([cap(mir(p),(.075,.04,0),(.042,-.20,-.020),.034,.030),ell(p,(0,-.215,-.018),(.062,.070,.032))],.03),furc),
 Shape(lambda p:ell(p,(0,-.17,.012),(.040,.095,.014)),C('F28AA0','B04A66')),Shape(lambda p:(lambda q:un([cap(q,(.045,-.245,.0),(.045,-.250,.050),.013,.005),cap(q,(.055,-.16,.0),(.055,-.16,.035),.012,.005)]))(mir(p)),IV)]
def paw(p,z): return un([ell(p,(0,-.045,z+.050),(.075,.105,.052))]+[cap(p,(x,-.10,z+.045),(x*1.1,-.140,z+.025),.028,.018) for x in (-.040,0,.040)],.02)
HF=[Shape(lambda p:un([sph(p,(0,0,0),.105),cap(p,(0,0,0),(0,.09,-.34),.098,.060)],.04),furc)]
HG=[Shape(lambda p:un([cap(p,(0,0,.01),(0,-.03,-.42),.060,.046),paw(p,-.52)],.03),furc)]
HK=[Shape(lambda p:un([ell(p,(0,-.05,-.08),(.095,.165,.200),rot(-.35,0,0)),cap(p,(0,-.13,-.25),(0,.13,-.50),.078,.050)],.05),furc)]
HL=[Shape(lambda p:un([cap(p,(0,0,.01),(0,-.04,-.33),.054,.044),paw(p,-.43)],.03),furc)]
# ---- the hunting horn, its middle at 0,0,0, as wide as x: a great curved ox horn, bound with gold
HC=curve([(-.62,0,.30),(-.52,0,-.02),(-.24,0,-.25),(.12,0,-.24),(.42,0,-.02),(.60,0,.34)],7); HM=len(HC); HR=[.050+.17*(i/(HM-1))**1.5 for i in range(HM)]
def hornb(p): d=tube(p,HC,HR,.02); return d
def horn_c(p,N,A,cv):
    x=(p[:,0]+.62)/1.22; k=mix(rgb('F4E3BC'),rgb('8A5A30'),sm(.35,.95,x+.25*(fbm(p*V(1,1,2),5,3,3)-.5))); k=mix(k,rgb('3C2416'),.8*sm(.80,1.02,x)); return mix(k,k*.72,.6*sm(.5,.62,fbm(p*V(1,4,4),8,5,2))),G0(p)
_e=V(*HC[-1])-V(*HC[-3]); _e=_e/ln(_e); _R=np.stack([V(0,1,0),_e,np.cross(V(0,1,0),_e)],1).astype(np.float32)
def band(i,w,t): c=HC[i]; a=V(*HC[min(i+1,HM-1)])-V(*HC[max(i-1,0)]); a=a/ln(a); r=HR[i]+t; return lambda p:(lambda q:(lambda h:np.maximum(ln(q-h[:,None]*a)-r,np.abs(h)-w))(q@a))(p-V(*c))*.9
HO=[Shape(lambda p:S(hornb(p),sph(p,tuple(V(*HC[-1])+_e*.16),.215),.02),horn_c),Shape(lambda p:S(un([band(HM-3,.055,.030)(p)]),sph(p,tuple(V(*HC[-1])+_e*.16),.215),.01),GOLDM),
 Shape(lambda p:un([band(int(HM*.62),.040,.026)(p),band(int(HM*.34),.032,.022)(p),band(1,.055,.018)(p)]),GOLDM),
 Shape(lambda p:ell(p,tuple(V(*HC[-1])+_e*.01),(.165,.165,.165)),glowc(1.)),
 Shape(lambda p:un([torus(p,(HC[int(HM*.34)][0],0,HC[int(HM*.34)][2]-.14),.045,.014,None,1),torus(p,(HC[int(HM*.62)][0],0,HC[int(HM*.62)][2]-.17),.045,.014,None,1)]),GOLDM)]
Q={'JBody':P(JB,(-.30,-.42,.20),(.30,.58,.80),.0085,1300,.9,.018),'JHead':P(JH,(-.46,-.46,-.12),(.46,.42,.84),.0085,1100,1.1,.014),'JLegF':P(JF,(-.10,-.18,-.42),(.10,.14,.10),.0075,170,.7,.012),'JLegB':P(JK,(-.11,-.28,-.42),(.11,.24,.12),.0075,240,.8,.012),
 'DBody':P(HB,(-.26,-.76,.50),(.26,1.30,1.62),.0105,1500,.6,.02),'DHead':P(HH,(-.46,-.76,-.26),(.46,.30,.60),.0080,1000,.7,.013),'DJaw':P(HJ,(-.13,-.32,-.08),(.13,.12,.10),.0065,160,.5,.010),
 'DLegF':P(HF,(-.12,-.12,-.46),(.12,.18,.12),.0080,160,.4,.013),'DShinF':P(HG,(-.12,-.20,-.54),(.12,.08,.08),.0070,200,.4,.012),'DLegB':P(HK,(-.13,-.26,-.60),(.13,.24,.13),.0080,200,.4,.013),'DShinB':P(HL,(-.12,-.20,-.45),(.12,.08,.08),.0070,190,.4,.012),
 'Horn':P(HO,(-.78,-.28,-.56),(.88,.28,.66),.0110,900,.8,.02)}
AT=dict(JBody=(0,0,0),JHead=(0,-.26,.60),JLegF=(.115,-.20,.40),JLegB=(.17,.22,.40),DBody=(2,0,0),DHead=(2,-.58,1.02),DJaw=(2,-.96,1.24),DLegF=(2.15,-.50,.88),DShinF=(2.15,-.41,.52),DLegB=(2.14,.54,.94),DShinB=(2.14,.68,.43),Horn=(1,-.2,2.0))
MIR=dict(JLegF=0,JLegB=0,DLegF=2,DShinF=2,DLegB=2,DShinB=2)
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); only=sys.argv[2].split(',') if len(sys.argv)>2 else list(Q); q={k:Q[k] for k in only}; full=len(only)==len(Q)
    lo,files=finish(q,T,'pack' if full and T>1000 else 'pk_'+only[0],'out',None,.8)
    if full and T>1000: export(list(lo.values()),'out/pack.glb')
    import bpy
    for n in lo:
        lo[n].location=AT[n]
        if n in MIR: o=lo[n].copy(); bpy.context.collection.objects.link(o); o.location=(2*MIR[n]-AT[n][0],AT[n][1],AT[n][2]); o.scale=(-1,1,1)
    c,d=((1,-.1,1.),7.) if full else ((0,-.05,.6),3.4) if 'JBody' in only else ((2,-.1,.85),5.2) if 'DBody' in only else (AT[only[0]],4.)
    for x in (('/tmp/s1.png',c,d,28,14),('/tmp/s2.png',c,d,-32,48),('/tmp/s3.png',c,d,150,30)): shot(*x,(700,700),50,8)
