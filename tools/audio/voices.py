# Version 251 (whole-game review fix 11): every skeleton family dies with a sound of its own
# and every boss roars in its own voice, where before all of them shared one bone crunch
# ("die") and one roar ("roar"). Each sound layers the CC0 recordings already credited in
# audio/sfx/CREDITS.md (Kenney's packs and rubberduck's creature sounds) with sounds worked
# out here (ice tinkles, bubbles, hissing embers, bat squeaks, a ghostly chord, bells).
#
# Needs numpy and ffmpeg. SND holds the unzipped packs from the repo's releases:
# k1/ = audio-pack (kenney-audio.zip), k2/ = audio-pack-2 (cc0-audio-2.zip).
#   python3 tools/audio/voices.py SND audio/sfx [all|die|roar]
import numpy as np, subprocess, sys, os
R = 44100
SND = sys.argv[1]; OUT = sys.argv[2]
WHICH = sys.argv[3] if len(sys.argv) > 3 else "all"
SFX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "audio", "sfx")
rng = np.random.default_rng(251)


def load(p, speed=1.0, keep=None):
    """A recording as mono floats. speed > 1 plays it faster and higher; keep cuts it."""
    path = p if os.path.isabs(p) else os.path.join(SND, p)
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(R), "-"],
                         capture_output=True).stdout
    a = np.frombuffer(raw, np.float32).astype(np.float64)
    if speed != 1.0:
        idx = np.arange(0, len(a) - 1, speed)
        a = np.interp(idx, np.arange(len(a)), a)
    a = trim(a)
    if keep and len(a) > keep * R:
        a = a[: int(keep * R)].copy(); n = int(0.05 * R); a[-n:] *= np.linspace(1, 0, n) ** 2
    return a / (np.max(np.abs(a)) or 1.0)


def game(name, speed=1.0, keep=None):
    """One of the game's own sounds (audio/sfx), e.g. the bone crunch die_2."""
    return load(os.path.join(SFX, name + ".ogg"), speed, keep)


def trim(a, th=0.003):
    nz = np.where(np.abs(a) > th)[0]
    return a[nz[0]:nz[-1] + 1] if len(nz) else a


def save(a, name, mean_db=-17.5, cap=None):
    a = a - np.mean(a)
    if cap and len(a) > cap * R:
        a = a[: int(cap * R)]; n = int(0.08 * R); a[-n:] *= np.linspace(1, 0, n) ** 2
    # Levelled by loudness to sit with the old crunch (about -17 dB) and roars (about -14 dB),
    # the peak kept under -1 dBFS.
    rms = np.sqrt(np.mean(trim(a) ** 2)) or 1.0
    a = a * (10 ** (mean_db / 20) / rms)
    if np.max(np.abs(a)) > 0.89:
        a = limit(a)
    n = min(len(a), int(0.004 * R)); a[-n:] *= np.linspace(1, 0, n)
    p = subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f64le", "-ar", str(R), "-ac", "1", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "6", os.path.join(OUT, name + ".ogg")], input=a.tobytes())
    assert p.returncode == 0
    print(name, "%.2f s" % (len(a) / R))


def limit(a, ceil=0.89):
    """A peak limiter (3 ms look-ahead, 60 ms release): loud peaks are turned down on their
    own, so a sound with one sharp crack isn't made quiet all through."""
    w = int(0.003 * R)
    held = np.lib.stride_tricks.sliding_window_view(np.concatenate([np.abs(a), np.zeros(w)]), w + 1).max(axis=1)[: len(a)]
    g = np.minimum(1.0, ceil / np.maximum(held, 1e-9))
    out = np.empty_like(g); s = 1.0; rel = np.exp(-1.0 / (0.06 * R))
    for i in range(len(g)):
        s = g[i] if g[i] < s else g[i] + (s - g[i]) * rel
        out[i] = s
    return np.clip(a * out, -ceil, ceil)


def t(sec): return np.arange(int(sec * R)) / R


def env(n, att, dec):
    tt = np.arange(n) / R
    return np.minimum(tt / max(att, 1e-4), 1.0) * np.exp(-tt / dec)


def mix(*parts):
    n = max(len(p) + int(o * R) for p, o, g in parts)
    out = np.zeros(n)
    for p, o, g in parts:
        s = int(o * R); out[s:s + len(p)] += p * g
    return out


def lowpass(x, f):
    a = np.exp(-2 * np.pi * f / R); y = np.zeros_like(x); s = 0.0
    for i in range(len(x)):
        s = (1 - a) * x[i] + a * s; y[i] = s
    return y


def highpass(x, f, order=1):
    for _ in range(order):
        x = x - lowpass(x, f)
    return x


def bandpass(x, f, q):
    # A band-pass whose centre may move (f: an array or a number).
    f = np.broadcast_to(np.asarray(f, float), x.shape)
    y = np.zeros_like(x); x1 = x2 = y1 = y2 = 0.0
    for i in range(len(x)):
        w = 2 * np.pi * f[i] / R; al = np.sin(w) / (2 * q); c = np.cos(w)
        a0 = 1 + al
        yi = (al * x[i] - al * x2 + 2 * c * y1 - (1 - al) * y2) / a0
        x2, x1 = x1, x[i]; y2, y1 = y1, yi; y[i] = yi
    return y


def fade(a, to=0.2):
    return a * np.linspace(1, to, len(a))


def noise(sec): return rng.standard_normal(int(sec * R))


def glide(f0, f1, sec, curve=1.0):
    tt = t(sec); f = f0 + (f1 - f0) * (tt / sec) ** curve
    return np.sin(2 * np.pi * np.cumsum(f) / R)


def thump(f0, f1, sec):
    tt = t(sec); ph = 2 * np.pi * np.cumsum(np.geomspace(f0, f1, len(tt))) / R
    return np.sin(ph) * env(len(tt), 0.002, sec / 3)


def whoosh(sec, f0, f1, q=1.2, att=0.03):
    w = bandpass(noise(sec), np.geomspace(f0, f1, int(sec * R)), q)
    tt = t(sec)
    return w * np.minimum(tt / att, 1) * np.clip(1 - (tt - att) / (sec - att), 0, 1) ** 2


def verb(a, sec=0.9, wet=0.4, tone=3000):
    """A dark room echo: the sound convolved with fading noise."""
    ir = lowpass(noise(sec), tone) * np.exp(-t(sec) / (sec / 5))
    ir /= np.sqrt(np.sum(ir ** 2))
    n = len(a) + len(ir)
    w = np.fft.irfft(np.fft.rfft(a, n) * np.fft.rfft(ir, n), n)
    out = np.zeros(n); out[: len(a)] += a * (1 - wet * 0.5)
    return out + w * wet


def chorus(a, speeds):
    """Several copies a hair apart in pitch: one voice becomes a choir of ghosts."""
    return mix(*[(load_arr(a, s), i * 0.012, 1.0 / len(speeds)) for i, s in enumerate(speeds)])


def load_arr(a, speed):
    idx = np.arange(0, len(a) - 1, speed)
    return np.interp(idx, np.arange(len(a)), a)


def tinkle(sec, n, lo, hi, dec=0.12):
    """Little glassy pings scattered over `sec`: ice falling to pieces."""
    out = np.zeros(int(sec * R) + int(0.6 * R))
    for _ in range(n):
        f = rng.uniform(lo, hi); at = rng.uniform(0, sec) ** 1.6 / sec ** 0.6
        tt = t(0.5)
        p = (np.sin(2 * np.pi * f * tt) + 0.4 * np.sin(2 * np.pi * f * 2.76 * tt)) * np.exp(-tt / dec)
        s = int(at * R); out[s:s + len(p)] += p * rng.uniform(0.3, 1.0)
    return out


