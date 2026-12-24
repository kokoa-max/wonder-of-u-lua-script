"""Cuts Yoru's jointed parts and cloth strips out of the user's finished pictures (your_pictures/final/, numbered in the order they were sent).
Everything is placed in the frame of picture 21 (all assembled), where every part was found pixel for pixel. Every part is saved BIG times as large so its
pixels stay sharp. Only what nobody can see in the pictures is added: the neck under the collar, round elbows and knees, and the blade
(drawn along the scabbard's own curve). usage: python cut_final.py <pictures dir> <out dir> <shapes.lua>"""
import sys, os, math, json, glob
import numpy as np
from PIL import Image, ImageDraw
SRC, OUT, LUA = sys.argv[1:4]
os.makedirs(OUT, exist_ok=True)
for f in glob.glob(os.path.join(OUT, "*.png")): os.remove(f)
BIG, W, H = 2, 160, 270
CHG, ART = "/home/user/yoru/your_changes/", "/home/user/yoru/sheets/art/"       # parts the user drew again on the sheets (see sheets.py), and every whole cloth for the sheets
PIC = {os.path.basename(f)[:2]: Image.open(f).convert("RGBA") for f in glob.glob(os.path.join(SRC, "*.png"))}
AT = {"15": (40, 24), "16": (56, 30), "01": (56, 30), "02": (53, 66), "03": (30, 92), "04": (46, 104), "05": (61, 108), "06": (61, 168), "07": (67, 233), "08": (52, 67),
      "09": (50, 107), "10": (75, 140), "11": (75, 140), "13": (-5, 68), "20": (6, 14), "22": (49, 95), "23": (48, 86), "24": (61, 37)}
GROUND = 245                                    # the row under his soles
HIP = (79, 115)
JOINT = {"knee": (78.5, 168), "ankle": (76.5, 233), "toe": (93, 244), "shoulder": (77, 79), "elbow": (77, 109), "grip": (82, 149), "neck": (80, 67)}
def new(w=W, h=H): return Image.new("RGBA", (w, h), (0, 0, 0, 0))
def layer(p):
    o = new(); im = PIC[p]; x, y = AT[p]; o.alpha_composite(im.crop((max(0, -x), max(0, -y), im.width, im.height)), (max(0, x), max(0, y))); return o
def under(top, bottom): o = bottom.copy(); o.alpha_composite(top); return o
def disc(c, r, col): o = new(); ImageDraw.Draw(o).ellipse((c[0] - r, c[1] - r, c[0] + r - 1, c[1] + r - 1), fill=col + (255,)); return o
def poly(p, col): o = new(); ImageDraw.Draw(o).polygon(p, fill=col + (255,)); return o
def keep(im, test):
    o = im.copy(); q = o.load()
    for y in range(H):
        for x in range(W):
            if q[x, y][3] and not test(x, y): q[x, y] = (0, 0, 0, 0)
    return o
def mask(im): return np.array(im)[..., 3] > 0
def bleed(c, rounds=3):
    """see-through pixels next to the drawing get its colour (still see-through), so no dark rim shows when the game smooths the picture"""
    a = np.array(c).astype(float); ok = a[..., 3] > 0
    for _ in range(rounds):
        s, n = np.zeros(a.shape[:2] + (3,)), np.zeros(ok.shape)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            r, o = np.roll(a[..., :3], (dy, dx), (0, 1)), np.roll(ok, (dy, dx), (0, 1)); s += r * o[..., None]; n += o
        w = ~ok & (n > 0); a[..., :3][w] = s[w] / n[w][:, None]; ok |= w
    return Image.fromarray(np.round(a).astype(np.uint8), "RGBA")
