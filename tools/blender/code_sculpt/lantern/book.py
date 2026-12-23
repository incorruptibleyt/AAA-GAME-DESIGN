"""The Book of Forms on its lectern in the tavern (scripts/bone_tavern.gd _make_book), one sheet: BStand = three clawed iron feet, a post of
vertebrae and a sloped oak desk held by two bone hands; BBook = the open book on it (gold-cornered hide, a painted sword and a sun on its pages).
The front is -y, the floor z = 0; the desk's middle is at (0,0,1.02), sloped by TILT toward the reader."""
from forms import *
TILT=.62; DK=(0,0,1.02); RD_=rot(TILT,0,0)
on_=lambda x,y,z=0.:tuple(V(*DK)+RD_@V(x,y,z))
GDD=metal('D49A34','4A2408',4.)
OAK=lambda p,N,A,cv:(lambda q:(lambda i,e:(mix(rgb('3E2412'),rgb('8A5A2E'),.35+.45*fbm(q*V(1.2,14,9),1.,3)+.2*hsh(i))*(.45+.55*sm(0,.012,e))[:,None],G0(p)))(*planks(q[:,1]+1.,7.)))(loc(p,DK,RD_))
IRN=metal('5C6278','14161F',4.)
def desk(p): return box(p,DK,(.43,.30,.022),.012,RD_)
def lip(p): return box(p,on_(0,-.315,.030),(.45,.018,.046),.010,RD_)
def frame(p): q=loc(p,DK,RD_); d=np.maximum(np.maximum(np.abs(q[:,0])-.450,np.abs(q[:,1])-.318),np.abs(q[:,2]+.006)-.030); return np.maximum(d,-np.maximum(np.abs(q[:,0])-.405,np.abs(q[:,1])-.275))*.9
ST_=[Shape(desk,OAK,0.,DK,(.46,.30,.24)),Shape(frame,GDD,.004,DK,(.48,.32,.26)),Shape(lip,GDD,.004,on_(0,-.315,.03),(.47,.08,.08))]
# the post: a backbone from the foot to the desk
for i in range(6):
    z=.20+i*.122; r=.074-.004*i; y=.02*np.sin(i*1.1)
    ST_.append(Shape(lambda p,z=z,r=r,y=y:U(cyl(p,(0,y,z),r,.042,.02),U(cap(mir(p),(.05,y,z+.01),(.150,y+.03,z+.035),.026,.012),cap(p,(0,y+.05,z),(0,y+.150,z-.02),.028,.012),.01),.02),BN,.004,(0,y+.02,z),(.18,.17,.07)))
ST_.append(Shape(lambda p:cap(p,(0,0,.12),(0,0,.95),.040,.040),IRN,.0,(0,0,.53),(.05,.05,.46)))
ST_.append(Shape(lambda p:U(cap(p,(0,0,.86),on_(0,.02,-.03),.055,.11),box(p,on_(0,.0,-.045),(.20,.12,.022),.01,RD_),.03),IRN,.004,(0,.0,.95),(.24,.2,.18)))
# three clawed feet
for a in (0.,2*PI/3,-2*PI/3):
    d=V(np.sin(a),-np.cos(a),0); P=[(0,0,.17),tuple(d*.12+V(0,0,.19)),tuple(d*.26+V(0,0,.10)),tuple(d*.34+V(0,0,.035))]
    ST_.append(Shape(lambda p,P=P:tube(p,curve(P,5),[.050,.048,.046,.045,.044,.042,.041,.040,.040,.040,.040,.042,.044,.046,.048,.050],.02),IRN,.004,tuple(d*.17+V(0,0,.11)),(.24,.24,.13)))
    s=V(d[1],-d[0],0)
    for k in (-1,0,1): e=d*(.44+(.02 if k==0 else 0.))+s*k*.075; ST_.append(rhorn([tuple(d*.33+s*k*.03+V(0,0,.05)),tuple((d*.33+e)*.5+s*k*.01+V(0,0,.075)),tuple(e+V(0,0,.008))],.026,.005,lambda p,N,A,cv,u:(mix(rgb('B89A60'),rgb('FFF4D8'),sm(.1,.8,u)),G0(p)),0,0.,False,3))
ST_.append(skl((0,-.085,.30),.105,None,'FFC23A'))
# two bone hands over the desk's lower corners
for m in (1,-1):
    for k in range(4):
        x=m*(.250+.050*k); ST_.append(Shape(lambda p,x=x,k=k:tube(p,[V(*on_(x,-.36,-.03)),V(*on_(x,-.375,.045)),V(*on_(x-.004*m,-.325,.092)),V(*on_(x-.008*m,-.245+.012*abs(k-1.5),.080))],[.021,.021,.018,.013],.006),BN,.002,on_(x,-.31,.03),(.035,.11,.11)))
# ---------------------------------------------------------------- the book
BW,BH=.345,.235
def ph(x): u=np.clip(x/BW,0,1); return .030+.052*np.sin(PI*np.clip(u*.93+.05,0,1))**.75*(1-.25*u)
def pages(p): q=loc(p,DK,RD_); x=np.abs(q[:,0]); z=q[:,2]-.050; return np.maximum(np.maximum(x-BW,np.abs(q[:,1])-BH),np.maximum(z-ph(x),-z))*.72
INK=rgb('3A1E12'); PG=rgb('F6E6BC')
def seg(q,a,b): a=np.array(a);b=np.array(b); t=np.clip(((q-a)@(b-a))/((b-a)@(b-a)),0,1); return np.hypot(*(q-a-t[:,None]*(b-a)).T)
def draw_l(u):    # a great sword in a ring, with two marks that make it
    o=u-V(0,.045)[:2]; r=np.hypot(o[:,0],o[:,1]); d=np.abs(r-.118)-.004; d=np.minimum(d,np.abs(r-.104)-.0015); c=np.array([[.7071,.7071],[-.7071,.7071]],np.float32); w=o@c.T
    bl=np.maximum(np.abs(w[:,0])-.019*np.clip((.115-w[:,1])/.03,0,1),np.maximum(-w[:,1]-.035,w[:,1]-.115)); d=np.minimum(d,np.abs(bl)-.0032); d=np.minimum(d,seg(w,(-.045,-.040),(.045,-.040))-.007); d=np.minimum(d,seg(w,(0,-.040),(0,-.085))-.006); return np.minimum(d,np.hypot(w[:,0],w[:,1]+.092)-.010)
