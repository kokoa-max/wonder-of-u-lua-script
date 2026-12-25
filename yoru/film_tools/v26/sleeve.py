# how far do the cloth pieces of two films lie apart: sleeve.py <scene>
import json, sys, math
D = '/tmp/claude-0/s/411227670288/scratchpad/yoru/film/'; s = sys.argv[1]
a, b = (json.load(open(D + '%s_%s.json' % (v, s))) for v in ('o', 'n'))
TEX = 512; worst = []
for i, (f, g) in enumerate(zip(a, b)):
    A = {}; B = {}
    for z in f['s']: A.setdefault(z[0], []).append(z)
    for z in g['s']: B.setdefault(z[0], []).append(z)
    for k in A:
        if '_' not in k or k.startswith(('c_', 'cord', 'thing', 'melon')) or k not in B: continue
        u, v = A[k][0], B[k][0]
        if u[7] < .02 or v[7] < .02: continue
        d = math.hypot(u[1] - v[1], u[2] - v[2]); t = abs((u[3] - v[3] + 180) % 360 - 180); worst.append((round(t, 1), round(d * 100, 2), round(abs(u[5] - v[5]) / max(1e-6, u[5]), 2), i, k))
worst.sort(reverse=True); print(s, 'cloth pieces compared', len(worst), '| turned by more than 5 degrees:', sum(w[0] > 5 for w in worst), '| moved by more than 1 cm:', sum(w[1] > 1 for w in worst))
print('largest turns (degrees, cm, length, picture, piece):', worst[:8]); print('largest moves:', sorted(worst, key=lambda w: -w[1])[:5])
