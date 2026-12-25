# the clip for the user, version 25: what may not come back turns white, and the slash of the WHITE CUT takes it away. clip25.py count | <outdir> <part> <parts> | still <out.png>
import sys, json, os
args = sys.argv[1:]; M = json.load(open('yoru/film/n25b.mark.json')); one, crate, three = M['one'], M['crate'], M['three']; MH = json.load(open('yoru/film/n25h.mark.json'))
exec(open('yoru/film_draw.py').read().split('LIST = []')[0]); W, H = 1284, 576
FF = {'b': json.load(open('yoru/film/n25b.json')), 'h': json.load(open('yoru/film/n25h.json'))}; F = FF['b']; SLOW, S0, S1 = 4, one - 2, one + 44
def words(n):
    if n < one: return "WHITE CUT erases a melon and a crate"
    if n < crate: return "a new melon is spawned"
    if n < three: return "a new crate"
    return "three more melons"
JOBS = [('b', n, words(n), 1) for n in range(12, len(F))] + [('h', n, "he had cut a wooden board, too: a new house", 1) for n in range(MH['house'] - 14, min(len(FF['h']), MH['house'] + 78))] + [('b', n, "the melon again, 4 times slower", SLOW) for n in range(S0, S1)]
TOTAL = sum(j[3] for j in JOBS)
def draw(n, w='b'): f = dict(FF[w][n]); f['cap'] = ''; return picture(f, f['z'], f.get('cx', 0), f.get('low', 0)).convert('RGB')
if args[0] == 'count': print(TOTAL, 'pictures', round(TOTAL / 60, 1), 's'); sys.exit()
if args[0] == 'still':
    I = []
    has = lambda n, k: any(z[0].startswith(k) and z[7] > .5 for z in F[n]['s'])
    white = next(k for k in range(60) if has(one + k, 'wmelon')); cut = next(k for k in range(white, 90) if has(one + k, 'wcut')); away = next(k for k in range(cut, 90) if not has(one + k, 'wmelon')); print('white after', white, 'slash after', cut, 'gone after', away, 'pictures')
    for k, t in ((0, "0.00 s: spawned again"), (white + 3, "%.2f s: white" % ((white + 3) / 60)), (cut + 1, "%.2f s: the white cut's slash" % ((cut + 1) / 60)), (away + 40, "%.2f s: gone" % ((away + 40) / 60))):
        im = draw(one + k).crop((330, 0, 1284, 576)); label(im, t, big, 16, 14); I.append(im.resize((716, 432), Image.LANCZOS))
    s = Image.new('RGB', (716 * 2 + 12, 432 * 2 + 12), (18, 18, 24)); [s.paste(im, (i % 2 * 728, i // 2 * 444)) for i, im in enumerate(I)]; s.save(args[1]); print(s.size); sys.exit()
out, part, parts = args[0], int(args[1]), int(args[2]); os.makedirs(out, exist_ok=True); at = 0
for j, (w_, n, t, k) in enumerate(JOBS):
    if j % parts == part:
        im = draw(n, w_); label(im, t, small, 14, 12); label(im, 'my test world, not the game', small, 14, H - 44)
        for q in range(k): im.save('%s/%05d.jpg' % (out, at + q), quality=93)
    at += k
