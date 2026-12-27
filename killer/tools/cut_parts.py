"""Cuts the killer's jointed parts out of the user's pictures (your_pictures/, numbered in the order they were sent).
Every part was found pixel for pixel in the whole pictures 12 and 13, so all of them are placed in that frame (84 x 262).
Everything is the user's own drawing; HEAD and ARM say which of their versions he wears.
Only what nobody can see while he stands is added: round elbows, knees and a round back, so no gap opens when he bends.
His weapon is the golden handle (picture 23), half as large as drawn so that it fits into his fist: 1 drawn pixel = 1 texture pixel.
usage: python cut_parts.py <your_pictures> <textures> <shapes.json>"""
import sys, os, glob, json
import numpy as np
from PIL import Image, ImageDraw, ImageOps
SRC, OUT, SHP = sys.argv[1:4]
os.makedirs(OUT, exist_ok=True)
W, H, BIG = 84, 262, 2
HEAD, CHEST, MIDDLE, ARM, HANDLE = "24", "25", "26", "18", "23"       # numbers of the pictures he wears
STRANDS = "22"                                      # the light strands in the hair of picture 24 are dark: there he has the hair of this picture (also the user's own drawing)
AT = {"01": (53, 25), "02": (47, 50), "03": (49, 80), "04": (51, 97), "05": (53, 113), "06": (52, 151), "07": (52, 220), "08": (49, 58), "09": (50, 91), "10": (53, 130)}
AT.update({"22": AT["01"], "18": AT["08"], "24": (52, 25), "25": (46, 49), "26": (48, 81)})        # 24 to 26: found pixel for pixel in the new whole picture 27
GROUND = 232                                        # the row under his soles
JOINT = {"neck": (62, 50), "chest": (62, 81), "belly": (62, 98), "hip": (62, 112), "knee": (59, 171), "ankle": (58, 221), "shoulder": (57, 65), "elbow": (57, 92), "wrist": (58, 130), "grip": (60, 138)}
CLOTH = (21, 27, 27)
PIC = {}
for f in glob.glob(os.path.join(SRC, "*.png")):
    im = Image.open(f).convert("RGBA"); PIC[os.path.basename(f)[:2]] = im.crop(im.getbbox())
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
def turn(upper, joint):
    """what of the upper piece lies round the joint: it is put behind that piece on the lower one, so his back stays closed when he bends"""
    x, y = JOINT[joint]; a = np.array(upper); at = np.nonzero(a[y - 2, :, 3])[0]; yy, xx = np.mgrid[0:H, 0:W]; r = np.where(xx < x, x - at[0], at[-1] + 1 - x); a[(xx - x + .5) ** 2 + (yy - y + .5) ** 2 > r ** 2] = 0; return Image.fromarray(a, "RGBA")
def quiet(im, other):
    """light grey hair pixels take the darker shade of the other picture; nothing else changes"""
    a, b = np.array(im), np.array(other).astype(int); c = a.astype(int); grey = lambda v: v[..., :3].max(2) - v[..., :3].min(2) <= 8; m = (a[..., 3] > 0) & (b[..., 3] > 0) & grey(c) & grey(b) & (c[..., :3].sum(2) > b[..., :3].sum(2) + 30) & (np.arange(H)[:, None] < AT[HEAD][1] + 10); a[m] = b[m]; return Image.fromarray(a, "RGBA")
SHAPES = {}
def save(name, o, pad=2, **joints):
    b = o.getbbox(); b = (b[0] - pad, b[1] - pad, b[2] + pad, b[3] + pad)
    c = Image.new("RGBA", (b[2] - b[0], b[3] - b[1]), (0, 0, 0, 0)); c.alpha_composite(o.crop((max(0, b[0]), max(0, b[1]), min(W, b[2]), min(H, b[3]))), (max(0, -b[0]), max(0, -b[1]))); c = bleed(c)
    c.resize((c.width * BIG, c.height * BIG), Image.NEAREST).save(os.path.join(OUT, name + ".png"))
    SHAPES[name] = {"w": c.width, "h": c.height, "x": b[0], "y": b[1], **{k: (JOINT[v][0] - b[0], JOINT[v][1] - b[1]) for k, v in joints.items()}}
def far(im, k=0.62):
    """the arm and the leg on the far side: the same drawing, darker"""
    a = np.array(im).astype(float); a[..., :3] *= k; return Image.fromarray(np.round(a).astype(np.uint8), "RGBA")
def plain(im):
    """the sleeve without its badge: of the far arm one sees the inner side"""
    a = np.array(im); c = a.astype(int); gold = (a[..., 3] > 0) & ((c[..., 0] - c[..., 2] > 20) | (c[..., 0] > 144)); a[gold, :3] = CLOTH; return Image.fromarray(a, "RGBA")
# ---------------------------------------------------------------- the leg: the user's two pieces are one straight leg; it is cut at the height of a real knee instead of right under the hip
leg = under(layer("05"), layer("06"))
K = disc(JOINT["knee"], 7)
thigh = under(rows(leg, 113, 172), under(under(inside(leg, K), K), disc((62, 114), 8)))
shin = under(rows(leg, 170, 221), under(inside(leg, K), K))
foot = under(layer("07"), disc(JOINT["ankle"], 6, (20, 22, 26)))        # (a dark sock, so no gap opens between shoe and trousers)
E = inside(disc(JOINT["elbow"], 7), under(layer(ARM), layer("09")))     # (the elbow filler never sticks out of his own sleeve)
arm = under(layer(ARM), under(inside(layer("09"), E), E)); fore = under(layer("09"), under(inside(layer(ARM), E), E)); hand = layer("10")
save("head", quiet(layer(HEAD), layer(STRANDS)), at="neck")
save("chest", layer(CHEST), at="chest", neck="neck", shoulder="shoulder")
save("belly", under(layer(MIDDLE), turn(layer(CHEST), "chest")), at="belly", chest="chest")
save("waist", under(layer("04"), turn(layer(MIDDLE), "belly")), at="hip", belly="belly")
for side, f in (("", lambda i: i), ("_far", far)):
    save("thigh" + side, f(thigh), at="hip", knee="knee"); save("shin" + side, f(shin), at="knee", ankle="ankle"); save("foot" + side, f(foot), at="ankle")
    save("arm" + side, f(plain(arm)) if side else arm, at="shoulder", elbow="elbow"); save("fore" + side, f(fore), at="elbow", wrist="wrist")
    save("hand" + side, far(hand, 0.8) if side else hand, at="wrist", grip="grip")
# ---------------------------------------------------------------- the handle: turned round, so that the chain lies over his knuckles; the middle of its tube is where he holds it, the opening is on top
g = ImageOps.mirror(PIC[HANDLE]); c = Image.new("RGBA", (g.width + 8, g.height + 8), (0, 0, 0, 0)); c.alpha_composite(g, (4, 4)); bleed(c).save(os.path.join(OUT, "handle.png")); SHAPES["handle"] = {"w": c.width / 2, "h": c.height / 2, "grip": (4, 11.5), "open": 9.5}
json.dump({"ground": GROUND, "joint": JOINT, "parts": SHAPES}, open(SHP, "w"), indent=0)
print(len(SHAPES), "parts,", {k: (v["w"], v["h"]) for k, v in SHAPES.items()})
