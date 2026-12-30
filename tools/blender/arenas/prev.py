import sys,struct,json,numpy as np,cv2
# contact sheet of baked pieces seen as the game's camera sees them: prev.py OUT.jpg NAME...
def load(n):
    b=open(f'out/{n}.glb','rb').read(); jl=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+jl]); bn=b[28+jl:]
    def acc(i):
        a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]; t={5126:'f4',5123:'u2',5125:'u4'}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3}[a['type']]; o=bv.get('byteOffset',0)+a.get('byteOffset',0)
        return np.frombuffer(bn,t,a['count']*k,o).reshape(-1,k)
    V=[];U=[];N=[];F=[];G=[];o=0
    for pr in j['meshes'][0]['primitives']:
        v=acc(pr['attributes']['POSITION']); V.append(v);U.append(acc(pr['attributes']['TEXCOORD_0']));N.append(acc(pr['attributes']['NORMAL'])); f=acc(pr['indices']).reshape(-1,3)+o; F.append(f); G.append(np.full(len(f),pr.get('material',0))); o+=len(v)
    return map(np.concatenate,(V,U,N,F,G))
def view(n,S=420,yaw=0,pitch=48):
    v,u,nn,f,g=load(n); t=cv2.imread(f'out/{n}.png'); H,W=t.shape[:2]; tri=v[f]; ar=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1); r=np.random.default_rng(1); M=1400000
    i=r.choice(len(f),M,p=ar/ar.sum()); a,b=r.random((2,M)); q=np.sqrt(a); w=np.c_[1-q,q*(1-b),q*b][...,None]
    P=(tri[i]*w).sum(1); T=(u[f[i]]*w).sum(1); Nn=(nn[f[i]]*w).sum(1); Nn/=np.linalg.norm(Nn,axis=1)[:,None]+1e-9
    c=t[np.clip((T[:,1]*H).astype(int),0,H-1),np.clip((T[:,0]*W).astype(int),0,W-1)].astype(np.float32)
    A,B=np.radians(yaw),np.radians(pitch); right=np.array([np.cos(A),0,-np.sin(A)]); fw=np.array([-np.sin(A)*np.cos(B),-np.sin(B),-np.cos(A)*np.cos(B)]); up=np.cross(right,fw)
    ce=(v.min(0)+v.max(0))/2; k=S*.8/np.linalg.norm(v.max(0)-v.min(0)); Q=P-ce; X=(Q@right*k+S/2).astype(int); Y=(S/2-Q@up*k).astype(int); Z=Q@fw
    L=np.clip(Nn@np.array([-.45,.8,.4]),0,1)*.75+.45; L=np.where(g[i]>0,1.35,L); front=(Nn@fw)<.25
    im=np.full((S*S,3),58,np.float32); X=np.clip(X,0,S-1);Y=np.clip(Y,0,S-1); o=np.argsort(-Z); im[(Y*S+X)[o]]=np.clip(c*L[:,None],0,255)[o]
    im=im.reshape(S,S,3).astype(np.uint8); cv2.putText(im,f'{n} {len(f)}',(6,16),0,.45,(255,255,255),1); return im
rows=[]
for n in sys.argv[2:]: rows.append(np.hstack([view(n),view(n,yaw=35)]))
C=3 if len(rows)>4 else 2
while len(rows)%C: rows.append(np.zeros_like(rows[0]))
cv2.imwrite(sys.argv[1],np.vstack([np.hstack(rows[k:k+C]) for k in range(0,len(rows),C)]))
