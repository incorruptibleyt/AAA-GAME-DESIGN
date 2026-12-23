"""Yule Knit (event, free row): the king of Yule. UBody = a red velvet coat edged with fur over a jumper with snowflakes, UHat = his
long hat with a string of lights wound up it, a star at its tip, USack = a sack of gifts with a little lit tree standing in it."""
from cloth import *
PAL={'r':'E0332E','g':'1F7A4A','w':'FFF3DC','y':'FFC24A','d':'14502F','b':'8FD0E8'}
FLEECE=lambda p,N,A,cv:(mix(rgb('D8C6AC'),rgb('FFFCF2'),np.clip(.30+.55*fbm(p,26,3,3)+.35*sm(-.4,.7,N[:,2]),0,1)),G0(p)); LTR=hide('8A5630','2C170B',3.,9.); WOOD=lambda p,N,A,cv,u=None:(mix(rgb('8E5A2C'),rgb('F0C27E'),np.clip(.2+.6*sm(-.5,.8,N[:,2]*.6-N[:,1]*.4)+.4*(fbm(p*V(1,1,.3),30,3,2)-.5),0,1)),G0(p)); GLD=metal('FFD673','A0601A',3.)
def st_(u,s,h,k=1.15):
    """knitting: u counts stitches across, s metres down; -> bump 0..1, column, row"""
    j=np.floor(u); x=u-j-.5; v=s/h-np.abs(x)*k; i=np.floor(v); f=v-i; return (1-(2*np.abs(x)*2-1)**2).clip(0,1)**.6*(1-(2*f-1)**2).clip(0,1)**.5,j,i
def knit(base,ax,n,h,pic,amp=.011,s0=0.):
    """a knitted surface: n stitches round, rows h tall, pic(column,row) -> colour letters"""
    K=np.stack([rgb(PAL[c]) for c in 'rgwydb'])
    def uv(p): s,a=ax(p); return a*n/(2*PI)+n/2.+60,s-s0
    def f(p): u,s=uv(p); b,_,_=st_(u,s,h); return base(p)-amp*b-.002*fbm(p,60,3,2)
    def c(p,N,A,cv): u,s=uv(p); b,j,i=st_(u,s,h); k=K[pic(np.mod(j.astype(int)-60,n),i.astype(int))]; k=k*(.62+.46*b)[:,None]*(.90+.20*fbm(p,70,5,2))[:,None]; return np.clip(k*(.90+.14*sm(-.5,.8,N[:,2]))[:,None],0,1),G0(p)
    return f,c
FLK_=["....w....","..w.w.w..","...www...",".wwwwwww.","...www...","..w.w.w..","....w...."]; TREE=["....y....","....w....","...www...","..wwwww..","...www...","..wwwww..",".wwwwwww.","....w...."]
def rows(R,n):
    """rows of a pattern: a letter = a plain row, a tuple = (background, picture lines, repeat)"""
    T=[]
    for r in R:
        if isinstance(r,str): T.append([r]*n)
        else:
            bg,L,w=r
            for l in L: T.append([(l+bg*(w-len(l)))[x%w].replace('.',bg) for x in range(n)])
    T=np.array([['rgwydb'.index(c) for c in t] for t in T]); return lambda j,i:T[np.clip(i,0,len(T)-1),j]
