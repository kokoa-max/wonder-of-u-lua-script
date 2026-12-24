# the aura in every state: only in the second form, strongest at his middle, few slashes, nothing left over, never still
import os, sys
os.environ['SET'] = (os.environ.get('SET', '') + ';START_PHASE2=true;DODGE_ON=false').strip(';')
exec(open('yoru/world.py').read())
start(); secs(2.0)
fire = lambda: [q for q in snap() if q[0].startswith('fire') and (q[7] or 0) > .05]; side = lambda: [q for q in snap() if q[0].startswith('side') and (q[7] or 0) > .05]; swirl = lambda: [q for q in snap() if q[0].startswith('swirl') and (q[7] or 0) > .05]
# standing for 40 seconds: how often is there a slash, how long, is there always light?
n = int(40 * FPS); sw = []; li = []; se = []; still = 0; last = None; al = []; run = 0; spans = []; ys = []
for i in range(n):
    frame(); s = snap(); a = [q for q in s if q[0].startswith('swirl') and (q[7] or 0) > .05]; b = [q for q in s if q[0].startswith('side') and (q[7] or 0) > .05]; f = [q for q in s if q[0].startswith('fire') and (q[7] or 0) > .05]
    sw.append(len(a)); se.append(max([q[7] for q in b] or [0])); li.append(max([q[7] for q in f] or [0])); al += [q[7] for q in a]
    if a: run += 1; ys.append(a[0][2])
    elif run: spans.append(run); run = 0
    key = tuple((round(q[1], 3), round(q[2], 3), round(q[4], 3), round(q[5], 3), round(q[7], 2)) for q in b + f); still = still + 1 if key == last else 0; last = key
    if still > 6: check('the fire stands still', False, i); break
g = St()['A']['y']
check('there is always light at his middle', min(se) > .3, 'weakest %.2f, mean %.2f' % (min(se), sum(se) / n))
check('there is always a flame above his head', min(li) > .15, 'weakest %.2f, mean %.2f' % (min(li), sum(li) / n))
check('a slash can be seen between 20 and 50 %% of the time', .20 < sum(1 for v in sw if v) / n < .50, '%.0f %%, %d slashes in 40 s, each %.2f to %.2f s, strongest %.2f' % (100 * sum(1 for v in sw if v) / n, len(spans), min(spans) / FPS, max(spans) / FPS, max(al)))
check('they circle at different heights, none below the ground', min(ys) - g > .15, 'from %.2f to %.2f m above his feet' % (min(ys) - g, max(ys) - g))
# turning round, walking, running, jumping: the light stays with him
for name, f in (('walks right', lambda: stick(1, 0)), ('walks left', lambda: stick(-1, 0)), ('stops', lambda: stick(0, 0))):
    f(); m = 0
    for i in range(60):
        frame(); x = St()['A']['x']
        for q in side() + fire(): m = max(m, abs(q[1] - x))
    check('the light stays with him: ' + name, m < .75, 'at most %.2f m from his middle' % m)
# in an attack no new slash starts, and nothing stays when he falls
seen = 0
press('b1'); 
for i in range(60): frame()
G["__HP"]  # (his health belongs to the script)
for i in range(6): shot(90, i % 2); secs(.5)
secs(3); check('he fell: fire, light and slashes are out', not fire() and not side() and not swirl(), (len(fire()), len(side()), len(swirl())))
press('b1'); secs(2.0); check('first form again: no golden light, no slashes', not fire() and not side() and not swirl(), St()['phase'])
check('no errors', not errors(), errors()[:2]); finish('AURA')
