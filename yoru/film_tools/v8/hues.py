# my aura on the same reddish ground as in the video, measured the same way as hers: hues.py
import os, sys
os.environ['SET'] = 'START_PHASE2=true;SWIRL=0;FLICKER=0'
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
import colorsys
start(); secs(2.5); A = []
AURA = lambda k: k.startswith('fire') or k.startswith('side')
for n in range(5):
    frames(17); A.append(np.array(show(snap(), 300, 460, 150, St()['A']['x'], .2, None, (112, 62, 62, 255), AURA)).astype(int)[:425])
a = np.concatenate(A, 1); r, g, b = a[..., 0], a[..., 1], a[..., 2]; lum = r * .3 + g * .59 + b * .11; m = (r > g + 18) & (g > b + 14) & (r > 125)
HERS = {(235, 256): None, (215, 235): (255, 223, 153), (190, 215): (242, 193, 135), (165, 190): (226, 165, 115), (140, 165): (208, 133, 93), (115, 140): (178, 109, 79), (90, 115): (153, 87, 64)}
for (lo, hi), h in HERS.items():
    q = m & (lum >= lo) & (lum < hi)
    if q.sum() < 20: print(lo, hi, 'none'); continue
    c = np.median(a[q], 0); f = lambda c: '%3d deg sat %2d %%' % (colorsys.rgb_to_hsv(*[v / 255 for v in c])[0] * 360, colorsys.rgb_to_hsv(*[v / 255 for v in c])[1] * 100)
    print('brightness %3d-%3d  mine %s %s   hers %s %s' % (lo, hi, tuple(int(v) for v in c), f(c), h, f(h) if h else ''))
