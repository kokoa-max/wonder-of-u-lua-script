# the clip of version 15: film15.py <outdir> <part> <parts>   |   film15.py count   |   film15.py sheet <out> <0..1>   |   film15.py still <out>
import sys, json, os
exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
for k in (1, 2): TEX['trail%d' % k] = Image.open('/home/user/yoru/previous/sent_14/textures/trail%d.png' % k).convert('RGBA')
TEX['old_spark'] = Image.open('/home/user/yoru/previous/sent_14/textures/spark.png').convert('RGBA')
#        scene, from, to, times (slow), pixels a metre, middle, ground, caption
SHOTS = [("aura2", 130, 330, 1, 255, None, .16, "The blue aura: a whirl like water round his feet"), ("walk2", 36, 150, 1, 240, None, .18, "Walking: it goes with him; a fine red line behind his eye"), ("run2", 50, 130, 1, 240, None, .18, "Running"),
         ("draw", 22, 57, 4, 245, "me", .18, "DRAW: a glint of light on his sword"), ("draw", 22, 110, 1, 200, None, .22, "DRAW"),
         ("slash2", 14, 50, 3, 235, "me", .18, "SLASH"), ("slash2", 8, 150, 1, 200, None, .22, "SLASH"),
         ("draw2", 28, 42, 4, 215, "me", .18, "RAMPAGE"), ("draw2", 22, 125, 1, 190, None, .22, "RAMPAGE"), ("storm2", 30, 130, 1, 190, None, .25, "AIR CUTS"), ("storm2", 262, 330, 1, 190, None, .25, "AIR CUTS, the end"),
         ("wake", 130, 250, 1, 220, None, .22, "Waking up in the second form")]
FILMS = {s: json.load(open('yoru/film/%s.json' % s)) for s in {q[0] for q in SHOTS if q[0] not in ('before', 'olddraw')}}
FILMS['before'] = json.load(open('yoru/film/before15/walk2.json')); FILMS['before_stand'] = json.load(open('yoru/film/before15/aura2.json')) if os.path.exists('yoru/film/before15/aura2.json') else None
FILMS['olddraw'] = [dict(f, s=[['old_spark'] + list(q[1:]) if q[0] == 'spark' else q for q in f['s']]) for f in json.load(open('yoru/film/before15/draw.json'))]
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
