# the real lamp in his aura: only in the second form, always at his body, not in the white cut, gone when he falls, and he never takes it for a thing to cut
import os, sys
MODE = sys.argv[1] if len(sys.argv) > 1 else 'all'
os.environ['SET'] = (os.environ.get('SET', '') + ';START_PHASE2=%s;DODGE_ON=false;WHITE_COOLDOWN=0.1' % ('false' if MODE == 'first' else 'true') + (';GLOW_LIGHT=0' if MODE == 'zero' else '')).strip(';')
exec(open('yoru/world.py').read())
start()
ID = lampE.entity_id
on = lambda: G["__SWITCH"][ID] == 1
def where():
    a = St()['A']; return lampE.position_x - a['x'], lampE.position_y - a['y']
def far(): return lampE.position_y - St()['A']['y'] > 50
secs(2.0)
if MODE == 'first':
    check('first form: the lamp is off and waits far above him', not on() and far(), (on(), where()))
    stick(1, 0); secs(1.0); press('b1'); secs(1.2); check('  walking and cutting too', not on() and far(), (on(), where())); stick(0, 0)
    for i in range(8): shot(60, i % 2); secs(.5)
    secs(9); check('he rose in his second form: it shines at his body', St()['phase'] == 2 and on() and abs(where()[0]) < .4 and .5 < where()[1] < 1.6, (St()['phase'], on(), where()))
    check('no errors', not errors(), errors()[:2]); finish('LAMP'); sys.exit()
if MODE == 'zero':
    check('GLOW_LIGHT = 0: never on, never near him', not on() and far(), (on(), where())); check('no errors', not errors(), errors()[:2]); finish('LAMP'); sys.exit()
check('second form: on', on(), where())
def follow(sec, name, most=.45):
    dx, lo, hi, step, last = 0, 9, -9, 0, None
    for i in range(int(sec * FPS)):
        frame(); x, y = where(); dx = max(dx, abs(x)); lo, hi = min(lo, y), max(hi, y); p = (lampE.position_x, lampE.position_y)
        if last: step = max(step, abs(p[0] - last[0] - 0), abs(p[1] - last[1]))
        last = p
    check('it stays at him: ' + name, on() and dx < most and lo > .15 and hi < 1.7, 'sideways %.2f, height %.2f to %.2f, step %.3f' % (dx, lo, hi, step))
follow(3, 'standing'); stick(1, 0); follow(2, 'walking'); press('b7'); follow(2, 'running'); stick(-1, 0); follow(1.5, 'turning round'); stick(0, 0); follow(1, 'stopping')
c = [crate_at(St()['A']['x'] + d) for d in (-1.5, 1.2, 2.0)]; L = [Living(St()['A']['x'] + d) for d in (-2.0, 1.6, 2.6)]
for b, n, t in (('b1', 'SLASH', 1.6), ('b2', 'DASH', 1.6), ('b9', 'RAMPAGE', 6.0), ('b10', 'AIR CUTS', 7.0)):
    press(b); follow(t, n, .9)
V0 = G["__VEL"][ID]
press('b8'); OFF = ONN = 0; seen = 0
for i in range(int(8 * FPS)):
    frame(); a = St()['act']; w_ = a is not None and a['kind'] == 'white'; seen += w_
    if w_: OFF += (not on() and far()); ONN += on()
check('WHITE CUT: the lamp is off all the time', seen > 60 and ONN <= 1, 'pictures %d, off %d, on %d' % (seen, OFF, ONN)); secs(1.5)
check('  and on again afterwards', on() and abs(where()[0]) < .5, where())
check('he never took it for a thing: not deleted, not frozen, not pushed, not made solid', not G["__DEL"][ID] and G["__VEL"][ID] is V0 and G["__HP"][ID] is None and G["__SOL"][ID] is None, (G["__DEL"][ID], G["__VEL"][ID], G["__FRZ"][ID], G["__SOL"][ID]))
St()['hp'] = min(St()['hp'], 600)          # (he has much more by now: 3000 since version 26)
for i in range(8): shot(90, i % 2); secs(.5)
secs(3); check('he fell: off and far away', not on() and far(), (on(), where()))
press('b1'); secs(3.0); check('first form again: off', not on() and far(), (on(), where()))
G["__SWITCH"][ID] = 1; secs(2.3); check('switched on by somebody else: off again within 2 s', not on(), on())
check('no errors', not errors(), errors()[:2]); finish('LAMP')
