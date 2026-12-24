# STRINGS with real deletion, for N livings (env N); then: are they really gone, is nobody frozen, does everything else still work; and what if he falls in the middle of a move (env FALL = b3|b4|b8)
import os; os.environ["SET"] = "START_PHASE2=true;" + os.environ.get("SET", ""); exec(open('yoru/world.py').read())
N = int(os.environ.get("N", 4)); FALL = os.environ.get("FALL", "")
X = [2.8, -3.4, 4.6, -5.8, 7.2, -8.0, 9.5, 11.0][:N]
for i, x in enumerate(X): Living(x, own=1 if x < 0 else -1, size=[1, 1.15, .85, 1.3][i % 4], name="Living melon")
start(); secs(2.0); OUT = []
def go(b): G["__BTN"][b] = True; frames(2); G["__BTN"][b] = False
kind = lambda: (St()["act"] or {"kind": None})["kind"] if St()["act"] else None
def bigs():
    o = {}
    for q in St()["big"].values(): o[q["kind"]] = o.get(q["kind"], 0) + 1
    return o
def left(): return "parts left %s, frozen %d, doing %s, hidden %s, pictures %s" % ([sum(valid(e) for e in b.p.values()) for b in LIVINGS], sum(b.frozen() for b in LIVINGS), kind(), bool(St()["hidden"]), bigs())
if not FALL:
    c0 = len(CALLS); go("b8"); secs(2.0); mid = kind(); secs(4.9)
    c = sorted(CALLS[c0:]); OUT.append("STRINGS with %d: in between he does %s; gone %s; afterwards %s" % (N, mid, St()["n"]["erased"], left()))
    OUT.append("calls a picture in it: mean %.0f, 99 of 100 below %d, highest %d" % (sum(c) / len(c), c[int(len(c) * .99)], c[-1]))
    for b, t in (("b1", 2.0), ("b9", 3.6), ("b10", 6.4), ("b8", 6.9)): go(b); secs(t)
    OUT.append("then slash, rampage, seated, STRINGS again: %s, gone %s" % (left(), St()["n"]["erased"]))
else:
    for wait in (0.25, 0.9, 1.8, 3.2, 4.3):
        z = 0
        while St()["down"] and z < 12: secs(0.6); go("b1"); z += 1; secs(0.4)
        secs(2.6)
        k = 0
        while St()["phase"] != 2 and k < 9:
            St()["hp"] = 1; shot(500, k % 2); secs(0.4); k += 1
            if kind() == "wake": secs(4.4)
        secs(6.0); go(FALL); secs(wait); was = kind(); m = 0
        while not St()["down"] and m < 30: St()["hp"] = 1; shot(500, m % 2); secs(0.1); m += 1
        d = St()["down"]; secs(1.4)
        OUT.append("%s falls after %.2f s (was doing %s, down %s): %s" % (FALL, wait, was, "%s with shot %d" % (bool(d), m), left()))
[print("  ", l) for l in OUT]; print("   errors %s" % errors()[:3])