def draw_r(u):    # a sun
    o=u-V(0,.045)[:2]; r=np.hypot(o[:,0],o[:,1]); f=(np.modf(np.arctan2(o[:,0],o[:,1])*12/(2*PI)+20.5)[0]-.5); far=.122-.022*(np.floor(np.arctan2(o[:,0],o[:,1])*12/(2*PI)+20.5)%2); w=.013*np.clip((far-r)/(far-.066),0,1); ray=np.maximum(np.abs(f)*2*PI/12*r-w,np.maximum(.066-r,r-far)); return np.minimum(np.abs(r-.052)-.005,ray)
def lines_(u,s):
    y=(u[:,1]+.105)/.030; i=np.floor(y); f=y-i-.5; w=.115-.05*hsh(i+7,s); g=np.abs(np.modf((u[:,0]+1.)*38+hsh(i,s)*9)[0]-.5); return np.where((i<=0)&(i>=-3),np.maximum(np.abs(f)*.030-.0040,np.maximum(np.abs(u[:,0])-w,(.13-g)*.02)),1.)
def page_c(p,N,A,cv):
    q=loc(p,DK,RD_); x=np.abs(q[:,0]); m=np.sign(q[:,0]); u=np.stack([(x-BW*.53)*m,q[:,1]],-1); top=sm(.55,.75,(N@RD_)[:,2]); d=np.where(q[:,0]<0,draw_l(u),draw_r(u)); t=np.minimum(lines_(u,1.),lines_(u,5.) if False else 9.); inkm=sm(.0025,-.0015,np.minimum(d,t))
    k=mix(PG*.80,PG,sm(.25,.65,fbm(q*V(1,1,0),7.,2))); e=np.minimum(BW-x,BH-np.abs(q[:,1])); k=k*(.62+.38*sm(0,.045,e))[:,None]*(.50+.50*sm(.0,.055,x))[:,None]; bd=sm(.004,.002,np.abs(e-.022)); k=mix(k,rgb('B8862E'),bd*.8)
    kk=mix(k,INK,inkm*.92); red=sm(.0025,-.0015,np.where(q[:,0]<0,1.,np.hypot(u[:,0],u[:,1]-.045)-.047)); kk=mix(kk,rgb('E8741E'),red*(1-inkm)*.75)
    ed=k*(.72+.28*np.sin(q[:,2]*900.)[:,None]*.5+.0); kk=mix(ed*.8,kk,top); return kk,kk*(.34*top)[:,None]
HID=hide('7A1E2A','2A070E',5.)
def cover(p): q=loc(p,DK,RD_); return box(q,(0,0,.038),(BW+.030,BH+.026,.012),.008)
def cov_c(p,N,A,cv): return HID(p,N,A,cv)
BK=[Shape(cover,cov_c,0.,on_(0,0,.038),(.40,.24,.2)),Shape(pages,page_c,0.,on_(0,0,.08),(.36,.24,.22))]
for sx in (1,-1):
    for sy in (1,-1): BK.append(Shape(lambda p,sx=sx,sy=sy:(lambda q:np.maximum(box(q,(sx*(BW+.004),sy*(BH+.002),.040),(.052,.052,.022),.008),(.012-np.abs((q[:,0]*sx-(BW-.040))+(q[:,1]*sy-(BH-.042))))*-.0-1.))(loc(p,DK,RD_)),GDD,.003,on_(sx*BW,sy*BH,.04),(.07,.07,.07)))
RIB=[V(*on_(.012,-.02,.082)),V(*on_(.014,-.16,.080)),V(*on_(.020,-.262,.070)),V(*on_(.030,-.350,.075)),V(*on_(.034,-.385,-.02)),V(*on_(.040,-.40,-.14))]
BK.append(Shape(lambda p:tube(p*V(1,1,1),RIB,[.011,.012,.013,.013,.014,.012],.004),C('D8232E','6A0A14'),.002,on_(.02,-.22,.02),(.05,.24,.24)))
QB={'BStand':PT(ST_,(-.52,-.52,-.01),(.52,.46,1.42),.0100,1700,.95,.020,aow=.7,locks=None),'BBook':PT(BK,(-.44,-.44,.68),(.44,.36,1.44),.00806,900,1.35,.024,aow=.35,locks=None)}
for v in QB.values(): v.pop('locks',None)
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); q={k:dict(v) for k,v in QB.items()}
    if T<=1024:
        for v in q.values(): v['h']*=1.3
    for v in q.values(): v['round']=True
    lo,files=finish(q,T,'book' if T>1024 else 'bookt','out',None,.8)
    if T>1024: webp(files,'out/book'); export(list(lo.values()),'out/book.glb')
    if T<=1024:
      for n,(az,el,d,tg) in dict(a=(0,28,3.0,(0,0,.75)),b=(35,20,3.0,(0,0,.75)),c=(0,55,1.5,(0,-.05,1.05))).items(): shot(f'out/bk_{n}.png',tg,d,az,el,(800,900),55,10)