def bubbles(sec, n, lo=260, hi=700):
    """Rising little blips: bubbles breaking the surface."""
    out = np.zeros(int(sec * R) + int(0.1 * R))
    for _ in range(n):
        f = rng.uniform(lo, hi); d = rng.uniform(0.025, 0.06)
        p = glide(f, f * 2.2, d, 2.0) * np.sin(np.pi * t(d) / d)
        s = int(rng.uniform(0, sec) * R); out[s:s + len(p)] += p * rng.uniform(0.4, 1.0)
    return out


def crackle(sec, rate, dec=0.25):
    """Embers popping, thinning out as they cool."""
    out = np.zeros(int(sec * R))
    k = 0.0
    while True:
        k += rng.exponential(1.0 / rate)
        if k >= sec:
            break
        p = highpass(noise(0.006), 1500) * np.exp(-t(0.006) / 0.0015)
        s = int(k * R); out[s:s + len(p)] += p[: len(out) - s] * np.exp(-k / dec) * rng.uniform(0.3, 1.0)
    return out


def hiss(sec, dec, f=4000):
    return highpass(noise(sec), f) * env(int(sec * R), 0.01, dec)


def squeak(f0, f1, sec):
    """A bat's chirp: a quick high sweep with a buzzy edge."""
    s = glide(f0, f1, sec, 0.7)
    return (s + 0.3 * np.sign(s) * 0.5) * np.sin(np.pi * t(sec) / sec) ** 0.6


def flutter(sec, rate=24):
    w = bandpass(noise(sec), 900, 0.8)
    return w * (0.5 + 0.5 * np.abs(np.sin(np.pi * rate * t(sec)))) ** 3 * env(int(sec * R), 0.01, sec / 2)


def sleigh(sec, rate=11):
    """Little jingle bells shaken: bright, inharmonic rings in quick bursts."""
    out = np.zeros(int(sec * R) + int(0.3 * R))
    k = 0.0
    while k < sec:
        for _ in range(3):
            f = rng.uniform(3200, 5200); tt = t(0.25)
            p = (np.sin(2 * np.pi * f * tt) + 0.6 * np.sin(2 * np.pi * f * 1.47 * tt)) * np.exp(-tt / 0.05)
            s = int((k + rng.uniform(0, 0.02)) * R); out[s:s + len(p)] += p * rng.uniform(0.2, 0.6)
        k += 1.0 / rate * rng.uniform(0.8, 1.2)
    return out * np.concatenate([np.exp(-t(sec) / (sec * 0.6)), np.zeros(len(out) - int(sec * R))])


CRUNCH = ["die_%d" % i for i in range(5)]   # the game's bone crunch, which the rest build on

if WHICH in ("all", "die"):
    # Skeleton Warrior: the bones go and his armour falls after them, plate and shield.
    for i in range(3):
        a = mix((game(CRUNCH[i]), 0, 0.85),
                (load("k1/impact-sounds/impactPlate_light_00%d.ogg" % i, 0.95), 0.05, 0.75),
                (load("k1/impact-sounds/impactMetal_light_00%d.ogg" % (i + 1), 0.85), 0.2, 0.55),
                (load("k1/impact-sounds/impactTin_medium_00%d.ogg" % (i + 2), 1.1), 0.34, 0.3))
        save(a, "die_armour_%d" % i, cap=0.9)
    # Skeleton Archer: the bowstring snaps (a bright twang that drops away) as it falls apart.
    for i, f in enumerate([392, 349, 440]):
        tw = glide(f, f * 0.55, 0.32, 0.5) * env(int(0.32 * R), 0.001, 0.07)
        tw = tw + 0.4 * glide(f * 2, f * 1.1, 0.32, 0.5) * env(int(0.32 * R), 0.001, 0.04)
        a = mix((game(CRUNCH[i + 1]), 0.02, 0.8), (tw, 0, 0.55),
                (load("k1/impact-sounds/impactWood_light_00%d.ogg" % i, 1.2), 0.0, 0.5))
        save(a, "die_archer_%d" % i, cap=0.8)
    # Skeleton Mage: its magic fizzles out of it in a falling chime and a last ghostly breath.
    for i, (f, src) in enumerate([(1320, "breath"), (1175, "breath"), (1480, "weird_04")]):
        tt = t(0.7)
        chime = (glide(f, f / 2, 0.7, 0.6) + 0.5 * glide(f * 1.5, f * 0.75, 0.7, 0.6)) * np.exp(-tt / 0.22)
        a = mix((game(CRUNCH[(i + 2) % 5]), 0, 0.7), (chime, 0.03, 0.3),
                (fade(load("k2/sci-fi-sounds/forceField_00%d.ogg" % i, 0.7, 0.6)), 0.0, 0.45),
                (lowpass(load("k2/creatures-1/%s.ogg" % src, 1.15, 0.5), 2500), 0.08, 0.4))
        save(verb(highpass(a, 220, 3), 0.6, 0.3), "die_mage_%d" % i, cap=1.0)
    # Bone Spider: a dry insect chitter and legs snapping, quick and high.
    for i, src in enumerate(["k2/creatures-1/bug_03", "k2/creatures-2/bug_05", "k2/creatures-2/bug_09"]):
        a = mix((load(src + ".ogg", 1.15, 0.4), 0, 0.8), (game(CRUNCH[(i + 3) % 5], 1.35), 0.04, 0.6),
                (crackle(0.25, 70, 0.1), 0.05, 0.35))
        save(a, "die_spider_%d" % i, cap=0.7)
    # Frost Wraith: no bones to break; it shatters like ice, the pieces tinkling down, and a
    # last cold breath of wind.
    for i in range(3):
        a = mix((load("k1/impact-sounds/impactGlass_heavy_00%d.ogg" % i), 0, 0.9),
                (load("k1/impact-sounds/impactGlass_light_00%d.ogg" % (i + 2), 1.1), 0.09, 0.5),
                (tinkle(0.55, 14, 2400, 6200), 0.04, 0.32),
                (whoosh(0.7, 2600, 500, 1.0, 0.05), 0.02, 0.35))
        save(a, "die_frost_%d" % i, cap=1.0)
    # Cinder Skeleton: charred bones crumble (the crunch, lower and duller), the fire in it
    # hisses out and the embers pop as they cool.
    for i in range(3):
        a = mix((lowpass(game(CRUNCH[i + 2], 0.85), 2200), 0, 0.8), (hiss(0.7, 0.16, 3500), 0.03, 0.22),
                (crackle(0.9, 40, 0.3), 0.02, 0.7), (thump(110, 50, 0.25), 0, 0.35))
        save(a, "die_cinder_%d" % i, cap=1.0)
    # Drowned Skeleton: the crunch under water (muffled), a gurgle and bubbles rising.
    for i, src in enumerate(["k2/creatures-1/burble_01", "k2/creatures-1/burble_02", "k2/creatures-2/slime_05"]):
        a = mix((lowpass(game(CRUNCH[i]), 900), 0, 0.85), (load(src + ".ogg", 1.0, 0.6), 0.04, 0.55),
                (bubbles(0.5, 9), 0.08, 0.3), (load("k2/sci-fi-sounds/slime_00%d.ogg" % (i % 2), 0.9, 0.4), 0.0, 0.35))
        save(a, "die_drowned_%d" % i, cap=0.9)
    # Sporeling: it's a mushroom, not bones: a wet squelch and a soft pop (its spore cloud
    # has its own "spore" puff).
    for i, src in enumerate(["slime_01", "slime_03", "slime_07"]):
        pop = mix((thump(420, 140, 0.12), 0, 1.0), (highpass(noise(0.01), 2000) * np.exp(-t(0.01) / 0.002), 0, 0.6))
        a = mix((load("k2/creatures-2/%s.ogg" % src, 1.1, 0.4), 0, 0.85), (pop, 0.02, 0.6))
        save(a, "die_spore_%d" % i, mean_db=-19.0, cap=0.6)
    # Rootbinder: wood splitting and a long creak as its roots let go, leaves rustling.
    for i in range(3):
        a = mix((load("k1/impact-sounds/impactWood_heavy_00%d.ogg" % i), 0, 0.9),
                (load("k1/rpg-audio/creak%d.ogg" % (i + 1), 1.25, 0.6), 0.06, 0.55),
                (game(CRUNCH[(i + 4) % 5]), 0.02, 0.35),
                (load("k1/rpg-audio/cloth%d.ogg" % (i + 1), 1.2), 0.1, 0.3))
        save(a, "die_root_%d" % i, cap=1.0)
    # Event skeletons.
    # Bloodbat: two squeaks and its wings flapping away to nothing.
    for i, (f0, f1) in enumerate([(5200, 2600), (4700, 2300), (5600, 3000)]):
        a = mix((squeak(f0, f1, 0.07), 0, 0.5), (squeak(f0 * 0.9, f1 * 0.8, 0.1), 0.09, 0.45),
                (flutter(0.35), 0.03, 0.7), (game(CRUNCH[i], 1.4), 0.05, 0.3))
        save(a, "die_bat_%d" % i, mean_db=-19.0, cap=0.6)
    # Moon Howler: a howl cut off into a whimper.
    for i, sp in enumerate([1.35, 1.45, 1.25]):
        h = load("k2/creatures-1/howl.ogg", sp, 0.45)
        h *= np.linspace(1, 0.15, len(h)) ** 1.5
        a = mix((h, 0, 0.75), (game(CRUNCH[(i + 1) % 5]), 0.18, 0.7))
        save(a, "die_howler_%d" % i, cap=0.9)
    # Queen Shade: a ghost's sigh, fading into a long echo.
    for i, (src, sp) in enumerate([("k2/creatures-1/weird_05", 0.8), ("k2/creatures-2/weird_06", 0.85), ("k2/creatures-1/breath", 0.7)]):
        a = mix((load(src + ".ogg", sp, 0.8), 0, 0.7), (whoosh(0.8, 300, 2200, 0.9, 0.5), 0, 0.3))
        save(highpass(verb(lowpass(a, 3500), 1.2, 0.55), 280, 3), "die_shade_%d" % i, cap=1.4)
    # Snow Roller: packed snow bursting, three crunches and a soft thump.
    for i in range(3):
        a = mix((load("k1/impact-sounds/footstep_snow_00%d.ogg" % i, 0.8), 0, 0.8),
                (load("k1/impact-sounds/footstep_snow_00%d.ogg" % (i + 1), 0.9), 0.07, 0.7),
                (load("k1/impact-sounds/footstep_snow_00%d.ogg" % (i + 2), 1.0), 0.15, 0.5),
                (load("k1/impact-sounds/impactSoft_heavy_00%d.ogg" % i), 0.0, 0.8))
        save(a, "die_snow_%d" % i, cap=0.8)
    # Bell Ringer: its bell hits the floor with a clang that rings on under the crunch.
    for i in range(3):
        a = mix((load("k1/impact-sounds/impactBell_heavy_00%d.ogg" % i), 0, 0.75), (game(CRUNCH[i]), 0.0, 0.7))
        save(a, "die_bell_%d" % i, cap=1.4)
    # Gift Thief: the sack bursts: coins and a shake of little bells (the coin sound plays too).
    for i in range(3):
        a = mix((load("k1/rpg-audio/handleCoins%s.ogg" % ("" if i % 2 == 0 else "2"), 1.1), 0, 0.6),
                (sleigh(0.4, 14), 0.02, 0.45), (game(CRUNCH[i + 1]), 0.0, 0.6))
        save(a, "die_thief_%d" % i, cap=0.9)

