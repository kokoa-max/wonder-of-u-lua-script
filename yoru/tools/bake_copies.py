"""Makes the pictures of Yoru's afterimages out of his own pieces: runs the script in the test world, stops at the right moment of a move, puts all pieces of
him together in one picture and makes a GLITCH of it: his dark clothes in blue, his bright ones and the blade in white; its red picture lies a little to one
side and its blue one to the other, so that it has a thin red and yellow edge behind and a light blue and blue one before; some rows of it are torn aside.
Run it again whenever his pictures, his cloth or his poses change, then
draw_effects.py (it writes the sizes into 2_effects.lua). Run from the folder that has yoru/world.py: bake_copies.py <textures folder>
One pose per call: POSE = c_dash c_cutA c_cutB c_stand, c_run (that one is made out of run_whole.png, the still frame of his run: bake_frame.py first), and of his second phase c_sit (he sits, AIR CUTS) and fig (he all in white with thin coloured edges, WHITE CUT)"""
import os, sys, json, math
TEXOUT = sys.argv[1]; POSE = os.environ["POSE"]
if POSE in ("c_sit", "fig"): os.environ["SET"] = (os.environ.get("SET", "") + ";START_PHASE2=true;GLITCH=0").strip(";")
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
import numpy as np
PXM = float(re.search(r"\n    PX\s*= ([\d.]+)", SRC).group(1))
FXN = set(re.findall(r'\{ "\w+",\s*"(\w+)",\s*\d+, \d+ \}', sec("FX")))
start(); secs(3.0)
def go(b): G["__BTN"][b] = True; frames(2); G["__BTN"][b] = False
def until(f, most=240):
    for _ in range(most):
        frame(); S = St(); A = S["act"]
        if f(S, A): return True
    raise SystemExit('the moment never came')
if POSE == "c_dash": go("b2"); until(lambda S, A: A is not None and A["gone"]); frames(4)
elif POSE == "c_cutA": go("b1"); until(lambda S, A: A is not None and A["done"] == 1 and A["bit"]); frames(4)
elif POSE == "c_cutB": go("b1"); until(lambda S, A: A is not None and A["done"] == 2 and A["bit"]); frames(4)
elif POSE == "c_run": pass
elif POSE == "c_sit": go("b10"); until(lambda S, A: A is not None and A["phase"] == "still"); frames(20)
elif POSE == "fig": go("b8"); until(lambda S, A: A is not None and A["phase"] == "back" and S["shade"] >= 1, 400)
else: frames(20)
if POSE == "c_stand": S = St(); S["idle"]["at"] = S["t"] + 60; frames(60)      # calm, his arms just hang, as he stands and walks
S = St(); ax, ay, f = S["A"]["x"], S["A"]["y"], S["face"]
items = [q for q in snap() if q[0] not in FXN and not q[0].startswith("melon:")]
assert f == 1 and len(items) > 60, (f, len(items))
P = 2 / PXM; N = 1400; ox, oy = 700, 1000                       # two pixels for one of the user's picture; (ox, oy) = the point on the floor under his hips
im = Image.new('RGBA', (N, N))
for kind, x, y, a, sx, sy, col, al, o in sorted(items, key=lambda q: q[8]):
    put(im, tex(kind) if col == (1, 1, 1) else tinted(tex(kind), col), sx, sy, a, ox + (x - ax) * P, oy - (y - ay) * P, P)
if POSE == "c_run":
    J_ = json.load(open(os.path.join(TEXOUT, 'run_whole.json'))); W_ = Image.open(os.path.join(TEXOUT, 'run_whole.png')).convert('RGBA'); k = 2 * J_['px']
    im = Image.new('RGBA', (N, N)); im.alpha_composite(W_.resize((round(W_.width * k), round(W_.height * k)), Image.LANCZOS), (round(ox - J_['at'][0] * k), round(oy - J_['at'][1] * k)))
