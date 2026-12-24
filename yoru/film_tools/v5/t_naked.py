# how much of his trousers shows while he moves: steered with the REAL joystick and buttons. PART, SIDE = 1 / -1
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read()); exec(open('yoru/naked.py').read())
which = os.environ['PART']; SD = int(os.environ.get('SIDE', 1)); start(); secs(1.6); R = []; V = {}
def watch(n, step=3, tag=''):
    for i in range(n // step):
        x0, t0 = St()['A']['x'], CLK['f']
        frames(step); it = snap(); A = St()['A']; v, _ = naked(it, A['x'], A['y']); R.append((v, tag, it, A['x'], A['y']))
        V.setdefault(tag, []).append(abs(A['x'] - x0) / ((CLK['f'] - t0) * FDT))
def go(b): G["__BTN"][b] = True; frames(2); G["__BTN"][b] = False
def s(v): stick(v * SD)
if 'b7' in open('yoru/world.py').read() and which != 'walk' and St()['running'] is not True and 'RUN' in SRC: go('b7'); secs(.2); print('RUN', St()['running'])
if which == 'walk': s(.54); watch(110, 3, 'walk'); s(.6); watch(70, 3, 'slow run'); s(-.54); watch(80, 3, 'turn walk')
if which == 'run': s(1); watch(160, 3, 'run')
if which == 'mid': s(.7); watch(120, 3, 'middle speed'); s(0); watch(60, 3, 'stop')
if which == 'jump': go("b5"); watch(75, 3, 'jump'); s(1); secs(.7); go("b5"); watch(75, 3, 'jump running'); s(0); watch(40, 3, 'lands and stops')
if which == 'turn': s(1); secs(.9); s(-1); watch(80, 3, 'turn running'); s(0); watch(40, 3, 'stop')
if which == 'sword': go("b1"); secs(1.3); watch(20, 4, 'sword in hand'); s(1); watch(75, 3, 'sword runs'); s(.54); watch(50, 3, 'sword walks')
R.sort(key=lambda r: -r[0]); vs = [r[0] for r in R]
print('%-6s side %2d | %d pictures | trousers: mean %.0f, worst %.0f |' % (which, SD, len(R), sum(vs) / len(vs), vs[0]),
      '; '.join('%s: worst %.0f, his speed %.1f to %.1f m/s' % (t, max(r[0] for r in R if r[1] == t), min(V[t]), max(V[t])) for t in dict.fromkeys(V)), '| errors', errors()[:2])
L = []
for r in R[:4]:
    im = show(r[2], 420, 470, 350, r[3] - .05 * SD, 0.12 - r[4], '%s %.0f' % (r[1], r[0])); v, m = naked(r[2], r[3], r[4])
    p = np.array(im); ys, xs = np.nonzero(m)
    X = ((xs / NPPM - 760 / NPPM / 2) + .05 * SD) * 350 + 210; Y = 470 - (0.12 - r[4]) * 350 - ((620 - 0.3 * NPPM + r[4] * NPPM - ys) / NPPM) * 350
    for x, y in zip(X, Y):
        if 0 <= x < 419 and 0 <= y < 469: p[int(y):int(y) + 2, int(x):int(x) + 2] = (255, 0, 200)
    L.append(Image.fromarray(p))
sheet(L, 4, 'yoru/naked_%s_%d.png' % (which, SD))
