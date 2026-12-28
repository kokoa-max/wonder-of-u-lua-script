"""Films how the liquid comes out of the handle and forms all nine weapons. usage: python clip_weapons.py <folder for the frames> <first weapon> <weapon after the last>  (places in ORDER, 0-9; 9 = the end)"""
import sys, os, math, random; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import rig, hold, poses, liquid, weapons
from PIL import Image, ImageDraw
OUT, A, B = (sys.argv[1], int(sys.argv[2]), int(sys.argv[3])) if __name__ == "__main__" else ("", 0, 9); FPS, Z, W, H, FLOOR = 30, 3, 440, 330, 14
ORDER = [6, 1, 4, 3, 8, 2, 5, 9, 7]; PLACE = {0: 214, 1: 200, 2: 226, 3: 128, 4: 212, 5: 160, 6: 250, 7: 224, 8: 220, 9: 232}
START, FORM, KEEP, BACK = .9, .50, .72, .30; STEP = FORM + KEEP + BACK; END = START + STEP * 9 + .9
BG, GROUND = (150, 158, 170, 255), (104, 110, 120, 255)
DIGIT = {1: "01100 11100 01100 01100 01100 01100 11110", 2: "01110 11011 00011 00110 01100 11000 11111", 3: "11110 00011 00011 01110 00011 00011 11110", 4: "00110 01110 11010 10010 11111 00010 00010", 5: "11111 11000 11110 00011 00011 11011 01110", 6: "01110 11000 11110 11011 11011 11011 01110", 7: "11111 00011 00110 00110 01100 01100 01100", 8: "01110 11011 11011 01110 11011 11011 01110", 9: "01110 11011 11011 01111 00011 00011 01110"}
def digit(n, big=2):
    """a golden number in the colours of his handle"""
    g = np.array([[c == "1" for c in r] for r in DIGIT[n].split()]); g = np.pad(g, 1); o = np.zeros(g.shape + (4,), np.uint8); r = np.zeros_like(g)
    for y in (-1, 0, 1):
        for x in (-1, 0, 1): r |= np.roll(np.roll(g, y, 0), x, 1)
    o[r] = (40, 20, 6, 255); c = [(255, 255, 217), (255, 255, 126), (255, 224, 74), (255, 206, 0), (238, 164, 43), (220, 136, 0), (175, 108, 0)]
    for y in range(7): o[1 + y][g[1 + y]] = c[y] + (255,)
    return Image.fromarray(o, "RGBA").resize((g.shape[1] * big, g.shape[0] * big), 0)
soft = lambda t: t * t * (3 - 2 * t)
def snap(t): return 1 + 2.2 * (t - 1) ** 3 + 1.2 * (t - 1) ** 2 if t < 1 else 1                                       # fast, a little too far, back
def state(t):
    """-> number of the weapon, how far it is formed, pose, place, seconds since the weapon was drawn"""
    if t < START or t >= START + STEP * 9: k = -1 if t < START else 9; prev = poses.SHOW[ORDER[8]] if k == 9 else poses.SHOW[0]; u = min(1, (t - START - STEP * 9) / .45) if k == 9 else 1; x = PLACE[ORDER[8]] + (PLACE[0] - PLACE[ORDER[8]]) * soft(u) if k == 9 else PLACE[0]; return 0, 0, hold.mix(prev, poses.SHOW[0], soft(u)), x, 0, k
    k = int((t - START) / STEP); s = (t - START) - k * STEP; n = ORDER[k]; m = ORDER[k - 1] if k else 0; u = min(1, s / .30); q = s / FORM if s < FORM else 1 if s < FORM + KEEP else max(0, 1 - (s - FORM - KEEP) / BACK); p = hold.mix(poses.SHOW[m], poses.SHOW[n], snap(u)); x = PLACE[m] + (PLACE[n] - PLACE[m]) * soft(u)
    b = math.sin((s - .3) * 3.2) * (1 if s > .3 else 0); p["drop"] += .8 * b; p["grip"] = (p["grip"][0], p["grip"][1] + .9 * b); return n, q, p, x, s, k
def spot(p, x, a, b):
    """weapon coordinates -> place in the picture (his pixels)"""
    d = hold.to(p["aim"]); o = rig.solve({k: v for k, v in hold.make(p).items() if k != "aim"}); w, ang = o["hand"]; g = rig.add(w, rig.rot(rig.sub(rig.J["grip"], rig.J["wrist"]), ang)); return x + g[0] + d[0] * (hold.REACH + a) - d[1] * b, H - FLOOR + g[1] + rig.J["hip"][1] - rig.S["ground"] + d[1] * (hold.REACH + a) + d[0] * b
