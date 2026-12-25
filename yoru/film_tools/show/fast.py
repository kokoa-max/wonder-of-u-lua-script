# FAST DRAWING with OpenCV (the same rules as film_draw.py: his pictures behind the ground, the pictures of the front layer over it). Full HD: 1920 x 1080.
import cv2, numpy as np, math, os, json, sys
cv2.setNumThreads(1); VW, VH, TX = 1920, 1080, 1 / 51.1; TD = '/home/user/yoru/textures/'
TEX, SMALL = {}, {}
os.environ['TEXDIR'] = TD; exec(open('out/draw.py').read().split('SKY = {}')[0])                 # (only its pictures of the melon's parts: PART)
from PIL import Image as _I
def pre(im):
    a = np.array(im.convert('RGBA')).astype(np.float32) / 255; a[..., :3] *= a[..., 3:]; return cv2.copyMakeBorder(a, 1, 1, 1, 1, cv2.BORDER_CONSTANT, value=(0, 0, 0, 0))
def own_pictures():
    g = np.zeros((20, 34, 4), np.uint8); g[4:9, 2:32] = (58, 60, 68, 255); g[4:5, 2:32] = (92, 95, 104, 255); g[9:18, 6:13] = (44, 45, 52, 255); g[9:12, 13:17] = (50, 52, 60, 255); g[2:4, 28:30] = (40, 41, 48, 255); TEX["gun"] = pre(_I.fromarray(g))
    b = np.zeros((9, 120, 4), np.float32); x = np.linspace(0, 1, 120)[None, :]; y = np.linspace(-1, 1, 9)[:, None]; al = np.clip(1 - abs(y) ** 1.6, 0, 1) * x ** 1.4
    b[..., 0], b[..., 1], b[..., 2] = 1, .86 + .14 * x, .55 + .45 * x; b[..., 3] = al; b[..., :3] *= b[..., 3:]; TEX["bullet"] = b
    q = np.linspace(-1, 1, 64); X, Y = np.meshgrid(q, q); R, A = np.hypot(X, Y), np.arctan2(Y, X); al = np.clip(1.15 - R * (1.5 + 1.1 * np.cos(A * 5)), 0, 1); f = np.zeros((64, 64, 4), np.float32); hot = np.clip(1.25 - R * 1.7, 0, 1); f[..., 0], f[..., 1], f[..., 2] = 1, .80 + .2 * hot, .30 + .7 * hot; f[..., 3] = np.clip(al * 1.5, 0, 1); al = f[..., 3]; f[..., :3] *= al[..., None]; TEX["flash"] = f
OWN = {"gun": .36, "bullet": .95, "flash": .46}
def tex(k):
    if k not in TEX:
        if k == "gun": own_pictures()
        elif k.startswith("melon:"): n = k[6:]; t = PART.get(n) or PART[n[:-1]]; TEX[k] = pre(t.resize((t.width * 8, t.height * 8), _I.NEAREST))
        else: TEX[k] = pre(_I.open(TD + k + '.png'))
    return TEX[k]
