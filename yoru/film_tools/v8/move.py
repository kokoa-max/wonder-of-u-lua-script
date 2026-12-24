# a film strip on the grey ground of the user's map: move.py <out> <stand|walk|run|air|down> <first> <step> <count> <columns>
import os, sys
os.environ['SET'] = 'START_PHASE2=true'
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
out, how, a, st, n, col = sys.argv[1], sys.argv[2], *[int(v) for v in sys.argv[3:7]]
start(); secs(2.2)
if how in ('walk', 'run'):
    if how == 'run': press('RUN') if 'press' in globals() else None
    stick(1, 0) if how == 'walk' else stick(1, 0)
L = []; k = 0
for i in range(n):
    while k < a + i * st: frame(); k += 1
    L.append(show(snap(), 300, 420, 140, St()['A']['x'], .25, '%d' % k, (125, 123, 118, 255)))
o = Image.new('RGB', (col * 303, (n + col - 1) // col * 423), (15, 15, 20))
for i, im in enumerate(L): o.paste(im, ((i % col) * 303, (i // col) * 423))
o.save(out); print(o.size, how, St()['A']['x'])
