import sys,numpy as np,cv2
# quick look at raw sculpts from four sides, to find which way each faces
def pic(n,yaw,S=230,pitch=30):
    d=np.load(f'src/{n}.npz'); v=d['v']/30000.; f=d['f']; c=d['c'].astype(np.float32); f=f[np.random.default_rng(0).integers(0,len(f),350000)] if len(f)>350000 else f
    t=v[f]; nn=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); nn/=np.linalg.norm(nn,axis=1)[:,None]+1e-12; P=t.mean(1); C=c[f[:,0]][:,::-1]
    a,b=np.radians(yaw),np.radians(pitch); r=np.array([np.cos(a),np.sin(a),0]); fw=np.array([-np.sin(a)*np.cos(b),np.cos(a)*np.cos(b),-np.sin(b)]); up=np.cross(r,fw)
    X=np.clip((P@r*S*.8+S/2).astype(int),0,S-1);Y=np.clip((S/2-P@up*S*.8).astype(int),0,S-1);o=np.argsort(-(P@fw)); L=np.clip(nn@(-.4*r+.8*up-.5*fw),0,1)*.7+.45
    im=np.full((S*S,3),50,np.float32); im[(Y*S+X)[o]]=np.clip(C*L[:,None],0,255)[o]; im=cv2.dilate(im.reshape(S,S,3).astype(np.uint8),np.ones((2,2)),iterations=1); return im
rows=[]
for n in sys.argv[2:]:
    r=np.hstack([pic(n,y) for y in (0,90,180,270)]); cv2.putText(r,n,(4,14),0,.45,(255,255,255),1); rows.append(r)
if len(rows)%2: rows.append(np.zeros_like(rows[0]))
cv2.imwrite(sys.argv[1],np.vstack([np.hstack(rows[i:i+2]) for i in range(0,len(rows),2)]))
