# PAGE 1: HIS FIRST FORM
exec(open('yoru/pic/page.py').read())
OUT = 'yoru/pic/p1.png'; p = Page((7, 8, 17)); G = 9; HERO = 470; HZ = (150, 166, 224); F = lambda f, n: film(f)[n]['s']
A0 = [q for q in F('film/n_stand', 60) if q[0] == 'body'][0][1]
def paint(im, X, Y, P):
    m = moon(430); y, x = int(Y(1.12) - m.shape[0] / 2), int(X(.02) - m.shape[1] / 2); g = np.zeros(im.shape[:2], np.float32); cv2.circle(g, (int(X(.02)), int(Y(1.12))), m.shape[0] // 2, 1, -1, cv2.LINE_AA); g = cv2.GaussianBlur(g, (0, 0), 46 * K)[..., None] * .55; im += (np.array((132, 150, 222), np.float32) / 255 - im) * g
    y0, x0 = max(0, y), max(0, x); q = m[y0 - y:, x0 - x:]; q = q[:im.shape[0] - y0, :im.shape[1] - x0]; R = im[y0:y0 + q.shape[0], x0:x0 + q.shape[1]]; R *= 1 - q[..., 3:]; R += q[..., :3]
p.panel(-400, HERO, 0, 1080, lambda w, h: stage(F('film/n_stand', 60), w, h, 344, A0 + (w / 2 - 296) / 344, 138, 'night', seed=11, starry=70, paint=paint))
B = HERO + G; M = 1195; y1, y2 = 394, 797; T = 132
panel(p, B, M, 0, y1, 'night', F('show/film/slash', 60), 82, 2.25, T, 'slash', 'SLASH', ['Three cuts. His afterimages', 'repeat every one of them.'], [(2.2, .9, 2.4, HZ, .5)], seed=2)
panel(p, M + G, 2300, 0, y1, 'night', F('show/film/dash', 44), 80, 4.95, T, 'dash', 'DASH', ['Right through everyone', 'in his way.'], [(4, .9, 3, HZ, .4)], seed=3)
panel(p, B, M, y1 + G, y2, 'night', F('show/film/draw', 147), 80, 4.5, T, 'draw', 'DRAW', ['They are only cut when', 'the sword clicks shut.'], [(5.5, .9, 2.4, HZ, .5)], seed=4)
panel(p, M + G, 2300, y1 + G, y2, 'night', F('show/film/storm', 232), 64, .6, T, 'storm', 'STORM', ['Everyone around him floats', 'and is cut from all sides.'], [(0, 1, 4, HZ, .4)], seed=5)
W = 354; L = [('show/film/run', 80, 78, 4.25, 'run', 'RUN', ['On or off. His eye', 'leaves a red trail.']), ('show/film/jump', 34, 50, 1.72, 'jump', 'JUMP', ['Right over', 'their heads.']), ('show/film/auto', 110, 50, 6.75, 'auto', 'AUTO', ['On or off. He', 'fights on his own.']), ('show/film/dodge', 34, 80, 1.3, sign('DODGE'), 'DODGE', ['By himself. Bullets', 'hit an afterimage.'])]
for i, (f, n, ppm, cx, icon, name, lines) in enumerate(L): panel(p, B + i * W, B + (i + 1) * W - G if i < 3 else 2300, y2 + G, 1080, 'night', F(f, n), ppm, cx, 110, icon, name, lines, [(cx, .9, 1.7, HZ, .5)], 33, 23, 84, 2, starry=12, seed=20 + i)
p.slash(HERO + G / 2, 9, (120, 160, 255))
p.title(38, 22, 176, (248, 250, 255), 'FIRST FORM', (188, 204, 255)); seal(p, 384, 226, 50)
p.text(42, 962, '300', 'Inter-BlackItalic', 60, (255, 255, 255)); p.text(184, 971, 'HEALTH', 'Inter-ExtraBoldItalic', 27, (188, 204, 255), gap=2); p.bar(181, 1006, 246, 14, 1, (150, 190, 255)); p.text(42, 1034, 'At 0 he gets up in his second form.', 'Inter-Medium', 23, (204, 210, 228))
p.save(OUT)
