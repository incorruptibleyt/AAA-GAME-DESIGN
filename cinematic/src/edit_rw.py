"""First-launch film + startup sting from the Runway Aleph 2 light-touch polish of the v2 in-game film.
Usage: python3 edit_rw.py film OUT.mp4   |   python3 edit_rw.py sting OUT.mp4"""
import sys, glob, subprocess
sys.path.insert(0, '/tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad/tools')
import numpy as np
from PIL import Image, ImageFilter
import edit as E
RW = sorted(glob.glob(f'{E.S}/rp/rw/*.png'))     # 465 frames = v2 frames 0..464 (no text)
KC = sorted(glob.glob(f'{E.S}/rp/kup/*.png'))[:45]  # Kling o3 red-hot chain (Runway lost the heat)

def bloom(a, thr=185.0, amt=0.7, r=22):
    lum = a.mean(axis=2)
    m = np.clip((lum - thr) / (255 - thr), 0, 1)[..., None] * a
    im = Image.fromarray(np.clip(m, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))
    return a + amt * np.asarray(im).astype(np.float32)

def rw(n):
    if n < len(KC):
        return E.grade(E.load(KC[n]), 1.05) * (1 - E.ease((n - 36) / 9))
    a = E.grade(E.load(RW[min(n, len(RW) - 1)]), 1.0)
    if E.T_KING[0] <= n < E.T_KING[1]:
        a = bloom(a)
    if 45 <= n < 56:   # Runway kept a ghost of its chain here: rise from black
        a = a * E.ease((n - 45) / 11)
    return a

def film(n):
    if n < E.T_TITLE[0]:
        a = rw(n)
        if n < E.T_BUMP[0] + 6: a *= E.ease(n / 6)
        if E.T_KING[0] <= n < E.T_KING[1]:
            f = n - E.T_KING[0]; ha = E.ease((f - 38) / 8)
            if ha > 0:
                a = a * (1 - 0.25 * ha)
                a = E.over(a, E.text_layer(['The Skeleton King', 'waits at the bottom.'], E.F_HOOK, ha, 250))
        return a
    return E.title(n - E.T_TITLE[0])

# sting: chain 0-1.5 s (frames 0-44) + King 9.0-11.0 s (frames 270-329) + 2 s logo
STING = list(range(0, 45)) + list(range(270, 330))
def sting(n):
    N = len(STING)
    if n < N:
        a = rw(STING[n])
        if n < 4: a *= E.ease(n / 4)
        k = (n - (N - 5)) / 5
        if k > 0: a = a + 255 * 0.85 * E.ease(k)
        return a
    f = n - N
    return E.title(f) * (1 - E.ease((f / 30 - 1.55) / 0.45))

def main():
    mode, out = sys.argv[1], sys.argv[2]
    if mode == 'film':
        E._title_bg = E.grade(E.load(RW[110]).filter(ImageFilter.GaussianBlur(10)), 0.55, 0.85)
        fn, total = film, E.TOTAL
    else:
        E._title_bg = E.grade(E.load(RW[320]).filter(ImageFilter.GaussianBlur(22)), 0.42, 0.85)
        fn, total = sting, len(STING) + 60
    p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{E.W}x{E.H}', '-r', '30',
                          '-i', '-', '-c:v', 'libx264', '-preset', 'medium', '-crf', '14', '-pix_fmt', 'yuv420p', out], stdin=subprocess.PIPE)
    for n in range(total):
        p.stdin.write(np.clip(E.grain(fn(n), n, 2.0), 0, 255).astype(np.uint8).tobytes())
    p.stdin.close(); p.wait()

if __name__ == '__main__':
    main()
