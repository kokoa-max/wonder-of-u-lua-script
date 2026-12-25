# AT 0 HEALTH HE FALLS FLAT ON HIS FACE: t_fall.py   (CHIP=..., CASE= stand | left | walk | run | jump | hurt | slash | dash | rampage | sit | white0..white4 | last0..last3 | veil | twice | crate | hits | early | noblood | nosoak | byhimself | slow | fast)
import os
CASE = os.environ.get("CASE", "stand"); B_ = CASE.rstrip("0123456789"); N_ = int(CASE[len(B_):] or 0)
ADD = {"veil": "PHASE2=false;START_PHASE2=false", "last": "START_PHASE2=true;WHITE_COOLDOWN=0.1;LAST_AFTER=1", "white": "START_PHASE2=true;WHITE_COOLDOWN=0.1", "noblood": "START_PHASE2=true;DIE_BLOOD=0", "nosoak": "START_PHASE2=true;DIE_SOAK=0",
       "byhimself": "START_PHASE2=true;REVIVE_TIME=3"}.get(B_, "START_PHASE2=true")
os.environ["SET"] = (os.environ.get("SET", "") + ";DODGE_ON=false;" + ADD).strip(";"); os.environ.setdefault("RUB", "14")
if B_ == "slow": os.environ["FPS"] = "24"
if B_ == "fast": os.environ["FPS"] = "120"
exec(open('yoru/world.py').read())
if B_ in ("slash", "dash", "rampage", "sit", "white", "last"): [Living(x, own=1 if i % 2 else -1, name="Living melon") for i, x in enumerate((3.0, 5.0, -4.0))]
start(); S = St; K = G["__yoru_k"]; secs(1.6 if B_ != "crate" else .3)
import collections; REF = collections.defaultdict(collections.Counter)
kind = lambda: S()["act"] and S()["act"]["kind"]
THEM = ('foot', 'shin', 'body', 'head', 'uarm', 'fore', 'fist', 'hand', 'scabbard', 'robe', 'skirt', 'sleeve', 'cord')
AFTER = ('flow', 'whirl', 'trail', 'c_', 'arc', 'line', 'night', 'beam', 'wcut', 'fig', 'face', 'run', 'hurt', 'ink', 'ball', 'web', 'ring', 'bars', 'shards', 'wmelon')
for _ in range(12):
    frames(4)
    for q in snap():
        if q[0].startswith(THEM): REF[q[0], q[8]][tuple(q[6])] += 1
REF = {k: v.most_common(1)[0][0] for k, v in REF.items()}      # (his colours as he stands there; his far arm and leg are darker)
BASE = {n: {c for (m, _), c in REF.items() if m == n} for n in {k[0] for k in REF}}
FAR = {(.74, .74, .74)}                 # (his far arm and leg are darker; before he was hit once the test world doesn't know their colour)
def own(q): return any(max(abs(a - b) for a, b in zip(q[6], c)) < .03 for c in BASE.get(q[0], {(1, 1, 1)} | FAR) | FAR | {(1, 1, 1)})
def floor(): return S()["A"]["y"]
def him(): return [q for q in snap() if q[0].startswith(THEM) and not q[0].startswith('fig')]
def kill(force=False):
    if force: S()["hp"] = 0; K["die"]()
    else:
        S()["hp"] = 5
        for _ in range(4):
            if S()["down"]: break
            shot(60, 0); frames(3)
def lies(tag=""):
    """waits until he lies still and looks at everything"""
    n = 0
    while n < 6 * FPS and not (S()["fell"] and S()["fell"]["still"]): frame(); n += 1
    check(tag + "he falls and then lies still", bool(S()["fell"] and S()["fell"]["still"]), "%.2f s" % (n / FPS)); secs(.5)
    s = snap(); h = him(); y0 = floor(); names = sorted({q[0] for q in h}); full = 16 + 54
    want = 65 - (0 if S()["lost"] is None else 1) if S()["bare"] else None
    print("   pieces of him:", len(h), "| his place %.2f, floor %.2f" % (S()["A"]["x"], y0), "| sword lies there" if S()["lost"] else "")
    check(tag + "all of him is there", len(h) >= 63, len(h)); check(tag + "all of him lies on the ground", all((-.09 if q[0].startswith(('shin', 'skirt', 'foot')) else -.05) < q[2] - y0 < .42 for q in h), [(q[0], round(q[2] - y0, 2)) for q in h if not -.05 < q[2] - y0 < .42][:6])
    b = [q for q in h if q[0] == 'body'][0]; hd = [q for q in h if q[0].startswith('head')][0]; f = S()["face"]
    check(tag + "on his face, head ahead", abs(abs(b[3]) - 90) < 4 and b[3] * f < 0 and (hd[1] - b[1]) * f > .15, (round(b[3], 1), f, round(hd[1] - b[1], 2)))
    check(tag + "in his own colours", all((own(q)) and q[7] > .98 for q in h), [(q[0], q[6], q[7]) for q in h if not own(q) or q[7] <= .98][:4])
    left = sorted({q[0] for q in s if q[0].startswith(AFTER)}); check(tag + "nothing is left over from what he was doing", not left, left)
    g = [q for q in s if q[0] == 'gored']
    if B_ == "nosoak": check(tag + "no blood all over him (switched off)", not g)
    else: check(tag + "blood all over him and a pool under him", len(g) == 1 and g[0][7] > .97 and g[0][8] > 100000 and g[0][4] * f > 0 and abs(g[0][1] - S()["A"]["x"] - f * (256 - 28) * .5 * .0084) < .01, g)
    if S()["lost"]: L = [q for q in s if q[0] == 'sword'][0]; check(tag + "his sword lies on the ground ahead of him", -.02 < L[2] - y0 < .2 and (L[1] - S()["A"]["x"]) * f > 1.2, (round(L[1] - S()["A"]["x"], 2), round(L[2] - y0, 2), round(L[3])))
    a = [(q[0], q[1], q[2], q[3]) for q in him()]; frames(20); b = [(q[0], q[1], q[2], q[3]) for q in him()]; check(tag + "nothing of him moves any more", len(a) == len(b) and all(p[0] == q[0] and max(abs(p[i] - q[i]) for i in (1, 2)) < .004 and abs(p[3] - q[3]) < .5 for p, q in zip(a, b)), [(p, q) for p, q in zip(a, b) if p != q][:2])
