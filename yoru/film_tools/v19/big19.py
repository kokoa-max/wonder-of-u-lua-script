# one push of the run in large: big19.py <out> <film> <first,step,count> [columns] ; the red marks: how long he is at rest
import sys, json
out, name, L, cols = sys.argv[1], sys.argv[2], [int(v) for v in sys.argv[3].split(',')], int(sys.argv[4]) if len(sys.argv) > 4 else 4
exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
F = json.load(open('yoru/film/%s.json' % name)); CW, CH, PPM = 600, 330, 190; I = []
for k in range(L[2]):
    n = L[0] + L[1] * k
    if n >= len(F): break
    f = dict(F[n]); f['cap'] = ''; q = next((q for q in f['s'] if q[0] == 'run'), None); me = q[1] if q else f['cx']
    im = picture(f, PPM, me, .16).convert('RGB'); x0 = (W - CW) // 2; im = im.crop((x0, H - CH, x0 + CW, H)); label(im, '%s %d  x%.2f' % (name, n, abs(q[4]) / (0.4167 * 0.0084 * 51.1) if q else 0), small, 4, 4); I.append(im)
r = (len(I) + cols - 1) // cols; o = Image.new('RGB', (cols * (CW + 4), r * (CH + 4)), (200, 30, 30))
for k, i in enumerate(I): o.paste(i, (k % cols * (CW + 4), k // cols * (CH + 4)))
o.save(out); print(o.size)
