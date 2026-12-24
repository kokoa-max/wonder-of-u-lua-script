# the clip for the user, version 20: the cuts of SLASH. clip20.py count | <outdir> <part> <parts> | sheet <out>
import sys, json, os
#        film, from, to, times, pixels a metre, caption
SHOTS = [("n_three", 8, 285, 1, 160, "SLASH three times, real speed"), ("n_three", 14, 92, 4, 160, "The first one, 4 times slower"), ("n_three", 110, 190, 3, 160, "The second one, 3 times slower"),
         ("n_three2", 8, 140, 1, 130, "SLASH in his second form, real speed"), ("n_three2", 12, 138, 3, 130, "His second form, 3 times slower")]
LIST = [(k, i, n) for k, q in enumerate(SHOTS) for i in range(q[1], q[2]) for n in range(q[3])]
if sys.argv[1] == 'count': print(len(LIST), 'pictures', round(len(LIST) / 60, 1), 's'); sys.exit()
exec(open('yoru/film_draw.py').read().split('LIST = []')[0]); W, H = 1284, 576; FILMS = {q[0]: json.load(open('yoru/film/%s.json' % q[0])) for q in SHOTS}
def shot(k, i):
    s, _, _, _, ppm, cap = SHOTS[k]; f = dict(FILMS[s][i]); f['cap'] = ''; im = picture(f, ppm, f['cx'], f['low'] * .9).convert('RGB'); im = im.crop((0, im.height - H, W, im.height)) if im.height > H else im
    label(im, cap, small, 14, 12); label(im, 'my test world, not the game', small, 14, H - 44); return im
if sys.argv[1] == 'sheet':
    P = [(0, 20), (0, 44), (0, 74), (1, 30), (2, 119), (2, 140), (3, 40), (3, 118), (4, 56), (4, 128)]; o = Image.new('RGB', (2 * 644, 5 * 292))
    for n, (k, i) in enumerate(P): o.paste(shot(k, i).resize((640, 287)), (n % 2 * 644, n // 2 * 292))
    o.save(sys.argv[2]); print(o.size); sys.exit()
out, a, n = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); os.makedirs(out, exist_ok=True); last, im = None, None
for j, (k, i, _) in enumerate(LIST):
    if (k * 1000 + i) % n != a: continue
    if last != (k, i): im = shot(k, i); last = (k, i)
    im.save('%s/%05d.jpg' % (out, j), quality=93)
