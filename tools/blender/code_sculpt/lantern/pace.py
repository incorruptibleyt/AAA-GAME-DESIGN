"""Pacesetter (Race): a rocket racer. RBody = a black and white racing suit with checks down the limbs and a number on the chest, RHelm =
a racing helmet with its amber visor up and silver wings, RJet = two rockets, burning."""
from cloth import *
WHT=gloss('FFFFFF','AAB2C6',2.,'FFFFFF',.35); BKK=gloss('343A48','08090E',4.,'C8D4F0',.45); CHR=metal('E8EEF8','3C4658',4.); CHD=metal('8A94A8','1C222E',7.); AMB_=lambda p,N,A,cv:(lambda t:(mix(rgb('C85A06'),rgb('FFE27A'),t),mix(rgb('C85A06'),rgb('FFE27A'),t)*.45))(sm(-.5,.85,N[:,2]*.7-N[:,1]*.35+.5*cv)); LIM='FFB52E'
fe,fk=folds(SH,HD,.25,.006),folds((.150,0,.56),(.170,0,.0),.27,.006,60.,.07)
chk=lambda u,v:np.mod(np.floor(u)+np.floor(v),2)
def two(a_,b_,F):
    """a_ where F(p) is 0, b_ where it is 1"""
    def c(p,N,A,cv): k,g=a_(p,N,A,cv); k2,g2=b_(p,N,A,cv); m=np.asarray(F(p),np.float32); return mix(k,k2,m),g*(1-m)[:,None]+g2*m[:,None]
    return c
def armf(p):      # a checked stripe down the outside of the arm, a black band above the elbow
    s,r,a=axis(mir(p),*AS); w=np.abs(a-np.pi/2*0-1.45); return np.where(np.abs(a-1.45)<.62,chk((a-1.45)/.31+20,s/.034),0.)
def legf(p): q=mir(p); a=np.arctan2(q[:,0]-.165,-q[:,1]); return np.where(np.abs(a-1.5)<.55,chk((a-1.5)/.275+20,p[:,2]/.036+20),1.)
def torf(p):
    q=mir(p); a=np.arctan2(q[:,0],-p[:,1]); side=(a>1.05)&(a<2.1); r=ln(np.stack([p[:,0],p[:,2]-.925],-1)); f=p[:,1]<0; disc=(r<.112)&f; x,z=p[:,0],p[:,2]-.925; one=(np.abs(x-.004)<.021)&(np.abs(z)<.070)|((np.abs(z+.062)<.012)&(np.abs(x)<.048))|((np.abs((x+.030)-(z-.052)*1.1)<.016)&(z>.015)&(z<.062)&(x<.01)); m=np.where(side,1.,0.); m=np.where(disc,1.,m); return np.where(one&f,0.,m)
def ringl(p,N,A,cv): k,g=two(WHT,BKK,torf)(p,N,A,cv); r=ln(np.stack([p[:,0],p[:,2]-.925],-1)); m=sm(.010,.006,np.abs(r-.116))*(p[:,1]<0); return mix(k,rgb(LIM),m),g+rgb(LIM)*(m*.4)[:,None]
RW=frame_of(EL,WR)
def kpad(p): q=mir(p); return np.maximum(ell(q,(.171,-.085,.345),(.092,.070,.088)),-(p[:,1]+.060)*0-9)
def rboot(p): return U(wboot(p,.010),np.maximum(np.abs(ln((mir(p)[:,:2]-V(.171,.012)))-.112)-.020,np.abs(p[:,2]-.225)-.045),.02)
def rboot_c(p,N,A,cv):
    k,g=two(BKK,WHT,lambda p:((p[:,1]<-.150)|(np.abs(p[:,2]-.225)<.060)&(p[:,2]>.170)).astype(np.float32))(p,N,A,cv); so=sm(.052,.046,p[:,2]); k=mix(k,rgb('F2F4F8'),so); m=sm(.010,.006,np.abs(p[:,2]-.052)); q=mir(p); sl=sm(.012,.008,np.abs((p[:,2]-.105)-.9*(p[:,1]+.02)))*(np.abs(q[:,0]-.171)>.07)*(p[:,2]>.06)*(p[:,2]<.16); m=np.maximum(m,sl); return mix(k,rgb(LIM),m),g*(1-m)[:,None]+rgb(LIM)*(m*.35)[:,None]