SHAPES = {}
ROOM = 8                                        # free room round every body part on the sheets (in his pixels)
def changed(name, w, h, room):
    """the user's own new drawing of a part, when there is one, and how far the old corner lies inside it. On the sheets every part has free
    room around it: when nothing was drawn there it is cut off again, so the part keeps its size"""
    f = CHG + name + ".png"
    if not os.path.exists(f): return None, 0
    im = Image.open(f).convert("RGBA"); b = im.getbbox() or (room, room, room, room)
    if im.size != (w + 2 * room, h + 2 * room): print("NOT USED, wrong size:", name, im.size, "instead of", (w + 2 * room, h + 2 * room)); return None, 0
    inside = b[0] >= room and b[1] >= room and b[2] <= room + w and b[3] <= room + h
    print("your picture is used:", name, "" if inside else "(it is bigger than the old one)")
    return (im.crop((room, room, room + w, room + h)), 0) if inside else (im, room)
def art(name, im, pad=12):
    """a whole cloth with free room round it: kept for the sheets; when the user drew it again, the new one takes its place"""
    b = im.getbbox(); b = (max(0, b[0] - pad), max(0, b[1] - pad), min(W, b[2] + pad), min(H, b[3] + pad)); q, _ = changed(name, b[2] - b[0], b[3] - b[1], 0)
    if q is not None: im = new(); im.paste(q, b[:2])
    os.makedirs(ART, exist_ok=True); im.crop(b).save(ART + name + ".png"); return im
def save(name, o, pad=1, flip=False, **joints):
    """saves the used part of the picture; joints = points (in the frame of picture 21) that are given back in the part's own pixels"""
    b = o.getbbox(); b = (b[0] - pad, b[1] - pad, b[2] + pad, b[3] + pad)
    c = Image.new("RGBA", (b[2] - b[0], b[3] - b[1]), (0, 0, 0, 0)); c.alpha_composite(o.crop((max(0, b[0]), max(0, b[1]), min(W, b[2]), min(H, b[3]))), (max(0, -b[0]), max(0, -b[1])))
    c = bleed(c)
    if flip: c = c.transpose(Image.FLIP_LEFT_RIGHT)
    joints = {k: ((c.width - (v[0] - b[0])) if flip else v[0] - b[0], v[1] - b[1]) for k, v in joints.items()}
    q, m = changed(name, c.width, c.height, ROOM)
    if q is not None: c = bleed(q)
    c.resize((c.width * BIG, c.height * BIG), Image.NEAREST).save(os.path.join(OUT, name + ".png"))
    SHAPES[name] = {"w": c.width, "h": c.height, **{k: (v[0] + m, v[1] + m) for k, v in joints.items()}}
# ---------------------------------------------------------------- the head without the cloth; the black collar goes on under the robe
save("head", under(layer("15"), poly([(72, 62), (84, 62), (86, 74), (74, 74)], (17, 13, 20))), at=JOINT["neck"])
# (his bloodied head without the cloth, for the second phase; eye = the middle of the light in it)
save("headB", under(layer("24"), poly([(72, 62), (84, 62), (86, 74), (74, 74)], (17, 13, 20))), at=JOINT["neck"], eye=(87.6, 56.9))
# ---------------------------------------------------------------- the body: picture 20 from the collar to the belt, without the head and without the hanging part of the cord
CORD_TOP = 92
b20 = layer("20"); hd, c02 = mask(layer("01")), mask(layer("02")); q = b20.load(); w4 = layer("04").load()
for y in range(H):
    for x in range(W):
        if not q[x, y][3]: continue
        if hd[y, x] or y >= 114: q[x, y] = (0, 0, 0, 0)
        elif c02[y, x] and y > CORD_TOP:            # (behind the cord: the white cloth and its flower, or the robe beside it)
            k = 1
            while k < 5 and (c02[y, x - k] or not q[x - k, y][3]): k += 1
            q[x, y] = w4[x, y] if w4[x, y][3] else (q[x - k, y] if k < 5 else (0, 0, 0, 0))