own_pictures()
def level(k, s):
    """a picture that is drawn much smaller is shrunk first, so it does not flicker"""
    t, n = tex(k), 0
    while s < .55 and min(t.shape[:2]) > 8 and n < 4:
        n += 1; s *= 2
        if (k, n) not in SMALL: h, w = t.shape[:2]; SMALL[(k, n)] = cv2.resize(t, (max(2, w // 2), max(2, h // 2)), interpolation=cv2.INTER_AREA)
        t = SMALL[(k, n)]
    return t, n
def put(im, k, sx, sy, a, x, y, ppm, col=1, al=1.0):
    kx, ky = sx * TX * ppm, sy * TX * ppm
    if k.startswith("melon:"): kx, ky = kx / 8, ky / 8
    if abs(kx) < 1e-6 or abs(ky) < 1e-6: return
    full = tex(k); t, n = level(k, max(abs(kx), abs(ky))); W0, H0 = full.shape[1], full.shape[0]; fx, fy = W0 / t.shape[1], H0 / t.shape[0]; kx *= fx; ky *= fy
    h, w = t.shape[:2]; c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); hw, hh = w / 2, h / 2
    ex, ey = abs(c * kx) * hw + abs(s * ky) * hh, abs(s * kx) * hw + abs(c * ky) * hh
    x0, y0, x1, y1 = max(0, math.floor(x - ex)), max(0, math.floor(y - ey)), min(im.shape[1], math.ceil(x + ex) + 1), min(im.shape[0], math.ceil(y + ey) + 1)
    if x1 <= x0 or y1 <= y0: return
    # picture -> canvas (canvas y goes down, the angle is counter-clockwise)
    M = np.array([[c * kx, s * ky, x - x0 - c * kx * (hw - .5) - s * ky * (hh - .5) - .5], [-s * kx, c * ky, y - y0 + s * kx * (hw - .5) - c * ky * (hh - .5) - .5]], np.float64)
    q = cv2.warpAffine(t, M, (x1 - x0, y1 - y0), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT, borderValue=(0, 0, 0, 0))
    if col != 1 or al < .999: m = (col if col != 1 else (1, 1, 1)); al = min(1, al); q *= np.array([m[0] * al, m[1] * al, m[2] * al, al], np.float32)
    R = im[y0:y1, x0:x1]; R *= 1 - q[..., 3:]; R += q[..., :3]
FRONT = 100000
GREY = dict(base=(125, 123, 118), thin=(118.5, 116.5, 111.5), five=(110, 108, 104), ground=(47, 47, 48), edge=(38, 38, 39))
DARK = dict(base=(12, 13, 22), thin=(17, 18, 30), five=(22, 24, 40), ground=(7, 7, 12), edge=(26, 28, 46))
LOOK = [GREY]
def look(k): return np.array(LOOK[0][k], np.float32) / 255
def room(cx, ppm, gy):
    """a plain grey map like the one he will stand on, with a faint line at every metre"""
    im = np.empty((VH, VW, 3), np.float32); im[:] = look('base'); hgt = int(min(VH, max(0, math.ceil(gy))))
    thin, five = look('thin'), look('five')
    if ppm > 26:
        for m in range(int(cx - VW / ppm / 2) - 1, int(cx + VW / ppm / 2) + 2):
            X = VW / 2 + (m - cx) * ppm; i = int(round(X))
            if 0 <= i < VW - 3: im[:hgt, i:i + 3] = five if m % 5 == 0 else thin
        for k in range(1, int(max(gy, 0) / ppm) + 1):
            Y = int(round(gy - k * ppm))
            if 0 <= Y < VH - 3: im[Y:Y + 3] = five if k % 5 == 0 else thin
    return im
def box(im, X, Y, r_, col):
    m = np.array(col if col != 1 else (1, 1, 1), np.float32); x0, y0, x1, y1 = [int(round(v)) for v in (X - r_, Y - r_, X + r_, Y + r_)]
    if x1 < 0 or y1 < 0 or x0 >= VW or y0 >= VH: return
    e = tuple(float(v) for v in np.array((.41, .285, .16), np.float32) * m); w = max(1, int(r_ * .13)); cv2.rectangle(im, (x0, y0), (x1, y1), tuple(float(v) for v in np.array((.588, .408, .227), np.float32) * m), -1)
    for k in range(1, 4): X_ = x0 + (x1 - x0) * k // 4; cv2.line(im, (X_, y0), (X_, y1), tuple(float(v) for v in np.array((.52, .36, .2), np.float32) * m), max(1, w // 3))
    cv2.line(im, (x0, y1), (x1, y0), e, w, cv2.LINE_AA); cv2.rectangle(im, (x0, y0), (x1, y1), e, w)
def lay(im, items, P, cx, gy):
    for kind, x, y, a, sx, sy, col, al, o in items:
        if al is None or al < .012: continue
        col = tuple(col) if isinstance(col, list) else col; X, Y = VW / 2 + (x - cx) * P, gy - y * P
        if kind == "box": box(im, X, Y, .25 * P, col); continue
        if kind in OWN: k = OWN[kind] * 51.1 / tex(kind).shape[1]; sx, sy = sx * k, abs(sx) * k if kind != "bullet" else k
        put(im, kind, sx, sy, a, X, Y, P, col, al)
def scene(fr):
    """one picture of the film, 1920 x 1080, as numbers 0..1 (red, green, blue)"""
    P, cx, low = fr["z"] * 1.5, fr["cx"], fr["low"]
    if fr.get("cam"): cx, cy, z_ = fr["cam"]; P = VH / 2 / z_; low = VH / 2 / P - cy
    gy = VH - low * P; im = room(cx, P, gy); L = sorted(fr["s"], key=lambda q: q[8]); lay(im, [q for q in L if q[8] < FRONT], P, cx, gy)
    if gy < VH: g = max(0, int(round(gy))); im[g:] = look('ground'); im[g:g + max(2, int(.02 * P))] = look('edge')
    lay(im, [q for q in L if q[8] >= FRONT], P, cx, gy); return np.clip(im, 0, 1)
def mix(f0, f1, u):
    """the picture between two pictures (for slow motion): everything moves on evenly, what jumps or is new just appears"""
    if u < .02: return f0
    def keyed(f):
        n, d = {}, {}
        for q in f["s"]: k = (q[0], q[8] if not q[0].startswith("melon") else 0); n[k] = n.get(k, 0) + 1; d[(k, n[k])] = q
        return d
    A, B_ = keyed(f0), keyed(f1); out = []
    for k, a in A.items():
        b = B_.get(k)
        if b is None:
            if u < .5: out.append(a)
            continue
        far = math.hypot(b[1] - a[1], b[2] - a[2]); da = (b[3] - a[3] + 180) % 360 - 180
        if far > 1.2 or a[4] * b[4] < 0 or (abs(b[7] or 0) > .02) != (abs(a[7] or 0) > .02): out.append(a if u < .5 else b); continue
        l = lambda i: a[i] + (b[i] - a[i]) * u
        ca, cb = [(c if c != 1 else (1, 1, 1)) for c in (a[6], b[6])]; out.append([a[0], l(1), l(2), a[3] + da * u, l(4), l(5), 1 if a[6] == 1 and b[6] == 1 else tuple(round(x + (y - x) * u, 3) for x, y in zip(ca, cb)), (a[7] or 0) + ((b[7] or 0) - (a[7] or 0)) * u, a[8]])
    if u >= .5: out += [b for k, b in B_.items() if k not in A]
    f = dict(f0); f["s"] = out
    for k in ("cx", "z", "low"): f[k] = f0[k] + (f1[k] - f0[k]) * u
    if f0.get("cam") and f1.get("cam"): f["cam"] = [x + (y - x) * u for x, y in zip(f0["cam"], f1["cam"])]
    return f
def save(im, path, q=94): cv2.imwrite(path, (np.clip(im, 0, 1)[..., ::-1] * 255 + .5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, q])
def sheet(name, L, out, cols=5, w=480):
    F = json.load(open('yoru/show/film/%s.json' % name)); h = w * 9 // 16; r = (len(L) + cols - 1) // cols; o = np.zeros((r * (h + 4), cols * (w + 4), 3), np.float32); o[..., 0] = .7
    for k, n in enumerate(L):
        im = cv2.resize(scene(F[min(n, len(F) - 1)]), (w, h), interpolation=cv2.INTER_AREA); im = np.ascontiguousarray((im * 255).astype(np.uint8)); cv2.putText(im, str(n), (6, 20), cv2.FONT_HERSHEY_SIMPLEX, .6, (255, 255, 0), 2, cv2.LINE_AA); im = im.astype(np.float32) / 255; y, x = k // cols * (h + 4), k % cols * (w + 4); o[y:y + h, x:x + w] = im
    save(o, out); return len(F)
if __name__ == "__main__" and len(sys.argv) > 1 and sys.argv[1] == "sheet": print(sys.argv[2], sheet(sys.argv[2], [int(v) for v in sys.argv[3].split(',')], sys.argv[4], *[int(v) for v in sys.argv[5:]]), "pictures")
