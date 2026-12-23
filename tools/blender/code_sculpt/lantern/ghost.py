"""Ghostwalk (Feat): somebody who wouldn't stay buried. GBody = a torn burial shroud with shackles and broken chains, GHood = a round
ghost's head for a hood, its tail curling off behind to a wisp of light, GBack = torn tails and the ball the chain was for."""
from cloth import *
PAL=('EAFBF2','7FA8A6'); GL='7CFFD8'
def sheet(s=0.,z0=.30,z1=.0,amt=1.):
    """old linen, cold in the folds, that burns away to light at its lower edge"""
    def c(p,N,A,cv):
        n=fbm(p*V(1,1,.6),7,s,3); w=.5+.5*np.sin((p[:,0]+p[:,1]*.6)*210)*np.sin(p[:,2]*210); k=mix(rgb('4A8A8C'),rgb('D2FBEA'),sm(-.5,.75,N[:,2]*.55-N[:,1]*.35+1.1*(n-.5)+.4*cv)); k=k*(.95+.06*w)[:,None]; k=mix(k,rgb('8FA088'),.45*sm(.60,.72,fbm(p,5,s+4,3))); t=sm(z0,z1,p[:,2]+.10*(fbm(p,9,s+2,2)-.5))*amt; k=mix(k,rgb('A8FFE4'),t*.85); return k,rgb('3CE0B4')*(t*.55)[:,None]
    return c
LIN=sheet(1.); IRON=metal('8C98A4','2A3038',5.); RUST=lambda p,N,A,cv:(lambda k:(mix(k,rgb('8A4A26'),.7*sm(.52,.66,fbm(p,13,3,3))),G0(p)))(IRON(p,N,A,cv)[0]); COLD=hide('8FC8C0','2E5E66',3.,8.)
def robe(p):
    r=np.sqrt(p[:,0]**2+(p[:,1]*1.08)**2); a=np.arctan2(p[:,0],-p[:,1]); z=p[:,2]; R=np.interp(z,[0,.10,.40,.64,.72,1.0,1.12,1.18],[.36,.355,.300,.246,.236,.232,.205,.170])+.013*np.sin(a*8+2*np.sin(z*5))*sm(.75,.45,z)+.005*np.sin(a*17+z*9)*sm(.7,.3,z); tat=.055+.050*np.abs(np.sin(a*4.5+.6))+.035*np.sin(a*13+1); return np.maximum(np.maximum(r-R,-(r-R+.030)*(z<.62)-9*(z>=.62)),np.maximum(z-1.185,tat-z))*.72
def wrap_(p,N,A,cv):      # strips of cloth wound round the chest
    k,g=LIN(p,N,A,cv); a=np.arctan2(p[:,0],-p[:,1]); m=sm(.70,.74,p[:,2])*sm(1.13,1.10,p[:,2]); u=(p[:,2]+.035*np.sin(a+1.1)+.018*np.sin(2*a))/.058; f=np.modf(u+20)[0]; k=k*(1-.45*m*sm(.12,.0,f)-.12*m*hsh(np.floor(u),3.))[:,None]; return k,g
def slv(p):      # wide sleeves, open and torn at the hand
    q=mir(p); s,r,a=axis(q,EL,WR); d=arms(p)-.012; R=.112+.24*np.clip(s,0,1); e=np.maximum(np.maximum(np.abs(r-R)-.013,-s-.02),s-.215-.030*np.sin(a*5)-.015*np.sin(a*11)); return U(np.maximum(d,s-.06),e*.85,.02)
