# THE LAST ATTACK under all conditions. env CASE = plain | count | hurt | nocam | noapi | alone | crowd | hits | newman | stops | follow | left | zero ; CHIP=...
import os
CASE = os.environ.get("CASE", "plain"); X_ = {"hurt": "WHITE_DELETE=false;LAST_AFTER=1;", "nocam": "WHITE_CAMERA=false;LAST_AFTER=1;", "count": "WHITE_COOLDOWN=0.1;", "zero": "LAST_AFTER=0;WHITE_COOLDOWN=0.1;"}.get(CASE, "LAST_AFTER=1;")
if CASE == "follow": os.environ["FOLLOW"] = "1"
os.environ["SET"] = "START_PHASE2=true;" + X_ + os.environ.get("SET", "")
exec(open('yoru/world.py').read())
INK = "WHITE_INK" in SRC or "WHITE_EDGE" in SRC      # (since version 18 the last attack begins before the world gets empty)
D = -1 if CASE == "left" else 1; SMALL = CASE in ("count", "zero")
XS = [] if CASE == "alone" else [2.6, 4.4, -3.4, -6.5, 24.0] if not SMALL else [3.0, -4.0]
if CASE == "crowd": XS = [D * (1.6 + .62 * i) * (-1) ** i for i in range(12)] + [24.0]
L = [Living(D * x, own=1 if i % 2 == 0 else -1, size=[1, 1.15, .85, 1.3, 1][i % 5], name="Living melon") for i, x in enumerate(XS)]
start(SRC + "\n__yoru_k = K\n"); secs(2.0)
B = [] if CASE == "alone" or SMALL else [crate_at(D * x) for x in ((5.6, 1.4, -2.0, -7.2, 3.6) if CASE != "crowd" else [(-1) ** i * (1.3 + .5 * i) for i in range(20)])]
far = crate_at(40.0); cam = crate_at(D * 1.9, 1.5, "Camera"); tile = w.spawn_entity("crate", D * 3.2, -0.26, dynamic=False, scale_x=0.5, scale_y=0.5); tile.name = "Block"; G["__FRZ"][tile.entity_id] = 1; lua = crate_at(D * 7.0, .3, "Lua Chip")
[G["__SCL"].__setitem__(c.entity_id, r._lua.table(1, 1)) for c in CRATES]; box_c = (0.7, 0.5, 0.2, 1.0)
if B: G["__COL"][B[0].entity_id] = r._lua.table(*box_c)
if CASE == "noapi": r._lua.execute("camera = nil")
secs(1.5); G["__CAM"][1], G["__CAM"][2], G["__ZOOM"] = 1.25, 2.4, 2.75; secs(.3); c0 = (G["__CAM"][1], G["__CAM"][2], G["__ZOOM"])
alive = lambda: [sum(valid(e) for e in b.p.values()) for b in L]
black = lambda: [n for b in L for n, e in b.p.items() if valid(e) and G["__COL"][e.entity_id] is not None and max(G["__COL"][e.entity_id][k] for k in (1, 2, 3)) < .5]
def moved(): return [n for b in L for n, e in b.p.items() if valid(e) and G["__SL"][e.entity_id] is not None and G["__SL"][e.entity_id] != G["__ORD"][e.entity_id]]
def go(b, n=3): G["__BTN"][b] = True; frames(n); G["__BTN"][b] = False
act = lambda: (St()["act"]["kind"], St()["act"]["phase"]) if St()["act"] else (None, None)
if SMALL:
    K_ = []
    for turn in range(4):
        go("b8"); kinds = []
        for _ in range(int(11 * FPS)):
            frame(); a = act()[0]
            if a and (not kinds or kinds[-1] != a): kinds.append(a)
            if a is None and kinds: break
        K_.append((kinds, sum(alive()))); secs(.6); L.append(Living(4.0)); L.append(Living(-3.0)); secs(1.0)
    check("white cut, white cut, white cut and last attack, white cut" if CASE == "count" else "LAST_AFTER = 0: always only the white cut", [k for k, _ in K_] == ([["white"], ["white"], ["white", "last"], ["white"]] if CASE == "count" else [["white"]] * 4), [k for k, _ in K_])
    check("each time everybody is gone", all(n == 0 for _, n in K_), [n for _, n in K_]); check("he counts", [l for l in logs() if "of 3" in l][:3] if CASE == "count" else True, [l[-40:] for l in logs() if "of 3" in l])
    finish("LAST " + CASE); sys.exit()
