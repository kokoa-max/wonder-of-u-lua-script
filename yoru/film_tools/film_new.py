# a short clip of chosen moves, with the button that was pressed: film_new.py <outdir> <part> <parts>
import sys, json, os
exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
BTN = '/home/user/yoru/textures/buttons/'
#        scene, from, to, times (slow), pixels a metre, middle, ground, button, caption
SHOTS = [("slash", 0, 123, 1, 222, 2.25, .36, "slash", "SLASH"), ("slash", 24, 76, 3, 330, 2.55, .42, "slash", "SLASH"),
         ("dash", 6, 100, 1, 134, 3.6, 1.45, "dash", "DASH"), ("dash", 26, 58, 4, 215, 4.0, .75, "dash", "DASH"),
         ("draw", 0, 185, 1, 134, 3.6, 1.45, "draw", "DRAW"), ("draw", 124, 154, 5, 262, 4.2, .62, "draw", "DRAW"),
         ("storm", 0, 215, 1, 190, 2.75, .5, "storm", "STORM"), ("dodge", 20, 120, 1, 215, 2.05, .36, None, "He dodges by himself")]
FILMS = {s: json.load(open('yoru/film/%s.json' % s)) for s in {q[0] for q in SHOTS}}
LIST = [(k, i, n) for k, q in enumerate(SHOTS) for i in range(q[1], min(q[2], len(FILMS[q[0]]))) for n in range(q[3])]
ICON = {b: Image.open(BTN + b + '.png').convert('RGBA').resize((132, 132), Image.LANCZOS) for b in {q[7] for q in SHOTS if q[7]}}
def shot(k, i):
    s, _, _, slow, ppm, cx, low, b, cap = SHOTS[k]; im = picture(FILMS[s][i], ppm, cx, low); t = cap + ("   (slow motion)" if slow > 1 else ""); x = 24
    if b: im.paste(ICON[b], (14, 8), ICON[b]); x = 152
    label(im, t, big, x, 46 if b else 20); label(im, "my test world, not the game", small, 20, H - 56, True); return im
if __name__ == "__main__":
    if sys.argv[1] == "count": print(len(LIST), "pictures =", round(len(LIST) / 60, 1), "s"); sys.exit()
    out, a, n = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); os.makedirs(out, exist_ok=True); last, im = None, None
    for j, (k, i, _) in enumerate(LIST):
        if ((k * 1000 + i) // 6) % n != a: continue
        if last != (k, i): im = shot(k, i); last = (k, i)
        im.save('%s/%05d.jpg' % (out, j), quality=94)
