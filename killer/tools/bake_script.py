"""Makes everything the script needs that comes out of pictures: the four moments in which every weapon forms, the numbers, the ink copies of him, the drop, the black screen, and the
tables 2_shapes.lua (his parts, the weapons, his poses) and 2_effects.lua (all effect pictures).
usage: python bake_script.py <textures folder> <src folder> <Yoru's textures (blood fans and smoke, my own drawings)>"""
import json, math, multiprocessing, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2
from PIL import Image
import rig, hold, liquid, poses, draw_fx, weapons
TEX, SRC, OLD = sys.argv[1:4]; J = rig.J; HIP = J["hip"]; STAGES = (.22, .47, .74, 1.0)
def f(v): v = round(float(v), 3); return str(int(v)) if v == int(v) else repr(v)
def up(k): return (J[k][0] - HIP[0], HIP[1] - J[k][1])                                     # a joint from his hip, y up
# ------------------------------------------------------------------------------------------------ pictures
draw_fx.OUT = TEX
for n, g in draw_fx.ALL.items(): g()
E = {n: dict(m) for n, m in draw_fx.META.items()}
def weapon(n):
    R = []
    for i, q in enumerate(STAGES):
        a, o = liquid.form(n, q); im = Image.fromarray(a, "RGBA"); b = im.getbbox(); im = im.crop(b); im.save(os.path.join(TEX, "w%d%s.png" % (n, "abcd"[i]))); R.append((im.width, im.height, o[0] + b[0], o[1] + b[1]))
        assert im.width <= 512 and im.height <= 512
    return R
