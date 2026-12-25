# draws the pictures of the showcase: show_draw.py <outdir> <part> <parts>   |   show_draw.py look <out.jpg> <second,second,...> [columns] [width]
import sys, json, os, math
ARG = sys.argv[1:]; sys.argv = ['x']; exec(open('yoru/show/fast.py').read()); exec(open('yoru/show/show_list.py').read().split('if __name__')[0])
from PIL import Image, ImageDraw, ImageFont
I_ = '/usr/share/fonts/opentype/inter/'; FN = {}
def font(n, s):
    if (n, s) not in FN: FN[(n, s)] = ImageFont.truetype(I_ + n + '.otf' if '/' not in n else n, s)
    return FN[(n, s)]
KANJI = '/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf'
FILM = {}
def film(s):
    if s not in FILM:
        if len(FILM) > 3: FILM.pop(next(iter(FILM)))
        FILM[s] = json.load(open('yoru/show/film/%s.json' % s))
    return FILM[s]
def arr(im): a = np.asarray(im.convert('RGBA')).astype(np.float32) / 255; a = a.copy(); a[..., :3] *= a[..., 3:]; return a
def over(im, a, x, y, al=1.0):
    """lays a finished picture (premultiplied) on the canvas at whole pixels"""
    x, y = int(round(x)), int(round(y)); h, w = a.shape[:2]; x0, y0, x1, y1 = max(0, x), max(0, y), min(im.shape[1], x + w), min(im.shape[0], y + h)
    if x1 <= x0 or y1 <= y0 or al < .004: return
    q = a[y0 - y:y1 - y, x0 - x:x1 - x]; R = im[y0:y1, x0:x1]; R *= 1 - q[..., 3:] * al; R += q[..., :3] * al
def spaced(d, x, y, t, f, fill, gap):
    for ch in t: d.text((x, y), ch, font=f, fill=fill); x += d.textlength(ch, font=f) + gap
    return x - gap
def wide(d, t, f, gap): return sum(d.textlength(c, font=f) + gap for c in t) - gap
LAY = {}
def words(icon, name, text):
    k = ("w", bool(icon), name, text)
    if k not in LAY:
        im = Image.new('RGBA', (1400, 170)); d = ImageDraw.Draw(im); x = 206 if icon else 56
        d.text((x, 20), name, font=font('Inter-Black', 62), fill=(255, 255, 255)); d.text((x + 2, 99), text, font=font('Inter-Medium', 35), fill=(208, 211, 221)); LAY[k] = arr(im)
    return LAY[k]
def tag(form):
    k = ("t", form)
    if k not in LAY:
        im = Image.new('RGBA', (460, 70)); d = ImageDraw.Draw(im); t = ("FIRST FORM", "SECOND FORM")[form - 1]; f = font('Inter-Bold', 28); w = wide(d, t, f, 4)
        d.rounded_rectangle((0, 0, w + 48, 56), 28, fill=(14, 14, 22, 150)); spaced(d, 24, 11, t, f, ((236, 239, 248), (255, 208, 112))[form - 1], 4); LAY[k] = arr(im)
    return LAY[k]
def health(hp, top):
    k = ("h", hp, top)
    if k not in LAY:
        if len(LAY) > 300: LAY.clear()
        im = Image.new('RGBA', (440, 120)); d = ImageDraw.Draw(im); spaced(d, 0, 12, "HEALTH", font('Inter-Bold', 24), (164, 167, 178), 3); t = "%d / %d" % (hp, top); f = font('Inter-ExtraBold', 34); d.text((420 - d.textlength(t, font=f), 2), t, font=f, fill=(255, 255, 255))
        t = "my test world, not the game"; f = font('Inter-Medium', 22); d.text((420 - d.textlength(t, font=f), 84), t, font=f, fill=(134, 137, 148)); LAY[k] = arr(im)
    return LAY[k]
def icon(n):
    k = "icon:" + n
    if k not in TEX: TEX[k] = pre(_I.open(TD + 'buttons/' + n + '.png').convert('RGBA'))
    return k
def button(im, n, x, y, size, k=1.0, lit=0.0):
    t = icon(n); h, w = tex(t).shape[:2]; s = size / w / TX * k
    put(im, t, s, s, 0, x, y, 1.0, (1 + lit, 1 + lit, 1 + lit) if lit else 1)
