"""Fix 4 of the Jan 1 2027 review: each floor's music as two in-sync loops.

Each floor's track was made on Higgsfield (ElevenLabs Music v2.5, 90 s, instrumental) with
drums all the way through. Demucs (htdemucs, --two-stems drums) split it into the drums and
everything else. The calm layer is everything but the drums; the fight layer is the drums,
which Music swells in on top while enemies are alive, so the beat joins the tune in time.

The loop is cut where the music at the end sounds most like the music at the start (a
spectrum match over 3 s, searched in the last 30 s), so it comes round on the beat, and
the seam gets a 0.25 s equal-power cross-fade. Both layers are cut at the same samples.

  python3 floor_loop.py RAW_DIR SEP_DIR OUT_DIR key [key ...]
RAW_DIR holds raw_<key>.mp3, SEP_DIR holds <key>/drums.wav and no_drums.wav (demucs output
folder for raw_<key>), OUT_DIR gets bc_<key>.ogg and bc_<key>_fight.ogg. A key with no
split (title, tavern) gets one loop.
"""
import os
import subprocess
import sys

import numpy as np

SR = 44100
TARGET_LUFS = -15.5       # calm + fight together, next to the boss tracks (-15 to -16)


def load(path):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "2", "-ar", str(SR),
                        "-f", "f32le", "-"], capture_output=True).stdout
    return np.frombuffer(r, np.float32).reshape(-1, 2).copy()


def lufs(x):
    p = subprocess.run(["ffmpeg", "-v", "info", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
                        "-af", "ebur128", "-f", "null", "-"], input=x.astype(np.float32).tobytes(),
                       capture_output=True).stderr.decode()
    return float([l for l in p.splitlines() if l.strip().startswith("I:")][-1].split()[1])


def spec(m, hop=1024, n=4096):
    win = np.hanning(n)
    frames = [np.abs(np.fft.rfft(m[i:i + n] * win))[:1024] for i in range(0, len(m) - n, hop)]
    s = np.log1p(np.array(frames))
    # 48 bands, so the match is on the sound of the music, not exact bins
    b = np.array_split(s, 48, axis=1)
    return np.stack([c.mean(1) for c in b], 1), hop


def find_loop(x):
    mono = x.mean(1)
    w = SR // 2
    env = np.array([np.sqrt((mono[i:i + w] ** 2).mean()) for i in range(0, len(mono) - w, w)])
    med = np.median(env)
    good = np.where(env > 0.75 * med)[0]
    start = good[0] * w
    last = (good[-1] + 1) * w           # past here the track fades out
    S, hop = spec(mono)
    L = int(3.0 * SR / hop)
    s0 = start // hop
    ref = S[s0:s0 + L]
    best, best_e = -1.0, None
    lo = max(s0 + int(40 * SR / hop), last // hop - int(30 * SR / hop))
    for e in range(lo, last // hop - L):
        c = S[e:e + L]
        a = (ref - ref.mean()).ravel()
        b = (c - c.mean()).ravel()
        r = float((a * b).sum() / (np.linalg.norm(a) * np.linalg.norm(b) + 1e-9))
        if r > best:
            best, best_e = r, e
    # refine to the sample with a waveform match around the seam
    e = best_e * hop
    seg = mono[start:start + 4096]
    rng = range(max(start + 1, e - hop), min(len(mono) - 4096, e + hop))
    e = max(rng, key=lambda k: float((mono[k:k + 4096] * seg).sum()))
    return start, e, best


def cut(x, start, end, fade=0.25):
    F = int(fade * SR)
    y = x[start:end].copy()
    t = np.linspace(0, np.pi / 2, F)[:, None]
    y[:F] = x[end:end + F] * np.cos(t) + x[start:start + F] * np.sin(t)
    return y


def save(y, path):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", path], input=y.astype(np.float32).tobytes(), check=True)


def main():
    raw, sep, out = sys.argv[1:4]
    for k in sys.argv[4:]:
        mix = load(os.path.join(raw, f"raw_{k}.mp3"))
        start, end, score = find_loop(mix)
        d = os.path.join(sep, f"raw_{k}")
        if os.path.isdir(d):
            drums = load(os.path.join(d, "drums.wav"))[:len(mix)]
            calm = load(os.path.join(d, "no_drums.wav"))[:len(mix)]
            calm_l, fight_l = cut(calm, start, end), cut(drums, start, end)
            g = 10 ** ((TARGET_LUFS - lufs(calm_l + fight_l)) / 20)
            calm_l *= g
            fight_l *= g
            peak = np.abs(calm_l + fight_l).max()
            if peak > 0.89:                # -1 dB
                calm_l *= 0.89 / peak
                fight_l *= 0.89 / peak
            save(calm_l, os.path.join(out, f"bc_{k}.ogg"))
            save(fight_l, os.path.join(out, f"bc_{k}_fight.ogg"))
            print(f"{k:8s} loop {start / SR:5.1f}-{end / SR:5.1f}s ({(end - start) / SR:.1f}s) match {score:.2f}"
                  f"  calm {lufs(calm_l):.1f} both {lufs(calm_l + fight_l):.1f} LUFS peak {20 * np.log10(np.abs(calm_l + fight_l).max()):.1f} dB")
        else:
            y = cut(mix, start, end)
            y *= 10 ** ((TARGET_LUFS - lufs(y)) / 20)
            peak = np.abs(y).max()
            if peak > 0.89:
                y *= 0.89 / peak
            save(y, os.path.join(out, f"bc_{k}.ogg"))
            print(f"{k:8s} loop {start / SR:5.1f}-{end / SR:5.1f}s ({(end - start) / SR:.1f}s) match {score:.2f}"
                  f"  {lufs(y):.1f} LUFS peak {20 * np.log10(np.abs(y).max()):.1f} dB")


if __name__ == "__main__":
    main()
