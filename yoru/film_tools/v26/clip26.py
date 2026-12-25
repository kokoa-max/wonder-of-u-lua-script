# the clip for the user, version 26: weapons and machines go with the white cut, too. clip26.py count | <outdir> <part> <parts> | still <out.png>
import sys, json, os
args = sys.argv[1:]; sys.argv = ['x']; exec(open('yoru/v26/look26.py').read()); M = json.load(open('yoru/film/n26g.mark.json')); F = json.load(open('yoru/film/n26g.json')); cut, back, again = M['cut'], M['back'], M['again']
def words(n):
    if n < cut: return "a rifle in a melon's hand, guns on the ground, a chip, a sound box, a crate"
    if n < back - 30: return "WHITE CUT"
    if n < again: return "all of it is gone"
    return "a new rifle is spawned"
JOBS = [(n, words(n), 1) for n in range(0, len(F) - 24)] + [(n, "the new rifle again, 4 times slower", 4) for n in range(again - 2, again + 42)]
TOTAL = sum(j[2] for j in JOBS)
def draw(n): f = things(F[n]); f['cap'] = ''; return picture(f, f['z'], f.get('cx', 0), f.get('low', 0)).convert('RGB')
if args[0] == 'count': print(TOTAL, 'pictures', round(TOTAL / 60, 1), 's'); sys.exit()
if args[0] == 'still':
    I = []
    has = lambda n, k: any(z[0].startswith(k) and z[7] > .5 for z in F[n]['s'])
    black = cut + 100; white = next(n for n in range(again, again + 60) if has(n, 'night'))
    for n, t in ((30, "before"), (black, "WHITE CUT"), (again - 4, "all of it is gone"), (white + 5, "a new rifle: it turns white and goes, too")):
        im = draw(n); label(im, t, big, 16, 14); I.append(im.resize((963, 432), Image.LANCZOS))
    s = Image.new('RGB', (963 * 2 + 12, 432 * 2 + 12), (18, 18, 24)); [s.paste(im, (i % 2 * 975, i // 2 * 444)) for i, im in enumerate(I)]; s.save(args[1]); print(s.size); sys.exit()
out, part, parts = args[0], int(args[1]), int(args[2]); os.makedirs(out, exist_ok=True); at = 0
for j, (n, t, k) in enumerate(JOBS):
    if j % parts == part:
        im = draw(n); label(im, t, small, 14, 12); label(im, 'my test world, not the game', small, 14, H - 44)
        for q in range(k): im.save('%s/%05d.jpg' % (out, at + q), quality=93)
    at += k