RB=[Part(lambda p:arms(p)-.008-fe(p),two(WHT,BKK,armf),ARM),Part(lambda p:legs(p)-.006-fk(p),two(WHT,BKK,legf),leg_wt),Part(lambda p:tor(p)-.014-.004*np.sin(p[:,2]*80)*sm(.84,.76,p[:,2]),ringl,torso),
 Part(lambda p:torus(p*V(1,1.06,1),(0,0,1.165),.150,.044,None,2),BKK,shoulder),Part(lambda p:np.maximum(np.abs(np.sqrt(p[:,0]**2+(p[:,1]*1.12)**2)-.262)-.018,np.abs(p[:,2]-.655)-.036)*.9-.004,two(BKK,WHT,lambda p:chk(np.arctan2(p[:,0],-p[:,1])*26/(2*PI)+40,(p[:,2]-.655)/.036+20)),w1('hips')),
 Part(lambda p:box(p,(0,-.265,.655),(.062,.022,.046),.012),CHR,w1('hips'),0.,(0,-.265,.655),(.08,.04,.07)),Part(lambda p:box(p,(0,-.288,.655),(.036,.010,.022),.006),AMB_,w1('hips'),0.,(0,-.288,.655),(.05,.03,.04)),
 Part(lambda p:np.maximum(ell(mir(p),(.312,.0,1.040),(.140,.158,.112),rot(0,.42,0)),-(mir(p)[:,2]+.45*(mir(p)[:,0]-.312)-1.030)),two(BKK,WHT,lambda p:(np.abs(p[:,1])<.034)*1.),shoulder,0.,(0,0,1.05),(.48,.19,.15)),
 Part(paw,BKK,HAND),Part(lambda p:(lambda s,r,a:np.maximum(np.abs(r-.098-.05*np.clip(.16-s,0,1))-.015,np.abs(s-.165)-.060))(*axis(mir(p),EL,WR))*.9,two(BKK,WHT,lambda p:(np.abs(axis(mir(p),EL,WR)[0]-.165)<.018)*1.),FORE,0.,(0,0,.82),(.64,.18,.2)),
 Part(kpad,CHD,SHIN,0.,(0,-.085,.345),(.28,.09,.10)),Part(rboot,rboot_c,FOOT)]
# a scarf in the wind would hide the number: two short tabs at the collar instead
# ================================================================ the helmet
def rd(p): return ell(p,(0,.05,.46),(.590,.610,.610))
def rh(p):
    q=mir(p); d=U(rd(p),cap(q,(.30,-.38,-.02),(.12,-.60,-.045),.140,.110),.09); d=U(d,cap(p,(-.12,-.60,-.045),(.12,-.60,-.045),.110),.03); d=opening(p,d,.415,.30) if False else S(d,ell(p,(0,.02,.38),(.520,.525,.550)),.02); d=S(d,box(p,(0,-.62,.340),(.420,.62,.310),.15),.03); d=np.maximum(d,-.155-p[:,2]+.10*sm(.0,.4,p[:,1])); spl=np.maximum(np.abs(p[:,1]-.50)-.30,np.abs(p[:,2]-.80)-.02); return d-.012*sm(.03,.0,np.abs(q[:,0]-.16))*sm(-.2,.0,p[:,1])*(p[:,2]>.5)
def rh_f(p):
    q=mir(p); s=p@DN; w=np.abs(p[:,0]); top=(p[:,2]>.62)|(p[:,1]>.2); band_=(w<.150)&top; return np.where(band_,chk(p[:,0]/.075+20,s/.090+20),np.where((w>.24+.1*sm(.0,.6,p[:,2])),0.,0.))
