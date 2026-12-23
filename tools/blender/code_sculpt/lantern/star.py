"""Starweave (Feat): a stargazer in a robe cut from the night. WBody = the robe, its stars joined up in gold, WHood = a hood with an orrery
turning round it (two gold rings and their planets), WMoon = a great crescent moon at the back with stars hung from it."""
from cloth import *
GLD=metal('FFD45C','7A4A10',4.); NI=('2C2A78','080818')
def night(s=0.,g=1.,sc=1.,u=None):
    """the night sky: indigo deepening down, a drift of violet light, small stars, a few joined by gold lines"""
    rs=np.random.RandomState(int(s)+3); 
    def c(p,N,A,cv):
        t=sm(-.7,.9,N[:,2]*.6-N[:,1]*.35+.25*(fbm(p,6,s,2)-.5)); k=mix(rgb(NI[1]),rgb(NI[0]),t); nb=sm(.50,.78,fbm(p*V(1,1,.7),4.2,s+5,3)); k=mix(k,rgb('7A3CC8'),nb*.55); k=mix(k,rgb('3C7CE0'),.35*sm(.55,.8,fbm(p,5.,s+9,3))); gl=rgb('6A3CC0')*(nb*.22)[:,None]
        a=np.arctan2(p[:,0],-p[:,1]) if u is None else u(p)[0]; v=p[:,2] if u is None else u(p)[1]; q=np.stack([a*.27,v],-1)/(.085*sc); b=np.floor(q); best=np.zeros(len(p),np.float32); ln_=np.full(len(p),9.,np.float32)
        def at(o): return o+.25+.5*np.stack([hsh(o[:,0]*3.1+o[:,1]*7.7,s+1),hsh(o[:,0]*5.3+o[:,1]*2.9,s+2)],-1)
        for i in (-1,0,1):
            for j in (-1,0,1):
                o=b+np.array([i,j],np.float32); h=hsh(o[:,0]*9.1+o[:,1]*4.3,s+7); c_=at(o); d=q-c_; r=ln(d); R=.10+.20*(h>.72)+.05*h; sp=np.maximum(1-(np.abs(d[:,0])*np.abs(d[:,1])*60+r/R*.9),0)*(h>.30); best=np.maximum(best,np.clip(sp*1.8,0,1))
                o2=o+np.array([1,(1 if True else 0)],np.float32)*np.stack([np.ones(len(o)),np.where(hsh(o[:,0]*2.7+o[:,1]*8.1,s+4)>.5,1,0)],-1); on=(hsh(o[:,0]*4.4+o[:,1]*6.6,s+8)>.76); c2=at(o2); ab=c2-c_; f=np.clip(((q-c_)*ab).sum(-1)/((ab*ab).sum(-1)),0,1); e=ln(q-c_-f[:,None]*ab); ln_=np.minimum(ln_,np.where(on,e,9.))
        m=sm(.030,.014,ln_)*.8; k=mix(k,rgb('E8B84A'),m); k=mix(k,rgb('FFF8DC'),best); return k,gl+(rgb('E0A030')*(m*.30)[:,None]+rgb('FFF0C0')*(best*.85)[:,None])*g
    return c
def band(base,F,w=.020,col=GLD):
    def c(p,N,A,cv): k,g=base(p,N,A,cv); e=F(p); m=sm(w,w*.8,np.abs(e)); b,_=col(p,N,A,cv); return mix(k,b,m),g*(1-m)[:,None]
    return c
def rb(p): r=np.sqrt(p[:,0]**2+(p[:,1]*1.08)**2); a=np.arctan2(p[:,0],-p[:,1]); return r,a
def robe(p):
    r,a=rb(p); z=p[:,2]; R=np.interp(z,[0,.06,.12,.40,.64,.72,1.0,1.12,1.18],[.40,.395,.372,.305,.246,.236,.232,.205,.170])+.015*np.sin(a*7)*sm(.72,.30,z); gap=np.clip(.44-z,0,1)*.42; e=np.where(np.abs(a)<1.,(gap-np.abs(a))*.25,-9); return np.maximum(np.maximum(np.maximum(r-R,-(r-R+.030)*(z<.62)-9*(z>=.62)),np.maximum(z-1.185,.050+.012*np.cos(a*7)-z)),np.where(z<.46,e,-9))*.72
