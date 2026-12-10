"""Builds the 20-second Google Play preview video from real game recordings.

    python3 tools/store/make_video.py <clip folder> <out.mp4>

The clip folder holds the robot's recordings (Godot Movie Maker, 1080 x 1920 at 30 fps):

    godot --resolution 1080x1920 --write-movie A.avi --fixed-fps 30 --quit-after 420 \
        -- autoplay hero=rogue floor=3 room=4 special

(the project needs window/size/window_width_override=1080 and window_height_override=1920,
or the movie comes out at the 540 x 960 base size). CUTS below names each clip, where to start,
how long to keep it and the words over it; the video ends on a card with the logo and the fair
deal. Archero 2 review fix 1 (Dec 10 2026): the first words anyone sees are the fair deal.

Google Play: the video goes on YouTube (public or unlisted, ads off) and its link into the
store listing; only the first 30 seconds play by themselves, so this one is 20.
"""
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
FONT = os.path.join(ROOT, "fonts", "LilitaOne-Regular.ttf")
FONT_BOLD = next((f for f in [
    "/usr/share/fonts/opentype/inter/InterDisplay-Bold.otf",
    "/usr/share/fonts/opentype/inter/Inter-Bold.otf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
] if os.path.exists(f)), FONT)
LOGO = os.path.join(ROOT, "art", "ui", "logo.png")
W, H, FPS = 1080, 1920, 30
GOLD = (255, 205, 110)
BONE = (240, 226, 196)
NIGHT = (24, 16, 38)
FADE = 0.3          # crossfade between cuts, seconds
CAPTION_Y = 250     # top of the words band (under the health bar and room plate)

# (clip file, start second, seconds kept, caption, sub-caption). No "free" in the pictures.
CUTS = [
    ("A.avi", 2.4, 4.4, "NO ADS. NO ENERGY.", "No gacha. Plays offline."),
    ("B.avi", 4.0, 3.8, "SPIN THROUGH THE HORDE", "Five heroes, five ways to fight"),
    ("E.avi", 7.0, 3.6, "HUGE SPECIALS", "Call down a Meteor"),
    ("D.avi", 12.0, 3.0, "CHAIN YOUR KILLS", "Dodge, chain and hit harder"),
    ("F.avi", 7.6, 4.4, "FIGHT GIANT BOSSES", "Every place ends with its own boss"),
]
END_SECONDS = 3.4
END_LINES = ["No ads  ·  No energy", "No gacha  ·  Plays offline"]
END_SUB = "One optional purchase. Yours forever."


def fit(path, text, size, width):
    while size > 12:
        font = ImageFont.truetype(path, size)
        box = font.getbbox(text)
        if box[2] - box[0] <= width:
            return font
        size -= 2
    return ImageFont.truetype(path, size)


def outlined(draw, xy, text, font, fill, edge=(20, 10, 4), width=6):
    draw.text(xy, text, font=font, fill=fill, anchor="mm", stroke_width=width, stroke_fill=edge)


