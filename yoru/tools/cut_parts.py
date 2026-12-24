"""Cuts Yoru's stand-in parts out of the user's one whole picture. (The finished pictures replace these files later: same names, same joints.)
Every part is saved BIG times as large so its pixels stay sharp. The places nobody can see in the picture (the face under the cloth, the coat
behind the hand, the pants behind the coat, the hidden half of the scabbard, the blade) are filled in plainly with the picture's own colours.
usage: python cut_parts.py <whole.png> <out dir> <shapes.lua>"""
import sys, os, math, json
import numpy as np
from PIL import Image, ImageDraw
SRC, OUT, LUA = sys.argv[1:4]
os.makedirs(OUT, exist_ok=True)
BIG = 2
im = Image.open(SRC).convert("RGBA"); P = im.load(); W, H = im.size
NAVY, PALE, SOCK, SOLE = (40, 44, 69), (214, 214, 224), (232, 232, 232), (49, 63, 47)
SKIN, SKIN2, SKIN3 = (232, 196, 178), (201, 158, 140), (150, 104, 88)
gold = lambda c: abs(c[0] - 137) < 12 and abs(c[1] - 128) < 12 and c[2] < 80
skin = lambda c: c[0] > 90 and c[0] - c[2] > 28 and c[0] > c[1] > c[2] and not gold(c)
hair = lambda c: c[:3] == (16, 12, 26) or (c[0] < 60 and c[2] < 60 and c[0] >= c[1] and c[2] - c[0] < 24)
SHAPES = {}
GROUND = 221
REST = {"knee": (102, 160), "ankle": (101.5, 211), "toe": (118, 220), "shoulder": (101, 67), "elbow": (102, 94), "grip": (105, 135), "neck": (104.5, 54)}
HIP = (104, 106)                                 # the middle of his hips in the picture; the ground is at row 221
def new(w=W, h=H): return Image.new("RGBA", (w, h), (0, 0, 0, 0))
def inside(poly):
    m = Image.new("L", (W, H), 0); ImageDraw.Draw(m).polygon(poly, fill=255); return m.load()
def take(box, test):
    o = new(); q = o.load()
    for y in range(box[1], box[3]):
        for x in range(box[0], box[2]):
            if P[x, y][3] > 0 and test(x, y, P[x, y]): q[x, y] = P[x, y][:3] + (255,)
    return o
def under(top, bottom): o = bottom.copy(); o.alpha_composite(top); return o
def fill(poly, col): o = new(); ImageDraw.Draw(o).polygon(poly, fill=col + (255,)); return o
def save(name, o, joint, pad=1, joint2=None):
    """saves the used part of the picture; joint = the point (in the whole picture) it turns about, given back in the part's own pixels"""
    b = o.getbbox(); b = (b[0] - pad, b[1] - pad, b[2] + pad, b[3] + pad)
    c = Image.new("RGBA", (b[2] - b[0], b[3] - b[1]), (0, 0, 0, 0)); c.alpha_composite(o.crop((max(0, b[0]), max(0, b[1]), min(W, b[2]), min(H, b[3]))), (max(0, -b[0]), max(0, -b[1])))
    c = bleed(c); c.resize((c.width * BIG, c.height * BIG), Image.NEAREST).save(os.path.join(OUT, name + ".png"))
    SHAPES[name] = {"w": c.width, "h": c.height, "at": (joint[0] - b[0], joint[1] - b[1])}
    if joint2: SHAPES[name]["to"] = (joint2[0] - b[0], joint2[1] - b[1])
    return c
def bleed(c, rounds=3):
    """see-through pixels next to the drawing get its colour (still see-through), so no dark rim shows when the game smooths the picture"""
    a = np.array(c).astype(float); ok = a[..., 3] > 0
    for _ in range(rounds):
        s, n = np.zeros(a.shape[:2] + (3,)), np.zeros(ok.shape)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            r, o = np.roll(a[..., :3], (dy, dx), (0, 1)), np.roll(ok, (dy, dx), (0, 1)); s += r * o[..., None]; n += o
        w = ~ok & (n > 0); a[..., :3][w] = s[w] / n[w][:, None]; ok |= w
    return Image.fromarray(np.round(a).astype(np.uint8), "RGBA")

