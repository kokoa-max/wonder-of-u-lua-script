# where does the robe leave his legs bare while he is hit in the middle of a move? env CHIP, SEED; prints the worst moments
import os
os.environ["SET"] = "DODGE_ON=false;HEALTH=4000;" + os.environ.get("SET", "")
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read()); exec(open('yoru/naked.py').read())
import json
m = Living(3.0, own=1, name="Living melon"); start(SRC + "\n__yoru_p = function() return P.lean, P.head, P.a1, P.st, S.painT, S.t, P.drop, P.f1x, P.f2x, P.f1y, S.fs, S.face, P.hx end\n"); secs(2.5)
def go(b): G["__BTN"][b] = True; frames(2); G["__BTN"][b] = False
P_ = lambda: list(r._lua.eval("(function() local a, b, c, d, e, f, g, h, i, j, k, l, o = __yoru_p(); return { a, b, c, d, e, f, g, h, i, j, k, l, o } end)()").values())
rows, keep = [], {}
def watch(n, nm, each):
    for k in range(n):
        each(k); frame(); s = St(); A = s['A']; sn = snap(); v = naked(sn, A['x'], A['y']); act = s['act']; p = P_()
        rows.append((float(v[0]), nm, k, act and act['kind'], act and round(p[5] - act['t0'], 3), round(p[5] - p[4], 2), [round(float(q), 1) for q in (p[0], p[3], p[6], p[7], p[8], p[9], p[10], p[11], p[12])], v[1:]))
        keep[len(rows) - 1] = sn
for b, nm, t in (("b1", "slash", 1.3), ("b2", "dash", 1.2), ("b3", "draw", 2.9), ("b4", "storm", 4.2)):
    go(b); watch(round(t * 60), nm, lambda k: shot(6, k % 2) if k % 6 == 0 else None); secs(1.0); A = St()["A"]
    for n, e in m.p.items(): e.position_x = A["x"] + 3 + SK[n][0]; e.position_y = .61 + SK[n][1]; G["__VEL"][e.entity_id] = None; G["__FRZ"][e.entity_id] = None; G["__HP"][e.entity_id] = None
    secs(.6)
bad = [i for i, q in enumerate(rows) if q[0] > 8]
print("seed", os.environ.get("SEED", "3"), "pictures", len(rows), "| above 8:", len(bad), "| above 12:", sum(q[0] > 12 for q in rows))
for i in bad[:26]: print(i, '%.1f' % rows[i][0], *rows[i][1:7], '| fs = the 8th')
if bad:
    w = max(range(len(rows)), key=lambda i: rows[i][0]); import pickle
    pickle.dump([keep[i] for i in range(max(0, w - 6), min(len(rows), w + 6))], open('yoru/p15/robe/worst_%s.pkl' % os.environ.get("SEED", "3"), 'wb')); print("worst at", w)
