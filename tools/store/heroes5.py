# The FIVE HEROES store shot: each hero's Heroes screen (autoplay `heromenu`; Dec 11 2026 with
# HM_WAIT=3 in the lab so each hero's line has finished typing), four in a 2 x 2 grid, Hollis
# below. Run from a folder holding hm/ (the autoplay shots) and pick/.
from PIL import Image, ImageDraw, ImageFilter
src={'knight':'hm/shot_02_title.png','barb':'hm/shot_03_title.png','mage':'hm/shot_04_title.png','rogue':'hm/shot_01_title.png','warden':'hm/shot_05_title.png'}
# Round-3 store re-shoot (Dec 11 2026): the crop starts left of the speech bubbles (they were
# cut: "'ve got you.") and under the hero tabs (their gold edges showed at the top).
# Store v3 (round-6 fix 7, Dec 13 2026): the panel ends at 1640, over the words band, so each
# cell is 547 high and the crop starts at the speech bubbles' top (the names stay whole).
C=(20,348,1060,1402)
CW,CH=540,547
def cell(k):
    # The crop is a little wider than a cell: it fits the width and sits on a dark blur of
    # itself, with a thin band above and below.
    sharp=Image.open(src[k]).convert('RGB').crop(C)
    sharp=sharp.resize((CW,round(sharp.height*CW/sharp.width)),Image.LANCZOS)
    back=sharp.resize((CW,CH)).filter(ImageFilter.GaussianBlur(24))
    back=Image.blend(back,Image.new('RGB',back.size,(10,6,18)),0.55)
    back.paste(sharp,(0,(CH-sharp.height)//2))
    return back
im=Image.new('RGB',(1080,1920),(20,12,30))
for i,k in enumerate(['knight','barb','mage','rogue']): im.paste(cell(k),((i%2)*540,(i//2)*CH))
w=cell('warden')
bg=Image.open(src['warden']).convert('RGB').crop((C[0],C[1],C[2],C[3])).resize((1080,CH)).filter(ImageFilter.GaussianBlur(30))
bg=Image.blend(bg,Image.new('RGB',bg.size,(10,6,18)),0.5); bg.paste(w,(270,0)); im.paste(bg,(0,2*CH))
d=ImageDraw.Draw(im)
for y in (CH,2*CH): d.line([(0,y),(1080,y)],fill=(255,205,110),width=6)
d.line([(540,0),(540,2*CH)],fill=(255,205,110),width=6)
im.save('pick/heroes.png')
