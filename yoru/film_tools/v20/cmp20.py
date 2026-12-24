# old and new film of the same scenes: everything that is not cloth must be the same number for number; for the cloth: how far the pieces are apart, and whether the other film
# has the same value a few pictures earlier or later (the pieces take turns when they are sent). cmp20.py <scenes...>
import sys, json, re
D = '/tmp/claude-0/s/411227670288/scratchpad/yoru/film/'; CL = ('skirt', 'robe', 'sleeve', 'sleeveB', 'veil')
cloth = lambda n: n.split('_')[0] in CL and '_' in n
def key(L):
    c, o = {}, {}
    for q in L:
        if q[0].startswith('cord'): continue
        k = (q[0], q[8]); c[k] = c.get(k, 0) + 1; o[k + (c[k],)] = q
    return o
tot = [0, 0, 0]; worst = {}
for s in sys.argv[1:]:
    a, b = (json.load(open(D + '%s_%s.json' % (v, s))) for v in 'on'); A, B = [key(f['s']) for f in a], [key(f['s']) for f in b]; bad = 0; first = None; far = [0, 0, 0]; nc = late = 0
    for i, (p, q) in enumerate(zip(A, B)):
        if set(p) != set(q): bad += 1; first = first or (i, 'pieces', sorted(set(p) ^ set(q))[:3]); continue
        ok = True
        for k, u in p.items():
            v = q[k]
            if not cloth(k[0]):
                tot[0] += 1
                if u[6] != v[6] or any(abs(u[j] - v[j]) > (.02 if u[0] == 'beam' else .0015) for j in (1, 2, 3, 4, 5, 7)): ok = False; first = first or (i, u, v)
            else:
                nc += 1; w = abs((u[3] - v[3] + 180) % 360 - 180); d = max(abs(u[1] - v[1]), abs(u[2] - v[2])); z = max(abs(abs(u[4]) - abs(v[4])), abs(u[5] - v[5])) / .2146
                far = [max(far[0], d), max(far[1], w), max(far[2], z)]
                if w > .02 or d > .0015 or z > .01:
                    near = any(k in B[j] and abs((u[3] - B[j][k][3] + 180) % 360 - 180) <= .3 and abs(u[1] - B[j][k][1]) < .05 for j in range(max(0, i - 4), min(len(B), i + 5))); late += not near
        bad += not ok
    print('%-9s %4d pictures | body and effects differ in %d %s| cloth: %6d places, furthest apart %.3f m, %.1f degrees, %.0f%% size; not found within 4 pictures: %d' % (s, len(a), bad, ('first: ' + str(first)[:200] + ' ') if bad else '', nc, *far[:2], far[2] * 100, late))