def back(tag=""):
    x = S()["A"]["x"]; press("b1", 4); secs(1.6); h = him(); y0 = floor(); s = snap()
    check(tag + "a button brings him back: first form, 300 health", S()["phase"] == 1 and not S()["down"] and S()["hp"] == 300 and S()["fell"] is None and S()["lost"] is None, (S()["phase"], S()["down"], S()["hp"]))
    hd = [q for q in h if q[0].startswith('head')]; b = [q for q in h if q[0] == 'body']
    check(tag + "he stands there again, all of him, at the same place", len(h) >= 63 and hd and hd[0][2] - y0 > 1.35 and b and abs(b[0][3]) < 12 and abs(S()["A"]["x"] - x) < .02, (len(h), hd and round(hd[0][2] - y0, 2), b and round(b[0][3], 1)))
    check(tag + "the blood is gone, his head is in its own place again", not [q for q in s if q[0] == 'gored'] and hd and hd[0][8] < 8800, hd and hd[0][8])
    G_ = [v for k, v in dict(G["__SLN"]).items() if v == "FrontGroundItem"]; check(tag + "no picture stays in front of the ground", not G_, len(G_))
    secs(1.0); press("b1", 4); k = 0
    for _ in range(int(.5 * FPS)): frame(); k += kind() == "slash"
    check(tag + "SLASH works again", k > 5, k); secs(1.5)
def until(what, secs_=6):
    n = 0
    while n < secs_ * FPS and not what(): frame(); n += 1
    return n / FPS
if B_ == "left": stick(-1); secs(.5); stick(0); secs(.5)
if B_ == "walk": stick(1); secs(1); kill(); stick(0)
elif B_ == "run": press("b7", 4); stick(1); secs(1); kill(); stick(0)
elif B_ == "jump": press("b5", 4); secs(.22); kill(True); check("he is in the air", S()["air"] is True)
elif B_ == "hurt": shot(25, 0); secs(.15); kill()
elif B_ == "crate":
    w.spawn_entity("crate", S()["A"]["x"], S()["A"]["y"] + .3, dynamic=False, scale_x=1, scale_y=1) if False else None; kill()
elif B_ in ("slash", "dash", "rampage", "sit"):
    press({"slash": "b1", "dash": "b2", "rampage": "b9", "sit": "b10"}[B_], 4); t = until(lambda: kind() == B_, 1.5); check("the move goes on", kind() == B_, kind()); secs({"slash": .30, "dash": .10, "rampage": .8, "sit": 1.2}[B_]); check("...still", kind() == B_, kind()); kill(True)
elif B_ == "white":
    press("b8", 4); until(lambda: kind() == "white", 1.5); secs((.15, .8, 1.45, 2.1, 2.8)[N_]); check("he dies in the white cut", kind() == "white", kind()); kill(True)
elif B_ == "last":
    press("b8", 4); until(lambda: kind() == "last", 7); secs((.15, 1.2, 2.6, 3.6)[N_]); check("he dies in the last attack", kind() == "last", kind()); kill(True)
elif B_ == "veil": kill()
elif B_ in ("hits", "early", "twice", "noblood", "nosoak", "byhimself", "stand", "left", "slow", "fast"): kill()
check("he goes down at once", S()["down"] is True and S()["hp"] == 0, (S()["down"], S()["hp"]))
if B_ == "early":
    for t in range(9): secs(.2); press("b1", 3)
    check("buttons pressed while he falls do nothing", S()["down"] is True and not S()["backT"], (S()["down"], S()["backT"]))
if B_ == "hits":
    lies(); n0 = S()["n"]["deaths"]
    for i in range(12): shot(200, i % 2); frames(4)
    check("shot at as he lies: nothing more happens", S()["hp"] == 0 and S()["down"] is True and S()["n"]["deaths"] == n0, (S()["hp"], S()["n"]["deaths"])); check("...and he still lies the same", len(him()) >= 63 and all(q[2] - floor() < .42 for q in him()))
    stick(1); secs(1); stick(0); check("the joystick doesn't move him", S()["down"] is True)
elif B_ == "byhimself":
    t = until(lambda: S()["down"] is not True, 8); check("REVIVE_TIME: he comes back by himself after 3 seconds on the ground", not S()["down"] and S()["hp"] == 300 and S()["phase"] == 1 and 3.9 < t < 5, "%.2f s" % t); secs(1)
    h = him(); check("he stands there again", len(h) >= 63 and [q for q in h if q[0].startswith('head')][0][2] - floor() > 1.35); check("the blood is gone", not [q for q in snap() if q[0] == 'gored'])
else: lies()
if B_ != "byhimself": back()
if B_ == "twice":
    kill(); check("at 0 in his first form he only changes form", not S()["down"]); until(lambda: S()["phase"] == 2 and kind() is None, 8); check("second form again", S()["phase"] == 2 and S()["hp"] > 2000, S()["hp"]); secs(.6); press("b1", 4); secs(.3); kill(True); lies("2nd time: "); back("2nd time: ")
finish(CASE)
