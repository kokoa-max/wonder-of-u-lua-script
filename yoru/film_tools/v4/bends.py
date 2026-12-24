# him alone, large, in many moments: bends.py <out.png> <walk|run|moves|rest> [pixels a metre]     (env CHIP = another script)
import sys, os
OUT, WHAT = sys.argv[1], sys.argv[2]; Z = float(sys.argv[3]) if len(sys.argv) > 3 else 430
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
start(); secs(2.5); SH = []
def go(b): G["__BTN"][b] = True; frames(2); G["__BTN"][b] = False
FXK = ("arc", "line", "spark", "dust", "gore", "blood", "beam", "web", "ring", "shards", "smoke", "night", "bars", "c_", "burst", "slashfx")
def look(cap, w=470, h=None, dx=0.0, fx=False):
    h = h or int(2.05 * Z); A = St()["A"]
    it = [i for i in snap() if fx or not i[0].startswith(FXK)]
    SH.append(show(it, w, h, Z, A["x"] + dx, .12, cap))
def until(f, most=300):
    for _ in range(most):
        frame(); S = St(); A = S["act"]
        if f(S, A): return True
    print('never'); return False
if WHAT == "rest":
    look("stands"); go("b1"); until(lambda S, A: A is None); secs(.9); look("drawn, stands", w=620)
    stick(.45); secs(1.0)
    for i in range(3): look("drawn, walks", w=620); frames(11)
    G["__BTN"]["b7"] = True; frames(3); G["__BTN"]["b7"] = False; stick(1); secs(.7)
    for i in range(3): look("drawn, runs", w=620); frames(3)
if WHAT == "walk":
    stick(.45); secs(1.2)
    for i in range(8): look("walk %d  phase %.2f" % (i, St()["walk"]["ph"])); frames(int(os.environ.get("EACH", "6")))
if WHAT == "run":
    G["__BTN"]["b7"] = True; frames(3); G["__BTN"]["b7"] = False; stick(1); secs(1.0)
    for i in range(8): look("run %d  phase %.2f" % (i, St()["walk"]["ph"])); frames(int(os.environ.get("EACH", "1")))
if WHAT == "moves":
    go("b1"); until(lambda S, A: A is not None and A["done"] == 1); look("cut 1 now", 620); frames(3); look("cut 1 +3", 620); frames(4); look("cut 1 end", 620)
    until(lambda S, A: A is not None and A["i"] == 2 and A["done"] != 2); frames(4); look("ready 2", 620); until(lambda S, A: A is not None and A["done"] == 2); frames(3); look("cut 2 +3", 620); frames(5); look("cut 2 end", 620)
    until(lambda S, A: A is not None and A["i"] == 3 and A["done"] != 3); frames(5); look("ready 3", 620); until(lambda S, A: A is not None and A["done"] == 3); frames(3); look("cut 3 +3", 620); frames(6); look("cut 3 end", 620)
    until(lambda S, A: A is None); secs(.8); go("b2"); frames(4); look("dash ready", 620); until(lambda S, A: A is not None and A["gone"]); frames(9); look("dash end", 700); until(lambda S, A: A is None); secs(.8)
    go("b3"); frames(24); look("draw: stance", 620); until(lambda S, A: A is not None and A["phase"] == "through"); frames(8); look("draw: through", 700); until(lambda S, A: A is not None and A["phase"] == "sheathe"); frames(14); look("draw: sheathes", 620)
co = 4 if len(SH) != 8 else 4; w = max(i.width for i in SH); h = SH[0].height; o = Image.new('RGB', (co * w, -(-len(SH) // co) * h))
for k, im in enumerate(SH): o.paste(im, ((k % co) * w + (w - im.width) // 2, (k // co) * h))
o.save(OUT); print(WHAT, len(SH), o.size, errors()[:3])
