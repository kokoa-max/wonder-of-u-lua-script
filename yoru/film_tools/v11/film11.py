# the clip of version 11: film11.py <outdir> <part> <parts>   |   film11.py count   |   film11.py sheet <out> <0..1>   |   film11.py still <out>
import sys, json, os
exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
for k in range(1, 8): TEX['old_flow%d' % k] = Image.open('/home/user/yoru/previous/sent_10/textures/flow%d.png' % k).convert('RGBA')
#        scene, from, to, times (slow), pixels a metre, middle, ground, caption
SHOTS = [("before", 60, 180, 1, 250, None, .22, "Before"), ("aura2", 12, 270, 1, 250, None, .22, "Now: a glow, and more yellow"), ("night", 200, 350, 1, 250, None, .22, "The same on a dark map"), ("walk2", 14, 134, 1, 250, None, .22, "Walking"), ("run2", 30, 140, 1, 250, None, .22, "Running"),
         ("slash2", 20, 120, 1, 240, None, .25, "SLASH"), ("storm2", 50, 190, 1, 190, None, .25, "AIR CUTS"), ("wake", 128, 250, 1, 240, None, .22, "Waking up in the second form")]
FILMS = {s: json.load(open('yoru/film/%s.json' % s)) for s in {q[0] for q in SHOTS if q[0] not in ('before', 'night')}}
FILMS['before'] = [dict(f, s=[['old_' + q[0]] + list(q[1:]) if q[0].startswith('flow') else q for q in f['s']]) for f in json.load(open('yoru/film/aura2_v10.json'))]; FILMS['night'] = FILMS['aura2']
_posts = posts
def posts(cx, ppm, low):                                  # (the dark map: the same room at night)
    im, gy = _posts(cx, ppm, low); return (Image.fromarray((np.asarray(im, float) * (.21, .22, .30)).astype('uint8')) if NIGHT else im), gy
NIGHT = False
LIST = [(k, i, n) for k, q in enumerate(SHOTS) for i in range(q[1], min(q[2], len(FILMS[q[0]]))) for n in range(q[3])]
def shot(k, i):
    global NIGHT
    s, _, _, slow, ppm, cx, low, cap = SHOTS[k]; f = dict(FILMS[s][i]); NIGHT = s == 'night'; im = picture(f, ppm, f['cx'] if cx is None else cx, low)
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
        if last != (k, i): im = shot(k, i); last = (k, i)
        im.save('%s/%05d.jpg' % (out, j), quality=94)
