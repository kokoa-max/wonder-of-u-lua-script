"""Makes everything the script needs that comes out of pictures: the four moments in which every weapon forms, the words he counts with, the ghosts of him, the drop, the black screen, and the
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
import words                                                                             # he counts: Un ... Neuf, white on a black strip
def say(n, im): im.save(os.path.join(TEX, n + ".png")); E[n] = dict(w=im.width, h=im.height)
words.pictures(say)
def copy_of(name, p, smear, seed):
    """him as a pale ghost that is torn away behind him: a bright line round everything, hardly anything inside; the script gives it its colour"""
    W, H = 460, 300; at = (250, 270); c = Image.new("RGBA", (W, H), (0, 0, 0, 0)); hold.show(c, hold.make(p), at, 1); m = np.array(c)[..., 3] > 127; t = np.full(m.shape, -1, int); t[m] = 2; t[m & ~np.roll(m, 2, 0)] = 3; t[m & ~np.roll(m, -2, 1)] = 3; L = np.array(c)[..., :3].max(2); t[m & (L < 26)] = 1
    r = np.random.default_rng(seed)
    if smear:
        for y in range(0, H, 2):
            xs = np.nonzero(m[y])[0]
            if not len(xs): continue
            l = int(smear * (.25 + .75 * r.random() ** 2.2) * (.4 + .6 * math.sin(y * .21) ** 2)); x0 = xs.min(); a = max(0, x0 - l); t[y:y + 2, a:x0 + 2] = np.where(t[y:y + 2, a:x0 + 2] < 0, 1 if r.random() < .6 else 2, t[y:y + 2, a:x0 + 2])
            if r.random() < .30: q = x0 + int(r.integers(2, max(3, len(xs) // 2 + 3))); t[y:y + 2, x0 - 2:q] = -1                          # a tear
    on = np.pad(t >= 0, 1); line = (t >= 0) & ~(on[:-2, 1:-1] & on[2:, 1:-1] & on[1:-1, :-2] & on[1:-1, 2:]); o = np.zeros((H, W, 4), np.uint8); o[t >= 0, :3] = np.array([(0,) * 3, (120, 134, 168), (168, 186, 220), (255, 255, 255)], np.uint8)[t[t >= 0]]; o[t >= 0, 3] = np.array([0, 96, 74, 178], np.uint8)[t[t >= 0]]; o[line, :3] = 255; o[line, 3] = 255; im = Image.fromarray(o, "RGBA"); b = im.getbbox(); im.crop(b).save(os.path.join(TEX, name + ".png")); E[name] = dict(w=b[2] - b[0], h=b[3] - b[1], at=(at[0] - b[0], at[1] - b[1]))
copy_of("c_run", poses.RUN, 74, 5); copy_of("c_stand", poses.STAND, 20, 6)
# HIS RUN as one still picture, three times as fine like his chest with the golden handle in it; only his head stays a piece of its own (it is stretched less). Its point: the floor under his hips
draw_fx.pain(); E["pain"] = dict(draw_fx.META["pain"])
F = rig.P["chest_in"]["fine"]; W, H, AT = 210 * F, 240 * F, (115 * F, 220 * F); c = Image.new("RGBA", (W, H), (0, 0, 0, 0)); hold.show(c, hold.make(dict(poses.RUN, nohead=1)), AT, F); b = c.getbbox(); b = (b[0] // F * F, b[1] // F * F, -(-b[2] // F) * F, -(-b[3] // F) * F); c.crop(b).save(os.path.join(TEX, "run.png")); assert b[2] - b[0] <= 512 and b[3] - b[1] <= 512
rig.P["run"] = dict(w=(b[2] - b[0]) / F, h=(b[3] - b[1]) / F, at=[(AT[0] - b[0]) / F, (AT[1] - b[1]) / F], fine=F)
# HIM FROM BEHIND, for the end of his last attack: one still picture too, without his head and the scythe. Its point is the floor under his hips as well
import back_view
c, at = back_view.picture(); assert back_view.F == F and back_view.AIM == poses.FINISH["aim"]; b = c.getbbox(); b = (b[0] // F * F, b[1] // F * F, -(-b[2] // F) * F, -(-b[3] // F) * F); c = c.crop(b); FLOOR = rig.S["ground"] - HIP[1]
# (the game takes pictures up to 512 pixels, this one is higher: so it is stored as two halves. They share one row of his pixels, so there is no gap between them; the cut lies where nothing is half see-through)
al = np.array(c)[..., 3]; cut = next(y for d in range(60) for y in (c.height // (2 * F) + d, c.height // (2 * F) - d) if np.isin(al[y * F:y * F + F], (0, 255)).all())
c.crop((0, 0, c.width, (cut + 1) * F)).save(os.path.join(TEX, "back.png")); c.crop((0, cut * F, c.width, c.height)).save(os.path.join(TEX, "back_low.png")); assert max(c.width, (cut + 1) * F, c.height - cut * F) <= 512
rig.P["back"] = dict(w=c.width / F, h=cut + 1, at=[at[0] - b[0] / F, at[1] + FLOOR - b[1] / F], fine=F)
rig.P["back_low"] = dict(w=c.width / F, h=c.height / F - cut, at=[at[0] - b[0] / F, at[1] + FLOOR - b[1] / F - cut], fine=F)
# the drop: pale, the script makes it blood or ink
art = [".....#......", ".....##.....", "....###.....", "....###.....", "...#####....", "..##o####...", "..#oo####...", ".#ooo#####..", ".##o######..", ".#########..", "..#######...", "....###....."]
o = np.zeros((12, 12, 4), np.uint8)
for y, row in enumerate(art):
    for x, v in enumerate(row):
        if v != ".": o[y, x] = (255, 255, 255, 255) if v == "o" else ((214,) * 3 if x < 6 + (y > 6) else (150,) * 3) + (255,)
Image.fromarray(o, "RGBA").save(os.path.join(TEX, "blood.png")); E["blood"] = dict(w=12, h=12)
# the picture over the whole screen: evenly white (the script makes it black, dark or leaves it white)
o = np.full((200, 320, 4), 255, np.uint8); Image.fromarray(o, "RGBA").save(os.path.join(TEX, "night.png")); E["night"] = dict(w=320, h=200)
G = json.load(open(os.path.join(OLD, "gore.json"))) if os.path.exists(os.path.join(OLD, "gore.json")) else None
for n in ("gore1", "gore2", "gore3", "gore4", "smoke"): im = Image.open(os.path.join(OLD, n + ".png")).convert("RGBA"); im.save(os.path.join(TEX, n + ".png")); E[n] = dict(w=im.width, h=im.height)
E["gore1"].update(at=(31.5, 37.6), t=.055); E["gore2"].update(at=(10.3, 55.2), t=.115); E["gore3"].update(at=(5.9, 104), t=.22); E["gore4"].update(at=(5.9, 181.4), t=.4)
# ------------------------------------------------------------------------------------------------ 2_shapes.lua
L = ["-- made by tools/bake_script.py: the size of every picture of his body (in his pixels; the pictures are stored twice as big, or `fine` times) and where its own joint is in it (from the left top corner)", "local SHAPE = {"]
for n, p in rig.P.items(): a = p.get("at", p.get("grip")); L.append("    %s = { w = %s, h = %s, at = { %s, %s }%s }," % (n, f(p["w"]), f(p["h"]), f(a[0]), f(a[1]), ", tri = { %s, %s }, edge = { %s, %s }, most = %s" % tuple(map(f, (*p["tri"], *p["edge"], p["most"]))) if "tri" in p else ", fine = %d" % p["fine"] if "fine" in p else ""))
B = back_view; L += ["    -- seen from behind: where his hand holds the handle and where his neck is (from the floor under his hips, y up), how far his head bends, where the scythe points, how wide it still looks (it lies on its flat side)", "    behind = { grip = { %s, %s }, head = { %s, %s }, nod = %s, aim = %s, flat = %s }," % tuple(map(f, (B.GRIP[0], FLOOR - B.GRIP[1], B.HEAD["at"][0], FLOOR - B.HEAD["at"][1], B.HEAD["a"], B.AIM, B.FLAT)))]
L += ["    -- his skeleton as he stands in the picture: the hip above the ground, and every joint from the hip (forward, up)", "    rest = { hip = %s, %s }," % (f(rig.S["ground"] - HIP[1]), ", ".join("%s = { %s, %s }" % (k, *map(f, up(k))) for k in ("belly", "chest", "neck", "shoulder", "elbow", "wrist", "grip", "leg", "knee", "ankle"))), "    toe = { 22, -10 }, heel = { -6, -10 },      -- the lowest points of his shoe, from the ankle", "    open = %s,                                  -- from his grip along the handle to its opening" % f(hold.REACH), "    pocket = { %s, %s },                        -- the top of his breast pocket, from the joint of his chest" % (f(draw_fx.POCKET[0] - up("chest")[0]), f(-draw_fx.POCKET[1] - up("chest")[1]))]
L += ["}", "-- the four moments in which each weapon forms (the last one is the finished weapon): how big the picture is and where its left top corner is, from the opening of the handle (x along the weapon,", "-- y to its sharp side). reach = how far the finished weapon goes out of the handle, edge = how far its sharp side lies from the middle at its widest", "local WEAPON = {"]
for n in range(1, 10):
    s, body, pl = liquid.plan(n)[0:3] if False else (None, None, None); w = WEAP[n][-1]; L.append("    { %s, reach = %s, edge = %s }," % (", ".join("{ %s }" % ", ".join(map(f, q)) for q in WEAP[n]), f(w[0] + w[2]), f(w[1] + w[3])))
L += ["}"]
# poses: every joint as an angle, so that the script only has to go from one pose to the next
KEYS = ("drop", "lean", "look", "arm", "fore", "hand", "farm", "ffore", "fhand", "aim", "f1x", "f1p", "f1y", "f2x", "f2p", "f2y", "fshort", "nshort")
def angles(d, before=None, way=0):
    """before = the pose he comes from: his arms take the short way from there (way = 1: his arm swings forwards and up, -1: over his head and down in front of him)"""
    e = poses.full(d); p = {**rig.ZERO, **hold.make(d)}; lo = -100 if "farm" in d else -20; o = dict(drop=e["drop"], lean=e["lean"], look=e["look"], hand=e["hand"], fhand=e["fhand"], aim=e["aim"]); turn = lambda a, lo: (a - lo) % 360 + lo
    for f in ("", "f"): o[f + "arm"] = turn(p[f + "arm"], -135); o[f + "fore"] = turn(p[f + "fore"], lo if f else -20)
    o["fhand"] = p["fhand"]; o["hand"] = p["hand"] if "narm" in d else o["hand"]; o["fshort"] = p.get("fshort", 0); o["nshort"] = p.get("nshort", 0)
    if before:
        for f in ("", "f"): o[f + "arm"] = turn(o[f + "arm"], before[f + "arm"] - 180)
        if way > 0: o["arm"] = turn(o["arm"], before["arm"])
        if way < 0:
            for f in ("", "f"): o[f + "arm"] = turn(o[f + "arm"], before[f + "arm"] - 360)
    o.update(f1x=e["front"][0], f1p=e["front"][1], f1y=e["front"][2], f2x=e["back"][0], f2p=e["back"][1], f2y=e["back"][2]); o["flags"] = [k for k in ("turn", "over", "behind", "away", "pocket") if e.get(k)] + (["low"] if e.get("layer") == "head" else [])
    o["open"] = hold.free(d); return o
def r1(v): v = round(float(v), 1); return "0" if v == 0 else str(int(v)) if v == int(v) else str(v)
def line(o): return "{ " + ", ".join("%s = %s" % (k, r1(o[k]) if k not in ("look", "fshort", "nshort") else f(o[k])) for k in KEYS if o[k] or k in ("arm", "aim")) + "".join(", %s = true" % k for k in o["flags"]) + (", open = %d" % o["open"] if o["open"] else "") + " }"
L += ["-- his poses (made from tools/poses.py; what is not named is 0). drop = how far his hips sink; lean = how far he bends forward; look = how much his head stays upright; arm, fore, hand = the angles of his near", "-- upper arm (0 = it hangs, 90 = straight ahead), of the forearm against it and of the hand; farm, ffore, fhand = the far arm; aim = where the weapon points (0 = down, 90 = ahead, 180 = up, 270 = behind him);",
      "-- f1x, f1y, f1p = his near foot: how far ahead, how high, the angle of the shoe; f2... = the far one. turn = the weapon turned over, over = the far forearm in front of his chest, behind = he looks back over", "-- his shoulder, away = he turns his back to his target, low = the weapon behind his head, open = his free hand is open (-1: the thumb on the other side), pocket = his near hand is in his pocket,", "-- fshort = his far forearm points towards us and is seen so much shorter, nshort = the same for his near one. take, pull = only his near arm counts: his hand at his breast pocket; the golden handle is out of it", "local POSE = {"]
for n, k in (("stand", "STAND"), ("idle", "IDLE"), ("run", "RUN"), ("hurt", "PAIN"), ("take", "TAKE"), ("pull", "PULL"), ("coil", "COIL"), ("high", "HIGH"), ("hop", "HOP"), ("watch", "WATCH"), ("scorch", "SCORCH"), ("rise", "RISE"), ("finish", "FINISH")): L.append("    %s = %s," % (n, line(angles(getattr(poses, k)))))
for n in (*range(1, 10), "2b", "4b"):
    m = poses.MOVES[n]; a = {}; a["wind"] = angles(m["wind"]); a["hit"] = angles(m["hit"], a["wind"], {2: 1, 4: -1, 6: -1, "2b": -1, "4b": 1}.get(n, 0))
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