# ---------------------------------------------------------------- the head, with a plain face in the shadow of the cloth
top = take((93, 26, 118, 56), lambda x, y, c: (y < 36 and (max(c[:3]) < 90 or x < 105)) or (hair(c) and y < 50 and x < 107) or (skin(c) and y < 56))
face = new(); fd = ImageDraw.Draw(face)
fd.polygon([(104, 33), (115, 33), (115, 40), (116, 44), (115, 45), (115, 49), (112, 53), (104, 53)], fill=SKIN2 + (255,))      # brow, nose, chin
fd.polygon([(104, 33), (109, 33), (108, 47), (104, 47)], fill=SKIN + (255,)); fd.rectangle((111, 40, 113, 40), fill=(40, 30, 38, 255)); fd.line((112, 48, 114, 48), fill=SKIN3 + (255,))
fd.rectangle((101, 52, 108, 57), fill=SKIN3 + (255,))                                                                          # the neck, down into the collar
save("head", under(top, face), (104.5, 54))
# ---------------------------------------------------------------- the cloth on his face
cloth = take((105, 34, 118, 53), lambda x, y, c: not skin(c) and not hair(c) and not (y < 36 and max(c[:3]) < 90))
q = cloth.load(); rows = [y for y in range(34, 53) if any(q[x, y][3] for x in range(105, 118))]
for y in range(rows[0], rows[-1] + 1):      # (the holes where his chin shows through the lower edge stay; single missing pixels at the left edge are closed)
    xs = [x for x in range(105, 118) if q[x, y][3]]
    for x in range(min(xs), max(xs) + 1):
        if not q[x, y][3]: q[x, y] = q[max(xs), y]
FACECLOTH = cloth
# ---------------------------------------------------------------- the body: collar to belt; the coat goes on where the arm is in front of it
body = take((88, 50, 122, 102), lambda x, y, c: not skin(c) and not (x > 117 and y < 92) and not (x > 118 and y < 94) and not (y < 53 and x < 98 and c[:3] == (16, 12, 26)) and not (x > 111 and y < 58) and not (y < 54 and x > 107 and max(c[:3]) > 60))
hips = fill([(90, 96), (117, 96), (118, 108), (91, 108)], PALE)
hips.alpha_composite(fill([(89, 97), (109, 97), (109, 112), (91, 112)], NAVY))                      # (under the belt: what the coat and the pants hang from)
save("body", under(body, hips), (104, 106), joint2=(101, 67))
# ---------------------------------------------------------------- the arm: a round tube, the lower half of the sleeve is cloth
def tube(x1, y1, x2, y2, r1, r2, col):
    o = new(); d = ImageDraw.Draw(o); a = math.atan2(y2 - y1, x2 - x1); nx, ny = -math.sin(a), math.cos(a)
    d.polygon([(x1 + nx * r1, y1 + ny * r1), (x2 + nx * r2, y2 + ny * r2), (x2 - nx * r2, y2 - ny * r2), (x1 - nx * r1, y1 - ny * r1)], fill=col + (255,))
    for x, y, r in ((x1, y1, r1), (x2, y2, r2)): d.ellipse((x - r, y - r, x + r, y + r), fill=col + (255,))
    return o
