# pictures of the cuts of a film: cuts.py <out> <film> <n,n,... | first:step:count> [columns] [pixels a metre] [width a cell] [height]
import sys, json
out, name, L, cols = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]) if len(sys.argv) > 4 else 6
PPM, CW, CH = [int(v) for v in (sys.argv[5:8] + ['105', '400', '330'][len(sys.argv[5:8]):])]
L = [int(L.split(':')[0]) + int(L.split(':')[1]) * i for i in range(int(L.split(':')[2]))] if ':' in L else [int(v) for v in L.split(',')]
exec(open('yoru/film_draw.py').read().split('LIST = []')[0]); F = json.load(open('yoru/film/%s.json' % name)); I = []
for n in L:
    if n >= len(F): break
    f = dict(F[n]); f['cap'] = ''; me = ([q[1] for q in f['s'] if q[0] in ('body', 'run', 'hurt')] or [f['cx']])[0]
    im = picture(f, PPM, me + .45, .22).convert('RGB'); x0 = (W - CW) // 2; im = im.crop((x0, H - CH, x0 + CW, H)); label(im, '%d' % n, small, 4, 4); I.append(im)
r = (len(I) + cols - 1) // cols; o = Image.new('RGB', (cols * (CW + 4), r * (CH + 4)), (200, 30, 30))
for k, i in enumerate(I): o.paste(i, (k % cols * (CW + 4), k // cols * (CH + 4)))
o.save(out); print(o.size, len(F))
