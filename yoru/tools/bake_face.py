"""His face for the WHITE CUT, in black and white; only his eye and the blood stay red. Everything comes from the user's own pictures: the script runs in the test world until he
holds the sword upright before his face, his pieces are put together very large, the colours are taken out, whatever lies in front throws a little shadow, he gets a thin edge of light, and his eye is mirrored in the blade.
Run it again when his head, his coat or WHITE_POSE change, then draw_effects.py. Run from the folder that has yoru/world.py: bake_face.py <textures folder>"""
import os, sys, json, math
TEXOUT = sys.argv[1]; os.environ['SET'] = (os.environ.get('SET', '') + ';START_PHASE2=true;WHITE_NEAR=3').strip(';')
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
import numpy as np
PXM = float(re.search(r"\n    PX\s*= ([\d.]+)", SRC).group(1))
FXN = set(re.findall(r'\{ "\w+",\s*"(\w+)",\s*\d+, \d+ \}', sec("FX")))
start(SRC + "\n__yoru_j = J\n"); secs(2.5)
G["__BTN"]["b8"] = True; secs(.06); G["__BTN"]["b8"] = False; secs(2.6)
S = St(); A = S["act"]; assert A and A["phase"] == "near" and S["face"] == 1, "he is not in his pose"
J = G["__yoru_j"]; ax, ay = S["A"]["x"], S["A"]["y"]
items = [q for q in snap() if q[0] not in FXN and not q[0].startswith("melon:")]
TALL, OUT_W, OUT_H = float(os.environ.get("TALL", "45")), 512, 226                 # so many of the user's pixels from top to bottom; the finished picture
Q = 4; K_ = OUT_H * Q / TALL; W_, H_ = OUT_W * Q, OUT_H * Q                         # (drawn four times as big first; K_ of these for one of the user's pixels)
P = K_ / PXM; nx, ny = J["nx"], J["ny"]
EYE_AT = (0.455, 0.46)                                                              # where in the picture his eye is
ex, ey = nx + 7.6, ny + 10.1
cx, cy = ax + (ex + (0.5 - EYE_AT[0]) * W_ / K_) * PXM, ay + (ey - (0.5 - EYE_AT[1]) * H_ / K_) * PXM
def blur(q, s):                                                                     # (three boxes = nearly a Gauss bell)
    r = max(1, int(round(s)))
    for _ in range(3):
        for k in (0, 1):
            c = np.cumsum(np.pad(q, [(r + 1, r) if j == k else (0, 0) for j in (0, 1)], mode='edge'), k); n = c.shape[k]
            q = (np.take(c, range(2 * r + 1, n), k) - np.take(c, range(0, n - 2 * r - 1), k)) / (2 * r + 1)
    return q
# his hair is one flat black: for a picture in black and white it gets some shine, in his own pixels: short strokes in a bow that follows the outline
HT = np.array(tex("headB")).astype(float); SHINE = {}
def shiny():
    h = HT[::2, ::2].copy(); n, m = h.shape[:2]; lum = (h[..., :3] * (.3, .59, .11)).sum(2) / 255; hair = (h[..., 3] > 128) & (lum < .09)
    rnd = np.random.default_rng(11); cx_, cy_ = m * .47, n * .50
    for y in range(n):
        for x in range(m):
            if not hair[y, x]: continue
            an, r_ = math.degrees(math.atan2(cy_ - y, x - cx_)), math.hypot((x - cx_) / 13.5, (y - cy_) / 17.5)       # (90 = the crown, 0 = the front)
            band = math.exp(-((r_ - .70 - .05 * math.sin(an * .19)) / .115) ** 2) * (1 if 24 < an < 172 else .0)
            k = hash_(x * 3 + int(an / 7)) ; v = band * (.46 if k > .66 else .20 if k > .34 else .05) + .035 * (hash_(x * 7 + y * 13) > .72)
            h[y, x, :3] = np.maximum(h[y, x, :3], 255 * v)
    return Image.fromarray(np.repeat(np.repeat(h, 2, 0), 2, 1)[:HT.shape[0], :HT.shape[1]].clip(0, 255).astype(np.uint8), 'RGBA')