save("uarm", tube(101, 68, 102, 94, 6.6, 6.6, NAVY), (101, 67), joint2=(102, 94))
# ---------------------------------------------------------------- the hand, with the grey and white piece behind it, and a bare wrist inside the sleeve
hand = take((91, 125, 115, 146), lambda x, y, c: skin(c) or (x < 104 and y > 127 and y < 140 and c[:3] != NAVY))
wrist = new(); wd = ImageDraw.Draw(wrist); wd.rectangle((99, 98, 105, 130), fill=SKIN2 + (255,)); wd.rectangle((102, 98, 104, 130), fill=SKIN + (255,))
save("hand", under(hand, wrist), (102, 94), joint2=(105, 135))
# ---------------------------------------------------------------- the lower leg (a sock) and the foot
sock = tube(102, 164, 101.5, 212, 4.5, 3.5, SOCK)
save("shin", sock, (102, 160), joint2=(101.5, 211))
foot = take((95, 209, 122, 222), lambda x, y, c: c[:3] in (SOCK, SOLE))
ankle = new(); ImageDraw.Draw(ankle).rectangle((98, 208, 103, 214), fill=SOCK + (255,))
save("foot", under(foot, ankle), (101.5, 211), joint2=(118, 220))
# ---------------------------------------------------------------- sword and scabbard, lying flat (the blade to the right, the scabbard's tip to the right)
def rot_cut(o, a, b, back, ahead, half):
    """a picture (back + ahead) x 2 half pixels: the line a -> b runs along its middle row, a is `back` pixels from its left edge"""
    d = math.hypot(b[0] - a[0], b[1] - a[1]); ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d; q = o.load(); w, h = back + ahead, 2 * half
    c = Image.new("RGBA", (w, h), (0, 0, 0, 0)); r = c.load()
    for j in range(h):
        for i in range(w):
            votes = {}
            for sy in (.2, .5, .8):
                for sx in (.2, .5, .8):
                    u, v = i + sx - back, j + sy - half; x, y = a[0] + ux * u - uy * v, a[1] + uy * u + ux * v
                    if 0 <= x < W and 0 <= y < H: k = q[int(x), int(y)]; votes[k if k[3] else (0, 0, 0, 0)] = votes.get(k if k[3] else (0, 0, 0, 0), 0) + 1
            if votes:
                k = max(votes, key=votes.get)
                if k[3] == 0 and votes[k] < 6: k = max((t for t in votes if t[3]), key=votes.get)
                r[i, j] = k
    return c
