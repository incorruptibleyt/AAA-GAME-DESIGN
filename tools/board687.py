# v687 board: the step-backs from the 12-critic review of v686, before (v686) and after (v687).
import sys, json
from PIL import Image, ImageDraw, ImageFont
S = "/tmp/claude-0/-home-user/93bd30de-efca-5377-9761-baee19adb00c/scratchpad"
out = sys.argv[1]; rows = json.load(open(sys.argv[2]))
F = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 34)
f2 = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 24)
f3 = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 20)
W = 1400; GAP = 12; COLW = (W - 3 * GAP) // 2
def load(spec):
    im = Image.open(S + "/" + spec[0]).convert("RGB")
    if len(spec) > 1 and spec[1]:
        im = im.crop(tuple(spec[1]))
    return im
def fit(ims, h):
    # several pictures side by side in one column, all at height h
    ims = [im.resize((max(1, int(im.width * h / im.height)), h)) for im in ims]
    w = sum(im.width for im in ims) + 6 * (len(ims) - 1)
    if w > COLW:
        k = COLW / w
        return fit(ims, int(h * k))
    c = Image.new("RGB", (w, h), (24, 22, 28)); x = 0
    for im in ims:
        c.paste(im, (x, 0)); x += im.width + 6
    return c
blocks = []
for r in rows:
    h = r.get("h", 420)
    b = fit([load(s) for s in r["before"]], h); a = fit([load(s) for s in r["after"]], h)
    blocks.append((r["title"], r.get("note", ""), b, a))
H = 130 + sum(max(b.height, a.height) + 92 for _, _, b, a in blocks) + 10
c = Image.new("RGB", (W, H), (24, 22, 28)); d = ImageDraw.Draw(c)
d.text((GAP, 14), "Version 687: repairs before the next six fixes", fill=(255, 220, 120), font=F)
d.text((GAP, 62), "The step-backs the 12 critics found in Version 686, each in the same spot before and after.", fill=(230, 230, 230), font=f3)
d.text((GAP, 92), "BEFORE (v686)", fill=(255, 140, 120), font=f2); d.text((GAP * 2 + COLW, 92), "AFTER (v687)", fill=(140, 255, 160), font=f2)
y = 130
for t, note, b, a in blocks:
    d.text((GAP, y), t, fill=(255, 230, 140), font=f2)
    if note:
        d.text((GAP, y + 32), note, fill=(200, 200, 210), font=f3)
    y += 64 if note else 40
    c.paste(b, (GAP + (COLW - b.width) // 2, y)); c.paste(a, (GAP * 2 + COLW + (COLW - a.width) // 2, y))
    y += max(b.height, a.height) + 28
c = c.crop((0, 0, W, y))
c.save(out, quality=85); print(c.size)
