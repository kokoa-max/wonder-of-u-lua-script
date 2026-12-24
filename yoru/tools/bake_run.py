"""HIS RUN IS ONE STILL FRAME. This makes the two pictures of it (run1: first form, run2: second form) out of his own pieces: it lets the script run in the test world with his
jointed body in the pose RUN_POSE, waits for a good moment of his clothes, and puts all his pieces together in one picture.
Run it again whenever his pictures, his cloth or RUN_POSE change, then draw_effects.py (it writes the sizes into 2_effects.lua).
bake_run.py <textures folder> <1 or 2>     (from the folder that has yoru/world.py; CHIP = the script; MOMENT = which moment of his clothes, in pictures)"""
import os, sys, json, math
TEXOUT, TWO = sys.argv[1], sys.argv[2] == '2'
os.environ['SET'] = (os.environ.get('SET', '') + ';RUN_FRAME=false;GLITCH=0;FIST_FRONT=8205;RUN_AIR=%s;START_PHASE2=%s' % (os.environ.get('AIR', '4.4'), 'true' if TWO else 'false')).strip(';')
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
import numpy as np
PXM = float(re.search(r"\n    PX\s*= ([\d.]+)", SRC).group(1))
FXN = set(re.findall(r'\{ "\w+",\s*"(\w+)",\s*\d+, \d+ \}', sec("FX"))) - {'stain1', 'stain2', 'stain3', 'stain4'}       # (the blood on his clothes belongs to him)
start(); secs(3.0 if not TWO else 5.0); press('b7'); stick(1); secs(1.5); frames(int(os.environ.get('MOMENT', 15)))
S = St(); ax, ay = S['A']['x'], S['A']['y']; assert S['face'] == 1 and S['fs'] == 1
items = sorted([q for q in snap() if q[0] not in FXN and not q[0].startswith('melon:')], key=lambda q: q[8]); assert len(items) > 60, len(items)
# drawn three times as big and then made smaller: so its edges are smooth however his pieces are turned. BIG_ = pixels of the picture for one of the user's
BIG_, SS = 2.4, 3; N = 1500; ox, oy = 900, 1100; P = BIG_ * SS / PXM
def layer(L):
    im = Image.new('RGBA', (N, N))
    for kind, x, y, a, sx, sy, col, al, o in L:
        t = tex(kind)
        if tuple(col) != (1, 1, 1): t = tinted(t, col)
        if al < .995: t = t.copy(); t.putalpha(t.split()[3].point(lambda v: int(v * al)))
        put(im, t, sx, sy, a, ox + (x - ax) * P, oy - (y - ay) * P, P)
    return im
im = layer(items)
im = im.convert('RGBa').resize((N // SS, N // SS), Image.BOX).convert('RGBA'); fx, fy = ox / SS, oy / SS           # (the point on the floor under his hips)
b = im.split()[3].point(lambda v: 255 if v > 10 else 0).getbbox(); b = (b[0] - 2, b[1] - 2, b[2] + 2, b[3] + 2); im = im.crop(b)
assert max(im.size) <= 512, im.size
# where his eye is: the end of the red line behind it
J, H = S['J'] if 'J' in S else None, None
E = G['__EYE'] if '__EYE' in G else None
name = 'run2' if TWO else 'run1'; im.save(os.path.join(TEXOUT, name + '.png'))
json.dump([im.width, im.height, round(fx - b[0], 1), round(fy - b[1], 1), round(1 / BIG_, 4)], open(os.path.join(TEXOUT, name + '.json'), 'w'))
print(name, im.size, 'floor point', round(fx - b[0], 1), round(fy - b[1], 1), 'one pixel =', round(1 / BIG_, 3), "of the user's", errors()[:1])
