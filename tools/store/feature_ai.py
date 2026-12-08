from PIL import Image, ImageDraw, ImageFilter, ImageFont
src=Image.open('c1.png').convert('RGBA'); W,H=src.size
cw=int(H*1024/500); x0=300
im=src.crop((x0,0,x0+cw,H)).resize((1024,500),Image.LANCZOS)
# darken left for the logo
sh=Image.new('RGBA',(1024,500),(0,0,0,0)); d=ImageDraw.Draw(sh)
for x in range(460):
    a=int(150*(1-x/460)**1.6); d.line([(x,0),(x,500)],fill=(14,6,26,a))
im.alpha_composite(sh)
logo=Image.open('/home/user/repo/art/ui/logo.png').convert('RGBA')
lw=372; logo=logo.resize((lw,int(logo.height*lw/logo.width)),Image.LANCZOS)
glow=Image.new('RGBA',im.size,(0,0,0,0)); 
a=logo.split()[3].filter(ImageFilter.GaussianBlur(10))
g=Image.new('RGBA',logo.size,(0,0,0,255)); g.putalpha(a.point(lambda v:min(255,int(v*1.2))))
lx,ly=22,150
glow.alpha_composite(g,(lx,ly+4)); im.alpha_composite(glow); im.alpha_composite(logo,(lx,ly))
f=ImageFont.truetype('/home/user/repo/fonts/LilitaOne-Regular.ttf',30)
d=ImageDraw.Draw(im); t='CHAIN YOUR KILLS'
d.text((lx+lw//2,ly+logo.height+30),t,font=f,fill=(255,205,110),anchor='mm',stroke_width=3,stroke_fill=(30,12,30))
im.convert('RGB').save(sys_out:='/home/user/s/cover/feature-1024x500.png')
print(im.size)
