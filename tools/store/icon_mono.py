from PIL import Image, ImageDraw
S=4; W=432
im=Image.new("L",(W*S,W*S),0); d=ImageDraw.Draw(im)
def P(pts): return [(x*S,y*S) for x,y in pts]
c=216
# crown: band + three points with ball tips
d.polygon(P([(136,150),(136,112),(164,132),(190,96),(216,124),(242,96),(268,132),(296,112),(296,150)]),fill=255)
for x,y in [(136,106),(190,90),(242,90),(296,106)]:
    d.ellipse(P([(x-9,y-9),(x+9,y+9)]),fill=255)
d.ellipse(P([(207,104),(225,122)]),fill=255)
# skull dome
d.ellipse(P([(124,150),(308,318)]),fill=255)
# jaw
d.rounded_rectangle(P([(160,270),(272,334)]),radius=18*S,fill=255)
# crown band gap line
d.rectangle(P([(136,150),(296,158)]),fill=0)
# eyes
d.ellipse(P([(152,206),(206,258)]),fill=0)
d.ellipse(P([(226,206),(280,258)]),fill=0)
# nose
d.polygon(P([(216,262),(204,288),(228,288)]),fill=0)
# teeth gaps
for x in (186,206,226,246):
    d.rectangle(P([(x-3,304),(x+3,334)]),fill=0)
d.rectangle(P([(160,300),(272,305)]),fill=0)
im=im.resize((W,W),Image.LANCZOS)
out=Image.new("RGBA",(W,W),(255,255,255,0)); out.putalpha(im)
out.save("adaptive-mono-432.png")
prev=Image.new("RGB",(W,W),(40,60,80)); prev.paste((230,240,255),(0,0),im)
ImageDraw.Draw(prev).ellipse((W*0.17,W*0.17,W*0.83,W*0.83),outline=(255,80,80),width=2)
prev.save("mono_prev.png")