if WHICH in ("all", "roar"):
    # The Skeleton King: his old roar with his armour and crown clanging and his bones rattling.
    for i in range(3):
        rattle = mix(*[(load("k1/impact-sounds/impactWood_light_00%d.ogg" % (k % 5), 1.6), 0.04 + k * 0.045, 0.35) for k in range(6)])
        a = mix((game("roar_%d" % i), 0, 1.0), (load("k1/impact-sounds/impactPlate_heavy_00%d.ogg" % i, 0.9), 0.0, 0.55),
                (thump(85, 42, 0.5), 0.0, 0.5), (rattle, 0.05, 0.6))
        save(a, "roar_king_%d" % i, mean_db=-14.0, cap=1.4)
    # The Lich: not a beast's roar but a wail: whispers swell up into a choir of ghostly
    # voices over a cold, high chord, all in a long echo.
    for i, (src, sp) in enumerate([("k2/creatures-1/monster_03", 1.15), ("k2/creatures-1/alien_02", 0.95), ("k2/creatures-2/monster_18", 1.1)]):
        v = load(src + ".ogg", sp, 1.0)
        choir = chorus(v, [0.97, 1.0, 1.04])
        tt = t(1.4)
        chord = sum(np.sin(2 * np.pi * f * (1 + 0.006 * np.sin(2 * np.pi * 5.5 * tt + k)) * tt) * g
                    for k, (f, g) in enumerate([(587, 0.5), (880, 0.4), (1245, 0.3)])) * env(len(tt), 0.25, 0.5)
        wh = whoosh(0.45, 2500, 6000, 1.2, 0.4)
        a = mix((wh, 0, 0.5), (choir, 0.3, 1.0), (chord, 0.3, 0.18))
        save(verb(a, 1.4, 0.5, 4500), "roar_lich_%d" % i, mean_db=-14.0, cap=2.0)
    # The Cinder Colossus: a huge, slowed-down roar inside a furnace: fire roaring up,
    # stone grinding and a low boom.
    for i, (src, sp) in enumerate([("k2/creatures-2/roar_05", 0.62), ("k2/creatures-2/roar_06", 0.6), ("k2/creatures-2/roar_04", 0.64)]):
        fire = load("k2/fire-staff/LEGIT_FIR_Fire_Staff %d-Audio.wav" % (i + 1), 0.7, 1.2)
        grind = mix(*[(load("k1/impact-sounds/impactMining_00%d.ogg" % ((i + k) % 5), 0.55), 0.1 + k * 0.22, 0.35) for k in range(4)])
        a = mix((lowpass(load(src + ".ogg", sp), 2500), 0, 1.0), (fire, 0.05, 0.55), (grind, 0.0, 0.6),
                (load("k2/sci-fi-sounds/lowFrequency_explosion_00%d.ogg" % (i % 2), 0.9), 0.0, 0.5))
        save(a, "roar_colossus_%d" % i, mean_db=-13.5, cap=2.0)
    # The Tidecaller: a deep moan like a whale under the sea, a gurgle and a wave crashing.
    for i, (f0, src) in enumerate([(120, "burble_01"), (105, "burble_02"), (135, "burble_01")]):
        tt = t(1.5)
        f = f0 * (1 + 0.35 * np.sin(np.pi * tt / 1.5) ** 2) * (1 + 0.01 * np.sin(2 * np.pi * 4 * tt))
        saw = 2 * ((np.cumsum(f) / R) % 1.0) - 1
        moan = (bandpass(saw, 420 + 260 * np.sin(np.pi * tt / 1.5), 2.5) * 2.5 + lowpass(saw, 300) * 0.5) * env(len(tt), 0.2, 0.7)
        wave = whoosh(0.9, 250, 2600, 0.7, 0.35) + whoosh(0.9, 3000, 400, 0.7, 0.1) * 0.6
        a = mix((moan, 0, 1.0), (load("k2/creatures-1/%s.ogg" % src, 0.7), 0.1, 0.45), (wave, 0.7, 0.55),
                (bubbles(1.0, 14, 180, 500), 0.2, 0.25))
        save(verb(a, 0.9, 0.3), "roar_tide_%d" % i, mean_db=-14.0, cap=2.0)
    # The Sporemother: a wet, croaking bellow, squelching, and a great puff of spores.
    for i, (src, sl) in enumerate([("troll_02", "slime_01"), ("troll_01", "slime_05"), ("grunt_01", "slime_03")]):
        tr = load("k2/creatures-1/%s.ogg" % src, 0.75)
        tr *= 1.0 + 0.35 * np.sin(2 * np.pi * 13 * t(len(tr) / R))
        puff = highpass(noise(0.7), 600) * (1 - np.exp(-t(0.7) / 0.03)) * np.exp(-t(0.7) / 0.18)
        a = mix((tr, 0, 1.0), (load("k2/creatures-2/%s.ogg" % sl, 0.8), 0.05, 0.6), (puff, 0.55, 0.45),
                (game("spore_0", 0.8), 0.6, 0.5))
        save(a, "roar_spore_%d" % i, mean_db=-14.0, cap=1.7)
    # The Blood Queen: a shriek, sharp and high, with bats' wings beating behind it.
    for i, (src, sp) in enumerate([("scream_01", 1.05), ("scream_02", 1.1), ("scream_01", 0.95)]):
        a = mix((load("k2/creatures-1/%s.ogg" % src, sp), 0, 1.0), (flutter(0.9, 20), 0.15, 0.5),
                (squeak(4800, 2400, 0.12), 0.05, 0.2), (squeak(4300, 2000, 0.12), 0.35, 0.2))
        save(verb(a, 0.8, 0.3), "roar_queen_%d" % i, mean_db=-14.0, cap=1.6)
    # Krampus: a goat's bleating bellow, his chains rattling and his bells jangling.
    for i, (src, sp) in enumerate([("troll_02", 0.85), ("grunt_01", 0.8), ("troll_01", 0.82)]):
        g = load("k2/creatures-1/%s.ogg" % src, sp)
        g *= 0.55 + 0.45 * np.sin(2 * np.pi * 7.5 * t(len(g) / R)) ** 2
        chains = mix((load("k1/rpg-audio/handleCoins.ogg", 0.7), 0, 0.6), (load("k1/rpg-audio/metalLatch.ogg", 0.8), 0.12, 0.5),
                     (load("k1/rpg-audio/beltHandle%d.ogg" % (i % 2 + 1), 0.8), 0.25, 0.5))
        a = mix((g, 0, 1.0), (chains, 0.05, 0.6), (sleigh(0.8, 9), 0.1, 0.35))
        save(a, "roar_krampus_%d" % i, mean_db=-14.0, cap=1.6)

