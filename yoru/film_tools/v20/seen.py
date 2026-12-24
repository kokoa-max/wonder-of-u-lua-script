# how much of every piece of him can really be seen (visible pixels, most in one picture and in all pictures): seen.py <part> <parts> <films...>
import sys, json, collections, numpy as np
from PIL import Image
T = '/home/user/yoru/textures/'; PPM = 130; TEXEL = 1 / 51.1; TX = {}
MAP = {'fistB': 'fistB', 'headB': 'headB', 'head2': 'headB'}
def tex(k):
    if k not in TX:
        try: TX[k] = Image.open(T + MAP.get(k, k) + '.png').convert('RGBA').getchannel('A')
        except Exception: TX[k] = None
    return TX[k]
part, parts = int(sys.argv[1]), int(sys.argv[2]); films = sys.argv[3:]
W, H = 560, 420; most = collections.Counter(); tot = collections.Counter(); there = collections.Counter(); n = 0
for f in films:
    F = json.load(open('yoru/film/%s.json' % f))
    for i in range(part * 5, len(F), parts * 5):
        fr = F[i]; me = [q for q in fr['s'] if q[0] in ('body', 'run', 'hurt')]
        if not me: continue
        cx, n = me[0][1], n + 1; left = np.ones((H, W), np.float32)
        for q in sorted(fr['s'], key=lambda q: -q[8]):
            k, x, y, a, sx, sy, col, al, o = q
            if al is None or al < .02: continue
            t = tex(k) if ':' not in k and k != 'box' else None
            if t is None: continue
            w, h = max(1, round(t.width * abs(sx) * TEXEL * PPM)), max(1, round(t.height * abs(sy) * TEXEL * PPM))
            if w > 1500 or h > 1500: continue
            m = t.resize((w, h), Image.BOX if w < t.width else Image.BILINEAR)
            if sx < 0: m = m.transpose(Image.FLIP_LEFT_RIGHT)
            m = m.rotate(a, Image.BILINEAR, expand=True); X = int(W / 2 + (x - cx) * PPM - m.width / 2); Y = int(H - 40 - y * PPM - m.height / 2)
            x0, y0, x1, y1 = max(0, X), max(0, Y), min(W, X + m.width), min(H, Y + m.height)
            if x1 <= x0 or y1 <= y0: continue
            A = np.asarray(m, np.float32)[y0 - Y:y1 - Y, x0 - X:x1 - X] / 255 * min(1, al); L = left[y0:y1, x0:x1]; v = float((A * L).sum()); left[y0:y1, x0:x1] = L * (1 - A)
            key = k if o >= 8940 or o < 8195 or k.startswith('c_') else '%s@%s' % (k, 'x' if k in ('sword', 'fistB') else o)
            tot[key] += v; there[key] += 1; most[key] = max(most[key], v)
json.dump([n, most, tot, there], open('yoru/v20/seen_%d.json' % part, 'w')); print(part, n)