ZIG=["w...","ww.w",".www","..w."]; DOT=["w.w."]
# the jumper
def bel(p): return U(tor(p)-.022,cap(p*V(1,1.10,1),(0,0,.64),(0,0,.90),.268,.240),.03)
Nb=36; yoke=rows(['g','g','w',('r',ZIG,4),'r','w',('g',DOT,2),'w','r',('r',FLK_,9),'r','w',('g',ZIG,4),'g','w','r','r','r'],Nb); jf,jc=knit(bel,lambda p:(1.20-p[:,2],np.arctan2(p[:,0],-p[:,1])),Nb,.0245,yoke)
def roll(z,r,t,n,h=1.13): return (lambda p:(lambda R,a:np.sqrt(((R-r)*.9)**2+((p[:,2]-z)*.62)**2)-t-.010*np.cos(a*n))(np.sqrt(p[:,0]**2+(p[:,1]*h)**2),np.arctan2(p[:,0],-p[:,1]))*.85)
def wool(c,s=0.): k_=rgb(PAL[c]) if len(c)==1 else rgb(c); return lambda p,N,A,cv:(np.clip(k_*(.62+.42*sm(-.5,.8,N[:,2]*.5-N[:,1]*.3+.6*cv)+.20*(fbm(p,55,s,2)-.5))[:,None],0,1),G0(p))
ribC=lambda c,n,ax:(lambda p,N,A,cv:(lambda k,a:(k*(.72+.36*(.5+.5*np.cos(a*n)))[:,None],G0(p)))(wool(c)(p,N,A,cv)[0],ax(p)))
azz=lambda p:np.arctan2(p[:,0],-p[:,1])
Na=16; sl=rows(['r','r','r','w',('g',DOT,2),'w','r',('r',ZIG,4),'r','w','g','g','g','g','g'],Na); sf,sc_=knit(lambda p:arms(p)-.030,lambda p:(lambda s,r,a:(s,a))(*axis(mir(p),*AS)),Na,.0330,sl,.012)
Nl=16; lg=rows(['g']*9+['w',('r',DOT,2),'w']+['g']*8,Nl); lf_,lc_=knit(lambda p:legs(p)-.012,lambda p:(lambda s,r,a:(s,a))(*axis(mir(p),*LS)),Nl,.0330,lg,.011)
def mitt(p): q=mir(p); return U(U(ell(q,(.632,-.004,.632),(.082,.090,.112),RA),cap(q,(.600,-.060,.680),(.612,-.118,.640),.036,.034),.02),ell(q,(.665,.0,.585),(.066,.074,.066)),.03)
UB=[Part(jf,jc,apr),Part(roll(.600,.292,.036,34),ribC('g',34,azz),apr),Part(sf,sc_,ARM),Part(lf_,lc_,leg_wt),Part(mitt,lambda p,N,A,cv:(lambda k,m:(mix(k,rgb('FFF3DC'),m),G0(p)))(wool('r',3.)(p,N,A,cv)[0],(lambda q:sm(.004,-.002,poly2(star2(.040,6,.34),np.stack([q[:,0],q[:,1]],-1))))(((mir(p)-V(.632,-.004,.632))@RA)[:,[1,2]]*V(1,1))*(np.abs(((mir(p)-V(.632,-.004,.632))@RA)[:,0])>.03)),HAND),
 Part(lambda p:(lambda s,r,a:np.sqrt(((r-.092)*.9)**2+((s-.185)*.55)**2)-.034-.008*np.cos(a*12))(*axis(mir(p),EL,WR))*.8,lambda p,N,A,cv:(lambda s,r,a,k:(k*(.72+.36*(.5+.5*np.cos(a*12)))[:,None],G0(p)))(*axis(mir(p),EL,WR),wool('w')(p,N,A,cv)[0]),FORE),
 Part(lambda p:wboot(p,.006),lambda p,N,A,cv:(lambda k:(mix(k,rgb('1E0F06'),sm(.034,.026,p[:,2])),G0(p)))(LTR(p,N,A,cv)[0]),FOOT),
 Part(lambda p:(lambda q:np.sqrt((ln((q[:,:2]-V(.171,.012)))-.112)**2+((p[:,2]-.235)*.80)**2)-.052-.022*fbm(p,24,3,3)+.011)(mir(p))*.85,FLEECE,SHIN),
 Part(lambda p:un([cap(mir(p),(.135,-.150-.045*i,.158-.028*i),(.205,-.150-.045*i,.158-.028*i),.010) for i in range(3)]),wool('w'),FOOT,0.,(0,-.195,.13),(.24,.07,.05))]