def rh_c(p,N,A,cv):
    k,g=two(WHT,BKK,rh_f)(p,N,A,cv); w=np.abs(p[:,0]); top=(p[:,2]>.62)|(p[:,1]>.2); m=sm(.018,.013,np.abs(w-.168))*top; k=mix(k,rgb(LIM),m); b=sm(.02,.0,.03-p[:,2]+.10*p[:,1]); kb,_=BKK(p,N,A,cv); lo=np.maximum(sm(.09,.07,p[:,2]-.14*p[:,1])*(p[:,1]>-.05),sm(-.085,-.10,p[:,2])); k=mix(k,kb,lo); ed=np.abs(box(p,(0,-.62,.340),(.420,.62,.310),.15)-.030)+9*(p[:,1]>-.12); k=mix(k,kb*.8,sm(.030,.022,ed)); i_=sm(.02,-.01,rd(p)+.055)*sm(.80,.60,p[:,2])*(ell(p,(0,.02,.38),(.520,.525,.550))<.012); return mix(k,rgb('14161E'),i_),(g+rgb(LIM)*(m*.35)[:,None])*(1-i_)[:,None]
RH=[Shape(rh,rh_c)]
VR=rot(-.62,0,0)
def vis(p):        # the visor, pushed up over the brow
    q=(p-V(0,.05,.46))@VR+V(0,.05,.46); d=np.maximum(np.abs(ell(q,(0,.05,.46),(.640,.660,.650)))-.016,np.maximum(np.abs(q[:,2]-.500)-.150+.10*np.abs(q[:,0]),q[:,1]+.05)); return d*.9
def vis_c(p,N,A,cv): q=(p-V(0,.05,.46))@VR+V(0,.05,.46); t=sm(-.16,.16,q[:,2]-.50); k=mix(rgb('B84A04'),rgb('FFD860'),t); st=sm(.030,.018,np.abs(q[:,2]-.56-.10*q[:,0]))*(q[:,0]>-.40)*(q[:,0]<.10); k=mix(k,rgb('FFFFFF'),st*.85); fr_=sm(.018,.010,np.abs(np.abs(q[:,2]-.500)-.150+.10*np.abs(q[:,0])+.012)); k=mix(k,rgb('1C202A'),fr_); return k,k*(.38*(1-fr_))[:,None]
RH+=[Shape(vis,vis_c),cylR((.600,-.02,.500),.075,.040,frame_z((1,0,0),(0,0,1)),CHR),cylR((.640,-.02,.500),.040,.022,frame_z((1,0,0),(0,0,1)),AMB_)]
WGS=[(0,'9AA6BE'),(.35,'E2E8F4'),(.8,'FFFFFF')]
for i,(dy,dz,L,w) in enumerate([(.62,.62,.62,.085),(.80,.42,.66,.088),(.90,.18,.60,.082),(.95,-.05,.48,.070)]):
    d=V(.34,dy,dz); d/=np.linalg.norm(d); o=V(.600,.03+.02*i,.56-.05*i); n_=np.cross(d,V(1,0,.2)); n_/=np.linalg.norm(n_); RH.append(leaflet(lk([tuple(o),tuple(o+d*.38*L+V(.06,0,.0)),tuple(o+d*.75*L+V(.07,0,.02)),tuple(o+d*L+V(.05,0,.05))],w,.024,WGS,1.+i,True,tuple(n_)),'9AA6C0',0.,5,1.2,.004))
