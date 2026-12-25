# THE PAGES THAT DESCRIBE YORU, common tools. A page is 1920 x 1080 units, drawn K times as large. It is cut into slanted panels, all with the slant of the letters (S).
import sys
sys.argv = ['x']; exec(open('yoru/show/fast.py').read())
from PIL import Image, ImageDraw, ImageFont
K = 4 / 3; PW, PH = int(1920 * K), int(1080 * K); S = .1655
I_ = '/usr/share/fonts/opentype/inter/'; KANJI = '/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf'; FN = {}
def font(n, s):
    s = int(round(s * K))
    if (n, s) not in FN: FN[(n, s)] = ImageFont.truetype(I_ + n + '.otf' if '/' not in n else n, s)
    return FN[(n, s)]
FILM = {}
def film(p):
    if p not in FILM: FILM[p] = json.load(open('yoru/%s.json' % p))
    return FILM[p]
# ---- his own pictures stay sharp pixels when they are drawn large
BIGGER = 4; tex_, put_ = tex, put
def body(k): return k.split('_')[0] in ('robe', 'skirt', 'sleeve', 'sleeveB', 'veil', 'cord') or k in ('head', 'headB', 'body', 'uarm', 'fore', 'hand', 'handB', 'handC', 'fistB', 'thigh', 'shin', 'foot', 'sword', 'scabbard', 'run', 'hurt', 'c_run', 'c_dash', 'c_cutA', 'c_cutB', 'c_stand', 'c_sit', 'face')
def tex(k):
    if k.startswith('N:'):
        if k not in TEX: im = _I.open(TD + k[2:] + '.png').convert('RGBA'); TEX[k] = pre(im.resize((im.width * BIGGER, im.height * BIGGER), _I.NEAREST))
        return TEX[k]
    return tex_(k)
def put(im, k, sx, sy, a, x, y, ppm, col=1, al=1.0):
    if body(k) and max(abs(sx), abs(sy)) * TX * ppm > .8: k, sx, sy = 'N:' + k, sx / BIGGER, sy / BIGGER
    put_(im, k, sx, sy, a, x, y, ppm, col, al)
# ---- backgrounds. Every one gives a picture h x w (0..1)
def ramp(h, w, stops):
    y = np.linspace(0, 1, h); c = np.stack([np.interp(y, [s[0] for s in stops], [s[1][i] / 255 for s in stops]) for i in range(3)], -1).astype(np.float32); return np.repeat(c[:, None], w, 1)
def glow(im, x, y, r, col, al):
    h, w = im.shape[:2]; Y, X = np.mgrid[0:h, 0:w].astype(np.float32); m = (np.exp(-(((X - x) ** 2 + (Y - y) ** 2) / r ** 2)) * al)[..., None]; im += (np.array(col, np.float32) / 255 - im) * m
def stars(im, n, seed, low=1.0, col=(200, 212, 255)):
    g = np.random.default_rng(seed); h, w = im.shape[:2]
    for _ in range(n): x, y, s, a = int(g.integers(0, w)), int(g.random() ** 1.5 * h * low), int(g.choice([2, 3, 3, 4])) * SS, float(g.uniform(.12, .6)); q = im[y:y + s, x:x + s]; q += (np.array(col, np.float32) / 255 - q) * a