def bar(im, x, y, w, h, u, ghost, col):
    def rr(x0, x1, c, a=1.0):
        if x1 - x0 < 1: return
        m = np.zeros((h + 4, w + 4), np.uint8); r = h // 2; a0, a1 = int(x0 - x) + 2, int(x1 - x) + 2; a1 = max(a1, a0 + h)
        cv2.circle(m, (a0 + r, 2 + r), r, 255, -1, cv2.LINE_AA); cv2.circle(m, (a1 - r, 2 + r), r, 255, -1, cv2.LINE_AA); cv2.rectangle(m, (a0 + r, 2), (a1 - r, 2 + 2 * r), 255, -1)
        q = (m.astype(np.float32) / 255 * a)[..., None]; R = im[y - 2:y + h + 2, x - 2:x + w + 2]; R *= 1 - q; R += q * np.array(c, np.float32) / 255
    rr(x, x + w, (74, 74, 80))
    if ghost > u + .001: rr(x, x + max(h, w * ghost), (255, 255, 255), .9)
    if u > .002: rr(x, x + max(h, w * u), col)
def pressed(s, b, p):
    """how many pictures ago this button was pressed"""
    F = film(s); n = None
    for i in range(max(1, int(p) - 40), int(p) + 1):
        if b in F[i]["btn"] and b not in F[i - 1]["btn"]: n = p - i
    return n
NUMBER = {"slash": 1, "dash": 2, "draw": 3, "storm": 4, "jump": 5, "auto": 6, "run": 7, "white": 8, "rampage": 9, "aircuts": 10}
def slowtag():
    if ("sl",) not in LAY:
        im = Image.new('RGBA', (460, 70)); d = ImageDraw.Draw(im); f = font('Inter-Bold', 28); w = wide(d, "SLOW MOTION", f, 4); d.rounded_rectangle((0, 0, w + 48, 56), 28, fill=(14, 14, 22, 150)); spaced(d, 24, 11, "SLOW MOTION", f, (150, 214, 255), 4); LAY[("sl",)] = arr(im); LAY[("sw",)] = int(w + 48)
    return LAY[("sl",)]
def hud(im, q, p, j, sp=1.0):
    F = film(q["s"]); f = F[int(p)]; c = [c for c in q["cap"] if p >= c[0]][-1]; first = c is q["cap"][0]; age = j if first else p - c[0]
    im[910:] = im[910:] * .10 + look('ground') * .90                                                   # (his ground: everywhere the same dark strip for the words)
    e = 1 - (1 - min(1, age / 14)) ** 3; over(im, words(*c[1:]), -46 * (1 - e), 910, e)
    if c[1] == "stick":
        cv2.circle(im, (112, 995), 64, (.07, .08, .18), -1, cv2.LINE_AA); cv2.circle(im, (112, 995), 64, (.83, .87, .96), 5, cv2.LINE_AA); st = sum(F[max(0, int(p) - i)]["stick"] for i in range(5)) / 5
        cv2.circle(im, (int(112 + st * 32), 995), 28, (.83, .87, .96), -1, cv2.LINE_AA)
    elif c[1]:
        n = pressed(q["s"], NUMBER[c[1]], p); k = 1 - .15 * math.exp(-((n - 2) / 5) ** 2) if n is not None else 1
        if n is not None and n < 22: u = n / 22; r = int(66 + 40 * (1 - (1 - u) ** 2)); o = im[890:1080, 0:240].copy(); cv2.circle(o, (112, 105), r, (1, 1, 1), max(1, int(9 * (1 - u))), cv2.LINE_AA); im[890:1080, 0:240] += (o - im[890:1080, 0:240]) * (1 - u) * .9
        button(im, c[1], 112, 995, 146, k, .35 * math.exp(-(n / 6) ** 2) if n is not None else 0)
    top = 1000 if f["form"] == 2 else 300; hp = f["hp"]; old = max([F[max(0, int(p) - i)]["hp"] for i in range(0, 26, 2) if F[max(0, int(p) - i)]["form"] == f["form"]] + [hp]); u = min(1, hp / top)
    if q["s"] in ("wake", "down2") and f["form"] == (2 if q["s"] == "wake" else 1) and hp > 0:
        n = next(i for i, g in enumerate(F) if i > 60 and g["form"] == f["form"] and g["hp"] > 0); u *= min(1, max(0, p - n) / (40 if q["s"] == "wake" else 26)) ** .6; hp = top * u
    over(im, health(int(round(hp)), top), 1452, 926); bar(im, 1452, 976, 420, 18, u, min(1, old / top) if u > .99 * hp / top else u, (255, 190, 62) if f["form"] == 2 else (226, 56, 58)); over(im, tag(f["form"]), 40, 36)
    if sp < .97: over(im, slowtag(), 1920 - 40 - LAY[("sw",)], 36, min(1, (1 - sp) / .35))
