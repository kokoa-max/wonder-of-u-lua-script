"""Draws Firing Ablaze's own effect sprite (a flame) and its button icons.
The icons reuse the user's slash and wing pictures on a dark round badge."""
import sys, os, math, random
from PIL import Image, ImageDraw, ImageFilter
tex = sys.argv[1]
random.seed(7)
# --- flame: a pixel flame, yellow core, orange body, red tips (24 x 48)
W, H = 24, 48
fl = Image.new("RGBA", (W, H), (0, 0, 0, 0)); px = fl.load()
for y in range(H):
    t = y / (H - 1)                                   # 0 top .. 1 bottom
    half = (W / 2 - 1) * (math.sin(t * math.pi * 0.92) ** 0.8) * (0.55 + 0.45 * t)
    sway = 2.2 * math.sin(t * 6.5) * (1 - t)
    for x in range(W):
        d = abs(x + 0.5 - W / 2 - sway)
        if d <= half:
            k = d / max(half, 0.01)                   # 0 centre .. 1 edge
            heat = (1 - k) * (0.35 + 0.65 * t)
            if heat > 0.62: c = (255, 245, 170)
            elif heat > 0.42: c = (255, 200, 60)
            elif heat > 0.24: c = (255, 120, 25)
            else: c = (200, 40, 15)
            a = int(255 * min(1, 0.35 + 1.2 * (1 - k)) * min(1, 0.25 + t * 1.3))
            if random.random() < 0.06 * (1 - t): a = 0     # ragged top
            px[x, y] = c + (a,)
fl.save(os.path.join(tex, "flame.png"))
# --- button icons: a dark badge with the art on it
def badge(rim=(255, 120, 30)):
    S = 256
    b = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(b)
    d.ellipse((8, 8, S - 8, S - 8), fill=(28, 14, 8, 255), outline=rim + (255,), width=10)
    g = Image.new("RGBA", (S, S), (0, 0, 0, 0)); dg = ImageDraw.Draw(g)
    dg.ellipse((30, 30, S - 30, S - 30), fill=(255, 90, 20, 70)); g = g.filter(ImageFilter.GaussianBlur(18))
    b.alpha_composite(g)
    return b
def paste_fit(b, im, box, angle=0):
    im = im.rotate(angle, expand=True, resample=Image.NEAREST) if angle else im
    bw, bh = box[2] - box[0], box[3] - box[1]
    k = min(bw / im.size[0], bh / im.size[1])
    im = im.resize((max(1, int(im.size[0] * k)), max(1, int(im.size[1] * k))), Image.NEAREST)
    b.alpha_composite(im, (box[0] + (bw - im.size[0]) // 2, box[1] + (bh - im.size[1]) // 2))
slash = Image.open(os.path.join(tex, "slash.png")).convert("RGBA")
wing = Image.open(os.path.join(tex, "wing.png")).convert("RGBA")
os.makedirs(os.path.join(tex, "buttons"), exist_ok=True)
b = badge(); paste_fit(b, slash, (60, 30, 196, 226)); b.save(os.path.join(tex, "buttons", "slash.png"))
b = badge()
for i, (x0, ang) in enumerate([(40, 25), (88, -10), (136, 40)]):
    paste_fit(b, slash, (x0 - 10, 40, x0 + 90, 216), ang)
b.save(os.path.join(tex, "buttons", "slashbarrage.png"))
b = badge()
for i in range(5):
    paste_fit(b, fl, (40 + i * 36, 60 + (i % 2) * 18, 40 + i * 36 + 34, 214))
b.save(os.path.join(tex, "buttons", "firewall.png"))
b = badge(); paste_fit(b, wing, (50, 30, 206, 226)); b.save(os.path.join(tex, "buttons", "flight.png"))
print("art ok")
