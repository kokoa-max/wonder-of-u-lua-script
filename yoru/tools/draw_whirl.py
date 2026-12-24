"""THE BLUE AURA of Yoru, my own drawing after what the user's picture 37963 shows: pale blue ribbons that circle flat round his feet like water.
  whirlF1, whirlF2 = what runs past in front of him, whirlB1, whirlB2 = what runs past behind him; 1 and 2 are two different whirls, the script melts one into the other.
Every ribbon lies flat on its own circle: seen from the side it is thin where it runs past him and wide where it turns at the ends. It is half transparent, only its outer edge is light. Those in front lean a
little to the one side, those behind to the other, so they cross each other. In front they run to the right, behind him to the left. A ribbon passes him only once, so each belongs to one picture and none is cut.
usage: draw_whirl.py <textures folder> [seed]"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw
PW, PH, PXS, S = 512, 136, 0.0094, 4     # pixels, metres a pixel, drawn so many times bigger
R, FLAT = 1.86, 0.135                    # half the width of the whirl (metres), how flat it lies (height against width)
MIDDLE = 0.27                            # its middle is so high above his feet (metres); the lower edge of a picture is LOW
LOW, GROUND = MIDDLE - PH * PXS / 2, .035 # nothing may be drawn lower than GROUND: the game draws the ground in front of my pictures
SEED = int(sys.argv[2]) if len(sys.argv) > 2 else 5
def ss(a, b, v): v = np.clip((v - a) / (b - a), 0, 1); return v * v * (3 - 2 * v)
def blur(a, s, sy=None):
    for ax, z in ((0, s if sy is None else sy), (1, s)):
        n = int(math.ceil(3 * z)); k = np.exp(-.5 * (np.arange(-n, n + 1) / z) ** 2); k /= k.sum(); p = np.pad(a, [(n, n) if ax == i else (0, 0) for i in (0, 1)]); a = sum(w * (p[i:i + a.shape[0]] if ax == 0 else p[:, i:i + a.shape[1]]) for i, w in enumerate(k))
    return a
class Sheet:
    def __init__(s): s.t = {k: np.ones((PH * S, PW * S), 'float32') for k in ('body', 'edge', 'puff')}
    def paint(s, kind, lines, soft=0):   # lines = [(x, y, thickness, light), ...] in metres from the middle of the whirl; a later line covers an earlier one, so one ribbon never adds up in itself
        X = np.concatenate([l[0] for l in lines]) / PXS * S + PW * S / 2; Y = PH * S / 2 - np.concatenate([l[1] for l in lines]) / PXS * S
        x0, x1, y0, y1 = int(max(0, X.min() - 40)), int(min(PW * S, X.max() + 40)), int(max(0, Y.min() - 40)), int(min(PH * S, Y.max() + 40))
        if x1 - x0 < 2 or y1 - y0 < 2: return
        im = Image.new('F', (x1 - x0, y1 - y0), 0); d = ImageDraw.Draw(im)
        for x, y, th, li in lines:
            x, y = x / PXS * S + PW * S / 2 - x0, PH * S / 2 - y / PXS * S - y0
            for i in range(len(x) - 1):
                v, w = float(li[i]), float(th[i]) * S
                if v < .006: continue
                if w < 1: v, w = v * w, 1
                d.line([(x[i], y[i]), (x[i + 1], y[i + 1])], fill=v, width=max(1, int(round(w))))
        a = np.asarray(im)
        if soft: a = blur(a, soft * S)
        s.t[kind][y0:y1, x0:x1] *= 1 - np.clip(a, 0, .98)
def ribbon(sh, r, size, wide, start, span, body, edge, off=(0, 0), flat=FLAT, tilt=0., spiral=0., head=.12, tail=.45, line=.8, soft=.45, moon=False):
    """size 1 = R; wide = its width (share of R); start and span in degrees: 0 = the right end, 90 = in front of him, 180 = the left end, 270 = behind him; it runs against these numbers (in front to the right).
    body = how solid it is, edge = how light its outer edge is, tilt = how it leans (degrees, + = its right end is higher)"""
    n = 240; q = np.linspace(0, 1, n); t = math.radians(tilt); L = []; m = max(3, int(wide * R / PXS / 1.6))
    def way(z, s0, sp):
        a = np.radians(s0 - sp * q); ra = z * R * (1 + spiral * (q - .5)); x, y = ra * np.cos(a), -ra * np.sin(a) * flat; return off[0] + x * math.cos(t) - y * math.sin(t), off[1] + x * math.sin(t) + y * math.cos(t)
    for j in range(m, -1, -1):           # from the inside to the outer edge
        f = j / m; k = r.uniform(.55, 1.0); s0, sp = start + r.uniform(-5, 5) * (.3 + f), span * (1 - .30 * f * r.uniform(.3, 1)); e = ss(0, tail, q) ** 1.2 * (1 - ss(1 - head - .15 * f, 1, q)); x, y = way(size - wide * f * (np.sin(np.pi * q) ** 1.5 if moon else 1), start if moon else s0, span if moon else sp); L.append((x, y, np.full(n, 2.1), body * k * (1 - .80 * f ** 1.3) * e))
    sh.paint('body', L, soft); e = ss(0, tail, q) ** 1.4 * (1 - ss(1 - head * .8, 1, q)); x, y = way(size, start, span); sh.paint('edge', [(x, y, line * (.4 + .6 * e), edge * e)])
def whirl(k):
    out = []
    for front in (True, False):
        r = np.random.default_rng(SEED * 100 + k * 10 + front); sh = Sheet(); mid = 90 if front else 270; u = r.uniform; lean = -1 if front else 1
        # THE LOOPS: ribbons that pass him and turn at one end, each on a circle of its own; from the outermost to the innermost, so the middle is filled too
        N = 10 if front else 8
        for i in range(N):
            f = i / (N - 1); z = 1.03 - .66 * f + u(-.03, .03); far = u(35, 98); ti = lean * u(.2, 3.6); fl = FLAT * (u(.50, 1.0) if i % 2 else u(.78, 1.0)) * (1 - .06 * abs(ti))
            ribbon(sh, r, z, u(.07, .19) * (1 - .4 * f), mid + far, far + u(60, 124), u(.36, .62), u(.42, .80), (u(-.18, .18), u(-.02, .045)), fl, ti, u(-.12, .12), u(.06, .16), u(.3, .6), u(.7, 1.05))
        # THE FINE LINES between them, also right through the middle
        for i in range(15 if front else 11):
            z = u(.35, 1.02); far = u(30, 100); ti = lean * u(-.8, 4.2); ribbon(sh, r, z, .012, mid + far, far + u(35, 95), u(.10, .25), u(.30, .74), (u(-.30, .30), u(-.04, .07)), FLAT * u(.25, .95), ti, u(-.12, .12), .1, .5, u(.5, .9))
        # THE FAN: long ones that hardly bend; they come out behind him and rise to the right, and in front of him to the left
        for i in range(4 if not front else 3):
            c = 268 if not front else 88; far = u(4, 14); sp = u(40, 62); z = u(1.10, 1.45)
            if front: ribbon(sh, r, z, u(.04, .09), c + sp, sp - far * .4, u(.26, .42), u(.35, .60), (u(-.05, .15), u(.02, .09)), FLAT * u(.5, .7), -u(2.5, 5.0), 0, .45, .5, .8)
            else: ribbon(sh, r, z, u(.04, .10), c + sp + far, sp, u(.32, .52), u(.35, .62), (u(-.15, .05), u(.00, .10)), FLAT * u(.25, .5), u(3.5, 7.0), 0, .4, .55, .8)
        # THE CRESCENTS: short ones outside both ends, thick and soft in the middle, fine at the tips; blue
        for i in range(4):
            side = i % 2; far = (i // 2 + front) % 2; z = (u(1.02, 1.10), u(1.17, 1.27))[far]; fl = FLAT * u(1.25, 1.95); sp = u(58, 88); c = (0 if side else 180) + sp * (u(.42, .62) if front else u(.52, .78))
            ribbon(sh, r, z, u(.022, .046), c, sp, u(.50, .80), u(.35, .60), (0, (u(-.03, .05), u(.09, .18))[far]), fl, lean * u(0, 3), 0, .5, .5, .7, .9, True)
        red = lambda a: a.reshape(PH, S, PW, S).mean((1, 3)); b, c, p = red(1 - sh.t['body']), red(1 - sh.t['edge']), red(1 - sh.t['puff']); b, c = blur(b, .5), blur(c, .42); g1, g2 = blur(b * .6 + c, 2.0), blur(b * .6 + c, 6.5, 3.6)
        al = 1 - (1 - np.clip(1.08 * b, 0, 1)) * (1 - np.clip(1.30 * c, 0, 1)) * (1 - np.clip(.26 * g1, 0, 1)) * (1 - np.clip(.30 * g2, 0, 1)) * (1 - np.clip(p, 0, 1)); hot = np.clip(.46 * b + 1.18 * c - .25 * p, 0, 1)
        X = (np.arange(PW) + .5) / PW * 2 - 1; Y = MIDDLE + (PH / 2 - np.arange(PH) - .5) * PXS; al = al * (1 - ss(.93, 1.0, np.abs(X)))[None] * (ss(GROUND, GROUND + .04, Y) * (1 - ss(LOW + PH * PXS - .10, LOW + PH * PXS, Y)))[:, None]
        T, C = np.array([0, .20, .45, .75, 1]), np.array([(92, 118, 240), (124, 146, 246), (164, 180, 254), (210, 219, 255), (244, 247, 255)], float)
        px = np.stack([np.interp(hot, T, C[:, i]) for i in range(3)] + [al * 255], -1); px[al < .01] = 0; px = np.clip(px + .5, 0, 255).astype('uint8'); out.append(Image.fromarray(px, 'RGBA'))
    return out
if __name__ == '__main__':
    for k in (1, 2):
        for n, i in zip('FB', whirl(k)):
            i.save(os.path.join(sys.argv[1], 'whirl%s%d.png' % (n, k))); a = np.asarray(i)[..., 3]; print('whirl%s%d: drawn from %.2f to %.2f m, mean strength where drawn %.2f, most %.2f' % (n, k, MIDDLE + (PH / 2 - np.nonzero(a.max(1) > 40)[0].max()) * PXS, MIDDLE + (PH / 2 - np.nonzero(a.max(1) > 40)[0].min()) * PXS, a[a > 20].mean() / 255, a.max() / 255))
    print('4 pictures of %d x %d, %.2f x %.2f m, lower edge %.3f m' % (PW, PH, PW * PXS, PH * PXS, LOW))