# the scarf: wound twice round the neck, both ends hanging, fringed
SC=lambda ax:(lambda p,N,A,cv:(lambda k,t:(mix(k,rgb('1F7A4A')*(.62+.42*sm(-.5,.8,N[:,2]*.5-N[:,1]*.3))[:,None],t),G0(p)))(wool('w',7.)(p,N,A,cv)[0],ax(p)))
stripe=lambda x,w,d=.45:sm(d-.04,d+.02,np.abs(np.modf(x/w+20)[0]-.5)*2)
def scw(p): r=np.sqrt(p[:,0]**2+(p[:,1]*1.02+.015)**2); a=np.arctan2(p[:,0],-p[:,1]); z=p[:,2]-1.150-.020*np.sin(a*1.+.6); b=np.cos(a*22)*.005; return U(np.sqrt((r-.225)**2+(z+.032)**2)-.060-b,np.sqrt((r-.195)**2+(z-.045)**2)-.052+b,.008)
UB+=[Part(scw,SC(lambda p:stripe(np.arctan2(p[:,0],-p[:,1]),2*PI/9)),w1('chest')),Part(lambda p:ell(p,(.120,-.262,1.105),(.072,.052,.066)),SC(lambda p:p[:,0]*0+1),w1('chest'),0.,(.12,-.26,1.105),(.09,.07,.08))]
for (x0,y0,z0),(x1,y1,z1),w,ph in (((.135,-.272,1.09),(.185,-.330,.66),.068,.0),((.085,-.275,1.09),(.050,-.345,.76),.062,.4)):
    a_,b_=V(x0,y0,z0),V(x1,y1,z1); Rf=frame_z(b_-a_,(0,-1,0)); L_=float(np.linalg.norm(b_-a_)); UB.append(Part(lambda p,a_=a_,R=Rf,L=L_,w=w:(lambda q:box(q,(0,-.03*np.sin(1.)*0,L/2),(w,.020,L/2),.014)-.0045*np.cos(q[:,0]*2*PI/.030)-.018*np.sin(q[:,2]*9)*0)((p-a_)@R),SC(lambda p,a_=a_,R=Rf,ph=ph:stripe(((p-a_)@R)[:,2]+ph*.1,.145)),apr,0.,tuple((a_+b_)/2),(abs(x1-x0)/2+w+.03,.09,abs(z1-z0)/2+.05)))
    for i in range(4): t=(i-1.5)/2*w*1.15; c=b_+Rf[:,0]*t; UB.append(P_(rhorn([tuple(c-Rf[:,2]*.01),tuple(c+Rf[:,2]*.04+Rf[:,0]*.006*(i-1.5)),tuple(c+Rf[:,2]*.085+Rf[:,0]*.012*(i-1.5))],.013,.017,(lambda k_:lambda p,N,A,cv,u:wool('g' if k_%2 else 'w')(p,N,A,cv))(i),0,0,False,3,1.,5,2),skirt))
# the king's coat: red velvet with a wide edge of fur and gold flakes sewn round the hem
def velv(h='D8202A',l='5E0812',s_=2.):
    A_,B_=rgb(h),rgb(l)
    def c(p,N,A,cv): t=N[:,2]*.55-N[:,1]*.45; k=mix(B_,A_,sm(-.65,.75,t+.35*(fbm(p,6,s_,3)-.5))); k=mix(k,rgb('FF8A7A'),.40*sm(.25,.85,cv)); return k*(.92+.16*fbm(p,60,5,2))[:,None],G0(p)
    return c
VEL=velv(); GOL=metal('FFDE7A','B06A16',3.)
def flake2(x,y,r):   # a six-armed snowflake, flat
    a=np.arctan2(x,y); q=np.abs(np.modf(a/(PI/3)+20.5)[0]-.5)*PI/3; h=np.hypot(x,y); u,v=h*np.cos(q),h*np.sin(q); d=np.maximum(v-.085*r,u-r); br=np.minimum(np.abs(v-(u-.42*r)*.9)-.07*r,np.abs(v-(u-.68*r)*.9)-.06*r); br=np.maximum(np.maximum(br,v-.30*r),u-r); return np.minimum(d,br)
def cR(p): r,a=ang(p,1.10); z=p[:,2]; return r,a,z,.262+.40*(.63-z)+.016*np.sin(a*8+.6),.235,.20+.42*np.clip(.62-z,0,1)
def ang(p,k=1.12): return np.sqrt(p[:,0]**2+(p[:,1]*k)**2),np.arctan2(p[:,0],-p[:,1])
def coatk(p): r,a,z,R,lo,g=cR(p); return np.maximum(np.abs(r-R)-.017,np.maximum(np.maximum(z-.655,lo-z),(g-np.abs(a))*.26))*.74
def coatk_c(p,N,A,cv):
    r,a,z,R,lo,g=cR(p); k,_=VEL(p,N,A,cv); n=11; u=a*n/(2*PI); f=u-np.floor(u)-.5; m=sm(.0045,-.002,flake2(f*2*PI*R/n,z-.375,.062)); m=np.maximum(m,sm(.012,.007,np.abs(z-.470-.010*np.cos(a*22)))); K=mix(rgb('E8D2C0'),rgb('FFFFFF'),sm(-.4,.7,N[:,2])); k=mix(k,K,m); inn=sm(.0,-.006,r-R); k2,_=velv('1E7A48','0A3018')(p,N,A,cv); return mix(k,k2,inn),K*(m*(1-inn)*.28)[:,None]
