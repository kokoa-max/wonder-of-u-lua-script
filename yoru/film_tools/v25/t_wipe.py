# THE WHITE SHAPES IN AWKWARD MOMENTS. WHEN = cut (he starts his white cut while something is white) | moves (things are spawned while he uses his other attacks) | taken (the player deletes the thing while it is
# white) | dragged (the player pulls it along) | dies (he falls just then) | odd (parts without a place, sizes that are not numbers) | two (two and three livings at the same moment)
import os, random
WHEN = os.environ.get("WHEN", "cut"); os.environ["CASE"] = "basic"
SRC_ = open('yoru/v25/t_ban.py').read(); exec(SRC_[:SRC_.index("hi0 = cut(); B = St()")])
cut(); B = St()["ban"]; check("melons and crates are forbidden", B["on"] and B["n"] >= 2, B["n"])
def hidden(L): return [k for k, b in L.items() for e in (list(b.p.values()) if isinstance(b, Living) else [b]) if not gone(e) and G["__VIS"][e.entity_id] == 0]
def until(f, most=1.5):
    n = 0
    while not f() and n < most * FPS: frame(); n += 1
    return n / FPS
def isgone(b): return allgone(b) if isinstance(b, Living) else gone(b)
if WHEN == "cut":
    for wait in (0, .05, .12, .19, .22):
        L = {"m": mel(3.2, -1), "c": thing(-2.2)}; t = until(lambda: hidden(L)); secs(wait); before = len(whites()); press("b8", 4); secs(.10); vis = hidden(L); secs(4.6)
        check("white cut %.2f s after it turned white" % wait, all(isgone(b) for b in L.values()) and not whites() and St()["act"] is None, dict(white_after=round(t, 2), whites=before, hidden_at_the_start_of_the_cut=vis, left=[k for k, b in L.items() if not isgone(b)]))
if WHEN == "moves":
    random.seed(int(os.environ.get("RS", "1")))
    for b_, nm, sec in (("b1", "SLASH", 2.2), ("b9", "RAMPAGE", 4.4), ("b10", "AIR CUTS", 5.0), ("b2", "DASH", 1.6), ("b5", "JUMP", 1.4)):
        press(b_, 4); n = 0; T0 = CLK["f"]; res = []; CUTS.clear()
        while (CLK["f"] - T0) / FPS < sec:
            v = mel(random.uniform(-6, 6)) if n % 2 else thing(random.uniform(-6, 6)); n += 1; g, bl, hi = watch(.45, {"x": v}); res.append((g.get("x"), "x" in bl, hi))
            if "x" not in g: t2 = until(lambda: isgone(v), 5); res[-1] = (isgone(v) and round(.45 + t2, 2), "x" in bl, hi)
        secs(1.2); check("things spawned during " + nm, all(q[0] and q[0] < 2.2 for q in res) and not whites() and max(q[2] for q in res) <= 300, dict(gone=[q[0] for q in res], white=sum(1 for q in res if q[1]), of=len(res), most_calls=max(q[2] for q in res)))
if WHEN == "taken":
    for wait in (0, .1, .19):
        for mk in (lambda: mel(3.2, -1), lambda: thing(-2.2)):
            v = mk(); until(lambda: hidden({"v": v})); secs(wait)
            for e in (list(v.p.values()) + [v.root] if isinstance(v, Living) else [v]): G["__DEL"][e.entity_id] = True
            secs(1.0); check("the player deletes it %.2f s after it turned white" % wait, not whites(), whites())
    v = thing(3); secs(.8); check("the next one is still wiped out", gone(v))
if WHEN == "dragged":
    for nm, mk in (("melon", lambda: mel(3.2, -1)), ("crate", lambda: thing(-2.2))):
        v = mk(); until(lambda: hidden({"v": v})); far_ = []
        while not isgone(v):
            for e in (list(v.p.values()) + [v.root] if isinstance(v, Living) else [v]): e.position_x += .12; e.position_y += .05
            frame(); W_ = whites()
            if W_ and not isgone(v): es = list(v.p.values()) if isinstance(v, Living) else [v]; far_.append(math.hypot(W_[0][1] - sum(e.position_x for e in es) / len(es), W_[0][2] - sum(e.position_y for e in es) / len(es)))
        check("the white %s goes with it" % nm, far_ and max(far_) < .30, round(max(far_ or [9]), 2)); secs(.6); check("...and is gone", not whites())
if WHEN == "dies":
    for wait in (0, .1, .19):
        St()["hp"] = 1; v = mel(3.2, -1); until(lambda: hidden({"v": v})); secs(wait); shot(50); secs(3.0); dn = St()["down"]; check("he falls %.2f s after it turned white" % wait, isgone(v) or not hidden({"v": v}), dict(gone=isgone(v), down=dn, whites=whites())); check("...no white picture stays", not whites())
        press("b1", 4); secs(2.0); St()["phase"] == 1 and None
if WHEN == "odd":
    # a melon whose head has no place and no angle, a crate whose size is no number, one that is tiny, one that is huge, one that has just no parts
    for nm, f_ in (("place is not a number", lambda v: setattr(v, "position_x", float("nan"))), ("tiny", lambda v: SIZE.__setitem__(v.entity_id, (0.01, 0.01))), ("size is not a number", lambda v: SIZE.__setitem__(v.entity_id, (float("nan"), 1.0))), ("huge", lambda v: SIZE.__setitem__(v.entity_id, (30.0, 20.0)))):
        v = thing(3); f_(v); g, bl, hi = watch(1.2, {"x": v}); check("a crate, " + nm, ("x" in g or "place" in nm) and not whites(), dict(gone=g.get("x"), white="x" in bl)); v.position_x = 60
    v = mel(3.0); v.p["Head"].position_x = float("nan"); g, bl, hi = watch(1.2, {"x": v}); check("a melon whose head has no place", "x" in g and not whites(), g)
if WHEN == "two":
    for n in (2, 3, 6):
        L = {i: mel(2.0 + .7 * i, -1) for i in range(n)}; HID.clear(); CUTS.clear(); g, bl, hi = watch(1.4, L); check("%d melons at the same moment" % n, len(g) == n and not whites(), dict(gone=sorted(g.values()), white=len(bl), hidden=len(HID), slashes=max(CUTS), calls=hi)); secs(.3)
bad = [n_ for n_ in ("wcut", "wmelon", "night") for c_ in cars if TEXOF[c_] == n_ and G["__VIS"][c_] == 1]; check("none of the pictures is stuck", not bad, bad)
press("b8", 4); secs(4.6); check("the white cut still works afterwards", St()["act"] is None and not whites())
finish("WIPE (%s)" % WHEN)
