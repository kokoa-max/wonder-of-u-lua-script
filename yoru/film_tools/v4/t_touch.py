# do his solid blocks ever lie in the block he stands on? (two solid bodies in each other push each other away: the joystick fault of video 37875)
import sys, os
exec(open('yoru/world.py').read())
for x in (3.4, 6.0): Living(x, own=1, name="Living melon")
start(); secs(2.5)
OLD = "sent_" in LUA; GAPS = {}; NOW = ["stands"]
def box(cx, cy, w_, h_, a):
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); return [(cx + dx * c - dy * s, cy + dx * s + dy * c) for dx, dy in ((-w_/2, -h_/2), (w_/2, -h_/2), (w_/2, h_/2), (-w_/2, h_/2))]
def apart(A_, B_):
    """how far two boxes are apart (negative: how deep they lie in each other)"""
    best = -9
    for P_ in (A_, B_):
        for i in range(4):
            x1, y1 = P_[i]; x2, y2 = P_[(i + 1) % 4]; nx, ny = y2 - y1, x1 - x2; n = math.hypot(nx, ny); nx, ny = nx / n, ny / n
            a = [p[0] * nx + p[1] * ny for p in A_]; b = [p[0] * nx + p[1] * ny for p in B_]; best = max(best, max(min(b) - max(a), min(a) - max(b)))
    return best
def look(t):
    S = St(); W = S["walker"]
    if W is None or S["hbReady"] is None: return
    e = w.entities.get(int(W["e"]["_id"])); wb = box(e.position_x, e.position_y, W["w"] or .42, W["h"], 0)
    for i in (1, 2):
        H = S["hb"][i]
        if H is None or H["len"] is None: continue
        q = w.entities.get(int(H["e"]["_id"]))
        if G["__SOL"][q.entity_id] != 1: continue
        g = apart(wb, box(q.position_x, q.position_y, H["w"], H["len"], G["__ANG"][q.entity_id] or 0)); k = (NOW[0], H["k"]); GAPS[k] = min(GAPS.get(k, 9), g)
HOOKS.append(look)
def go(b, name, sec): NOW[0] = name; G["__BTN"][b] = True; frames(3); G["__BTN"][b] = False; secs(sec)
secs(1); NOW[0] = "walks"; stick(.5); secs(1.2); stick(-.5); secs(.8); stick(0); secs(.5)
if not OLD: go("b7", "RUN", .1)
NOW[0] = "runs"; stick(1); secs(.7); stick(-1); secs(.7); stick(0); secs(.8)
NOW[0] = "runs, stops"; secs(.6)
go("b5", "jumps", 1.8); stick(1); secs(.2); go("b5", "runs and jumps", 1.6); stick(0); secs(.6)
go("b1", "slash", 2.2); go("b2", "dash", 1.4); go("b3", "draw", 3.4); go("b4", "storm", 4.0)
NOW[0] = "dodge, hits"; shot(30, 0); secs(.8); shot(30, 1); secs(1.0)
k = 0
while not St()["down"] and k < 40: shot(60, k % 2); secs(.2); k += 1
NOW[0] = "down, back"; secs(3); go("b1", "down, back", 2)
names = []
for a, b in GAPS:
    if a not in names: names.append(a)
bad = [k for k, v in GAPS.items() if v < 0.02]
for n in names: print("%-16s trunk block %+.2f m, leg block %+.2f m away%s" % (n, GAPS.get((n, "upper"), 9), GAPS.get((n, "legs"), 9), "   <-- IN EACH OTHER" if min(GAPS.get((n, "upper"), 9), GAPS.get((n, "legs"), 9)) < 0 else ""))
print("FPS", FPS, "|", "BAD" if bad else "ok: never closer than 2 cm", "| errors", errors()[:2])
