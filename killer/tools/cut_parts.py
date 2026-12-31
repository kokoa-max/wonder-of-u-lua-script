"""Cuts the killer's jointed parts out of the user's pictures (your_pictures/, numbered in the order they were sent).
Every part was found pixel for pixel in the whole pictures 12 and 13, so all of them are placed in that frame (84 x 262).
Everything is the user's own drawing; HEAD, CHEST, MIDDLE, ARM, THIGH, SHIN and FOOT say which of their versions he wears.
Only what nobody can see while he stands is added: fillers inside elbows, knees and back, so no gap opens when he bends, and
four small pieces of cloth ("knee", "elbow" and the far ones) that end in a point: the script puts them where the outer edges
of a bent leg or arm meet, so every bend has a sharp corner.
His weapon is the golden handle (picture 23), half as large as drawn so that it fits into his fist: 1 drawn pixel = 1 texture pixel.
usage: python cut_parts.py <your_pictures> <textures> <shapes.json>"""
import sys, os, glob, json
import numpy as np
from PIL import Image, ImageDraw, ImageOps
SRC, OUT, SHP = sys.argv[1:4]
os.makedirs(OUT, exist_ok=True)
W, H, BIG = 84, 262, 2
HEAD, MIRRORED, CHEST, POCKET, MIDDLE, ARM, OPEN, BACK, HANDLE = "35", "36", "25", "37", "26", "18", "38", "43", "23"      # numbers of the pictures he wears: his head, the other side of it (when he looks to the left),
# his chest, the same with the golden handle in its pocket, his middle, his arm, his open hand, his back hand (closed, seen from its inner side), the handle
OPEN_SIZE = 1.25                                    # his open hand is shown so much bigger than it was drawn (the user: "make the extra hand i sent you a little bigger")
FINE = 3                                            # his heads and the chest with the handle are drawn three times as fine as the rest
THIGH, SHIN, FOOT = "31", "32", "33"                # his redrawn leg: the thigh is 5 pixels longer than the first one, the shin 3 shorter
STRANDS = "22"                                      # the light strands in the hair of picture 24 are dark: there he has the hair of this picture (also the user's own drawing)
AT = {"01": (53, 25), "02": (47, 50), "03": (49, 80), "04": (51, 97), "05": (53, 113), "06": (52, 151), "07": (52, 220), "08": (49, 58), "09": (50, 91), "10": (53, 130)}
AT.update({"22": AT["01"], "18": AT["08"], "24": (52, 25), "25": (46, 49), "26": (48, 81)})        # 24 to 26: found pixel for pixel in the new whole picture 27
AT.update({"35": AT["24"], "36": AT["24"], "37": (47, 50)})          # found pixel for pixel on the pictures they take the place of
NEW_OTHER, NEW_BURNT = "48", "47"                  # his heads in the golden form: the burn is worse and burns, his hair is getting grey. They are worn exactly as the user drew them
AT.update({NEW_OTHER: AT["24"], NEW_BURNT: AT["24"]})     # the same size and place as the heads before them
AT["43"] = AT["10"]                                  # his back hand has the same outline as the front one, so it lies in the same place
AT.update({"31": (53, 113), "32": (52, 155), "33": (52, 221)})      # the new leg: found pixel for pixel in the whole picture 30
GROUND = 233                                        # the row under his soles
JOINT = {"neck": (62, 50), "chest": (62, 81), "belly": (62, 98), "hip": (62, 112), "leg": (62, 104), "knee": (60, 155), "ankle": (58, 222), "shoulder": (57, 65), "elbow": (57, 92), "wrist": (58, 130), "grip": (60, 138)}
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
    a, b = np.array(im), np.array(other).astype(int); c = a.astype(int); grey = lambda v: v[..., :3].max(2) - v[..., :3].min(2) <= 8; m = (a[..., 3] > 0) & (b[..., 3] > 0) & grey(c) & grey(b) & (c[..., :3].sum(2) > b[..., :3].sum(2) + 30) & (np.arange(H)[:, None] < AT["24"][1] + 10); a[m] = b[m]; return Image.fromarray(a, "RGBA")
def fine(im): return im.resize((im.width * FINE, im.height * FINE), Image.NEAREST)
def layer3(p):
    o = Image.new("RGBA", (W * FINE, H * FINE), (0, 0, 0, 0)); o.alpha_composite(PIC[p], (AT[p][0] * FINE, AT[p][1] * FINE)); a = np.array(o); a[a[..., 3] >= 250, 3] = 255; return Image.fromarray(a, "RGBA")
def dark(im, forehead=True):
    """the light strands of his new heads: dark, like in the head before them (the user's decision). Grey pixels of his hair only: skin, eye and the burn stay as they are"""
    a = np.array(im); c = a.astype(int); y0 = AT["24"][1] * FINE; row = np.arange(H * FINE)[:, None] - y0; v = c[..., :3].mean(2)
    m = (a[..., 3] > 0) & (c[..., :3].max(2) - c[..., :3].min(2) <= 14) & (v > 52) & (row < 39)
    if forehead:
      for y in range(y0 + 24, H * FINE):            # (what is light further down is hair only when it goes on from a strand above it: the skin between his hair and the burn is light too)
        m[y] &= m[y - 1] | (m[y - 3] & m[y - 2])
    k = 34 + (v - 52) * .24; a[m, 0], a[m, 1], a[m, 2] = (k[m]).round(), (k[m] + 1).round(), k[m].round(); return Image.fromarray(a, "RGBA")