b20 = keep(b20, lambda x, y: y < 113 or (y < 114 and x > 68))
save("body", b20, at=HIP, to=JOINT["shoulder"])
# ---------------------------------------------------------------- the legs
save("thigh", layer("05"), at=HIP, to=JOINT["knee"])
# (the upper leg's end lies in a notch of the lower leg: behind it the notch is filled, so a bent knee has no hole)
low = layer("06"); m = mask(low); fill = disc(JOINT["knee"], 8, (8, 8, 9)); d = ImageDraw.Draw(fill)
for y in range(168, 192):
    xs = np.nonzero(m[y])[0]
    if len(xs): d.line((int(xs.min()), y, 83, y), fill=(8, 8, 9, 255))
save("shin", under(low, fill), at=JOINT["knee"], to=JOINT["ankle"])
save("foot", under(layer("07"), poly([(70, 227), (79, 227), (79, 236), (70, 236)], (206, 212, 210))), at=JOINT["ankle"], to=JOINT["toe"])
# ---------------------------------------------------------------- the arms: the forearm of picture 22, on the hand as in picture 23; the sleeve's cloth goes round the elbow
save("uarm", layer("08"), at=JOINT["shoulder"], to=JOINT["elbow"])
E, G = JOINT["elbow"], JOINT["grip"]
def elbow():
    """A ROUND ELBOW, seen only when the arm is bent: cloth like the end of the upper arm, and the beginning of the forearm covered with the sleeve's cloth"""
    o, up, sl = new(), layer("08").load(), layer("09").load(); q = o.load()
    def dark(c): return c[3] > 0 and c[0] + c[1] + c[2] < 190
    for y in range(int(E[1]) - 13, int(E[1]) + 19):
        for x in range(int(E[0]) - 14, int(E[0]) + 15):
            dx, dy = x + 0.5 - E[0], y + 0.5 - E[1]
            if dx * dx + dy * dy > 11.2 ** 2 and not (0 <= dy < 16 and abs(dx - 0.05 * dy) <= 10.2 - 0.10 * dy): continue
            c = None
            for k in range(0, 24):                  # the cloth of the upper arm (below the elbow: mirrored), a little further inside where that has no dark cloth
                xx = int(round(x + (k if dx < 0 else -k))); yy = y if dy <= 0 else int(2 * E[1] - y - 1)
                if 0 <= xx < W and dark(up[xx, yy]): c = up[xx, yy]; break
            if dy > 7 and sl[x, y][3] > 0: c = sl[x, y]
            if c: q[x, y] = c[:3] + (255,)
    return o
fore = under(elbow(), layer("22"))
save("fore", fore, at=E, to=G)
save("hand", layer("10"), at=G)
arm = mask(layer("22")); save("handC", keep(layer("23"), lambda x, y: not arm[y, x]), at=G)       # (the bare wrist: the hand as it is in picture 23)
save("handB", under(fore, layer("11")), at=E, to=G)      # (only for the sprite sheets)
save("fistB", layer("11"), at=G)        # the far hand by itself, so that its wrist can bend; its forearm is the picture "fore" again
# ---------------------------------------------------------------- the sword in its scabbard: the handle with its guard, the scabbard, and a blade along the scabbard's curve
S13 = layer("13"); a = np.array(S13); ys, xs = np.nonzero(a[..., 3] > 0)
GUARD, POMMEL, TIP = (98.6, 103.2), (116.2, 82.3), (9.6, 178.6)
hx, hy = POMMEL[0] - GUARD[0], POMMEL[1] - GUARD[1]; hn = math.hypot(hx, hy); hx, hy = hx / hn, hy / hn
def is_hilt(x, y):          # everything from the guard on, with the white band that hangs from it
    s = (x + .5 - GUARD[0]) * hx + (y + .5 - GUARD[1]) * hy
    return s > -2.6 or (x >= 98 and y >= 100)
