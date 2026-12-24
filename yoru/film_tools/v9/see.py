# rows of moments of the ribbons with him in front, on the grey of the user's map: see.py <out> '<list of changes to K>' <times> [scale]
import sys, json, os
exec(open('yoru/draw.py').read())
sys.path.insert(0, 'yoru/p10'); import rib, numpy as np
from concurrent.futures import ProcessPoolExecutor
P = 260; W, H = 330, 760; LOW = .10; FR = json.load(open('yoru/film/aura2.json'))[163]
ME = [q for q in FR['s'] if not q[0].startswith(('flow', 'fire', 'side', 'swirl', 'spark', 'smoke', 'c_', 'blood', 'gore'))]
def him():
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    for k, x, y, a, sx, sy, col, al, o in sorted(ME, key=lambda q: q[8]):
        if al is None or al < .02: continue
        t = tex(k)
        if al < .995: t = t.copy(); t.putalpha(t.getchannel('A').point(lambda v: int(v * al)))
        put(im, t, sx, sy, a, W / 2 + (x - FR['cx']) * P, H - (y + LOW) * P, P)
    return im
ME_IM = him()
def compose(p, dx=-.045):
    im = Image.fromarray((np.clip(p, 0, 1) * 255).astype(np.uint8), 'RGBA'); bg = Image.new('RGBA', (W, H), (125, 123, 118, 255)); s = rib.PXS * P; im = im.resize((round(im.width * s), round(im.height * s)), Image.BICUBIC)
    ly = Image.new('RGBA', (W, H), (0, 0, 0, 0)); ly.paste(im, (round(W / 2 - im.width / 2 + dx * P), round(H - (rib.Y0 + rib.PH * rib.PXS + LOW) * P))); bg.alpha_composite(ly); bg.alpha_composite(ME_IM); return bg.convert('RGB')
def one(j): t, ch = j; k = dict(rib.K); k.update(ch); return compose(rib.picture(t, k))
if __name__ == '__main__':
    out, VAR, T = sys.argv[1], json.loads(sys.argv[2]), [float(q) for q in sys.argv[3].split(',')]; sc = float(sys.argv[4]) if len(sys.argv) > 4 else 1
    with ProcessPoolExecutor(4) as ex: I = list(ex.map(one, [(t, v) for v in VAR for t in T]))
    w, h = int(W * sc), int(H * sc); n = len(T); o = Image.new('RGB', (n * (w + 3), len(VAR) * (h + 3)))
    for i, im in enumerate(I): o.paste(im.resize((w, h), Image.LANCZOS) if sc != 1 else im, ((i % n) * (w + 3), (i // n) * (h + 3)))
    o.save(out); print(o.size)
