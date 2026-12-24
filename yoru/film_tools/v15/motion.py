# how the whirl runs: only its four pictures, one row for every few pictures of the film, so the eye can follow the lines from row to row: motion.py <scene> <first> <step> <rows> <out>
import sys, json, os
exec(open('yoru/draw.py').read())
sc, a, st, n, out = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), sys.argv[5]; F = json.load(open('yoru/film/%s.json' % sc)); L = []
fix = lambda s: [tuple(tuple(v) if isinstance(v, list) else v for v in q) for q in s]
for i in range(n):
    f = F[a + i * st]; b = [q for q in f['s'] if q[0] == 'body'][0]; L.append(show([q for q in fix(f['s']) if str(q[0]).startswith('whirl')], 1000, 170, 200, b[1], .08, '%d' % (a + i * st), (84, 40, 56, 255)))
o = Image.new('RGB', (2006, (n + 1) // 2 * 173), (0, 0, 0)); [o.paste(im, ((k // ((n + 1) // 2)) * 1006, (k % ((n + 1) // 2)) * 173)) for k, im in enumerate(L)]; o.save(out); print(o.size)
