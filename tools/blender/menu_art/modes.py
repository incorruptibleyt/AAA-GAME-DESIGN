"""Puts the game's own heroes and bosses into the MODES places. python modes.py SCENES CUTOUTS OUT
SCENES = what scenes.py wrote (mode_*.png), CUTOUTS = see-through pictures of the heroes taken in the game."""
import sys; import numpy as np
from PIL import Image, ImageFilter, ImageChops
S, C, O = sys.argv[1:4]
def shade(im, tint, dark=0.0, foot=.0):
    """In the place's light: its colour, darker toward the feet."""
    a = np.asarray(im).astype(np.float32); h = a.shape[0]; k = (1 - dark) * (1 - foot * np.linspace(0, 1, h) ** 2)[:, None, None]; a[..., :3] = np.clip(a[..., :3] * np.array(tint) * k, 0, 255); return Image.fromarray(a.astype(np.uint8), 'RGBA')
def body(n, h, flip=False, solid=True):
    im = Image.open(f'{C}/{n}.png').convert('RGBA')
    if n in ('lich', 'king', 'pharaoh'):     # (their floating orbs are cut away: only the body)
        from scipy import ndimage as nd
        a = np.asarray(im).copy(); lab, k = nd.label(a[..., 3] > 200); big = 1 + np.argmax(nd.sum(a[..., 3] > 200, lab, range(1, k + 1))); m = nd.binary_dilation(lab == big, iterations=2); a[..., 3] = np.where(m, a[..., 3], 0); im = Image.fromarray(a, 'RGBA'); im = im.crop(im.getbbox())
    if flip: im = im.transpose(Image.FLIP_LEFT_RIGHT)
    return im.resize((int(im.width * h / im.height), int(h)), Image.LANCZOS)
def stand(bg, im, x, y, sh=.55, blur=9, trail=None):
    """im with its feet at (x, y), a soft shadow on the floor under it."""
    w, h = im.size; s = Image.new('L', bg.size, 0); e = Image.new('L', (int(w * .9), max(8, int(w * .20))), 0); from PIL import ImageDraw; ImageDraw.Draw(e).ellipse((0, 0, e.width - 1, e.height - 1), fill=int(255 * sh)); s.paste(e, (int(x - e.width / 2), int(y - e.height * .55))); s = s.filter(ImageFilter.GaussianBlur(blur)); bg.paste(Image.new('RGB', bg.size, (4, 2, 6)), (0, 0), s)
    if trail:       # (how fast it runs: its own shape, drawn out behind it and fading)
        for k in range(7, 0, -1): g = Image.new('RGBA', im.size, (*trail, 0)); g.putalpha(im.getchannel('A').filter(ImageFilter.GaussianBlur(3 + k)).point(lambda v, k=k: int(v * .11 * (1 - k / 9)))); bg.paste(g, (int(x - w / 2 - k * w * .085), int(y - h)), g)
    bg.paste(im, (int(x - w / 2), int(y - h)), im)
def save(bg, n): bg = bg.convert('RGB'); bg.save(f'{O}/{n}.webp', quality=88, method=4); print('MODE', n, bg.size)
def scene(n): return Image.open(f'{S}/{n}.webp').convert('RGB')
bg = scene('mode_race'); stand(bg, shade(body('race_barb', 262), (.80, .95, 1.08), .10, .3), 560, 352, trail=(60, 190, 230)); stand(bg, shade(body('race_rogue', 338), (.92, 1.0, 1.10), .0, .25), 800, 392, trail=(60, 190, 230)); save(bg, 'mode_race')
bg = scene('mode_rush'); stand(bg, shade(body('lich', 318), (.90, .72, .72), .18, .45), 470, 356); stand(bg, shade(body('pharaoh', 326), (1.0, .78, .66), .16, .45), 905, 360); stand(bg, shade(body('king', 392), (1.06, .88, .78), 0, .30), 668, 404); save(bg, 'mode_rush')
bg = scene('mode_daily'); stand(bg, shade(body('daily_knight', 300), (1.06, .94, .76), 0, .2), 800, 388); save(bg, 'mode_daily')
save(scene('mode_curses'), 'mode_curses')
save(scene('mode_weekly').point([min(255, int(255 * ((i / 255) ** .8) * 1.18)) for i in range(256)] * 3), 'mode_weekly')      # (a dark room: lifted)
# two of the Crypt Pass's cards are cut from these
for n, x in (('daily', 188), ('curses', 150)): save(Image.open(f'{O}/mode_{n}.webp').crop((x, 0, x + 836, 400)).resize((468, 224), Image.LANCZOS), 'pass_' + n)
# the Crypt King's outfit on all four heroes (the Crypt Pass's card)
try:
    bg = Image.open(f'{S}/../maf/vault_c.webp').convert('RGB').resize((640, 640), Image.LANCZOS).crop((0, 160, 468, 384)); a = np.asarray(bg).astype(np.float32); yy, xx = np.mgrid[0:224, 0:468]; a *= (.12 + .62 * np.exp(-((xx - 234) / 190) ** 2 - ((yy - 95) / 120) ** 2))[..., None] * np.array([1.0, .86, .62]); bg = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    for n, x, h in (('set_mage', 62, 196), ('set_barbarian', 420, 196), ('set_rogue', 330, 206), ('set_knight', 178, 214)): stand(bg, shade(body(n, h), (1.05, .98, .88), 0, .2), x, 222, blur=5)
    save(bg, 'pass_looks')
except FileNotFoundError as e: print(e)
