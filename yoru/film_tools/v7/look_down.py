# the fall, picture by picture: how much bare leg shows, and the worst pictures close up.  look_down.py <out.png>
import os, sys
os.environ["SET"] = "DODGE_ON=false;" + os.environ.get("SET", "")
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read()); exec(open('yoru/naked.py').read())
m = Living(3.0, own=1, name="Living melon"); start(); secs(2.5)
St()["phase"] = 2; St()["hp"] = 5; shot(40); L = []
for k in range(100):
    frame(); s = snap(); A = St()['A']; n = naked(s, A['x'], A['y'])[0]; L.append((k, n, s, A['x'], A['y']))
print(' '.join('%d:%.0f' % (k, n) for k, n, *_ in L if n > 1))
top = sorted(sorted(L, key=lambda q: -q[1])[:3]); pick = top + [L[i] for i in (12, 30, 60)]
sheet([show(s, 470, 470, 300, x + .05, .2, 'picture %d: %.0f' % (k, n)) for k, n, s, x, y in sorted(pick, key=lambda q: q[0])], 3, sys.argv[1])
