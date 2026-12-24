# the golden light in every state: one flow without a break, always at his body, only in the second form, nothing left over; and the few slashes round him
import os, sys
os.environ['SET'] = (os.environ.get('SET', '') + ';START_PHASE2=true;DODGE_ON=false').strip(';'); MODE = sys.argv[1] if len(sys.argv) > 1 else 'all'
exec(open('yoru/world.py').read())
start(); secs(2.0)
flow = lambda s=None: {int(q[0][4:]) - 1: q for q in (s or snap()) if q[0].startswith('flow') and (q[7] or 0) > .012}; swirl = lambda s=None: [q for q in (s or snap()) if q[0].startswith('swirl') and (q[7] or 0) > .05]
def watch(cnt, name, each=None, xtol=.03, still_ok=3):
    """plays n pictures and looks at every change of the light from one picture to the next"""
    last = None; SUM = []; R = dict(jump_a=0, down=0, dx=0, scale=0, turn=0, most=0, cover=9, still=0, wrong=0, off=0); same = 0
    for i in range(cnt):
        if each: each(i)
        frame(); f = flow(); x = St()['A']['x']; y = St()['A']['y']; c = 1
        for q in f.values(): c *= 1 - min(1, q[7])
        R['most'] = max(R['most'], len(f)); R['cover'] = min(R['cover'], 1 - c)
        ks = sorted(f)
        if not any(all((k - a) % 7 <= 2 for k in ks) for a in range(7)): R['wrong'] += 1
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
# the slashes round him: only a few
SW = 0; YS = []; CNT = int(20 * FPS); GY = St()['A']['y']
for i in range(CNT):
    frame(); SL = swirl(); SW += bool(SL)
    if SL: YS.append(SL[0][2])
check('a slash can be seen between 15 and 55 % of the time', .15 < SW / CNT < .55, '%.0f %%' % (100 * SW / CNT)); check('none below the ground', min(YS) - GY > .15, '%.2f m' % (min(YS) - GY))
# he falls: everything goes out; and his first form has no light
for i in range(8): shot(90, i % 2); secs(.5)
secs(3); check('he fell: light and slashes are out', not flow() and not swirl(), (len(flow()), len(swirl())))
press('b1'); secs(2.0); check('first form again: no golden light, no slashes', not flow() and not swirl(), St()['phase'])
check('no errors', not errors(), errors()[:2]); finish('FLOW')