def furr(d,p,k=.020): return d-k*fbm(p,22,3,3)+k*.5
def trim(p): r,a,z,R,lo,g=cR(p); b=np.abs(a); h=np.sqrt((r-R)**2+(z-lo)**2+np.maximum((g-b)*.26,0)**2)-.052; e=np.sqrt((r-R)**2+((b-g)*.26)**2+np.maximum(lo-z,0)**2+np.maximum(z-.64,0)**2)-.036; return furr(np.minimum(h,e),p)*.75
def lap(p): d=tor(p)-.026; return S(d,U(cap(p,(0,-.32,1.16),(0,-.32,.60),.175,.120),box(p,(0,-.40,.60),(.10,.2,.05),.02),.02),.012)
def lapt(p): d=tor(p)-.026; e=cap(p,(0,-.32,1.16),(0,-.32,.60),.175,.120); return furr(np.maximum(np.sqrt(d*d+e*e)-.030,np.maximum(p[:,1]+.02,.60-p[:,2])),p,.014)*.8
UB=[x for x in UB]; UB+=[Part(coatk,coatk_c,skirt),Part(trim,FLEECE,skirt),Part(lap,VEL,torso),Part(lapt,FLEECE,torso)]
UB+=[Part(lambda p:np.maximum(np.abs(np.sqrt(p[:,0]**2+(p[:,1]*1.13)**2)-.285)-.017,np.abs(p[:,2]-.655)-.036)*.9-.004,LTR,w1('hips')),Part(lambda p:np.maximum(box(p,(0,-.275,.655),(.074,.024,.060),.012),-box(p,(0,-.30,.655),(.042,.03,.030),.006)),GOL,w1('hips'),0.,(0,-.275,.655),(.09,.04,.075))]
# upper sleeves of the coat, a cape of fur over the shoulders with holly on it
def slv(p): s,r,a=axis(mir(p),SH,EL); return np.maximum(np.abs(r-(.128+.030*np.clip(s/.25,0,1)))-.016,np.maximum(-.02-s,s-.205))*.85
UB+=[Part(slv,VEL,ARM),Part(lambda p:(lambda s,r,a:furr(np.sqrt(((r-.156)*.9)**2+((s-.205)*.8)**2)-.040,p))(*axis(mir(p),SH,EL))*.8,FLEECE,ARM)]
for i in range(15):
    a=2*PI*(i+.5)/15; d=V(np.sin(a),-np.cos(a)*.86,0); s_=V(np.cos(a),np.sin(a),0); k_=.62+.38*abs(np.sin(a)); c=V(0,0,1.165)+d*.150
    if abs(a-PI)<2.55: UB.append(P_(lk([tuple(c),tuple(c+d*.17*k_+V(0,0,.010)),tuple(c+d*.30*k_-V(0,0,.05)),tuple(c+d*.34*k_-V(0,0,.17))],.092,.042,[(0,'D2BFA4'),(.35,'FFF6E6'),(1.,'FFFFFF')],140.+i,False,tuple(s_)),shoulder))
HOL=[(0,'0C3A1E'),(.45,'1E8A44'),(1.,'9AE07A')]; BER=lambda p,N,A,cv:(lambda k:(k,k*.35))(mix(rgb('9E0A18'),rgb('FF5A4A'),sm(-.4,.8,N[:,2]*.7-N[:,1]*.3)))
def orb(c,r,col,wt=None,n=8,m=False):
    v,t=lathe_mesh([(0,-r),(r*.80,-r*.62),(r*1.05,0),(r*.80,r*.62),(0,r)],n); s=Shape(lambda p:sph(mir(p) if m else p,c,r),col,0.,(0,c[1],c[2]) if m else c,(abs(c[0])+r+.02,r+.02,r+.02) if m else (r+.02,)*3); v=v.astype(np.float32)+V(*c); s.low=join_([(v,t),(v*V(-1,1,1),t[:,::-1].copy())]) if m else (v,t); s.wt=wt; return s
