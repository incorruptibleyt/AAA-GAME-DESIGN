import sys, numpy as np
from PIL import Image, ImageFilter, ImageDraw
src, dst, k = sys.argv[1], sys.argv[2], float(sys.argv[3])
im = Image.open(src).convert("RGB").resize((1024,1024), Image.LANCZOS)
a = np.asarray(im).astype(np.float32)/255
y,x = np.mgrid[0:1024,0:1024]/1023.0
# eyes: yellow -> saturated orange (in-game King has orange eyes)
eye = np.zeros_like(x)
for ex in (0.41, 0.605):
    eye = np.maximum(eye, np.clip(1-np.sqrt(((x-ex)/0.085)**2+((y-0.415)/0.075)**2),0,1))
yel = np.clip((a[...,0]-0.6)/0.2,0,1)*np.clip((a[...,1]-a[...,2]-0.15)/0.2,0,1)
w = np.clip(eye*1.6,0,1)*yel
a[...,1] = a[...,1]*(1-0.22*w); a[...,2] = a[...,2]*(1-0.4*w)
im = Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8))
n = int(1024*k); off=(1024-n)//2
small = im.resize((n,n), Image.LANCZOS)
pad = np.pad(np.asarray(small), ((off,1024-n-off),(off,1024-n-off),(0,0)), mode='edge')
base = Image.fromarray(pad).filter(ImageFilter.GaussianBlur(28))
bb = np.asarray(base).astype(np.float32)*np.clip(1.08-0.25*np.clip(np.sqrt((x-0.5)**2+(y-0.45)**2)/0.7,0,1),0,1.1)[...,None]
base = Image.fromarray(np.clip(bb,0,255).astype(np.uint8))
m = Image.new("L",(n,n),0); ImageDraw.Draw(m).rounded_rectangle((0,0,n-1,n-1), radius=n//8, fill=255); m = m.filter(ImageFilter.GaussianBlur(14))
base.paste(small, (off, off), m)
base.save(dst)
