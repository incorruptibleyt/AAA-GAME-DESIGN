"""Fix 4 of the Jan 1 2027 review: recorded room tone for each floor, the tavern hearth, and
footsteps. Made on Higgsfield (Mirelo text-to-sfx 2): 12 s of each room, 4 s of walking.

  python3 room_tone.py IN_DIR OUT_DIR
IN_DIR holds <n>.wav (n = the Ambience theme index, 0-13) and step0.wav, step2.wav.
Each room becomes a seamless loop (its last 1.5 s cross-faded into its start), with the rumble
under 80 Hz taken out (phones can't play it, and it only ate headroom), set so the part a
phone can play (above 150 Hz) sits at the same loudness in every room (the loudest pops squeezed by at most 8 dB). Each footstep is cut
out on its own (from its start to just before the next), faded, and set to one level.
"""
import os, subprocess, sys
import numpy as np
SR = 44100
def load(p):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-ac", "2", "-ar", str(SR), "-af", "highpass=f=80:poles=2", "-f", "f32le", "-"], capture_output=True).stdout
    return np.frombuffer(r, np.float32).reshape(-1, 2).copy()
def lufs(x, hp=150):
    p = subprocess.run(["ffmpeg", "-v", "info", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-af", f"highpass=f={hp},ebur128", "-f", "null", "-"], input=x.astype(np.float32).tobytes(), capture_output=True).stderr.decode()
    return float([l for l in p.splitlines() if l.strip().startswith("I:")][-1].split()[1])
def save(y, p):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", p], input=y.astype(np.float32).tobytes(), check=True)
def limit(x):
    r = subprocess.run(["ffmpeg", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-af", "alimiter=limit=0.89:attack=2:release=60:level=false", "-f", "f32le", "-"], input=x.astype(np.float32).tobytes(), capture_output=True).stdout
    return np.frombuffer(r, np.float32).reshape(-1, 2).copy()
src, out = sys.argv[1:3]
ROOM = -14.0
for n in range(14):
    x = load(os.path.join(src, f"{n}.wav"))
    F = int(1.5 * SR)
    y = x[:len(x) - F].copy()
    t = np.linspace(0, np.pi / 2, F)[:, None]
    y[:F] = x[len(x) - F:] * np.cos(t) + x[:F] * np.sin(t)
    # up to the room level, but squeeze the loudest pops by at most 8 dB to get there
    g = ROOM - lufs(y)
    g = min(g, -1.0 + 8.0 - 20 * np.log10(np.abs(y).max()))
    y = limit(y * 10 ** (g / 20))
    save(y, os.path.join(out, f"amb_{n}.ogg"))
    print(n, f"{len(y)/SR:.1f}s  {lufs(y):.1f} LUFS(>150Hz)  peak {20*np.log10(np.abs(y).max()):.1f} dB")
k = 0
for f in ["step0", "step2"]:
    x = load(os.path.join(src, f + ".wav"))
    m = np.abs(x).max(1)
    w = SR // 100
    env = np.array([m[i:i + w].max() for i in range(0, len(m) - w, w)])
    thr = env.max() * 0.25
    on = [i for i in range(1, len(env)) if env[i] > thr and env[i - 1] <= thr]
    on = [o for j, o in enumerate(on) if j == 0 or o - on[j - 1] > 15]   # 150 ms apart
    for j, o in enumerate(on):
        a = max(0, o * w - SR // 200)
        b = min(len(x), (on[j + 1] * w - SR // 100) if j + 1 < len(on) else a + int(0.3 * SR), a + int(0.3 * SR))
        s = x[a:b].copy()
        if len(s) < SR // 10: continue
        fo = int(0.06 * SR); s[-fo:] *= np.linspace(1, 0, fo)[:, None]
        s *= 0.7 / np.abs(s).max()
        save(s, os.path.join(out, f"step_{k}.ogg")); print("step", k, f, f"{len(s)/SR:.2f}s"); k += 1