def drops():
    """all drops of the film: (time, x, y, speed x, speed y, size)"""
    r = random.Random(7); L = []
    for k in range(max(0, A - 1), min(9, B + 1)):
        n = ORDER[k]; t0 = START + k * STEP; _, P, _ = liquid.plan(n); ends = [tuple(q[0][-1]) for q in P]; far = max(e[0] for e in ends)
        for i in range(3): s = .12 + i * .07; e = r.choice(ends); f = .25 + .7 * s / .32; _, _, p, x, _, _ = state(t0 + s); X, Y = spot(p, x, min(far, e[0] * f + 10), e[1] * f); d = hold.to(p["aim"]); v = r.uniform(60, 150); L.append((t0 + s, X, Y, d[0] * v + r.uniform(-50, 50), d[1] * v - r.uniform(20, 90), r.choice((1, 1.5))))
        for i in range(2 + (n in (6, 7))): s = FORM + r.uniform(.02, KEEP); e = r.choice(ends); _, _, p, x, _, _ = state(t0 + s); X, Y = spot(p, x, *e); L.append((t0 + s, X, Y, 0, 0, r.choice((1.5, 2, 2, 2.5))))
        for i in range(5 + (n in (6, 7, 3)) * 4): s = FORM + KEEP + r.uniform(0, .20); e = r.choice(ends); f = 1 - (s - FORM - KEEP) / BACK * .8; _, _, p, x, _, _ = state(t0 + s); X, Y = spot(p, x, e[0] * f, e[1] * f); L.append((t0 + s, X, Y, r.uniform(-40, 40), r.uniform(-50, 30), r.choice((1, 1.5, 2, 2.5))))
    return L
DROP = {1: (" #", "##", "##"), 1.5: (" # ", " # ", "#o#", "###", " # "), 2: (" #  ", " ## ", " ## ", "#o##", "####", " ## "), 2.5: ("  #  ", "  #  ", " ### ", " ### ", "#oo##", "#o###", "#####", " ### ")}
def paint(im, t, D):
    """the drops: they fall like water, stretch while they are fast and leave a flat shining puddle that dries up"""
    d = ImageDraw.Draw(im); T = weapons.TONE; y1 = H - FLOOR + 3
    for t0, x, y, vx, vy, r in D:
        s = t - t0
        if s < 0 or s > 1.9: continue
        g = 620; land = (-vy + math.sqrt(max(0, vy * vy + 2 * g * (y1 - y)))) / g if y < y1 else 0
        if s < land:
            X, Y, R = round(x + vx * s), round(y + vy * s + g * s * s / 2), DROP[r]; v = vy + g * s; k = 0 if v < 60 else 1 if v < 230 else 2
            R = (R[-3:] if len(R) > 3 else R[-2:]) if k == 0 else (R[0],) * (k - 1) + R                                 # slow: a round ball, fast: a long tail
            for b, row in enumerate(R):
                for a, c in enumerate(row):
                    if c != " ": d.rectangle(((X + a) * Z, (Y + b) * Z, (X + a + 1) * Z - 1, (Y + b + 1) * Z - 1), fill=T[6] if c == "o" else T[1])
        elif s < land + .8:
            u = (s - land) / .8; w = round((r * 2.2 + 2) * min(1, .5 + u * 6) * (1 - u ** 2 * .8)); X = round(x + vx * land); d.rectangle(((X - w) * Z, y1 * Z, (X + w + 1) * Z - 1, (y1 + 1) * Z - 1), fill=T[1])
            if w > 1: d.rectangle(((X - w + 1) * Z, (y1 + 1) * Z, (X + w) * Z - 1, (y1 + 2) * Z - 1), fill=T[1]); d.rectangle(((X - w + 1) * Z, y1 * Z, (X - w + 1 + w // 2) * Z - 1, (y1 + 1) * Z - 1), fill=T[4])
            if u < .12:
                for a in (-1, 1): q = round(w * a * (.9 + u * 6)); d.rectangle(((X + q) * Z, (y1 - 2 - round(u * 14)) * Z, (X + q + 1) * Z - 1, (y1 - 1 - round(u * 14)) * Z - 1), fill=T[1])
def frame(i, D):
    t = i / FPS; n, q, p, x, s, k = state(t); im = Image.new("RGBA", (W * Z, H * Z), BG); ImageDraw.Draw(im).rectangle((0, (H - FLOOR) * Z, W * Z, H * Z), fill=GROUND); paint(im, t, D)
    back = n and s > FORM + KEEP; flow = math.floor(s * 12) * 2.5 if n and q == 1 else 0; qq = round(q * 40) / 40 if q < 1 else 1
    hold.show(im, hold.make(p), (x * Z, (H - FLOOR) * Z), Z, n, qq, layer=poses.SHOW[n].get("layer", "hand"), seed=3 if back else 0, flow=flow)
    # the number: it rolls and stops on the weapon he gets
    nx = ORDER[k + 1] if -1 <= k < 8 else 0; roll = nx and ((k < 0 and t > START - .42) or (k >= 0 and s > STEP - .30)); show = random.Random(i // 2).randint(1, 9) if roll else n
    if show: g = digit(show, 4 if not roll and s < .10 else 3); g = g.resize((g.width * Z, g.height * Z), 0); im.alpha_composite(g, (30 * Z - g.width // 2, 32 * Z - g.height // 2))
    return im.convert("RGB")
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); D = drops(); lo = START + STEP * A if A else 0; hi = START + STEP * B if B < 9 else END; N = 0
    for i in range(math.ceil(lo * FPS - 1e-6), math.ceil(hi * FPS - 1e-6)): frame(i, D).save(os.path.join(OUT, "%04d.png" % i)); N += 1
    print("weapons", ORDER[A:B], N, "pictures")
