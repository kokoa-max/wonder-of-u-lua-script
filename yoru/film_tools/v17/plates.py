# do his hit plates ever touch the block he walks on? walk, run, stop, turn, a hit in the run, a hit standing, jump out of the run: plates.py
import math, os
exec(open('yoru/world.py').read())
start(); secs(2.5); G["__BTN"]["b7"] = True; frames(2); G["__BTN"]["b7"] = False
BW = 0.42
worst, n, low_run, kinds = 9, 0, 9, {}
def look(tag):
    global worst, n, low_run
    S = St(); g = S["G"]; W = S["walker"]
    if not g or not W: return
    top = W["y"] + W["h"] / 2; L, Rr = W["x"] - BW / 2, W["x"] + BW / 2; n += 1
    for k, w in (("upper", .30), ("legs", .26)):
        q = g["seg"][k]; x1, y1, x2, y2 = [float(q[i]) for i in (1, 2, 3, 4)]; hb = [S["hb"][i] for i in (1, 2)][0 if k == "upper" else 1]
        if hb is None or hb["solid"] is not True: continue
        d = math.hypot(x2 - x1, y2 - y1) or 1; nx, ny = -(y2 - y1) / d * w / 2, (x2 - x1) / d * w / 2
        c = [(x1 + nx, y1 + ny), (x1 - nx, y1 - ny), (x2 + nx, y2 + ny), (x2 - nx, y2 - ny)]
        # the lowest place of the plate right above the block (points along its edges)
        pts = [(c[a][0] + (c[b][0] - c[a][0]) * t / 20, c[a][1] + (c[b][1] - c[a][1]) * t / 20) for a, b in ((0, 1), (1, 3), (3, 2), (2, 0)) for t in range(21)]
        near = [y for x, y in pts if L - .02 <= x <= Rr + .02]
        gap = (min(near) if near else 9) - top
        if gap < worst: worst = gap; kinds['worst'] = (tag, k, round(gap, 3), S["oneFrame"] or '-', 'block %.2f x %.2f' % (BW, W["h"]))
        if S["oneFrame"] == "run": low_run = min(low_run, gap)
        o = S["oneFrame"] or "-"; kinds[(o, k)] = min(kinds.get((o, k), 9), round(gap, 3))
def go(sec, tag):
    for _ in range(int(sec * 60)): frame(); look(tag)
hurt = lambda: G["__yoru_k"]["hurtSelf"](15, 1, St()["A"]["x"] - 1)
stick(1.0); go(2.2, 'run'); stick(-1.0); go(1.5, 'turn'); hurt(); go(1.0, 'hit in the run'); go(1.0, 'run again'); stick(0); go(1.2, 'stop'); hurt(); go(.8, 'hit'); stick(1.0); go(1.0, 'run'); G["__BTN"]["b5"] = True; go(.05, 'jump'); G["__BTN"]["b5"] = False; go(1.6, 'jump'); stick(0); go(.8, 'stop')
print('PLATES: looked %d times | smallest gap between a solid plate and his block: %.3f m %s | %s | errors %s' % (n, worst, 'ok' if worst > .02 else 'FAIL', {str(k): v for k, v in kinds.items()}, errors()[:2]))
