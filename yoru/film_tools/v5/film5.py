# the clip of the second phase, with the button that was pressed: film5.py <outdir> <part> <parts>   (or: film5.py count)
import sys, json, os
exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
BTN = '/home/user/yoru/textures/buttons/'
#        scene, from, to, times (slow), pixels a metre, middle, ground, button, caption
SHOTS = [("walk", 20, 128, 1, 300, None, .30, None, "First form. He walks with straight legs, the robe hangs calmly"), ("run", 60, 140, 1, 250, None, .32, "run", "RUN: the same, only much faster"),
         ("wake", 0, 258, 1, 300, None, .34, "PANEL", "Health at 0: he changes, and so do the buttons"),
         ("stand2", 0, 96, 1, 265, None, .34, None, "The aura, the blood, glitches all the time"),
         ("walk2", 0, 110, 1, 300, None, .32, None, "His eye leaves a red trail"), ("run2", 30, 170, 1, 250, None, .34, "run", "RUN"),
         ("slash2", 6, 150, 1, 88, 6.0, 1.3, "slash", "SLASH: five cuts, then two that fly far"), ("slash2", 104, 140, 4, 88, 7.0, 1.3, "slash", "SLASH: five cuts, then two that fly far"),
         ("dash2", 8, 128, 1, 112, 5.0, 1.3, "dash", "DASH: through everybody, and back again"),
         ("draw2", 8, 206, 1, 105, 1.4, 1.5, "rampage", "RAMPAGE (instead of DRAW)"), ("draw2", 44, 80, 4, 105, 1.4, 1.5, "rampage", "RAMPAGE (instead of DRAW)"),
         ("storm2", 10, 385, 1, 84, 1.0, 1.5, "aircuts", "AIR CUTS (instead of STORM)"),
         ("strings", 8, 380, 1, 96, 0, 1.35, "strings", "STRINGS"), ("strings", 30, 62, 4, 120, .5, 1.0, "strings", "STRINGS: loose red threads"), ("strings", 170, 206, 4, 96, 0, 1.35, "strings", "STRINGS: dozens of cuts at a time")]
FILMS = {s: json.load(open('yoru/film/%s.json' % s)) for s in {q[0] for q in SHOTS}}
LIST = [(k, i, n) for k, q in enumerate(SHOTS) for i in range(q[1], min(q[2], len(FILMS[q[0]]))) for n in range(q[3])]
ICON = {b: Image.open(BTN + b + '.png').convert('RGBA').resize((132, 132), Image.LANCZOS) for b in {q[7] for q in SHOTS if q[7] and q[7] != "PANEL"}}
# the panel as it is on the screen, its right half: { button: place and size }, in the first and in the second form
AT = {"slash": (860, -300, 200), "jump": (645, -378, 150), "dash": (656, -206, 150), "draw": (762, -35, 150), "storm": (933, -66, 150), "run": (596, -52, 130), "auto": (925, 330, 120), "rampage": (762, -35, 150), "aircuts": (933, -66, 150), "strings": (862, 106, 150)}
ONLY = {"draw": 1, "storm": 1, "rampage": 2, "aircuts": 2, "strings": 2}; PAN = {}
def panel(form):
    if form not in PAN:
        k = H / 1080; o = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        for b, (x, y, s_) in AT.items():
            if ONLY.get(b, form) != form: continue
            q = Image.open(BTN + b + '.png').convert('RGBA'); n = round(s_ * k * q.width / 256); q = q.resize((n, n), Image.LANCZOS); o.alpha_composite(q, (int(W - (1205 - x) * k - n / 2), int(H / 2 - y * k - n / 2)))
        PAN[form] = o
    return PAN[form]
def shot(k, i):
    s, _, _, slow, ppm, cx, low, b, cap = SHOTS[k]; im = picture(FILMS[s][i], ppm, FILMS[s][i]['cx'] if cx is None else cx, low); t = cap + ("   (slow motion)" if slow > 1 else ""); x = 24
    if b == "PANEL": q = panel(FILMS[s][i].get('form', 1)); im.paste(q, (0, 0), q); b = None
    if b: im.paste(ICON[b], (14, 8), ICON[b]); x = 152
    label(im, t, big, x, 46 if b else 20); label(im, "my test world, not the game", small, 20, H - 56, True); return im
if __name__ == "__main__":
    if sys.argv[1] == "count":
        print(len(LIST), "pictures =", round(len(LIST) / 60, 1), "s", {s: len(f) for s, f in FILMS.items()}); sys.exit()
    if sys.argv[1] == "sheet":              # one picture out of the middle of every shot
        o = Image.new('RGB', (4 * 644, ((len(SHOTS) + 3) // 4) * 364))
        for k, q in enumerate(SHOTS): o.paste(shot(k, int(q[1] + (min(q[2], len(FILMS[q[0]])) - q[1]) * float(sys.argv[3]))).resize((640, 360)), ((k % 4) * 644, (k // 4) * 364))
        o.save(sys.argv[2]); sys.exit()
    out, a, n = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); os.makedirs(out, exist_ok=True); last, im = None, None
    for j, (k, i, _) in enumerate(LIST):
        if ((k * 1000 + i) // 6) % n != a: continue
        if last != (k, i): im = shot(k, i); last = (k, i)
        im.save('%s/%05d.jpg' % (out, j), quality=94)