# ================================================================ the rockets
JR=rot(-.32,0,0); JC=V(.165,.385,.02)
def jet(p): q=(mir(p)-JC)@JR; r=ln(q[:,:2]); z=q[:,2]; R=np.interp(z,[-.34,-.27,-.22,-.20,.14,.24,.33,.375],[.125,.098,.085,.118,.122,.100,.050,.0]); return np.maximum((r-R)*.85,-z-.34)
def jetf(p): q=(mir(p)-JC)@JR; z=q[:,2]; return np.where((z>-.02)&(z<.09),chk(np.arctan2(q[:,0],q[:,1])*12/(2*PI)+20,z/.055+20),np.where(z>.17,1.,0.))
def jet_c(p,N,A,cv): k,g=two(WHT,BKK,jetf)(p,N,A,cv); q=(mir(p)-JC)@JR; z=q[:,2]; kc,_=CHR(p,N,A,cv); m=sm(-.185,-.195,z); k=mix(k,kc,m); l=sm(.012,.008,np.minimum(np.abs(z-.105),np.abs(z+.035))); k=mix(k,rgb(LIM),l); hot=sm(.100,.060,ln(q[:,:2]))*sm(-.32,-.335,z); k=mix(k,rgb('FFF0B0'),hot); return k,g+rgb('FFC84A')*(hot*.9)[:,None]+rgb(LIM)*(l*.3)[:,None]
def low_jet():
    v,t=lathe_mesh([(0,-.34),(.128,-.34),(.100,-.27),(.088,-.22),(.122,-.20),(.126,.14),(.104,.24),(.053,.33),(0,.38)],12); v=v@JR.T+JC; return join_([(v,t),(v*V(-1,1,1),t[:,::-1].copy())])
jt=Shape(jet,jet_c,0.,(0,JC[1],JC[2]),(.32,.28,.42)); jt.low=low_jet(); RJ=[jt,Shape(lambda p:box(p,(0,.250,.03),(.17,.045,.16),.03),BKK,0.,(0,.25,.03),(.20,.07,.19)),Shape(lambda p:un([cap(mir(p),(0,.300,z),(.16,.345,z),.024) for z in (-.08,.12)]),CHD,0.,(0,.32,.02),(.20,.07,.15))]
dn=JR@V(0,0,-1); ex=JC+dn*.33
from shade import FLK
for i,(dx,dy,L,w) in enumerate([(0,0,.46,.090),(.055,.0,.32,.060),(-.055,.0,.32,.060),(0,.055,.34,.060),(0,-.05,.30,.055)]): RJ.append(FLK([tuple(ex+V(dx*.8,dy*.8,0)),tuple(ex+V(dx*1.2,dy*1.2,0)+dn*.35*L),tuple(ex+V(dx,dy,0)+dn*.70*L),tuple(ex+V(dx*.7,dy*.7+.02,0)+dn*L)],w,10.+i,tuple(ex),L*1.05,True,(1,.05,0),a='F06A0A',b='FFC23A',c_='FFFCE8'))
def fin(p): q=(mir(p)-JC)@JR; q=np.stack([q[:,1],q[:,2],q[:,0]],-1); return q
FN=[(.0,.02),(.27,-.16),(.29,-.32),(.20,-.30),(.0,-.20)]
RJ+=[slab([(x+.09,y) for x,y in FN],tuple(JC),np.stack([JR[:,1],JR[:,2],V(1,0,0)],-1),.014,two(BKK,WHT,lambda p:(lambda q:chk(q[:,0]/.050+20,q[:,1]/.050+20))(fin(p))),True,.005),slab([(x+.09,y) for x,y in FN],tuple(JC),np.stack([V(1,0,0)*.92+JR[:,1]*.39,JR[:,2],np.cross(V(1,0,0)*.92+JR[:,1]*.39,JR[:,2])],-1),.014,two(BKK,WHT,lambda p:(lambda q:chk(q[:,2]/.050+20,q[:,1]/.050+20))(fin(p))),True,.005)]
QR={'RBody':PT(RB,(-.86,-.46,-.01),(.86,.46,1.30),.0074,12000,1.15,.016,aow=.6,locks=RB),'RHelm':PT(RH,(-1.0,-.86,-.24),(1.0,.96,1.32),.0115,4400,1.2,.024,aow=.6,locks=RH),'RJet':PT(RJ,(-.56,.12,-.92),(.56,.96,.46),.0088,700,.95,.020,aow=.5,locks=RJ)}
if __name__=='__main__': build_set(QR,'pace',sys.argv,('hero_knight',),{'RHelm':1.241,'RJet':.973},('RBody',))