# ---- the title and the last card
def title(im, j):
    g = .45 * (1 - min(1, j / 16))                                                                  # (never quite black: the first picture is the one a phone shows for the video)
    if ("k",) not in LAY:
        k = Image.new('RGBA', (800, 860)); ImageDraw.Draw(k).text((20, 0), "夜", font=font(KANJI, 760), fill=(46, 50, 88, 150)); LAY[("k",)] = arr(k)
        t = Image.new('RGBA', (1180, 420)); d = ImageDraw.Draw(t); x = 40
        for ch in "YORU": d.text((x, 30), ch, font=font('Inter-BlackItalic', 300), fill=(250, 251, 255)); x += d.textlength(ch, font=font('Inter-BlackItalic', 300)) - 6
        t = arr(t); Y, X = np.mgrid[0:420, 0:1180]; up = np.clip((236 - (X - 590) * .16 - Y) + .5, 0, 1).astype(np.float32)[..., None]; LAY[("u",)], LAY[("d",)] = t * up, t * (1 - up)
        s = Image.new('RGBA', (1100, 90)); spaced(ImageDraw.Draw(s), 6, 10, "EVERYTHING HE DOES", font('Inter-SemiBold', 46), (255, 208, 112), 9); LAY[("s",)] = arr(s)
    over(im, LAY[("k",)], 170, 60, min(1, j / 40)); a = min(1, max(0, (j - 16) / 9)); y = 300 + 26 * (1 - a) ** 2; v = max(0, j - 63); w = 1 - (1 - min(1, v / 16)) ** 3 if v else 0
    if w > 0: over(im, LAY[("d",)], 70 - 9 * w, y + 3 * w, a); over(im, LAY[("u",)], 70 + 17 * w, y - 6 * w, a)
    else: over(im, LAY[("d",)] + LAY[("u",)], 70, y, a)
    if 0 < v < 26:
        u = min(1, v / 5); x0, x1 = 20, 20 + 1230 * u; al = 1 if v < 8 else max(0, 1 - (v - 8) / 18); o = im.copy(); f = lambda x: int(y + 236 - (x - 70 - 590) * .16)
        cv2.line(o, (x0, f(x0)), (int(x1), f(x1)), (.35, .75, 1), 15, cv2.LINE_AA); o = cv2.GaussianBlur(o[200:800], (0, 0), 9); im[200:800] += (np.maximum(o, im[200:800]) - im[200:800]) * al; cv2.line(im, (x0, f(x0)), (int(x1), f(x1)), (al,) * 3 if al > .5 else (.5, .6, .8), max(1, int(5 * al)), cv2.LINE_AA)
    over(im, LAY[("s",)], 116, 690, min(1, max(0, (j - 80) / 14)))
    if g > 0: im *= 1 - g
def card():
    if ("end",) not in LAY:
        k = np.zeros((1080, 1920, 4), np.float32); t = Image.new('RGBA', (1920, 1080)); d = ImageDraw.Draw(t); W_, G_, O_ = (250, 251, 255), (168, 172, 188), (255, 208, 112)
        d.text((96, 54), "YORU", font=font('Inter-BlackItalic', 92), fill=W_)
        rows = [(196, "FIRST FORM", W_, "300 health", ["slash", "dash", "draw", "storm"], ["SLASH", "DASH", "DRAW", "STORM"]), (484, "SECOND FORM", O_, "1000 health, loses 20 every 3 seconds", ["slash", "dash", "rampage", "aircuts", "white"], ["SLASH", "DASH", "RAMPAGE", "AIR CUTS", "WHITE CUT"]),
                (772, "BOTH FORMS", W_, "he also dodges by himself", ["run", "jump", "auto"], ["RUN", "JUMP", "AUTO"])]; f = font('Inter-Bold', 34); g = font('Inter-Medium', 31); h = font('Inter-Bold', 25); I = []
        for y, a, c, b, L, N in rows:
            x = spaced(d, 100, y, a, f, c, 3); d.text((x + 26, y + 3), b, font=g, fill=G_)
            for i, (n, m) in enumerate(zip(L, N)): X = 168 + i * 196; I.append((n, X, y + 128)); d.text((X - d.textlength(m, font=h) / 2, y + 206), m, font=h, fill=W_)
        t2 = "my test world, not the game"; d.text((1872 - d.textlength(t2, font=font('Inter-Medium', 24)), 1034), t2, font=font('Inter-Medium', 24), fill=(120, 124, 140)); LAY[("end",)] = arr(t); LAY[("icons",)] = I
    return LAY[("end",)], LAY[("icons",)]
