"""DUST DEVIL's effects (fist after-image, drill of wind, spiral, screw, whirlwind streak, impact star) and its nine buttons."""
import os, sys, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paint import *
from PIL import ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, '..', 'textures', ''); GOLD = '/home/user/stands/the_dirt/textures/'
def save(a, n): Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA').save(OUT + n + '.png')
def grid(w, h): y, x = np.mgrid[0:h, 0:w]; return x + .5, y + .5
def rgba(col, v, al): return np.dstack([ramp(col, v), np.clip(al, 0, 1) * 255])
RAMP['wind'] = [(150, 118, 86), (206, 178, 136), (238, 220, 184), (255, 250, 232)]
RAMP['hot'] = [(255, 60, 150), (255, 130, 90), (255, 214, 120), (255, 255, 236)]
# the fist flying at you: gauntlet and speed lines (it points right)
def fist():
    a = np.array(Image.open(OUT + 'd_farm.png').rotate(90, expand=True)).astype(float); a = a[:, 22:]; h, w = a.shape[:2]; W, H = w + 40, h + 2; o = np.zeros((H, W, 4)); x, y = grid(W, H)
    for y0, x0, th in ((5, 8, 1), (9, 0, 2), (15, 4, 1), (19, 14, 2), (24, 6, 1)):
        for r in range(th):
            k = np.clip((np.arange(W) - x0) / (W - w - x0 + 6.0), 0, 1); m = (np.arange(W) >= x0) & (np.arange(W) < W - w + 6); o[y0 + r, m, :3] = ramp('wind', np.array(.45 + .55 * k))[m]; o[y0 + r, m, 3] = (225 * k ** 1.2)[m]
    b = o[1:1 + h, W - w:]; al = a[..., 3:] / 255 * np.clip((np.arange(w) + 2) / 12.0, 0, 1)[None, :, None]; b[..., :3] = a[..., :3] * al + b[..., :3] * (1 - al); b[..., 3:] = 255 * (al + b[..., 3:] / 255 * (1 - al)); save(o, 'x_fist')
# the drill: a painted cone, its tip to the right, threads of bone edged with copper over dark steel; its wide end dissolves
# into wind. Three pictures, the threads a third further in each, so it really turns
def drill(k=0):
    W, H = 112, 64; x, y = grid(W, H); t = x / W; r = 29.5 * np.clip(1 - t, 0, 1) ** .78 + .8; v = (y - H / 2) / np.maximum(r, 1); ins = np.abs(v) < 1
    ph = np.arcsin(np.clip(v, -1, 1)) / np.pi; band = (t * 5.4 + ph * 1.05 - k / 3.0) % 1.0
    sun = np.clip(.62 - .50 * v - .34 * v * v, 0, 1)                                     # a round thing, lit from above
    n = noise(x / 5, y / 3, 60 + k) * .5; ridge = np.clip(1 - np.abs(band - .42) * 3.6, 0, 1)
    bone = ramp('bone', np.clip(.16 + .78 * sun * (.55 + .5 * ridge) + .10 * n, 0, 1)); cop = ramp('copper', np.clip(.12 + .80 * sun + .12 * n, 0, 1)); steel = ramp('indigo', np.clip(.02 + .42 * sun + .08 * n, 0, 1))
    b3 = band[..., None]; c = np.where((b3 > .16) & (b3 < .62), bone, np.where((b3 >= .62) & (b3 < .78), cop, steel)); line = (np.abs(band - .15) < .035) | (np.abs(band - .79) < .03); c = np.where(line[..., None], np.array([22., 14., 26.]), c)
    tip = np.clip((t - .80) / .16, 0, 1)[..., None]; c = c * (1 - tip * .75) + ramp('hot', np.clip(.35 + .65 * sun, 0, 1)) * tip * .75
    rim = ins & ((np.abs(v) * r > r - 1.3)); c = np.where(rim[..., None], np.array([20., 12., 24.]), c)
    al = np.clip((t - .02) * 6.0, 0, 1) * (.55 + .45 * np.clip((t - .10) * 5, 0, 1)); al = np.where(ins, np.round(al * 6) / 6, 0)
    save(np.dstack([np.round(c / 9.0) * 9.0, al * 255]), 'x_drill%d' % (k + 1))
