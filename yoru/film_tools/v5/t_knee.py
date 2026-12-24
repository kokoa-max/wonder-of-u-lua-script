# how much his knees bend, how far the robe goes with them, how high the ankles go: walking and running, from the real joints
exec(open('yoru/world.py').read()); import math
start(); secs(1.4); TAG = os.environ.get('TAG', '')
def leg(J, n):
    hx, hy, kx, ky, ax, ay = J['hx'], J['hy'], J['kx%d' % n], J['ky%d' % n], J['ax%d' % n], J['ay%d' % n]
    a, b = math.atan2(kx - hx, hy - ky), math.atan2(ax - kx, ky - ay); return math.degrees(a - b), math.hypot(kx - hx, ky - hy) + math.hypot(ax - kx, ay - ky), ay
def look(name, x, t, run):
    if (St()['running'] is True) != run: G['__BTN']['b7'] = True; frames(3); G['__BTN']['b7'] = False
    stick(x); secs(1.2); B, L, Y, H = [], [], [], []
    for i in range(int(t * FPS)):
        frames(1); J = G['__yoru_j']
        for n in (1, 2): b, l, y = leg(J, n); B.append(b); L.append(l); Y.append(y)
        H.append(J['hy'])
    print('%-8s %-5s knees: mean %4.1f, most %4.1f degrees | shortest leg %5.1f of 118 px | ankles %4.1f to %4.1f px high | hips %.1f to %.1f' % (TAG, name, sum(B) / len(B), max(B), min(L), min(Y), max(Y), min(H), max(H)))
look('walk', .5, 2.4, False); look('run', 1, 1.5, True); stick(0); secs(1); print('   errors', errors()[:2])