LOOKS = {
 "night": dict(sky=[(0, (17, 19, 44)), (.55, (45, 52, 96)), (1, (98, 110, 160))], ground=(11, 12, 24), edge=(120, 134, 190)),
 "gold": dict(sky=[(0, (22, 13, 17)), (.55, (56, 33, 33)), (1, (124, 80, 54))], ground=(17, 11, 12), edge=(214, 164, 92)),
 "white": dict(sky=[(0, (246, 246, 242)), (1, (246, 246, 242))], ground=(20, 20, 22), edge=(20, 20, 22)),
 "grey": dict(sky=[(0, (22, 23, 28)), (.55, (50, 52, 60)), (1, (92, 95, 106))], ground=(14, 14, 17), edge=(150, 154, 166)),
 "black": dict(sky=[(0, (3, 3, 5)), (1, (9, 10, 14))], ground=(24, 24, 28), edge=(70, 72, 80)),
}
SS = 2                                                      # (every scene is drawn twice as large and shrunk: thin lines stay smooth)
def stage(items, w, h, ppm, cx, ground, look, seed=1, haze=None, drop=('night',), starry=26, paint=None):
    """a scene of the film: w x h units, ppm units a metre, cx = metre in the middle, ground = units of ground at the bottom. (His pictures lie behind the ground, as in the game)"""
    global VW, VH, K
    w0, h0, k0 = int(round(w * K)), int(round(h * K)), K; K = K * SS
    W_, H_, P = w0 * SS, h0 * SS, ppm * K; VW, VH = W_, H_; gy = H_ - ground * K; L = LOOKS[look]
    im = ramp(H_, W_, [(a * gy / H_, c) for a, c in L['sky']] + [(1, L['sky'][-1][1])])
    if starry: stars(im, starry, seed, .55)
    for q in haze or []: glow(im, W_ / 2 + (q[0] - cx) * P, gy - q[1] * P, q[2] * P, q[3], q[4])
    if paint: paint(im, lambda x: W_ / 2 + (x - cx) * P, lambda y: gy - y * P, P)
    I = sorted([q for q in items if q[0] not in drop], key=lambda q: q[8])
    lay(im, [q for q in I if q[8] < FRONT], P, cx, gy); g = int(round(gy)); im[g:] = np.array(L['ground'], np.float32) / 255; im[g:g + max(1, int(2 * K))] = np.array(L['edge'], np.float32) / 255
    lay(im, [q for q in I if q[8] >= FRONT], P, cx, gy); K = k0; return cv2.resize(np.clip(im, 0, 1), (w0, h0), interpolation=cv2.INTER_AREA)