with multiprocessing.get_context("fork").Pool(4) as pool: WEAP = dict(zip(range(1, 10), pool.map(weapon, range(1, 10), 1)))
a, o = liquid.form("8e", 1); im = Image.fromarray(a, "RGBA"); b = im.getbbox(); im = im.crop(b); im.save(os.path.join(TEX, "w8e.png")); WEAP[8].append((im.width, im.height, o[0] + b[0], o[1] + b[1]))      # the whip, stretched out
import clip_weapons
for n in range(1, 10): im = clip_weapons.digit(n, 5); im.save(os.path.join(TEX, "n%d.png" % n)); E["n%d" % n] = dict(w=im.width, h=im.height)
def copy_of(name, p, smear, seed):
    """him as a shape of pale ink that is torn away behind him; the script gives it its colour (ink, or blue in the golden phase)"""
    W, H = 460, 300; at = (250, 270); c = Image.new("RGBA", (W, H), (0, 0, 0, 0)); hold.show(c, hold.make(p), at, 1); m = np.array(c)[..., 3] > 127; t = np.full(m.shape, -1, int); t[m] = 2; t[m & ~np.roll(m, 2, 0)] = 3; t[m & ~np.roll(m, -2, 1)] = 3; L = np.array(c)[..., :3].max(2); t[m & (L < 26)] = 1
    r = np.random.default_rng(seed)
    if smear:
        for y in range(0, H, 2):
            xs = np.nonzero(m[y])[0]
            if not len(xs): continue
            l = int(smear * (.25 + .75 * r.random() ** 2.2) * (.4 + .6 * math.sin(y * .21) ** 2)); x0 = xs.min(); a = max(0, x0 - l); t[y:y + 2, a:x0 + 2] = np.where(t[y:y + 2, a:x0 + 2] < 0, 1 if r.random() < .6 else 2, t[y:y + 2, a:x0 + 2])
            if r.random() < .30: q = x0 + int(r.integers(2, max(3, len(xs) // 2 + 3))); t[y:y + 2, x0 - 2:q] = -1                          # a tear
    o = np.zeros((H, W, 4), np.uint8); o[t >= 0, :3] = np.array([(0,) * 3, (140, 146, 160), (186, 192, 206), (255, 255, 255)], np.uint8)[t[t >= 0]]; o[t >= 0, 3] = 255; im = Image.fromarray(o, "RGBA"); b = im.getbbox(); im.crop(b).save(os.path.join(TEX, name + ".png")); E[name] = dict(w=b[2] - b[0], h=b[3] - b[1], at=(at[0] - b[0], at[1] - b[1]))
copy_of("c_run", poses.RUNIN, 74, 5); copy_of("c_stand", poses.STAND, 20, 6); copy_of("c_cut", poses.MOVES["4b"]["hit"], 74, 8)
# the drop: pale, the script makes it blood or ink
art = [".....#......", ".....##.....", "....###.....", "....###.....", "...#####....", "..##o####...", "..#oo####...", ".#ooo#####..", ".##o######..", ".#########..", "..#######...", "....###....."]
o = np.zeros((12, 12, 4), np.uint8)
for y, row in enumerate(art):
    for x, v in enumerate(row):
        if v != ".": o[y, x] = (255, 255, 255, 255) if v == "o" else ((214,) * 3 if x < 6 + (y > 6) else (150,) * 3) + (255,)
Image.fromarray(o, "RGBA").save(os.path.join(TEX, "blood.png")); E["blood"] = dict(w=12, h=12)
# the black screen: pale, brightest in the middle, no hard edge can be seen (the script makes it black or dark red)
yy, xx = np.mgrid[0:200, 0:320].astype(np.float32); d = np.hypot((xx - 159.5) / 160, (yy - 99.5) / 100); v = (255 - 70 * np.clip(d - .2, 0, 1)); v = (np.round(v / 14) * 14).clip(0, 255); o = np.dstack([v, v, v, np.full(v.shape, 255)]).astype(np.uint8); Image.fromarray(o, "RGBA").save(os.path.join(TEX, "night.png")); E["night"] = dict(w=320, h=200)
G = json.load(open(os.path.join(OLD, "gore.json"))) if os.path.exists(os.path.join(OLD, "gore.json")) else None
for n in ("gore1", "gore2", "gore3", "gore4", "smoke"): im = Image.open(os.path.join(OLD, n + ".png")).convert("RGBA"); im.save(os.path.join(TEX, n + ".png")); E[n] = dict(w=im.width, h=im.height)
E["gore1"].update(at=(31.5, 37.6), t=.055); E["gore2"].update(at=(10.3, 55.2), t=.115); E["gore3"].update(at=(5.9, 104), t=.22); E["gore4"].update(at=(5.9, 181.4), t=.4)
# ------------------------------------------------------------------------------------------------ 2_shapes.lua
L = ["-- made by tools/bake_script.py: the size of every picture of his body (in his pixels; the pictures are stored twice as big) and where its own joint is in it (from the left top corner)", "local SHAPE = {"]
for n, p in rig.P.items(): a = p.get("at", p.get("grip")); L.append("    %s = { w = %s, h = %s, at = { %s, %s }%s }," % (n, f(p["w"]), f(p["h"]), f(a[0]), f(a[1]), ", tri = { %s, %s }, edge = { %s, %s }, most = %s" % tuple(map(f, (*p["tri"], *p["edge"], p["most"]))) if "tri" in p else ""))
L += ["    -- his skeleton as he stands in the picture: the hip above the ground, and every joint from the hip (forward, up)", "    rest = { hip = %s, %s }," % (f(rig.S["ground"] - HIP[1]), ", ".join("%s = { %s, %s }" % (k, *map(f, up(k))) for k in ("belly", "chest", "neck", "shoulder", "elbow", "wrist", "grip", "leg", "knee", "ankle"))), "    toe = { 22, -10 }, heel = { -6, -10 },      -- the lowest points of his shoe, from the ankle", "    open = %s,                                  -- from his grip along the handle to its opening" % f(hold.REACH)]
L += ["}", "-- the four moments in which each weapon forms (the last one is the finished weapon): how big the picture is and where its left top corner is, from the opening of the handle (x along the weapon,", "-- y to its sharp side). reach = how far the finished weapon goes out of the handle, edge = how far its sharp side lies from the middle at its widest", "local WEAPON = {"]
for n in range(1, 10):
    s, body, pl = liquid.plan(n)[0:3] if False else (None, None, None); w = WEAP[n][-1]; L.append("    { %s, reach = %s, edge = %s }," % (", ".join("{ %s }" % ", ".join(map(f, q)) for q in WEAP[n]), f(w[0] + w[2]), f(w[1] + w[3])))
L += ["}"]
# poses: every joint as an angle, so that the script only has to go from one pose to the next
KEYS = ("drop", "lean", "look", "arm", "fore", "hand", "farm", "ffore", "fhand", "aim", "f1x", "f1p", "f1y", "f2x", "f2p", "f2y")
def angles(d, before=None, way=0):
    """before = the pose he comes from: his arms take the short way from there (way = 1: his arm swings forwards and up, -1: over his head and down in front of him)"""
    e = poses.full(d); p = hold.make(d); o = dict(drop=e["drop"], lean=e["lean"], look=e["look"], hand=e["hand"], fhand=e["fhand"], aim=e["aim"]); turn = lambda a, lo: (a - lo) % 360 + lo
    for f in ("", "f"): o[f + "arm"] = turn(p[f + "arm"], -135); o[f + "fore"] = turn(p[f + "fore"], -20)
    if before:
        for f in ("", "f"): o[f + "arm"] = turn(o[f + "arm"], before[f + "arm"] - 180)
        if way > 0: o["arm"] = turn(o["arm"], before["arm"])
        if way < 0:
            for f in ("", "f"): o[f + "arm"] = turn(o[f + "arm"], before[f + "arm"] - 360)
    o.update(f1x=e["front"][0], f1p=e["front"][1], f1y=e["front"][2], f2x=e["back"][0], f2p=e["back"][1], f2y=e["back"][2]); o["flags"] = [k for k in ("turn", "over", "behind", "away") if e.get(k)] + (["low"] if e.get("layer") == "head" else []); return o
def r1(v): v = round(float(v), 1); return "0" if v == 0 else str(int(v)) if v == int(v) else str(v)
def line(o): return "{ " + ", ".join("%s = %s" % (k, r1(o[k]) if k != "look" else f(o[k])) for k in KEYS if o[k] or k in ("arm", "aim")) + "".join(", %s = true" % k for k in o["flags"]) + " }"
L += ["-- his poses (made from tools/poses.py; what is not named is 0). drop = how far his hips sink; lean = how far he bends forward; look = how much his head stays upright; arm, fore, hand = the angles of his near", "-- upper arm (0 = it hangs, 90 = straight ahead), of the forearm against it and of the hand; farm, ffore, fhand = the far arm; aim = where the weapon points (0 = down, 90 = ahead, 180 = up, 270 = behind him);",
      "-- f1x, f1y, f1p = his near foot: how far ahead, how high, the angle of the shoe; f2... = the far one. turn = the weapon turned over, over = the far forearm in front of his chest, behind = he looks back over", "-- his shoulder, away = he turns his back to his target, low = the weapon behind his head", "local POSE = {"]
for k in ("STAND", "RUNIN", "HURT", "COIL", "HIGH"): L.append("    %s = %s," % (k.lower(), line(angles(getattr(poses, k)))))
for n in (*range(1, 10), "2b", "4b"):
    m = poses.MOVES[n]; a = {}; a["wind"] = angles(m["wind"]); a["hit"] = angles(m["hit"], a["wind"], {2: 1, 4: -1, 6: -1, "4b": 1}.get(n, 0))
    if "carry" in m: a["carry"] = angles(m["carry"], a["wind"])
    if "stay" in m: a["stay"] = angles(m["stay"], a["hit"])
    L.append("    {      -- %s%s" % (weapons.NAMES[poses.weapon(n)], ", the other move" if "b" in str(n) else "")); L += ["      %s = %s," % (k, line(a[k])) for k in ("carry", "wind", "hit", "stay") if k in a]; L.append("    },")
L += ["}", ""]; open(os.path.join(SRC, "2_shapes.lua"), "w").write("\n".join(L))
# ------------------------------------------------------------------------------------------------ 2_effects.lua
L = ["-- made by tools/bake_script.py: the size of every effect picture (one of its pixels is one of his pixels). at = the point of the picture that the script puts somewhere: the middle of the circle of a cut,", "-- the handle's end of a thrust, the floor under the flames, the floor under his hips of an ink copy of him. r = the radius of a cut, head = the angle of its bright end, long = how long a line is", "local EFFECT = {"]
for n, m in E.items(): L.append("    %s = { %s, %s%s }," % (n, f(m["w"]), f(m["h"]), "".join(", %s = %s" % (k, "{ %s }" % ", ".join(map(f, v)) if isinstance(v, (tuple, list)) else f(v)) for k, v in m.items() if k not in "wh")))
for n in range(1, 10):
    for i, w in enumerate(WEAP[n]): L.append("    w%d%s = { %s, %s }," % (n, "abcde"[i], f(w[0]), f(w[1])))
L += ["    gore_pix = 0.0034, gore_fall = 9,", "}", ""]; open(os.path.join(SRC, "2_effects.lua"), "w").write("\n".join(L)); print(len(E) + 37, "effect and weapon pictures,", len(rig.P), "parts")
