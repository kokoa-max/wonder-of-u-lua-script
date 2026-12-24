# the two hurt frames as they are in the script: look.py <out.png> <case> ...   cases: stand behind sword two twosword walk run air slash
import os, sys
os.environ['SET'] = ('DODGE_ON=false;START_PHASE2=%s;' % ('true' if any(c.startswith('two') for c in sys.argv[2:]) else 'false') + os.environ.get('SET', '')).strip(';')
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
out, case = sys.argv[1], sys.argv[2]; P = float(os.environ.get('PP', 225))
m = Living(-3.0 if case == 'behind' else 3.0, own=1, name="Living melon"); start(); secs(2.5)
def go(b): G["__BTN"][b] = True; frames(2); G["__BTN"][b] = False
if case in ('sword', 'twosword'): go('b1'); secs(1.6 if case == 'sword' else 2.4)
if case == 'walk': stick(1); secs(1.2)
if case == 'run': go('b7'); stick(1); secs(1.2)
if case == 'air': go('b5'); secs(.32)
if case == 'slash': go('b1'); secs(.3)
L = []; add = lambda t: L.append(show(snap(), 330, 470, P, St()['A']['x'] + .1, 0.16 - (St()['A']['y'] if case == 'air' else 0), t))
add('before'); h0 = St()['hp']; shot(40, 0); n = 0
while St()['hp'] == h0 and n < 30: frame(); n += 1
frames(1); add('frame 1, first picture'); frames(4); add('frame 1'); frames(5); add('frame 2, at once'); frames(8); add('frame 2'); frames(7); add('going back'); frames(12); add('after')
sheet(L, 7, out); print(case, 'health', h0, '->', St()['hp'], '| pictures until the hit was felt', n, '| errors', errors()[:2])
