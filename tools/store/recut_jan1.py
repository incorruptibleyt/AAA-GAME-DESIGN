"""Recuts the Jan 1 2027 store video and ads so they open on the Skeleton King's entrance.

    python3 tools/store/recut_jan1.py <work folder> <out folder>

The work folder holds:
  preview.mp4   the Jan 1 preview video (store-jan1/preview-video-jan1.mp4, captions burned in)
  pv_game.wav   its game sound alone (the trailer music subtracted out)
  music.mp3     the trailer music (store-jan1/store-video-music.mp3)
  king.mp4      a new robot recording, game music muted (lab env LABNOMUSIC=1):
                autoplay god hero=knight floor=1 pass room=99 at 1080 x 1920, 30 fps
  star.mp4      the same for the Star Eater (hero=mage floor=10)
CUTS below names each video's pieces. The game's own hits and roars now sit clearly under the
music (the Dec 30 review: "the ad is all music, the game sounds missing"). Every cut ends on a
short card with the logo and the new horned King icon (store/icon-512.png). No price and no
"free" in the pictures or words (Google Play's rule for the video).
"""
import os
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_video   # noqa: E402
from make_video import W, H, FPS, caption_png, end_png   # noqa: E402

# Jan 1 2027: Jesse found "No ads. No energy. No gacha." hard to understand.
make_video.END_LINE = os.environ.get("END_LINE", "No ads. No waiting. Just play.")

END = 0.8
OPEN = ("BOSSES THAT HUNT YOU", "They circle you and strike")
FALL = ("BRING DOWN THE BOSS", "Each boss fights its own way")
K_OPEN, K_FALL, K_MID, S_CARD = [float(os.environ.get(k, d)) for k, d in
                                 (("K_OPEN", "2.6"), ("K_FALL", "28.6"), ("K_MID", "10.3"), ("S_CARD", "3.0"))]
# (clip, start, seconds, caption or None when the clip already carries one)
CUTS = {
    "ad-6s": [("king", K_OPEN + 0.3, 1.8, OPEN), ("king", K_FALL, 3.4, FALL)],
    "ad-15s": [("king", K_OPEN, 2.3, OPEN), ("preview", 5.6, 2.0, None), ("preview", 8.0, 1.6, None),
               ("preview", 10.0, 0.9, None), ("preview", 11.5, 0.9, None), ("preview", 13.0, 0.9, None),
               ("preview", 14.6, 0.9, None), ("preview", 15.8, 0.9, None), ("king", K_FALL, 3.3, FALL)],
    "preview-video": [("king", K_OPEN, 2.3, OPEN), ("preview", 0.2, 1.6, None), ("preview", 5.6, 2.4, None),
                      ("preview", 8.0, 2.0, None), ("preview", 10.0, 7.0, None), ("king", K_FALL, 3.3, FALL)],
    "ad-30s": [("king", K_OPEN, 2.3, OPEN), ("preview", 0.0, 2.0, None),
               ("star", S_CARD, 2.4, ("TEN FLOORS, TEN BOSSES", "From the Bone Crypt to the Starfall Abyss")),
               ("preview", 5.6, 2.4, None), ("preview", 8.0, 2.0, None), ("preview", 10.0, 7.0, None),
               ("king", K_MID, 3.6, ("BUILD THE CHAIN", "Get hit and the chain drops")),
               ("preview", 17.6, 2.3, None), ("king", K_FALL, 3.3, FALL)],
}


def run(cmd):
    subprocess.run(cmd, check=True)


