# how much of his trousers shows in the filmed moves (only he himself is drawn: no fire, no smoke, no afterimages that could hide something): naked_films.py <step> <scene> ...
import sys, os, json, re
exec(open('yoru/draw.py').read()); exec(open('yoru/naked.py').read())
FXK = ('night', 'web', 'beam', 'smoke', 'c_', 'stain', 'trail', 'fire', 'side', 'blood', 'gore', 'ring', 'arc', 'line', 'spark', 'shards', 'bars', 'melon', 'veil', 'net', 'wrap', 'flurry', 'wcut')
step = int(sys.argv[1]); worst = []
for sc in sys.argv[2:]:
    F = json.load(open('yoru/film/%s.json' % sc)); R = []
    for i in range(0, len(F), step):
        it = [q for q in F[i]['s'] if not q[0].startswith(FXK)]; b = [q for q in it if q[0] == 'body']
        if not b or b[0][7] is None or b[0][7] < .5: continue
        v, m = naked(it, b[0][1], 0); R.append((v, i, it, b[0][1], m))
    if not R: print(sc, 'nothing seen'); continue
    vs = [r[0] for r in R]; R.sort(key=lambda r: -r[0])
    print('%-7s %3d pictures | trousers: mean %5.1f, worst %5.0f at picture %d (next %s)' % (sc, len(R), sum(vs) / len(vs), R[0][0], R[0][1], [(r[1], round(r[0])) for r in R[1:5]]))
    for r in R[:2]:
        ppm = 300; W, H = 460, 560; im = Image.new('RGBA', (W, H), (125, 123, 118, 255)); gy = H - 60
        for kind, x, y, a, sx, sy, col, al, o in sorted(r[2], key=lambda q: q[8]):
            if al is None or al < .02: continue
            put(im, tex(kind), sx, sy, a, W / 2 + (x - r[3]) * ppm, gy - y * ppm, ppm)
        d = ImageDraw.Draw(im); d.rectangle((0, gy, W, H), fill=(47, 47, 48)); p = np.array(im.convert('RGB')); ys, xs = np.nonzero(r[4])
        X = (xs / NPPM - 760 / NPPM / 2) * ppm + W / 2; Y = gy - ((620 - 0.3 * NPPM - ys) / NPPM) * ppm
        for x, y in zip(X, Y):
            if 0 <= x < W - 1 and 0 <= y < H - 1: p[int(y):int(y) + 2, int(x):int(x) + 2] = (255, 0, 200)
        im = Image.fromarray(p); ImageDraw.Draw(im).text((6, 6), '%s %d: %.0f' % (sc, r[1], r[0]), fill=(255, 230, 90)); worst.append(im)
o = Image.new('RGB', (sum(i.width for i in worst), 560)); x = 0
for i in worst: o.paste(i, (x, 0)); x += i.width
o.save('yoru/p2/nk_%s.png' % sys.argv[2])