if WHICH in ("all", "star"):
    # The Star Eater (version 268, the Starfall Abyss's boss): a roar from very far away,
    # slowed and hollow, over a deep humming chord like the void itself, a falling star's
    # whoosh and glassy chimes of starlight, all in a long echo. (python3 ... star)
    for i, (src, sp) in enumerate([("k2/creatures-2/roar_04", 0.55), ("k2/creatures-2/roar_06", 0.52), ("k2/creatures-2/roar_05", 0.58)]):
        v = lowpass(load(src + ".ogg", sp), 1600)
        tt = t(1.9)
        hum = sum(np.sin(2 * np.pi * f * tt + 0.4 * np.sin(2 * np.pi * 0.6 * tt + k)) * g
                  for k, (f, g) in enumerate([(55, 0.6), (82.5, 0.45), (110, 0.3), (164.8, 0.18)])) * env(len(tt), 0.35, 0.9)
        fall = whoosh(1.0, 7000, 700, 1.0, 0.55)
        a = mix((hum, 0, 0.55), (fall, 0.0, 0.4), (v, 0.15, 1.0), (tinkle(1.3, 12, 1700, 4300, 0.35), 0.45, 0.22))
        save(verb(a, 1.7, 0.5, 5200), "roar_star_%d" % i, mean_db=-14.0, cap=2.3)
if WHICH in ("all", "void"):
    # The Void Walker (version 269, the Starfall Abyss's own skeleton): its night-sky bones
    # crunch, then the void sucks the pieces back in (a whoosh played backwards, rising to a
    # stop) with a last glint of starlight, in a short echo. (python3 ... void)
    for i in range(3):
        suck = whoosh(0.55, 700 + 150 * i, 5200, 1.0, 0.05)[::-1].copy()
        a = mix((lowpass(game(CRUNCH[i + 1], 0.95), 3000), 0, 0.7), (suck, 0.03, 0.5),
                (tinkle(0.5, 7, 2600, 6200, 0.25), 0.5, 0.25))
        save(verb(a, 0.9, 0.35, 6000), "die_void_%d" % i, cap=1.2)
if WHICH in ("all", "clock"):
    # The Clockwork Skeleton (version 270, the Clockwork Foundry's own skeleton): the bone
    # crunch with brass falling after it, a spring going "boing" as it snaps loose, the gears
    # rattling to a stop and a last puff of steam. (python3 ... clock)
    for i in range(3):
        tt = t(0.7)
        f = 340 * np.exp(-tt * 2.2) + 120
        spring = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.08 * np.sin(2 * np.pi * 26 * tt))) / R) * env(len(tt), 0.004, 0.22)
        rattle = crackle(0.5, 60 - 10 * i, 0.18)
        a = mix((game(CRUNCH[i + 2], 1.0), 0, 0.6), (load("k1/impact-sounds/impactMetal_light_00%d.ogg" % i, 1.1), 0.05, 0.6),
                (load("k1/impact-sounds/impactMetal_light_00%d.ogg" % (i + 2), 1.35), 0.17, 0.35),
                (spring, 0.08, 0.4), (rattle, 0.12, 0.5), (hiss(0.5, 0.18, 3000), 0.25, 0.2))
        save(a, "die_clock_%d" % i, cap=1.1)
