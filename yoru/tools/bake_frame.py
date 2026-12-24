"""HIS STILL FRAMES: run (his run) and hurt (a hit). This makes their pictures out of his own pieces: it lets the script run in the test world with his jointed body in the pose
POSE, waits for a good moment of his clothes, and puts his pieces together in one picture. Only his white robe is laid anew: over a leg whose knee comes forward the moving cloth
would stand out like a bag, so here the picture of the robe is drawn along his legs (thigh, knee, shin).
His head, the cloth of his face and the blood on his clothes are NOT in it: the script puts those on it, so one picture is good for both forms (<frame>.json: where his neck, his eye
and the four stains are). <frame>_whole.png is the same with his head, only to look at and for the afterimage c_run.
Run it again whenever his pictures, his cloth or POSE change, then draw_effects.py (it writes the sizes into 2_effects.lua).
bake_frame.py <textures folder> <run or hurt>     (from the folder that has yoru/world.py; CHIP = the script; MOMENT = which moment of his clothes, in pictures)"""
import os, re, sys, json, math, tempfile
TEXOUT, FRAME = sys.argv[1], sys.argv[2]; RUN = FRAME == 'run'; assert FRAME in ('run', 'hurt')
# (degrees and pixels of his picture. run: f1 = the near foot under the knee that comes forward, f2 = the far foot, stretched out behind him.
#  hurt: he leans back on the near leg, the far one is drawn up before it; a1, r1 = the near hand on his face, e = 1: its elbow stands out behind him)
POSE = os.environ.get('POSE', 'lean = 52, drop = 46, hx = 0, head = -3, sc = 3, f1 = { -22, 2, -32 }, f2 = { -119, 4, -57 }' if RUN else
                      'lean = -10, drop = 2, hx = 0, head = 36, a1 = 146, r1 = 27, e = 1, f1 = { 34, 0, -24 }, f2 = { 20, 20, -48 }')
WRIST, UP = [float(v) for v in os.environ.get('ARM', '40 22').split()]      # (hurt: his hand is bent up at the wrist so far; and his upper arm points a little towards us, so it looks this long)
code = open(os.environ['CHIP']).read(); NAME = 'RUN_POSE  ' if RUN else 'HURT_POSE '
code, n = re.subn(NAME + r'      = \{.*?\} \},', lambda m: NAME + '      = { ' + POSE + ' },', code, count=1); assert n == 1
def patch(a, b):
    global code
    assert code.count(a) == 1, (code.count(a), a); code = code.replace(a, b)
if not RUN:
    patch('local b = clamp((FORE0 - Q.f) * k, -26, 26)', 'local b = (Q == J.near) and %g or clamp((FORE0 - Q.f) * k, -26, 26)' % WRIST)
    patch('mid(J.sx, J.sy, gx, gy, UPPER, long, Q.e or -1)', 'mid(J.sx, J.sy, gx, gy, (Q == J.near) and %g or UPPER, long, Q.e or -1)' % UP)
if not RUN: code, n = re.subn(r'\n    HURT_TIME       = [\d.]+,', lambda m: '\n    HURT_TIME       = 99,', code, count=1); assert n == 1
tmp = tempfile.NamedTemporaryFile('w', suffix='.lua', delete=False); tmp.write(code); tmp.close(); os.environ['CHIP'] = tmp.name
os.environ['SET'] = (os.environ.get('SET', '') + ';GLITCH=0;FIST_FRONT=8205;HURT_FLASH=0.001;RUN_AIR=%s;RUN_FRAME=false;HURT_FRAME=false;HURT_STOP=99' % os.environ.get('AIR', '4.4')).strip(';')
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read()); os.unlink(tmp.name)
import numpy as np
from PIL import ImageDraw, ImageFilter
PXM = float(re.search(r"\n    PX\s*= ([\d.]+)", SRC).group(1))
FXN = set(re.findall(r'\{ "\w+",\s*"(\w+)",\s*\d+, \d+ \}', sec("FX"))) - {'stain1', 'stain2', 'stain3', 'stain4'}       # (the blood on his clothes belongs to him)

