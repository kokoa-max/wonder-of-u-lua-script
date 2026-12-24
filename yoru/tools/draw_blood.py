"""THE BLOOD THAT FLIES, made like the game's own in the user's video 37984: a hit throws a tight fan of about twelve flat red streaks with blunt ends. Each one points the way it flies, they
fall, and on their way they get thinner and darker. Here that is reckoned for a hit to the right, and drawn at the moments TIMES: gore1 .. gore4.
In a picture the way they have FALLEN is left out (that is the same for all of them): the script puts the picture so much lower. Between two moments it makes the picture bigger as the
fan opens, so everything is where it has to be all the time.       usage: draw_blood.py <textures folder>       (also writes gore.json: wound, moment, metres for a pixel)"""
import json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw
TEX = sys.argv[1]
TIMES = (0.055, 0.115, 0.22, 0.40)
G, PIX, SS = 9.0, 0.0034, 4
rng = np.random.default_rng(int(os.environ.get('SEED', 11)))
N = 13
ang = np.radians(np.linspace(-24, 28, N) + rng.uniform(-3.5, 3.5, N) + 3); rng.shuffle(ang)
speed = np.linspace(1.35, 3.25, N) + rng.uniform(-.12, .12, N)                                   # (metres a second)
fat, long = rng.uniform(.72, 1.25, N), rng.uniform(.75, 1.2, N)
lerp = lambda t, *p: float(np.interp(t, [q[0] for q in p], [q[1] for q in p]))
def moment(t):
    v = np.stack([np.cos(ang) * speed, np.sin(ang) * speed], 1); P = v * t; u = v + np.array([0, -G * t]); d = u / np.hypot(*u.T)[:, None]
    L = lerp(t, (0, .10), (.04, .20), (.10, .27), (.24, .24), (.42, .20)) * long * (.75 + .25 * speed / speed.mean()); H = lerp(t, (0, .044), (.055, .042), (.115, .033), (.22, .026), (.40, .017)) * fat
    col = [lerp(t, (0, a), (.10, b), (.24, c), (.45, e)) for a, b, c, e in ((168, 146, 118, 84), (0, 0, 3, 6), (16, 16, 12, 10))]
    # (a streak lies behind the point that flies ahead: at first they all still come out of the wound)
    A = P + d * (L * .35)[:, None]; B = P - d * (L * .65)[:, None]
    lo, hi = np.minimum(A, B).min(0) - .04, np.maximum(A, B).max(0) + .04; lo, hi = np.minimum(lo, -.02), np.maximum(hi, .02)
    w, h = [int(math.ceil(q / PIX)) for q in hi - lo]; im = Image.new('RGBA', (w * SS, h * SS)); g = ImageDraw.Draw(im)
    f = lambda p: ((p[0] - lo[0]) / PIX * SS, (hi[1] - p[1]) / PIX * SS)
    for j in np.argsort(speed):
        n = np.array([-d[j][1], d[j][0]]); a, b, r = A[j], B[j], H[j] / 2; s = 1 + .16 * (j % 3 - 1)
        # (blunt at both ends; its tail is a little thinner)
        g.polygon([f(a + n * r), f(a - n * r), f(b - n * r * .72), f(b + n * r * .72)], fill=tuple(int(min(255, c * s)) for c in col) + (255,))
    im = im.convert('RGBa').resize((w, h), Image.BOX).convert('RGBA')
    return im, (-lo[0] / PIX, hi[1] / PIX)
out = {}
for n, t in enumerate(TIMES, 1):
    im, at = moment(t); im.save(os.path.join(TEX, 'gore%d.png' % n)); out['gore%d' % n] = [im.width, im.height, round(at[0], 1), round(at[1], 1), t]
out['pix'], out['fall'] = PIX, G; json.dump(out, open(os.path.join(TEX, 'gore.json'), 'w')); print(out)