hilt = keep(S13, is_hilt); scab = keep(S13, lambda x, y: not is_hilt(x, y))
sx, sy = TIP[0] - GUARD[0], TIP[1] - GUARD[1]; sn = math.hypot(sx, sy); sx, sy = sx / sn, sy / sn; nx, ny = -sy, sx           # n = to the right of the way down the scabbard
P = [((x + .5 - GUARD[0]) * sx + (y + .5 - GUARD[1]) * sy, (x + .5 - GUARD[0]) * nx + (y + .5 - GUARD[1]) * ny) for y, x in zip(*np.nonzero(mask(scab)))]
fit = np.polyfit([p[0] for p in P], [p[1] for p in P], 3)                                                                     # the middle line of the scabbard
save("scabbard", scab, at=GUARD, to=TIP)
blade = new(); q = blade.load(); LEN = sn - 5
c0 = float(np.polyval(fit, 0))
bow = [(s, float(np.polyval(fit, s)) - c0 * max(0, 1 - s / 30)) for s in np.arange(-1, LEN + .01, .25)]
edge_side = 1 if np.mean([b[1] for b in bow[100:-100]]) > 0 else -1                                                            # the edge is on the outside of the curve
for y in range(H):
    for x in range(W):
        rx, ry = x + .5 - GUARD[0], y + .5 - GUARD[1]; s, t = rx * sx + ry * sy, rx * nx + ry * ny
        if not -1 <= s <= LEN: continue
        m = float(np.interp(s, [b[0] for b in bow], [b[1] for b in bow])); d = (t - m) * edge_side                              # d > 0: towards the edge
        k = max(0, 1 - (s - (LEN - 9)) / 9) if s > LEN - 9 else 1; lo, hi = -2.4, -2.4 + 4.9 * (k ** .6)                         # (the point runs out along the back)
        if not lo <= d <= hi: continue
        u = (d - lo) / 4.9
        wave = .60 + .10 * math.sin(s * .55) + .05 * math.sin(s * 1.7)
        col = (86, 96, 138) if u < .20 else (168, 178, 210) if u < .42 else (206, 214, 236) if u < wave else (250, 252, 255)
        if s < 3: col = (150, 128, 70)                                                                                        # (the little gold collar at the guard)
        q[x, y] = col + (255,)
sb = mask(scab); bl = mask(blade); print("blade pixels that would show beside the scabbard:", int((bl & ~sb & ~mask(hilt)).sum()), [(int(x), int(y)) for y, x in zip(*np.nonzero(bl & ~sb & ~mask(hilt)))][:12])
save("sword", under(hilt, blade), flip=True, at=GUARD, pommel=POMMEL, to=(GUARD[0] + sx * LEN, GUARD[1] + sy * LEN))
# ---------------------------------------------------------------- cloth: windows on the picture, strip by strip and link by link
def windows(name, art, top, links, hems, left, right, side=3, lap=3, hard_b=True, soft=True):
    """art = the cloth as it hangs; top = the row it hangs from; hems = the last row of every strip; left(y), right(y) = its edges.
    Neighbours show the same pixels where they overlap, so at rest it is exactly the picture"""
    K, n, m = BIG, len(hems), links; A = np.array(bleed(art, 40)).astype(float); A = A.repeat(K, 0).repeat(K, 1); pad = 60 * K
    big = np.zeros((A.shape[0] + 2 * pad, A.shape[1] + 2 * pad, 4)); big[..., :3] = np.pad(A[..., :3], ((pad, pad), (pad, pad), (0, 0)), mode="edge"); big[pad:-pad, pad:-pad, 3] = A[..., 3]
    yy, xx = np.mgrid[0:big.shape[0], 0:big.shape[1]]; Y, X = (yy - pad + .5) / K, (xx - pad + .5) / K; fade = (lambda d, reach: np.clip(reach - d, 0, 1)) if soft else (lambda d, reach: (d < reach).astype(float))
    L, R = np.vectorize(left)(Y), np.vectorize(right)(Y); row = lambda i, j: top + (hems[i - 1] - top) * j / m
    wide = lambda y: (right(y) - left(y)) / n; mid = lambda i, y: left(y) + wide(y) * (i - .5); ww = wh = 0; pts = []
    for i in range(1, n + 1):
        for j in range(1, m + 1):
            y0, y1 = row(i, j - 1), row(i, j); ww = max(ww, abs(mid(i, y1) - mid(i, y0)) + max(wide(y0), wide(y1)) + 2 * side + 1); wh = max(wh, y1 - y0 + 2 * lap + 1)
    if hard_b:                                  # (the last link of a strip shows everything that hangs further down there)
        al = big[pad:-pad, pad:-pad, 3] > 0; Yin, Xin, Lin, Rin = (v[pad:-pad, pad:-pad] for v in (Y, X, L, R))
        for i in range(1, n + 1):
            s = al & (Xin >= Lin + (Rin - Lin) * (i - 1) / n - side) & (Xin <= Lin + (Rin - Lin) * i / n + side); low = Yin[s].max(); y0, y1 = row(i, m - 1), row(i, m); wh = max(wh, 2 * max(low - (y0 + y1) / 2 + 1, (y1 - y0) / 2 + lap))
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
    return pts
