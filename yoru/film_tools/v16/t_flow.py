# the golden light in every state: one flow without a break, always at his body, only in the second form, nothing left over; and the blue whirl round his feet
import os, sys
os.environ['SET'] = (os.environ.get('SET', '') + ';START_PHASE2=true;DODGE_ON=false').strip(';'); MODE = sys.argv[1] if len(sys.argv) > 1 else 'all'
exec(open('yoru/world.py').read())
start(); secs(2.0)
flow = lambda s=None: {int(q[0][4:]) - 1: q for q in (s or snap()) if q[0].startswith('flow') and (q[7] or 0) > .012}; whirl = lambda s=None: {q[0][5:]: q for q in (s or snap()) if q[0].startswith('whirl') and (q[7] or 0) > .011}
import numpy as np
from PIL import Image as _I
import glob; NF = len(glob.glob('/home/user/yoru/textures/flow[0-9].png'))                       # (so many pictures of the fire)
LOWEST = {}                       # how far below its middle each picture of the whirl is drawn (pixels)
for _k in ('F1', 'B1', 'F2', 'B2'):
    _a = np.asarray(_I.open('/home/user/yoru/textures/whirl%s.png' % _k))[..., 3]; LOWEST[_k] = np.nonzero(_a.max(1) > 30)[0].max() + 1 - _a.shape[0] / 2
low = lambda k, q, gy: q[2] - LOWEST[k] / 51.1 * abs(q[5]) - gy
def watch(cnt, name, each=None, xtol=.03, still_ok=3):
    """plays n pictures and looks at every change of the light from one picture to the next"""
    last = None; SUM = []; R = dict(jump_a=0, down=0, dx=0, scale=0, turn=0, most=0, cover=9, still=0, wrong=0, off=0); same = 0
    for i in range(cnt):
        if each: each(i)
        frame(); f = flow(); x = St()['A']['x']; y = St()['A']['y']; c = 1
        for q in f.values(): c *= 1 - min(1, q[7])
        R['most'] = max(R['most'], len(f)); R['cover'] = min(R['cover'], 1 - c)
        ks = sorted(f)
        if not any(all((k - a) % NF <= 2 for k in ks) for a in range(NF)): R['wrong'] += 1
        SUM.append(sum(q[7] for q in f.values()))
        for q in f.values(): R['off'] = max(R['off'], abs(q[1] - x))
        now = {k: (q[1] - x, q[2] - y, q[4], q[5], q[7], q[3]) for k, q in f.items()}
        if last is not None:
            for k in set(now) | set(last):
                a, b = last.get(k), now.get(k)
                if a and b and (a[2] > 0) == (b[2] > 0):
                    R['jump_a'] = max(R['jump_a'], abs(a[4] - b[4])); R['down'] = max(R['down'], a[1] - b[1]); R['dx'] = max(R['dx'], abs(a[0] - b[0])); R['scale'] = max(R['scale'], abs(b[2] / a[2] - 1), abs(b[3] / a[3] - 1)); R['turn'] = max(R['turn'], abs(a[5] - b[5]))
                else: R['jump_a'] = max(R['jump_a'], (a or b)[4])
            same = same + 1 if all(abs(p - q) < 1e-4 for k in set(now) & set(last) for p, q in zip(now[k], last[k])) else 0; R['still'] = max(R['still'], same)
        last = now
    R['sum_lo'], R['sum_hi'] = min(SUM), max(SUM)
    ok = R['most'] <= 3 and R['wrong'] == 0 and R['cover'] > .92 and R['sum_lo'] > 1.46 and R['sum_hi'] < 1.54 and R['jump_a'] < (.30 if name == 'standing' else .45) and R['dx'] < xtol and R['still'] <= still_ok
    check('one flow without a break: ' + name, ok, ', '.join('%s %.3f' % (k, v) for k, v in R.items())); return R
if MODE == 'zero':
    MX = 0
    for i in range(240): frame(); MX = max(MX, len(flow()))
    check('FIRE = 0: no light at all', MX == 0, MX); check('no errors', not errors(), errors()[:2]); finish('FLOW'); sys.exit()
