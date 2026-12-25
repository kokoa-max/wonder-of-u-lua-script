# the white cut under all conditions. env CASE = plain | hurt | near (the game lets the camera only so near) | follow | nocam | noapi | first | falls | stops | others | left
import os
CASE = os.environ.get("CASE", "plain"); X_ = {"hurt": "WHITE_DELETE=false;", "nocam": "WHITE_CAMERA=false;"}.get(CASE, "")
if CASE == "near": os.environ["ZMIN"] = "1.15"
if CASE == "follow": os.environ["FOLLOW"] = "1"
os.environ["SET"] = ("" if CASE == "first" else "START_PHASE2=true;") + X_ + os.environ.get("SET", "")
exec(open('yoru/world.py').read())
D = -1 if CASE == "left" else 1
L = [Living(D * x, own=1 if i % 2 == 0 else -1, size=[1, 1.15, .85, 1.3, 1][i], name="Living melon") for i, x in enumerate((2.8, 4.4, -3.4, -9.0, 24.0))]
start(SRC + "\n__yoru_k = K\n"); secs(2.0)
box = crate_at(D * 5.6); far = crate_at(27.0); cam = crate_at(D * 1.9, 1.5, "Camera"); tile = w.spawn_entity("crate", D * 3.2, -0.26, dynamic=False, scale_x=0.5, scale_y=0.5); tile.name = "Block"; hid = crate_at(D * 6.6, 0.9, "Metal Plate"); lua = crate_at(-2.0, 0.3, "Lua Chip")
G["__FRZ"][tile.entity_id] = 1; G["__VIS"][hid.entity_id] = 0; [G["__SCL"].__setitem__(c.entity_id, r._lua.table(1, 1)) for c in CRATES]
box_c = (0.7, 0.5, 0.2, 1.0); G["__COL"][box.entity_id] = r._lua.table(*box_c)
if CASE == "noapi": r._lua.execute("camera = nil")
secs(1.5)
G["__CAM"][1], G["__CAM"][2], G["__ZOOM"] = 1.25, 2.4, 2.75; secs(.3); c0 = (G["__CAM"][1], G["__CAM"][2], G["__ZOOM"])
alive = lambda: [sum(valid(e) for e in b.p.values()) for b in L]
black = lambda: [n for b in L for n, e in b.p.items() if valid(e) and G["__COL"][e.entity_id] is not None and max(G["__COL"][e.entity_id][k] for k in (1, 2, 3)) < .5]
def moved(): return [n for b in L for n, e in b.p.items() if valid(e) and G["__SL"][e.entity_id] is not None and G["__SL"][e.entity_id] != G["__ORD"][e.entity_id]]
def go(b, n=3): G["__BTN"][b] = True; frames(n); G["__BTN"][b] = False
act = lambda: St()["act"]["phase"] if St()["act"] and St()["act"]["kind"] == "white" else None
n0 = len(CALLS); hp0 = [b.hp() for b in L]
go("b8"); seen, face, zo, x0 = [], None, [], St()["A"]["x"]
if CASE == "first":
    secs(1.5); check("in his first form the button does nothing but flicker", act() is None and St()["n"]["whites"] is None and all(a == 14 for a in alive())); check("...and he says so", any("only in his second phase" in l for l in logs())); finish("WHITE first"); sys.exit()
