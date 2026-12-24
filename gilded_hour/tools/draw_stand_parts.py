"""Draws the placeholder stand body: an original gold melon-man, one PNG per body part.
Every limb is drawn upright with its joint at the TOP edge, so the chip can hang it from that joint."""
import os, sys, math
from PIL import Image, ImageDraw
out = sys.argv[1]
OUT = (58, 34, 6, 255)        # dark outline
MID = (226, 170, 52, 255)     # gold
HI  = (255, 226, 120, 255)    # highlight
SH  = (170, 112, 26, 255)     # shadow
STR = (196, 138, 34, 255)     # melon stripes

def capsule(w, h, rad=None, bulb=0):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    r = rad if rad is not None else w // 2
    d.rounded_rectangle((0, 0, w - 1, h - 1 - bulb), r, fill=OUT)
    d.rounded_rectangle((2, 2, w - 3, h - 3 - bulb), max(1, r - 2), fill=MID)
    d.rounded_rectangle((3, 3, w // 2 - 1, h - 5 - bulb), max(1, r - 3), fill=HI)
    d.rounded_rectangle((w // 2 + 2, 4, w - 4, h - 5 - bulb), max(1, r - 3), fill=SH)
    for y in range(6, h - 6 - bulb, 7):                       # stripes, like a melon's skin
        d.line((3, y, w - 4, y + 2), fill=STR, width=1)
    return im, d

def save(im, n): im.save(os.path.join(out, n))

# head: a round gold melon with stripes and two eyes
im = Image.new("RGBA", (40, 40), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
d.ellipse((0, 0, 39, 39), fill=OUT); d.ellipse((2, 2, 37, 37), fill=MID)
d.ellipse((5, 4, 22, 20), fill=HI); d.pieslice((2, 2, 37, 37), 20, 120, fill=SH)
for k in range(-2, 3):
    x = 20 + k * 7
    d.arc((x - 9, 3, x + 9, 37), 250 if k < 0 else 290, 110 if k < 0 else 70, fill=STR, width=1)
d.rectangle((23, 15, 26, 20), fill=OUT); d.rectangle((30, 15, 33, 20), fill=OUT)
d.point((24, 16), fill=(255, 255, 255, 255)); d.point((31, 16), fill=(255, 255, 255, 255))
d.line((24, 28, 32, 28), fill=OUT, width=1)
mask = Image.new("L", (40, 40), 0); ImageDraw.Draw(mask).ellipse((0, 0, 39, 39), fill=255)
clean = Image.new("RGBA", (40, 40), (0, 0, 0, 0)); clean.paste(im, (0, 0), mask); im = clean
save(im, "s_head.png")

# torso: chest, middle, hips
for n, w, h in (("s_chest.png", 36, 24), ("s_mid.png", 32, 20), ("s_low.png", 34, 20)):
    im, d = capsule(w, h, rad=8)
    save(im, n)
# belt line on the hips
im = Image.open(os.path.join(out, "s_low.png")); d = ImageDraw.Draw(im)
d.rectangle((2, 3, 31, 5), fill=OUT); save(im, "s_low.png")

# arms and legs (joint at the top)
im, d = capsule(14, 32); save(im, "s_uarm.png")
im, d = capsule(16, 30); save(im, "s_thigh.png")
im, d = capsule(14, 30); save(im, "s_shin.png")
# forearm with a fist at its end
im, d = capsule(14, 40, bulb=12)
d.rounded_rectangle((0, 26, 17 if False else 13, 39), 5, fill=OUT)
d.rounded_rectangle((2, 28, 11, 37), 4, fill=MID)
d.line((3, 31, 10, 31), fill=SH); d.line((3, 34, 10, 34), fill=SH)
d.rectangle((3, 28, 6, 30), fill=HI)
save(im, "s_farm.png")
# foot: drawn sideways, toes to the right (the way the stand faces)
im = Image.new("RGBA", (26, 12), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
d.rounded_rectangle((0, 0, 25, 11), 5, fill=OUT); d.rounded_rectangle((2, 2, 23, 9), 4, fill=MID)
d.rectangle((3, 2, 14, 4), fill=HI); d.rectangle((3, 8, 22, 9), fill=SH)
save(im, "s_foot.png")
print("drawn")
