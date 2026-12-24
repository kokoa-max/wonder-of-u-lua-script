# the pictures round the worst moment, large, only his legs: see.py <seed> <out>
import os, sys, pickle, json
exec(open('yoru/draw.py').read())
exec(open('yoru/naked.py').read())
from PIL import Image
K = pickle.load(open('yoru/p15/robe/worst_%s.pkl' % sys.argv[1], 'rb')); L = []
for i, sn in enumerate(K[2:10]):
    b = [q[1] for q in sn if q[0] == 'body']; cx = b[0] if b else 0; L.append(show(sn, 620, 520, 330, cx, .1, '%d' % i, (125, 123, 118, 255)))
o = Image.new('RGB', (4 * 623, 2 * 523), (15, 15, 20)); [o.paste(im, ((n % 4) * 623, (n // 4) * 523)) for n, im in enumerate(L)]; o.save(sys.argv[2]); print(o.size)
