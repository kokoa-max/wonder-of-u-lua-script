"""THE THREE RINGS OF LIGHT round every weapon of the red skill in his golden form. In each ring a white-hot point races round the blade and drags a thin golden line behind it; small sparks come off them.
The rings stand upright round the weapon (the weapon points to the right), side by side with a gap between them. Their halves that are nearer to you lie in front of the blade, the others behind it, so a moment is
two pictures with all three rings in them (halo1f: front, halo1b: rear). Of the N moments of a turn only the first half is drawn (halo1, halo2): the other half is the same light turned round by 180 degrees, and then
its rear half is the front one. F picture pixels are one of his pixels; the middle of a picture is the middle of the ring in the middle.
The same colours as his golden aura (aura.py).
Usage: python ring.py <textures> [sheet.png]"""
import math, os, sys
import numpy as np, cv2
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aura import GOLD, shades, picture
N, F, K = 4, 2, 3                                           # moments of one turn; picture pixels for one of his; worked out so many times finer
DRAWN = N // 2
MANY, HIGH, WIDE, GAP = 3, 44, 20, 8                        # how many rings; one ring in his pixels: across the blade, along it; the dark gap between two of them
AHEAD = (0, 140, 0)                                         # so many degrees each ring is ahead (turned round, the first one is the last one: these two have to be alike)
STEP = WIDE + GAP; LONG = MANY * WIDE + (MANY - 1) * GAP    # from ring to ring; all of them together
W1, W, H = 44, LONG + 2 * 14, 74                            # the window one ring is worked out in; a whole picture (his pixels)
# where they have their place on each of his nine weapons: how far from the handle the middle one is, how high they are there (his pixels), how much closer together they are on a short shaft
PLACE = {1: (124, 58, 1), 2: (23, 36, .74), 3: (62, 36, 1), 4: (66, 44, 1), 5: (64, 40, 1), 6: (33, 42, .82), 7: (106, 60, 1), 8: (34, 34, 1), 9: (35, 42, .82)}
def place(n, im, x0, y0, fine):
    """(along the weapon, across it to its sharp side, how high) in his pixels: the rings lie round the middle of what is there"""
    m, high, close = PLACE[n]; a = np.array(im.convert('RGBA'))[..., 3] > 60; r = np.nonzero(a[:, int(round((m - x0) * fine))])[0]; runs = np.split(r, np.nonzero(np.diff(r) > 2)[0] + 1)
    run = min(runs, key=lambda q: abs(y0 + (q[0] + q[-1] + 1) / 2 / fine)); return m, y0 + (run[0] + run[-1] + 1) / 2 / fine, high, close
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def one(turn):
    """one ring whose point is at `turn` degrees (0 = above the blade, 90 = in front of it, 180 = below it, 270 = behind it): the light of its front half and of its rear half, each as (line, glow)"""
    n = K * F; y, x = np.mgrid[0:H * n, 0:W1 * n].astype(np.float32); x = (x + .5) / n - W1 / 2; y = (y + .5) / n - H / 2; head = math.radians(turn)
    front, rear = np.zeros(x.shape, np.float32), np.zeros(x.shape, np.float32); M = 230; TAIL = math.radians(338)
    for j in range(M):                                      # the ring: many small round dots of light, the tail of the point
        t = j / (M - 1); q = head - TAIL * (1 - t); s, c = math.sin(q), math.cos(q)
        thick = (.18 + 1.02 * min(1, t / .24) ** .8) * (1 - .26 * smooth(.80, .97, t)) * 1.08; glow = min(1, t / .09) ** .8
        d = np.hypot(x - WIDE / 2 * s, y + HIGH / 2 * c); m = np.clip((thick - d) * n * .5 + .5, 0, 1) * glow * .98
        if s >= 0: front = np.maximum(front, m)
        else: rear = np.maximum(rear, m)
    s, c = math.sin(head), math.cos(head); d = np.hypot(x - WIDE / 2 * s, y + HIGH / 2 * c); blob = np.clip((3.1 - d) * n * .4 + .5, 0, 1) * 1.15; halo = np.exp(-(d / 4.2) ** 2) * .75
    if s >= 0: front = np.maximum(front, blob)
    else: rear = np.maximum(rear, blob)
    # (the glow stays close to the line, or the gap between two rings would fill with light)
    return [(m, cv2.GaussianBlur(m, (0, 0), 1.0 * n) * .95 + cv2.GaussianBlur(m, (0, 0), 2.3 * n) * .75 + (halo if hot else 0)) for m, hot in ((front, s >= 0), (rear, s < 0))]
