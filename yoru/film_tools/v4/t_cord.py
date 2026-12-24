# how far the cord at his hip swings: start of a run, stop, turn, walk, jump. t_cord.py  (CHIP=...)
exec(open('yoru/world.py').read()); start(); secs(1.5); import math
OUT = []
def look(sec, tag):
    a = []
    for i in range(int(sec * FPS)):
        frame(); it = [q for q in snap() if q[0].startswith('cord')]
        it.sort(key=lambda q: q[8]); f = St()["face"]
        if len(it) < 2: continue
        x0, y0, x1, y1 = it[0][1], it[0][2], it[-1][1], it[-1][2]; a.append(math.degrees(math.atan2((x1 - x0) * f, y0 - y1)))
    OUT.append("%s: back %.0f, front %.0f, more than 45 degrees in %d of %d pictures, more than 25 in %d" % (tag, min(a), max(a), sum(abs(v) > 45 for v in a), len(a), sum(abs(v) > 25 for v in a)))
def tap(b): G["__BTN"][b] = True; look(.1, 'tap ' + b); G["__BTN"][b] = False; OUT.pop()
look(1.0, 'stands'); stick(.5); look(1.6, 'walks'); stick(0); look(.8, 'stops walking'); tap("b7"); stick(1); look(1.6, 'runs'); stick(0); look(1.0, 'stops running'); stick(1); look(.9, 'starts again'); stick(-1); look(1.0, 'turns round'); stick(0); look(.8, 'stops')
tap("b5"); look(1.4, 'jumps'); tap("b1"); look(1.6, 'slash')
print(os.environ.get("CHIP", "now").split('/')[-1]); print('\n'.join('   ' + o for o in OUT)); print('   errors', errors()[:2])
