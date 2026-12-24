# where do his trousers show when he leaves the still frame of his run? leave.py <turn|run> <side>
import os, sys
os.environ["SIDE"] = sys.argv[2]
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read()); exec(open('yoru/naked.py').read())
sd = int(sys.argv[2]); start(); secs(2.5); G["__BTN"]["b7"] = True; frames(2); G["__BTN"]["b7"] = False
stick(sd); secs(1.2)
if sys.argv[1] == 'turn': stick(-sd); secs(1.0); sd = -sd
stick(0); L = []; most = []
for k in range(70):
    frame(); S = St(); A = S["A"]; v = naked(snap(), A["x"], A["y"]); most.append((round(v[0], 1), S["oneFrame"] or '-'))
    if v[0] > 1.5 or (S["oneFrame"] is False and len(L) < 8): L.append((k, v[0], show([q for q in snap() if not q[0].startswith('melon')], 330, 320, 170, A["x"], .22, '%d: %.1f' % (k, v[0]))))
print([(i, m) for i, m in enumerate(most) if m[0] > .5], 'frame ends at', next((i for i, m in enumerate(most) if m[1] == '-'), None), errors()[:1])
sheet([q[2] for q in L[:14]], 7, sys.argv[3])
