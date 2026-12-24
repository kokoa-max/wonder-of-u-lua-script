# the pictures of a film in which something of SLASH is at its strongest, one after the other: pick.py <out> <film> [columns] [ppm] [cw] [ch] [every]
import sys, json
out, name = sys.argv[1], sys.argv[2]; cols, PPM, CW, CH, EV = [int(v) for v in (sys.argv[3:8] + ['8', '78', '300', '290', '4'][len(sys.argv[3:8]):])]
exec(open('yoru/film_draw.py').read().split('LIST = []')[0]); F = json.load(open('yoru/film/%s.json' % name)); I = []; last = -99
for n, f in enumerate(F):
    on = [q for q in f['s'] if q[0] in ('inkA', 'inkB', 'beam', 'line', 'ring') and q[7] > .5]
    if not on or n - last < EV: continue
    last = n; f = dict(f); f['cap'] = ''; me = ([q[1] for q in f['s'] if q[0] in ('body', 'run', 'hurt')] or [f['cx']])[0]
    left = name.startswith('l_'); im = picture(f, PPM, me + (-.75 if left else .75), .22).convert('RGB'); x0 = (W - CW) // 2; im = im.crop((x0, H - CH, x0 + CW, H)); label(im, '%d' % n, small, 4, 4); I.append(im)
r = (len(I) + cols - 1) // cols; o = Image.new('RGB', (cols * (CW + 4), r * (CH + 4)), (200, 30, 30))
for k, i in enumerate(I): o.paste(i, (k % cols * (CW + 4), k // cols * (CH + 4)))
o.save(out); print(o.size, len(F), len(I))
