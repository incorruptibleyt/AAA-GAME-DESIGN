"""Bone Chain intro v3 "Wake-Up Call": in-engine shots from cine.gd + the hook line + the real logo slam.
Usage: python3 edit_v3.py OUT.mp4 [film|sting|clean]
  film  = full first-launch film (~21 s), clean = same with no words (for an AI polish pass),
  sting = the every-launch sting (bonk + short logo)."""
import sys, glob, math
sys.path.insert(0, '/tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad/tools')
import numpy as np, subprocess
from PIL import Image, ImageFilter
import edit as E
S = E.S
from PIL import ImageFont
F_BIG = ImageFont.truetype(E.G + '/fonts/LilitaOne-Regular.ttf', 120)

def fr(shot):
    return sorted(glob.glob(f'{S}/film/{shot}/f*.png'))

# (shot, first frame, frame count)
SEG = [('king_sleep', 15, 66), ('door_top', 3, 72), ('chain_pit', 10, 108),
       ('fall', 0, 91), ('bonk', 0, 133), ('rogue_jump', 0, 82)]
TITLE_LEN = 90
STING_SEG = [('bonk', 12, 106)]
STING_TITLE = 45

def starts(seg):
    out, t = {}, 0
    for name, a, n in seg:
        out[name] = t; t += n
    return out, t

FALL_PASS = [18, 41, 63, 86]        # fall frames where the skeleton drops through a floor
FALL_NEW = [25, 48, 70]             # fall frames where the next floor appears
BONK_HIT = 24                       # bonk frame where it lands on the King
BONK_ROAR = 99                      # bonk frame of the roar
HOOK = (100, 133)                   # "You woke the King." on bonk frames

def pick(seg, n):
    t = 0
    for name, a, cnt in seg:
        if n < t + cnt: return name, a + (n - t), n - t, cnt
        t += cnt
    return None, 0, 0, 0

def frame(seg, n, words, frames_cache):
    name, f, local, cnt = pick(seg, n)
    if name is None:
        return None
    a = E.grade(E.load(frames_cache[name][min(f, len(frames_cache[name]) - 1)]), 1.0)
    if name == 'fall':
        for p in FALL_NEW:            # a quick light pop as each new floor opens up below
            d = f - p
            if 0 <= d < 5: a = a + 255 * 0.22 * math.exp(-d * 0.9)
    if name == 'bonk':
        d = f - BONK_HIT
        if 0 <= d < 6: a = a + np.array([255, 230, 190], np.float32) * 0.35 * math.exp(-d * 0.8)
        d = f - BONK_ROAR
        if 0 <= d < 6: a = a + np.array([255, 120, 60], np.float32) * 0.18 * math.exp(-d * 0.7)
        if words and HOOK[0] <= f < HOOK[1]:
            k = f - HOOK[0]; L = HOOK[1] - HOOK[0]
            ha = min(E.ease(k / 7), 1 - E.ease((k - (L - 6)) / 6))
            if ha > 0:
                a = E.over(a, E.text_layer(['You woke', 'the King.'], F_BIG, ha, 1380))
    # white-hot flash into the title over the last frames of the last shot
    if local >= cnt - 6 and seg[-1][0] == name:
        a = a + 255 * 0.85 * E.ease((local - (cnt - 6)) / 6)
    # tiny fade in from black at the very start
    if n < 8: a = a * E.ease(n / 8)
    return a

def main():
    out = sys.argv[1]; mode = sys.argv[2] if len(sys.argv) > 2 else 'film'
    seg = STING_SEG if mode == 'sting' else SEG
    tl = STING_TITLE if mode == 'sting' else TITLE_LEN
    words = mode == 'film'
    cache = {name: fr(name) for name, _, _ in seg}
    _, N = starts(seg)
    bonk = fr('bonk')
    bg = E.load(bonk[110]).filter(ImageFilter.GaussianBlur(20))
    E._title_bg = E.grade(bg, 0.42, 0.85)
    p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{E.W}x{E.H}', '-r', '30',
                          '-i', '-', '-c:v', 'libx264', '-preset', 'medium', '-crf', '14', '-pix_fmt', 'yuv420p', out], stdin=subprocess.PIPE)
    for n in range(N + (tl if mode != 'clean' else 0)):
        if n < N:
            a = frame(seg, n, words, cache)
        else:
            f = n - N
            a = E.title(f)
            if mode == 'sting':   # shorter logo hold, own fade
                a = a * (1 - E.ease((f / 30 - 1.05) / 0.45))
        p.stdin.write(np.clip(E.grain(a, n, 2.0), 0, 255).astype(np.uint8).tobytes())
    p.stdin.close(); p.wait()
    print(mode, 'frames', N, '+ title', tl)

if __name__ == '__main__':
    main()