if WHICH in ("all", "hush"):
    # The Hush Keeper (version 271, the Whispering Library's own skeleton). "quill": its pen
    # scratching the circle of letters round the floor (quick dry scratches, a page turning);
    # "hush": the long whispered "shhh" as the circle closes, with a soft page flip in a small
    # echo; "die_hush": the crunch, its book slamming shut and the loose pages fluttering
    # down, and the last of the hush. (python3 ... hush)
    for i in range(3):
        out = np.zeros(int(1.0 * R))
        k = 0.0
        while k < 0.9:
            ln = rng.uniform(0.03, 0.08)
            s = highpass(noise(ln), 2600 + 300 * i, 2) * env(int(ln * R), 0.004, ln * 0.6)
            p = int(k * R); out[p:p + len(s)] += s[: len(out) - p] * rng.uniform(0.4, 1.0)
            k += ln + rng.uniform(0.01, 0.05)
        a = mix((out, 0, 0.6), (load("k1/rpg-audio/bookFlip%d.ogg" % (i + 1), 1.1), 0.0, 0.5))
        save(a, "quill_%d" % i, mean_db=-22.0, cap=1.0)
    for i in range(3):
        sec = 0.85 + 0.1 * i
        tt = t(sec)
        sh = bandpass(noise(sec), 3600 + 400 * i, 1.4) + 0.4 * bandpass(noise(sec), 2200, 1.0)
        sh = sh * env(len(tt), 0.12, sec * 0.45) * (0.85 + 0.15 * np.sin(2 * np.pi * 6 * tt))
        a = mix((sh, 0, 1.0), (load("k1/rpg-audio/bookFlip%d.ogg" % (i + 1), 0.9), 0.02, 0.35))
        save(verb(a, 0.7, 0.3, 6000), "hush_%d" % i, mean_db=-20.0, cap=1.3)
    for i in range(3):
        sh = bandpass(noise(0.7), 3800, 1.4) * env(int(0.7 * R), 0.05, 0.3)
        a = mix((game(CRUNCH[i], 1.05), 0, 0.7), (load("k1/rpg-audio/bookClose.ogg", 1.0 + 0.08 * i), 0.04, 0.8),
                (flutter(0.6, 26 + 4 * i), 0.12, 0.45), (load("k1/rpg-audio/bookFlip%d.ogg" % (i + 1), 1.2), 0.2, 0.35),
                (sh, 0.3, 0.3))
        save(verb(a, 0.7, 0.25, 5000), "die_hush_%d" % i, cap=1.2)
if WHICH in ("all", "geode"):
    # The Geode Guard (version 272, the Amethyst Mine's own skeleton). "clink": a shot
    # glancing off its geode, a bright glassy ring over a little knock of stone; "die_geode":
    # the crunch, the geode thudding down and cracking, and its crystals shattering and
    # tinkling over the rock. (python3 ... geode)
    for i in range(3):
        tt = t(0.45)
        f = [2350, 2620, 2210][i]
        ring = sum(np.sin(2 * np.pi * f * k * tt) * g for k, g in [(1.0, 0.6), (1.52, 0.35), (2.31, 0.2), (3.1, 0.1)]) * np.exp(-tt / 0.09)
        a = mix((ring, 0, 0.7), (load("k1/impact-sounds/impactGlass_light_00%d.ogg" % i, 1.2), 0.0, 0.5),
                (load("k1/impact-sounds/impactPlank_medium_00%d.ogg" % i, 1.4), 0.0, 0.25))
        save(a, "clink_%d" % i, mean_db=-19.0, cap=0.5)
    for i in range(3):
        a = mix((game(CRUNCH[(i + 1) % 5], 0.95), 0, 0.7),
                (lowpass(load("k1/impact-sounds/impactPlank_medium_00%d.ogg" % (i + 1), 0.7), 1500), 0.08, 0.6),
                (load("k1/impact-sounds/impactGlass_heavy_00%d.ogg" % (i + 1), 0.9), 0.12, 0.55),
                (tinkle(0.7, 16, 1800, 5200, 0.2), 0.16, 0.35))
        save(a, "die_geode_%d" % i, cap=1.1)
if WHICH in ("all", "mummy"):
    # The Tomb Mummy (version 273, the Sandfall Tomb's own skeleton). "lash": its bandage
    # thrown, a quick rising swish of cloth that cracks at the end like a whip; "snap": the
    # bandage torn by a dash, a dry rip of linen fibres over a flap of cloth; "die_mummy": the
    # crunch, its wrappings tearing, a dry sigh going out of it and sand pouring out of the
    # bones, in a small tomb echo. (python3 ... mummy)
    def rip(sec, rate, f=2600):
        out = np.zeros(int(sec * R))
        k = 0.0
        while True:
            k += rng.exponential(1.0 / rate)
            if k >= sec:
                break
            p = bandpass(noise(0.005), f * rng.uniform(0.8, 1.25), 1.0) * np.exp(-t(0.005) / 0.0012)
            s = int(k * R); out[s:s + len(p)] += p[: len(out) - s] * rng.uniform(0.3, 1.0)
        return out * env(len(out), 0.006, sec * 0.55)

    def pour(sec):
        grains = crackle(sec, 900, sec * 2.0)
        bed = bandpass(noise(sec), 2200, 0.7) * env(int(sec * R), sec * 0.25, sec * 0.5)
        return mix((grains, 0, 0.5), (bed, 0, 0.6))

    for i in range(3):
        sw = whoosh(0.3, 500 + 80 * i, 3800, 1.1, 0.2)
        crack = bandpass(noise(0.03), 3000, 0.9) * np.exp(-t(0.03) / 0.006)
        a = mix((sw, 0, 0.7), (load("k1/rpg-audio/cloth%d.ogg" % (i + 1), 1.3), 0.02, 0.6), (crack, 0.27, 0.8))
        save(a, "lash_%d" % i, mean_db=-19.0, cap=0.55)
    for i in range(3):
        a = mix((rip(0.28 + 0.04 * i, 420 - 60 * i), 0, 0.9), (load("k1/rpg-audio/clothBelt%s.ogg" % ("" if i % 2 == 0 else "2"), 1.2 + 0.1 * i), 0.0, 0.45),
                (load("k1/rpg-audio/cloth%d.ogg" % (4 - i), 1.1), 0.08, 0.35))
        save(a, "snap_%d" % i, mean_db=-18.0, cap=0.6)
    for i in range(3):
        sigh = bandpass(noise(0.75), np.geomspace(700, 260, int(0.75 * R)), 2.2) * env(int(0.75 * R), 0.08, 0.3)
        a = mix((game(CRUNCH[(i + 3) % 5], 0.9), 0, 0.65), (rip(0.35, 300, 2200), 0.03, 0.5),
                (sigh, 0.1, 0.45), (pour(0.9), 0.18, 0.55), (load("k1/rpg-audio/cloth%d.ogg" % (i + 2), 0.9), 0.05, 0.3))
        save(verb(a, 0.8, 0.3, 4000), "die_mummy_%d" % i, cap=1.3)
if WHICH in ("all", "pharaoh"):
    # The Sand Pharaoh (version 274, the Sandfall Tomb's own boss). "roar_pharaoh": an old
    # king's roar slowed and dry as dust, a rasping breath, sand hissing down and a low
    # droning chord (two notes a half step apart, beating), in a great stone hall's echo;
    # "sandfall": a soft thud of sand landing and the pour running on after it; "scarab": a
    # swarm of beetles skittering over stone, thousands of tiny clicks rising and falling.
    # (python3 ... pharaoh)
    def sand(sec, rate=900):
        grains = crackle(sec, rate, sec * 2.0)
        bed = bandpass(noise(sec), 2400, 0.7) * env(int(sec * R), sec * 0.08, sec * 0.45)
        return mix((grains, 0, 0.5), (bed, 0, 0.6))

    for i, (src, sp) in enumerate([("roar_01", 0.62), ("roar_02", 0.6), ("roar_03", 0.64)]):
        v = lowpass(load("k2/creatures-1/%s.ogg" % src, sp), 2200)
        v *= 1.0 + 0.25 * np.sin(2 * np.pi * 9 * np.arange(len(v)) / R)
        tt = t(2.0)
        drone = sum(np.sin(2 * np.pi * f * tt + 0.3 * np.sin(2 * np.pi * 0.4 * tt + k)) * g
                    for k, (f, g) in enumerate([(73.4, 0.6), (77.8, 0.45), (110.0, 0.3), (146.8, 0.15)])) * env(len(tt), 0.3, 1.0)
        breath = bandpass(noise(0.9), np.geomspace(1600, 700, int(0.9 * R)), 1.6) * env(int(0.9 * R), 0.15, 0.35)
        a = mix((drone, 0, 0.5), (breath, 0.0, 0.35), (v, 0.12, 1.0), (sand(1.4, 700), 0.3, 0.4))
        save(verb(a, 1.6, 0.45, 3800), "roar_pharaoh_%d" % i, mean_db=-14.0, cap=2.4)
    for i in range(3):
        a = mix((thump(120 - 10 * i, 48, 0.35), 0, 0.8), (sand(0.75 + 0.05 * i, 1100), 0.0, 0.9),
                (whoosh(0.3, 3000, 600, 0.9, 0.02), 0.0, 0.35))
        save(verb(a, 0.6, 0.25, 4000), "sandfall_%d" % i, mean_db=-19.0, cap=0.95)
    for i in range(3):
        sec = 0.65
        clicks = np.zeros(int(sec * R)); k = 0.0
        while True:
            k += rng.exponential(1.0 / 520)
            if k >= sec:
                break
            p = bandpass(noise(0.004), rng.uniform(2600, 5200), 1.4) * np.exp(-t(0.004) / 0.001)
            s = int(k * R); clicks[s:s + len(p)] += p[: len(clicks) - s] * rng.uniform(0.2, 1.0)
        clicks *= (0.55 + 0.45 * np.sin(np.pi * t(sec) / sec)) * (0.7 + 0.3 * np.sin(2 * np.pi * (7 + i) * t(sec)))
        a = mix((clicks, 0, 1.0), (load("k2/creatures-2/bug_%02d.ogg" % (6 + i), 1.5, 0.5), 0.05, 0.25))
        save(a, "scarab_%d" % i, mean_db=-21.0, cap=0.7)
