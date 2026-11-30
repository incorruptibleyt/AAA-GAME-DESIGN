import sys, numpy as np
from PIL import Image, ImageFilter, ImageDraw
src, out = sys.argv[1], sys.argv[2]
import os; VIG=float(os.environ.get("VIG","0.32"))
im = Image.open(src).convert("RGB").resize((1024,1024), Image.LANCZOS)
# deepen the corners a little (critics: more centre-to-edge contrast)
y, x = np.mgrid[0:1024, 0:1024] / 1023.0
r = np.sqrt((x-0.5)**2 + (y-0.45)**2) / 0.72
v = 1.0 - VIG*np.clip((r-0.55)/0.45, 0, 1)**1.6
a = np.asarray(im).astype(np.float32) * v[..., None]
im = Image.fromarray(np.clip(a,0,255).astype(np.uint8))
im.save(f"{out}/icon-1024.png"); im.resize((512,512), Image.LANCZOS).save(f"{out}/icon-512.png")
im.resize((192,192), Image.LANCZOS).save(f"{out}/icon-192.png")
# adaptive: launchers show about the middle 2/3 of the 432 layer. Fit the painting to 304 px.
A, P = 432, 304
bg = im.resize((A, A), Image.LANCZOS).filter(ImageFilter.GaussianBlur(18))
bg = Image.fromarray((np.asarray(bg).astype(np.float32)*0.75).astype(np.uint8))
bg.save(f"{out}/adaptive-bg-432.png")
small = im.resize((P, P), Image.LANCZOS).convert("RGBA")
m = Image.new("L", (P*4, P*4), 0); ImageDraw.Draw(m).rounded_rectangle((0,0,P*4-1,P*4-1), radius=P*4//6, fill=255)
m = m.resize((P,P), Image.LANCZOS).filter(ImageFilter.GaussianBlur(5))
small.putalpha(m)
fg = Image.new("RGBA", (A, A), (0,0,0,0)); fg.alpha_composite(small, ((A-P)//2, (A-P)//2)); fg.save(f"{out}/adaptive-fg-432.png")
# monochrome (themed icons): bright parts of the art (skull, fists, crown, flash) as a white silhouette
g = np.asarray(im.resize((P,P), Image.LANCZOS).convert("L")).astype(np.float32)
mono = np.clip((g-150)/50, 0, 1)*255
mo = Image.new("RGBA", (A,A), (0,0,0,0)); ml = Image.fromarray(mono.astype(np.uint8)).filter(ImageFilter.MedianFilter(5))
mo.paste(Image.new("RGBA",(P,P),(255,255,255,255)), ((A-P)//2,(A-P)//2), ml); mo.save(f"{out}/adaptive-mono-432.png")