# 1. the white robe as it hangs when he stands: that is the cloth that is laid over his legs
start(); secs(4.0); S = St(); Q = 6
def pieces(keep):
    A = S['A']; return A['x'], A['y'], sorted([q for q in snap() if keep(q[0])], key=lambda q: q[8])
ax, ay, L = pieces(lambda k: k.startswith('skirt_')); assert len(L) == 20
R = Image.new('RGBA', (480, 1000))
for kind, x, y, a, sx, sy, col, al, o in L: put(R, tex(kind), sx, sy, a, 240 + (x - ax) * Q / PXM, 960 - (y - ay) * Q / PXM, Q / PXM)
R = np.asarray(R); solid = R[..., 3] > 128; rows = np.where(solid.sum(1) > 60)[0]; TOP, END = rows[0] + 6, rows[-1] - 4
edge = np.array([[np.where(solid[y])[0][0], np.where(solid[y])[0][-1]] if solid[y].any() else [0, 0] for y in range(R.shape[0])], float)
for c in (0, 1): edge[TOP:END, c] = np.convolve(np.pad(edge[TOP:END, c], 20, 'edge'), np.ones(41) / 41, 'valid')          # (its two sides, smooth)

# 2. he runs: his pose and his other clothes
S['hp'] = 6                                                         # (so all four stains are on him: their places are written down)
if RUN: press('b7'); stick(1); secs(1.5); frames(int(os.environ.get('MOMENT', 34)))
else: S['painT'] = S['stopT'] = S['t']; secs(1.6); frames(int(os.environ.get('MOMENT', 0)))
assert S['face'] == 1 and S['fs'] == 1
ax, ay, items = pieces(lambda k: k not in FXN and not k.startswith(('melon:', 'skirt_'))); assert len(items) > 42, len(items)
J = {k: float(v) for k, v in G['__yoru_j'].items() if isinstance(v, (int, float))}
if not RUN:                                                             # (the picture of that upper arm is made shorter, its end at the shoulder stays)
    q = [q for q in items if q[0] == 'uarm' and q[8] > 8310]; assert len(q) == 1; q = q[0]; full = 30.0; d = np.array([J['ex1'] - J['sx'], J['ey1'] - J['sy']]); d = d / np.hypot(*d); c = np.array([(q[1] - ax) / PXM - J['sx'], (q[2] - ay) / PXM - J['sy']])
    c = c - d * float(np.dot(c, d)) * (1 - UP / full); items[items.index(q)] = ('uarm', ax + (J['sx'] + c[0]) * PXM, ay + (J['sy'] + c[1]) * PXM, q[3], q[4], q[5] * UP / full, *q[6:])
# drawn three times as big and then made smaller: so its edges are smooth however his pieces are turned. BIG_ = pixels of the picture for one of the user's
BIG_, SS = 2.4, 3; N, ox, oy = (1500, 900, 1100) if RUN else (1740, 870, 1620); P = BIG_ * SS
def layer(L):
    im = Image.new('RGBA', (N, N))
    for kind, x, y, a, sx, sy, col, al, o in L:
        t = tex(kind)
        if tuple(col) != (1, 1, 1): t = tinted(t, col)
        if al < .995: t = t.copy(); t.putalpha(t.split()[3].point(lambda v: int(v * al)))
        put(im, t, sx, sy, a, ox + (x - ax) * P / PXM, oy - (y - ay) * P / PXM, P / PXM)
    return im

# 3. the robe over his legs: three lines from his waist to the hem - F along the front of the near leg (over thigh, knee and shin), M behind that leg, B along the far leg - and the
#    cloth between them. u: from the far leg (0) to the front (1); v: from the waist (0) to the hem (1)
hip, k1, a1, k2, a2 = [np.array(p) for p in ((J['hx'], J['hy']), (J['kx1'], J['ky1']), (J['ax1'], J['ay1']), (J['kx2'], J['ky2']), (J['ax2'], J['ay2']))]
unit = lambda d: d / np.hypot(*d)
nrm = lambda a, b: np.array([-(b - a)[1], (b - a)[0]]) / np.hypot(*(b - a))                        # (to the left of a line that goes down = its front side)
def line(pts, m=400):                                                                            # a smooth line through points, even in its length
    p = np.array(pts, float); t = np.linspace(0, 1, len(p)); T_ = np.linspace(0, 1, m); q = np.zeros((m, 2))
    pp = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    for i, tt in enumerate(T_):
        k = min(int(tt * (len(p) - 1)), len(p) - 2); f = tt * (len(p) - 1) - k; a, b, c, d = pp[k:k + 4]
        q[i] = .5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3)
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]; s /= s[-1]
    return np.stack([np.interp(T_, s, q[:, c]) for c in (0, 1)], 1)
