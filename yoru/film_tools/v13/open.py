# how open is the aura? open.py '<variant>|<variant>...' : share of the space around him that is (nearly) empty, how solid the light is above his head between the flames, how orange / yellow / white it all is
import sys, numpy as np
from concurrent.futures import ProcessPoolExecutor
SRC = open('/home/user/yoru/tools/draw_fire.py').read().split("if __name__ ==")[0]
def job(a):
    v, k = a; ns = {'__name__': 'x'}; exec(compile(SRC, 'draw_fire', 'exec'), ns); exec(v, ns)
    im = np.asarray(ns['flow'](k)).astype(float); a = im[..., 3] / 255; a = 1 - (1 - .75 * a) ** 2          # (three of them together)
    X, Y = np.meshgrid((np.arange(ns['PW']) + .5 - ns['PW'] / 2) * ns['PXS'], ns['Y0'] + (ns['PH'] - np.arange(ns['PH']) - .5) * ns['PXS'])
    box = (np.abs(X) < .52) & (np.abs(X) > .13) & (Y > .3) & (Y < 2.15); top = (np.abs(X) < .30) & (Y > 1.80) & (Y < 2.20)
    p = im[..., :3] * a[..., None] + 125 * (1 - a[..., None]); r, g, b = p[..., 0], p[..., 1], p[..., 2]; see = (np.abs(X) < .6) & (Y > .3) & (a > .30)
    hot = (b > 150) & (r > 235) & see; yel = (g > 185) & (b <= 150) & see; ora = (g <= 185) & (r - b > 60) & see
    return [(a[box] < .25).mean(), (a[box] < .40).mean(), (a[box] < .60).mean(), (a[top] < .60).mean(), a[top].mean(), hot.sum(), yel.sum(), ora.sum()]
if __name__ == '__main__':
    V = sys.argv[1].split('|')
    with ProcessPoolExecutor(4) as ex: R = np.array(list(ex.map(job, [(v, k) for v in V for k in (0, 2, 4, 6)]))).reshape(len(V), 4, -1).mean(1)
    print('            empty (<25%)  thin (<40%)  see-through (<60%) | above his head: see-through, mean cover | pixels white, yellow, orange')
    for i, q in enumerate(R): print('variant %d      %.3f        %.3f        %.3f        |      %.3f      %.3f              | %6d %6d %6d' % (i + 1, *q))
