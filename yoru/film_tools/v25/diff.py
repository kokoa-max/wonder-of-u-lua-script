# how much do two versions differ: per scene, which pictures (names) differ and by how much. diff.py <scenes...>
import sys, json, re
D = '/tmp/claude-0/s/411227670288/scratchpad/yoru/film/'
for s in sys.argv[1:]:
    a, b = (json.load(open(D + '%s_%s.json' % (v, s))) for v in ('o', 'n')); W = {}; odd = 0
    for i, (f, g) in enumerate(zip(a, b)):
        p, q = [[z for z in v['s'] if not z[0].startswith('cord')] for v in (f, g)]
        if [z[0] for z in p] != [z[0] for z in q]: odd += 1; continue
        for u, v in zip(p, q):
            d = [abs(u[k] - v[k]) for k in (1, 2, 3, 4, 5, 7)]; col = 0 if u[6] == v[6] else 1
            if max(d) > .0015 or col or u[8] != v[8]:
                n = re.sub(r'\d+$', '', u[0]); w = W.setdefault(n, [0, 0, 0, 0, 0]); w[0] += 1; w[1] = max(w[1], round(max(d[0], d[1]) * 100, 1)); w[2] = max(w[2], round(d[2], 1)); w[3] = max(w[3], round(max(d[3], d[4]) / max(.01, abs(u[4])) * 100)); w[4] += col
    print('%-8s other pictures in %d of %d | (how often, cm, degrees, %% of size, colour) %s' % (s, odd, len(a), W))
