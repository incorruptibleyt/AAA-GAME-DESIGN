"""Lantern Night's chest: a stuffed red envelope. Its flap (hinged at the back) comes down over the front in a point, held by a great gold coin; two gold cords go round it, one each side, and part in halves.
Front -y, z up, metres. PkBody: 0,0,0 = the middle of the ground under it. PkFlap: 0,0,0 = its hinge (the chest's own: .37 back, .63 up). PkCordF, PkCordB: the front and the back half of a cord, in the plane x = 0 (each is used at x = -.36 and .36)."""
import dance as D_; from dance import *
import sys
BR=lambda p:p-V(0,0,.345)
def body(p):
    q=BR(p); return U(box(q,(0,0,0),(.575,.205,.285),.06),ell(q,(0,0,-.03),(.555,.325,.30)),.10)
def shell(p): return box(p,(0,0,.62),(.50,.155,.30),.05)
RED,DRK,GO=rgb('D8202A'),rgb('8A0D18'),rgb('FFC94A')
def waves(u,v,s=.115):                       # rows of scallops, each with rings in it
    row=np.floor(v/(s*.5)); d=None; best=np.full(len(u),9.,np.float32)
    for k in (1,0,-1):
        r=row+k; x=(np.modf(u/s+.5*(r%2)+50)[0]-.5)*s; y=v-r*s*.5; e=np.sqrt(x*x+y*y); m=(e<s*.56)&(y<s*.6); best=np.where(m,e,best)
    return best/(s*.56)
def bcol(p,N,A,cv):
    k=mix(DRK,RED,sm(.0,.5,p[:,2]+.12*fbm(p,5,2))); w=waves(p[:,0],p[:,2]+.02*np.abs(p[:,1])); g=sm(.045,.02,np.abs(w-.93))*.9+sm(.05,.02,np.abs(w-.58))*.55
    f=sm(.55,.80,np.abs(N[:,1]))*sm(.62,.55,p[:,2]); k=mix(k,GO,np.clip(g,0,1)*f*.85)
    b=sm(.018,.010,np.abs(p[:,2]-.085)); k=mix(k,GO,b*sm(.3,.6,np.abs(N[:,1])+np.abs(N[:,0])))
    i=sm(.02,-.01,shell(p)); k=mix(k,rgb('E09A2C'),i); return k*(.9+.2*fbm(p,14,3,2))[:,None],G0(p)
BODY=[Shape(lambda p:S(body(p),shell(p),.02),bcol), Shape(lambda p:np.maximum(np.maximum(np.abs(body(p)-.004)-.020,np.abs(p[:,2]-.615)-.022),-shell(p)),GOLD,.0,(0,0,.615),(.64,.34,.05))]
H=V(0,.37,.63)
def mask(p):                                 # below 0 = inside the flap's shape
    x=np.abs(p[:,0]); lo=.215+.285*(x/.60)**1.25; fr=(lo-p[:,2])*.9; bk=p[:,1]-.30; m=np.where(p[:,1]<.0,fr,np.minimum(.50-p[:,2],.3)); return np.maximum(m,bk)
def flap(p): q=p+H; return np.maximum(np.abs(body(q)-.040)-.017,mask(q))
def fcol(p,N,A,cv):
    q=p+H; out=sm(.032,.040,body(q)); k=mix(rgb('B0121E'),rgb('EE3038'),sm(.2,.7,q[:,2]+.2*(fbm(q,6,4)-.5)-.1*q[:,1])); m=-mask(q); 
    e=sm(.010,.005,np.abs(m-.062)); r=ln((q-V(0,-.30,.46))[:,[0,2]]); 
    cl=np.minimum(np.abs(ln((mir(q)-V(.27,0,.545))[:,[0,2]])-.052),np.abs(ln((mir(q)-V(.355,0,.555))[:,[0,2]])-.036)); fr=sm(.3,.6,-N[:,1])
    e=np.maximum(e,sm(.010,.005,cl)*fr); k=mix(k,GO,e); inn=mix(rgb('E8A030'),rgb('FFE08A'),sm(.3,.7,fbm(q,9,3))); w=waves(q[:,0],q[:,2]+q[:,1]); inn=mix(inn,rgb('C8741E'),.7*sm(.05,.02,np.abs(w-.93))); return mix(inn,k,out),G0(p)
def frim(p): q=p+H; return np.maximum(np.abs(body(q)-.042)-.026,np.where(q[:,1]<.02,np.abs(mask(q)+.018)-.022,9.))
CO=V(0,-.375,.285)-H; CR=rot(-.16,0,0)
def coin(p):
    q=loc(p,tuple(CO),CR); d=cyl(p,tuple(CO),.150,.026,.012,CR,1); d=S(d,np.maximum(ln(q[:,[0,2]])-.118,-(q[:,1]+.012)),.006); d=U(d,np.maximum(np.maximum(np.abs(q[:,0]),np.abs(q[:,2]))-.062,np.abs(q[:,1])-.026),.005); return S(d,np.maximum(np.maximum(np.abs(q[:,0]),np.abs(q[:,2]))-.040,-(q[:,1]+.004)),.004)
