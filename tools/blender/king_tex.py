"""The Skeleton King's colour texture, lifted to read from the run camera (Dec 17 2026 remake:
his black armour sank into the dark crypt floor). usage: python3 king_tex.py RAW OUT
- shadows lifted (gamma), the near-black armour a cool steel grey instead of black
- gold brighter and richer, crimson a little richer; light bone left as it is"""
import sys, cv2, numpy as np
src, out = sys.argv[1:3]
a = cv2.imread(src, cv2.IMREAD_COLOR)
hsv = cv2.cvtColor(a, cv2.COLOR_BGR2HSV).astype(np.float32)
h, s, v = hsv[..., 0], hsv[..., 1] / 255.0, hsv[..., 2] / 255.0
v2 = v ** 0.72
gold = ((h >= 10) & (h <= 34) & (s > 0.3)).astype(np.float32)
red = (((h <= 8) | (h >= 165)) & (s > 0.35)).astype(np.float32)
gold = cv2.GaussianBlur(gold, (0, 0), 1.2); red = cv2.GaussianBlur(red, (0, 0), 1.2)
v2 = np.clip(v2 * (1 + 0.22 * gold + 0.08 * red), 0, 1)
s2 = np.clip(s * (1 + 0.2 * gold + 0.12 * red), 0, 1)
hsv[..., 1] = s2 * 255; hsv[..., 2] = v2 * 255
b = cv2.cvtColor(hsv.astype(np.uint8), cv2.COLOR_HSV2BGR).astype(np.float32)
dark = np.clip((0.35 - v) / 0.35, 0, 1) * np.clip((0.35 - s) / 0.35, 0, 1)   # near-black, grey: the armour
b = b * (1 - 0.25 * dark[..., None]) + (b * 1.0 + np.array([22, 12, 6])) * 0.25 * dark[..., None]   # a cool steel lift (BGR)
cv2.imwrite(out, np.clip(b, 0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])
print("ok", out)
