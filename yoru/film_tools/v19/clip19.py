# the clip for the user, version 19: the run. clip19.py count | <outdir> <part> <parts> | sheet <out>
import sys, json, os
#        film, from, to, times, pixels a metre, caption
SHOTS = [("n19_run", 34, 200, 1, 215, "RUN, real speed"), ("n19_run", 45, 100, 4, 215, "RUN, 4 times slower"), ("n19_run2", 34, 200, 1, 215, "RUN in his second form"), ("n19_runturn", 20, 118, 1, 190, "Turning round in the run")]
LIST = [(k, i, n) for k, q in enumerate(SHOTS) for i in range(q[1], q[2]) for n in range(q[3])]
if sys.argv[1] == 'count': print(len(LIST), 'pictures', round(len(LIST) / 60, 1), 's'); sys.exit()
exec(open('yoru/film_draw.py').read().split('LIST = []')[0]); W, H = 1284, 576; FILMS = {q[0]: json.load(open('yoru/film/%s.json' % q[0])) for q in SHOTS}
# the camera glides along with him evenly (the mean of where he is over one push), so that his stretching to the front and to the back can be seen
WAY = {}
for s, F in FILMS.items():
    X = [([q[1] for q in f['s'] if q[0] in ('run', 'body', 'hurt')] or [f['cx']])[0] for f in F]
    WAY[s] = [sum(X[max(0, i - 11):i + 12]) / len(X[max(0, i - 11):i + 12]) for i in range(len(X))]
def shot(k, i):
    s, _, _, _, ppm, cap = SHOTS[k]; f = dict(FILMS[s][i]); f['cap'] = ''; im = picture(f, ppm, WAY[s][i], .18).convert('RGB'); im = im.crop((0, im.height - H, W, im.height)) if im.height > H else im
    label(im, cap, small, 14, 12); label(im, 'my test world, not the game', small, 14, H - 44); return im
if sys.argv[1] == 'sheet':
    o = Image.new('RGB', (2 * 644, 4 * 292)); P = [(0, 60), (0, 70), (0, 80), (1, 48), (2, 48), (2, 72), (3, 60), (3, 84)]
    for n, (k, i) in enumerate(P): o.paste(shot(k, i).resize((640, 287)), (n % 2 * 644, n // 2 * 292))
    o.save(sys.argv[2]); print(o.size); sys.exit()
out, a, n = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); os.makedirs(out, exist_ok=True); last, im = None, None
for j, (k, i, _) in enumerate(LIST):
    if (k * 1000 + i) % n != a: continue
    if last != (k, i): im = shot(k, i); last = (k, i)
    im.save('%s/%05d.jpg' % (out, j), quality=93)