def robe_e(p): r,a=rb(p); z=p[:,2]; gap=np.clip(.44-z,0,1)*.42; return np.minimum(np.abs(z-.082-.012*np.cos(a*7)),np.where(z<1.05,np.abs((np.abs(a)-gap)*.26-.004)*(1.) if True else 9,9.)*np.where(np.abs(a)<1,1,99))
rwt=lambda P:(lambda t,a,b:{k:a.get(k,0)*(1-t)+b.get(k,0)*t for k in set(a)|set(b)})(sm(.70,.58,P[:,2]),torso(P),skirt(P))
def slv(p): q=mir(p); s,r,a=axis(q,EL,WR); d=arms(p)-.012; R=.112+.30*np.clip(s,0,1); e=np.maximum(np.maximum(np.abs(r-R)-.015,-s-.02),s-.205-.030*np.cos(a)); return U(np.maximum(d,s-.06),e*.85,.02)
us=lambda p:(lambda s,r,a:(a*.42,s*1.1+1))(*axis(mir(p),*AS))
SUIT=night(2.); SKN=hide('3A3480','0E0C2C',5.,8.)
WB=[Part(robe,band(night(1.),robe_e,.017),rwt),Part(slv,band(night(4.,1.,.9,us),lambda p:(lambda s,r,a:s-.190-.030*np.cos(a))(*axis(mir(p),EL,WR)),.017),ARM),Part(lambda p:legs(p)+.010,SKN,leg_wt),Part(paw,hide('F2D8A8','A87838',4.,8.),HAND),Part(lambda p:U(wboot(p,-.004),cap(mir(p),(.172,-.20,.055),(.172,-.285,.085),.050,.022),.03),band(SKN,lambda p:p[:,2]-.165,.018),FOOT)]
WB+=[P_(rhorn([(.172,-.26,.085),(.172,-.325,.115),(.172,-.330,.175),(.172,-.280,.185)],.026,.010,lambda p,N,A,cv,u:GLD(p,N,A,cv),0,0,True,5,sides=6),FOOT)]
def cape(p): r=np.sqrt(p[:,0]**2+(p[:,1]*1.02)**2); a=np.arctan2(p[:,0],-p[:,1]); s=1.215-p[:,2]; R=.165+.66*np.clip(s,0,1)**.82*(.80+.20*np.abs(np.sin(a))); u=np.abs(np.modf(a*8/(2*PI)+20)[0]-.5)*2; return np.maximum(np.abs(r-R)-.014,np.maximum(-s,s-.115-.075*(1-u)))*.72
def cape_c(p,N,A,cv): a=np.arctan2(p[:,0],-p[:,1]); s=1.215-p[:,2]; u=np.abs(np.modf(a*8/(2*PI)+20)[0]-.5)*2; k,g=night(6.,1.,.8)(p,N,A,cv); m=sm(.026,.020,.115+.075*(1-u)-s); b,_=GLD(p,N,A,cv); return mix(k,b,m),g*(1-m)[:,None]
WB+=[Part(cape,cape_c,shoulder,0.,(0,0,1.11),(.52,.48,.15)),Part(lambda p:np.maximum(np.abs(np.sqrt(p[:,0]**2+(p[:,1]*1.12)**2)-.250)-.016,np.abs(p[:,2]-.690)-.046)*.9-.004,band(C('5A2A8C','2A1048',10),lambda p:np.abs(p[:,2]-.690)-.038,.010),w1('hips'))]
F0=np.stack([V(1,0,0),V(0,0,1),V(0,-1,0)],-1).astype(np.float32)
CRT=[(-1.75,.52,.050),(-1.20,.47,.075),(-1.05,.60,.038),(-.62,.50,.055),(-.18,.44,.085),(.05,.59,.040),(.42,.51,.060),(.86,.45,.050),(1.02,.58,.060),(1.42,.50,.045),(1.85,.55,.035)]
def crater(p):      # (centre angle from the bottom, how far out, size): a dished ring with a lit lip
    o=np.zeros(len(p),np.float32); l=o.copy()
    for a,r,s in CRT: d=np.hypot(p[:,0]-np.sin(a)*r,p[:,2]-.26+np.cos(a)*r)/s; o=np.maximum(o,sm(1.,.82,d)); l=np.maximum(l,sm(.22,.06,np.abs(d-1.08)))
    big=(np.abs(p[:,1]-.42)<.2); return o*big,l*big*(1-o)
