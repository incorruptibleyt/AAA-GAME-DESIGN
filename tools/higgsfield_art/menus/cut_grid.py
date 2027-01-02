import sys,numpy as np
from PIL import Image
from scipy import ndimage
def cut(sheet,keys,outdir,g,size):
    im=np.asarray(Image.open(sheet).convert('RGB')).astype(np.float32)
    H,W,_=im.shape; ch,cw=H//g,W//g
    for i,k in enumerate(keys):
        if not k: continue
        r,c=divmod(i,g); cell=im[r*ch:(r+1)*ch,c*cw:(c+1)*cw]
        mx=cell.max(2); mn=cell.min(2)
        bgish=(mn>228)&(mx-mn<22)
        lab,_=ndimage.label(bgish)
        edge=set(np.unique(np.concatenate([lab[0],lab[-1],lab[:,0],lab[:,-1]])))-{0}
        fg=~np.isin(lab,list(edge))
        l2,n=ndimage.label(fg)
        if n>1:
            sizes=ndimage.sum(fg,l2,range(1,n+1)); keep=[j+1 for j,s in enumerate(sizes) if s>0.004*fg.size]
            fg=np.isin(l2,keep)
        solid=fg&(mn<215)
        core=ndimage.binary_fill_holes(ndimage.binary_closing(solid,iterations=3))
        c2a=np.clip((255-mn)/255*1.6,0,1)
        a=np.where(core,1.0,np.where(fg,c2a,0.0))
        a=ndimage.gaussian_filter(a,0.7)
        aa=np.clip(a,1e-3,1)[...,None]
        cell=np.where((~core)[...,None],np.clip((cell-255*(1-aa))/aa,0,255),cell)
        ys,xs=np.where(a>0.1)
        y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1
        rgba=np.dstack([cell,a*255]).astype(np.uint8)[y0:y1,x0:x1]
        t=Image.fromarray(rgba,'RGBA'); s=max(t.size); pad=int(s*0.06); S=s+2*pad
        o=Image.new('RGBA',(S,S),(0,0,0,0)); o.paste(t,((S-t.width)//2,(S-t.height)//2))
        o.resize((size,size),Image.LANCZOS).save(f'{outdir}/{k}.webp',lossless=True)
cut('g0.png',['deep_stride','','burning_ground','','','hearth','riposte','','deep_glass'],'out',3,192)
cut('g1.png',['music','sounds','graphics','text','tavern','shake','flashes','vibration','colorblind','left','buttons','dark','calm','reports','reminders','more'],'out',4,96)
