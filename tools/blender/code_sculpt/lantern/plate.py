"""The armor a boss pulls on at half health (scripts/boss_armor.gd): one bent plate of old iron with a rim of bone, a skull and its ribs
on it and cracks that shine. (0,0,0) = its middle, it faces -y and bends round something BEND behind it. The glow is white: the game tints it."""
from plague import *
BEND=1.15
def flat(p): x,y=p[:,0],BEND-p[:,1]; r=np.hypot(x,y); return np.stack([np.arctan2(x,y)*BEND,BEND-r,p[:,2]],-1).astype(np.float32)
OUT=[(0,.40),(.13,.47),(.29,.50),(.345,.36),(.335,.10),(.27,-.18),(.15,-.40),(0,-.56)]; OUT=np.array(OUT+[(-x,y) for x,y in OUT[-2:0:-1]],np.float32)[::-1]
IN=OUT*V(.80,.83)[None]+V(0,-.004)[None]
IRON=metal('747C90','20242F',3.); BN=bonec('F4E9CE','8E7450',5.)
from cloth import poly2
edge=lambda q:poly2(OUT,q[:,[0,2]])
def field(p): q=flat(p); d=edge(q); e=np.stack([d+.014,np.abs(q[:,1])-.030+.012],-1); return (ln(np.maximum(e,0))+np.minimum(e.max(-1),0)-.012)*.9
def crack(q):      # thin cracks that run out from the skull
    a=np.arctan2(q[:,0],q[:,2]-.06); r=np.hypot(q[:,0],q[:,2]-.06); w=a*9/(2*PI)+.75*(fbm(q*V(1,.1,1),8,2,2)-.5)*sm(.06,.24,r); e=np.abs(np.modf(w+20)[0]-.5)*r*.9; return sm(.0125,.0035,e*(1.2))*sm(.14,.20,r)
def iron_c(p,N,A,cv):
    q=flat(p); k,g=IRON(p,N,A,cv); h=sm(.60,.78,fbm(q*V(1,.2,1),26,7,3)); k=k*(1-.35*h)[:,None]; c=crack(q)*(q[:,1]<-.012); hot=sm(.055,0,np.abs(crack(q)-1))
    ha=sm(.0,.7,c); k=mix(k,rgb('0A0A10'),.75*sm(.035,.012,np.abs(ha-.5))*0); return mix(k,V(1,1,1),ha*.92),(ha*.95)[:,None]*V(1,1,1)
def rim(p): q=flat(p); d=edge(q)+.034; n=.006*np.sin(np.arctan2(q[:,0],q[:,2])*34); return (np.hypot(d,(q[:,1]+.018)*.95)-.036-n)*.85
def rimc(p,N,A,cv): k,g=BN(p,N,A,cv); q=flat(p); t=np.modf(np.arctan2(q[:,0],q[:,2])*34/(2*PI)+20)[0]; return k*(1-.35*sm(.10,.0,np.abs(t-.75)))[:,None],g
RV=[(0,.335),(.255,.415),(.29,.13),(.215,-.20),(.105,-.375)]
def rivet(x,z): return Shape(lambda p:sph(mir(flat(p)),(x,-.034,z),.030),metal('E0B65A','6A4418',2.),0.,(0,-.02,z),(x+.06,.12,.06))
def rib(z0,x1,z1,r): return Shape(lambda p:(lambda q:U(cap(q,(.03,-.040,z0),(x1*.62,-.056,z0+.012),r),cap(q,(x1*.62,-.056,z0+.012),(x1,-.034,z1),r*.72),.02))(mir(flat(p))),BN,.004,(0,0,(z0+z1)/2),(x1+.06,.14,abs(z0-z1)/2+.07))
SC=(0,-.055,.120)
sk=skullf(SC,.150); skc=skull_c(SC,.150,None,'FFFFFF')
PL=[Shape(field,iron_c),Shape(rim,rimc),Shape(lambda p:cap(flat(p),(0,-.042,.0),(0,-.040,-.36),.024)+.004*np.sin(p[:,2]*95),BN,.006,(0,0,-.18),(.07,.12,.24)),
 rib(-.055,.215,-.150,.026),rib(-.135,.190,-.235,.023),rib(-.210,.150,-.305,.020),Shape(lambda p:sk(flat(p)),lambda p,N,A,cv:skc(flat(p),N,A,cv),0.,(0,-.06,.12),(.20,.22,.22))]+[rivet(*r) for r in RV]
QP={'APlate':PT(PL,(-.46,-.30,-.64),(.46,.22,.60),.0075,1200,1.,.036,aow=.7)}
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); q={k:dict(v) for k,v in QP.items()}
    if T<=1024:
        for v in q.values(): v['h']*=1.3
    lo,files=finish(q,T,'plate' if T>1024 else 'platet','out',None,.8)
    if T>1024: webp(files,'out/plate',sz=(1024,512,256)); export(list(lo.values()),'out/plate.glb')
    for n,(az,el) in dict(a=(12,8),b=(70,14)).items(): shot(f'out/pl_{n}.png',(0,0,0),1.9,az,el,(620,760),62,10)