def drills(): [drill(k) for k in range(3)]
# the guard: a great wheel, its rim of copper and steel, eight spokes, wind between them
def shield():
    n = 136; c = n / 2.0; p = Part(n, n); x, y = grid(n, n); r = np.hypot(x - c, y - c); an = np.arctan2(y - c, x - c) / (2 * np.pi)
    for a in range(8):
        q = np.radians(a * 45 + 10); C, S = np.cos(q), np.sin(q)
        p.plate(p.cap(c + 9 * C, c + 9 * S, 4.6, c + 55 * C, c + 55 * S, 3.0), 'bone', 3.4, base=.44, light=.86, shine=.3, folds=p.crease(a * 45 + 10, 2.0, 14, .20, 300 + a), shade=.38)
    p.plate(np.abs(p.ell(c, c, 59, 59)) - 6.2, 'copper', 5.4, base=.40, light=.90, shine=.5, folds=p.crease(30, 2.4, 12, .22, 311), shade=.36)
    p.plate(np.abs(p.ell(c, c, 50.6, 50.6)) - 1.7, 'steel', 1.6, base=.55, light=.84, shine=.5, folds=p.crease(20, 2.0, 8, .16, 313), shade=.40)
    for a in range(16):
        q = np.radians(a * 22.5 + 4); p.plate(p.ell(c + 59 * np.cos(q), c + 59 * np.sin(q), 2.6, 2.6), 'steel', 2.0, base=.55, light=.9, shine=.6, shade=.4)
    p.plate(p.ell(c, c, 13.5, 13.5), 'teal', 9, base=.42, light=.90, shine=.45, folds=p.crease(40, 2.6, 9, .20, 317), shade=.38); p.plate(p.curve(spiral(c, c, .6, 10.0, 2.0, 200), 1.8), 'indigo', .8, base=.06, light=.1, edge=0, shine=0, shade=1, inside=True); p.plate(p.ell(c, c, 3.4, 3.4), 'copper', 3, base=.5, light=.86, shine=.6, shade=.42)
    im = np.array(p.image()).astype(float); b = (an * 4 + r / 60.0) % 1.0; lum = np.clip(1 - np.abs(b - .5) * 3.2, 0, 1); al = np.where(r < 54, lum * .55 * np.clip(r / 26, 0, 1), 0); al = np.where(al > .1, np.round(al * 6) / 6, 0)
    w = rgba('wind', np.clip(.3 + .6 * lum, 0, 1), al); A = im[..., 3:] / 255; o = np.zeros_like(im); o[..., :3] = np.where(A > .5, im[..., :3], w[..., :3]); o[..., 3] = np.maximum(im[..., 3], w[..., 3] * (1 - A[..., 0])); save(o, 'x_shield')
# the spin itself: a glowing spiral of three arms
def spin():
    n = 96; x, y = grid(n, n); dx, dy = x - n / 2, y - n / 2; r = np.hypot(dx, dy) / (n / 2); an = np.arctan2(dy, dx) / (2 * np.pi); b = (an * 3 + np.log(r + .06) * 1.55) % 1.0; lum = np.clip(1 - np.abs(b - .5) * 3.0, 0, 1)
    al = lum ** .9 * np.clip((1 - r) * 3.4, 0, 1) + np.clip(1 - r * 5.0, 0, 1); al = np.where(al > .14, np.round(np.clip(al, 0, 1) * 6) / 6, 0); save(rgba('hot', np.clip((1 - r) * 1.1 * (.4 + .6 * lum), 0, 1), al), 'x_spin')
# a screw as long as a hand, its tip to the right
def screw():
    p = Part(50, 16); B = p.poly([(11, 3.4), (34, 4.4), (49.5, 8), (34, 11.6), (11, 12.6)]); p.plate(B, 'steel', 4, base=.34, light=.84, shine=.5)
    for i in range(6): p.plate(p.poly([(12 + i * 5.4, 1.2 + i * .5), (15.0 + i * 5.4, 1.2 + i * .5), (18.0 + i * 5.4, 14.8 - i * .5), (15.0 + i * 5.4, 14.8 - i * .5)]), 'copper', 1.3, base=.48, light=.8, shine=.5, shade=.45, inside=False)
    p.plate(p.poly([(3, .8), (8, .2), (11.4, 3), (11.4, 13), (8, 15.8), (3, 15.2), (1, 8)]), 'bone', 3.4, base=.48, light=.84, shine=.4, shade=.4); p.plate(p.curve([(4.4, 4.4), (4.4, 11.6)], 1.4), 'indigo', .6, base=.1, edge=0, shine=0, shade=1); p.image().save(OUT + 'x_screw.png')
# one streak of the whirlwind: the near side of a ring of wind, thin at both ends
def wind():
    W, H = 128, 44; x, y = grid(W, H); u = (x - W / 2) / (W / 2 - 1); arc = 6 + 27 * np.sqrt(np.clip(1 - u * u, 0, 1)); d = y - arc; a = np.zeros((H, W, 4)); V = np.zeros((H, W)); A = np.zeros((H, W))
    for off, th, st, lo in ((0, 4.6, .95, -.96), (-6.5, 2.4, .70, -.80), (5.6, 1.8, .55, -.62)):
        k = np.clip(1 - np.abs(d - off * (1 - .55 * np.abs(u))) / (th * np.clip(1.08 - np.abs(u - .12) ** 1.7, .05, 1)), 0, 1); k *= np.clip((u - lo) * 5, 0, 1) * np.clip((.97 - u) * 7, 0, 1); A = np.maximum(A, np.clip(k * 1.7, 0, 1) * st); V = np.maximum(V, k * st)
    n = noise(x / 13, y / 2.6, 5) * .5 + .5; A = A * np.clip(.62 + .62 * n, 0, 1); A = np.where(A > .12, np.round(A * 6) / 6, 0); save(rgba('wind', np.clip(.2 + .9 * V * (.7 + .5 * n), 0, 1), A), 'x_wind')