LOOKED = watch(int(12 * FPS), 'standing', still_ok=99 if MODE == 'still' else 3); check('it only rises', LOOKED['down'] < .02, '%.3f m' % LOOKED['down'])
if MODE in ('still', 'quick', 'big'): check('no errors', not errors(), errors()[:2]); finish('FLOW'); sys.exit()
for name, fn in (('walking', lambda i: stick(1, 0) if i == 0 else None), ('turning round', lambda i: stick(-1, 0) if i == 0 else None), ('stopping', lambda i: stick(0, 0) if i == 0 else None)):
    LOOKED = watch(70, name, fn, xtol=.08); check('  the light stays at him: ' + name, LOOKED['off'] < .36, '%.2f m' % LOOKED['off'])
# the blue whirl: always there, never blinks, never below the ground, in front it runs the way he looks, behind him back
def whirls(cnt, each=None):
    R = dict(front=[], back=[], low=[], run=dict(F=[], B=[]), off=[], jump=0); last = {}
    for i in range(cnt):
        if each: each(i)
        frame(); A = St()['A']; w = whirl()
        for side in 'FB': R['front' if side == 'F' else 'back'].append(sum(q[7] for k, q in w.items() if k[0] == side))
        for k, q in w.items():
            R['low'].append(low(k, q, A['y'])); R['off'].append(abs(q[1] - A['x']))
            if k in last: R['run'][k[0]].append((q[1] - A['x']) - last[k][0]); R['jump'] = max(R['jump'], abs(q[7] - last[k][1]))
        last = {k: (q[1] - A['x'], q[7]) for k, q in w.items()}
    return R
stick(0, 0); secs(1.5); D = 1 if St()['fs'] > 0 else -1; R = whirls(int(6 * FPS)); q = lambda v: '%.3f to %.3f' % (min(v), max(v))
check('the whirl is always equally strong while he stands', min(R['front']) > .86 and max(R['front']) < .95 and min(R['back']) > .86 and max(R['back']) < .95, 'front %s, back %s' % (q(R['front']), q(R['back'])))
check('never below the ground', min(R['low']) > .02, '%.3f m' % min(R['low'])); check('no picture jumps in strength', R['jump'] < .10, '%.3f' % R['jump'])
fwd = [np.median(R['run'][k]) * D * 60 for k in 'FB']; check('in front it runs forwards, behind him back', fwd[0] > .4 and fwd[1] < -.4, 'front %.2f, back %.2f m a second' % tuple(fwd))
R = whirls(90, lambda i: stick(1, 0) if i == 0 else None); check('it goes with him when he walks, a little weaker', max(R['off']) < 1.1 and .6 < np.median(R['front'][-20:]) < .8, 'at most %.2f m beside him, strength %.2f' % (max(R['off']), np.median(R['front'][-20:])))
stick(0, 0); secs(1.0); press('b1'); R = whirls(int(1.6 * FPS)); check('SLASH: it is stronger, never below the ground', max(R['front']) > .95 and min(R['low']) > .02, 'most %.2f, lowest %.3f m' % (max(R['front']), min(R['low']))); secs(1.5)
# he falls: everything goes out; and his first form has no light
for i in range(8): shot(90, i % 2); secs(.5)
secs(3); check('he fell: light and whirl are out', not flow() and not whirl(), (len(flow()), len(whirl())))
press('b1'); secs(2.0); check('first form again: no golden light, no whirl', not flow() and not whirl(), St()['phase'])
press('b1'); R = whirls(int(1.0 * FPS)); check('first form: the whirl bursts out at a strike', max(R['front']) > .9 and min(R['low']) > .02, 'most %.2f, lowest %.3f m' % (max(R['front']), min(R['low']))); secs(2.0); check('...and is gone again', not whirl(), len(whirl()))
check('no errors', not errors(), errors()[:2]); finish('FLOW')
