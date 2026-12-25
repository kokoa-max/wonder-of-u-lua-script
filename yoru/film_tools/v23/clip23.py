# the clip for the user, version 23: the white cut in the white world, real speed, then three times slower.  clip23.py count | <outdir> <part> <parts>
import sys, json, os
args = sys.argv[1:]; A0, A1, B0, B1, SLOW = 12, 235, 95, 186, 3
total = (A1 - A0) + (B1 - B0) * SLOW
if args[0] == 'count': print(total, 'pictures', round(total / 60, 1), 's'); sys.exit()
exec(open('yoru/film_draw.py').read().split('LIST = []')[0]); W, H = 1284, 576
out, part, parts = args[0], int(args[1]), int(args[2]); F = json.load(open('yoru/film/n23w.json')); os.makedirs(out, exist_ok=True)
for n in range(A0, A1):
    if n % parts != part: continue
    f = dict(F[n]); f['cap'] = ''; im = picture(f, 60, f.get('cx', 0), f.get('low', 0)).convert('RGB'); a = im.copy()
    label(a, 'WHITE CUT, real speed', small, 14, 12); label(a, 'my test world, not the game', small, 14, H - 44); a.save('%s/%05d.jpg' % (out, n - A0), quality=93)
    if B0 <= n < B1:
        label(im, 'the same, 3 times slower', small, 14, 12); label(im, 'my test world, not the game', small, 14, H - 44)
        for k in range(SLOW): im.save('%s/%05d.jpg' % (out, (A1 - A0) + (n - B0) * SLOW + k), quality=93)