# the star of a blow
def star():
    n = 64; x, y = grid(n, n); dx, dy = x - n / 2, y - n / 2; r = np.hypot(dx, dy); an = np.arctan2(dy, dx); q = np.random.default_rng(9); R = np.zeros_like(r); N = 11
    for i in range(N):
        c = i / N * 2 * np.pi + q.uniform(-.16, .16); L = (31 if i % 2 == 0 else 19) * q.uniform(.82, 1); w = q.uniform(.15, .22); d = np.abs((an - c + np.pi) % (2 * np.pi) - np.pi); R = np.maximum(R, L * np.clip(1 - d / w / np.clip(1.5 - r / 40, .5, 2), 0, 1) ** .8)
    R = np.maximum(R, 10); k = np.clip(1 - r / np.maximum(R, 1), 0, 1); save(rgba('hot', np.clip(k * 2.1 + .1, 0, 1), r < R), 'x_star')
FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def button(name, label, paint):
    n = 64; b = Image.new('RGBA', (n, n), (0, 0, 0, 0)); d = ImageDraw.Draw(b); d.rounded_rectangle((1, 1, n - 2, n - 2), 9, fill=(24, 18, 28, 255), outline=(182, 92, 42, 255), width=3); d.rounded_rectangle((2, 2, n - 3, n - 3), 8, outline=(226, 144, 72, 255), width=1)
    c = Image.new('RGBA', (n, n), (0, 0, 0, 0)); paint(c); m = Image.new('L', (n, n), 0); ImageDraw.Draw(m).rounded_rectangle((5, 5, n - 6, n - 6), 6, fill=255); e = Image.new('RGBA', (n, n), (0, 0, 0, 0)); e.paste(c, (0, 0), m); b.alpha_composite(e); b = b.resize((256, 256), Image.NEAREST)
    d = ImageDraw.Draw(b); s = 46
    while True:
        f = ImageFont.truetype(FONT, s); x0, y0, x1, y1 = d.textbbox((0, 0), label, font=f)
        if x1 - x0 <= 204: break
        s -= 1
    d.text((128 - (x1 + x0) / 2, 204 - (y1 + y0) / 2), label, font=f, fill=(255, 236, 200, 255), stroke_width=5, stroke_fill=(24, 12, 16, 255)); os.makedirs(OUT + 'buttons', exist_ok=True); b.save(OUT + 'buttons/' + name + '.png')
def pic(n, k=1.0, a=0): im = Image.open(OUT + n + '.png').convert('RGBA'); im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS if k < 1 else Image.NEAREST); return im.rotate(a, Image.BICUBIC, expand=True) if a else im
def at(c, im, x, y): c.alpha_composite(im, (0, 0)) if False else c.paste(Image.alpha_composite(c.crop((int(x - im.width / 2), int(y - im.height / 2), int(x - im.width / 2) + im.width, int(y - im.height / 2) + im.height)), im), (int(x - im.width / 2), int(y - im.height / 2)))
def buttons():
    def twister(c):
        for i in range(6): w = .20 + .055 * i; im = pic('x_wind', 1); im = im.resize((int(128 * w), max(5, int(44 * w * .8))), Image.LANCZOS); at(c, im, 32 + 3 * np.sin(i * 1.3), 41 - i * 5.6)
    def arrow(c, col):
        d = ImageDraw.Draw(c); d.arc((17, 9, 47, 39), 300, 240, fill=col, width=5); d.polygon([(36, 4), (49, 11), (38, 19)], fill=col)
    def auto(c): arrow(c, (84, 200, 186, 255)); at(c, pic('d_head', .42), 31, 25)
    button('stand', 'STAND', lambda c: at(c, pic('d_head', .92), 31, 27)); button('punch', 'PUNCH', lambda c: (at(c, pic('x_fist', .74), 30, 25), at(c, pic('x_star', .36), 52, 25)))
    button('drill', 'DRILL', lambda c: (at(c, pic('d_farm', .62, 90), 21, 25), at(c, pic('x_drill1', .42), 38, 25)))
    button('barrage', 'BARRAGE', lambda c: [at(c, pic('x_fist', .46, a), x, y) for x, y, a in ((24, 12, 8), (39, 18, 4), (22, 23, 0), (42, 28, -2), (25, 34, -6), (40, 39, -8))])
    button('screws', 'SCREWS', lambda c: [at(c, pic('x_screw', .8, a), x, y) for x, y, a in ((34, 14, 16), (38, 25, 0), (34, 36, -16))]); button('twister', 'TWISTER', twister); button('guard', 'GUARD', lambda c: at(c, pic('d_wheel', 1.02), 32, 25)); button('auto', 'AUTO', auto); button('reset', 'RESET', lambda c: arrow(c, (255, 206, 140, 255)))
if __name__ == '__main__':
    for f in (fist, drills, spin, screw, wind, star, shield, buttons): f()
    for n in ('ring', 'dust', 'shard', 'orb', 'aura', 'kanji1', 'kanji2', 'kanji3', 'kanji4', 'kanji5', 'blood1', 'blood2', 'blood3', 'blood4'): shutil.copy(GOLD + n + '.png', OUT + n + '.png')
    print('drawn')
