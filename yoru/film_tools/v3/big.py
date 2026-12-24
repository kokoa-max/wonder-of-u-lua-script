# single filmed pictures, large, in one sheet: big.py <out> <scene:picture[:pixels a metre[:middle x]]> ...
import sys, json, os
ARG = sys.argv[1:]; exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
I = []
for a in ARG[1:]:
    q = a.split(':'); s = q[0]; F = json.load(open('yoru/film/%s.json' % s)); ppm, cx, low, _ = VIEW[s]
    ppm = float(q[2]) if len(q) > 2 and q[2] else ppm; cx = float(q[3]) if len(q) > 3 else cx; i = int(q[1])
    im = picture(F[i], ppm, F[i]["cx"] if cx is None else cx, low).resize((1000, 562), Image.LANCZOS); ImageDraw.Draw(im).text((8, 6), a, font=small, fill=(255, 220, 90)); I.append(im)
co = 2 if len(I) > 1 else 1; o = Image.new('RGB', (co * 1000, -(-len(I) // co) * 562))
for k, im in enumerate(I): o.paste(im, ((k % co) * 1000, (k // co) * 562))
o.save(ARG[0]); print(o.size)