def ccol(p,N,A,cv):
    q=loc(p,tuple(CO),CR); a,b=GOLD(p,N,A,cv); h=sm(.044,.038,np.maximum(np.abs(q[:,0]),np.abs(q[:,2])))*sm(.0,-.004,-q[:,1]-.010+0*q[:,1]); return mix(a,rgb('B0121E'),h),b
GOLD=metal('FFD66A','B8741E')
def petals(p): return un([ell(p,tuple(CO+CR.T@V(np.cos(a)*.155,.012,np.sin(a)*.155)),(.058,.026,.058)) for a in PI*(np.arange(6)/3.+1/6.)],.02)
TS=CO+V(0,-.005,-.16)
def tassel(o,L,r):
    o=V(*o); return [Shape(lambda p:sph(p,tuple(o),r),GOLD,0.,tuple(o),(r*1.4,)*3), Shape(lambda p:un([cap(p,tuple(o+V(np.cos(a)*r*.35,np.sin(a)*r*.35,-r*.4)),tuple(o+V(np.cos(a)*r*1.15,np.sin(a)*r*.9,-L)),r*.42,r*.34) for a in PI*np.arange(7)/3.5],r*.12),silk('E8323A','FFB040',tuple(o),L*1.1),0.,tuple(o-V(0,0,L*.5)),(r*2,r*2,L*.75)), Shape(lambda p:torus(p,tuple(o-V(0,0,r*.95)),r*.80,r*.26,None,2),GOLD,0.,tuple(o),(r*1.6,r*1.6,r*1.8))]
FLAP=[Shape(flap,fcol),Shape(frim,GOLD,.0),Shape(petals,C('E8323A','8A0D18',9,2),.0,tuple(CO),(.26,.08,.26)),Shape(coin,ccol,0.,tuple(CO),(.18,.08,.18))]+tassel(tuple(TS),.105,.026)
def rope(p,N,A,cv): s=np.modf((p[:,1]+p[:,2])/.052*(1.)+p[:,0]*14+50)[0]; k=mix(rgb('FFDE7E'),rgb('A8621A'),sm(.30,.0,s)+sm(.75,1.,s)); return k,G0(p)
FP=curve([(0,.0,.722),(0,-.14,.718),(0,-.27,.670),(0,-.355,.56),(0,-.392,.40),(0,-.385,.24),(0,-.325,.10),(0,-.20,.018)],5)
BP=curve([(0,.0,.722),(0,.14,.700),(0,.255,.650),(0,.325,.52),(0,.350,.37),(0,.330,.20),(0,.27,.08),(0,.17,.018)],4)
CF=[Shape(lambda p:tube(p,FP,[.024]*len(FP)),rope)]+[Shape(lambda p:un([sph(p,(0,-.405,.452),.040),ell(p,(.065,-.400,.480),(.056,.018,.032),rot(0,-.4,0)),ell(p,(-.065,-.400,.480),(.056,.018,.032),rot(0,.4,0))],.01),C('E8323A','8A0D18',9,2),0.,(0,-.40,.47),(.14,.06,.08))]+tassel((0,-.418,.385),.15,.026)
CB=[Shape(lambda p:tube(p,BP,[.024]*len(BP)),rope)]
W=dict(edge=.012,edge_k=.28,aow=.85)
def P(comps,lo,hi,h,tris,res=1.,cage=.03):
    f,c=model(comps); return dict(f=f,col=c,lo=lo,hi=hi,h=h,tris=tris,res=res,cage=cage,**W)
Q={'PkBody':P(BODY,(-.72,-.46,-.04),(.72,.46,.74),.0105,1500,1.),'PkFlap':P(FLAP,(-.76,-.92,-.68),(.76,.10,.20),.0085,2600,1.25,.02),'PkCordF':P(CF,(-.16,-.50,-.04),(.16,.04,.78),.0065,700,.8,.015),'PkCordB':P(CB,(-.06,-.04,-.04),(.06,.42,.78),.0075,160,.6,.015)}
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); lo,files=finish(Q,T,'packet' if T>400 else 'packett','out',None,.8)
    if T>400: export(list(lo.values()),'out/packet.glb')
    lo['PkFlap'].location=(0,.37,.63); 
    for n in ('PkCordF','PkCordB'):
        lo[n].location=(-.36,0,0); o=lo[n].copy(); bpy.context.collection.objects.link(o); o.location=(.36,0,0)
    shot('/tmp/e1.png',(0,0,.36),3.2,16,20,(900,700),50,10); lo['PkFlap'].rotation_euler=(-1.45,0,0); shot('/tmp/e2.png',(0,.1,.6),3.6,16,24,(900,800),50,10)