if WHICH in ("all", "tyrant"):
    # The Crystal Tyrant (version 275, the Amethyst Mine's own boss). "roar_tyrant": a huge
    # roar slowed down, rock grinding under it and a ringing chord of crystal (glassy notes
    # that clash and shimmer) left hanging in a cave's echo; "crystal_rise": rock cracking as a
    # spire of crystal bursts up, with a glassy shimmer rising; "shatter": crystal smashing,
    # a heavy knock and a shower of glass pings; "cart": a mine cart thundering down iron
    # rails, wheels clacking over the joints, iron rattling and a squeal.
    # (python3 ... tyrant)
    def chime(sec, freqs, dec):
        tt = t(sec)
        return sum(np.sin(2 * np.pi * f * tt + 0.2 * np.sin(2 * np.pi * 6.3 * tt + k)) * g * np.exp(-tt / dec)
                   for k, (f, g) in enumerate(freqs))

    for i, (src, sp) in enumerate([("monster_10", 0.66), ("monster_11", 0.64), ("monster_12", 0.68)]):
        v = lowpass(load("k2/creatures-2/%s.ogg" % src, sp), 2600)
        grind = mix(*[(load("k1/impact-sounds/impactMining_00%d.ogg" % ((i + k) % 5), 0.5), 0.05 + k * 0.2, 0.3) for k in range(5)])
        ring = chime(2.0, [(1318, 0.35), (1397, 0.3), (1976, 0.22), (2637, 0.15), (3136, 0.1)], 0.7) * env(int(2.0 * R), 0.25, 5.0)
        a = mix((thump(70, 38, 0.6), 0, 0.6), (v, 0.05, 1.0), (grind, 0.0, 0.55), (ring, 0.25, 0.22),
                (tinkle(1.2, 18, 2200, 6000, 0.18), 0.45, 0.25))
        save(verb(a, 1.5, 0.45, 5000), "roar_tyrant_%d" % i, mean_db=-14.0, cap=2.4)
    for i in range(3):
        rise = chime(0.6, [(900 + 120 * i, 0.4), (1350 + 150 * i, 0.3), (2100 + 200 * i, 0.2)], 0.25)
        tt = t(0.6)
        sweep = np.sin(2 * np.pi * np.cumsum(np.geomspace(700, 2400 + 200 * i, len(tt))) / R) * env(len(tt), 0.02, 0.12) * 0.5
        a = mix((load("k1/impact-sounds/impactMining_00%d.ogg" % (i + 1), 1.3), 0, 0.8), (thump(140, 60, 0.25), 0, 0.5),
                (sweep, 0.0, 0.4), (rise, 0.04, 0.5), (tinkle(0.35, 6, 2500, 5500, 0.1), 0.06, 0.3))
        save(verb(a, 0.6, 0.25, 5000), "crystal_rise_%d" % i, mean_db=-18.5, cap=0.8)
    for i in range(3):
        a = mix((load("k1/impact-sounds/impactGlass_heavy_00%d.ogg" % (i + 2), 0.95), 0, 0.9),
                (load("k1/impact-sounds/impactGlass_medium_00%d.ogg" % i, 1.1), 0.03, 0.5),
                (thump(110, 50, 0.3), 0, 0.5), (tinkle(0.6, 26, 2000, 7000, 0.14), 0.02, 0.55))
        save(verb(a, 0.6, 0.25, 6000), "shatter_%d" % i, mean_db=-17.5, cap=1.0)
    for i in range(3):
        sec = 1.3
        tt = t(sec)
        rumble = lowpass(noise(sec), 180) * 3.0 * env(len(tt), 0.08, 0.9)
        clacks = np.zeros(len(tt))
        for k in range(int(sec * 7.5)):
            s = int((k / 7.5 + 0.03 * (k % 2)) * R)
            if s >= len(clacks):
                break
            c = load("k1/impact-sounds/impactMetal_light_00%d.ogg" % ((k + i) % 5), 1.4, 0.15)
            clacks[s:s + len(c)] += c[: len(clacks) - s] * 0.5
        clacks *= env(len(tt), 0.05, 1.0)
        squeal = np.sin(2 * np.pi * (3100 + 120 * i + 60 * np.sin(2 * np.pi * 3 * tt)) * tt) * env(len(tt), 0.3, 0.25) * 0.12
        a = mix((rumble, 0, 0.9), (clacks, 0, 0.8), (squeal, 0.2, 1.0))
        save(a, "cart_%d" % i, mean_db=-18.0, cap=1.3)