for ang_ in (.2,1.7,-1.4): c=V(.255,-.135,1.150); d=V(np.cos(ang_)*.55,-.45,np.sin(ang_)*.6+.25); d/=np.linalg.norm(d); UB.append(P_(leaflet(lk([tuple(c),tuple(c+d*.06),tuple(c+d*.12),tuple(c+d*.17)],.048,.014,HOL,150.+ang_,True,tuple(np.cross(d,V(0,-.6,.8)))),'D8FFB0',0.,6,1.4,.007),shoulder))
UB+=[orb((.262+x,-.185,1.150+z),.030,BER,shoulder,7,True) for x,z in ((0,.0),(.050,.022),(.012,.052))]
UB+=[orb((.171+x,-.115,.262),.026,GOL,SHIN,7,True) for x in (-.05,.05)]
# ================================================================ the hat
HP=curve([(0,.06,.80),(.02,.14,1.12),(.10,.34,1.40),(.32,.58,1.48),(.54,.72,1.30),(.62,.76,1.02)],4); HP=np.array(HP,np.float32); HL=np.concatenate([[0],np.cumsum(ln(HP[1:]-HP[:-1]))]); HL/=HL[-1]; HR_=lambda u:np.interp(u,[0,.22,.45,.70,1.],[.440,.330,.215,.130,.055])
def hu(p):
    d=np.full(len(p),9.,np.float32); w=np.zeros(len(p),np.float32)
    for i in range(len(HP)-1):
        a,b=HP[i],HP[i+1]; ab=b-a; s=np.clip(((p-a)@ab)/(ab@ab),0,1); u=HL[i]+(HL[i+1]-HL[i])*s; e=ln(p-a-s[:,None]*ab)-HR_(u); g=e<d; d=np.where(g,e,d); w=np.where(g,u,w)
    return d,w
def hatv(p): d,u=hu(p); d=d-.014*np.sin(u*34+2.5*np.arctan2(p[:,0]-.1,p[:,1]-.3))*sm(.12,.35,u); return U(hdome(p)-.012,d,.10)
def hatk(p): return opening(p,hatv(p),.400,.330)
def hatk_c(p,N,A,cv):
    d,u=hu(p); k,_=VEL(p,N,A,cv); a=np.arctan2(p[:,0]-.02,-(p[:,1]-.10)); m=np.zeros(len(p),np.float32)
    for (z0,n,r0,R0) in ((.985,9,.075,.545),(1.165,7,.055,.39)): U_=a*n/(2*PI)+.5*(n==7); f=U_-np.floor(U_)-.5; m=np.maximum(m,sm(.005,-.002,flake2(f*2*PI*R0/n,(p[:,2]-z0)*1.15,r0))*(p[:,2]>.8)*(u<.42))
    m=np.maximum(m,sm(.020,.013,np.abs(np.modf(u*9)[0]-.5)*.10+.0*u)*(u>.42)*1.); K=mix(rgb('E8D2C0'),rgb('FFFFFF'),sm(-.4,.7,N[:,2])); k=mix(k,K,m); lo=p[:,2]<.70; kk,_=velv('1E7A48','0A3018')(p,N,A,cv); k=np.where(lo[:,None],kk,k); i_=inside(p); return mix(k,rgb('0C2A18'),i_),K*(m*(1-i_)*.30*(~lo))[:,None]
