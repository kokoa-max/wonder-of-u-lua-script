# which pictures of a film show what: the white shapes, the cut, how many boards are left. when.py <film> <mark> <pictures>
import json, sys
F = json.load(open('yoru/film/%s.json' % sys.argv[1])); M = json.load(open('yoru/film/%s.mark.json' % sys.argv[1])); a = M[sys.argv[2]]
for n in range(a, min(len(F), a + int(sys.argv[3]))):
    s = F[n]['s']; z = [(q[0], round(q[1], 2), round(q[2], 2), round(q[3]), round(q[4], 3), round(q[5], 3), round(q[7], 2)) for q in s if q[0] in ('wmelon', 'wcut', 'night') and q[7] > .01]
    print(n - a, 'melon parts', sum(1 for q in s if q[0].startswith('melon:')), 'boxes', sum(1 for q in s if q[0] == 'box'), z)
