# Menu sounds for Bone Chain (first 30 seconds polish, Dec 16 2026): the tap on every button
# (was an 11 ms tick), a soft whoosh when a screen opens or closes, and a heavier PLAY that
# clanks like a chain latch. Kenney's CC0 interface and RPG recordings layered with a made
# low knock, so a tap feels like pressing a chunky toy button rather than a thin click.
#
# Needs numpy and ffmpeg. SND = folder with audio-pack (kenney-audio.zip) unzipped as k1/.
#   python3 tools/audio/ui.py SND audio/sfx
import numpy as np, subprocess, sys, os
R = 44100
SND = sys.argv[1]; OUT = sys.argv[2]
rng = np.random.default_rng(1216)

def load(p, speed=1.0):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(SND, p), "-f", "f32le", "-ac", "1", "-ar", str(R), "-"], capture_output=True).stdout
    a = np.frombuffer(raw, np.float32).astype(np.float64)
    if speed != 1.0:
        idx = np.arange(0, len(a) - 1, speed)
        a = np.interp(idx, np.arange(len(a)), a)
    nz = np.where(np.abs(a) > 0.003)[0]
    return a[nz[0]:nz[-1] + 1] if len(nz) else a

def t(sec): return np.arange(int(sec * R)) / R

def mix(*parts):
    n = max(int(off * R) + len(a) for a, off, g in parts)
    out = np.zeros(n)
    for a, off, g in parts:
        s = int(off * R); out[s:s + len(a)] += a * g
    return out

def norm(a): return a / (np.max(np.abs(a)) or 1.0)

def knock(f0, f1, sec, decay):
    x = t(sec); f = np.linspace(f0, f1, len(x))
    ph = 2 * np.pi * np.cumsum(f) / R
    body = np.sin(ph) * np.exp(-x * decay)
    click = rng.standard_normal(len(x)) * np.exp(-x * 900)
    return (body + click * 0.25) * np.clip(x / 0.0015, 0, 1)

def lowpass(a, k):
    # simple one-pole low-pass, k in (0, 1): smaller = darker
    out = np.zeros_like(a); y = 0.0
    for i, v in enumerate(a):
        y += k * (v - y); out[i] = y
    return out

def save(a, name, peak=0.8):
    a = a - np.mean(a)
    a = a / (np.max(np.abs(a)) or 1.0) * peak
    n = min(len(a), int(0.006 * R)); a[-n:] *= np.linspace(1, 0, n)
    p = subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f64le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "6", os.path.join(OUT, name + ".ogg")], input=a.tobytes())
    assert p.returncode == 0
    print(name, "%.0f ms" % (len(a) / R * 1000))

# The tap: a bright tick on top of a short low knock (the toy button's body).
ticks = ["interface-sounds/select_001.ogg", "interface-sounds/select_002.ogg", "interface-sounds/select_007.ogg"]
for i, tk in enumerate(ticks):
    k = knock(260 - i * 20, 150 - i * 10, 0.09, 55)
    a = mix((norm(load("k1/" + tk)), 0.0, 0.55), (k, 0.0, 0.75), (norm(load("k1/impact-sounds/impactGeneric_light_00%d.ogg" % i)), 0.0, 0.18))
    save(a[: int(0.1 * R)], "click_%d" % i, 0.62)

# Screens opening and closing: a soft airy whoosh (noise swept through a low-pass).
for i in range(2):
    sec = 0.22 + 0.03 * i
    x = t(sec)
    noise = rng.standard_normal(len(x))
    env = np.sin(np.pi * np.clip(x / sec, 0, 1)) ** 1.6
    k = 0.04 + 0.22 * np.sin(np.pi * x / sec)   # opens up in the middle
    out = np.zeros_like(noise); y = 0.0
    for j, v in enumerate(noise):
        y += k[j] * (v - y); out[j] = y
    save(out * env, "whoosh_%d" % i, 0.32)

# PLAY: the tap, a chain latch clanking shut and a deep thump under it.
latch = norm(load("k1/rpg-audio/metalLatch.ogg"))
for i in range(2):
    thump = knock(110 - i * 8, 48, 0.42, 9)
    a = mix((norm(load("k1/" + ticks[i])), 0.0, 0.45), (thump, 0.0, 0.9), (latch, 0.015, 0.55),
            (norm(load("k1/rpg-audio/metalClick.ogg")), 0.05, 0.25))
    save(a[: int(0.5 * R)], "play_%d" % i, 0.78)
