# finished pieces -> art/original/arenas (webp pictures; the glb holds only the shape)
import cv2, numpy as np, glob, os, shutil, sys
SRC, DST = "/home/user/s/arena/out", sys.argv[1]; os.makedirs(DST, exist_ok=True)
G = {"star_pillar": 1.3, "library": .88, "ember": 1.25, "ember_pillar": 1.4, "sand": .8, "sand_pillar": .92}
for g in sorted(glob.glob(SRC + "/*.glb")):
    n = os.path.basename(g)[:-4]
    if n.split('_')[0] not in sys.argv[2:] and os.path.getmtime(g) < (os.path.getmtime(f"{DST}/{n}.glb") if os.path.exists(f"{DST}/{n}.glb") else 0): continue
    shutil.copy(g, f"{DST}/{n}.glb"); cv2.imwrite(f"{DST}/{n}.webp", (cv2.imread(f"{SRC}/{n}.png").astype(np.float32) * G.get(n, G.get(n.split("_")[0], 1.))).clip(0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])
FL = {"king": ("king_floor_1", .95, .9), "lich": ("lich_floor_2", .58, .8), "ember": ("ember_floor_1", .72, .9), "grotto": ("grotto_floor_1", 1.05, .9), "sand": ("sand_floor_2", .5, .9), "tide": ("tide_floor_1", .75, .9), "mine": ("mine_floor_2", .85, .9), "library": ("library_floor_1", .85, .9), "forge": ("forge_floor_1", .85, .9), "star": ("star_floor_1", .85, .95)}
N = 768
for k, (f, gain, sat) in FL.items():
    im = cv2.imread(f"/home/user/s/arena/src/{f}.png").astype(np.float32); m = im.max(2) > 22
    m = cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((25, 25), np.uint8)); c = max(cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)[0], key=cv2.contourArea)
    (cx, cy), r = cv2.minEnclosingCircle(c); r *= .985; S = N / (2 * r); M = np.float32([[S, 0, N / 2 - cx * S], [0, S, N / 2 - cy * S]])
    im = cv2.warpAffine(im, M, (N, N), flags=cv2.INTER_AREA); g = im.mean(2, keepdims=True); im = g + (im - g) * sat
    im = (im * gain).clip(0, 255); lo = 120; im = np.where(im > lo, lo + (im - lo) * .55, im)   # (calm highlights: danger marks stay the brightest thing)
    y, x = np.mgrid[0:N, 0:N]; d = np.hypot(x - N / 2 + .5, y - N / 2 + .5) / (N / 2); a = np.clip((.985 - d) / .05, 0, 1); a = a * a * (3 - 2 * a)
    cv2.imwrite(f"{DST}/{k}_floor.webp", (im * (.35 + .65 * a[..., None])).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 88])
print(len(os.listdir(DST)), "files", sum(os.path.getsize(f"{DST}/{f}") for f in os.listdir(DST)) // 1024, "KB")
