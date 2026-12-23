"""clean low meshes by hand: turned shapes, bent tubes, extruded profiles"""
from common import *
def lathe_mesh(prof,n=14,ax=2,c=(0,0,0),ph=0.):
    """prof: (r, height) from one end to the other; r 0 closes it"""
    v=[];t=[];idx=[]
    for r,h in prof:
        if r<=1e-6: idx.append([len(v)]*n); v.append((0,0,h))
        else: idx.append(list(range(len(v),len(v)+n))); v+=[(r*np.cos(2*PI*(i+ph)/n),r*np.sin(2*PI*(i+ph)/n),h) for i in range(n)]
    for a,b in zip(idx,idx[1:]):
        for i in range(n):
            j=(i+1)%n
            if a[i]!=a[j]: t.append((a[i],a[j],b[j] if b[i]!=b[j] else b[i]))
            if b[i]!=b[j]: t.append((a[i],b[j],b[i]))
    v=np.array(v,np.float32); t=np.array(t,np.int32)
    if ax==1: v=np.stack([v[:,0],v[:,2],v[:,1]],-1); t=t[:,::-1].copy()     # height runs along y
    return v+V(*c),t
def tube_mesh(pts,r,n=6,close=True):
    P=np.array(pts,float); m=len(P); r=np.broadcast_to(r,m); T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1)[:,None]; v=[];t=[]; u=np.cross(T[0],[0,1,.01]); u/=np.linalg.norm(u)
    for i in range(m):
        u=u-T[i]*(u@T[i]); u/=np.linalg.norm(u); w=np.cross(T[i],u); v+=[P[i]+r[i]*(np.cos(a)*u+np.sin(a)*w) for a in np.arange(n)*2*PI/n]
    for i in range(m-1):
        for k in range(n): a,b,c,d=i*n+k,i*n+(k+1)%n,(i+1)*n+k,(i+1)*n+(k+1)%n; t+=[(a,b,d),(a,d,c)]
    if close:
        v+=[P[0],P[-1]]
        for k in range(n): t+=[(m*n,(k+1)%n,k),(m*n+1,(m-1)*n+k,(m-1)*n+(k+1)%n)]
    return np.array(v,np.float32),np.array(t,np.int32)
def prism(poly,x0,x1):
    """poly in (y,z), counter-clockwise seen from +x"""
    n=len(poly); v=[(x0,a,b) for a,b in poly]+[(x1,a,b) for a,b in poly]; t=[]
    for i in range(n): j=(i+1)%n; t+=[(i,j,n+j),(i,n+j,n+i)]
    c=np.mean(poly,0); v+=[(x0,*c),(x1,*c)]
    for i in range(n): j=(i+1)%n; t+=[(2*n,j,i),(2*n+1,n+i,n+j)]
    return np.array(v,np.float32),np.array(t,np.int32)
def fixn(m,f):
    """turns every triangle to face out of the field f"""
    v,t=m; a=v[t]; n=np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]); L=ln(n); k=L>1e-9; t,a,n=t[k],a[k],n[k]/L[k][:,None]; c=a.mean(1).astype(np.float32); n=n.astype(np.float32); g=f(c+n*.006)-f(c-n*.006); t=t.copy(); q=g<0; t[q]=t[q][:,::-1]; return v,t