def piece(work, tmp, i, clip, start, secs, cap):
    src = os.path.join(work, clip + ".mp4")
    out = os.path.join(tmp, "p%02d.mp4" % i)
    inputs = ["-ss", "%.3f" % start, "-t", "%.3f" % secs, "-i", src]
    if clip == "preview":   # the preview's own sound is music + game; take the game part only
        inputs += ["-ss", "%.3f" % start, "-t", "%.3f" % secs, "-i", os.path.join(work, "pv_game.wav")]
        amap, again = "1:a", "volume=2.2"
    else:
        amap, again = "0:a", "volume=1.0"
    vf = "[0:v]scale=%d:%d,fps=%d,setsar=1,format=yuv420p[g]" % (W, H, FPS)
    if cap:
        png = os.path.join(tmp, "c%02d.png" % i)
        caption_png(png, cap[0], cap[1])
        inputs += ["-loop", "1", "-t", "%.3f" % secs, "-i", png]
        ci = 2 if clip == "preview" else 1
        vf += ";[%d:v]format=rgba,fade=in:st=0.1:d=0.2:alpha=1[c];[g][c]overlay=0:0,format=yuv420p[g2]" % ci
        vl = "[g2]"
    else:
        vl = "[g]"
    af = "[%s]aresample=48000,aformat=channel_layouts=stereo,%s,afade=t=in:d=0.02,afade=t=out:st=%.3f:d=0.03[a]" % (amap, again, secs - 0.03)
    run(["ffmpeg", "-v", "error", "-y"] + inputs + ["-filter_complex", vf + ";" + af, "-map", vl, "-map", "[a]",
         "-t", "%.3f" % secs, "-c:v", "libx264", "-crf", "16", "-preset", "fast", "-c:a", "pcm_s16le", out.replace(".mp4", ".mkv")])
    return out.replace(".mp4", ".mkv")


def build(work, outdir, name, cuts):
    tmp = tempfile.mkdtemp(prefix="bc_recut_")
    parts = [piece(work, tmp, i, *c) for i, c in enumerate(cuts)]
    clip, start, secs, _ = cuts[-1]
    frame = os.path.join(tmp, "last.png")
    run(["ffmpeg", "-v", "error", "-y", "-ss", "%.3f" % (start + secs - 0.05), "-i", os.path.join(work, clip + ".mp4"), "-frames:v", "1", frame])
    endpng = os.path.join(tmp, "end.png")
    end_png(endpng, frame)
    endclip = os.path.join(tmp, "zz.mkv")
    run(["ffmpeg", "-v", "error", "-y", "-loop", "1", "-t", str(END), "-i", endpng, "-f", "lavfi", "-t", str(END), "-i", "anullsrc=r=48000:cl=stereo",
         "-vf", "scale=%d:%d,fps=%d,setsar=1,format=yuv420p,zoompan=z='1+0.0015*on':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=1:s=%dx%d:fps=%d" % (W, H, FPS, W, H, FPS),
         "-c:v", "libx264", "-crf", "16", "-preset", "fast", "-c:a", "pcm_s16le", "-shortest", endclip])
    parts.append(endclip)
    lst = os.path.join(tmp, "list.txt")
    open(lst, "w").write("".join("file '%s'\n" % p for p in parts))
    joined = os.path.join(tmp, "joined.mkv")
    run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", lst, "-c", "copy", joined])
    total = sum(c[2] for c in cuts) + END
    music = os.path.join(work, "music.mp3")
    # The music runs 22 s; longer cuts loop its middle once (cross-faded) to reach the end.
    mus = ("[1:a]aresample=48000,asplit=2[m1][m2];[m2]atrim=4:22,asetpts=PTS-STARTPTS[m3];"
           "[m1][m3]acrossfade=d=1.0[mm];[mm]atrim=0:%.3f,afade=t=out:st=%.3f:d=0.7,volume=0.72[mu]" % (total, total - 0.7))
    mix = mus + (";[0:a]acompressor=threshold=0.25:ratio=3:attack=5:release=120,volume=1.15[ga];"
                 "[ga][mu]amix=inputs=2:normalize=0,alimiter=limit=0.89,loudnorm=I=-14:TP=-1.5:LRA=11[aout]")
    out = os.path.join(outdir, name + ".mp4")
    run(["ffmpeg", "-v", "error", "-y", "-i", joined, "-i", music, "-filter_complex", mix, "-map", "0:v", "-map", "[aout]",
         "-c:v", "libx264", "-preset", "slow", "-crf", "20", "-maxrate", "8M", "-bufsize", "16M", "-pix_fmt", "yuv420p",
         "-r", str(FPS), "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-movflags", "+faststart", "-t", "%.3f" % total, out])
    print("wrote %s (%.1f s)" % (out, total))


if __name__ == "__main__":
    work, outdir = sys.argv[1], sys.argv[2]
    os.makedirs(outdir, exist_ok=True)
    for name in (sys.argv[3:] or CUTS):
        build(work, outdir, name, CUTS[name])
