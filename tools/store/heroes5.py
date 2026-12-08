from PIL import Image, ImageDraw, ImageFilter
src={'knight':'hm/shot_02_title.png','barb':'hm/shot_03_title.png','mage':'hm/shot_04_title.png','rogue':'hm/shot_01_title.png','warden':'hm/shot_05_title.png'}
C=(50,230,1030,1394)
def cell(k): return Image.open(src[k]).convert('RGB').crop(C).resize((540,640),Image.LANCZOS)
im=Image.new('RGB',(1080,1920),(20,12,30))
for i,k in enumerate(['knight','barb','mage','rogue']): im.paste(cell(k),((i%2)*540,(i//2)*640))
w=cell('warden')
bg=Image.open(src['warden']).convert('RGB').crop(C).resize((1080,640)).filter(ImageFilter.GaussianBlur(30))
bg=Image.blend(bg,Image.new('RGB',bg.size,(10,6,18)),0.5); bg.paste(w,(270,0)); im.paste(bg,(0,1280))
d=ImageDraw.Draw(im)
for y in (640,1280): d.line([(0,y),(1080,y)],fill=(255,205,110),width=6)
d.line([(540,0),(540,1280)],fill=(255,205,110),width=6)
im.save('pick/heroes.png')