def caption_png(path, caption, sub):
    """A dark band with the caption in gold and the sub-caption in bone white."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    band = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bd = ImageDraw.Draw(band)
    top, bottom = CAPTION_Y, CAPTION_Y + 196
    bd.rounded_rectangle((40, top, W - 40, bottom), radius=36, fill=NIGHT + (205,),
                         outline=GOLD + (230,), width=4)
    shadow = band.filter(ImageFilter.GaussianBlur(14))
    img.alpha_composite(shadow)
    img.alpha_composite(band)
    d = ImageDraw.Draw(img)
    big = fit(FONT, caption, 104, W - 150)
    outlined(d, (W // 2, top + 72), caption, big, GOLD, width=7)
    small = fit(FONT_BOLD, sub, 46, W - 170)
    outlined(d, (W // 2, top + 150), sub, small, BONE, width=4)
    img.save(path)


def end_png(path, first_frame):
    """The last card: the game blurred and darkened, the logo, and the fair deal."""
    base = Image.open(first_frame).convert("RGB").resize((W, H))
    base = base.filter(ImageFilter.GaussianBlur(18))
    dark = Image.new("RGB", (W, H), NIGHT)
    img = Image.blend(base, dark, 0.62).convert("RGBA")
    logo = Image.open(LOGO).convert("RGBA")
    lw = 940
    logo = logo.resize((lw, int(logo.height * lw / logo.width)), Image.LANCZOS)
    img.alpha_composite(logo, ((W - lw) // 2, 560))
    d = ImageDraw.Draw(img)
    y = 980
    for line in END_LINES:
        font = fit(FONT, line, 92, W - 140)
        outlined(d, (W // 2, y), line, font, GOLD, width=7)
        y += 120
    font = fit(FONT_BOLD, END_SUB, 50, W - 160)
    outlined(d, (W // 2, y + 40), END_SUB, font, BONE, width=4)
    img.convert("RGB").save(path)


def main():
    clips, out = sys.argv[1], sys.argv[2]
    tmp = tempfile.mkdtemp(prefix="bc_video_")
    inputs, filters = [], []
    n = 0
    for i, (clip, start, keep, cap, sub) in enumerate(CUTS):
        cap_png = os.path.join(tmp, "cap_%d.png" % i)
        caption_png(cap_png, cap, sub)
        inputs += ["-ss", str(start), "-t", str(keep), "-i", os.path.join(clips, clip)]
        inputs += ["-loop", "1", "-t", str(keep), "-i", cap_png]
        v, c = n, n + 1
        n += 2
        out_at = keep - 0.35
        filters.append(
            "[%d:v]scale=%d:%d,fps=%d,setsar=1,format=yuv420p,setpts=PTS-STARTPTS[g%d];"
            "[%d:v]format=rgba,fade=in:st=0.2:d=0.25:alpha=1,fade=out:st=%.2f:d=0.25:alpha=1[c%d];"
            "[g%d][c%d]overlay=0:0:format=auto,format=yuv420p[v%d];"
            "[%d:a]aresample=48000,aformat=channel_layouts=stereo,asetpts=PTS-STARTPTS[a%d]"
            % (v, W, H, FPS, i, c, out_at, i, i, i, i, v, i))
    # The end card: a still from the last clip, behind the logo and the fair deal.
    still = os.path.join(tmp, "still.png")
    last = CUTS[-1]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", str(last[1] + last[2] - 0.5), "-i",
                    os.path.join(clips, last[0]), "-frames:v", "1", still], check=True)
    end = os.path.join(tmp, "end.png")
    end_png(end, still)
    k = len(CUTS)
    inputs += ["-loop", "1", "-t", str(END_SECONDS), "-i", end]
    inputs += ["-f", "lavfi", "-t", str(END_SECONDS), "-i", "anullsrc=r=48000:cl=stereo"]
    filters.append("[%d:v]scale=%d:%d,fps=%d,setsar=1,format=yuv420p,"
                   "zoompan=z='1+0.0006*on':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=1:s=%dx%d:fps=%d[v%d]"
                   % (n, W, H, FPS, W, H, FPS, k))
    filters.append("[%d:a]asetpts=PTS-STARTPTS[a%d]" % (n + 1, k))
    # Crossfade the cuts one after another.
    lengths = [c[2] for c in CUTS] + [END_SECONDS]
    vprev, aprev, t = "v0", "a0", lengths[0]
    for i in range(1, k + 1):
        offset = t - FADE
        vname, aname = "x%d" % i, "y%d" % i
        filters.append("[%s][v%d]xfade=transition=fade:duration=%.2f:offset=%.2f[%s]"
                       % (vprev, i, FADE, offset, vname))
        filters.append("[%s][a%d]acrossfade=d=%.2f[%s]" % (aprev, i, FADE, aname))
        vprev, aprev = vname, aname
        t = offset + lengths[i]
    filters.append("[%s]volume=-2dB,alimiter=limit=0.9,afade=t=in:d=0.3,afade=t=out:st=%.2f:d=1.2[aout]" % (aprev, t - 1.4))
    cmd = (["ffmpeg", "-v", "error", "-y"] + inputs +
           ["-filter_complex", ";".join(filters), "-map", "[%s]" % vprev, "-map", "[aout]",
            "-c:v", "libx264", "-preset", "slow", "-crf", "22", "-maxrate", "6M", "-bufsize", "12M",
            "-pix_fmt", "yuv420p",
            "-r", str(FPS), "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart", out])
    subprocess.run(cmd, check=True)
    print("wrote %s (%.1f s)" % (out, t))


if __name__ == "__main__":
    main()