a = np.array(im).astype(float)
solid = a[..., 3] >= 110; a[..., 3] = np.where(solid, 255, 0)   # (hard edges, like his own pictures)
lum = (a[..., 0] * .3 + a[..., 1] * .59 + a[..., 2] * .11) / 255
def box(q, s):                                                  # (the mean of 2 s + 1 pixels, along both ways, twice)
    for _ in range(2):
        for ax in (0, 1):
            c = np.cumsum(np.pad(q, [(s + 1, s) if k == ax else (0, 0) for k in (0, 1)]), ax); n = c.shape[ax]
            q = (np.take(c, range(2 * s + 1, n), ax) - np.take(c, range(0, n - 2 * s - 1), ax)) / (2 * s + 1)
    return q
soft = lambda v, s: box(v * solid, s) / np.maximum(box(solid * 1.0, s), .02)        # (blurred, but nothing from outside of him gets in)
d = soft(lum, 1) - soft(lum, 6); d = d / (soft(np.abs(d), 14) + .018)       # where he is darker than round about: his folds, and the edges of his clothes
line = np.clip((-d - .55) / 1.5, 0, 1); STOPS = (0, .10, .26, .48, .70, 1)
v = [np.interp(lum, STOPS, c) * (1 - w * line) for c, w in (((30, 44, 72, 138, 222, 255), .50), ((58, 84, 124, 184, 236, 255), .42), ((168, 206, 244, 255, 255, 255), .24))]     # (from blue to white)
rnd = np.random.default_rng(len(POSE) * 7 + ord(POSE[-1]))
if POSE == "fig": v = [np.clip(np.interp(lum, STOPS, (150, 176, 206, 232, 250, 255)) * (1 - .34 * line) * .55 + 255 * .45 * (1 - .22 * line), 0, 255)] * 3        # (all of him white, only his folds are a little darker)
SPLIT = 3 if POSE == "fig" else 4                                                       # so far the red and the blue picture lie beside the green one (pixels of this picture: two are one of the user's)
off, wide, gap, y = np.zeros(N, int), np.full(N, SPLIT), np.zeros(N, bool), 0
while y < N:                                                    # rows that lie together: most of them where they belong, some torn aside
    h = int(rnd.integers(8, 46))
    if rnd.random() < .34: h = int(rnd.integers(4, 20)); off[y:y + h] = int(rnd.choice([-1, 1]) * rnd.integers(5, 17)); wide[y:y + h] = SPLIT + int(rnd.integers(3, 9)); gap[y] = rnd.random() < .7
    elif rnd.random() < .16: wide[y:y + h] = -SPLIT            # (here the two sides are swapped)
    y += h
L = np.zeros((N, N, 3)); M = np.zeros((N, N, 3))
for y in range(N):
    for ch, side in ((0, -1), (1, 0), (2, 1)): d = off[y] + side * wide[y]; L[y, :, ch] = np.roll(v[ch][y], d) * np.roll(solid[y], d); M[y, :, ch] = np.roll(solid[y], d)
n = M.sum(2); one = n == 1
for where, c in ((one & (M[..., 1] > 0), (196, 236, 255)), (one & (M[..., 0] > 0), (240, 62, 46)), (one & (M[..., 2] > 0), (56, 100, 255)), ((n == 2) & (M[..., 2] == 0), (250, 222, 74)), ((n == 2) & (M[..., 0] == 0), (92, 232, 255))): L[where] = c     # (the edge)
a = np.zeros((N, N, 4)); a[..., :3] = L; a[..., 3] = np.where(n >= 2, 255, np.where(one, 232, 0)); 
if POSE != "fig": a[gap, :, 3] = 0                              # (empty lines between them; not in the white cut, where he is a black figure in a white world)
a[::4, :, :3] *= .92                                            # (the lines of an old screen)
im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')
b = im.getbbox(); b = (b[0] - 2, b[1] - 2, b[2] + 2, b[3] + 2); im = im.crop(b); at = (ox - b[0], oy - b[1])
k = min(1.0, 510 / max(im.size))
if k < 1:
    w, h = round(im.width * k), round(im.height * k); im = im.resize((w, h), Image.NEAREST); at = (at[0] * k, at[1] * k)
im.save(os.path.join(TEXOUT, POSE + '.png'))
json.dump([im.width, im.height, round(at[0], 1), round(at[1], 1), round(0.5 / k, 4)], open(os.path.join(TEXOUT, POSE + '.json'), 'w'))
print(POSE, im.size, 'floor point', [round(v, 1) for v in at], 'one pixel =', round(0.5 / k, 3), "of the user's pixels", errors()[:1])
