"""Cuts the killer's jointed parts out of the user's thirteen pictures (your_pictures/, numbered in the order they were sent).
Every part was found pixel for pixel in the whole pictures 12 and 13, so all of them are placed in that frame (84 x 262).
Everything is the user's own drawing. Changed are only a few pixels: on the head (see HEAD), the rank stripes on the sleeve (RANK) and a tie (CHEST).
Only what nobody can see while he stands is added: round elbows, knees and shoulders, so no gap opens when a limb bends.
usage: python cut_parts.py <your_pictures> <textures> <shapes.json>"""
import sys, os, glob, json
import numpy as np
from PIL import Image, ImageDraw
SRC, OUT, SHP = sys.argv[1:4]
os.makedirs(OUT, exist_ok=True)
W, H, BIG = 84, 262, 2
AT = {"01": (53, 25), "02": (47, 50), "03": (49, 80), "04": (51, 97), "05": (53, 113), "06": (52, 151), "07": (52, 220), "08": (49, 58), "09": (50, 91), "10": (53, 130)}
GROUND = 232                                        # the row under his soles
JOINT = {"neck": (62, 50), "chest": (62, 81), "belly": (62, 98), "hip": (62, 112), "knee": (59, 171), "ankle": (58, 221), "shoulder": (57, 65), "elbow": (57, 92), "wrist": (58, 130), "grip": (60, 138)}
CLOTH = (21, 27, 27)
PIC = {}
for f in glob.glob(os.path.join(SRC, "*.png")):
    im = Image.open(f).convert("RGBA"); PIC[os.path.basename(f)[:2]] = im.crop(im.getbbox())
def rgb(h): return (int(h[:2], 16), int(h[2:4], 16), int(h[4:], 16), 255)
# ---------------------------------------------------------------- RANK: three plain gold stripes on the sleeve, like a sergeant's
def rank(im):
    q = im.load()
    for y in range(4, 21):
        for x in range(3, 11): q[x, y] = rgb("151b1b")
    for y, xs in {13: (3, 4), 14: (3,), 19: (3, 4, 5, 6), 20: (3, 4, 5, 6, 8), 21: (4, 5)}.items():                       # the folds of his own sleeve run on
        for x in xs: q[x, y] = rgb("363c3c" if (x + y) % 3 == 0 else "444a4a")
    for k in range(3):
        for i in range(4):
            top, low = (("fff6b4", "ffe27a", "ffd25a", "f2b84a")[i], ("d99a3c", "b57a2c", "966b2f", "794f1f")[i])
            for x in (6 - i, 7 + i): q[x, 5 + 4 * k + i] = rgb(top); q[x, 6 + 4 * k + i] = rgb(low)
    return im
# ---------------------------------------------------------------- HEAD: the user's own head with its golden eye; a dark shine in the black hair instead of silver strands, and no plate on the face
def head_of(im):
    im = im.copy(); q = im.load(); skin, shade, hair, soft = rgb("e1d7d3"), rgb("c6b2ac"), rgb("131413"), rgb("242624")
    for x in range(8, 19):
        for y in range(1, 10):                          # the shine of the hair: the same strands, only dark
            r, g, b, a = q[x, y]
            if a and min(r, g, b) >= 0x60 and max(r, g, b) - min(r, g, b) <= 10 and not (x >= 16 and y >= 7):
                v = 46 + (r - 0x60) * 48 / (0xfb - 0x60); q[x, y] = (round(v * .92), round(v * .97), round(v * 1.1), 255)
    for y, xs in {7: (16, 17, 18), 8: (16, 17, 18), 9: (16, 17, 18), 10: (17, 18), 11: (18,), 12: (18,), 15: (18,), 16: (18,)}.items():    # his forehead and the bridge of his nose
        for x in xs: q[x, y] = skin
    q[16, 7] = q[17, 7] = q[16, 8] = hair; q[18, 7] = q[17, 8] = q[16, 9] = shade                                                   # the fringe runs down in a slant
    q[14, 8] = soft; q[19, 13] = q[19, 14] = hair       # the lock in front of his face ends in a tip
    q[19, 15] = q[19, 16] = (0, 0, 0, 0); return im
# ---------------------------------------------------------------- CHEST: no pin, and a black tie in the opening of the shirt
def chest_of(im, tie):
    im = im.copy(); q = im.load(); X, Y = AT["02"]
    for x, y in ((60, 61), (61, 61), (60, 62), (59, 64), (60, 64), (61, 64), (63, 65), (63, 66), (63, 67), (63, 68), (61, 69), (62, 69)): q[x - X, y - Y] = rgb("151b1b")
    dark, main, light = tie
    for y, xs in {61: (67, 68, 69), 62: (67, 68, 69), 63: (68, 69), 64: (68, 69), 65: (68, 69), 66: (68, 69, 70), 67: (69, 70), 68: (69, 70), 69: (69, 70), 70: (70, 71), 71: (70, 71), 72: (71,), 73: (71,)}.items():
        for n, x in enumerate(xs): q[x - X, y - Y] = rgb(light if n == 0 and y in (61, 62, 65, 66, 67) else dark if n == len(xs) - 1 or y == 63 else main)
    return im
