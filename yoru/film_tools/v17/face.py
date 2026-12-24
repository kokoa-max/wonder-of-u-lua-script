# his head (or another place of him) in large out of a film: face.py <scene> <n,n,...> <ppm> <out> <columns> [w h dy]
import sys, json, os
exec(open('yoru/draw.py').read())
sc, N, ppm, out, col = sys.argv[1], [int(v) for v in sys.argv[2].split(',')], float(sys.argv[3]), sys.argv[4], int(sys.argv[5]); W, H, dy = [int(v) for v in sys.argv[6:9]] if len(sys.argv) > 8 else (340, 300, 0)
F = json.load(open('yoru/film/%s.json' % sc)); fix = lambda s: [tuple(tuple(v) if isinstance(v, list) else v for v in q) for q in s]; L = []
for i in N:
    s = fix(F[i]['s']); h = [q for q in s if q[0] in ('head', 'headB')][0]
    im = Image.new('RGBA', (W, H), (125, 123, 118, 255))
    for q in sorted(s, key=lambda q: q[8]):
        if q[0].startswith('melon:'): continue
        kind, x, y, a, sx, sy, c, al, o = q
        t = tex(kind) if c == (1, 1, 1) else tinted(tex(kind), c)
        if al < .995: t = t.copy(); t.putalpha(t.split()[3].point(lambda v: int(v * al)))
        lay = Image.new('RGBA', (W, H)); put(lay, t, sx, sy, a, W / 2 + (x - h[1]) * ppm, H / 2 + dy - (y - h[2]) * ppm, ppm); im.alpha_composite(lay)
    ImageDraw.Draw(im).text((5, 4), str(i), fill=(255, 235, 140, 255)); L.append(im.convert('RGB'))
o = Image.new('RGB', (col * (W + 3), -(-len(L) // col) * (H + 3)), (15, 15, 20))
for i, im in enumerate(L): o.paste(im, ((i % col) * (W + 3), (i // col) * (H + 3)))
o.save(out); print(o.size)