SHAPES = {}
def save(name, o, pad=2, **joints):
    b = o.getbbox(); b = (b[0] - pad, b[1] - pad, b[2] + pad, b[3] + pad)
    c = Image.new("RGBA", (b[2] - b[0], b[3] - b[1]), (0, 0, 0, 0)); c.alpha_composite(o.crop((max(0, b[0]), max(0, b[1]), min(W, b[2]), min(H, b[3]))), (max(0, -b[0]), max(0, -b[1]))); c = bleed(c)
    c.resize((c.width * BIG, c.height * BIG), Image.NEAREST).save(os.path.join(OUT, name + ".png"))
    SHAPES[name] = {"w": c.width, "h": c.height, "x": b[0], "y": b[1], **{k: (JOINT[v][0] - b[0], JOINT[v][1] - b[1]) for k, v in joints.items()}}
def save3(name, o, pad=2, **joints):
    """the same for a picture that is three times as fine"""
    x0, y0, x1, y1 = o.getbbox(); b = (x0 // FINE - pad, y0 // FINE - pad, -(-x1 // FINE) + pad, -(-y1 // FINE) + pad); c = bleed(o.crop(tuple(v * FINE for v in b)), 6); c.save(os.path.join(OUT, name + ".png"))
    SHAPES[name] = {"w": b[2] - b[0], "h": b[3] - b[1], "x": b[0], "y": b[1], "fine": FINE, **{k: (JOINT[v][0] - b[0], JOINT[v][1] - b[1]) for k, v in joints.items()}}
def far(im, k=0.62):
    """the arm and the leg on the far side: the same drawing, darker"""
    a = np.array(im).astype(float); a[..., :3] *= k; return Image.fromarray(np.round(a).astype(np.uint8), "RGBA")
def plain(im):
    """the sleeve without its badge: of the far arm one sees the inner side"""
    a = np.array(im); c = a.astype(int); gold = (a[..., 3] > 0) & ((c[..., 0] - c[..., 2] > 20) | (c[..., 0] > 144)); a[gold, :3] = CLOTH; return Image.fromarray(a, "RGBA")
# ---------------------------------------------------------------- the leg, in the user's own two pieces: his knee is where they meet (picture 30 shows it). The leg hangs from a point under the jacket, so the thigh goes on up there: nobody sees that
leg = under(layer(THIGH), layer(SHIN))
K = disc(JOINT["knee"], 7)
top = disc(JOINT["leg"], 9); ImageDraw.Draw(top).rectangle((53, JOINT["leg"][1], 70, 113), fill=CLOTH + (255,))
def only(im, m, y1):
    """nothing of the round knee may show above the end of his thigh where the thigh itself is not drawn"""
    a = np.array(im); a[(np.arange(H)[:, None] < y1) & (np.array(m)[..., 3] == 0)] = 0; return Image.fromarray(a, "RGBA")
round_knee = only(under(inside(leg, K), K), layer(THIGH), JOINT["knee"][1])
thigh = under(layer(THIGH), under(round_knee, top)); shin = under(layer(SHIN), round_knee)
foot = under(layer(FOOT), disc(JOINT["ankle"], 6, (20, 22, 26)))        # (a dark sock, so no gap opens between shoe and trousers)
E = inside(disc(JOINT["elbow"], 7), under(layer(ARM), layer("09")))     # (the elbow filler never sticks out of his own sleeve)
arm = under(layer(ARM), under(inside(layer("09"), E), E)); fore = under(layer("09"), under(inside(layer(ARM), E), E)); hand = layer("10")
save3("head", dark(layer3(HEAD)), at="neck"); save3("head_m", dark(layer3(MIRRORED), False), at="neck")
for name, n in (("head2", NEW_OTHER), ("head2_m", NEW_BURNT)): save3(name, layer3(n), at="neck")
save("chest", layer(CHEST), at="chest", neck="neck", shoulder="shoulder")
save3("chest_in", under(layer3(POCKET), fine(layer(CHEST))), at="chest", neck="neck", shoulder="shoulder")     # (one column and one row of the chest are missing in the new picture: there the first one is behind it)
g = PIC[OPEN].rotate(180); c = Image.new("RGBA", (g.width + 4, g.height + 4), (0, 0, 0, 0)); c.alpha_composite(g, (2, 2)); c = bleed(c); c.resize((c.width * BIG, c.height * BIG), Image.NEAREST).save(os.path.join(OUT, "palm.png"))
k = OPEN_SIZE; SHAPES["palm"] = {"w": round(c.width * k, 2), "h": round(c.height * k, 2), "at": (round(6 * k, 2), round(3 * k, 2)), "grip": (round(7 * k, 2), round(11 * k, 2)), "fine": round(BIG / k, 4)}      # his open hand hangs down from the wrist, the thumb in front (drawn with the fingers up). It is the picture as it was sent, only shown a little bigger
save("belly", under(layer(MIDDLE), turn(layer(CHEST), "chest")), at="belly", chest="chest")
save("waist", under(layer("04"), turn(layer(MIDDLE), "belly")), at="hip", belly="belly")
for side, f in (("", lambda i: i), ("_far", far)):
    save("thigh" + side, f(thigh), at="leg", knee="knee"); save("shin" + side, f(shin), at="knee", ankle="ankle"); save("foot" + side, f(foot), at="ankle")
    save("arm" + side, f(plain(arm)) if side else arm, at="shoulder", elbow="elbow"); save("fore" + side, f(fore), at="elbow", wrist="wrist")
    save("hand" + side, layer(BACK) if side else hand, at="wrist", grip="grip")
# ---------------------------------------------------------------- HIS GRIP: of the back hand one sees the inner side, so the golden handle lies in its hollow, and the four fingers and the thumb close over it. They are the same
# pixels of the user's picture once more, as a picture of their own ("grip") that lies in front of the handle. FINGERS: row of the picture -> from which column on it is a finger or the thumb
FINGERS = {3: (11, 12), 4: (9, 13), 5: (10, 14), 6: (10, 14), **{r: (0, 14) for r in range(8, 15)}, 7: (0, 4)}
g = np.array(layer(BACK)); keep = np.zeros(g.shape[:2], bool); x, y = AT[BACK]
for r, (c0, c1) in FINGERS.items(): keep[y + r, x + c0:x + c1] = True
keep[y + 7, x + 10:x + 14] = True; g[~keep] = 0; save("grip", Image.fromarray(g, "RGBA"), at="wrist", grip="grip")
# ---------------------------------------------------------------- the sharp corners of a bent knee and elbow: triangles of his own cloth, point on top. "edge" = how far the outer edge of the upper and of the lower piece is from the joint, "far" = how far the point may go
def corner(inner):
    w, h, rim = 40, 24, 2; a = np.zeros(((h + 2 * rim) * BIG, (w + 2 * rim) * BIG, 4), np.uint8); r = rim * BIG
    for y in range(h * BIG):
        half = (y + .5) * w / (2 * h)
        for x in range(w * BIG):
            d = half - abs(x + .5 - w * BIG / 2)
            if d < 0: continue
            col = CLOTH if d < 5 else inner
            a[y + r, x + r] = (*col, 255)
    return bleed(Image.fromarray(a, "RGBA"), 6)
LIGHT, MIDTONE, BLACK = (68, 74, 74), (53, 59, 59), (2, 3, 3)
# the folds in the corner of his sleeve, from the point (first row) to the bend (last row): c = cloth, m and l = his two greys, b = black. They run towards the point, like the ones round his elbow
FOLDS = ["cc", "cccc", "ccccc", "cccmccc", "ccmmcccbc", "cbcmmccbcc", "cbccmlmccbcc", "ccbcmmlmccbccc", "ccbbcmllmmccbbcc", "cccbccmllmmcccbccc", "ccccbcmmlllmmccbbccc", "cmccbccmmllmmmcccbccc"]
def sleeve():
    """the corner with the folds painted into it, every one of them as big as one of his pixels is there"""
    im = corner(CLOTH); d = ImageDraw.Draw(im); r, z = 2 * BIG, 2 * BIG; mid = im.width / 2; tone = {"m": MIDTONE, "l": LIGHT, "b": BLACK}
    for k, row in enumerate(FOLDS):
        for i, c in enumerate(row):
            if c != "c": x = mid + (i - len(row) / 2) * z; d.rectangle((x, r + k * z, x + z - 1, r + k * z + z - 1), fill=tone[c] + (255,))
    return im
CORNER = {"knee": (corner(CLOTH), (9, 7), 14.5), "elbow": (sleeve(), (7, 7), 12.0)}
for n, (im, edge, most) in CORNER.items():
    for side in ("", "_far"): (far(im) if side else im).save(os.path.join(OUT, n + side + ".png")); SHAPES[n + side] = {"w": 44, "h": 28, "tri": (40, 24), "edge": edge, "most": most, "at": (22, 2)}
# ---------------------------------------------------------------- the handle: turned round, so that the chain lies over his knuckles; the middle of its tube is where he holds it, the opening is on top
g = ImageOps.mirror(PIC[HANDLE]); c = Image.new("RGBA", (g.width + 8, g.height + 8), (0, 0, 0, 0)); c.alpha_composite(g, (4, 4)); bleed(c).save(os.path.join(OUT, "handle.png")); SHAPES["handle"] = {"w": c.width / 2, "h": c.height / 2, "grip": (4, 11.5), "open": 9.5}
json.dump({"ground": GROUND, "joint": JOINT, "parts": SHAPES}, open(SHP, "w"), indent=0)
print(len(SHAPES), "parts,", {k: (v["w"], v["h"]) for k, v in SHAPES.items()})