def slc(p,N,A,cv): k,g=LIN(p,N,A,cv); s,r,a=axis(mir(p),EL,WR); t=sm(.13,.25,s); return mix(k,rgb('A8FFE4'),t*.75),rgb('3CE0B4')*(t*.45)[:,None]
rwt=lambda P:(lambda t,a,b:{k:a.get(k,0)*(1-t)+b.get(k,0)*t for k in set(a)|set(b)})(sm(.70,.58,P[:,2]),torso(P),skirt(P))
GB=[Part(robe,wrap_,rwt),Part(slv,slc,ARM),Part(lambda p:legs(p)+.012,COLD,leg_wt),Part(paw,COLD,HAND),Part(lambda p:wboot(p,-.010),COLD,FOOT)]
def cowl(p): r=np.sqrt(p[:,0]**2+(p[:,1]*1.02)**2); a=np.arctan2(p[:,0],-p[:,1]); s=1.215-p[:,2]; R=.165+.62*np.clip(s,0,1)**.8*(.8+.2*np.abs(np.sin(a))); return np.maximum(np.abs(r-R)-.013+.004*np.sin(a*9),np.maximum(-s,s-.155-.040*np.abs(np.sin(a*3.5+.4))-.018*np.sin(a*9)))*.75
GB+=[Part(cowl,sheet(4.,1.06,1.0,.5),shoulder,0.,(0,0,1.11),(.50,.46,.14)),Part(lambda p:torus(p*V(1,1.12,1)+np.stack([p[:,0]*0,p[:,0]*0,.10*p[:,0]],-1),(0,0,.700),.252,.017,None,2),C('5A6A58','222E2A',12),w1('hips'))]
CU=frame_of(EL,WR)
GB+=[Part(lambda p:(lambda s,r,a:np.maximum(np.abs(r-.098)-.017,np.abs(s-.200)-.030)-.004)(*axis(mir(p),EL,WR)),RUST,FORE,0.,(0,0,.78),(.66,.17,.15))]
wr=V(*pt(EL,WR,.80)); GB+=chain([tuple(wr+V(.02,-.09,-.06)),tuple(wr+V(.04,-.13,-.16)),tuple(wr+V(.05,-.11,-.29))],RUST,.026,.0095,.014,FORE,mirror=True)
GB+=chain([(-.27,-.06,.74),(-.15,-.265,.665),(.05,-.290,.600),(.20,-.255,.575),(.30,-.10,.60),(.31,.05,.63)],RUST,.026,.0095,.014,skirt)+[Part(lambda p:box(p,(-.155,-.300,.620),(.050,.026,.052),.012),metal('E8C36A','6A4412',4.),skirt,0.,(-.155,-.30,.62),(.07,.05,.07)),Part(lambda p:np.maximum(torus(p,(-.155,-.300,.680),.032,.011,None,1),.672-p[:,2]),IRON,skirt,0.,(-.155,-.30,.69),(.05,.02,.04)),Part(lambda p:np.minimum(ln((p-V(-.155,-.330,.628))*V(1,.6,1))-.013,box(p,(-.155,-.330,.605),(.006,.012,.020),.002)),glow('101010','000000',0.),skirt,0.,(-.155,-.33,.615),(.03,.03,.04))]
# ================================================================ the hood
TIP=[(0,.20,.84),(0,.36,1.02),(.02,.56,1.16),(.05,.80,1.20),(.08,.98,1.08),(.08,1.00,.92)]; TR=[.36,.250,.165,.110,.066,.030]
def gcone(p): P=curve(TIP,6); return tube(p,P,list(np.interp(np.linspace(0,5,len(P)),range(6),TR)),.05)
def ghd(p): 
    a=np.arctan2(p[:,0],-(p[:,1]-.05)); low=ell(p,(0,.07,.34),(.590+.10*0,.590,.70)); d=U(hdome(p)-.012,low,.05); d=U(d,gcone(p),.10); w=.010*np.sin(a*9+3*np.sin(p[:,2]*4))*sm(.75,.2,p[:,2]); return d-w
def gh(p):
    a=np.arctan2(p[:,0],-(p[:,1]-.05)); d=S(ghd(p),ell(p,(0,.02,.36),(.515,.520,.56)),.02); d=S(d,box(p,(0,-.62,.27),(.405,.62,.375),.17),.03); return np.maximum(d,-.22+.055*np.abs(np.sin(a*4.5))+.030*np.sin(a*11)-p[:,2])
def gface(p):
    q=mir(p); e=np.sqrt(((q[:,0]-.185-.02*(q[:,2]-.86))/.088)**2+((q[:,2]-.880)/.120)**2)-1; m=np.sqrt((p[:,0]/.060)**2+((p[:,2]-.735)/.038)**2)-1; return e,m
def gh_c(p,N,A,cv):
    k,g=sheet(2.,-.02,-.26,.9)(p,N,A,cv); e,m=gface(p); fr_=p[:,1]<-.15; d=np.minimum(e,m*.6); in_=sm(.06,-.04,d)*fr_; k=mix(k,rgb('6FA39E'),sm(.45,.05,d)*fr_*.55); k=mix(k,rgb('071416'),in_)
    q=mir(p); pu=sm(1.,.72,np.sqrt(((q[:,0]-.195)/.030)**2+((q[:,2]-.905)/.040)**2))*fr_; k=mix(k,rgb('D8FFF2'),pu); g=g*(1-in_)[:,None]+rgb(GL)*(pu*.9)[:,None]
    st=np.abs(p[:,0]+.03*np.sin(p[:,2]*9)); z=(p[:,1]>.2); s_=sm(.010,.005,st)*z; t=sm(.030,.024,st)*sm(.08,.14,np.abs(np.modf(p[:,2]/.085+20)[0]-.5))*0+sm(.034,.028,st)*sm(.09,.05,np.abs(np.modf((p[:,2]+p[:,1]*.4)/.085+20)[0]-.5))*z; k=mix(k,rgb('2C4A4C'),np.maximum(s_,t*.9)); i_=sm(.03,-.01,ell(p,(0,.02,.36),(.515,.520,.56))); return mix(k,rgb('1C3438'),i_),g*(1-i_)[:,None]
