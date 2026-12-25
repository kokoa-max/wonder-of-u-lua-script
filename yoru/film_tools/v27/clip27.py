# the clip for the user, version 27: at 0 health he falls flat on his face. clip27.py count | <outdir> <part> <parts> | still <out.png> | sheet <out.png>
import sys, json, os
args = sys.argv[1:]; sys.argv = ['x']; exec(open('yoru/film_draw.py').read().split('LIST = []')[0]); W, H = 1284, 576
FILM = {k: json.load(open('yoru/film/%s.json' % k)) for k in ('b_shot', 'b_slash')}; M = json.load(open('yoru/film/b_shot.mark.json'))
def words(f, n):
    if f == 'b_slash': return "in the middle of SLASH: the sword slips out of his hand"
    if n < M['down']: return "his second form, almost no health left"
    if n < 100: return "0 health: he falls flat on his face"
    if n < M['button']: return "he spits blood, and there is blood all over him"
    return "any button brings him back"
JOBS = [('b_shot', n, words('b_shot', n), 1) for n in range(0, min(len(FILM['b_shot']), M['button'] + 96))]
JOBS += [('b_slash', n, words('b_slash', n), 1) for n in range(8, 150)]
JOBS += [('b_shot', n, "the fall 3 times slower", 3) for n in range(M['down'] + 6, M['down'] + 82)]
TOTAL = sum(j[3] for j in JOBS)
def draw(f, n): q = dict(FILM[f][n]); q['cap'] = ''; return picture(q, q['z'], q.get('cx', 0), q.get('low', 0)).convert('RGB')
if args[0] == 'count': print(TOTAL, 'pictures', round(TOTAL / 60, 1), 's', {k: len(v) for k, v in FILM.items()}); sys.exit()
if args[0] == 'sheet':
    N = [('b_shot', n) for n in (10, 30, 46, 58, 66, 74, 82, 90, 110, 134, 140, 186, 215, 262, 290, 312, 340, 380)] + [('b_slash', n) for n in (12, 20, 40, 60, 74, 84, 92, 110, 140)]
    s = Image.new('RGB', (5 * 390, 6 * 178), (18, 18, 24))
    for i, (f, n) in enumerate(N): im = draw(f, n); label(im, f[2:] + ' ' + str(n), small, 8, 6); s.paste(im.resize((384, 172), Image.LANCZOS), (i % 5 * 390, i // 5 * 178))
    s.save(args[1]); print(s.size); sys.exit()
if args[0] == 'still':
    I = []
    for f, n, t, z in (('b_shot', 36, "0 health: he coughs up blood", 0), ('b_shot', 73, "he falls", 0), ('b_shot', 139, "flat on his face, spitting blood", 520), ('b_shot', 290, "blood all over him, he stays down", 520)):
        q = dict(FILM[f][n]); q['cap'] = ''; im = picture(q, z or q['z'], .64 if z else q.get('cx', 0), .30 if z else q.get('low', 0)).convert('RGB'); label(im, t, big, 16, H - 62); I.append(im.resize((963, 432), Image.LANCZOS))
    s = Image.new('RGB', (963 * 2 + 12, 432 * 2 + 12), (18, 18, 24)); [s.paste(im, (i % 2 * 975, i // 2 * 444)) for i, im in enumerate(I)]; label(s, 'my test world, not the game', small, 10, 8, True); s.save(args[1]); print(s.size); sys.exit()
out, part, parts = args[0], int(args[1]), int(args[2]); os.makedirs(out, exist_ok=True); at = 0
for j, (f, n, t, k) in enumerate(JOBS):
    if j % parts == part:
        im = draw(f, n); label(im, t, small, 14, 12); label(im, 'my test world, not the game', small, 14, H - 44)
        for q in range(k): im.save('%s/%05d.jpg' % (out, at + q), quality=93)
    at += k
