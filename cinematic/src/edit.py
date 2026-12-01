"""Bone Chain opening cinematic: the edit. Builds 1080x1920 30 fps frames with PIL and pipes
them to ffmpeg (video only; sound is mixed by mix.py). Usage: python3 edit.py OUT.mp4 [from to]"""
import sys, glob, math, random, subprocess
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops, ImageEnhance
import numpy as np

S = '/tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad'
G = S + '/game'
W, H = 1080, 1920
FPS = 30

def frames(d):
    return sorted(glob.glob(f'{S}/film/{d}/f*.png'))

BIG = frames('bigchain'); CRYPT = frames('crypt1'); EYES = frames('eyes_rows'); KING = frames('king_wakes'); CHAIN = frames('chain_shot')
GP = [sorted(glob.glob(f'{S}/foot/g{n}/*.png')) for n in (5, 7, 9, 10)]

LOGO = Image.open(G + '/art/ui/logo.png').convert('RGBA')
F_HOOK = ImageFont.truetype(G + '/fonts/LilitaOne-Regular.ttf', 94)
F_TAG = ImageFont.truetype(G + '/fonts/LilitaOne-Regular.ttf', 74)

# ---- timeline (frames)
T_BUMP = (0, 45)
T_CRYPT = (45, 120)
T_EYES = (120, 195)
T_DOWN = (195, 255)
T_KING = (255, 345)
T_CHAIN = (345, 465)
T_TITLE = (465, 555)
TOTAL = 555

_vig = None
def vignette(k=0.55):
    global _vig
    if _vig is None:
        y, x = np.mgrid[0:H, 0:W]
        d = np.sqrt(((x - W / 2) / (W * 0.62)) ** 2 + ((y - H / 2) / (H * 0.62)) ** 2)
        _vig = np.clip(1.0 - k * np.clip(d - 0.45, 0, 1) ** 1.6, 0, 1)[..., None]
    return _vig

def grade(im, bright=1.0, sat=1.0):
    a = np.asarray(im.convert('RGB')).astype(np.float32)
    a *= vignette() * bright
    if sat != 1.0:
        g = a.mean(axis=2, keepdims=True); a = g + (a - g) * sat
    return a