WISP=lambda p,N,A,cv:(lambda t:(mix(rgb('2CD8A8'),rgb('F2FFF8'),t),mix(rgb('2CD8A8'),rgb('E0FFF0'),t)*.85))(sm(-.4,.8,.7*N[:,2]*0+cv*.5+1.2*(fbm(p,9,3,2)-.2)))
def lit2(sh,o,L,a='1FBF94',b='9CFFE0',c_='F6FFFB'):
    O=V(*o); A_,B_,C_=rgb(a),rgb(b),rgb(c_)
    def col(p,N,A,cv): t=np.clip(ln(p-O)/L,0,1); k=mix(mix(C_,B_,sm(.0,.45,t)),A_,sm(.45,1.,t)); return k,k*.85
    sh.col=col; return sh
TS=[(0,'D8F4EA'),(.45,'B4E0D8'),(.75,'7CF0CC'),(.98,'E8FFF6')]
GH=[Shape(gh,gh_c)]
WC=(.08,1.01,.74)
GH+=[Shape(lambda p:sph(p,WC,.088),lambda p,N,A,cv:(rgb('F2FFFA')*np.ones((len(p),1),np.float32),rgb('B8FFE8')*np.ones((len(p),1),np.float32)*.9),0.,WC,(.10,.10,.10))]
for i,(dx,dy,L) in enumerate(((.0,.0,.30),(.09,.03,.22),(-.09,.03,.20),(.02,.10,.18),(.02,-.09,.18))): GH.append(lit2(lk([(WC[0]+dx*.6,WC[1]+dy*.6,WC[2]-.04),(WC[0]+dx*1.1,WC[1]+dy*1.1,WC[2]+.08),(WC[0]+dx*.8,WC[1]+dy*.9,WC[2]+.10+L*.6),(WC[0]+dx*1.6+.02,WC[1]+dy*1.5,WC[2]+.08+L)],.052,.036,TS,90.+i,False),(WC[0],WC[1],WC[2]-.02),.10+L))
# ================================================================ tails and the ball
GT=[]; rs=np.random.RandomState(8)
def tail(P,w,s,mirror): 
    f=lk(P,w,.018,TS,s,mirror,(1,.1,0)); c0=f.col; z0=P[-1][2]
    def c(p,N,A,cv): k,g=c0(p,N,A,cv); t=sm(z0+.32,z0+.02,p[:,2]); return k,rgb('3CE0B4')*(t*.6)[:,None]
    f.col=c; return f
GT+=[tail([(0,.22,.16),(0,.36,-.06),(.0,.42,-.34),(.02,.60,-.66),(.0,.80,-.80)],.135,1.,False),tail([(.10,.22,.16),(.20,.34,-.04),(.28,.44,-.32),(.34,.62,-.56),(.40,.78,-.62)],.115,2.,True),tail([(.18,.18,.12),(.34,.28,-.02),(.48,.40,-.18),(.58,.56,-.34),(.66,.70,-.34)],.090,3.,True)]
BC=(.52,.56,.30)
GT+=[Shape(lambda p:sph(p,BC,.150),lambda p,N,A,cv:(lambda k,g:(mix(k,rgb('A8C8D0'),.8*sm(.90,.97,N@V(-.3,.45,.84))),g))(*RUST(p,N,A,cv)),0.,BC,(.16,.16,.16)),Shape(lambda p:torus(p,(BC[0]-.02,BC[1]-.05,BC[2]+.165),.036,.014,None,1),IRON,0.,(BC[0]-.02,BC[1]-.05,BC[2]+.165),(.06,.03,.06))]
GT+=[Shape(s.f,s.col,0.,s.c,s.h) if False else s for s in chain([(BC[0]-.02,BC[1]-.06,BC[2]+.19),(.36,.48,.42),(.20,.36,.26),(.10,.27,.06)],RUST,.034,.0125,.018)]
QG={'GBody':PT(GB,(-.90,-.52,-.01),(.90,.52,1.30),.0074,11500,1.15,.016,aow=.65,locks=GB),'GHood':PT(GH,(-.86,-.80,-.28),(.86,1.16,1.86),.0118,5000,1.2,.024,aow=.6,locks=GH),'GBack':PT(GT,(-.80,.06,-.94),(.80,.94,.62),.0090,1100,.95,.020,aow=.45,locks=GT)}
if __name__=='__main__': build_set(QG,'ghost',sys.argv,('hero_knight',),{'GHood':1.241,'GBack':.973},('GBody',))
