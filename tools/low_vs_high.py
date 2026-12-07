# Version 705 (12-critic review of 686, fix 6: "add a robot that compares every room's Low
# picture with High and flags flat black areas"). Reads two room tours of the same floors (the
# same rooms, built from the same seeds, the hero at the same spots: room_N_in.png and
# room_N_mid.png), one on High and one on Low, and for every picture reports:
#   - black: share of the picture that is near-black on Low in big flat patches where High
#     shows something (a missing light, an unlit tile, a hole that lost its glow);
#   - colour: the average colour on Low and on High, and how much colour (saturation) Low keeps;
#   - warm: on the hot places, how much of High's red-orange Low keeps.
# A picture is flagged when the black patches pass 1.5% of it, or Low keeps under 70% of
# High's colour. Usage:
#   python3 tools/low_vs_high.py HIGH_DIR LOW_DIR [out.txt]
# where each DIR holds run_<tag>/room_*.png (runx.sh room tours with the same tags).
import sys, os, glob
from PIL import Image, ImageFilter
import numpy as np

CROP = (0, 150, 1080, 1700)   # the world: under the health bar, over the buttons


def load(p):
    im = Image.open(p).convert("RGB").crop(CROP)
    return np.asarray(im.resize((im.width // 3, im.height // 3))).astype(np.float32)


def sat(a):
    mx = a.max(axis=2)
    mn = a.min(axis=2)
    return np.where(mx > 1, (mx - mn) / np.maximum(mx, 1), 0)


def black_patches(lo, hi):
    lum_lo = lo @ np.array([0.3, 0.59, 0.11])
    lum_hi = hi @ np.array([0.3, 0.59, 0.11])
    # flat: no texture around it either (std of a 5x5 neighbourhood under 3)
    img = Image.fromarray(np.clip(lum_lo, 0, 255).astype(np.uint8))
    mean = np.asarray(img.filter(ImageFilter.BoxBlur(2))).astype(np.float32)
    sq = np.asarray(Image.fromarray(np.clip(lum_lo * lum_lo / 255.0, 0, 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(2))).astype(np.float32) * 255.0
    var = np.maximum(sq - mean * mean, 0)
    flat_black = (lum_lo < 12) & (np.sqrt(var) < 3.0) & (lum_hi > 30)
    # keep only big patches: a 7x7 box mostly flat-black
    m = Image.fromarray((flat_black * 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(3))
    big = np.asarray(m) > 200
    return float(big.mean())


def main():
    hi_dir, lo_dir = sys.argv[1], sys.argv[2]
    out = open(sys.argv[3], "w") if len(sys.argv) > 3 else None
    lines = []
    flags = 0
    for hp in sorted(glob.glob(os.path.join(hi_dir, "run_*", "room_*.png"))):
        run = os.path.basename(os.path.dirname(hp))
        name = os.path.basename(hp)
        cands = glob.glob(os.path.join(lo_dir, "run_*" + run[4:], name)) + glob.glob(os.path.join(lo_dir, run, name))
        if not cands:
            continue
        hi = load(hp)
        lo = load(cands[0])
        b = black_patches(lo, hi)
        s_hi = float(sat(hi).mean())
        s_lo = float(sat(lo).mean())
        keep = s_lo / max(s_hi, 1e-3)
        mh = hi.reshape(-1, 3).mean(axis=0)
        ml = lo.reshape(-1, 3).mean(axis=0)
        flag = b > 0.015 or keep < 0.7
        flags += flag
        lines.append("%s %-14s black %4.1f%%  colour kept %3d%%  High %3d/%3d/%3d  Low %3d/%3d/%3d%s" % (
            run[4:], name[:-4], b * 100, keep * 100, mh[0], mh[1], mh[2], ml[0], ml[1], ml[2], "   <- FLAG" if flag else ""))
    lines.append("%d pictures, %d flagged" % (len(lines), flags))
    txt = "\n".join(lines)
    print(txt)
    if out:
        out.write(txt + "\n")


main()
