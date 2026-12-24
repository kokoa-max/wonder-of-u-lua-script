"""Writes the sizes of all of Yoru's effect pictures and afterimages to src/2_effects.lua (draw_attacks.py draws the effects, bake_copies.py the afterimages), and copies
the drop of blood.   usage: draw_effects.py <textures folder> <horseman textures folder> <2_effects.lua>"""
import json, os, shutil, sys
from PIL import Image
TEX, HORSE, LUA = sys.argv[1:4]
shutil.copy(os.path.join(HORSE, 'blood.png'), os.path.join(TEX, 'blood.png'))
size = lambda n: Image.open(os.path.join(TEX, n + '.png')).size
C = {}
COPIES = ('c_dash', 'c_cutA', 'c_cutB', 'c_stand', 'c_run', 'c_sit', 'fig')
for k in COPIES:
    q = os.path.join(TEX, k + '.json')
    if os.path.exists(q): C[k] = json.load(open(q))
    else: C[k] = (40, 40, 20, 40, .5); Image.new('RGBA', (40, 40)).save(os.path.join(TEX, k + '.png'))
out = ['''-- made by tools/draw_effects.py and tools/bake_copies.py: the size of every effect picture (pixels). Of an afterimage also the pixel that is the
-- point on the floor under his hips, and px = how many pixels of your pictures one of its pixels is; of the crescent the middle of its circle, px, and
-- the angle of its bright end
local EFFECT = {''']
out.append('    blood = { %d, %d },' % size('blood'))
for k in ('gore', 'spark', 'web', 'shards', 'smoke', 'night', 'bars', 'flow1', 'flow2', 'flow3', 'flow4', 'flow5', 'flow6', 'trail', 'whirlF1', 'whirlB1', 'whirlF2', 'whirlB2', 'stain1', 'stain2', 'stain3', 'stain4', 'ball1', 'ball2'): out.append('    %s = { %d, %d },' % ((k,) + size(k)))
out.append('    line = { %d, %d, long = 496, star = -10.0 },' % size('line'))         # (long, high, wide: how much of it is the cut itself; star: its small star is so many pixels beside the middle)
out.append('    beam = { %d, %d, long = 490, high = 84 },' % size('beam'))
out.append('    wcut = { %d, %d, long = 504, high = 16 },' % size('wcut'))
# his face in the white cut: px as above; tall = so many of its pixels fill the screen from top to bottom; where his neck, his eye and the two ends of the light on the blade are
q = os.path.join(TEX, 'face.json')
if not os.path.exists(os.path.join(TEX, 'face.png')):                                # (not drawn yet: a small empty one, bake_face.py makes the real one)
    Image.new('RGBA', (64, 32)).save(os.path.join(TEX, 'face.png'))
    if os.path.exists(q): os.remove(q)
F = json.load(open(q)) if os.path.exists(q) else dict(px=2, tall=30, neck=(20, 26), eye=(24, 18), blade=(26, 22, 62, 22))
out.append('    face = { %d, %d, px = %g, tall = %g, neck = { %g, %g }, eye = { %g, %g }, blade = { %g, %g, %g, %g } },' % (size('face') + (F['px'], F['tall']) + tuple(F['neck']) + tuple(F['eye']) + tuple(F['blade'])))
out.append('    ring = { %d, %d, wide = 428 },' % size('ring'))
out.append('    arc = { %d, %d, at = { 8, 256 }, px = 0.7154, head = 78 },' % size('arc'))    # (its circle: 246 of its own pixels = 176 of the user's = 1.48 m)
for k in COPIES: out.append('    %s = { %d, %d, at = { %g, %g }, px = %g },' % ((k,) + tuple(C[k])))
open(LUA, 'w').write('\n'.join(out) + '\n}\n')
print('\n'.join(out[1:]))
