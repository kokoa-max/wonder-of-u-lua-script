# the clip of version 6: film6.py <outdir> <part> <parts>   |   film6.py count   |   film6.py sheet <out> <0..1>
import sys, json, os
exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
BTN = '/home/user/yoru/textures/buttons/'
#        scene, from, to, times (slow), pixels a metre, middle, ground, button, caption
SHOTS = [("walk", 6, 128, 1, 300, None, .30, None, "First form: he walks faster now"), ("walk2", 6, 128, 1, 300, None, .32, None, "Second form: a little faster still"),
         ("storm2", 6, 385, 1, 84, 1.0, 1.5, "aircuts", "AIR CUTS: he only sits and glitches, the afterimages cut"), ("storm2", 128, 164, 4, 118, .6, .8, "aircuts", "AIR CUTS"),
         ("white", 0, 294, 1, 128, .6, .6, "white", "WHITE CUT (instead of STRINGS)"), ("white", 22, 176, 3, 128, .6, .6, "white", "WHITE CUT")]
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