def hash_(i): return ((i * 7919 + 104729) % 1009) / 1009
HEAD = shiny()
def group(k): return "hand" if k.startswith("hand") else "cloth" if k[:4] in ("slee", "robe", "cord", "skir") else k
GR, MK = np.zeros((H_, W_)), {}                                                    # the finished shades; and where each kind of piece is seen
RED, solid = np.zeros((H_, W_)), np.zeros((H_, W_), bool)
RAWR = np.zeros((H_, W_, 3))
# the shades: what each kind of piece looks like without colours (its own light -> the shade)
TONE = {"skin": ((0, .12, .30, .50, .66, .80, .92, .985, 1), (.012, .08, .20, .36, .50, .64, .76, .86, 1)), "coat": ((0, .06, .14, .24, .36, .55, 1), (0, .015, .10, .26, .46, .72, 1)), "sword": ((0, .3, .6, .8, 1), (0, .30, .72, 1, 1))}
def piece(gr, L):
    global GR, RED, solid, RAWR
    im = Image.new('RGBA', (W_, H_))
    for kind, x, y, a, sx, sy, col, al, o in L: put(im, HEAD if kind == "headB" else tex(kind), sx, sy, a, W_ / 2 + (x - cx) * P, H_ / 2 - (y - cy) * P, P)
    a = np.array(im).astype(float); m = a[..., 3] >= 128
    if not m.any(): return
    c = a[..., :3] / 255; lum = (c * (.3, .59, .11)).sum(2)
    # (what lies in front of something else throws a little shadow on it: so hand, face and blade are told apart without colours)
    sh = np.roll(blur(m * 1.0, .75 * K_), (int(.5 * K_), int(.2 * K_)), (0, 1)); GR *= 1 - .80 * np.clip(sh * 1.5, 0, 1) * ~m; RED *= 1 - .5 * np.clip(sh, 0, 1) * ~m
    t = TONE["sword"] if gr == "sword" else TONE["skin"] if gr in ("headB", "hand", "fore", "fistB") else TONE["coat"]
    g = np.interp(lum, *t)
    r = np.clip((c[..., 0] - np.maximum(c[..., 1], c[..., 2]) - .26) / .26, 0, 1) * (gr == "headB") * (lum > .03)
    gold = (gr == "headB") & (c[..., 2] < .55 * c[..., 0]) & (c[..., 1] > .40 * c[..., 0]) & (c[..., 0] > .35) & (r < 1); r = np.where(gold, 0, r)
    GR = np.where(m, g, GR); RED = np.where(m, r, RED); RAWR = np.where(m[..., None], c, RAWR); solid |= m
    for k in MK: MK[k] &= ~m
    MK[gr] = MK.get(gr, np.zeros((H_, W_), bool)) | m
run_ = []
for q in sorted(items, key=lambda q: q[8]):
    if run_ and group(run_[-1][0]) != group(q[0]): piece(group(run_[-1][0]), run_); run_ = []
    run_.append(q)
