# every move once in one run, under a hard condition (env FPS, HP0, RAW, SIDE, CROWD). Prints what happened to the livings and the worst load
import os; exec(open('yoru/world.py').read())
SIDE = int(os.environ.get("SIDE", 1)); CROWD = int(os.environ.get("CROWD", 2)); TAG = os.environ.get("TAG", "")
for i in range(CROWD): Living((3.0 + 1.3 * i) * SIDE, own=1 if i % 2 else -1, size=[1, 1.15, .85, 1.3][i % 4], name="Living melon")
start(); secs(2.0); OUT = []
def go(b): G["__BTN"][b] = True; frames(2); G["__BTN"][b] = False
def hps(): return [round(b.hp()) for b in LIVINGS]
def heal():
    for b in LIVINGS:
        for e in b.p.values(): G["__HP"][e.entity_id] = None
def put_back():
    for i, b in enumerate(LIVINGS):
        ax = St()["A"]["x"]
        for n, e in b.p.items(): e.position_x = ax + (3.0 + 1.3 * i) * SIDE + b.own * b.size * SK[n][0]; e.position_y = .61 * b.size + b.size * SK[n][1]; G["__VEL"][e.entity_id] = None; G["__FRZ"][e.entity_id] = None
        b.v = [0.0, 0.0]
TWO = "START_PHASE2=true" in os.environ.get("SET", "")
for b, nm, t in ((("b1", "slash", 2.0), ("b2", "dash", 1.9), ("b9", "rampage", 3.6), ("b10", "seated", 6.4), ("b8", "strings", 6.8)) if TWO else (("b1", "slash", 1.6), ("b2", "dash", 1.4), ("b3", "draw", 3.2), ("b4", "storm", 4.2))):
    put_back(); heal(); secs(0.6); x0 = St()["A"]["x"]; c0 = St()["n"]["cuts"]; go(b); secs(t)
    OUT.append("%s: health %s, he went %.1f m, %d cuts, frozen left %d" % (nm, hps(), St()["A"]["x"] - x0, St()["n"]["cuts"] - c0, sum(b_.frozen() for b_ in LIVINGS)))
put_back(); heal(); secs(3.0); d0 = St()["n"]["dodges"]; h0 = St()["hp"]; shot(40, 0); secs(1.0); OUT.append("dodge: %d, health %s -> %s" % (St()["n"]["dodges"] - d0, h0, St()["hp"]))
go("b6"); secs(8); OUT.append("AUTO 8 s: health %s, n %s" % (hps(), {k: v for k, v in St()["n"].items()}))
go("b6"); secs(3.0)
def hurt_until(f, most=60):
    k = 0
    while not f() and k < most: shot(60, k % 2); secs(0.3); k += 1
    return k
kind = lambda: (St()["act"] or {"kind": None})["kind"] if St()["act"] else None
if not TWO:
    k = hurt_until(lambda: kind() == "wake" or St()["phase"] == 2); secs(4.6); OUT.append("health at 0 after %d shots: phase %s, health %s, veil off %s, doing %s" % (k, St()["phase"], St()["hp"], St()["bare"], kind()))
k = hurt_until(lambda: St()["down"]); OUT.append("then after %d shots he falls: %s" % (k, St()["down"])); secs(3.0); go("b1"); secs(2.6)
OUT.append("a button brings him back: down %s, phase %s, health %s, veil off %s" % (St()["down"], St()["phase"], St()["hp"], St()["bare"]))
c = sorted(CALLS); print("== %s" % TAG); [print("  ", l) for l in OUT]
print("   calls a picture: mean %.0f, 99 of 100 below %d, highest %d | errors %s" % (sum(c) / len(c), c[int(len(c) * .99)], c[-1], errors()[:2]))
