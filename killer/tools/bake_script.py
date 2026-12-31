"""Makes everything the script needs that comes out of pictures: his weapons, the words he counts with, the ghosts of him, the drop, the black screen, and the
tables 2_shapes.lua (his parts, the weapons, his poses) and 2_effects.lua (all effect pictures).
usage: python bake_script.py <textures folder> <src folder> <Yoru's textures (blood fans and smoke, my own drawings)>"""
import json, math, multiprocessing, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2
from PIL import Image
import rig, hold, poses, draw_fx, weapons, views
from poses import angles, KEYS
TEX, SRC, OLD = sys.argv[1:4]; J = rig.J; HIP = J["hip"]
def f(v): v = round(float(v), 3); return str(int(v)) if v == int(v) else repr(v)
def up(k): return (J[k][0] - HIP[0], HIP[1] - J[k][1])                                     # a joint from his hip, y up
# ------------------------------------------------------------------------------------------------ pictures
# every line of JOBS is a piece of work that needs nothing from the others, so four of them are drawn at the same time. Each one hands back what it has drawn: the name of a picture and its numbers
draw_fx.OUT = TEX
import words, jab, bike, ring
assert (bike.SEAT, (bike.GRIP, bike.FARGRIP), bike.PEG, (bike.PLUG, bike.PLUGAIM)) == (poses.SEAT, poses.GRIPS, poses.PEG, poses.PLUG), "tools/poses.py has other numbers for the motorcycle than tools/bike.py"
def keep(L, n, im, **meta): im.save(os.path.join(TEX, n + ".png")); L.append((n, dict(w=im.width, h=im.height, **meta)))
def effect(n): draw_fx.META.clear(); draw_fx.ALL[n](); return [(k, dict(m)) for k, m in draw_fx.META.items()]
def weapon(k): im, c, fine = weapons.finished(k); assert max(im.size) <= 512; im.save(os.path.join(TEX, "w%s%s.png" % (str(k)[0], "e" if k == "8e" else "d"))); return (im.width, im.height, c[0], c[1], fine)      # (the whip has a second picture: stretched out)
def spoken(_): L = []; words.pictures(lambda n, im: keep(L, n, im)); return [q for q in L if q[0][:8] != "buttons/"]      # he counts: Un ... Neuf, white on a black strip (they are on the panel: no size is needed for them)
def copy_of(_, name="c_run", smear=74, seed=5):
    """him as a pale ghost that is torn away behind him: a bright line round everything, hardly anything inside; the script gives it its colour"""
    W, H = 460, 300; at = (250, 270); c = Image.new("RGBA", (W, H), (0, 0, 0, 0)); hold.show(c, hold.make(poses.RUN), at, 1); m = np.array(c)[..., 3] > 127; t = np.full(m.shape, -1, int); t[m] = 2; t[m & ~np.roll(m, 2, 0)] = 3; t[m & ~np.roll(m, -2, 1)] = 3; L = np.array(c)[..., :3].max(2); t[m & (L < 26)] = 1
    r = np.random.default_rng(seed)
    for y in range(0, H, 2):
        xs = np.nonzero(m[y])[0]
        if not len(xs): continue
        l = int(smear * (.25 + .75 * r.random() ** 2.2) * (.4 + .6 * math.sin(y * .21) ** 2)); x0 = xs.min(); a = max(0, x0 - l); t[y:y + 2, a:x0 + 2] = np.where(t[y:y + 2, a:x0 + 2] < 0, 1 if r.random() < .6 else 2, t[y:y + 2, a:x0 + 2])
        if r.random() < .30: q = x0 + int(r.integers(2, max(3, len(xs) // 2 + 3))); t[y:y + 2, x0 - 2:q] = -1                              # a tear
    on = np.pad(t >= 0, 1); line = (t >= 0) & ~(on[:-2, 1:-1] & on[2:, 1:-1] & on[1:-1, :-2] & on[1:-1, 2:]); o = np.zeros((H, W, 4), np.uint8); o[t >= 0, :3] = np.array([(0,) * 3, (120, 134, 168), (168, 186, 220), (255, 255, 255)], np.uint8)[t[t >= 0]]; o[t >= 0, 3] = np.array([0, 96, 74, 178], np.uint8)[t[t >= 0]]; o[line, :3] = 255; o[line, 3] = 255; im = Image.fromarray(o, "RGBA"); b = im.getbbox(); K = []; keep(K, name, im.crop(b), at=(at[0] - b[0], at[1] - b[1])); return K
def arms(_): im, e = jab.picture(); L = []; keep(L, "jab", im, at=e); return L           # the arms of the barrage (two of its pixels are one of his)
def machine(_): return list(bike.paint(TEX).items())                                     # his motorcycle (two of its pixels are one of his; at = the point on the ground between its wheels, in a wheel: its axle)
def rings(_): return list(ring.paint(TEX).items())                                       # the three rings of light round his weapons (two of their pixels are one of his)
JOBS = [(effect, n) for n in draw_fx.ALL] + [(spoken, 0), (copy_of, 0), (arms, 0), (machine, 0), (rings, 0)] + [(weapon, n) for n in (*range(1, 10), "8e")]
SLOW = (machine, "whirl", rings, "golden", "black", "veil", "cuts")                      # (these take longest: they are started first)
cv2.setNumThreads(1); todo = sorted(range(len(JOBS)), key=lambda i: next((k for k, q in enumerate(SLOW) if q in JOBS[i]), 99)); done = {}
with multiprocessing.get_context("fork").Pool(min(4, os.cpu_count() or 1)) as pool:
    for i, r in [(i, pool.apply_async(JOBS[i][0], (JOBS[i][1],))) for i in todo]: done[i] = r.get()
E, WEAP = {}, {n: [] for n in range(1, 10)}
for i, (g, n) in enumerate(JOBS):
    if g is weapon: WEAP[int(str(n)[0])].append(done[i])
    else: E.update(done[i])
# his clone: his own body pictures, cast in the black liquid, and the four shapes of its weapons (fine = so many of its pixels are one of his, at = its joint, or the opening of its handle)
import clone
for n, im, q in clone.pictures(TEX): im.save(os.path.join(TEX, n + ".png")); assert max(im.size) <= 512; E[n] = dict(w=im.width, h=im.height, at=q["at"], fine=q["fine"])
# the liquid that runs out of him when he is hurt
draw_fx.pain(); E["pain"] = dict(draw_fx.META["pain"])
F = rig.P["chest_in"]["fine"]
# HIM FROM BEHIND, for the end of his last attack: one still picture too, without his head and the scythe. Its point is the floor under his hips as well
import back_view
c, at = back_view.picture(); assert back_view.F == F and back_view.AIM == poses.FINISH["aim"]; b = c.getbbox(); b = (b[0] // F * F, b[1] // F * F, -(-b[2] // F) * F, -(-b[3] // F) * F); c = c.crop(b); FLOOR = rig.S["ground"] - HIP[1]
# (the game takes pictures up to 512 pixels: so it is stored twice as big as he is, not three times)
c = c.resize((c.width // F * 2, c.height // F * 2), Image.BOX); al = np.array(c); al[..., 3] = np.where(al[..., 3] > 127, 255, 0); c = Image.fromarray(al, "RGBA"); assert max(c.size) <= 512; c.save(os.path.join(TEX, "back.png"))
rig.P["back"] = dict(w=c.width / 2, h=c.height / 2, at=[at[0] - b[0] / F, at[1] + FLOOR - b[1] / F], fine=2)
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
for n in ("gore2", "gore3", "gore4", "smoke"): im = Image.open(os.path.join(OLD, n + ".png")).convert("RGBA"); im.save(os.path.join(TEX, n + ".png")); E[n] = dict(w=im.width, h=im.height)
E["gore2"].update(at=(10.3, 55.2), t=.115); E["gore3"].update(at=(5.9, 104), t=.22); E["gore4"].update(at=(5.9, 181.4), t=.4)
# his trunk in the three other views, and his shoulder pads
for n in views.PICTURES: views.picture(n)[0].save(os.path.join(TEX, n + ".png"))
# ------------------------------------------------------------------------------------------------ 2_shapes.lua
L = ["-- made by tools/bake_script.py: the size of every picture of his body (in his pixels; the pictures are stored twice as big, or `fine` times) and where its own joint is in it (from the left top corner)", "local SHAPE = {"]
for n, p in rig.P.items(): a = p.get("at", p.get("grip")); L.append("    %s = { w = %s, h = %s, at = { %s, %s }%s }," % (n, f(p["w"]), f(p["h"]), f(a[0]), f(a[1]), ", tri = { %s, %s }, edge = { %s, %s }, most = %s" % tuple(map(f, (*p["tri"], *p["edge"], p["most"]))) if "tri" in p else ", fine = %s" % f(p["fine"]) if "fine" in p else ""))
B = back_view; L += ["    -- seen from behind: where his hand holds the handle and where his neck is (from the floor under his hips, y up), how far his head bends, where the scythe points, how wide it still looks (it lies on its flat side)", "    behind = { grip = { %s, %s }, head = { %s, %s }, nod = %s, aim = %s, flat = %s }," % tuple(map(f, (B.GRIP[0], FLOOR - B.GRIP[1], B.HEAD["at"][0], FLOOR - B.HEAD["at"][1], B.HEAD["a"], B.AIM, B.FLAT)))]
pt = lambda v: "{ %s, %s }" % (f(v[0]), f(-v[1]))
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
