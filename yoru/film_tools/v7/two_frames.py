# the picture of the two hurt frames: two_frames.py <part.png> <stand|sword|two>
import os, sys
os.environ['SET'] = 'DODGE_ON=false;START_PHASE2=%s' % ('true' if sys.argv[2] == 'two' else 'false')
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
m = Living(6.5 if sys.argv[2] == 'sword' else 3.0, own=1, name="Living melon"); start(); secs(2.5)
if sys.argv[2] == 'sword': G["__BTN"]["b1"] = True; frames(2); G["__BTN"]["b1"] = False; secs(1.9)
t = {'stand': 'First form', 'sword': 'With the sword', 'two': 'Second form'}[sys.argv[2]]
h0 = St()['hp']; shot(40, 0); n = 0
while St()['hp'] == h0 and n < 30: frame(); n += 1
L = []; X = St()['A']['x'] + .06 * St()['face']
frames(6); L.append(show(snap(), 560, 690, 330, X, .16, t + ': frame 1')); frames(14); L.append(show(snap(), 560, 690, 330, X, .16, t + ': frame 2'))
sheet(L, 1, sys.argv[1]); print(t, St()['hp'], errors()[:1])