line = lambda pts: (lambda y: float(np.interp(y, [p[0] for p in pts], [p[1] for p in pts])))
def edges(im, rows, r=2):
    m = mask(im); L, R = [], []
    for y in rows:
        a = [np.nonzero(m[k])[0] for k in range(max(0, y - r), min(H, y + r + 1)) if m[k].any()]
        L.append((y, float(np.median([v.min() for v in a])))); R.append((y, float(np.median([v.max() + 1 for v in a]))))
    return line(L), line(R)
def solid(name):
    """how far each picture of a cloth is really solid, from its middle line to its back and to its front side (its outline is not straight)"""
    s = SHAPES[name]; ww, wh = s["window"]; out = []
    for i in range(1, s["strips"] + 1):
        for j in range(1, s["links"] + 1):
            a = np.array(Image.open(os.path.join(OUT, "%s_%d%d.png" % (name, i, j))).convert("RGBA"))[..., 3] > 128; k = a.shape[1] / ww
            (x0, y0), (x1, y1) = s["points"][i - 1][j - 1], s["points"][i - 1][j]; L, R = [], []
            for r in range(a.shape[0]):
                y = (y0 + y1) / 2 + (r + .5) / k - wh / 2; xs = np.nonzero(a[r])[0]
                if y0 <= y <= y1 and len(xs): m = (x0 + x1) / 2 - x0 - (x1 - x0) * (y - y0) / (y1 - y0) - ww / 2; L.append(-m - xs.min() / k); R.append(m + (xs.max() + 1) / k)
            out += [float(np.percentile(L, 30)), float(np.percentile(R, 30))]
    s["solid"] = out
PTS = {}
robe = art("robe", keep(layer("03"), lambda x, y: y >= 102)); l, r = edges(robe, [108, 125, 145, 165, 185, 204]); PTS["robe"] = windows("robe", robe, 107, 5, [205, 212, 219, 225], l, r)
def back_edge(im, pts):
    """the back edge of the white cloth lies under the blue robe in the picture: there (and only there) its steps are evened out, so that it
    has no teeth when it is stretched round a leg"""
    q = im.load(); f = lambda y: float(np.interp(y, [p[0] for p in pts], [p[1] for p in pts]))
    for y in range(pts[0][0], pts[-1][0] + 1):
        xs = [x for x in range(W) if q[x, y][3] > 60]
        if not xs: continue
        e, want = xs[0], int(round(f(y)))
        for x in range(want, e): q[x, y] = q[min(W - 1, 2 * e - x), y][:3] + (255,)
        for x in range(e, want): q[x, y] = (0, 0, 0, 0)
    return im