def brimf(p): q=p-V(0,.05,0); r=np.sqrt(q[:,0]**2+q[:,1]**2); a=np.arctan2(q[:,0],-q[:,1]); z=p[:,2]-.745+.09*np.cos(a)*-1; R=.560*np.sqrt(np.maximum(1-((p[:,2]-.46)/.66)**2,.05)); return furr(np.sqrt(((r-R-.020)*.86)**2+(z*.80)**2)-.092,p,.030)*.75
def flap(p): q=mir(p); r=(q-V(.500,-.02,.24)); rr=np.sqrt((r[:,1]/.235)**2+(r[:,2]/.330)**2); e=(rr-1)*.22; e=np.maximum(e,q[:,2]-.60); x=q[:,0]-(.545-.30*r[:,1]**2-.42*np.clip(-r[:,2],0,1)**1.6*.5); return np.maximum(np.abs(x)-.034,e)*.85-.006
fkf,fkc=knit(flap,lambda p:(.55-p[:,2],(mir(p)[:,1])*2*PI/ (36*.046)),36,.042,rows(['r','w',('g',DOT,2),'w','r','r','r','r','r'],36),.012)
UH=[Shape(hatk,hatk_c),Shape(brimf,FLEECE),Shape(fkf,fkc,0.,(0,-.02,.24),(.64,.28,.36))]
F_f=np.stack([V(1,0,0),V(0,0,1),V(0,-1,0)],-1).astype(np.float32)
def STAR(c,r,th,R=F_f,k=.46): return cut(slab(star2(r,5,k),c,R,th,GOL,rd=.007,puff=.10),'C8741A','FFC84A','FFF6CC',r*.10,r*.40,.75)
UH+=[STAR((.625,.765,.86),.150,.030),STAR((0,-.640,.800),.115,.026)]
for ang_ in (.35,PI-.35): d=V(np.cos(ang_),-.10,np.sin(ang_)*.35); d/=np.linalg.norm(d); c=V(np.cos(ang_)*.10,-.625,.775); UH.append(leaflet(lk([tuple(c),tuple(c+d*.10+V(0,-.03,.02)),tuple(c+d*.20+V(0,0,.02)),tuple(c+d*.28+V(0,.06,.0))],.066,.018,HOL,160.+ang_,False,(0,-.3,1.)),'D8FFB0',0.,7,1.4,.008))
# a string of coloured lights wound up the hat
LC_=['FF4A3A','FFC43A','4CFF8A','4AB8FF','FF6AD0']; bulb=lambda h:(lambda p,N,A,cv:(lambda k:(k,k*.95))(mix(rgb(h),rgb('FFFFFF'),.75*sm(.55,.95,N[:,2]*.7-N[:,1]*.5))))
def hpt(u,a): i=np.interp(u,HL,np.arange(len(HP))); c=np.array([np.interp(u,HL,HP[:,k]) for k in range(3)]); e=np.array([np.interp(min(u+.03,1),HL,HP[:,k])-np.interp(max(u-.03,0),HL,HP[:,k]) for k in range(3)]); e/=np.linalg.norm(e); o=np.cross(e,V(0,-1,.2)); o/=np.linalg.norm(o); w=np.cross(e,o); return c+(o*np.cos(a)+w*np.sin(a))*(float(HR_(u))+.022)
WR_=[hpt(u,u*24.) for u in np.linspace(.20,.88,34)]; UH.append(rhorn([tuple(x) for x in WR_],.012,.012,lambda p,N,A,cv,u:(rgb('0E4A24')*(.7+.5*sm(-.4,.8,N[:,2]))[:,None],G0(p)),0,0,False,1,1.,4,1))
for i,u in enumerate(np.linspace(.21,.87,15)): c=hpt(u,u*24.); UH.append(orb(tuple(c+(c-np.array([np.interp(u,HL,HP[:,k]) for k in range(3)]))*.05),.036,bulb(LC_[i%5]),None,7))
rs=np.random.RandomState(3)
# the plaits and their tassels
def braid(P,r,c1,c2,wt=None):
    C_=np.array(curve(P,8),np.float32); o=[]
    for k in range(3):
        u=np.linspace(0,1,len(C_)); a=u*13+k*2*PI/3; T=C_+np.stack([np.sin(a)*r*.95,np.sin(2*a)*r*.45,u*0],-1); o.append(rhorn([tuple(x) for x in T[::2]],r*.80,r*.80,(lambda cc:lambda p,N,A,cv,u:wool(cc)(p,N,A,cv))((c1,c2,c1)[k]),0,0,True,2,1.,5,2))
    return o