def moment(i):
    """the light of this moment with all rings: [front, rear], each (line, glow), 0 .. 1.3"""
    n = K * F; out = [[np.zeros((H * n, W * n), np.float32) for _ in 'ab'] for _ in 'fb']
    for j in range(MANY):
        x0 = int(round((W / 2 + (j - (MANY - 1) / 2) * STEP - W1 / 2) * n))
        for half, got in zip(out, one(50 + 360 * i / N + AHEAD[j])):
            for a, b in zip(half, got): u, v = max(0, x0), min(a.shape[1], x0 + b.shape[1]); a[:, u:v] = np.maximum(a[:, u:v], b[:, u - x0:v - x0])
    # the sparks: each one comes off a ring, flies outwards and goes out
    y, x = np.mgrid[0:H * n, 0:W * n].astype(np.float32); x = (x + .5) / n - W / 2; y = (y + .5) / n - H / 2; r = np.random.default_rng(11); m, near = out[0]
    for k in range(9):
        a, t0, v, big = r.uniform(0, 2 * math.pi), r.integers(0, DRAWN), r.uniform(7, 13), r.uniform(1.0, 1.7); t = ((i - t0) % DRAWN) / DRAWN; X, Y = (k % MANY - (MANY - 1) / 2) * STEP + WIDE / 2 * math.sin(a) + v * .5 * t * math.sin(a), -HIGH / 2 * math.cos(a) * (1 + .06 * t) - v * t * math.cos(a)
        d = np.hypot(x - X, y - Y); on = 1 - .75 * t; m = np.maximum(m, np.clip((big * (1 - .45 * t) - d) * n * .5 + .5, 0, 1) * on); near = near + np.exp(-(d / (big * 2.1)) ** 2) * .45 * on
    out[0] = (m, near); return out
def draw(i):
    res = []
    for m, near in moment(i):
        v = np.clip(m * 1.02 + near * .50, 0, 1.25); al = 1 - (1 - np.clip(m, 0, 1)) * (1 - np.clip(near * .80, 0, .78)); down = lambda a: cv2.resize(a.astype(np.float32), (W * F, H * F), interpolation=cv2.INTER_AREA)
        v, al = down(v), down(al); al = np.where(al < .045, 0, al); res.append(picture(shades(np.clip(v * .95, 0, 1), GOLD), al, 40 + i))
    return res
def paint(out):
    """writes the pictures and says how big they are, for 2_effects.lua"""
    E = {}
    for i in range(DRAWN):
        for im, side in zip(draw(i), 'fb'): n = 'halo%d%s' % (i + 1, side); im.save(os.path.join(out, n + '.png')); E[n] = dict(w=im.width, h=im.height, fine=F, high=HIGH)
    return E
def main():
    """the rings on all nine weapons, each at another moment"""
    out = sys.argv[1]; paint(out); src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src', '2_shapes.lua')).read(); import re
    rows = re.findall(r'\n    \{ \{ ([\d., -]+) \}.*?reach', src); assert len(rows) == 9; z = 3; o = Image.new('RGBA', (1860, 1170), (26, 25, 30, 255))
    for k, row in enumerate(rows):
        n = k + 1; w, h, x0, y0, fine = [float(v) for v in row.split(', ')]; im = Image.open(os.path.join(out, 'w%dd.png' % n)).convert('RGBA'); m, across, high, close = place(n, im, x0, y0, fine); c = Image.new('RGBA', (610, 380), (125, 123, 118, 255) if k % 2 else (40, 38, 44, 255)); ox, oy = 150 if n != 9 else 330, 190
        halves = [Image.open(os.path.join(out, 'halo%d%s.png' % (k % DRAWN + 1, s))).convert('RGBA') for s in 'bf']; big = lambda q, a, b: q.resize((max(1, int(q.width * a)), max(1, int(q.height * b))), Image.NEAREST); u = high / HIGH / F * z
        def on(q, X, Y): t = Image.new('RGBA', c.size, (0, 0, 0, 0)); t.paste(q, (int(X), int(Y))); c.alpha_composite(t)
        q = big(halves[0], u * close, u); on(q, ox + m * z - q.width / 2, oy + across * z - q.height / 2); on(big(im, z / fine, z / fine), ox + x0 * z, oy + y0 * z); q = big(halves[1], u * close, u); on(q, ox + m * z - q.width / 2, oy + across * z - q.height / 2)
        o.alpha_composite(c, (10 + k % 3 * 616, 10 + k // 3 * 386))
    o.convert('RGB').save(sys.argv[2]); print(o.size)
if __name__ == '__main__': main()