if WHICH in ("all", "archivist"):
    # The Archivist (version 276, the Whispering Library's own boss). "roar_archivist": a great
    # book slammed shut, a slowed roar under a choir of whispers ("shhh", "sss") that swell and
    # die away, pages riffling, in a tall library's wooden echo; "flutter": a book flapping its
    # covers like wings, pages riffling; "burn_word": the written word catching fire, a rush
    # of flame over crackling paper and a hiss; "ink": a wet splat of ink with a little
    # bubbling; "tear": a page torn out of a book, a long dry rip ending in a flick.
    # (python3 ... archivist)
    def whisper(sec, f, wob):
        tt = t(sec)
        w = bandpass(noise(sec), f, 1.5) + 0.35 * bandpass(noise(sec), f * 0.6, 1.0)
        return w * env(len(tt), sec * 0.3, sec * 0.35) * (0.8 + 0.2 * np.sin(2 * np.pi * wob * tt))

    def tear_noise(sec, rate, f=3200):
        out = np.zeros(int(sec * R))
        k = 0.0
        while True:
            k += rng.exponential(1.0 / rate)
            if k >= sec:
                break
            p = bandpass(noise(0.004), f * rng.uniform(0.7, 1.4), 1.0) * np.exp(-t(0.004) / 0.001)
            s = int(k * R); out[s:s + len(p)] += p[: len(out) - s] * rng.uniform(0.3, 1.0)
        return out * env(len(out), 0.01, sec * 0.7)

    for i, (src, sp) in enumerate([("monster_16", 0.68), ("monster_17", 0.66), ("monster_19", 0.7)]):
        v = lowpass(load("k2/creatures-2/%s.ogg" % src, sp), 2400)
        choir = mix(*[(whisper(rng.uniform(0.7, 1.1), rng.uniform(2600, 4600), rng.uniform(4, 8)), 0.1 + k * 0.16, 0.5) for k in range(7)])
        a = mix((load("k1/rpg-audio/bookClose.ogg", 0.7), 0, 0.9), (thump(90, 40, 0.4), 0, 0.5), (v, 0.08, 1.0),
                (choir, 0.05, 0.6), (flutter(1.0, 22), 0.3, 0.35), (load("k1/rpg-audio/bookFlip%d.ogg" % (i + 1), 0.8), 0.9, 0.35))
        save(verb(a, 1.4, 0.4, 4200), "roar_archivist_%d" % i, mean_db=-14.0, cap=2.4)
    for i in range(3):
        a = mix((flutter(0.45, 17 + 3 * i), 0, 1.0), (load("k1/rpg-audio/bookFlip%d.ogg" % (i + 1), 1.35), 0.02, 0.55),
                (whoosh(0.3, 400, 1500, 1.0, 0.05), 0.0, 0.3))
        save(a, "flutter_%d" % i, mean_db=-20.0, cap=0.6)
    for i in range(3):
        fire = load("k2/fire-staff/LEGIT_FIR_Fire_Staff %d-Audio.wav" % (i + 4), 0.9, 1.0)
        a = mix((whoosh(0.5, 300, 2600, 0.9, 0.04), 0, 0.6), (fire, 0.02, 0.8), (crackle(0.9, 140, 0.4), 0.05, 0.5),
                (whisper(0.6, 3800, 6), 0.0, 0.35), (thump(120, 55, 0.25), 0, 0.4))
        save(verb(a, 0.8, 0.3, 5000), "burn_word_%d" % i, mean_db=-16.5, cap=1.2)
    for i in range(3):
        a = mix((load("k2/creatures-2/slime_0%d.ogg" % (i + 2), 1.15, 0.5), 0, 0.9), (bubbles(0.35, 5, 300, 650), 0.04, 0.4),
                (thump(150, 70, 0.15), 0, 0.4))
        save(a, "ink_%d" % i, mean_db=-19.5, cap=0.6)
    for i in range(3):
        a = mix((tear_noise(0.45 + 0.05 * i, 900 - 150 * i), 0, 1.0), (load("k1/rpg-audio/bookFlip%d.ogg" % (3 - i), 1.1), 0.35, 0.5),
                (whoosh(0.2, 1200, 4000, 1.0, 0.02), 0.4, 0.25))
        save(verb(a, 0.5, 0.25, 6000), "tear_%d" % i, mean_db=-18.0, cap=0.9)
if WHICH in ("all", "forge"):
    # The Forgemaster (version 281, the Clockwork Foundry's own boss). "roar_forge": a slowed
    # roar through an iron mask, an anvil ringing under a hammer blow, a furnace roaring and
    # steam hissing out, a big clock ticking on; "press": a steam press stamping, the hiss of
    # its piston, a heavy iron thud and a ringing clank; "saw": a cog saw spinning up, a
    # metal whine climbing over the grind of its teeth and sparks; "belt": a conveyor belt
    # clanking into motion, rollers rattling; "pendulum": a great blade swinging past, a
    # rushing whoosh and the creak of its iron arm. (python3 ... forge)
    def anvil(sec, f0):
        tt = t(sec)
        return sum(np.sin(2 * np.pi * f0 * m * tt) * g * np.exp(-tt / d)
                   for m, g, d in [(1.0, 0.5, 0.9), (2.76, 0.35, 0.5), (5.4, 0.25, 0.25), (8.9, 0.15, 0.12)])

    def ticks(sec, rate, f=2600):
        out = np.zeros(int(sec * R))
        for k in range(int(sec * rate)):
            p = bandpass(noise(0.01), f * (1.0 if k % 2 == 0 else 0.8), 3.0) * np.exp(-t(0.01) / 0.002)
            s = int(k / rate * R); out[s:s + len(p)] += p[: len(out) - s]
        return out

    for i, (src, sp) in enumerate([("monster_13", 0.62), ("monster_14", 0.6), ("monster_15", 0.64)]):
        v = lowpass(load("k2/creatures-2/%s.ogg" % src, sp), 1900)
        v = mix((v, 0, 1.0), (bandpass(v, 700, 1.2), 0.0, 0.5))   # boxy, through the mask
        furnace = lowpass(noise(2.0), 260) * 2.5 * env(int(2.0 * R), 0.3, 1.0)
        steam = hiss(1.2, 0.6, 3000) * 0.5
        a = mix((load("k1/impact-sounds/impactMetal_heavy_00%d.ogg" % i, 0.8), 0, 0.9), (anvil(1.6, 330 + 20 * i), 0.0, 0.35),
                (thump(80, 36, 0.5), 0, 0.6), (v, 0.08, 1.0), (furnace, 0.0, 0.55), (steam, 0.5, 0.45),
                (ticks(1.4, 4.0), 0.9, 0.35))
        save(verb(a, 1.4, 0.4, 3600), "roar_forge_%d" % i, mean_db=-14.0, cap=2.4)
    for i in range(3):
        a = mix((whoosh(0.22, 5000, 1800, 0.8, 0.02), 0, 0.45), (hiss(0.5, 0.25, 2500), 0.0, 0.4),
                (load("k1/impact-sounds/impactPlate_heavy_00%d.ogg" % (i + 1), 0.75), 0.2, 1.0),
                (thump(110 - 10 * i, 40, 0.35), 0.2, 0.8), (anvil(0.6, 520 + 40 * i), 0.21, 0.18),
                (hiss(0.6, 0.4, 3500), 0.28, 0.35))
        save(verb(a, 0.6, 0.25, 4000), "press_%d" % i, mean_db=-17.0, cap=1.0)
    for i in range(3):
        sec = 0.9
        tt = t(sec)
        f = np.geomspace(500 + 60 * i, 1500 + 120 * i, len(tt))
        whine = np.sin(2 * np.pi * np.cumsum(f) / R)
        whine = (whine + 0.35 * np.sign(np.sin(2 * np.pi * np.cumsum(f * 1.5) / R))) * env(len(tt), 0.1, 0.4) * 0.35
        grind = bandpass(noise(sec), f * 2.2, 2.0) * (0.6 + 0.4 * np.sin(2 * np.pi * 38 * tt)) * env(len(tt), 0.05, 0.4)
        a = mix((whine, 0, 0.6), (grind, 0, 0.8), (crackle(sec, 90, 0.6), 0.1, 0.5),
                (load("k2/sci-fi-sounds/impactMetal_00%d.ogg" % i, 1.3, 0.2), 0.0, 0.3))
        save(a, "saw_%d" % i, mean_db=-19.0, cap=1.0)
    for i in range(3):
        sec = 1.0
        tt = t(sec)
        rattle = np.zeros(len(tt))
        for k in range(int(sec * 11)):
            s = int((k / 11.0) * R)
            c = load("k1/impact-sounds/impactMetal_light_00%d.ogg" % ((k + i) % 5), 1.6, 0.08)
            rattle[s:s + len(c)] += c[: len(rattle) - s] * 0.35
        hum = lowpass(np.sign(np.sin(2 * np.pi * (55 + 5 * i) * tt)), 400) * 0.3 * env(len(tt), 0.15, 0.7)
        a = mix((load("k1/impact-sounds/impactMetal_heavy_00%d.ogg" % (i + 2), 0.9), 0, 0.8), (rattle * env(len(tt), 0.1, 0.8), 0.05, 0.9),
                (hum, 0.0, 0.7), (load("k1/rpg-audio/metalLatch.ogg", 0.8), 0.0, 0.4))
        save(a, "belt_%d" % i, mean_db=-19.0, cap=1.1)
    for i in range(3):
        a = mix((whoosh(0.75, 160 + 30 * i, 900, 1.4, 0.35), 0, 1.0), (whoosh(0.5, 900, 300, 1.0, 0.25), 0.25, 0.5),
                (load("k1/rpg-audio/creak%d.ogg" % (i + 1), 0.7), 0.05, 0.4), (thump(60, 45, 0.6), 0.3, 0.3))
        save(verb(a, 0.8, 0.3, 3000), "pendulum_%d" % i, mean_db=-18.0, cap=1.1)
