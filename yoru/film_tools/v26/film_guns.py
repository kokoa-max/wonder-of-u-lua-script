# films version 26: weapons on the ground and in a melon's hand, a chip and a sound: the white cut takes them all; then a rifle is spawned again. film_guns.py <name of the film> [zoom: pixels a metre]
import sys, os
OUT, Z0 = sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 170
os.environ['SET'] = 'DRAIN=0;LAST_AFTER=0'; sys.argv = ['x', 'white']
exec(open('yoru/v20/film20.py').read().split('if S1_ == "hurt": CAM.update')[0]); sys.path.insert(0, 'yoru/v26'); exec(open('yoru/v26/things_art.py').read())
LOOK = {}; HELD = []; snap0 = snap
def snap():
    """my own pictures for the weapons; the test world itself only knows boxes. Whoever was never painted has the colour 0, 0, 0, 0 there, as in the game, and is seen in its own colours"""
    global CRATES
    keep = CRATES; CRATES = [c for c in keep if c.entity_id not in LOOK]; out = snap0(); CRATES = keep
    for i, (n, o) in LOOK.items():
        c = w.entities[i]
        if not valid(c) or G["__VIS"][i] == 0: continue
        k = G["__COL"][i]; k = 1 if k is None or k[4] == 0 else tuple(round(k[j], 3) for j in (1, 2, 3)); out.append(["thing:" + n, round(c.position_x, 4), round(c.position_y, 4), round(G["__ANG"][i] or 0, 2), 1, 1, k, 1, G["__SL"][i] or o])
    return out
def weapon(x, n, name, y=None, held=False, order=2):
    q = art(n).size; c = crate_at(x, q[1] / 102.2 if y is None else y, name); LOOK[c.entity_id] = (n, order); G["__COL"][c.entity_id] = r._lua.table(0, 0, 0, 0); c.scale_x, c.scale_y = q[0] / 51.1, q[1] / 51.1; G["__SCL"][c.entity_id] = r._lua.table(1, 1)
    if held: G["__FRZ"][c.entity_id] = 1
    elif c.position_y < .3: CRATES.remove(c); STAY.append(c)
    return c
STAY = []; c = ""; CX = .5; MARK = {}
CAM.update(z=Z0, low=.42)
def later(L):
    todo = list(L)
    def e(t):
        while todo and t >= todo[0][0]: q = todo.pop(0); MARK.setdefault(q[2], len(FR)); q[1]()
    return e
M = min(LIVINGS, key=lambda b: abs(b.root.position_x - 2.6)); h = M.p["HandF"]; print("melons at", [round(b.root.position_x, 2) for b in LIVINGS])
weapon(h.position_x - .28, 'rifle', "AutoRifle", y=h.position_y + .03, held=True, order=30); weapon(1.25, 'pistol', "Pistol"); weapon(-1.5, 'minigun', "Minigun"); weapon(-2.6, 'chip', "LuaChip"); weapon(-3.1, 'sound', "Synthesizer"); weapon(3.7, 'knife', "Knife"); crate_at(4.2)
secs(.4); rec(1.0, c, cx=CX); MARK["cut"] = len(FR); button("b8", 4.0, c, cx=CX); MARK["back"] = len(FR); rec(.6, c, cx=CX)
def again(): q = weapon(2.0, 'rifle', "AutoRifle", y=.9); G["__ORD"][q.entity_id] = 2
rec(1.8, c, cx=CX, each=later([(0, again, "again")]))
json.dump(FR, open('yoru/film/%s.json' % OUT, 'w')); json.dump(MARK, open('yoru/film/%s.mark.json' % OUT, 'w'))
print(len(FR), "pictures", MARK, "| wiped", St()["ban"]["wiped"], "| left", [c.name for c in CRATES + STAY if valid(c)], "| errors", errors()[:2]); print([l for l in logs() if "erased for good" in l or "white cut" in l])
