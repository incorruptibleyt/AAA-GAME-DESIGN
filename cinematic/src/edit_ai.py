"""Bone Chain opening cinematic, AI version: the Canva H3 Max clip (upscaled to 1080x1920 30 fps in
ai/up/) + hook line + the real BONE CHAIN logo title card drawn in code (from edit.py).
Usage: python3 edit_ai.py OUT.mp4 [from to]"""
import sys, subprocess
sys.path.insert(0, '/tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad/tools')
import numpy as np
from PIL import Image, ImageFilter
import edit as E

S = E.S
UP = [f'{S}/ai/up/{i:04d}.png' for i in range(1, 454)]
N_AI = len(UP)            # 453 frames = 15.1 s
T_EYES = (93, 218)        # the skeleton rows shot (3.08-7.25 s)
T_HOOK = (236, 330)       # hook line over the King on his throne
T_TITLE = N_AI
TOTAL = N_AI + 90

_top = None
def top_dark():
    # darkens the top of the skeleton-rows shot, where the AI put a big banner
    global _top
    if _top is None:
        y = np.linspace(0, 1, E.H)[:, None, None]
        _top = 0.07 + 0.93 * np.clip((y - 0.2) / 0.32, 0, 1) ** 1.5
    return _top

def frame(n):
    if n < N_AI:
        a = E.grade(E.load(UP[n]), 1.0)
        if T_EYES[0] <= n < T_EYES[1]:
            a = a * top_dark()
        if T_HOOK[0] <= n < T_HOOK[1]:
            f = n - T_HOOK[0]; L = T_HOOK[1] - T_HOOK[0]
            ha = min(E.ease(f / 12), 1 - E.ease((f - (L - 10)) / 10))
            if ha > 0:
                a = E.over(a, E.text_layer(['The Skeleton King', 'waits at the bottom.'], E.F_HOOK, ha, 230))
        # white-hot flash into the title on the last frames of the roar
        k = (n - (N_AI - 6)) / 6
        if k > 0:
            a = a + 255 * 0.85 * E.ease(k)
        return a
    return E.title(n - T_TITLE)

def main():
    out = sys.argv[1]
    a0, a1 = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (0, TOTAL)
    bg = E.load(UP[70]).filter(ImageFilter.GaussianBlur(10))
    E._title_bg = E.grade(bg, 0.5, 0.85)
    p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{E.W}x{E.H}', '-r', str(E.FPS),
                          '-i', '-', '-c:v', 'libx264', '-preset', 'medium', '-crf', '14', '-pix_fmt', 'yuv420p', out], stdin=subprocess.PIPE)
    for n in range(a0, a1):
        a = E.grain(frame(n), n, 2.0)
        p.stdin.write(np.clip(a, 0, 255).astype(np.uint8).tobytes())
    p.stdin.close(); p.wait()

if __name__ == '__main__':
    main()