if WHICH in ("all", "lantern"):
    # Lantern Night (Dec 2026). "roar_dragon": Ninelink, a long dry bellow through a ribcage as
    # long as a street: a slowed roar with a higher one riding over it, its nine links
    # clattering one after another down its length, a wind through hollow bone and a far gong;
    # "dance": the paper Dragon Dance coming, two bars of a lion drum with its rim and small
    # cymbals; "cracker": one firecracker, a flat snap, its paper and a thud; "rocket": a fuse
    # spitting and a whistle climbing away; "clack": the Lion Dancer's wooden jaws snapping
    # shut; "swing": a big blade's low swish (Death in the crypt had none). (python3 ... lantern)
    def drum(f0, sec=0.5, slap=0.5):
        skin = mix((thump(f0 * 1.9, f0, sec), 0, 1.0), (thump(f0 * 3.1, f0 * 1.6, sec * 0.5), 0, 0.4))
        hit = bandpass(noise(0.03), 900, 0.9) * np.exp(-t(0.03) / 0.007)
        return mix((skin, 0, 1.0), (hit, 0, slap))

    def cymbal(sec=0.35, f=5200):
        tt = t(sec)
        ring = sum(np.sin(2 * np.pi * f * m * tt + k) for k, m in enumerate([0.41, 0.59, 0.73, 1.0, 1.21, 1.37])) / 6
        return (0.6 * ring + 0.5 * highpass(noise(sec), 3500)) * env(len(tt), 0.002, sec * 0.3)

    def gong(sec=2.0, f=98.0):
        tt = t(sec)
        return sum(np.sin(2 * np.pi * f * m * tt * (1 + 0.004 * np.sin(2 * np.pi * 3 * tt))) * g * np.exp(-tt / d)
                   for m, g, d in [(1.0, 0.6, 1.2), (1.52, 0.4, 0.9), (2.31, 0.35, 0.7), (3.47, 0.2, 0.4), (5.1, 0.12, 0.25)]) * np.minimum(tt / 0.02, 1)

    def bone(k, sp=1.0):
        return load("k1/impact-sounds/impactWood_medium_00%d.ogg" % (k % 5), sp)

    for i, (lo, hi, sp) in enumerate([("creatures-2/roar_04", "creatures-1/monster_03", 0.68), ("creatures-2/roar_06", "creatures-1/howl", 0.66), ("creatures-2/roar_05", "creatures-1/monster_05", 0.7)]):
        v = lowpass(load("k2/%s.ogg" % lo, sp), 2800)
        top = highpass(load("k2/%s.ogg" % hi, 0.8, 1.3), 300)
        links = mix(*[(bone(k + i, 0.8 + 0.07 * k), 0.35 + 0.085 * k, 0.5 - 0.02 * k) for k in range(9)])
        wind = bandpass(noise(1.6), 420 + 260 * np.sin(np.pi * t(1.6) / 1.6), 3.0) * env(int(1.6 * R), 0.3, 0.8)
        a = mix((v, 0.05, 1.0), (top, 0.12, 0.4), (links, 0.0, 0.55), (wind, 0.0, 0.5), (gong(2.0, 92 + 5 * i), 0.0, 0.3))
        save(verb(a, 1.4, 0.4, 4200), "roar_dragon_%d" % i, mean_db=-14.0, cap=2.4)
    beat = 60 / 138
    for i in range(2):
        hits = []   # (tuned up where a phone's speaker still has them)
        for bar in range(2):
            o = bar * 4 * beat
            for b, f, g in [(0, 145, 1.0), (0.75, 182, 0.55), (1, 145, 0.8), (1.75, 182, 0.5), (2, 145, 0.95), (2.5, 182, 0.6), (3, 145, 0.8), (3.25, 182, 0.45), (3.5, 182, 0.6), (3.75, 182, 0.7)]:
                hits.append((drum(f + 4 * i, 0.4), o + b * beat, g))
            for b in ((0, 1, 2, 3) if i == 0 else (0, 1.5, 2, 3, 3.5)):
                hits.append((cymbal(0.3), o + b * beat, 0.16))
            for b in (0.5, 1.5, 2.25, 2.75):
                hits.append((load("k1/impact-sounds/impactWood_light_00%d.ogg" % (int(b * 4) % 5), 1.3), o + b * beat, 0.28))
        a = mix(*hits)
        a *= np.minimum(0.45 + 0.55 * np.arange(len(a)) / (1.6 * R), 1.0)   # (coming nearer)
        save(verb(a, 0.8, 0.25, 3500), "dance_%d" % i, mean_db=-19.0, cap=8 * beat + 0.35)
    for i in range(4):
        snap = highpass(noise(0.05), 700) * np.exp(-t(0.05) / (0.006 + 0.002 * i))
        paper = bandpass(noise(0.18), 2600 - 250 * i, 0.8) * env(int(0.18 * R), 0.004, 0.04)
        a = mix((snap, 0, 1.0), (thump(210 - 15 * i, 70, 0.14), 0, 0.8), (paper, 0.012, 0.35),
                (load("k1/impact-sounds/impactPunch_medium_00%d.ogg" % i, 1.3), 0, 0.35))
        save(lowpass(verb(a, 0.35, 0.18, 4500), 7000), "cracker_%d" % i, mean_db=-20.0, cap=0.35)
    for i in range(3):
        sec = 0.75
        tt = t(sec)
        f = np.geomspace(900 + 90 * i, 2500 + 150 * i, len(tt)) * (1 + 0.012 * np.sin(2 * np.pi * 31 * tt))
        whistle = np.sin(2 * np.pi * np.cumsum(f) / R) * env(len(tt), 0.05, 0.3)
        burn = bandpass(noise(sec), np.geomspace(700, 2600, len(tt)), 0.8) * env(len(tt), 0.01, 0.25)
        a = mix((burn, 0, 1.0), (whistle, 0.03, 0.16), (crackle(0.5, 60, 0.3), 0.0, 0.4), (thump(130, 60, 0.18), 0, 0.5))
        save(lowpass(a, 5500), "rocket_%d" % i, mean_db=-21.0, cap=0.8)
    for i in range(3):
        a = mix((load("k1/impact-sounds/impactWood_medium_00%d.ogg" % i, 1.15), 0, 1.0), (load("k1/impact-sounds/impactWood_light_00%d.ogg" % (i + 1), 0.9), 0.035, 0.6),
                (cymbal(0.12, 6200), 0.02, 0.07))
        save(a, "clack_%d" % i, mean_db=-20.0, cap=0.3)
    for i in range(3):
        a = mix((whoosh(0.4, 380 + 40 * i, 1500, 1.1, 0.18), 0, 1.0), (whoosh(0.3, 1600, 500, 0.9, 0.08), 0.14, 0.5))
        save(lowpass(a, 4000), "swing_%d" % i, mean_db=-22.0, cap=0.5)