# ---- the page
def edge(xb, y): return xb + (1080 - y) * S                 # an edge that would touch the lower border of the page at xb
class Page:
    def __init__(s, col): s.im = np.empty((PH, PW, 3), np.float32); s.im[:] = np.array(col, np.float32) / 255
    def panel(s, x0, x1, y0, y1, make, rim=None):
        """x0, x1: where the slanted sides would touch the lower border of the page. make(w, h) gives the picture for the box round the panel"""
        a, b = max(0, int(math.floor(edge(x0, y1)))), min(1920, int(math.ceil(edge(x1, y0)))); w, h = b - a, y1 - y0; q = make(w, h); X, Y, H_, W_ = int(round(a * K)), int(round(y0 * K)), q.shape[0], q.shape[1]
        H_, W_ = min(H_, PH - Y), min(W_, PW - X); q = q[:H_, :W_]; F = 4; m = np.zeros((H_ * F // 2, W_ * F // 2), np.uint8); f = F / 2
        P_ = [((edge(x0, y0) - a) * K * f, 0), ((edge(x1, y0) - a) * K * f, 0), ((edge(x1, y1) - a) * K * f, h * K * f + 2), ((edge(x0, y1) - a) * K * f, h * K * f + 2)]
        cv2.fillPoly(m, [np.array([[int(round(u * 16)), int(round(v * 16))] for u, v in P_], np.int32)], 255, cv2.LINE_AA, 4); m = (cv2.resize(m, (W_, H_), interpolation=cv2.INTER_AREA).astype(np.float32) / 255)[..., None]
        R = s.im[Y:Y + H_, X:X + W_]; R *= 1 - m; R += q * m
    def text(s, x, y, t, f, size, col, al=1.0, gap=None):
        q = Image.new('L', (int(PW * .8), int(size * K * 1.6))); d = ImageDraw.Draw(q); F_ = font(f, size)
        if gap is None: d.text((20, 0), t, font=F_, fill=255); wide = d.textlength(t, font=F_)
        else:
            u = 20
            for c in t: d.text((u, 0), c, font=F_, fill=255); u += d.textlength(c, font=F_) + gap * K
            wide = u - 20 - gap * K
        a = np.asarray(q).astype(np.float32)[..., None] / 255 * al; X, Y = int(round(x * K)) - 20, int(round(y * K)); s.over(a * np.array(col, np.float32) / 255, a, X, Y); return wide / K
    def over(s, rgb, a, X, Y):
        h, w = rgb.shape[:2]; x0, y0, x1, y1 = max(0, X), max(0, Y), min(PW, X + w), min(PH, Y + h)
        if x1 <= x0 or y1 <= y0: return
        R = s.im[y0:y1, x0:x1]; R *= 1 - a[y0 - Y:y1 - Y, x0 - X:x1 - X]; R += rgb[y0 - Y:y1 - Y, x0 - X:x1 - X]
    def icon(s, n, x, y, size):
        q = np.array(_I.open(TD + 'buttons/' + n + '.png').convert('RGBA')).astype(np.float32) / 255; q[..., :3] *= q[..., 3:]; z = int(round(size * K)); q = cv2.resize(q, (z, z), interpolation=cv2.INTER_AREA); s.over(q[..., :3], q[..., 3:], int(round(x * K - z / 2)), int(round(y * K - z / 2)))
    def badge(s, x, y, size, draw):
        """a round sign of my own, drawn 4 times as large and shrunk: draw(d, r) on a square with its middle at 0, 0"""
        z = int(round(size * K)); q = Image.new('RGBA', (z * 4, z * 4)); draw(ImageDraw.Draw(q), z * 4); q = np.array(q.resize((z, z), Image.LANCZOS)).astype(np.float32) / 255; q[..., :3] *= q[..., 3:]; s.over(q[..., :3], q[..., 3:], int(round(x * K - z / 2)), int(round(y * K - z / 2)))
    def words(s, x, y, name, lines, big=42, small=26, col=(255, 255, 255), soft=(204, 210, 228)):
        s.text(x, y, name, 'Inter-BlackItalic', big, col)
        for i, t in enumerate(lines): s.text(x, y + big * 1.22 + i * small * 1.27, t, 'Inter-Medium', small, soft)
    def slash(s, xb, thick, col, power=1.0):
        """one cut through the whole page, thin at both ends"""
        F = np.zeros((PH, PW), np.float32); Y = np.arange(PH, dtype=np.float32) / K; t = np.clip((Y + 60) / 1200, 0, 1); half = thick / 2 * np.power(np.sin(np.pi * t), .55); X = np.arange(PW, dtype=np.float32) / K; c = edge(xb, Y)
        F = np.clip((half[:, None] - np.abs(X[None] - c[:, None])) * K + .5, 0, 1); g1, g2 = cv2.GaussianBlur(F, (0, 0), 7 * K), cv2.GaussianBlur(F, (0, 0), 26 * K); m = np.clip(g1 * 1.5 * power + g2 * 1.9 * power, 0, 1)[..., None]; s.im += (np.array(col, np.float32) / 255 - s.im) * m * .85; s.im += (1 - s.im) * F[..., None]
    def title(s, x, y, size, col, sub, subcol, cut=(.58, 10, -4)):
        """his name, cut in two by a slash, the upper half has slid away; below it what the page is about"""
        w, h = int(660 * K), int(size * 1.35 * K); q = Image.new('L', (w, h)); d = ImageDraw.Draw(q); u = 10 * K
        for c in "YORU": d.text((u, 0), c, font=font('Inter-BlackItalic', size), fill=255); u += d.textlength(c, font=font('Inter-BlackItalic', size)) - size * .02 * K
        a = np.asarray(q).astype(np.float32) / 255; Y, X = np.mgrid[0:h, 0:w].astype(np.float32); line = size * K * (cut[0] + .165) - (X - u / 2) * .13; up = np.clip(line - 1.6 * K - Y, 0, 1); dn = np.clip(Y - line - 1.6 * K, 0, 1); C = np.array(col, np.float32) / 255
        for m, ox, oy in ((dn, 0, 0), (up, cut[1], cut[2])): m = (a * m)[..., None]; s.over(m * C, m, int(round((x - 10 + ox) * K)), int(round((y + oy) * K)))
        s.text(x + 26, y + size * 1.18, sub, 'Inter-ExtraBoldItalic', 40, subcol, gap=5)
    def bar(s, x, y, w, h, u, col):
        for v, c in ((1, (70, 72, 88)), (u, col)):
            W_, H_ = int(w * v * K), int(h * K); m = np.zeros((H_, int(w * K) + 4, 1), np.float32); sl = S * H_; X = np.arange(m.shape[1])[None].astype(np.float32); Y = np.arange(H_)[:, None].astype(np.float32); m[..., 0] = np.clip(X - (sl - Y * S) + .5, 0, 1) * np.clip(W_ - (Y * S) - X + .5, 0, 1); s.over(m * np.array(c, np.float32) / 255, m, int(x * K), int(y * K))
    def save(s, path): Image.fromarray((np.clip(s.im, 0, 1) * 255 + .5).astype(np.uint8)).save(path, optimize=True); print(path, s.im.shape[1], 'x', s.im.shape[0], os.path.getsize(path) // 1024, 'KB')
def moon(size, seed=4):
    """a moon of large pixels, my own"""
    n = 46; Y, X = np.mgrid[0:n, 0:n] - (n - 1) / 2; r = np.hypot(X, Y); a = (r < n / 2 - .3).astype(np.float32); c = np.empty((n, n, 3), np.float32); c[:] = (222, 230, 250); c[(X + Y * .55) > 12.5] = (200, 211, 240); c[(X + Y * .55) > 19.5] = (176, 189, 226)
    for x, y, q in ((-9, -8, 4.6), (3, -13, 2.4), (-3, 4, 3.2), (-13, 6, 2.1), (8, 0, 2.6), (2, 13, 3.6), (12, 9, 1.8), (-7, 15, 1.7)): m = np.hypot(X - x, Y - y) < q; c[m] -= (22, 21, 15); m2 = (np.hypot(X - x, Y - y) < q) & (np.hypot(X - x - .9, Y - y - .9) > q - .4); c[m2] += (15, 14, 9)
    z = int(round(size * K / n)) * n; return cv2.resize(np.dstack([c / 255 * a[..., None], a]).astype(np.float32), (z, z), interpolation=cv2.INTER_NEAREST)
# ---- signs for things that have no button: the same round as my buttons, but the ring is dashed
BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
SIGN = {
 'DODGE': (10, ["..oo......##..", "..oo......##..", ".oooo....####.", ".oooo....####.", ".oooo....####.", ".oooo....####.", "..oo......##..", "..oo......##..", "..oo......##.."]),
 'VEIL': (10, ["...######...", "..########..", "..##oooooo..", "..##oooooo..", "..##oooooo..", "..##.oooooo.", "...##.ooooo.", ".....oo.ooo.", "....o....o.."]),
 'BLOOD': (10, ["....##....", "....##....", "...####...", "..######..", ".########.", ".##o#####.", ".##o#####.", "..##o###..", "...####..."]),
 'GONE': (10, ["...#####...", ".##...o###.", ".#...oo..#.", "#...oo....#", "#..oo.....#", "#.oo......#", ".#o......#.", ".##.....##.", "...#####..."]),
 'LAST': (11, ["..#####..", ".##...##.", "......##.", "...####..", "......##.", "......##.", ".##...##.", "..#####.."]),
 'END': (10, ["...............", "...............", "..........###..", ".....####.####.", "...######.####.", "o########.###oo", "rrrrrrrrrrrrrrr", "...r....rrr..r.", ".........r....."]),
}
def sign(word, gold=False, tint=None):
    s = 256; im = Image.new('RGBA', (s * 2, s * 2)); d = ImageDraw.Draw(im); d.ellipse((12, 12, s * 2 - 13, s * 2 - 13), fill=(16, 17, 40, 248) if gold else (17, 21, 48, 245)); col = (252, 212, 84, 255) if gold else (206, 218, 244, 255)
    for i in range(16): d.arc((12, 12, s * 2 - 13, s * 2 - 13), i * 22.5 + 4, i * 22.5 + 18.5, fill=col, width=26)
    d.ellipse((50, 50, s * 2 - 51, s * 2 - 51), outline=(150, 108, 20, 255) if gold else (78, 98, 176, 255), width=5); im = im.resize((s, s), Image.LANCZOS); d = ImageDraw.Draw(im); px, a = SIGN[word]; w = len(a[0]) * px; A, B_ = tint or (((255, 246, 190), (222, 160, 44)) if gold else ((226, 234, 255), (118, 144, 224)))
    for y, row in enumerate(a):
        for x, v in enumerate(row):
            if v in '#or': d.rectangle((128 - w // 2 + x * px, 56 + y * px, 128 - w // 2 + x * px + px - 1, 56 + y * px + px - 1), fill=(A if v == '#' else B_ if v == 'o' else (214, 34, 38)) + (255,))
    size = 46
    while d.textlength(word, font=ImageFont.truetype(BOLD, size)) > 150: size -= 1
    f = ImageFont.truetype(BOLD, size); d.text(((s - d.textlength(word, font=f)) / 2, 205 - size * .95), word, font=f, fill=(240, 245, 255, 255), stroke_width=4, stroke_fill=(10, 13, 32, 255)); return im
def icon_(p, n, x, y, size):
    if isinstance(n, str): p.icon(n, x, y, size); return
    q = np.array(n).astype(np.float32) / 255; q[..., :3] *= q[..., 3:]; z = int(round(size * K)); q = cv2.resize(q, (z, z), interpolation=cv2.INTER_AREA); p.over(q[..., :3], q[..., 3:], int(round(x * K - z / 2)), int(round(y * K - z / 2)))
def seal(p, x, y, size, col=(196, 36, 44)):
    """his name as a red stamp: 'yoru', night"""
    z = int(round(size * K)); q = Image.new('L', (z * 2, z * 2)); d = ImageDraw.Draw(q); d.rounded_rectangle((2, 2, z * 2 - 3, z * 2 - 3), z * .22, fill=255); f = ImageFont.truetype(KANJI, int(z * 1.62)); b = d.textbbox((0, 0), '夜', font=f); d.text((z - (b[0] + b[2]) / 2, z - (b[1] + b[3]) / 2), '夜', font=f, fill=0, stroke_width=max(1, z // 34), stroke_fill=0)
    m = np.asarray(q.resize((z, z), Image.LANCZOS)).astype(np.float32) / 255; g = np.random.default_rng(3).random((z // 3 + 1, z // 3 + 1)); m = m * (1 - .55 * (cv2.resize(g.astype(np.float32), (z, z), interpolation=cv2.INTER_NEAREST) > .93)); m = m[..., None]; p.over(m * np.array(col, np.float32) / 255, m, int(round(x * K)), int(round(y * K)))
def panel(p, x0, x1, y0, y1, look, src, ppm, cx, strip, icon, name, lines, haze=(), big=42, small=28, isize=112, dy=3, tx=0, **k):
    """one move: the scene, below it the strip with its button, its name and two short lines"""
    p.panel(x0, x1, y0, y1, lambda w, h: stage(src, w, h, ppm, cx, strip, look, haze=haze, **k)); x = edge(x0, y1 - strip / 2) + tx
    if icon is not None: icon_(p, icon, x + 20 + isize / 2, y1 - strip / 2 - (3 if isize > 100 else 1), isize)
    p.words(x + 20 + (isize + 16 if icon is not None else 8), y1 - strip + dy, name, lines, big, small)
# ---- weapons and machines of my own (drawn pixel by pixel), kept 8 times as large so that they stay sharp
import runpy
ART = runpy.run_path('yoru/v26/things_art.py')['art']
def things(I):
    for q in I:
        if q[0].startswith('thing:') and q[0] not in TEX: im = ART(q[0][6:]); TEX[q[0]] = pre(im.resize((im.width * 8, im.height * 8), _I.NEAREST))
    return [q if not q[0].startswith('thing:') else q[:4] + [q[4] / 8, q[5] / 8] + q[6:] for q in I]
