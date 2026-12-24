"""Draws the Glimmer Wader: an ORIGINAL long-legged wading creature (teal and cream, one violet eye) with a
glowing lure hanging from a stalk on its forehead. Facing right. Also trims the user's light picture (flare.png)."""
import os, sys, math
from PIL import Image, ImageDraw, ImageFilter
T = sys.argv[1]
TEAL, TEAL_D, TEAL_L = (78, 160, 156, 255), (38, 102, 106, 255), (132, 204, 196, 255)
CREAM, CREAM_D = (238, 228, 200, 255), (204, 190, 158, 255)
VIOLET, VIOLET_D = (150, 92, 214, 255), (86, 46, 140, 255)
AMBER, AMBER_D = (222, 178, 96, 255), (160, 112, 52, 255)
SLATE, SLATE_D = (96, 104, 118, 255), (58, 62, 74, 255)
OUT = (24, 40, 46, 255)

def save(im, name): im.save(os.path.join(T, name)); print(name, im.size)

# body: a long egg with a folded wing, cream belly and violet-tipped feathers
im = Image.new("RGBA", (96, 60), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
d.ellipse((4, 6, 92, 56), fill=OUT); d.ellipse((6, 8, 90, 54), fill=TEAL)
d.ellipse((24, 28, 86, 54), fill=CREAM); d.ellipse((30, 34, 84, 54), fill=CREAM_D)
d.polygon([(10, 22), (60, 14), (78, 26), (52, 40), (6, 38)], fill=TEAL_D)        # the folded wing
for i in range(5):
    x = 12 + i * 11
    d.polygon([(x, 30), (x + 12, 26), (x + 6, 42)], fill=TEAL_L if i % 2 else TEAL)
    d.polygon([(x + 3, 38), (x + 9, 36), (x + 5, 44)], fill=VIOLET)
d.line([(14, 22), (62, 16)], fill=TEAL_L, width=2)
save(im, "w_body.png")

# tail plume: three long feathers, teal to violet
im = Image.new("RGBA", (56, 34), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
for k, (dy, col) in enumerate([(2, TEAL_D), (12, TEAL), (22, TEAL_L)]):
    d.polygon([(54, 14 + k * 2), (20, dy), (2, dy + 4), (18, dy + 8)], fill=OUT)
    d.polygon([(52, 14 + k * 2), (20, dy + 1), (5, dy + 4), (19, dy + 7)], fill=col)
    d.polygon([(10, dy + 2), (3, dy + 4), (10, dy + 6)], fill=VIOLET)
save(im, "w_tail.png")

# neck: a long curved neck (the bottom joins the body, the top the head)
im = Image.new("RGBA", (34, 100), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
pts = [(17 + 7 * math.sin(t / 99 * math.pi * 1.2), 98 - t) for t in range(0, 99)]
for i, (x, y) in enumerate(pts):
    r = 8 - 3 * i / 99
    d.ellipse((x - r - 1, y - r - 1, x + r + 1, y + r + 1), fill=OUT)
for i, (x, y) in enumerate(pts):
    r = 8 - 3 * i / 99
    d.ellipse((x - r, y - r, x + r, y + r), fill=TEAL)
    d.ellipse((x - r * 0.2, y - r * 0.6, x + r * 0.9, y + r * 0.6), fill=CREAM)
save(im, "w_neck.png")

# head: a rounded head, one big violet eye, a long amber dagger beak pointing right
im = Image.new("RGBA", (96, 40), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
d.polygon([(30, 14), (94, 21), (30, 28)], fill=OUT)
d.polygon([(32, 16), (91, 21), (32, 20)], fill=AMBER)
d.polygon([(32, 21), (91, 21), (32, 26)], fill=AMBER_D)
d.ellipse((2, 4, 40, 36), fill=OUT); d.ellipse((4, 6, 38, 34), fill=TEAL)
d.ellipse((8, 20, 36, 34), fill=CREAM)
d.polygon([(4, 12), (0, 2), (12, 8)], fill=TEAL_D)                               # a crest at the back
d.ellipse((17, 9, 31, 23), fill=OUT); d.ellipse((18, 10, 30, 22), fill=VIOLET)
d.ellipse((22, 13, 28, 19), fill=VIOLET_D); d.ellipse((24, 12, 27, 15), fill=(240, 230, 255, 255))
save(im, "w_head.png")

# lure stalk: a thin curved stalk (bottom left on the forehead, top right holds the lure)
im = Image.new("RGBA", (40, 56), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
pts = [(3 + 34 * (t / 40) ** 1.6, 54 - 50 * math.sin(t / 40 * math.pi * 0.62)) for t in range(41)]
d.line(pts, fill=OUT, width=5); d.line(pts, fill=TEAL_D, width=3)
for x, y in pts[::8]: d.ellipse((x - 1, y - 1, x + 1, y + 1), fill=VIOLET)
save(im, "w_stalk.png")

# the lure: a hanging glass drop with a warm glowing heart
im = Image.new("RGBA", (24, 32), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
d.rectangle((10, 0, 13, 5), fill=TEAL_D)
d.polygon([(12, 4), (22, 18), (12, 31), (2, 18)], fill=OUT)
d.polygon([(12, 6), (20, 18), (12, 29), (4, 18)], fill=(250, 236, 170, 255))
d.ellipse((8, 13, 16, 23), fill=(255, 252, 220, 255)); d.ellipse((10, 15, 14, 21), fill=(255, 255, 255, 255))
d.line([(6, 18), (12, 8)], fill=(255, 255, 255, 200), width=1)
save(im, "w_lure.png")

# legs: feathered thigh, long thin slate shin, three spread toes
im = Image.new("RGBA", (18, 50), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
d.polygon([(1, 0), (17, 0), (12, 49), (6, 49)], fill=OUT); d.polygon([(2, 1), (16, 1), (11, 48), (7, 48)], fill=TEAL)
d.line([(4, 6), (9, 40)], fill=TEAL_L, width=2)
save(im, "w_thigh.png")
im = Image.new("RGBA", (10, 72), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
d.rectangle((2, 0, 7, 71), fill=SLATE_D); d.rectangle((3, 0, 6, 71), fill=SLATE)
for y in range(6, 70, 8): d.line([(3, y), (6, y)], fill=SLATE_D)
d.ellipse((1, 0, 8, 7), fill=SLATE_D)
save(im, "w_shin.png")
im = Image.new("RGBA", (40, 12), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
d.polygon([(14, 0), (39, 8), (38, 11), (14, 6)], fill=SLATE_D)
d.polygon([(14, 2), (30, 11), (28, 11), (13, 6)], fill=SLATE)
d.polygon([(16, 1), (0, 9), (2, 11), (18, 5)], fill=SLATE_D)
d.ellipse((11, 0, 19, 7), fill=SLATE)
save(im, "w_foot.png")

# the user's light picture: it already has a see-through background, so it is used as it is
# (only cropped to the light and shrunk to 256 pixels)
out = Image.open(os.path.join(T, "flare_src.png")).convert("RGBA")
out = out.crop(out.getbbox())
out.thumbnail((256, 256), Image.LANCZOS)
save(out, "flare.png")