MOONC=lambda p,N,A,cv:(lambda t,cr:(mix(rgb('E0962A'),rgb('FFF4C4'),t)*(1-cr[:,None])+rgb('D08E2E')*cr[:,None],mix(rgb('E0962A'),rgb('FFF4C4'),t)*(.42-.2*cr)[:,None]))(sm(-.6,.8,N[:,2]*.6-N[:,1]*.25+.35*(fbm(p,4,3,3)-.5)+.3*cv+.7*crater(p)[1]),crater(p)[0]*.62)
STC=lambda s,w:cut(s,'D07A12','FFCE48','FFFBE0',w*.5,w*1.3,.55)
WB+=[P_(slab([(y*1.,-x*1.) for x,y in moon2(.092)],(0,-.285,.690),F0,.020,MOONC,rd=.006),w1('hips')),P_(STC(slab(star2(.034),(.040,-.292,.690),F0,.014,GLD,rd=.003),.012),w1('hips'))]
WB+=[Part(lambda p:un([cap(mir(p),(.105,-.265,.655),(.125,-.315,.42),.012,.010)]),GLD,skirt,0.,(0,-.29,.54),(.15,.06,.14))]+[P_(STC(slab(star2(.046,5,.45,.3),(.127,-.325,.385),F0,.014,GLD,True,.003),.016),skirt)]
# ================================================================ the hood and its orrery
def wh(p): d=hdome(p)-.006; d=U(d,tube(p,curve([(0,.28,.80),(0,.52,.98),(0,.78,.98),(0,.96,.78)],5),[.30,.27,.24,.21,.18,.155,.13,.105,.085,.07,.055,.045,.04,.035,.03,.03][:16],.05),.10); return opening(p,d,.400,.330)
def wh_e(p): o=box(p,(0,-.62,.33),(.400,.62,.330),.15); return np.abs(o-.030)+9*(p[:,1]>-.12)
def polar(p):      # the sky laid over the head from the crown down, so no star is pulled long at the sides
    d=p-V(0,.05,.46); d=d/np.maximum(ln(d),1e-4)[:,None]; x=d[:,0]; y=d[:,1]*.80-d[:,2]*.60; z=d[:,1]*.60+d[:,2]*.80; t=np.arccos(np.clip(z,-1,1))*.60/np.maximum(np.hypot(x,y),1e-4); return x*t/.27,-y*t
wh_c0=band(night(8.,1.,1.5,polar),wh_e,.026)
def wh_c(p,N,A,cv): k,g=wh_c0(p,N,A,cv); i_=inside(p)*sm(.03,-.02,hdome(p)+.02); return mix(k,rgb('0C0A24'),i_),g*(1-i_)[:,None]
WH_=[Shape(wh,wh_c)]
def ringm(c,r,t,R,col,n=20):
    P=[tuple(V(*c)+R@V(np.cos(a)*r,np.sin(a)*r,0)) for a in np.linspace(0,2*PI,n+1)]; return rhorn(P,t,t,lambda p,N,A,cv,u:col(p,N,A,cv),0,0,False,2,1.,5,2)
