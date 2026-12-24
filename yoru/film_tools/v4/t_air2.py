exec(open('yoru/world.py').read()); start(); secs(2.0)
G["__BTN"]["b5"] = True; frames(2); G["__BTN"]["b5"] = False
y0 = None
for i in range(100):
    frame(); S = St(); A = S["A"]
    if i % 5 == 0:
        it = [q for q in snap() if q[0].startswith('robe')]; low = min(q[2] for q in it) - A["y"]; high = max(q[2] for q in it) - A["y"]
        print("%2d air %s y %.2f vy %s | robe from %.2f to %.2f above his feet" % (i, S["air"], A["y"], "%.2f" % A["vy"] if A["vy"] is not None else None, low, high))
