# the picture for the user, version 19: one push of the run, before and now: still19.py <out>
import sys, json
out = sys.argv[1]; exec(open('yoru/film_draw.py').read().split('LIST = []')[0]); PPM, CW, CH = 200, 470, 300
def row(name, L, way):
    F = json.load(open('yoru/film/%s.json' % name)); X = [([q[1] for q in f['s'] if q[0] in ('run', 'body', 'hurt')] or [f['cx']])[0] for f in F]; r = Image.new('RGB', (len(L) * (CW + 6) - 6, CH), (15, 15, 20))
    for k, n in enumerate(L):
        f = dict(F[n]); f['cap'] = ''; mid = sum(X[n - 11:n + 12]) / 23; im = picture(f, PPM, mid, .16).convert('RGB'); x0 = (W - CW) // 2; r.paste(im.crop((x0, H - CH, x0 + CW, H)), (k * (CW + 6), 0))
    return r
L = [62, 66, 70, 78]
R = [("Before (version 18): flat and tall, up and down", row('sm18_run', L, 0)), ("Now: long and short, to the front and to the back, always the same height", row('n19_run', L, 0)), ("The same in his second form", row('n19_run2', [58, 62, 66, 74], 0))]
o = Image.new('RGB', (R[0][1].width, sum(r.height + 46 for _, r in R)), (15, 15, 20)); y = 0
for cap, r in R:
    label(o, cap, small, 8, y + 2); o.paste(r, (0, y + 42)); y += r.height + 46
label(o, 'drawn in my test world, not in the game', small, 14, o.height - 42, True); o.save(out); print(o.size)
