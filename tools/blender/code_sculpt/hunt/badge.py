from PIL import Image,ImageFilter,ImageDraw
import numpy as np
f=Image.open('/tmp/sface.png').convert('RGBA'); n=640; y,x=np.mgrid[0:n,0:n]/n; r=np.hypot(x-.5,y-.45)
a=np.array([30,104,86.]); b=np.array([6,24,26.]); t=np.clip(r/.72,0,1)[...,None]; bg=Image.fromarray(((a*(1-t)+b*t)).astype('uint8')).convert('RGBA')
d=ImageDraw.Draw(bg)      # (bare trees behind it, a shade lighter than the ground)
for cx,h in ((52,.95),(590,.9)):
    d.line([(cx,n),(cx+8,n*(1-h))],fill=(20,66,58,255),width=30)
    for k,(dy,dx) in enumerate(((.62,70),(.45,-60),(.30,56))): d.line([(cx+4,n*dy),(cx+dx,n*(dy-.14))],fill=(20,66,58,255),width=15-3*k)
al=f.getchannel('A'); ink=al.filter(ImageFilter.MaxFilter(11)).filter(ImageFilter.GaussianBlur(1.2)); bg.paste((8,12,14,255),(0,0),ink); bg.alpha_composite(f)
bg.convert('RGB').resize((192,192),Image.LANCZOS).save('/tmp/BoneStag.png')
o=Image.new('RGB',(600,300)); o.paste(bg.convert('RGB').resize((300,300)),(0,0)); o.paste(Image.open('/home/user/AAA-GAME-DESIGN/art/ui/bosses/Glutton.png').resize((300,300)),(300,0)); o.save('/tmp/badge.jpg')
