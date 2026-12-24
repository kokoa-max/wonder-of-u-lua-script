# wide pictures of a film with a fixed camera: wide.py <out> <film> <n,n,...> <cx> <ppm> <cw> <ch> <columns>
import sys, json
out, name, L = sys.argv[1], sys.argv[2], [int(v) for v in sys.argv[3].split(',')]; CX = float(sys.argv[4]); PPM, CW, CH, cols = [int(v) for v in sys.argv[5:9]]
exec(open('yoru/film_draw.py').read().split('LIST = []')[0]); F = json.load(open('yoru/film/%s.json' % name)); I = []
for n in L:
    f = dict(F[n]); f['cap'] = ''; im = picture(f, PPM, CX, .3).convert('RGB'); x0 = (W - CW) // 2; im = im.crop((x0, H - CH, x0 + CW, H)); label(im, '%d' % n, small, 4, 4); I.append(im)
r = (len(I) + cols - 1) // cols; o = Image.new('RGB', (cols * (CW + 4), r * (CH + 4)), (200, 30, 30))
for k, i in enumerate(I): o.paste(i, (k % cols * (CW + 4), k // cols * (CH + 4)))
o.save(out); print(o.size)