x0, hp0 = St()["A"]["x"], St()["hp"]; n0 = len(CALLS); go("b8"); seen, zo, dx, new = [], [], 0, None; balls = 0; t = {}
for k in range(int(12 * FPS)):
    frame(); a = act(); zo.append(G["__ZOOM"])
    if a[0] and (not seen or seen[-1] != a): seen.append(a); t[a] = k / FPS
    if a[0] == "last": dx = max(dx, abs(St()["A"]["x"] - x0)); balls += sum(q[0] in ("ball1", "ball2") for q in snap()) > 0
    if a == ("last", "end") and k / FPS - t[a] < .02: pic = sorted({q[0] for q in snap()} & {"night", "ball1", "ball2", "wcut", "smoke"})
    if CASE == "hits" and a[0] == "last":
        if k % 9 == 0: shot(60, k % 2)
        if k % 7 == 0: go(["b1", "b9", "b10", "b5", "b2", "b8"][k // 7 % 6], 2)
        stick([1, -1, 0][k // 11 % 3], [0, 1, -1][k // 13 % 3])
    if CASE == "newman" and a == ("last", "cuts") and new is None and k / FPS - t[a] > .8: new = Living(1.4); L.append(new)
    if CASE == "stops" and a == ("last", "cuts") and k / FPS - t[a] > 1.2: r._lua.execute("OnDeactivated()"); check("the chip is switched off in the middle of it", True); break
    if a[0] is None and seen: break
C = sorted(CALLS[n0:]); stick(0); hp1 = St()["hp"]
print("  phases", [b for a, b in seen], "| whole time %.1f s, the last attack %.1f s" % (k / FPS, k / FPS - t.get(("last", "rise"), 0)), "| zoom %.2f to %.2f" % (min(zo), max(zo)) if zo[0] else "", "| calls a picture: mean %.0f, highest %d, more than 400 in %d of %d" % (sum(C) / len(C), C[-1], sum(c > 400 for c in C), len(C)))
if CASE != "stops": secs(1.2)
if CASE != "stops": check("the white cut goes over into it, and it goes through all its parts", [b for a, b in seen][:9 - (INK)] == [n for n in ["near", "face", "black", "white", "rise", "cuts", "hush", "end", "back"] if n != "white" or not INK], [b for a, b in seen]); check("he stands in one place", dx < .05, "%.3f m" % dx)
if CASE == "stops": check("whoever is still there looks as before", not black() and not moved(), (black()[:3], moved()[:3], alive()))
elif CASE == "hurt": check("nobody is deleted", all(a == 14 for a in alive()), alive()); check("...but everybody in the ball is hurt", all(b.hp() < 50 for b in L[:4]), [round(b.hp()) for b in L])
elif CASE != "alone": check("everybody is gone, only the far one is not", [a == 0 for a in alive()] == [x != 24.0 for x in XS] + ([True] if new else []), alive()); check("all boxes are gone", not any(valid(b) for b in B), [valid(b) for b in B])
now_ = [bool(valid(c)) for c in (far, tile, cam, lua)]; check("the far box and the floor stay" + ("" if CASE in ("hurt", "stops") else "; the camera and a chip are gone"), now_ == [True, True, True, True] if CASE == "hurt" else now_[:2] == [True, True] if CASE == "stops" else now_ == [True, True, False, False], now_)
check("nobody is left black, or in another layer", not black() and not moved(), (black()[:3], moved()[:3])); check("nobody is left frozen", sum(b.frozen() for b in L) == 0, sum(b.frozen() for b in L))
if B and valid(B[0]): k = G["__COL"][B[0].entity_id]; check("the box has its own colour again", all(abs(k[i + 1] - box_c[i]) < .01 for i in range(3)), [k[i] for i in (1, 2, 3)])
if CASE != "noapi": c1 = (G["__CAM"][1], G["__CAM"][2], G["__ZOOM"]); check("the camera is where it was", max(abs(a - b) for a, b in zip(c0, c1)) < .002, tuple(round(v, 3) for v in c1))
if CASE == "hits": check("nothing hurts him meanwhile", hp1 == hp0, (hp0, hp1))
S = St()
if CASE != "stops":
    check("he is seen, in his own colours, and does nothing", not S["hidden"] and S["act"] is None and S["shade"] == 1 and S["body"] == 1 and S["allWhite"] is None and S["negative"] is None); check("the count begins again", S["whites"] == 0, S["whites"])
    left = [q[0] for q in snap() if q[0] in ("face", "fig", "wcut", "night", "ball1", "ball2")]; check("no picture of it stays", not left, left); check("the great ball at the end", {"night", "ball1", "ball2", "wcut"} <= set(pic), pic); check("balls of cuts nearly all the time", balls / FPS > 3.0, "%.1f s" % (balls / FPS))
    go("b1"); secs(1.2); check("he can fight on", (S["n"]["slashes"] or 0) + 0 >= 0 and any("slash" in l for l in logs()[-6:]), logs()[-1][-60:])
finish("LAST " + CASE)
