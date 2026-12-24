# his hip from close by: hip.py <out.png> : stands, idle hand at the handle, walks x2, sword drawn
import os, sys
os.environ['SET'] = ('START_PHASE2=false;' + os.environ.get('SET', '')).strip(';')
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
P = 700.; FXN = set(re.findall(r'\{ "\w+",\s*"(\w+)",\s*\d+, \d+ \}', sec("FX"))); only = lambda k: k not in FXN
start(); secs(3.0); L = []
add = lambda t: L.append(show(snap(), 560, 560, P, St()['A']['x'] + .08, -.78, t, bg=(125, 123, 118, 255), only=only))
St()['idle']['at'] = St()['t'] + 60; frames(30); add('stands')
stick(1); secs(1.0); add('walks'); frames(18); add('walks'); stick(0); secs(1.0)
press('b1'); secs(1.7); add('sword drawn')
sheet(L, 4, sys.argv[1]); print(errors()[:2])
