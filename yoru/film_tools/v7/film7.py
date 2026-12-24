# the clip of version 7: film7.py <outdir> <part> <parts>   |   film7.py count   |   film7.py sheet <out> <0..1>
import sys, json, os
exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
BTN = '/home/user/yoru/textures/buttons/'
#        scene, from, to, times (slow), pixels a metre, middle, ground, button, caption
SHOTS = [("hurt", 12, 82, 1, 330, None, .30, None, "Hurt: two frames"), ("hurt", 28, 62, 5, 330, None, .30, None, "Hurt: two frames"),
         ("hurtwalk", 6, 140, 1, 300, None, .30, None, "He can walk on while he is hit"), ("hurtsword", 14, 62, 3, 330, None, .30, None, "With the sword in his hand"),
         ("hurt2", 12, 82, 1, 330, None, .30, None, "Second form"), ("hurt2", 28, 62, 4, 330, None, .30, None, "Second form"), ("hurtgun2", 6, 120, 1, 330, None, .30, None, "Under constant fire")]
FILMS = {s: json.load(open('yoru/film/%s.json' % s)) for s in {q[0] for q in SHOTS}}
LIST = [(k, i, n) for k, q in enumerate(SHOTS) for i in range(q[1], min(q[2], len(FILMS[q[0]]))) for n in range(q[3])]
ICON = {b: Image.open(BTN + b + '.png').convert('RGBA').resize((132, 132), Image.LANCZOS) for b in {q[7] for q in SHOTS if q[7]}}
def shot(k, i):
    s, _, _, slow, ppm, cx, low, b, cap = SHOTS[k]; im = picture(FILMS[s][i], ppm, FILMS[s][i]['cx'] if cx is None else cx, low); t = cap + ("   (slow motion)" if slow > 1 else ""); x = 24
    if b: im.paste(ICON[b], (14, 8), ICON[b]); x = 152
    label(im, t, big, x, 46 if b else 20); label(im, "my test world, not the game", small, 20, H - 56, True); return im
if __name__ == "__main__":
    if sys.argv[1] == "count":
        print(len(LIST), "pictures =", round(len(LIST) / 60, 1), "s", {s: len(f) for s, f in FILMS.items()}); sys.exit()
    if sys.argv[1] == "sheet":              # one picture out of the middle of every shot
        o = Image.new('RGB', (3 * 644, ((len(SHOTS) + 2) // 3) * 364))
        for k, q in enumerate(SHOTS): o.paste(shot(k, int(q[1] + (min(q[2], len(FILMS[q[0]])) - q[1]) * float(sys.argv[3]))).resize((640, 360)), ((k % 3) * 644, (k // 3) * 364))
        o.save(sys.argv[2]); sys.exit()
    out, a, n = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); os.makedirs(out, exist_ok=True); last, im = None, None
    for j, (k, i, _) in enumerate(LIST):
        if ((k * 1000 + i) // 6) % n != a: continue
        if last != (k, i): im = shot(k, i); last = (k, i)
        im.save('%s/%05d.jpg' % (out, j), quality=94)
