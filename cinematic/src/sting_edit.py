"""Startup sting (every launch): AI-repainted chain + King eyes (Kling o3 on v2 frames) then the real logo slam.
Usage: python3 sting_edit.py OUT.mp4"""
import sys, glob
sys.path.insert(0, '/tmp/claude-0/-home-user/62dc963b-94c5-5aa0-adee-72de35c0606e/scratchpad/tools')
import numpy as np, subprocess
from PIL import ImageFilter
import edit as E
S = E.S
UP = sorted(glob.glob(f'{S}/rp/kup/*.png'))
N = len(UP)
TITLE = 60          # 2.0 s of logo
TOTAL = N + TITLE

def frame(n):
    if n < N:
        a = E.grade(E.load(UP[n]), 1.0)
        k = (n - (N - 5)) / 5
        if k > 0: a = a + 255 * 0.85 * E.ease(k)
        return a
    f = n - N
    a = E.title(f)
    return a * (1 - E.ease((f / 30 - 1.55) / 0.45))

def main():
    out = sys.argv[1]
    bg = E.load(UP[N - 12]).filter(ImageFilter.GaussianBlur(22))
    E._title_bg = E.grade(bg, 0.42, 0.85)
    p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{E.W}x{E.H}', '-r', '30',
                          '-i', '-', '-c:v', 'libx264', '-preset', 'medium', '-crf', '14', '-pix_fmt', 'yuv420p', out], stdin=subprocess.PIPE)
    for n in range(TOTAL):
        p.stdin.write(np.clip(E.grain(frame(n), n, 2.0), 0, 255).astype(np.uint8).tobytes())
    p.stdin.close(); p.wait()

if __name__ == '__main__':
    main()
