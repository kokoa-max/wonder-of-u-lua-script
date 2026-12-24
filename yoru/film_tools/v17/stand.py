# how he stands and walks: stand.py <out.png> [pixels a metre]: first form, first form with the sword drawn, second form; standing and four moments of the walk
import os, sys, subprocess
if len(sys.argv) > 3:
    os.environ['SET'] = ('START_PHASE2=%s;' % ('true' if sys.argv[3] == '2' else 'false') + os.environ.get('SET', '')).strip(';')
    exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
    P = float(sys.argv[2]); FXN = set(re.findall(r'\{ "\w+",\s*"(\w+)",\s*\d+, \d+ \}', sec("FX"))); only = lambda k: k not in FXN
    start(); secs(3.0 if sys.argv[3] != '2' else 5.0); L = []
    if sys.argv[3] == 's': press('b1'); secs(1.7)
    add = lambda t: L.append(show(snap(), int(1.25 * P), int(1.95 * P), P, St()['A']['x'] + .02, 0.08, t, bg=(125, 123, 118, 255), only=only))
    if sys.argv[3] != 's': St()['idle']['at'] = St()['t'] + 60; frames(30)
    add('stands'); stick(1); secs(1.0)
    for i in range(4): add('walks'); frames(9)
    sheet(L, 5, sys.argv[1]); print(sys.argv[3], errors()[:2])
else:
    P = sys.argv[2] if len(sys.argv) > 2 else '260'
    q = [subprocess.Popen([sys.executable, '-I', 'yoru/v17/stand.py', 'yoru/v17/st_%s.png' % c, P, c], stdout=subprocess.PIPE, stderr=subprocess.STDOUT) for c in '1s2']
    for p in q: print(p.communicate()[0].decode().strip().split('\n')[-1])
    from PIL import Image
    I = [Image.open('yoru/v17/st_%s.png' % c) for c in '1s2']; o = Image.new('RGB', (I[0].width, sum(i.height for i in I))); y = 0
    for i in I: o.paste(i, (0, y)); y += i.height
    o.save(sys.argv[1]); print(o.size)
