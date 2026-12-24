# the clip of version 16: film16.py <outdir> <part> <parts>   |   film15.py count   |   film15.py sheet <out> <0..1>   |   film15.py still <out>
import sys, json, os
exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
#        scene, from, to, times (slow), pixels a metre, middle, ground, caption
SHOTS = [("aura2", 40, 240, 1, 250, None, .16, "The golden aura burns like fire"), ("walk2", 30, 150, 1, 235, None, .18, "Walking: his arm swings along"),
         ("hurtwalk2", 0, 140, 1, 225, None, .18, "A hit stops him, then he walks on"),
         ("storm2", 30, 330, 1, 158, 0, .25, "AIR CUTS: right around him, 160 cuts"),
         ("white", 10, 290, 1, 128, .6, .6, "WHITE CUT: things are gone, too"),
         ("last2", 128, 500, 1, 90, .6, .6, "Every third WHITE CUT: his last attack"),
         ("run2", 50, 130, 1, 235, None, .18, "Running")]
FILMS = {s: json.load(open('yoru/film/%s.json' % s)) for s in {q[0] for q in SHOTS if q[0] not in ('before', 'olddraw')}}
NIGHT = False
LIST = [(k, i, n) for k, q in enumerate(SHOTS) for i in range(q[1], min(q[2], len(FILMS[q[0]]))) for n in range(q[3])]
def shot(k, i):
    global NIGHT
    s, _, _, slow, ppm, cx, low, cap = SHOTS[k]; f = dict(FILMS[s][i]); NIGHT = s == 'night'; im = picture(f, ppm, ([q[1] for q in f['s'] if q[0] == 'body'] or [f['cx']])[0] if cx == 'me' else f['cx'] if cx is None else cx, low)
    label(im, cap + ("   (slow motion)" if slow > 1 else ""), big, 24, 20); label(im, "my test world, not the game", small, 20, H - 56, True); return im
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
        if len(sys.argv) > 4 and k != int(sys.argv[4]): continue          # only this shot
        if last != (k, i): im = shot(k, i); last = (k, i)
        im.save('%s/%05d.jpg' % (out, j), quality=94)