def end(im, j, n):
    a, I = card(); e = min(1, j / 18); over(im, a, 0, 0, e)
    for i, (b, x, y) in enumerate(I):
        u = min(1, max(0, (j - 8 - i * 2) / 10)); k = 1 + .22 * (1 - u) ** 2
        if u > 0: button(im, b, x, y, 146, k)
    g = max(0, (j - (n - 26)) / 26)
    if g > 0: im *= 1 - g
def shot(k, j):
    """one picture of a shot, with its words"""
    q = SHOTS[k]; p, sp = PLACES[k][j]; F = film(q["s"]); i = int(p); u = p - i; f = F[i] if u < .02 or i + 1 >= len(F) else mix(F[i], F[i + 1], u); LOOK[0] = DARK if "kind" in q else GREY; im = scene(f)
    if q.get("kind") == "title": title(im, j)
    elif q.get("kind") == "end": end(im, j, len(PLACES[k]))
    else: hud(im, q, p, j, sp)
    return np.clip(im, 0, 1)
YY, XX = np.mgrid[0:1080, 0:1920].astype(np.float32)
def cut(A, B, t, way):
    """he slashes the picture in two: a thin line of light, then the halves slide apart and the next shot is behind them"""
    a = math.radians(21 * way); ux, uy = math.cos(a), -math.sin(a); nx, ny = -uy, ux                   # (along the cut, across it)
    D = (XX - 960) * nx + (YY - 540) * ny; S_ = (XX - 960) * ux + (YY - 540) * uy
    if t < 4:
        u = (t + 1) / 4; m = np.clip(1 - np.abs(D) / 3.2, 0, 1) + .55 * np.exp(-(D / 15) ** 2); m *= (S_ < -1200 + 2400 * u); m = np.clip(m, 0, 1)[..., None]; return A * (1 - m) + m * np.array((.86, .96, 1), np.float32)
    v = (t - 3) / (TR - 3); g = 760 * v ** 2.2; s = 210 * v ** 1.6; out = B.copy()
    for w in (-1, 1):
        dx, dy = w * (nx * g + ux * s), w * (ny * g + uy * s); q = cv2.warpAffine(A, np.array([[1, 0, dx], [0, 1, dy]], np.float64), (1920, 1080), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT_101)
        d2 = (D - (dx * nx + dy * ny)) * w; m = np.clip(d2 + .5, 0, 1)[..., None]; sh = np.exp(-np.maximum(-d2, 0) / 26) * (d2 < 0) * .55 * (1 - v)
        out *= 1 - sh[..., None]; out = out * (1 - m) + q * m; e = (np.exp(-(d2 / 5) ** 2) * (1 - v * .6))[..., None]; out = out * (1 - e) + e * np.array((.86, .96, 1), np.float32)
    return out
def picture(n):
    A, B, t = LINE[n]; im = shot(*A)
    if B is not None: im = cut(im, shot(*B) if t >= 4 else im, t, 1 if A[0] % 2 == 0 else -1)
    return im
if ARG and ARG[0] == "look":
    L = [min(len(LINE) - 1, int(float(v) * 60)) for v in ARG[2].split(',')]; cols = int(ARG[3]) if len(ARG) > 3 else 3; w = int(ARG[4]) if len(ARG) > 4 else 640; h = w * 9 // 16; r = (len(L) + cols - 1) // cols; o = np.zeros((r * (h + 6), cols * (w + 6), 3), np.float32); o[..., 0] = .7
    for k, n in enumerate(L): y, x = k // cols * (h + 6), k % cols * (w + 6); o[y:y + h, x:x + w] = cv2.resize(picture(n), (w, h), interpolation=cv2.INTER_AREA)
    save(o, ARG[1])
elif ARG:
    out, a, n = ARG[0], int(ARG[1]), int(ARG[2]); os.makedirs(out, exist_ok=True)
    for k in range(len(LINE)):
        if (k // 12) % n != a or os.path.exists('%s/%05d.jpg' % (out, k)): continue
        save(picture(k), '%s/%05d.jpg' % (out, k), 95)
