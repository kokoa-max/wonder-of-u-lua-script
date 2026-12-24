"""Original effect art for the Horseman (everything here is drawn by this script, in a pixel style that
matches the user's sprites): sword, scabbard, flame lance, flame wave, fire tongue, chain link, trance swirl,
blood pool, ground crack, soft glow, and a shambling undead (body, arm, leg) for the dead army.
Usage: python draw_extras.py <textures dir>"""
import math, os, random, sys
from PIL import Image, ImageDraw, ImageFilter
OUT = sys.argv[1]
random.seed(7)
def new(w, h): return Image.new("RGBA", (w, h), (0, 0, 0, 0))
def save(im, n): im.save(os.path.join(OUT, n + ".png")); return im.size
def mix(a, b, k): return tuple(int(a[i] + (b[i] - a[i]) * k) for i in range(len(a)))
# ---- SWORD (tip up; grip at (5, 52)) ----
sw = new(11, 60); p = sw.load()
for y in range(0, 45):
    half = 2 if y > 3 else max(0, y // 2)
    for x in range(5 - half, 6 + half):
        edge = (x == 5 - half) or (x == 5 + half)
        col = (150, 156, 166, 255) if x == 5 else ((70, 74, 82, 255) if not edge else (46, 48, 54, 255))
        if x == 5 + half and y > 2: col = (255, 120 + (y * 3) % 60, 30, 255)     # the glowing edge
        p[x, y] = col
for x in range(0, 11):
    for y in (44, 45, 46):
        p[x, y] = (212, 160, 23, 255) if y != 45 or x in (0, 10) else (36, 30, 20, 255)
for y in range(47, 56):
    for x in (4, 5, 6): p[x, y] = (30, 22, 18, 255) if (y + x) % 3 else (86, 60, 30, 255)
for y in range(56, 60):
    for x in (3, 4, 5, 6, 7):
        if not (y == 59 and x in (3, 7)): p[x, y] = (212, 160, 23, 255) if (x + y) % 4 else (255, 214, 90, 255)
print("sword", save(sw, "sword"))
# ---- SCABBARD (throat at top, covers the blade when the sword is put away) ----
sc = new(9, 48); p = sc.load()
for y in range(0, 48):
    half = 3 if y < 44 else max(0, 47 - y)
    for x in range(4 - half, 5 + half):
        col = (40, 26, 20, 255) if 4 - half < x < 4 + half else (22, 14, 12, 255)
        if y < 4 or y > 40: col = (212, 160, 23, 255) if (x + y) % 3 else (140, 100, 14, 255)
        if 16 <= y <= 17: col = (212, 160, 23, 255)
        p[x, y] = col
print("scabbard", save(sc, "scabbard"))
# ---- FIRE TONGUE (a flame pointing up), soft edges ----
def flame(w, h, seed, core=(255, 250, 220), mid=(255, 196, 40), out=(240, 90, 20)):
    im = new(w, h); p = im.load(); rnd = random.Random(seed)
    for y in range(h):
        t = y / (h - 1)                              # 0 = tip, 1 = base
        half = (w / 2 - 0.5) * math.sin(min(1, t * 1.05) * math.pi * 0.62) ** 0.9
        sway = math.sin(t * 5 + seed) * w * 0.06 * (1 - t)
        for x in range(w):
            d = abs(x - (w - 1) / 2 - sway) / max(0.6, half)
            if d <= 1:
                k = d * 0.75 + (1 - t) * 0.35 + rnd.random() * 0.08
                col = mix(core, mid, min(1, k * 1.6)) if k < 0.6 else mix(mid, out, min(1, (k - 0.6) * 2.5))
                a = int(255 * min(1, (1 - d) * 2.2) * min(1, t * 3 + 0.2))
                p[x, y] = col + (a,)
    return im
print("flame", save(flame(14, 22, 1), "flame"))
# ---- FLAME LANCE (the sword's fire, stretched to the target) ----
la = new(12, 72); p = la.load()
for y in range(72):
    t = y / 71
    half = 5.5 * (0.35 + 0.65 * math.sin(min(1, t * 1.15) * math.pi * 0.55))
    for x in range(12):
        d = abs(x - 5.5) / half
        if d <= 1:
            col = mix((255, 255, 230), (255, 190, 50), min(1, d * 1.8)) if d < 0.55 else mix((255, 190, 50), (230, 60, 20), (d - 0.55) / 0.45)
            p[x, y] = col + (int(255 * min(1, (1 - d) * 2.5)),)
print("lance", save(la, "lance"))
# ---- FLAME WAVE (a crescent flying to the right) ----
wv = new(26, 46); p = wv.load()
for y in range(46):
    for x in range(26):
        dx, dy = (x - 4) / 20.0, (y - 22.5) / 22.5
        r = math.sqrt(dx * dx + dy * dy)
        inner = math.sqrt(((x - 0.5) / 18.0) ** 2 + dy * dy)
        if r <= 1 and inner >= 1:
            thick = 1 - abs(dy)
            k = min(1, (1 - r) * 4)
            col = mix((255, 240, 180), (250, 110, 25), min(1, abs(dy) * 1.3))
            p[x, y] = col + (int(255 * min(1, k * 1.6) * min(1, thick * 3)),)
print("wave", save(wv, "wave"))
# ---- CHAIN LINK (an iron ring, seen from the side it is an oval) ----
ch = new(8, 12); d = ImageDraw.Draw(ch)
d.ellipse((0, 0, 7, 11), outline=(70, 70, 76, 255), width=2)
d.arc((1, 1, 6, 10), 200, 320, fill=(170, 170, 180, 255), width=1)
print("chain", save(ch, "chain"))
# ---- TRANCE SWIRL (a red spiral over a dazed living) ----
sw2 = new(36, 36); p = sw2.load()
for i in range(900):
    t = i / 900 * 5.5 * math.pi
    r = 1 + t * 1.55
    x, y = 18 + r * math.cos(t), 18 + r * math.sin(t)
    if 0 <= x < 36 and 0 <= y < 36:
        k = t / (5.5 * math.pi)
        p[int(x), int(y)] = mix((255, 230, 230), (200, 20, 40), k) + (int(255 * (1 - k * 0.5)),)
sw2 = sw2.filter(ImageFilter.MaxFilter(3))
print("swirl", save(sw2, "swirl"))
# ---- BLOOD POOL (flat on the ground) ----
po = new(34, 9); d = ImageDraw.Draw(po)
d.ellipse((0, 1, 33, 8), fill=(110, 0, 6, 235))
d.ellipse((3, 0, 20, 6), fill=(140, 6, 12, 240))
d.ellipse((16, 3, 31, 8), fill=(96, 0, 4, 235))
d.ellipse((6, 2, 12, 4), fill=(200, 40, 40, 200))
print("pool", save(po, "pool"))
# ---- GROUND CRACK (glowing, where the dead climb out) ----
cr = new(50, 14); p = cr.load(); rnd = random.Random(3)
ys = [7]
for x in range(1, 50): ys.append(max(3, min(10, ys[-1] + rnd.choice((-1, 0, 0, 1)))))
for x in range(50):
    w = 1 + int(2.5 * math.sin(math.pi * x / 49))
    for dy in range(-w - 1, w + 2):
        y = ys[x] + dy
        if 0 <= y < 14:
            inner = abs(dy) <= w - 1
            p[x, y] = (255, 120, 30, 255) if inner else (20, 10, 8, 255)
    if x % 9 == 4:
        for k in range(1, 4):
            yy = ys[x] + (k if x % 2 else -k) * 1
            if 0 <= yy < 14 and 0 <= x + k < 50: p[x + k, yy] = (30, 14, 10, 255)
print("crack", save(cr, "crack"))
# ---- SOFT GLOW (tinted in the game) ----
gl = new(32, 32); p = gl.load()
for y in range(32):
    for x in range(32):
        r = math.hypot(x - 15.5, y - 15.5) / 15.5
        if r < 1: p[x, y] = (255, 255, 255, int(255 * (1 - r) ** 2))
print("glow", save(gl, "glow"))
# ---- THE DEAD: a shambling undead in rags (faces right). body = head + trunk; hip at the bottom ----
SKIN, SKIN2, SKIN3 = (122, 140, 104), (96, 112, 82), (150, 166, 128)
RAG, RAG2, BONE, DARK = (66, 50, 38), (46, 34, 28), (214, 204, 176), (26, 18, 16)
zb = new(30, 46); d = ImageDraw.Draw(zb)
d.polygon(((9, 18), (24, 16), (22, 30), (21, 43), (10, 44), (8, 30)), fill=RAG)             # rags on the trunk
d.polygon(((8, 30), (10, 44), (13, 44), (11, 32)), fill=RAG2)
d.polygon(((14, 44), (17, 39), (19, 44)), fill=(0, 0, 0, 0))                                 # torn hem
d.line((13, 22, 21, 22), fill=BONE); d.line((13, 25, 21, 25), fill=BONE); d.line((14, 28, 20, 28), fill=BONE)
d.line((17, 21, 17, 29), fill=(120, 30, 26, 255))                                            # opened chest
d.rectangle((15, 13, 19, 18), fill=SKIN2)                                                    # neck
d.ellipse((13, 1, 28, 15), fill=SKIN)                                                        # head, thrust forward
d.ellipse((14, 1, 22, 7), fill=SKIN3)
d.rectangle((23, 6, 26, 8), fill=DARK); d.point((25, 7), fill=(255, 40, 30, 255))            # sunken eye, red ember
d.polygon(((22, 11), (28, 10), (27, 14), (22, 14)), fill=DARK)                               # hanging jaw
d.point((24, 11), fill=BONE); d.point((26, 11), fill=BONE); d.point((25, 13), fill=BONE)
for (x, y) in ((14, 4), (15, 9), (19, 12), (16, 2)): d.point((x, y), fill=SKIN2)
d.line((13, 4, 11, 12), fill=DARK); d.line((14, 3, 12, 9), fill=DARK)                        # a few strands of hair
p = zb.load()
for y in range(46):
    for x in range(30):
        if p[x, y][3] > 0 and random.random() < 0.12: p[x, y] = mix(p[x, y], (0, 0, 0, 255), 0.25)
print("z_body", save(zb, "z_body"))
za = new(9, 30); d = ImageDraw.Draw(za)
d.rectangle((2, 0, 6, 9), fill=RAG); d.polygon(((2, 9), (6, 9), (5, 12), (3, 11)), fill=RAG2)
d.rectangle((3, 9, 5, 24), fill=SKIN); d.line((3, 10, 3, 24), fill=SKIN2)
d.polygon(((2, 24), (6, 24), (7, 29), (1, 29)), fill=SKIN2)
for x in (1, 3, 5, 7): d.line((x, 26, x, 29), fill=BONE)
print("z_arm", save(za, "z_arm"))
zl = new(12, 34); d = ImageDraw.Draw(zl)
d.rectangle((2, 0, 8, 20), fill=(52, 46, 56)); d.line((2, 0, 2, 20), fill=(36, 32, 40))
d.polygon(((2, 20), (8, 20), (7, 23), (5, 21), (3, 23)), fill=(52, 46, 56))
d.rectangle((3, 21, 7, 30), fill=SKIN); d.line((3, 22, 3, 30), fill=SKIN2)
d.polygon(((3, 30), (7, 29), (11, 32), (11, 33), (3, 33)), fill=SKIN2)
d.point((10, 32), fill=BONE)
print("z_leg", save(zl, "z_leg"))
