# the aura on a grey, a dark and a light ground, next to each other: two_grounds.py <out>
import os, sys
os.environ['SET'] = 'START_PHASE2=true'
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
import inspect
start(); secs(2.5); L = []; k = 0
for n in (4, 14, 24, 34, 44, 54, 64, 74, 84, 94):
    while k < n: frame(); k += 1
    L.append((n, snap(), St()['A']['x']))
def on(items, x, bg, n):
    im = show(items, 350, 560, 190, x, .3, '%d' % n, bg)
    return im
B = [None, (125, 123, 118, 255), (40, 38, 52, 255)]; W = [on(s, x, B[(i % 5) % 3], n) for i, (n, s, x) in enumerate(L)]
o = Image.new('RGB', (5 * 354, 2 * 564), (15, 15, 20))
for i, im in enumerate(W): o.paste(im, ((i % 5) * 354, (i // 5) * 564))
o.save(sys.argv[1]); print(o.size)