UH+=braid([(.555,-.05,-.03),(.600,-.10,-.16),(.600,-.16,-.33)],.032,'r','w')
UH+=[lk([(.600,-.165,-.32),(.610+.02*np.cos(a),-.18+.02*np.sin(a),-.40),(.612+.05*np.cos(a),-.19+.05*np.sin(a),-.49)],.034,.030,[(0,'A81E1C'),(.5,'F04A3C'),(1.,'FF8A6A')],60.+i,True,(float(-np.sin(a)),float(np.cos(a)),0.)) for i,a in enumerate(np.arange(4)*PI/2+.4)]+[Shape(lambda p:torus(mir(p),(.602,-.165,-.335),.030,.016,None,2),wool('y'),0.,(0,-.165,-.335),(.66,.06,.03))]
# ================================================================ the sack of gifts and the little tree in it
SC_=V(0,.600,-.06); BUR=hide('8A5E34','3A2210',3.,12.)
def sack(p): q=p-SC_; a=np.arctan2(q[:,0],q[:,1]); d=ell(q,(0,0,-.03),(.375,.345,.390)); d=U(d,cap(q,(0,0,.20),(0,.02,.40),.270,.255),.10); d=d-.014*np.sin(a*9+3*fbm(p,3,2,2))*sm(-.15,.25,q[:,2]); return np.maximum(S(d,ell(q,(0,.02,.46),(.225,.225,.14)),.02),q[:,2]-.400)*.85
def sack_c(p,N,A,cv):
    q=p-SC_; a=np.arctan2(q[:,0],q[:,1]); k,_=VEL(p,N,A,cv); m=sm(.006,-.003,flake2(q[:,0]*1.,q[:,2]+.02,.235))*(N[:,1]>.1); K=mix(rgb('E8D2C0'),rgb('FFFFFF'),sm(-.4,.7,N[:,2]+.5*N[:,1])); k=mix(k,K,m); i_=sm(.02,.0,ell(q,(0,.02,.46),(.225,.225,.14))); return mix(k,rgb('3A0A0E'),i_*(q[:,2]>.30)),K*(m*.34)[:,None]
def sackt(p): q=p-SC_; return furr(np.sqrt((np.hypot(q[:,0],q[:,1]-.02)-.262)**2+(q[:,2]-.400)**2)-.050,p,.024)*.8
def sackr(p): q=p-SC_; return np.sqrt((np.hypot(q[:,0],q[:,1]-.01)-.292)**2+(q[:,2]-.265)**2)-.024-.006*np.sin(np.arctan2(q[:,0],q[:,1])*26+q[:,2]*90)
UY=[Shape(sack,sack_c,0.,tuple(SC_),(.42,.40,.46)),Shape(sackt,FLEECE,0.,tuple(SC_+V(0,.02,.40)),(.36,.36,.10)),Shape(sackr,GOL,0.,tuple(SC_+V(0,0,.265)),(.36,.36,.07))]
def gift(c,h,R,h1,h2):
    A_,B_=rgb(h1),rgb(h2); h=V(*h)
    def col(p,N,A,cv): q=loc(p,c,R); x=np.abs(q); f=np.abs(N@R); ax=f.argmax(-1); w=.20*float(h.min())*1.2; m=np.zeros(len(p),bool); m|=(ax==2)&((x[:,0]<w)|(x[:,1]<w)); m|=(ax==0)&(x[:,1]<w); m|=(ax==1)&(x[:,0]<w); t=.72+.40*sm(-.5,.8,N[:,2]*.6+N[:,1]*.3); dt=(ln(np.modf(q/.052+20.5)[0]-.5)<.24)&~m; k=np.where(m[:,None],B_,np.where(dt[:,None],A_*.6+.4,A_)); return np.clip(k*t[:,None],0,1),k*(m*.35)[:,None]
    s=Shape(lambda p:box(p,c,tuple(h),.010,R),col,0.,c,(float(ln(h[None])[0])+.02,)*3); v=np.array([[x,y,z] for x in (-1,1) for y in (-1,1) for z in (-1,1)],np.float32)*h*1.02; t=np.array([(0,1,3),(0,3,2),(4,6,7),(4,7,5),(0,4,5),(0,5,1),(2,3,7),(2,7,6),(0,2,6),(0,6,4),(1,5,7),(1,7,3)],np.int32); s.low=(v@R.T.astype(np.float32)+V(*c),t); return s
