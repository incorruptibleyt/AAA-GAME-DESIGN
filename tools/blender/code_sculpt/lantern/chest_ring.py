"""The ring of signs in the plinth of the prize chest (made-up signs: skull, bones, gem, key, coin, claw).
Writes out/chest_ring.webp.   python chest_ring.py"""
import os
from PIL import Image, ImageDraw, ImageFilter, ImageChops
import numpy as np
os.makedirs('out',exist_ok=True)
S=2048; C=S/2; H=S/2/.92          # pixels a metre, on a plane 1.84 m wide
im=Image.new('L',(S,S),0); d=ImageDraw.Draw(im)
def ring(r,w): R=r*H; d.ellipse([C-R,C-R,C+R,C+R],outline=255,width=int(w*H))
for r,w in ((.640,.008),(.655,.003),(.853,.003),(.868,.008)): ring(r+w/2,w)
def bone(q,a,b,w):
    a=np.array(a,float); b=np.array(b,float); q.line([tuple(a),tuple(b)],fill=255,width=int(w)); n=(b-a)/np.linalg.norm(b-a); s=np.array([-n[1],n[0]])
    for e,m in ((a,-1),(b,1)):
        for k in (1,-1): c=e+n*m*w*.15+s*k*w*.62; r=w*.72; q.ellipse([c[0]-r,c[1]-r,c[0]+r,c[1]+r],fill=255)
G=240
def new(): i=Image.new('L',(G,G),0); return i,ImageDraw.Draw(i)
def skull():
    i,q=new(); q.ellipse([42,24,198,168],fill=255); q.rounded_rectangle([78,120,162,206],18,fill=255); q.polygon([(58,92),(108,104),(100,140),(70,136)],fill=0); q.polygon([(182,92),(132,104),(140,140),(170,136)],fill=0); q.polygon([(120,142),(108,164),(132,164)],fill=0)
    for x in (99,120,141): q.line([(x,180),(x,208)],fill=0,width=7)
    return i
def bones(): i,q=new(); bone(q,(52,52),(188,188),26); bone(q,(188,52),(52,188),26); return i
def gem():
    i,q=new(); P=[(76,48),(164,48),(210,100),(120,206),(30,100)]; q.polygon(P,fill=255); q.line([(30,100),(210,100)],fill=0,width=9); q.line([(76,48),(92,100),(120,206),(148,100),(164,48)],fill=0,width=9); q.line([(92,100),(120,48),(148,100)],fill=0,width=9); return i
def key():
    i,q=new(); q.ellipse([80,20,160,100],outline=255,width=22); q.line([(120,96),(120,214)],fill=255,width=22); q.line([(120,204),(160,204)],fill=255,width=22); q.line([(120,166),(150,166)],fill=255,width=20); return i
def coin(): i,q=new(); q.ellipse([40,40,200,200],outline=255,width=16); q.ellipse([66,66,174,174],outline=255,width=6); bone(q,(120,92),(120,148),20); return i
def fang():
    i,q=new()
    for x in (52,102,152): q.polygon([(x,60),(x+38,60),(x+19,186 if x==102 else 150)],fill=255)
    q.rounded_rectangle([36,42,206,66],10,fill=255); return i
L=[skull,bones,gem,key,skull,bones,coin,fang]; n=16
for k in range(n):
    a=2*np.pi*k/n; g=L[k%8]().resize((int(.150*H),)*2,Image.LANCZOS).rotate(180-np.degrees(a),Image.BICUBIC,expand=True); r=.754*H; x=C+np.sin(a)*r-g.width/2; y=C-np.cos(a)*r-g.height/2
    t=Image.new('L',(S,S),0); t.paste(g,(int(x),int(y))); im=ImageChops.lighter(im,t); d=ImageDraw.Draw(im)
    b=a+np.pi/n
    for rr,w in ((.754,.011),(.716,.006),(.792,.006)): x,y=C+np.sin(b)*rr*H,C-np.cos(b)*rr*H; w*=H; d.polygon([(x,y-w),(x+w,y),(x,y+w),(x-w,y)],fill=255)
im=im.resize((1024,1024),Image.LANCZOS); q=im.resize((256,256),Image.BILINEAR); g1=q.filter(ImageFilter.GaussianBlur(1.6)).resize((1024,1024),Image.BICUBIC); g2=q.filter(ImageFilter.GaussianBlur(6)).resize((1024,1024),Image.BICUBIC)
out=np.clip(np.asarray(im,np.float32)*.86+np.asarray(g1,np.float32)*.30+np.asarray(g2,np.float32)*.55,0,255).astype(np.uint8); Image.fromarray(out).convert('RGB').save('out/chest_ring.webp',quality=88,method=6)
