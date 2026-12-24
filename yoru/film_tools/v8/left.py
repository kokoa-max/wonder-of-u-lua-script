# he looks to the left: the light must lie on him the same way as when he looks to the right; and one wide picture as a phone shows it
import os, sys
os.environ['SET'] = 'START_PHASE2=true;FLICKER=0'
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
start(); secs(1.5); stick(-1, 0); secs(.5); stick(0, 0); secs(1.6); L = []; k = 0
for i in range(6): frames(9); L.append(show(snap(), 300, 420, 150, St()['A']['x'], .22, 'left %d' % i, (125, 123, 118, 255)))
stick(1, 0); secs(.5); stick(0, 0); secs(1.6)
for i in range(6): frames(9); L.append(show(snap(), 300, 420, 150, St()['A']['x'], .22, 'right %d' % i, (125, 123, 118, 255)))
o = Image.new('RGB', (6 * 303, 2 * 423), (15, 15, 20))
for i, im in enumerate(L): o.paste(im, ((i % 6) * 303, (i // 6) * 423))
o.save('yoru/p8/leftright.png')
while not [q for q in snap() if q[0] == 'swirlF' and (q[7] or 0) > .6]: frame()
frames(9); show(snap(), 1600, 720, 105, St()['A']['x'] - 1.2, .9, None, (125, 123, 118, 255)).save('yoru/p8/phone.png')