OC=(0,.06,.84); R1=rot(-.36,.34,0); R2=rot(-.50,-.26,0)
WH_+=[ringm(OC,.86,.024,R1,GLD),ringm(OC,.98,.020,R2,GLD)]
def planet(h,h2,st=0.,s=0.): 
    A_,B_=rgb(h),rgb(h2)
    def c(p,N,A,cv): t=sm(-.7,.8,N[:,2]*.7-N[:,1]*.4); w=.5+.5*np.sin((N[:,2]*.9+.25*N[:,0])*st+3*fbm(p,8,s,2)); k=mix(B_,A_,t*(.6+.4*w)); k=mix(k,rgb('FFFFFF'),.7*sm(.88,.96,N@V(-.3,-.35,.88))); return k,k*.32
    return c
def orb(c,r,col): 
    v,t=lathe_mesh([(0,-r),(r*.52,-r*.88),(r*.90,-r*.50),(r*1.03,0),(r*.90,r*.50),(r*.52,r*.88),(0,r)],11); s=Shape(lambda p:sph(p,c,r),col,0.,c,(r+.02,)*3); s.low=(v.astype(np.float32)+V(*c),t); return s
on=lambda R,r,a:tuple(V(*OC)+R@V(np.cos(a)*r,np.sin(a)*r,0))
WH_+=[orb(on(R1,.86,-.12),.115,planet('FFB64A','B0481A',9.,1.)),orb(on(R1,.86,2.35),.085,planet('6AE0D8','186A88',7.,2.)),orb(on(R2,.98,-2.25),.095,planet('8AA8FF','2C3CB0',6.,3.)),orb(on(R2,.98,.75),.130,planet('F0A8E8','8A3CA8',10.,4.))]
SR=on(R2,.98,.75); WH_+=[ringm(SR,.205,.020,rot(.5,.35,0),metal('FFE9A8','B07A20',3.),12)]
WH_+=[STC(slab(star2(.135),(0,-.600,.830),face_((0,-1,.22)) if False else F0@np.array([[1,0,0],[0,.975,.22],[0,-.22,.975]],np.float32),.030,GLD,rd=.008),.045),STC(slab(star2(.10,5,.45,.2),(0,.985,.66),F0,.026,GLD,rd=.007),.034)]
# ================================================================ the moon
RM=np.stack([V(1,0,0),V(0,-.12,.993),V(0,-.993,-.12)],-1).astype(np.float32)
WM=[slab(moon2(.62,18,.62,.36,2.25),(0,.42,.26),RM,.045,MOONC,rd=.022,puff=.06),Shape(lambda p:box(p,(0,.245,.04),(.09,.05,.12),.03),GLD,0.,(0,.245,.04),(.11,.07,.14))]
for x,L,r,s in ((.50,.30,.085,1.),(.30,.52,.070,2.),(.0,.36,.090,3.)):
    zt=.26-np.sqrt(max(.62**2-x*x,0))+.03 if x<.55 else 0; zt=.26-np.sqrt(.62**2-x*x)*(.98); y=.43+.12*abs(zt-.26); WM+=[Shape(lambda p,x=x,y=y,zt=zt,L=L:cap(mir(p),(x,y,zt),(x,y+.03,zt-L*.55),.008),GLD,0.,(0,y,zt-L*.3),(x+.03,.05,L*.3+.03)),STC(slab(star2(r,5,.45,s),(x,y+.03,zt-L*.55-r*.8),F0,.022,GLD,x>0,.006),r*.34)]
QW={'WBody':PT(WB,(-.90,-.54,-.01),(.90,.52,1.30),.0074,12000,1.15,.016,aow=.6,locks=WB),'WHood':PT(WH_,(-1.20,-1.10,-.36),(1.20,1.20,1.60),.0125,3800,1.2,.024,aow=.6,locks=WH_),'WMoon':PT(WM,(-.72,.12,-.80),(.72,.72,.98),.0092,700,.95,.034,aow=.4,locks=WM)}
if __name__=='__main__': build_set(QW,'star',sys.argv,('hero_knight',),{'WHood':1.241,'WMoon':.973},('WBody',))
