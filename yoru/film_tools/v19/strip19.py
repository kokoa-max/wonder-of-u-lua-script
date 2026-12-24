# rows of run pictures, one row for each film, all at the same moment: strip19.py <out> <first,step,count> <film> ...
import sys, json
out, L, films = sys.argv[1], [int(v) for v in sys.argv[2].split(',')], sys.argv[3:]
exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
CW, CH, PPM = 300, 250, 110
rows = []
for name in films:
    F = json.load(open('yoru/film/%s.json' % name)); row = Image.new('RGB', (L[2] * (CW + 4), CH), (200, 30, 30))
    for k in range(L[2]):
        n = L[0] + L[1] * k
        if n >= len(F): break
        f = dict(F[n]); f['cap'] = ''; me = ([q[1] for q in f['s'] if q[0] in ('run', 'body', 'hurt')] or [f['cx']])[0]
        mid = f.get('hx', None)
        im = picture(f, PPM, me, .16).convert('RGB'); x0 = (W - CW) // 2; im = im.crop((x0, H - CH, x0 + CW, H)); label(im, '%s %d' % (name[:8], n), small, 4, 4); row.paste(im, (k * (CW + 4), 0))
    rows.append(row)
o = Image.new('RGB', (rows[0].width, sum(r.height + 6 for r in rows)), (200, 30, 30)); y = 0
for r in rows: o.paste(r, (0, y)); y += r.height + 6
o.save(out); print(o.size)