_a = (R[..., 3:] > 128).astype(float); _n = np.array(Image.fromarray((R[..., :3] * _a).astype('uint8')).filter(ImageFilter.BoxBlur(60))).astype(float); _d = np.array(Image.fromarray((_a[..., 0] * 255).astype('uint8')).filter(ImageFilter.BoxBlur(60))).astype(float)
SOFT = _n / np.maximum(_d[..., None] / 255, .05)                                               # (the robe's colours without its folds)
def cloth(C0, C1, u0, u1, lit, tips, sag, knee=None):
    """the cloth between the lines C0 and C1, with the picture of the robe from u0 to u1 of its width; lit: its light from C0 to C1; tips: how far its hem hangs out"""
    nu, nv = 1500, 1500; w, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv)); vv = v * (1 + np.interp(w, *tips))
    def at(C):
        t = np.clip(vv, 0, 1) * (len(C) - 1); i = np.minimum(t.astype(int), len(C) - 2); f = (t - i)[..., None]; e = (C[-1] - C[-24]) / 23 * (len(C) - 1)
        return C[i] * (1 - f) + C[i + 1] * f + np.maximum(vv - 1, 0)[..., None] * e
    c0, c1 = at(C0), at(C1); p = c0 + (c1 - c0) * w[..., None]
    p[..., 1] -= sag * np.sin(np.pi * w) * np.minimum(vv, 1) ** 2                                                  # (it hangs a little between his feet)
    vt = np.where(vv > 1, 2 - vv, vv); u = u0 + (u1 - u0) * w; y = TOP + vt * (END - TOP); yi = np.clip(y.astype(int), 0, R.shape[0] - 1); xl, xr = edge[yi, 0] + 5, edge[yi, 1] - 5
    x = xl + u * (xr - xl); px = lambda a: (np.floor(a / Q) * Q + Q // 2).astype(int)              # (whole pixels of the user's picture)
    c = R[np.clip(px(y), 0, R.shape[0] - 1), np.clip(px(x), 0, R.shape[1] - 1)].astype(float)
    if knee:
        g = .85 * np.exp(-((vv - knee[0]) / knee[1]) ** 2)[..., None]; s_ = SOFT[np.clip(yi, 0, R.shape[0] - 1), np.clip(x.astype(int), 0, R.shape[1] - 1)]; c[..., :3] = c[..., :3] * (1 - g) + s_ * g
    c[..., :3] *= np.interp(w, *lit)[..., None]
    out = np.zeros((N, N, 4)); X = np.round(ox + p[..., 0] * P).astype(int); Y = np.round(oy - p[..., 1] * P).astype(int)
    ok = (c[..., 3] > 100) & (X >= 0) & (X < N - 1) & (Y >= 0) & (Y < N - 1); X, Y, c = X[ok], Y[ok], np.clip(c[ok], 0, 255); c[:, 3] = 255
    for dx, dy in ((1, 1), (0, 1), (1, 0), (0, 0)): out[Y + dy, X + dx] = c
    return Image.fromarray(out.astype('uint8'))
def shins(which='far near'):                                                                       # (of his shins only what is under the hem)
    im = layer([q for q in items if q[0] == 'shin' and ('far' if q[8] < 8270 else 'near') in which]); m = Image.new('L', (N, N)); g = ImageDraw.Draw(m)
    for a, d in ((a1, d2), (a2, e2)): x, y = ox + (a[0] - d[0] * 1) * P, oy - (a[1] - d[1] * 1) * P; g.ellipse((x - 11 * P, y - 11 * P, x + 11 * P, y + 11 * P), fill=255)
    im.putalpha(Image.composite(im.split()[3], Image.new('L', (N, N)), m)); return im
below = [q for q in items if q[8] < 8310 and q[0] not in ('shin', 'foot')]; above = [q for q in items if q[8] >= 8310]
legs = lambda which: [q for q in items if q[0] == 'foot' and (q[8] < 8270) == (which == 'far')]
if RUN:
    n1, n2, m1, m2 = nrm(hip, k1), nrm(k1, a1), nrm(hip, k2), nrm(k2, a2); d1, d2, e2 = unit(k1 - hip), unit(a1 - k1), unit(a2 - k2)
    half = unit(n1 + n2); inner = float(np.dot(half, n1))                                            # (half: the way his knee points)
    F_ = line([hip + n1 * 8 + d1 * 4, hip + n1 * 9.5 + (k1 - hip) * .5, k1 + n1 * 9 - d1 * 9, k1 + half * 10.5, k1 + n2 * 8 + d2 * 9, k1 + n2 * 7.5 + (a1 - k1) * .55, a1 + n2 * 10 + d2 * 5])
    M_ = line([hip - n1 * 8 - d1 * 4, hip - n1 * 9.5 + (k1 - hip) * .42, k1 - half * 8.5 / inner * .92, k1 - n2 * 9 + (a1 - k1) * .55, a1 - n2 * 12 + d2 * 5])
    B_ = line([hip - m1 * 9 + np.array([-2, 6.]), hip * .5 + k2 * .5 - m1 * 10, k2 - m1 * 9.5, k2 * .5 + a2 * .5 - m2 * 9, a2 - m2 * 9 + e2 * 2])
    def lay():
        # what hangs between his legs and along the far one lies in the shade of the near leg; its hem streams back in loose tips
        im = cloth(B_, M_, 0, .62, ([0, .25, .6, .85, 1], [.93, .86, .74, .62, .56]), ([0, .10, .22, .36, .50, .64, .80, 1], [.02, .16, .04, .22, .06, .20, .03, .06]), 6)
        im.alpha_composite(cloth(M_, F_, .40, 1, ([0, .10, .30, .55, .80, 1], [.60, .76, .92, 1.03, 1.06, .92]), ([0, .2, .42, .62, .82, 1], [.07, .01, .06, .0, .05, .01]), 1, (.44, .17)))
        return im
    thigh = (hip, k1, n1, .52)
    im = layer(below); im.alpha_composite(shins()); im.alpha_composite(layer(legs('far') + legs('near'))); im.alpha_composite(lay())
else:
    # HURT: he stands on the near leg, straight and slanting; the far leg is drawn up before it, its foot behind the shin of the other. The robe: F = down the front of the far leg (over
    # thigh, knee and shin), and what hangs between it and the near leg lies in the shade; N, B = down the front and the back of the near leg, over all that
    n1, n2, m1, m2 = nrm(hip, k1), nrm(k1, a1), nrm(hip, k2), nrm(k2, a2); d1, d2, e1, e2 = unit(k1 - hip), unit(a1 - k1), unit(k2 - hip), unit(a2 - k2)
    half = unit(m1 + m2); inner = float(np.dot(half, m1))
    F_ = line([hip + m1 * 7 + e1 * 3, hip + m1 * 9 + (k2 - hip) * .5, k2 + m1 * 8.5 - e1 * 9, k2 + half * 9.5, k2 + m2 * 7.5 + e2 * 9, k2 + m2 * 7.5 + (a2 - k2) * .55, a2 + m2 * 10 + e2 * 3])
    M_ = line([hip + d1 * 4, hip * .5 + k1 * .5, k1 + n1 * 1, k1 * .5 + a1 * .5, a1 + d2 * 2])
    N_ = line([hip + n1 * 8 + d1 * 6, hip + n1 * 9.5 + (k1 - hip) * .5, k1 + n1 * 10, k1 + n2 * 10.5 + (a1 - k1) * .55, a1 + n2 * 11 + d2 * 1])
    B_ = line([hip - n1 * 9 + d1 * 0, hip - n1 * 11 + (k1 - hip) * .45, k1 - n1 * 11.5, k1 - n2 * 12.5 + (a1 - k1) * .55, a1 - n2 * 15 + d2 * 1])
    thigh = (hip, k1, n1, .60)
    im = layer(below); im.alpha_composite(shins('far')); im.alpha_composite(layer(legs('far')))
    im.alpha_composite(cloth(M_, F_, .36, 1, ([0, .18, .45, .75, 1], [.50, .66, .84, .96, .90]), ([0, .2, .42, .62, .82, 1], [.05, .10, .02, .12, .03, .07]), 2, (.44, .17)))
    im.alpha_composite(shins('near')); im.alpha_composite(layer(legs('near')))
    im.alpha_composite(cloth(B_, N_, 0, .74, ([0, .12, .35, .65, .88, 1], [.74, .88, 1.0, 1.05, 1.0, .84]), ([0, .14, .30, .48, .66, .84, 1], [.05, .01, .065, .015, .05, .01, .03]), 0))
# (the blood on his robe lies on the near thigh now)
h_, k_, n_, t = thigh; t_ = h_ + (k_ - h_) * t - n_ * 3; turn = math.degrees(math.atan2((k_ - h_)[1], (k_ - h_)[0])) + 78
above = [(q[0], ax + t_[0] * PXM, ay + t_[1] * PXM, turn, abs(q[5]), abs(q[5]), *q[6:]) if q[0] == 'stain4' else q for q in above]; one = [abs(q[5]) for q in items if q[0] == 'body'][0]
stain = {q[0]: [round((q[1] - ax) / PXM, 1), round((q[2] - ay) / PXM, 1), round(q[3], 1), round(q[4] / one, 3), round(q[5] / one, 3)] for q in above if q[0].startswith('stain')}; assert len(stain) == 4, list(stain)
veil = {q[0]: [round((q[1] - ax) / PXM, 1), round((q[2] - ay) / PXM, 1), round(q[3], 1), round(q[4] / one, 3), round(q[5] / one, 3)] for q in above if q[0].startswith('veil')}; assert len(veil) == 3, list(veil)
head = lambda q: q[0] in ('head', 'head2') or q[0].startswith('veil')
whole = im.copy(); im.alpha_composite(layer([q for q in above if not head(q) and not q[0].startswith('stain')])); whole.alpha_composite(layer([q for q in above if os.environ.get('BLOOD') or not q[0].startswith('stain')]))

small = lambda im: im.convert('RGBa').resize((N // SS, N // SS), Image.BOX).convert('RGBA'); fx, fy = ox / SS, oy / SS          # (the point on the floor under his hips)
# where his eye and his neck are (from the point on the floor, in the user's pixels)
A_ = J['headA'] * math.pi / 180; EYE = [float(v) for v in re.search(r'EYE_AT\s*= \{([^}]*)\}', SRC).group(1).split(',')] if re.search(r'EYE_AT\s*= \{', SRC) else [7.6, 10.1]
eye = [J['nx'] + EYE[0] * math.cos(A_) + EYE[1] * math.sin(A_), J['ny'] - EYE[0] * math.sin(A_) + EYE[1] * math.cos(A_)]
for name, im in ((FRAME, small(im)), (FRAME + '_whole', small(whole))):
    b = im.split()[3].point(lambda v: 255 if v > 10 else 0).getbbox(); b = (b[0] - 2, b[1] - 2, b[2] + 2, b[3] + 2); im = im.crop(b); assert max(im.size) <= 512, im.size
    im.save(os.path.join(TEXOUT, name + '.png')); at = [round(fx - b[0], 1), round(fy - b[1], 1)]
    json.dump({'w': im.width, 'h': im.height, 'at': at, 'px': round(1 / BIG_, 4), 'eye': [round(v, 1) for v in eye], 'neck': [round(J['nx'], 2), round(J['ny'], 2), round(J['headA'], 2)], 'stain': [stain['stain%d' % n] for n in (1, 2, 3, 4)], 'veil': [veil[k] for k in sorted(veil)]}, open(os.path.join(TEXOUT, name + '.json'), 'w'))
    print(name, im.size, 'floor point', at, end=' | ')
print('hip', [round(v, 1) for v in hip], 'knee', [round(v, 1) for v in k1], 'ankle', [round(v, 1) for v in a1], 'far knee', [round(v, 1) for v in k2], 'far ankle', [round(v, 1) for v in a2], 'eye', [round(v) for v in eye], errors()[:1])
