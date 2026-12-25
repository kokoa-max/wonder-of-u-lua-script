# PAGE 2: HIS SECOND FORM
exec(open('yoru/pic/page.py').read())
OUT = 'yoru/pic/p2.png'; N_END = 189; p = Page((12, 7, 9)); G = 9; HERO = 470; HZ = (255, 176, 100); F = lambda f, n: film(f)[n]['s']; SOFT = (232, 216, 200)
def panel_(*a, **k): panel(*a, **k)
A0 = [q for q in F('film/n_aura2', 150) if q[0] == 'body'][0][1]
p.panel(-400, HERO, 0, 1080, lambda w, h: stage(F('film/n_aura2', 150), w, h, 260, A0 + (w / 2 - 292) / 260, 138, 'gold', seed=11, starry=46, haze=[(A0, 1.15, 1.6, HZ, .42)]))
B = HERO + G; M = 1195; y1, y2 = 394, 797; T = 132
panel(p, B, M, 0, y1, 'gold', F('show/film/slash2', 120), 76, 4.35, T, 'slash', 'SLASH', ['Now five cuts, and two', 'more that fly far ahead.'], [(3.6, .9, 2.6, HZ, .42)], seed=2)
panel(p, M + G, 2300, 0, y1, 'gold', F('show/film/dash2', 56), 70, 4.35, T, 'dash', 'DASH', ['Through everyone, then', 'back through them again.'], [(4, .9, 3, HZ, .4)], seed=3)
panel(p, B, M, y1 + G, y2, 'gold', F('show/film/rampage2', 92), 66, -.75, T, 'rampage', 'RAMPAGE', ['Instead of DRAW. He races', 'back and forth, then one huge cut.'], [(-1, .9, 3, HZ, .42)], seed=4, isize=124)
panel(p, M + G, 2300, y1 + G, y2, 'gold', F('show/film/air2', 205), 66, -.15, T, 'aircuts', 'AIR CUTS', ['Instead of STORM. He just', 'sits, his afterimages cut.'], [(0, 1, 3, HZ, .42)], seed=5, isize=124)
R0 = [q for q in F('show/film/move2', 120) if q[0] == 'run'][0][1]
X_ = [B, B + 349, B + 349 + 343, B + 349 + 343 + 327, 2300]
L = [('show/film/wake', 166, 92, .12, sign('VEIL', True), 'AT 0 HEALTH', ['He tears his veil off', 'and gets up again.'], HZ, .45),
     ('show/film/dodge2', 50, 54, 1.95, sign('DODGE', True), 'DODGE', ['Every 0.6 seconds,', 'and he cuts back.'], HZ, .45),
     ('show/film/move2', 120, 72, R0 - 1.05, None, 'RUN, JUMP, AUTO', ['Same as before, now with', 'fire blowing behind him.'], HZ, .45),
     ('film/b_shot', N_END, 176, .76, sign('END', True), 'AT 0 AGAIN', ['He falls flat on his face.', 'Any button revives him.'], HZ, .50)]
for i, (f, n, ppm, cx, icon, name, lines, hz, hp_) in enumerate(L): panel(p, X_[i], X_[i + 1] - (G if i < 3 else 0), y2 + G, 1080, 'gold', F(f, n), ppm, cx, 110, icon, name, lines, [(cx, .9 if i < 3 else .30, 1.7 if i < 3 else 1.05, hz, hp_)], 33, 23, 84, 2, starry=10, seed=20 + i)
p.slash(HERO + G / 2, 9, (255, 176, 60))
p.title(38, 22, 176, (255, 250, 236), 'SECOND FORM', (255, 212, 118)); seal(p, 452, 226, 50)
p.text(42, 962, '3000', 'Inter-BlackItalic', 60, (255, 255, 255)); p.text(216, 971, 'HEALTH', 'Inter-ExtraBoldItalic', 27, (255, 212, 118), gap=2); p.bar(213, 1006, 214, 14, .80, (255, 206, 92)); p.bar(213 + 214 * .80 - 1, 1006, 214 * .085, 14, 1, (222, 34, 38)); p.text(42, 1034, 'He loses 20 of it every 3 seconds.', 'Inter-Medium', 23, SOFT)
p.save(OUT)
