# a short clip of chosen moves, with the button that was pressed: film_new.py <outdir> <part> <parts>
import sys, json, os
exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
BTN = '/home/user/yoru/textures/buttons/'
#        scene, from, to, times (slow), pixels a metre, middle, ground, button, caption
SHOTS = [("walk", 0, 150, 1, 300, None, .32, None, "He walks: calm, his hand hangs loose"),
         ("run", 0, 223, 1, 262, None, .34, "run", "RUN: the same walk, only much faster"),
         ("slash", 0, 123, 1, 190, 2.6, .40, "slash", "SLASH: three cuts with one hand"), ("slash", 26, 100, 4, 190, 2.6, .40, "slash", "SLASH: three cuts with one hand"),
         ("dash", 6, 100, 1, 134, 3.6, 1.45, "dash", "DASH"), ("dash", 26, 66, 4, 160, 3.9, 1.0, "dash", "DASH"),
         ("draw", 0, 185, 1, 134, 3.6, 1.45, "draw", "DRAW: the huge cut"), ("draw", 53, 98, 3, 134, 3.7, 1.45, "draw", "DRAW: the huge cut"), ("draw", 131, 158, 4, 200, 4.3, .9, "draw", "DRAW: the huge cut"),
         ("storm", 0, 297, 1, 52, .6, 2.6, "storm", "STORM: everybody within 12 metres"), ("storm", 40, 100, 3, 72, 0, 1.6, "storm", "STORM: everybody within 12 metres"), ("storm", 184, 250, 4, 72, 0, 1.6, "storm", "STORM: everybody within 12 metres"),
         ("dodge", 20, 120, 1, 215, 2.05, .36, None, "He dodges by himself")]
FILMS = {s: json.load(open('yoru/film/%s.json' % s)) for s in {q[0] for q in SHOTS}}
LIST = [(k, i, n) for k, q in enumerate(SHOTS) for i in range(q[1], min(q[2], len(FILMS[q[0]]))) for n in range(q[3])]
ICON = {b: Image.open(BTN + b + '.png').convert('RGBA').resize((132, 132), Image.LANCZOS) for b in {q[7] for q in SHOTS if q[7]}}
def shot(k, i):
    s, _, _, slow, ppm, cx, low, b, cap = SHOTS[k]; im = picture(FILMS[s][i], ppm, FILMS[s][i]['cx'] if cx is None else cx, low); t = cap + ("   (slow motion)" if slow > 1 else ""); x = 24
    if b: im.paste(ICON[b], (14, 8), ICON[b]); x = 152
    label(im, t, big, x, 46 if b else 20); label(im, "my test world, not the game", small, 20, H - 56, True); return im
if __name__ == "__main__":
    if sys.argv[1] == "count": print(len(LIST), "pictures =", round(len(LIST) / 60, 1), "s"); sys.exit()
    out, a, n = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); os.makedirs(out, exist_ok=True); last, im = None, None
    for j, (k, i, _) in enumerate(LIST):
        if ((k * 1000 + i) // 6) % n != a: continue
        if last != (k, i): im = shot(k, i); last = (k, i)
        im.save('%s/%05d.jpg' % (out, j), quality=94)
