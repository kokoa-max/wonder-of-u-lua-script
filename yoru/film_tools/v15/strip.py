# big film strip out of a played scene: strip.py <scene> <first> <step> <count> <columns> <out> [pixels a metre] [w] [h] [middle x or -]
import sys, json, os
exec(open('yoru/draw.py').read())
sc, a, st, n, col, out = sys.argv[1], *[int(v) for v in sys.argv[2:6]], sys.argv[6]; ppm = float(sys.argv[7]) if len(sys.argv) > 7 else 140; W = int(sys.argv[8]) if len(sys.argv) > 8 else 300; H = int(sys.argv[9]) if len(sys.argv) > 9 else 420
me = len(sys.argv) > 10 and sys.argv[10] == 'me'; cx = float(sys.argv[10]) if len(sys.argv) > 10 and sys.argv[10] not in ('-', 'me') else None
F = json.load(open('yoru/film/%s.json' % sc)); L = []
fix = lambda s: [tuple(tuple(v) if isinstance(v, list) else v for v in q) for q in s]
for i in range(n):
    k = min(a + i * st, len(F) - 1); f = F[k]; b = [q[1] for q in f['s'] if q[0] == 'body'] if me else None; L.append(show(fix(f['s']), W, H, ppm, b[0] if b else f['cx'] if cx is None else cx, .22, '%d' % k, (125, 123, 118, 255)))
o = Image.new('RGB', (col * (W + 3), (n + col - 1) // col * (H + 3)), (15, 15, 20))
for i, im in enumerate(L): o.paste(im, ((i % col) * (W + 3), (i // col) * (H + 3)))
o.save(out); print(sc, len(F), 'pictures', o.size)
