# the picture for the user, version 23: the white cut before and now.  still23.py <out>
import sys, json
out = sys.argv[1]; exec(open('yoru/film_draw.py').read().split('LIST = []')[0]); W, H = 1284, 576; w, h = 960, 430
def row(film, L):
    F = json.load(open('yoru/film/%s.json' % film)); r = Image.new('RGB', (len(L) * (w + 6) - 6, h), (15, 15, 20))
    for k, n in enumerate(L): f = dict(F[n]); f['cap'] = ''; r.paste(picture(f, 60, f.get('cx', 0), f.get('low', 0)).convert('RGB').resize((w, h), Image.LANCZOS), (k * (w + 6), 0))
    return r
R = [('Before: the white cut on a black ground', row('w22', [105, 126])), ('Now: only the white world, and everything in it is black', row('n23w', [105, 126]))]
o = Image.new('RGB', (R[0][1].width, sum(r.height + 48 for _, r in R)), (15, 15, 20)); y = 0
for cap, r in R: label(o, cap, small, 8, y + 3); o.paste(r, (0, y + 44)); y += r.height + 48
label(o, 'drawn in my test world, not in the game', small, 14, o.height - 46, True); o.save(out); print(o.size)
