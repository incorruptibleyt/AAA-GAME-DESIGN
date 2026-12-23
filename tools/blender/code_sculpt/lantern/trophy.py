"""Ninelink's trophy head for the tavern wall: the dragon's own skull (dragon.py), seen a little from above, pressed flat into a relief like the other twelve (heads.py). Face to -y, z up, cut flat at y=.13"""
from common import *; import dragon as DR; from dragon import *
E_=.50; c_,s_=np.cos(E_),np.sin(E_); SC=.60; FLAT=.46
def src(p): x,y,z=p[:,0]/SC,(p[:,1]-.02)/SC/FLAT,(p[:,2]+.02)/SC; return np.stack([x,c_*y+s_*z+.10,-s_*y+c_*z+.55],-1).astype(np.float32)
hf,hc=model(HEAD); jf,jc=model(JAW); JR_=rot(.30,0,0); JO=V(0,.06,.14)
def js(q): return (q-JO)@JR_
def f(p): q=src(p); return np.maximum(U(hf(q),jf(js(q)))*SC*.62,p[:,1]-.13)
def col(p,N,A,cv):
    q=src(p); a=hf(q); b=jf(js(q)); w=b<a; c=np.zeros((len(p),3),np.float32); g=c.copy()
    for m,F,r in ((~w,hc,q),(w,jc,js(q))):
        if m.any(): c[m],g[m]=F(r[m],N[m],A[m],cv[m])
    return c,g
if __name__=='__main__':
    alone(); T=int(sys.argv[1]); l_=build.lower
    def low(v,t,n): m=noback((v,t),.93); return l_(m[0],m[1],n)
    build.lower=low
    Q={'head_D':dict(f=f,col=col,lo=(-.72,-.58,-.80),hi=(.72,.16,.92),h=.0085,tris=2400,res=1.,cage=.022,edge=.014,edge_k=.24,open=.9,aow=.95)}
    lo,files=finish(Q,T,'trophy' if T>400 else 'trophyt','out',None,.95)
    if T>400: export(list(lo.values()),'out/trophy.glb')
    shot('/tmp/tr.png',(0,0,.05),3.0,0,8,(560,620),50,10)
