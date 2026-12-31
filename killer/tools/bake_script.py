"""Makes everything the script needs that comes out of pictures: his weapons, the words he counts with, the ghosts of him, the drop, the black screen, and the
tables 2_shapes.lua (his parts, the weapons, his poses) and 2_effects.lua (all effect pictures).
usage: python bake_script.py <textures folder> <src folder> <Yoru's textures (blood fans and smoke, my own drawings)>"""
import json, math, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2
from PIL import Image
import rig, hold, poses, draw_fx, weapons, views
from poses import angles, KEYS
TEX, SRC, OLD = sys.argv[1:4]; J = rig.J; HIP = J["hip"]
def f(v): v = round(float(v), 3); return str(int(v)) if v == int(v) else repr(v)
def up(k): return (J[k][0] - HIP[0], HIP[1] - J[k][1])                                     # a joint from his hip, y up
# ------------------------------------------------------------------------------------------------ pictures
draw_fx.OUT = TEX
for n, g in draw_fx.ALL.items(): g()
E = {n: dict(m) for n, m in draw_fx.META.items()}
WEAP = {n: [] for n in range(1, 10)}
for n, k in [(n, n) for n in range(1, 10)] + [(8, "8e")]:                                # (the whip has a second picture: stretched out)
    im, c, fine = weapons.finished(k); assert max(im.size) <= 512; im.save(os.path.join(TEX, "w%d%s.png" % (n, "e" if k == "8e" else "d"))); WEAP[n].append((im.width, im.height, c[0], c[1], fine))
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
copy_of("c_run", poses.RUN, 74, 5)
# the arms of the barrage (two of its pixels are one of his)
import jab
im, e = jab.picture(); im.save(os.path.join(TEX, "jab.png")); E["jab"] = dict(w=im.width, h=im.height, at=e)
# his motorcycle (two of its pixels are one of his; at = the point on the ground between its wheels, in a wheel: its axle)
import bike
assert (bike.SEAT, (bike.GRIP, bike.FARGRIP), bike.PEG, (bike.PLUG, bike.PLUGAIM)) == (poses.SEAT, poses.GRIPS, poses.PEG, poses.PLUG), "tools/poses.py has other numbers for the motorcycle than tools/bike.py"
E.update(bike.paint(TEX))
# the three rings of light round his weapons (two of their pixels are one of his)
import ring
E.update(ring.paint(TEX))
# his clone: his own body pictures, cast in the black liquid, its cuts and the puddle it stands in (fine = so many of its pixels are one of his)
import clone
for n, im, q in clone.pictures(TEX): im.save(os.path.join(TEX, n + ".png")); E[n] = dict(w=im.width, h=im.height, fine=q.get("fine", rig.BIG))
for n, im in clone.effects(TEX): im.save(os.path.join(TEX, n + ".png")); E[n] = dict(w=im.width, h=im.height)
for n, m in (("cutC", "cutA"), ("stabC", "thrust")): assert (E[n]["w"], E[n]["h"]) == (E[m]["w"], E[m]["h"]); E[n] = dict(E[m])
E["c_pool"]["fine"] = clone.BIG
# the liquid that runs out of him when he is hurt
draw_fx.pain(); E["pain"] = dict(draw_fx.META["pain"])
F = rig.P["chest_in"]["fine"]
# HIM FROM BEHIND, for the end of his last attack: one still picture too, without his head and the scythe. Its point is the floor under his hips as well
import back_view
c, at = back_view.picture(); assert back_view.F == F and back_view.AIM == poses.FINISH["aim"]; b = c.getbbox(); b = (b[0] // F * F, b[1] // F * F, -(-b[2] // F) * F, -(-b[3] // F) * F); c = c.crop(b); FLOOR = rig.S["ground"] - HIP[1]
# (the game takes pictures up to 512 pixels, this one is higher: so it is stored as two halves. They share one row of his pixels, so there is no gap between them; the cut lies where nothing is half see-through)
al = np.array(c)[..., 3]; cut = next(y for d in range(60) for y in (c.height // (2 * F) + d, c.height // (2 * F) - d) if np.isin(al[y * F:y * F + F], (0, 255)).all())
c.crop((0, 0, c.width, (cut + 1) * F)).save(os.path.join(TEX, "back.png")); c.crop((0, cut * F, c.width, c.height)).save(os.path.join(TEX, "back_low.png")); assert max(c.width, (cut + 1) * F, c.height - cut * F) <= 512
rig.P["back"] = dict(w=c.width / F, h=cut + 1, at=[at[0] - b[0] / F, at[1] + FLOOR - b[1] / F], fine=F)
rig.P["back_low"] = dict(w=c.width / F, h=c.height / F - cut, at=[at[0] - b[0] / F, at[1] + FLOOR - b[1] / F - cut], fine=F)
# the blood that runs out of the wound on his face, and the drop that falls from his chin
import wound
im, p, WOUND = wound.trickle(); im.save(os.path.join(TEX, "trickle.png")); rig.P["trickle"] = p
im, p = wound.drip(); im.save(os.path.join(TEX, "drip.png")); E["drip"] = p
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
# his trunk in the three other views, and his shoulder pads
for n in views.PICTURES: views.picture(n)[0].save(os.path.join(TEX, n + ".png"))
# ------------------------------------------------------------------------------------------------ 2_shapes.lua
L = ["-- made by tools/bake_script.py: the size of every picture of his body (in his pixels; the pictures are stored twice as big, or `fine` times) and where its own joint is in it (from the left top corner)", "local SHAPE = {"]
for n, p in rig.P.items(): a = p.get("at", p.get("grip")); L.append("    %s = { w = %s, h = %s, at = { %s, %s }%s }," % (n, f(p["w"]), f(p["h"]), f(a[0]), f(a[1]), ", tri = { %s, %s }, edge = { %s, %s }, most = %s" % tuple(map(f, (*p["tri"], *p["edge"], p["most"]))) if "tri" in p else ", fine = %s" % f(p["fine"]) if "fine" in p else ""))
B = back_view; L += ["    -- seen from behind: where his hand holds the handle and where his neck is (from the floor under his hips, y up), how far his head bends, where the scythe points, how wide it still looks (it lies on its flat side)", "    behind = { grip = { %s, %s }, head = { %s, %s }, nod = %s, aim = %s, flat = %s }," % tuple(map(f, (B.GRIP[0], FLOOR - B.GRIP[1], B.HEAD["at"][0], FLOOR - B.HEAD["at"][1], B.HEAD["a"], B.AIM, B.FLAT)))]
pt = lambda v: "{ %s, %s }" % (f(v[0]), f(-v[1]))
L += ["    -- where the blood runs out of the wound on his face (from the joint of his head, forward and up), and how far from there its lower end is", "    wound = { %s }," % ", ".join(map(f, (*WOUND["at"], *WOUND["tip"])))]
L += ["    -- THREE MORE VIEWS OF HIM, for his attacks: 2 = half turned to you, -2 = half turned away, -1 = from behind. His trunk is one picture then; near, far = his two shoulders, neck = where his head sits on it (from his", "    -- hips, y up). root = where his legs hang from (to the left and to the right, up), slide = so far his shoulders give way (to the side, up), pad = so far (radians) his shoulder pads turn with the arm, hide = from here on",
      "    -- they are not seen: the arm comes straight out of the corner of his jacket", "    view = { %s," % ", ".join("[%d] = { trunk = \"%s\", neck = %s, near = %s, far = %s }" % (k, v["trunk"], pt(v["neck"]), pt(v["near"]), pt(v["far"])) for k, v in rig.VIEW.items()),
      "        root = %s, slide = { %s, %s }, pad = %s, hide = 1.9 }," % (pt(rig.ROOT), f(rig.SLIDE[0]), f(rig.SLIDE[1]), f(rig.PAD))]
q = lambda p: "{ %s, %s }" % (f(p[0] - bike.SEAT[0]), f(p[1])); m = poses.middle()
L += ["    -- his motorcycle, from the point on the ground under his hips as he sits on it (y up): its own middle on the ground, its axles, how big a wheel is, the middle of the golden handle in its flank and which way that points", "    bike = { mid = %s, rear = %s, front = %s, wheel = %s, plug = { %s, %s }, aim = %s, seat = %s }," % (q((0, 0)), q(bike.REAR), q(bike.FRONT), f(bike.WHEEL), f(m[0]), f(bike.SEAT[1] - m[1]), f(bike.PLUGAIM), f(bike.SEAT[1]))]
L += ["    -- his skeleton as he stands in the picture: the hip above the ground, and every joint from the hip (forward, up)", "    rest = { hip = %s, %s }," % (f(rig.S["ground"] - HIP[1]), ", ".join("%s = { %s, %s }" % (k, *map(f, up(k))) for k in ("belly", "chest", "neck", "shoulder", "elbow", "wrist", "grip", "leg", "knee", "ankle"))), "    toe = { 22, -10 }, heel = { -6, -10 },      -- the lowest points of his shoe, from the ankle", "    open = %s,                                  -- from his grip along the handle to its opening" % f(hold.REACH), "    pocket = { %s, %s },                        -- the top of his breast pocket, from the joint of his chest" % (f(draw_fx.POCKET[0] - up("chest")[0]), f(-draw_fx.POCKET[1] - up("chest")[1]))]
L += ["}", "-- his weapons (8 has a second picture: the whip stretched out): how big the picture is, where its left top corner is, from the opening of the handle (x along the weapon,", "-- y to its sharp side), and how many of its pixels are one of his. reach = how far the finished weapon goes out of the handle, edge = how far its sharp side lies from the middle at its widest,", "-- ring = the place of the three rings of light on it: how far along it the middle one is, how far to its sharp side, how high they are there, how much closer together on a short shaft", "local WEAPON = {"]
for n in range(1, 10):
    w = WEAP[n][-1]; im = Image.open(os.path.join(TEX, "w%dd.png" % n)); L.append("    { %s, reach = %s, edge = %s, ring = { %s } }," % (", ".join("{ %s }" % ", ".join(map(f, q)) for q in WEAP[n]), f(w[0] / w[4] + w[2]), f(w[1] / w[4] + w[3]), ", ".join(map(f, ring.place(n, im, *WEAP[n][0][2:])))))
L += ["}"]
# poses: every joint as an angle, so that the script only has to go from one pose to the next
def r1(v): v = round(float(v), 1); return "0" if v == 0 else str(int(v)) if v == int(v) else str(v)
def line(o): return "{ " + ", ".join("%s = %s" % (k, r1(o[k]) if k not in ("look", "fshort", "nshort", "flat") else f(o[k])) for k in KEYS) + "".join(", %s = true" % k for k in o["flags"]) + "".join(", %s = %d" % (k, o[k]) for k in ("open", "view") if o[k]) + " }"
L += ["-- his poses (made from tools/poses.py; every one of them names all 19 numbers, so the script has nothing to fill in when it starts). drop = how far his hips sink; lean = how far he bends forward; look = how much his head stays upright; arm, fore, hand = the angles of his near", "-- upper arm (0 = it hangs, 90 = straight ahead), of the forearm against it and of the hand; farm, ffore, fhand = the far arm; aim = where the weapon points (0 = down, 90 = ahead, 180 = up, 270 = behind him);",
      "-- f1x, f1y, f1p = his near foot: how far ahead, how high, the angle of the shoe; f2... = the far one. turn = the weapon turned over, over = the far forearm in front of his chest, behind = he looks back over", "-- his shoulder, low = the weapon behind his head, open = his free hand is open (-1: the thumb on the other side), pocket = his near hand is in his pocket,", "-- view = how much his trunk is turned (see SHAPE.view), round = his chest points away from the target, swap = the weapon is in his other hand, the one behind his trunk (arm, fore, hand are always the arm with the weapon), toe, toes = his near, his far shoe points backwards, nape = he looks away from us: the back of his head is seen,", "-- fshort = his far forearm points towards us and is seen so much shorter, nshort = the same for his near one; flat = the weapon lies on its flat side and is seen so much narrower. take, pull = only his near arm counts: his hand at his breast pocket; the golden handle is out of it", "local POSE = {"]
for n, k in (("stand", "STAND"), ("idle", "IDLE"), ("run", "RUN"), ("long", "LONG"), ("short", "SHORT"), ("toss", "TOSS"), ("hurt", "PAIN"), ("take", "TAKE"), ("pull", "PULL"), ("take2", "TAKE2"), ("pull2", "PULL2"), ("coil", "COIL"), ("high", "HIGH"), ("watch", "WATCH"), ("scorch", "SCORCH"), ("rise", "RISE"), ("finish", "FINISH")): L.append("    %s = %s," % (n, line(angles(getattr(poses, k)))))
for n, d in poses.BIKE.items(): L.append("    %s = %s," % (n, line(angles(d))))                 # (on his motorcycle: driving, standing, his hand at the golden handle in its flank)
for n in (*range(1, 10), "2b", "4b"):
    a = poses.move(n)
    L.append("    {      -- %s%s" % (weapons.NAMES[poses.weapon(n)], ", the other move" if "b" in str(n) else "")); L += ["      %s = %s," % (k, line(a[k])) for k in ("carry", "wind", "hit", "stay") if k in a]; L.append("    },")
for n in poses.ROWS:                                                                     # (the moves that are rows of poses)
    a = poses.row(n); L.append("    {      -- %s, the %s move" % (weapons.NAMES[poses.weapon(n)], "third" if "c" in n else "other")); L += ["      %s = %s," % (k, line(q)) for k, q in a.items()]; L.append("    },")
for n in poses.BROWS:                                                                    # (what he does with the whip on his motorcycle)
    a = poses.row(n); L.append("    {      -- whip, on the motorcycle: %s" % n); L += ["      %s = %s," % (k, line(q)) for k, q in a.items()]; L.append("    },")
L += ["}", ""]; open(os.path.join(SRC, "2_shapes.lua"), "w").write("\n".join(L))
# ------------------------------------------------------------------------------------------------ 2_effects.lua
L = ["-- made by tools/bake_script.py: the size of every effect picture (one of its pixels is one of his pixels). at = the point of the picture that the script puts somewhere: the middle of the circle of a cut,", "-- the handle's end of a thrust, the floor under the flames, the floor under his hips of an ink copy of him. r = the radius of a cut, head = the angle of its bright end, long = how long a line is", "local EFFECT = {"]
for n, m in E.items(): L.append("    %s = { %s, %s%s }," % (n, f(m["w"]), f(m["h"]), "".join(", %s = %s" % (k, "{ %s }" % ", ".join(map(f, v)) if isinstance(v, (tuple, list)) else f(v)) for k, v in m.items() if k not in "wh")))
for n in range(1, 10):
    for i, w in enumerate(WEAP[n]): L.append("    w%d%s = { %s, %s }," % (n, "de"[i], f(w[0]), f(w[1])))
L += ["    gore_pix = 0.0034, gore_fall = 9,", "}", ""]; open(os.path.join(SRC, "2_effects.lua"), "w").write("\n".join(L)); print(len(E) + 10, "effect and weapon pictures,", len(rig.P), "parts")
