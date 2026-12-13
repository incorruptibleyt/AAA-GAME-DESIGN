"""Builds the 20-second Google Play preview video from real game recordings.

    python3 tools/store/make_video.py <clip folder> <out.mp4>

The clip folder holds the robot's recordings (Godot Movie Maker, 1080 x 1920 at 30 fps):

    godot --resolution 1080x1920 --write-movie W.avi --fixed-fps 30 --quit-after 330 \
        -- autoplay notut god hero=rogue floor=1 room=3 special

(the project needs window/size/window_width_override=1080 and window_height_override=1920,
or the movie comes out at the 540 x 960 base size). Round-3 clips (Dec 11 2026), all with
`notut god notips`: D3 = Bjorn's chain climbing to x2.1 with a PERFECT (hero=barbarian floor=3
room=5), W3 = Wren's Shadow Volley (hero=rogue floor=1 room=3 special chainlab=2.6), B3 = Bjorn's
Whirlwind (hero=barbarian floor=4 room=3 special chainlab=2.6), E3 = Quill's Meteor (hero=mage
floor=5 room=2 special chainlab=2.6), K3 = Bram's Shield Slam (hero=knight floor=2 speclab
chainlab=2.6), H3 = Hollis's Chain Slam (pass hero=warden floor=2 room=4 special chainlab=2.6),
L4 = Wren felling the re-made Lich (hero=rogue floor=2 room=6 bosshp=0.035 chainlab=2.4).
Store v2 clips (Dec 12 2026): P5 = Wren's PERFECT on floor 2 (hero=rogue floor=2 room=3
chainlab=3, lab env LAB_PULL=0.86 for a closer camera, LAB_PFT=1 prints the movie frame of each
PERFECT), C5 = the Cinder Colossus's fall (hero=barbarian floor=3 room=6 bosshp=0.035 chainlab=2.6).
`chainlab` and `notips` are lab-only switches (they hold the chain meter and hide tip cards).
PARTS below names each clip, where to start, how long to keep it and the words under it; the
video ends on a card with the logo and the icon over the boss take's last picture.

Google Play: the video goes on YouTube (public or unlisted, ads off) and its link into the
store listing; only the first 30 seconds play by themselves, so this one is under 20.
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
FADE = 0.1          # between parts, seconds (round 3: a quick cut, was a 0.3 s crossfade)
# Round-2 Archero 2 review (Dec 10 2026: "the caption bar sits on the game's own pop-up words:
# SHADOW VOLLEY!, METEOR!, PERFECT! peek out half cut"): the words band sits at the bottom,
# over the DASH and special buttons, so the game's callouts under the chain meter stay whole.
CAPTION_Y = 1694    # top of the words band

# Parts, crossfaded one into the next. A part is a big caption over one or more clips cut
# hard one after another, each (clip file, start second, seconds kept, sub-caption).
# Round-2 review: open on the x3.0 PERFECT dash with the fair deal; all five heroes really
# fight ("Five heroes" played over Bjorn alone); the boss goes down (it never fell); one lava
# scene, not three. No "free" in the pictures.
# Round-3 Archero 2 review (Dec 11 2026, 40 critics: "the video shows the old enemies", "the
# first seconds never show what the chain is", "soft crossfades and tip cards slow it down"):
# every clip re-recorded with the re-made enemies, no tip cards (lab arg notips) and the
# violet Quill; it opens on the chain climbing with the words that say what to do; parts are
# cut, not faded; the end line says what the Pass adds, with no price.
# Hard-pass fix 5 (Dec 12 2026, store v2: "open on a perfect dodge; end on the boss's last hit
# and fall, not a quick cut"): it opens on Wren's Grave Dash PERFECT! through the bone spiders'
# beams on floor 2 (P5), then the chain; the boss is the Cinder Colossus in one take from its
# last hit, through its fall and its chest (C5: hero=barbarian floor=3 room=6 bosshp=0.035
# chainlab=2.6); the end card is that take's last picture, darkened, under the logo (no painted
# art: everything in the video is the real game).
PARTS = [
    ("DODGE AT THE LAST SECOND", [("P5.avi", 6.3, 2.6, "PERFECT! Time slows and you fire back")]),
    ("KILL FAST. GROW THE CHAIN.", [("D3.avi", 8.2, 2.4, "No ads. No energy. No gacha.")]),
    ("FIVE HEROES", [
        ("W3.avi", 4.4, 1.4, "Wren  ·  Shadow Volley"),
        ("B3.avi", 5.6, 1.4, "Bjorn  ·  Whirlwind"),
        ("E3.avi", 8.5, 1.4, "Quill  ·  Meteor"),
        ("K3.avi", 3.9, 1.4, "Bram  ·  Shield Slam"),
        ("H3.avi", 4.4, 1.4, "Hollis  ·  Chain Slam  (Crypt Pass)"),
    ]),
    ("BRING DOWN THE BOSS", [("C5.avi", 8.3, 2.6, "Each boss fights its own way")]),
]
# Round-6 fix 7 (store v3, Dec 13 2026: "the last 2 s are a dim, blurry card doing nothing",
# "the climax shows COMMON 12 COINS", "the end line sells the paywall"): the boss take now ends
# on its blast, before the chest; the end card is short and bright, with the logo, the icon and
# the fair deal (no price, no "free": Google Play's rule for the video).
END_SECONDS = 1.3
END_LINE = "No ads. No energy. No gacha."
ICON = os.path.join(ROOT, "store", "icon-512.png")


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


def end_png(path, frame):
    """The last card (store v3): a bright ember-gold field behind the logo, the icon and one line.
    (`frame`, the boss take's last picture, only tints it.)"""
    bg = Image.open(frame).convert("RGB").resize((W // 8, H // 8), Image.LANCZOS).filter(ImageFilter.GaussianBlur(6)).resize((W, H), Image.LANCZOS)
    glow = Image.new("RGB", (W, H), (0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for r in range(1560, 0, -24):   # a warm radial light, brightest behind the logo
        t = r / 1560.0
        c = tuple(int(a + (b - a) * t) for a, b in zip((255, 232, 150), (236, 104, 30)))
        gd.ellipse((W // 2 - r, 760 - r, W // 2 + r, 760 + r), fill=c)
    img = Image.blend(glow, bg, 0.08).convert("RGBA")
    logo = Image.open(LOGO).convert("RGBA")
    lw = 960
    logo = logo.resize((lw, int(logo.height * lw / logo.width)), Image.LANCZOS)
    a = logo.getchannel("A").filter(ImageFilter.GaussianBlur(16))
    blk = Image.new("RGBA", logo.size, (0, 0, 0, 255))
    blk.putalpha(a.point(lambda v: min(255, int(v * 1.1))))
    ly = 560
    img.alpha_composite(blk, ((W - lw) // 2, ly + 8))
    img.alpha_composite(logo, ((W - lw) // 2, ly))
    icon = Image.open(ICON).convert("RGBA").resize((236, 236), Image.LANCZOS)
    mask = Image.new("L", icon.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, 235, 235), 52, fill=255)
    icon.putalpha(mask)
    shade = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    iy = ly + logo.height + 110
    ImageDraw.Draw(shade).rounded_rectangle(((W - 236) // 2 + 6, iy + 12, (W + 236) // 2 + 6, iy + 248), 52, fill=(0, 0, 0, 170))
    img.alpha_composite(shade.filter(ImageFilter.GaussianBlur(10)))
    img.alpha_composite(icon, ((W - 236) // 2, iy))
    d = ImageDraw.Draw(img)
    font = fit(FONT, END_LINE, 64, W - 120)
    outlined(d, (W // 2, iy + 330), END_LINE, font, (255, 248, 230), edge=(70, 20, 6), width=8)
    img.convert("RGB").save(path)


def main():
    clips, out = sys.argv[1], sys.argv[2]
    tmp = tempfile.mkdtemp(prefix="bc_video_")
    inputs, filters = [], []
    n = 0
    lengths = []
    for p, (cap, cuts) in enumerate(PARTS):
        names = []
        for j, (clip, start, keep, sub) in enumerate(cuts):
            cap_png = os.path.join(tmp, "cap_%d_%d.png" % (p, j))
            caption_png(cap_png, cap, sub)
            inputs += ["-ss", str(start), "-t", str(keep), "-i", os.path.join(clips, clip)]
            inputs += ["-loop", "1", "-t", str(keep), "-i", cap_png]
            v, c = n, n + 1
            n += 2
            # the band fades in at the part's start and out at its end, and stays between cuts
            fades = []
            if j == 0:
                fades.append("fade=in:st=0.15:d=0.2:alpha=1")
            if j == len(cuts) - 1:
                fades.append("fade=out:st=%.2f:d=0.2:alpha=1" % (keep - 0.3))
            tag = "%d_%d" % (p, j)
            filters.append(
                "[%d:v]scale=%d:%d,fps=%d,setsar=1,format=yuv420p,setpts=PTS-STARTPTS[g%s];"
                "[%d:v]format=rgba%s[c%s];"
                "[g%s][c%s]overlay=0:0:format=auto,format=yuv420p[v%s];"
                "[%d:a]aresample=48000,aformat=channel_layouts=stereo,asetpts=PTS-STARTPTS[a%s]"
                % (v, W, H, FPS, tag, c, ("," + ",".join(fades)) if fades else "", tag, tag, tag, tag, v, tag))
            names.append(tag)
        if len(names) == 1:
            filters.append("[v%s]settb=1/%d[v%d];[a%s]anull[a%d]" % (names[0], FPS, p, names[0], p))
        else:
            # (concat hands out a microsecond time base; xfade wants both sides alike)
            ins = "".join("[v%s][a%s]" % (t, t) for t in names)
            filters.append("%sconcat=n=%d:v=1:a=1[vc%d][a%d];[vc%d]fps=%d,settb=1/%d[v%d]" % (ins, len(names), p, p, p, FPS, FPS, p))
        lengths.append(sum(c[2] for c in cuts))
    end = os.path.join(tmp, "end.png")
    last_clip, last_start, last_keep, _ = PARTS[-1][1][-1]
    frame = os.path.join(tmp, "last.png")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", "%.3f" % (last_start + last_keep - 0.05), "-i",
                    os.path.join(clips, last_clip), "-frames:v", "1", frame], check=True)
    end_png(end, frame)
    k = len(PARTS)
    inputs += ["-loop", "1", "-t", str(END_SECONDS), "-i", end]
    inputs += ["-f", "lavfi", "-t", str(END_SECONDS), "-i", "anullsrc=r=48000:cl=stereo"]
    filters.append("[%d:v]scale=%d:%d,fps=%d,setsar=1,format=yuv420p,"
                   "zoompan=z='1+0.0008*on':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=1:s=%dx%d:fps=%d,settb=1/%d[v%d]"
                   % (n, W, H, FPS, W, H, FPS, FPS, k))
    filters.append("[%d:a]asetpts=PTS-STARTPTS[a%d]" % (n + 1, k))
    lengths.append(END_SECONDS)
    # Crossfade the parts one after another.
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
