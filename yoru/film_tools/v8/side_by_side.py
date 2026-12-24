# his aura next to the one of the video, the figures equally tall: side_by_side.py <out> <picture...>     (only for me to compare, nothing of the video is used)
import os, sys
os.environ['SET'] = 'START_PHASE2=true'
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
start(); secs(2.5); L = []; k = 0; P = 205.0
for n in [int(v) for v in sys.argv[2:]]:
    while k < n: frame(); k += 1
    L.append(show(snap(), 420, 640, P, St()['A']['x'], .3, 'picture %d' % n))
V = [Image.open('yoru/p8/vid/g_%s.png' % t).convert('RGB') for t in ('0.60', '0.90', '1.20', '1.50', '1.80', '2.08', '2.36', '2.55')]
w = L[0].width; o = Image.new('RGB', (max(len(L), 4) * (w + 4), 640 + 2 * 536), (15, 15, 20))
for i, im in enumerate(L): o.paste(im, (i * (w + 4), 0))
for i, im in enumerate(V): im = im.resize((420, 532)); o.paste(im, ((i % 4) * 424, 644 + (i // 4) * 536))
o.save(sys.argv[1]); print(o.size)
