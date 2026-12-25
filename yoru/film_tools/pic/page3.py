# PAGE 3: THE WHITE CUT, what it deletes, and the last attack
exec(open('yoru/pic/page.py').read())
OUT = 'yoru/pic/p3.png'; p = Page((6, 6, 8)); G = 9; HERO = 470; F = lambda f, n: things(film(f)[n]['s']); SOFT = (214, 214, 218); RED = (255, 72, 72); YE = 509.5
def face(w, h):
    """his face from the zoom, the eye exactly on the line that cuts the page"""
    global VW, VH
    VW, VH = int(round(w * K)), int(round(h * K)); im = np.zeros((VH, VW, 3), np.float32); im[:] = np.array((5, 5, 7), np.float32) / 255; P = 1300 * K; I = [q for q in film('film/n_white')[84]['s'] if q[0] == 'face']; q = np.zeros_like(im); lay(q, I, P, .153 + (w / 2 - 262) / 1300, YE * K + 1.4611 * P + 1.5 * K)
    y = np.arange(VH) / K; m = np.interp(y, [276, 356, 640, 756], [0, 1, 1, 0]).astype(np.float32)[:, None, None]; return np.maximum(im, q * m)
p.panel(-400, HERO, 0, 1080, face)
B = HERO + G; M = 1195; y1 = 505; T = 127
p.panel(B, 2400, 0, y1, lambda w, h: stage(F('film/n26g', 170), w, h, 112, .86, T, 'white', starry=0, drop=()))
x = edge(B, y1 - T / 2); icon_(p, 'white', x + 82, y1 - T / 2 - 3, 122); p.words(x + 160, y1 - T + 1, 'WHITE CUT', ['The world turns white, and one huge slash deletes everything in its way:', 'melons, guns, crates, machines, even whole creatures.'], 42, 27, soft=SOFT)
Y2 = y1 + G; T = 132; W = (M - B + 0.0) / 3
for i, n in enumerate((304, 313, 320)):
    p.panel(B + i * W, B + (i + 1) * W - (5 if i < 2 else 0), Y2, 1080, lambda w, h: stage([q for q in F('film/n25b', n) if not q[0].startswith(('flow', 'whirl', 'blood'))], w, h, 196, 2.9, T, 'grey', starry=0, drop=()))
    p.text(edge(B + i * W, Y2 + 40) + 22, Y2 + 14, str(i + 1), 'Inter-BlackItalic', 46, RED if i == 2 else (255, 255, 255))
p.panel(B, M, 1080 - T + 1, 1080, lambda w, h: np.full((int(round(h * K)), int(round(w * K)), 3), np.array((14, 14, 17), np.float32) / 255, np.float32))
x = edge(B, 1080 - T / 2); icon_(p, sign('GONE', tint=((255, 255, 255), RED)), x + 76, 1080 - T / 2 - 3, 112); p.words(x + 148, 1080 - T + 3, 'GONE FOR GOOD', ['Spawn a deleted melon, gun or crate', 'again, and it is cut away at once.'], 42, 27, soft=SOFT)
p.panel(M + G, 2400, Y2, 1080, lambda w, h: stage(F('film/n_last2', 300), w, h, 44, .5, T, 'black', starry=0, drop=()))
x = edge(M + G, 1080 - T / 2); icon_(p, sign('LAST', tint=((255, 255, 255), RED)), x + 76, 1080 - T / 2 - 3, 112); p.words(x + 148, 1080 - T + 3, 'LAST ATTACK', ['By itself after every third WHITE CUT:', 'white slashes in every direction.'], 42, 27, soft=SOFT)
def line(p, y, thick, col):
    """the thin white line from his eye, across the whole page"""
    X = np.arange(PW, dtype=np.float32) / K; half = thick / 2 * np.clip(X / 160, .12, 1); Y = np.arange(PH, dtype=np.float32) / K; f = np.clip((half[None] - np.abs(Y[:, None] - y)) * K + .5, 0, 1); g = np.clip(cv2.GaussianBlur(f, (0, 0), 6 * K) * 1.3 + cv2.GaussianBlur(f, (0, 0), 20 * K) * 1.2, 0, 1)[..., None]; p.im += (np.array(col, np.float32) / 255 - p.im) * g * .8; p.im += (1 - p.im) * f[..., None]
line(p, YE, 5, (255, 60, 60)); p.slash(HERO + G / 2, 9, (255, 52, 56), .8)
p.title(38, 22, 176, (250, 250, 250), 'WHITE CUT', RED); seal(p, 368, 226, 50)
p.text(42, 812, 'ONLY IN HIS', 'Inter-BlackItalic', 46, (255, 255, 255)); p.text(42, 862, 'SECOND FORM', 'Inter-BlackItalic', 46, (255, 212, 118))
for i, t in enumerate(('Again after 5 seconds.', 'Nothing survives it but he', 'himself and the ground.')): p.text(42, 932 + i * 36, t, 'Inter-Medium', 28, SOFT)
p.save(OUT)
