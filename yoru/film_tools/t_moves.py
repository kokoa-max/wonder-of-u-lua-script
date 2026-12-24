# a first look at every move: MOVE = slash dash draw storm dodge down jump auto
import os; exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
MOVE = os.environ.get("PART", "slash"); OUTF = os.environ.get("OUTP", "yoru/mv_%s.png" % MOVE)
if MOVE not in ("sheathe", "alone"): Living(3.2, name="Living melon")
if MOVE in ("draw", "dash", "auto"): Living(5.0, own=-1, name="Living melon"); 
start(); secs(2.5)
F = []
def film(t, step, W=460, H=300, ppm=88, cx=None):
    n = round(t * FPS)
    for i in range(n):
        frame()
        if i % step == 0:
            A = St()["A"]; x = A["x"] if cx is None else cx
            a = St()["act"]; F.append(show(snap(), W, H, ppm, x, 0, "%s %.2f %s" % (a["kind"] if a is not None else "-", CLK["f"] * FDT - 2.5, (a["phase"] if a is not None and a["phase"] is not None else (a["i"] if a is not None and a["i"] is not None else "")))))
def go(b): G["__BTN"][b] = True; frames(2); G["__BTN"][b] = False
if MOVE == "slash": go("b1"); film(1.05, 3, cx=2.6, W=520)
if MOVE == "dash": go("b2"); film(0.75, 2, W=760, cx=3.6, ppm=80)
if MOVE == "draw": go("b3"); film(2.6, 6, W=760, cx=3.6, ppm=80)
if MOVE == "storm": go("b4"); film(3.0, 6, cx=3.0)
if MOVE == "dodge": shot(40, 0); film(0.6, 2, W=560, cx=2.2)
if MOVE == "down":
    k = 0
    while not St()["down"] and k < 30: shot(60, k % 2); secs(0.25); k += 1
    film(2.2, 8, W=560); secs(0.6); go("b1"); film(0.8, 4, W=560)
if MOVE == "jump": go("b5"); film(1.7, 5, H=460)
if MOVE == "sheathe":
    go("b1"); secs(1.2)
    while St()["act"] is None: frame()
    film(0.72, 2, W=420, H=400, ppm=190)
if MOVE == "alone":
    for b in ("b2", "b3", "b4"): go(b); film(1.6, 6, W=560); secs(1.5)
if MOVE == "auto": go("b6"); film(8, 15, W=560)
sheet(F[:40], 5 if MOVE in ("slash", "storm", "jump", "down", "auto", "sheathe", "alone") else 3, OUTF)
for l in logs()[-14:]: print("   ", l[:170])
print(MOVE, [("%.2f" % b.x(), b.hp(), b.frozen()) for b in LIVINGS], "blades", len(SABERS), "n", {k: v for k, v in St()["n"].items()}); finish(MOVE)