hilt = take((117, 63, 147, 98), lambda x, y, c: c[:3] != NAVY and not (x < 119 and y < 85) and not (x < 121 and y > 93 and c[2] > 170 and c[0] > 160))
G, POM, TIP = (120.5, 93.5), (142.5, 67.5), (34.5, 166)                        # the guard, the end of the handle, the tip of the scabbard
sw = rot_cut(hilt, POM, G, 4, 40, 8); bw = 112                                 # handle to the left, blade to the right
blade = Image.new("RGBA", (sw.width + bw - 6, 16), (0, 0, 0, 0)); bd = ImageDraw.Draw(blade); x0, x1 = 36, blade.width - 1
bd.polygon([(x0, 5), (x1 - 9, 5), (x1, 8), (x1 - 3, 9), (x0, 9)], fill=(196, 203, 220, 255)); bd.line((x0, 9, x1 - 3, 9), fill=(252, 253, 255, 255)); bd.line((x0, 5, x1 - 9, 5), fill=(104, 112, 138, 255)); bd.line((x1 - 8, 5, x1, 8), fill=(104, 112, 138, 255))
for k in range(x0, x1 - 6): bd.point((k, 8 - (k * 5 // 7) % 2), fill=(236, 240, 250, 255))
blade.alpha_composite(sw, (0, 0))
def store(name, c, at, to=None):
    c = bleed(c); c.resize((c.width * BIG, c.height * BIG), Image.NEAREST).save(os.path.join(OUT, name + ".png")); SHAPES[name] = {"w": c.width, "h": c.height, "at": at}
    if to: SHAPES[name]["to"] = to
glen = math.hypot(G[0] - POM[0], G[1] - POM[1])
store("sword", blade, (4 + glen * 0.52, 8), (blade.width - 1, 8)); store("hilt", sw.crop((0, 0, 44, 16)), (4 + glen, 8), (4, 8))
SHAPES["sword"]["guard"] = (4 + glen, 8)
sheath = take((31, 126, 82, 171), lambda x, y, c: c[:3] != NAVY)
full = math.hypot(TIP[0] - G[0], TIP[1] - G[1]); sc = rot_cut(sheath, G, TIP, 2, int(full) + 4, 8); r = sc.load()
first = min(i for i in range(sc.width) if sum(1 for j in range(16) if r[i, j][3]) >= 5) + 1
ys = [j for j in range(16) if r[first + 12, j][3]]; cols = [[r[first + 1 + (k * 5) % 7, j] for j in range(16)] for k in range(sc.width)]
for i in range(1, first + 10):                                                 # the half behind the coat goes on like its upper end
    for j in range(min(ys), max(ys) + 1):
        if r[i, j][3] == 0: k = cols[i][j]; r[i, j] = k if k[3] else ((250, 250, 254, 255) if (i * 3 + j) % 5 else (214, 216, 232, 255))
for j in range(min(ys) - 1, max(ys) + 2): r[1, j] = r[2, j] = (120, 118, 160, 255)                       # its mouth
store("scabbard", sc, (2, 8), (sc.width - 5, 8))
SHAPES["_hip"] = {"handle": math.degrees(math.atan2(G[1] - POM[1], POM[0] - G[0])), "sheath": math.degrees(math.atan2(TIP[1] - G[1], G[0] - TIP[0])), "guard": (G[0] - HIP[0], HIP[1] - G[1]), "tip": (TIP[0] - HIP[0], HIP[1] - TIP[1])}
# ---------------------------------------------------------------- cloth: windows on the picture, strip by strip and link by link
def windows(name, art, top, hems, links, left, right, side, lap, hard_b=True):
    """art = the cloth as it hangs; top = the row it hangs from; hems = the last row of every strip (they can hang down to different heights);
    left(y), right(y) = its edges. Neighbours show the same pixels where they overlap, so at rest it is exactly the picture"""
    K, n, m = BIG, len(hems), links; A = np.array(bleed(art, 40)).astype(float); A = A.repeat(K, 0).repeat(K, 1); pad = 60 * K
    big = np.zeros((A.shape[0] + 2 * pad, A.shape[1] + 2 * pad, 4)); big[..., :3] = np.pad(A[..., :3], ((pad, pad), (pad, pad), (0, 0)), mode="edge"); big[pad:-pad, pad:-pad, 3] = A[..., 3]
    yy, xx = np.mgrid[0:big.shape[0], 0:big.shape[1]]; Y, X = (yy - pad + .5) / K, (xx - pad + .5) / K; fade = lambda d, reach: np.clip(reach - d, 0, 1)
    L, R = np.vectorize(left)(Y), np.vectorize(right)(Y); row = lambda i, j: top + (hems[i - 1] - top) * j / m
    wide = lambda y: (right(y) - left(y)) / n; mid = lambda i, y: left(y) + wide(y) * (i - .5); ww = wh = 0; pts = []
    for i in range(1, n + 1):                                                  # (slanted links need a wider window)
        for j in range(1, m + 1):
            y0, y1 = row(i, j - 1), row(i, j); ww = max(ww, abs(mid(i, y1) - mid(i, y0)) + max(wide(y0), wide(y1)) + 2 * side + 1); wh = max(wh, y1 - y0 + 2 * lap + (4 if hard_b else 1))
    ww, wh = int(math.ceil(ww / 2) * 2), int(math.ceil(wh / 2) * 2)
    for i in range(1, n + 1):
        xl, xr = L + (R - L) * (i - 1) / n, L + (R - L) * i / n; mk = (np.ones_like(X) if i == 1 else fade(xl - X, side)) * (np.ones_like(X) if i == n else fade(X - xr, side))
        for j in range(1, m + 1):
            y0, y1 = row(i, j - 1), row(i, j); mm = mk * fade(y0 - Y, lap) * (np.ones_like(Y) if (j == m and hard_b) else fade(Y - y1, lap)); cx, cy = (mid(i, y0) + mid(i, y1)) / 2, (y0 + y1) / 2
            px, py = round(cx * K - ww * K / 2) + pad, round(cy * K - wh * K / 2) + pad; q = big[py:py + wh * K, px:px + ww * K].copy(); q[..., 3] *= mm[py:py + wh * K, px:px + ww * K]
            Image.fromarray(np.round(q).astype(np.uint8), "RGBA").save(os.path.join(OUT, "%s_%d%d.png" % (name, i, j)))
        pts.append([(round(mid(i, row(i, j)), 2), round(row(i, j), 2)) for j in range(m + 1)])
    ys = [top + (max(hems) - top) * j / m for j in range(m + 1)]
    SHAPES[name] = {"strips": n, "links": m, "window": (ww, wh), "lap": lap, "reach": side - .5, "points": pts, "wide": [round(wide(min(y, max(hems))), 2) for y in ys]}
lerp = lambda pts: (lambda y: float(np.interp(y, [p[0] for p in pts], [p[1] for p in pts])))
# the coat from the belt down: the picture's own, whole behind the hand; its front edge carries the cord and the tassel
coat = take((64, 98, 114, 215), lambda x, y, c: c[:3] == NAVY or (x > 106 and (gold(c) or c[2] > c[0] + 60 or max(c[:3]) < 60 or min(c[:3]) > 240) and c[:3] != PALE and y >= 101 and not skin(c)))
coat = under(coat, fill([(91, 120), (108, 120), (108, 138), (106, 146), (106, 150), (91, 150)], NAVY)); q = coat.load()
for y in range(98, 158):                                                       # the cord goes on where the hand is in front of it
    if y < 148 and not q[111, y][3]: q[111, y] = (52, 56, 188, 255)
coat.alpha_composite(fill([(89, 96), (109, 96), (109, 104), (88, 104)], NAVY))
windows("coat", coat, 98, [194, 200, 206, 211.5], 5, lerp([(96, 89), (100, 88), (140, 76), (180, 64), (214, 64)]), lerp([(96, 110.5), (156, 110.5), (175, 108), (214, 107.5)]), 3, 3)
# one leg of the pants, whole; plain, as in the picture
pant = fill([(97, 98), (118, 98), (118, 122), (113, 124), (113, 206), (107, 208), (89, 208), (92, 170), (95, 140)], PALE); pant.alpha_composite(take((88, 100, 122, 211), lambda x, y, c: c[:3] == PALE and (x > 106 or y < 209)))
windows("pant", pant, 100, [208, 208], 4, lerp([(98, 97), (140, 95), (170, 92), (209, 89)]), lerp([(98, 119), (122, 119), (155, 120), (170, 121), (210, 121)]), 3, 3)
# the lower half of the sleeve
sleeve = fill([(95, 88), (108, 88), (108, 126), (107, 127), (91, 127), (90, 125)], NAVY)
windows("sleeve", sleeve, 94, [126.5, 126.5], 3, lerp([(88, 95), (127, 90)]), lerp([(88, 109), (127, 109)]), 3, 3)
windows("veil", FACECLOTH, 35, [52], 3, lerp([(34, 105.5), (53, 107)]), lerp([(34, 117.5), (53, 117.5)]), 3, 2.5)
# ---------------------------------------------------------------- the measures for the script
num = lambda v: ("%.2f" % v).rstrip("0").rstrip("."); tup = lambda t: "{ " + ", ".join(num(v) for v in t) + " }"
L = ["-- made by tools/cut_parts.py: the size of every picture and where its joints are (in picture pixels, from its left top corner)", "local SHAPE = {"]
for k, s in SHAPES.items():
    if k == "_hip": continue
    if "strips" in s:      # (its joints strip by strip, from the hip: forward, up)
        L.append("    %s = { strips = %d, links = %d, w = %d, h = %d, lap = %s, reach = %s, wide = %s, joints = {" % (k, s["strips"], s["links"], *s["window"], num(s["lap"]), num(s["reach"]), tup(s["wide"])))
        for q in s["points"]: L.append("        " + ", ".join(tup((x - HIP[0], HIP[1] - y)) for x, y in q) + ",")
        L.append("    } },")
    else: L.append("    %s = { w = %d, h = %d, at = %s%s%s }," % (k, s["w"], s["h"], tup(s["at"]), ", to = " + tup(s["to"]) if "to" in s else "", ", guard = " + tup(s["guard"]) if "guard" in s else ""))
h = SHAPES["_hip"]
L += ["    guard_at = %s,      -- the guard of the sword in the scabbard, from the hip (forward, up)" % tup(h["guard"]), "    handle_up = %s, sheath_down = %s,      -- how steep the handle and the scabbard are (degrees)" % (num(h["handle"]), num(h["sheath"])),
      "    -- his skeleton as he stands in the picture: the hip above the ground, and every joint from the hip (forward, up)",
      "    rest = { hip = %s, %s }," % (num(GROUND - HIP[1]), ", ".join("%s = %s" % (k, tup((x - HIP[0], HIP[1] - y))) for k, (x, y) in REST.items())), "}"]
open(LUA, "w").write("\n".join(L) + "\n"); json.dump(SHAPES, open(os.path.join(OUT, "shapes.json"), "w")); print("\n".join(L)); print(len(os.listdir(OUT)) - 1, "pictures")
