# the clip of version 17: film17.py <outdir> <part> <parts>   |   film17.py count   |   film17.py sheet <out> <0..1>   |   film17.py still <out>
import sys, json, os
exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
#        scene, from, to, times (slow), pixels a metre, middle, ground, caption
SHOTS = [("run", 36, 130, 1, 235, None, .18, "RUN: one still frame, stretched as he shoots along"), ("run", 46, 82, 3, 235, None, .18, "RUN"),
         ("runturn", 20, 110, 1, 190, None, .18, "He turns round in the run"), ("run2", 50, 130, 1, 235, None, .18, "RUN in his second form"),
         ("walk", 10, 110, 1, 235, None, .18, "Walking: a calm arm, the other hand on the scabbard"),
         ("hurt", 22, 128, 1, 250, None, .16, "A hit: one still frame"), ("hurt2", 24, 60, 3, 250, None, .16, "A hit in his second form"),
         ("runhit", 60, 107, 1, 235, None, .18, "A hit in the middle of a run"),
         ("slash2", 20, 156, 1, 150, None, .22, "Blood flies out in a fan")]
FILMS = {s: json.load(open('yoru/film/%s.json' % s)) for s in {q[0] for q in SHOTS if q[0] not in ('before', 'olddraw')}}
NIGHT = False
LIST = [(k, i, n) for k, q in enumerate(SHOTS) for i in range(q[1], min(q[2], len(FILMS[q[0]]))) for n in range(q[3])]
def shot(k, i):
    global NIGHT
    s, _, _, slow, ppm, cx, low, cap = SHOTS[k]; f = dict(FILMS[s][i]); NIGHT = s == 'night'; im = picture(f, ppm, ([q[1] for q in f['s'] if q[0] in ('body', 'run', 'hurt')] or [f['cx']])[0] if cx == 'me' else f['cx'] if cx is None else cx, low)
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