def grain(a, f, amt=5.0):
    rng = np.random.default_rng(f)
    n = rng.normal(0, amt, (H // 2, W // 2, 1)).astype(np.float32)
    n = np.repeat(np.repeat(n, 2, axis=0), 2, axis=1)
    return a + n

def load(path):
    return Image.open(path).convert('RGB')

def zoom(im, k, cx=0.5, cy=0.5):
    if abs(k - 1.0) < 1e-4: return im
    w2, h2 = W / k, H / k
    x0 = (W - w2) * cx; y0 = (H - h2) * cy
    return im.resize((W, H), Image.BICUBIC, box=(x0, y0, x0 + w2, y0 + h2))

def ease(x):
    x = min(max(x, 0.0), 1.0); return x * x * (3 - 2 * x)

# ---- the bumper: a red-hot iron chain link in the dark that cools to gold
def _ring(d, cx, cy, lw, lh, th, fill):
    d.rounded_rectangle((cx - lw / 2, cy - lh / 2, cx + lw / 2, cy + lh / 2), radius=min(lw, lh) / 2, fill=fill)
    d.rounded_rectangle((cx - lw / 2 + th, cy - lh / 2 + th, cx + lw / 2 - th, cy + lh / 2 - th), radius=min(lw, lh) / 2 - th, fill=0)

def link_mask(scale=1.0):
    """Two interlocked links: an upright one through a flat one."""
    ss = 2
    w2, h2 = W * ss, H * ss
    cx = w2 / 2; cy = h2 / 2
    th = 64 * ss
    a = Image.new('L', (w2, h2), 0); _ring(ImageDraw.Draw(a), cx, cy - 60 * ss, 270 * ss, 470 * ss, th, 255)
    b = Image.new('L', (w2, h2), 0); _ring(ImageDraw.Draw(b), cx, cy + 170 * ss, 470 * ss, 270 * ss, th, 255)
    # the upright link passes behind the flat one's top bar and in front of its bottom bar
    top_bar = Image.new('L', (w2, h2), 0); ImageDraw.Draw(top_bar).rectangle((0, cy + 170 * ss - 135 * ss - 4, w2, cy + 170 * ss - 135 * ss + th + 4), fill=255)
    a_np = np.asarray(a).astype(np.float32); b_np = np.asarray(b).astype(np.float32); tb = np.asarray(top_bar).astype(np.float32) / 255
    gap_b = np.asarray(Image.fromarray(b_np.astype(np.uint8)).filter(ImageFilter.MaxFilter(13))).astype(np.float32) / 255
    a_cut = a_np * (1 - tb * gap_b)                 # hidden behind the top bar of b (with a dark seam)
    gap_a = np.asarray(Image.fromarray(a_cut.astype(np.uint8)).filter(ImageFilter.MaxFilter(13))).astype(np.float32) / 255
    b_cut = b_np * (1 - (1 - tb) * gap_a)            # b's bottom bar hidden behind a
    m = np.maximum(a_cut, b_cut)
    return Image.fromarray(m.astype(np.uint8)).resize((W, H), Image.LANCZOS)

_lm = None
def bumper(f):
    global _lm
    if _lm is None:
        _lm = np.asarray(link_mask()).astype(np.float32) / 255.0
        # bevel: lighter towards the upper-left inside of the metal
        b = Image.fromarray((_lm * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(14))
        _lm_b = np.asarray(b).astype(np.float32) / 255.0
        sh = np.roll(np.roll(_lm_b, -10, 0), -10, 1)
        globals()['_bevel'] = np.clip((_lm_b - sh) * 3.0 + 0.5, 0, 1)
    t = f / FPS
    heat = ease(t / 0.45)          # glows up
    cool = ease((t - 0.55) / 0.6)  # cools to gold
    out = ease((t - 1.25) / 0.25)  # fades to black
    hot = np.array([255, 80, 20], np.float32); gold = np.array([235, 165, 60], np.float32)
    col = hot * (1 - cool) + gold * cool
    bev = globals()['_bevel'][..., None]
    metal = _lm[..., None] * col * (0.3 + 0.75 * bev) * heat
    glow_i = Image.fromarray(np.clip(_lm * 255, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(40))
    glow = np.asarray(glow_i).astype(np.float32)[..., None] / 255.0 * col * (0.7 - 0.4 * cool) * heat
    a = np.zeros((H, W, 3), np.float32) + np.array([6, 4, 10], np.float32)
    a += glow * 1.3 + metal
    # sparks rising off the hot iron
    rng = random.Random(7)
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    for i in range(40):
        born = rng.uniform(0.1, 1.0); life = rng.uniform(0.4, 0.8)
        k = (t - born) / life
        if 0 <= k <= 1:
            x = W / 2 + rng.uniform(-150, 150) + math.sin(k * 6 + i) * 20
            y = H / 2 + rng.uniform(-260, 260) - k * rng.uniform(150, 420)
            r = 3.5 * (1 - k) + 1
            c = (255, int(150 + 80 * k), 60)
            d.ellipse((x - r, y - r, x + r, y + r), fill=c)
    a = np.asarray(img).astype(np.float32) * (1 - out)
    return a

def text_layer(lines, font, alpha, y, fill=(244, 228, 200), stroke=(20, 10, 18)):
    lay = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    yy = y
    for ln in lines:
        tw = d.textlength(ln, font=font)
        d.text(((W - tw) / 2, yy), ln, font=font, fill=fill + (255,), stroke_width=6, stroke_fill=stroke + (255,))
        yy += font.size * 1.18
    sh = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    sh.paste((0, 0, 0, 170), (0, 0), lay.split()[3].filter(ImageFilter.GaussianBlur(16)))
    out = Image.alpha_composite(sh, lay)
    if alpha < 1.0:
        r, g, b, a = out.split(); a = a.point(lambda v: int(v * alpha)); out = Image.merge('RGBA', (r, g, b, a))
    return out

def over(a, lay):
    base = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert('RGBA')
    return np.asarray(Image.alpha_composite(base, lay).convert('RGB')).astype(np.float32)

_title_bg = None
def title(f):
    global _title_bg
    t = f / FPS
    if _title_bg is None:
        bg = load(CRYPT[-1]).filter(ImageFilter.GaussianBlur(10))
        _title_bg = grade(bg, 0.55, 0.85)
    a = _title_bg * ease(t / 0.15)
    slam = 0.12
    k = ease((t - 0.03) / slam)
    if t >= 0.03:
        sc = 1.9 - 0.9 * k if t < 0.03 + slam else 1.0 + 0.025 * math.exp(-(t - 0.15) * 6) * math.sin((t - 0.15) * 40)
        lw = int(1000 * sc); lh = int(LOGO.height * lw / LOGO.width)
        lg = LOGO.resize((lw, lh), Image.LANCZOS)
        if k < 1:
            r, g, b, al = lg.split(); al = al.point(lambda v: int(v * k)); lg = Image.merge('RGBA', (r, g, b, al))
        lay = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        cy = 760
        lay.paste(lg, ((W - lw) // 2, cy - lh // 2), lg)
        # warm glow behind the words
        gl = lay.split()[3].filter(ImageFilter.GaussianBlur(36))
        glow = Image.new('RGBA', (W, H), (255, 140, 40, 0)); glow.putalpha(gl.point(lambda v: int(v * 0.55)))
        a = over(a, glow); a = over(a, lay)
    # the flash and shockwave as the words land
    fl = math.exp(-max(t - 0.15, 0) * 9) if t >= 0.15 else 0.0
    a = a + np.array([255, 200, 140], np.float32) * 0.3 * fl
    if 0.15 <= t < 0.7:
        ring = Image.new('L', (W, H), 0); d = ImageDraw.Draw(ring)
        rr = 120 + (t - 0.15) * 1900; wd = 26 * (1 - (t - 0.15) / 0.55)
        d.ellipse((W / 2 - rr, 760 - rr * 0.55, W / 2 + rr, 760 + rr * 0.55), outline=255, width=max(int(wd), 1))
        ring = np.asarray(ring.filter(ImageFilter.GaussianBlur(6))).astype(np.float32)[..., None] / 255.0
        a = a + ring * np.array([255, 170, 80], np.float32) * (1 - (t - 0.15) / 0.55)
    rng = random.Random(3)
    emb = Image.new('RGBA', (W, H), (0, 0, 0, 0)); de = ImageDraw.Draw(emb)
    for i in range(70):
        born = rng.uniform(-1.0, 2.6); life = rng.uniform(1.2, 2.2)
        kk = (t - born) / life
        if 0 <= kk <= 1:
            x = rng.uniform(80, W - 80) + math.sin(kk * 5 + i) * 30
            y = H * 0.95 - kk * rng.uniform(700, 1500)
            r = rng.uniform(2, 5) * (1 - kk * 0.6)
            al = int(255 * min(1, 4 * kk) * (1 - kk))
            de.ellipse((x - r, y - r, x + r, y + r), fill=(255, rng.randint(120, 190), 60, al))
    a = over(a, emb.filter(ImageFilter.GaussianBlur(1.2)))
    if 0.55 <= t <= 1.15:
        sw = (t - 0.55) / 0.6
        lw2 = 1000; lh2 = int(LOGO.height * lw2 / LOGO.width)
        al = LOGO.resize((lw2, lh2), Image.LANCZOS).split()[3]
        band = Image.new('L', (lw2, lh2), 0); db = ImageDraw.Draw(band)
        x = -200 + sw * (lw2 + 400)
        db.polygon([(x, 0), (x + 90, 0), (x - 30, lh2), (x - 120, lh2)], fill=200)
        band = band.filter(ImageFilter.GaussianBlur(18))
        m = ImageChops.multiply(band, al)
        shine = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        lay2 = Image.new('RGBA', (lw2, lh2), (255, 246, 220, 0)); lay2.putalpha(m)
        shine.paste(lay2, ((W - lw2) // 2, 760 - lh2 // 2), lay2)
        a = over(a, shine)
    ta = ease((t - 0.7) / 0.4)
    if ta > 0:
        a = over(a, text_layer(['Dash. Chain. Descend.'], F_TAG, ta, 920, fill=(240, 222, 190)))
    a *= 1 - ease((t - 2.55) / 0.45)   # fade out (the game fades in from black)
    return a

def frame(n):
    if n < T_BUMP[1]:
        a = grade(load(BIG[min(8 + n, len(BIG) - 1)]), 1.1)
        return a * (1 - ease((n - 36) / 9))
    if n < T_CRYPT[1]:
        f = n - T_CRYPT[0]
        a = grade(load(CRYPT[6 + f]), 1.05)
        a *= ease(f / 8)
        if f >= 67:   # cross-dissolve into the eyes
            b = grade(load(EYES[10 + f - 75]), 1.0) if 10 + f - 75 >= 0 else a
            a = a * (1 - (f - 67) / 8) + b * ((f - 67) / 8)
        return a
    if n < T_EYES[1]:
        f = n - T_EYES[0]
        im = zoom(load(EYES[10 + f]), 1.12, 0.5, 0.32)
        return grade(im, 1.25)
    if n < T_DOWN[1]:
        f = n - T_DOWN[0]
        i, j = divmod(f, 15)
        def floor_img(ii, jj):
            im = load(GP[ii][min(jj, 17)])
            return grade(zoom(im, 1.06 + 0.06 * jj / 14.0, 0.5, 0.45), 0.72, 0.85) * np.array([1.0, 0.93, 0.86], np.float32)
        a = floor_img(i, j)
        if j >= 11 and i < 3:
            # we drop through the floor: this place slides up, the next one rises in from below
            k = ease((j - 11 + 1) / 5.0)
            b = floor_img(i + 1, 0)
            acc = np.zeros_like(a)
            for sub in range(3):
                kk = min(k + sub * 0.04, 1.0); off = int(H * kk)
                fr = np.zeros_like(a)
                fr[:H - off] = a[off:]
                fr[H - off:] = b[:off]
                acc += fr
            a = acc / 3
            # a dark band where the floors meet (the rock between them)
            off = int(H * k); y0 = max(H - off - 60, 0); y1 = min(H - off + 60, H)
            a[y0:y1] *= 0.15
        return a
    if n < T_KING[1]:
        f = n - T_KING[0]
        src = min(f, len(KING) - 1)
        im = load(KING[src])
        if f >= len(KING) - 1: im = zoom(im, 1.0 + 0.004 * (f - len(KING) + 1))
        a = grade(im, 1.0)
        ha = ease((f - 38) / 8)
        if ha > 0:
            a = a * (1 - 0.25 * ha)
            a = over(a, text_layer(['The Skeleton King', 'waits at the bottom.'], F_HOOK, ha, 250))
        return a
    if n < T_CHAIN[1]:
        f = n - T_CHAIN[0]
        a = grade(load(CHAIN[min(f, len(CHAIN) - 1)]), 1.0)
        if f < 2: a = a + 255 * 0.25 * (1 - f / 2)
        return a
    return title(n - T_TITLE[0])

def main():
    out = sys.argv[1]
    a0, a1 = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (0, TOTAL)
    p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS),
                          '-i', '-', '-c:v', 'libx264', '-preset', 'medium', '-crf', '14', '-pix_fmt', 'yuv420p', out], stdin=subprocess.PIPE)
    for n in range(a0, a1):
        a = frame(n)
        a = grain(a, n, 2.0)
        p.stdin.write(np.clip(a, 0, 255).astype(np.uint8).tobytes())
    p.stdin.close(); p.wait()

if __name__ == '__main__':
    main()