piece(group(run_[-1][0]), run_)
blade, head = MK["sword"], MK["headB"]
yy, xx = np.mgrid[0:H_, 0:W_]; EX, EY = EYE_AT[0] * W_, EYE_AT[1] * H_
# --- light: a thin white edge where he ends against the dark, most of all on top of his hair and on the side of the blade
f = blur(solid * 1.0, .38 * K_); gy_, gx_ = np.gradient(blur(solid * 1.0, 1.0 * K_)); n_ = np.hypot(gx_, gy_) + 1e-9
to_light = np.maximum(np.clip(gy_ / n_, 0, 1), np.clip(-gx_ / n_, 0, 1) * .8)
rim = np.clip(1.25 - (f - .5) / .40, 0, 1) * solid * ~blade * (.16 + .84 * to_light ** 1.2)
GR = GR + (1 - GR) * rim * .90
# --- colours: only the blood and the eye. The eye glows on his face and into the dark
base = np.repeat(GR[..., None], 3, 2)
hot = RAWR * np.array([1.12, .80, .80]); hot[..., 0] = np.maximum(hot[..., 0], GR * .9)
res = base * (1 - RED[..., None]) + np.clip(hot, 0, 1) * RED[..., None]
r_ = np.hypot((xx - EX) / 1.5, yy - EY) / K_
res = 1 - (1 - res) * (1 - (np.exp(-(r_ / 4.2) ** 1.2) * np.where(solid, .42, .42))[..., None] * np.array([.80, .04, .05]))
# --- it gets dark towards the edges (the blade alone goes on to the right edge)
fall = np.clip((H_ * 1.04 - yy) / (H_ * .30), 0, 1) ** .9 * np.clip(xx / (W_ * .12), 0, 1) * np.clip((W_ - xx) / (W_ * .12), 0, 1)
# --- his eye in the blade: that part of his face, turned round, narrower and a little darker
rows = np.nonzero(blade.any(1))[0]; mid_ = np.full(H_, np.nan)
for y in rows: mid_[y] = np.nonzero(blade[y])[0].mean()
go = rows[(rows > EY - 9 * K_) & (rows < EY + 9 * K_)]; mid_ = np.polyval(np.polyfit(go, mid_[go], 1), np.arange(H_))         # (a straight line: the steps of its edges do not matter)
bw = float(np.median(blade[int(EY - 6 * K_):int(EY + 6 * K_)].sum(1)))              # (how wide the blade is there)
low_ = int(EY + 13 * K_)                                                            # (from here on down comes the guard)
half = 6.2 * K_                                                                     # (so much of his face to both sides of the eye fits into it)
u = (xx - mid_[:, None]) / (bw / 2); sx_ = np.clip(EX + 1.0 * K_ - u * half, 0, W_ - 1); sx_ = np.nan_to_num(sx_).astype(int); sy_ = np.clip(yy + int(.4 * K_), 0, H_ - 1)
mir = res[sy_, sx_]; k = np.exp(-(np.abs(yy - EY) / (5.6 * K_)) ** 4) * blade * (np.abs(np.nan_to_num(u, nan=9)) < .90)
res = res * (1 - .96 * k[..., None]) + np.clip(mir * 1.05, 0, 1) * .96 * k[..., None]
# --- the edges of the blade: straight, without the little steps of a turned picture
cut_ = (yy < EY + 14 * K_); m = blur(blade * 1.0, 1.0 * K_) * 1.0; sm = np.clip((m - .5) * 5 + .5, 0, 1) * cut_; near_ = (blur(blade * 1.0, 1.2 * K_) > .02) & cut_ & ~(solid & ~blade)
inside = blur(res[..., 0] * (blade & (m > .82)), .9 * K_) / np.maximum(blur((blade & (m > .82)) * 1.0, .9 * K_), .02); edge = near_ & (m < .82)
for c_ in range(3): res[..., c_] = np.where(edge, np.clip(inside, 0, 1) * sm, res[..., c_])
res *= fall[..., None]
im = Image.fromarray(np.clip(res * 255, 0, 255).astype(np.uint8), 'RGB').resize((OUT_W, OUT_H), Image.BOX).convert('RGBA')
im.save(os.path.join(TEXOUT, 'face.png'), optimize=True)
to = lambda x, y: (round((W_ / 2 + (ax + x * PXM - cx) * P) / Q, 1), round((H_ / 2 - (ay + y * PXM - cy) * P) / Q, 1))
at_ = lambda y: [round(float(mid_[int(y)]) / Q, 1), round(y / Q, 1)]                      # (a point in the middle of the blade)
J_ = dict(px=round(TALL / OUT_H, 5), tall=round(OUT_H * .985, 1), neck=to(nx, ny), eye=[round(EYE_AT[0] * OUT_W, 1), round(EYE_AT[1] * OUT_H, 1)], blade=at_(low_) + at_(EY))      # (blade: from over the guard up to where his eye is mirrored)
json.dump(J_, open(os.path.join(TEXOUT, 'face.json'), 'w')); print('face', im.size, J_, errors()[:1])