RBN=[(0,'B8860B'),(.4,'FFD050'),(1.,'FFF4C0')]
for c,h,R,h1,h2 in (((-.170,.650,.450),(.125,.110,.125),rot(.25,.20,.4),'1E9A52','FFE27A'),((.190,.560,.420),(.100,.100,.110),rot(-.2,-.3,.2),'3A7CF0','FFFFFF'),((.150,.780,.395),(.095,.090,.085),rot(.5,.1,-.5),'F0E6D0','E0202E')):
    R=R.astype(np.float32); UY.append(gift(c,h,R,h1,h2)); t=V(*c)+R[:,2]*(h[2]+.004)
    for sg in (1,-1): UY.append(lk([tuple(t),tuple(t+R[:,0]*sg*.05+R[:,2]*.055),tuple(t+R[:,0]*sg*.105+R[:,2]*.040),tuple(t+R[:,0]*sg*.115+R[:,2]*.005)],.034,.018,RBN if h2!='E0202E' else [(0,'7A0A14'),(.5,'E0202E'),(1.,'FF8A7A')],170.+sg,False,tuple(R[:,1])))
CAN=lambda p,N,A,cv,u:(lambda k:(k,G0(p)))(mix(rgb('FFF6EC'),rgb('E0202E'),sm(.16,.22,np.abs(np.modf(u*7+20)[0]-.5)))*(.75+.35*sm(-.5,.8,N[:,2]))[:,None]); UY.append(rhorn([(-.02,.500,.25),(-.04,.500,.50),(-.05,.490,.60),(-.12,.500,.68),(-.20,.510,.63),(-.21,.510,.56)],.034,.034,CAN,0,0,False,4,1.,6,2))
# the tree: four skirts of needles, snow on their tips, lights, a star
TB=V(.02,.735,.33); TA=V(-.02,.16,1.); TA/=np.linalg.norm(TA); RT_=frame_z(TA,(0,-1,0))
def tree(p):
    q=(p-TB)@RT_; r=np.hypot(q[:,0],q[:,1]); a=np.arctan2(q[:,0],q[:,1]); d=np.full(len(p),9.,np.float32); w=np.zeros(len(p),np.float32)
    for k,(z0,R0,H) in enumerate(((.10,.270,.30),(.26,.222,.27),(.41,.168,.24),(.54,.115,.24))): t=(q[:,2]-z0)/H; n=11-k; z_=.045*np.abs(np.modf(a*n/(2*PI)+k*.5+20)[0]-.5)*2; e=np.maximum((r-R0*(1-np.clip(t,-.2,1))**.85-.0)*.72,(z0+z_-q[:,2])*.8); g=e<d; d=np.where(g,e,d); w=np.where(g,q[:,2]-z0-z_,w)
    return d,w
def tree_c(p,N,A,cv): d,w=tree(p); st=fbm(p*V(1,1,.45),44,3,2); k=ramp(HOL,.18+.55*st+.30*sm(-.3,.8,N[:,2])); sn=sm(.052,.030,w+.030*(st-.5)); return mix(k,rgb('F4FBFF'),sn*.9),G0(p)
UY+=[Shape(lambda p:tree(p)[0],tree_c,0.,tuple(TB+TA*.42),(.33,.33,.46)),STAR(tuple(TB+TA*.835),.115,.030,F_f,.46)]
j=0
for z0,R0,H,n in ((.10,.270,.30,6),(.26,.222,.27,5),(.41,.168,.24,4),(.54,.115,.24,3)):
    for i in range(n): a=2*PI*(i+.5*(j%2))/n+z0*3; t=.26; q=V(np.sin(a)*(R0*(1-t)**.85+.012),np.cos(a)*(R0*(1-t)**.85+.012),z0+H*t); UY.append(orb(tuple(TB+RT_@q),.030,bulb(LC_[(i+j)%5]),None,6))
    j+=1
UY+=[Shape(lambda p:box(p,(0,.235,.05),(.17,.035,.13),.025),LTR,0.,(0,.235,.05),(.20,.07,.16))]
QU={'UBody':PT(UB,(-.88,-.46,-.01),(.88,.50,1.40),.0074,12000,1.2,.016,aow=.6,locks=UB),'UHat':PT(UH,(-.74,-.80,-.56),(.84,1.00,1.72),.0112,4600,1.2,.024,aow=.6,locks=UH),'USack':PT(UY,(-.46,.16,-.58),(.46,1.12,1.26),.0092,2600,1.05,.020,aow=.5,locks=UY)}
if __name__=='__main__': build_set(QU,'yule',sys.argv,('hero_knight',),{'UHat':1.241,'USack':.973},('UBody',))