for k in range(330):
    frame(); a = act(); zo.append(G["__ZOOM"])
    if a and (not seen or seen[-1] != a): seen.append(a)
    if a == "face" and k % 5 == 0 and G["__ZOOM"]:
        f = [q for q in snap() if q[0] == "face"]
        if f: face = f[0], G["__ZOOM"], G["__CAM"][1], G["__CAM"][2]
    if CASE == "shot": St()["hp"] = 1; shot(500, k % 2)               # (he is shot at in every picture: he is not to be hurt before it is over)
    if CASE.startswith("falls") and a == {"falls": "near", "falls2": "face", "falls3": "black", "falls4": "white", "falls5": "back"}[CASE] and (a != "white" or St()["act"]["j"] >= 1):
        frames(6 if a != "white" else 0); r._lua.execute("__yoru_state.hp = 0; __yoru_k.die()"); frame(); check("he falls in the middle of it (" + a + ")", St()["down"] and act() is None); break
    if CASE == "stops" and a == "white" and St()["act"]["j"] >= 1:
        r._lua.execute("OnDeactivated()"); check("the chip is switched off in the white world", True); break
    if CASE == "others" and k % 7 == 0: go(["b1", "b9", "b10", "b5", "b2"][k // 7 % 5], 2); stick([1, -1, 0][k // 7 % 3])
stick(0); secs(4.0 if CASE == "others" else 1.0) if CASE != "stops" else None; C = sorted(CALLS[n0:n0 + 200])
print("  phases", seen, "| nearest zoom %.2f, farthest %.2f" % (min(zo), max(zo)) if zo and zo[0] else "", "| calls a picture in it: mean %.0f, highest %d" % (sum(C) / len(C), C[-1]))
FALL = CASE.startswith("falls"); GO = not FALL and CASE not in ("stops", "shot")
if GO: check("it goes through all its parts", seen == ["near", "face", "black", "white", "back"], seen)
if CASE in ("near", "follow", "nocam", "plain", "left", "others", "hurt"):
    (kd, fx, fy, fa, sx, sy, *_), z, cx, cy = face; tall = 222.6 * abs(sy) / 51.1; check("his face fills the screen", .9 < tall / (2 * z) < 1.35 and abs(fx - cx) < z * .3 and abs(fy - cy) < z * .3, "height %.2f of %.2f, off by %.2f %.2f" % (tall, 2 * z, fx - cx, fy - cy))
if CASE == "hurt": check("nobody is deleted", all(a == 14 for a in alive()), alive()); check("...but whoever is in its way is hurt", all(b.hp() < 50 for b in L[:4]), [round(b.hp()) for b in L])
elif FALL or CASE == "stops": check("whoever is still there looks as before", not black() and not moved(), (black()[:4], moved()[:4], alive()))
else: check("everybody in its way is gone, the far one is not", [a == 0 for a in alive()] == [True] * 4 + [False], alive()); check("the box in its way is gone", not valid(box))
if CASE != "stops":
    # (since version 26 he deletes anything; falls4: he falls when only the first of them is gone)
    KEPT = CASE in ("hurt", "falls", "falls2", "falls3"); SOME = KEPT or CASE == "falls4"; now_ = [bool(valid(c)) for c in (far, tile, cam, lua, hid)]
    check("the far box and the floor stay" + ("" if SOME else "; the camera, a chip and something hidden are gone"), now_ == [True, True, KEPT, SOME, SOME], now_)
    if CASE == "hurt": check("something hidden is hurt", (100 if G["__HP"][hid.entity_id] is None else G["__HP"][hid.entity_id]) < 100, G["__HP"][hid.entity_id])
check("nobody is left black, or in another layer", not black() and not moved(), (black()[:3], moved()[:3])); check("nobody is left frozen", sum(b.frozen() for b in L) == 0, sum(b.frozen() for b in L))
if valid(box): k = G["__COL"][box.entity_id]; check("the box has its own colour again", all(abs(k[i + 1] - box_c[i]) < .01 for i in range(3)), [k[i] for i in (1, 2, 3)])
if CASE != "noapi": c1 = (G["__CAM"][1], G["__CAM"][2], G["__ZOOM"]); check("the camera is where it was", max(abs(a - b) for a, b in zip(c0, c1)) < .002, tuple(round(v, 3) for v in c1))
S = St()
if GO: check("he is seen, in his own colours, and does nothing", not S["hidden"] and S["act"] is None and S["shade"] == 1 and S["body"] == 1); check("he did not move", CASE == "others" or abs(S["A"]["x"] - x0) < .05, S["A"]["x"] - x0)
left = [q[0] for q in snap() if q[0] in ("face", "fig", "wcut", "floor", "night")] if CASE != "stops" else []; check("no picture of it stays", not left, left)
if CASE == "plain":
    go("b1"); secs(1.0); a1 = St()["n"]["slashes"] if "slashes" in list(St()["n"].keys()) else 1; secs(5); go("b8"); secs(5); check("it works again", St()["n"]["whites"] == 2, St()["n"]["whites"])
finish("WHITE " + CASE)