skirt = art("skirt", back_edge(keep(layer("04"), lambda x, y: y >= 113), [(116, 68), (130, 66.5), (150, 62.5), (170, 57.5), (186, 54), (199, 54), (212, 59)])); l, r = edges(skirt, [115, 130, 150, 170, 190, 205, 222, 230]); PTS["skirt"] = windows("skirt", skirt, 112, 5, [229, 231, 232, 231], line([(112, 68), (130, 67), (150, 63), (170, 58), (190, 54.5), (198, 54.5), (212, 58.5), (231, 59.5)]), r); solid("skirt")
sleeve = art("sleeve", layer("09")); l, r = edges(sleeve, [109, 120, 130, 140]); PTS["sleeve"] = windows("sleeve", sleeve, 108, 3, [151, 152], l, line([(108, 84), (120, 87), (130, 88), (142, 86), (156, 82)]))
PTS["sleeveB"] = windows("sleeveB", sleeve, 108, 2, [153], l, line([(108, 84), (120, 87), (130, 88), (142, 86), (156, 82)]))
PTS["veil"] = windows("veil", art("veil", layer("16")), 48, 3, [67], line([(48, 81), (67, 81)]), line([(48, 93), (67, 93)]), lap=.25, soft=False)
cord = art("cord", keep(layer("02"), lambda x, y: y > CORD_TOP)); cx = [float(np.nonzero(mask(cord)[y])[0].mean() + .5) for y in range(CORD_TOP + 1, 169)]
PTS["cord"] = windows("cord", cord, CORD_TOP + 1, 3, [169], line([(CORD_TOP + 1, np.mean(cx[:6]) - 2), (169, np.mean(cx[-8:]) - 2)]), line([(CORD_TOP + 1, np.mean(cx[:6]) + 2), (169, np.mean(cx[-8:]) + 2)]), lap=1.5, soft=False)
# ---------------------------------------------------------------- the measures for the script
num = lambda v: ("%.2f" % v).rstrip("0").rstrip(".") if abs(v) > .004 else "0"; tup = lambda t: "{ " + ", ".join(num(v) for v in t) + " }"; rel = lambda p: (p[0] - HIP[0], HIP[1] - p[1])
L = ["-- made by tools/cut_final.py from the finished pictures: the size of every picture and where its joints are (in picture pixels, from its left top corner)", "local SHAPE = {"]
for k, s in SHAPES.items():
    if "strips" in s:      # (its joints strip by strip, from the hip: forward, up)
        L.append("    %s = { strips = %d, links = %d, w = %d, h = %d, lap = %s, reach = %s, wide = %s, joints = {" % (k, s["strips"], s["links"], *s["window"], num(s["lap"]), num(s["reach"]), tup(s["wide"])))
        if "solid" in s: L[-1] = L[-1].replace("joints = {", "solid = %s, joints = {" % tup(s["solid"]))
        for q in s["points"]: L.append("        " + ", ".join(tup(rel(p)) for p in q) + ",")
        L.append("    } },")
    else: L.append("    %s = { w = %d, h = %d, %s }," % (k, s["w"], s["h"], ", ".join("%s = %s" % (n, tup(v)) for n, v in s.items() if n not in "wh")))
L += ["    guard_at = %s,      -- the guard of the sword in the scabbard, from the hip (forward, up)" % tup(rel(GUARD)),
      "    -- his skeleton as he stands in the picture: the hip above the ground, and every joint from the hip (forward, up)",
      "    rest = { hip = %s, %s }," % (num(GROUND - HIP[1]), ", ".join("%s = %s" % (k, tup(rel(v))) for k, v in JOINT.items())), "}"]
open(LUA, "w").write("\n".join(L) + "\n"); json.dump({**SHAPES, "_frame": {"hip": HIP, "ground": GROUND, "w": W, "h": H}}, open(os.path.join(OUT, "shapes.json"), "w")); print("\n".join(L)); print(len(glob.glob(os.path.join(OUT, "*.png"))), "pictures")
