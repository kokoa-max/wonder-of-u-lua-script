# the clip for the user, version 24: what he has erased cannot come back. clip24.py count | <outdir> <part> <parts> | still <out.png>
import sys, json, os
args = sys.argv[1:]; M = json.load(open('yoru/film/n24b.mark.json')); one, crate, three = M['one'], M['crate'], M['three']
exec(open('yoru/film_draw.py').read().split('LIST = []')[0]); W, H = 1284, 576
F = json.load(open('yoru/film/n24b.json')); SLOW, S0, S1 = 4, one - 2, one + 44
def words(n):
    if n < one: return "WHITE CUT erases a melon and a crate"
    if n < crate: return "a new melon is spawned"
    if n < three: return "a new crate"
    return "three more melons"
JOBS = [(n, words(n), 1) for n in range(12, len(F))] + [(n, "the same, 4 times slower", SLOW) for n in range(S0, S1)]
TOTAL = sum(j[2] for j in JOBS)
def draw(n): f = dict(F[n]); f['cap'] = ''; return picture(f, f['z'], f.get('cx', 0), f.get('low', 0)).convert('RGB')
if args[0] == 'count': print(TOTAL, 'pictures', round(TOTAL / 60, 1), 's'); sys.exit()
if args[0] == 'still':
    I = []
    # (the moments are taken from the film: first picture with a black melon, first picture without it)
    mel = lambda n: [z for z in F[n]['s'] if z[0].startswith('melon:')]
    black = next(k for k in range(60) if mel(one + k) and all(z[6] != 1 and max(z[6]) < .05 for z in mel(one + k))); away = next(k for k in range(black, 90) if not mel(one + k)); print('black after', black, 'gone after', away, 'pictures')
    for k, t in ((0, "0.00 s: spawned again"), (black + 1, "%.2f s: black" % ((black + 1) / 60)), (away + 3, "%.2f s: cut away" % ((away + 3) / 60)), (away + 44, "%.2f s: gone" % ((away + 44) / 60))):
        im = draw(one + k).crop((330, 0, 1284, 576)); label(im, t, big, 16, 14); I.append(im.resize((716, 432), Image.LANCZOS))
    s = Image.new('RGB', (716 * 2 + 12, 432 * 2 + 12), (18, 18, 24)); [s.paste(im, (i % 2 * 728, i // 2 * 444)) for i, im in enumerate(I)]; s.save(args[1]); print(s.size); sys.exit()
out, part, parts = args[0], int(args[1]), int(args[2]); os.makedirs(out, exist_ok=True); at = 0
for j, (n, t, k) in enumerate(JOBS):
    if j % parts == part:
        im = draw(n); label(im, t, small, 14, 12); label(im, 'my test world, not the game', small, 14, H - 44)
        for q in range(k): im.save('%s/%05d.jpg' % (out, at + q), quality=93)
    at += k