BLACK = ("0c0e12", "181b22", "343a47")
PIC["01"], PIC["02"], PIC["08"] = head_of(PIC["01"]), chest_of(PIC["02"], BLACK), rank(PIC["08"])
def new(): return Image.new("RGBA", (W, H), (0, 0, 0, 0))
def layer(p): o = new(); o.alpha_composite(PIC[p], AT[p]); return o
def under(top, bottom): o = bottom.copy(); o.alpha_composite(top); return o
def disc(c, r, col=CLOTH): o = new(); ImageDraw.Draw(o).ellipse((c[0] - r, c[1] - r, c[0] + r - 1, c[1] + r - 1), fill=col + (255,)); return o
def rows(im, y0, y1): o = new(); o.paste(im.crop((0, y0, W, y1)), (0, y0)); return o
def inside(im, d):
    """only what of the picture lies inside the round filler: so the filler carries the user's own folds and nothing changes while he stands"""
    a = np.array(im); a[np.array(d)[..., 3] == 0] = 0; return Image.fromarray(a, "RGBA")
def bleed(c, rounds=3):
    """see-through pixels next to the drawing get its colour (still see-through): no dark or light rim when the game smooths the picture"""
    a = np.array(c).astype(float); ok = a[..., 3] > 0
    for _ in range(rounds):
        s, n = np.zeros(a.shape[:2] + (3,)), np.zeros(ok.shape)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            r, o = np.roll(a[..., :3], (dy, dx), (0, 1)), np.roll(ok, (dy, dx), (0, 1)); s += r * o[..., None]; n += o
        w = ~ok & (n > 0); a[..., :3][w] = s[w] / n[w][:, None]; ok |= w
    return Image.fromarray(np.round(a).astype(np.uint8), "RGBA")
SHAPES = {}
def save(name, o, pad=2, **joints):
    b = o.getbbox(); b = (b[0] - pad, b[1] - pad, b[2] + pad, b[3] + pad)
    c = Image.new("RGBA", (b[2] - b[0], b[3] - b[1]), (0, 0, 0, 0)); c.alpha_composite(o.crop((max(0, b[0]), max(0, b[1]), min(W, b[2]), min(H, b[3]))), (max(0, -b[0]), max(0, -b[1]))); c = bleed(c)
    c.resize((c.width * BIG, c.height * BIG), Image.NEAREST).save(os.path.join(OUT, name + ".png"))
    SHAPES[name] = {"w": c.width, "h": c.height, "x": b[0], "y": b[1], **{k: (JOINT[v][0] - b[0], JOINT[v][1] - b[1]) for k, v in joints.items()}}
def far(im, k=0.62):
    """the arm and the leg on the far side: the same drawing, darker"""
    a = np.array(im).astype(float); a[..., :3] *= k; return Image.fromarray(np.round(a).astype(np.uint8), "RGBA")
# ---------------------------------------------------------------- the leg: the user's two pieces are one straight leg; it is cut at the height of a real knee instead of right under the hip
leg = under(layer("05"), layer("06"))
K = disc(JOINT["knee"], 7)
thigh = under(rows(leg, 113, 172), under(under(inside(leg, K), K), disc((62, 114), 8)))
shin = under(rows(leg, 170, 221), under(inside(leg, K), K))
foot = under(layer("07"), disc(JOINT["ankle"], 6, (20, 22, 26)))        # (a dark sock, so no gap opens between shoe and trousers)
E = disc(JOINT["elbow"], 7); arm = under(layer("08"), under(inside(layer("09"), E), E)); fore = under(layer("09"), under(inside(layer("08"), E), E)); hand = layer("10")
save("head", layer("01"), at="neck")
save("chest", layer("02"), at="chest", neck="neck", shoulder="shoulder")
save("belly", layer("03"), at="belly", chest="chest")
save("waist", layer("04"), at="hip", belly="belly")
for side, f in (("", lambda i: i), ("_far", far)):
    save("thigh" + side, f(thigh), at="hip", knee="knee"); save("shin" + side, f(shin), at="knee", ankle="ankle"); save("foot" + side, f(foot), at="ankle")
    save("arm" + side, f(arm), at="shoulder", elbow="elbow"); save("fore" + side, f(fore), at="elbow", wrist="wrist")
    save("hand" + side, far(hand, 0.8) if side else hand, at="wrist", grip="grip")
json.dump({"ground": GROUND, "joint": JOINT, "parts": SHAPES}, open(SHP, "w"), indent=0)
print(len(SHAPES), "parts,", {k: (v["w"], v["h"]) for k, v in SHAPES.items()})
