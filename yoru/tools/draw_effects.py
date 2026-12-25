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
for k in ('spark', 'web', 'shards', 'smoke', 'night', 'bars', 'flow1', 'flow2', 'flow3', 'flow4', 'flow5', 'flow6', 'trail', 'whirlF1', 'whirlB1', 'whirlF2', 'whirlB2', 'stain1', 'stain2', 'stain3', 'stain4', 'ball1', 'ball2'): out.append('    %s = { %d, %d },' % ((k,) + size(k)))
out.append('    line = { %d, %d, long = 496, star = -10.0 },' % size('line'))         # (long, high, wide: how much of it is the cut itself; star: its small star is so many pixels beside the middle)
out.append('    beam = { %d, %d, long = 490, high = %g },' % (size('beam') + (84 * size('beam')[1] / 176,)))     # (draw_erase.py stores it higher: the same share of it)
out.append('    wcut = { %d, %d, long = 504, high = 44 },' % size('wcut'))
import draw_wipe; out.append(draw_wipe.main(TEX))                                                # (the white outline of a living: what is wiped out)
# his face in the white cut: px as above; tall = so many of its pixels fill the screen from top to bottom; where his neck, his eye and the two ends of the light on the blade are
q = os.path.join(TEX, 'face.json')
if not os.path.exists(os.path.join(TEX, 'face.png')):                                # (not drawn yet: a small empty one, bake_face.py makes the real one)
    Image.new('RGBA', (64, 32)).save(os.path.join(TEX, 'face.png'))
    if os.path.exists(q): os.remove(q)
F = json.load(open(q)) if os.path.exists(q) else dict(px=2, tall=30, neck=(20, 26), eye=(24, 18), blade=(26, 22, 62, 22))
out.append('    face = { %d, %d, px = %g, tall = %g, neck = { %g, %g }, eye = { %g, %g }, blade = { %g, %g, %g, %g } },' % (size('face') + (F['px'], F['tall']) + tuple(F['neck']) + tuple(F['eye']) + tuple(F['blade'])))
out.append('    ring = { %d, %d, wide = 428 },' % size('ring'))
out.append('    arc = { %d, %d, at = { 8, 256 }, px = 0.7154, head = 78 },' % size('arc'))
# the two cuts of SLASH: r = how many of its pixels the light is away from the middle of the curve (draw_ink.py)
q = os.path.join(TEX, 'ink.json')
if not os.path.exists(q): os.system('"%s" -I "%s" "%s"' % (sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'draw_ink.py'), TEX))
for k, v in json.load(open(q)).items(): out.append('    %s = { %d, %d, at = { %g, %g }, r = %g },' % ((k,) + tuple(v)))
# the blood: four moments of a fan (at = the wound, t = the moment; gore_pix = metres for a pixel, gore_fall = how it falls): draw_blood.py
q = os.path.join(TEX, 'gore.json')
if not os.path.exists(q): os.system('"%s" -I "%s" "%s"' % (sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'draw_blood.py'), TEX))
F = json.load(open(q))
for n in range(1, 5): out.append('    gore%d = { %d, %d, at = { %g, %g }, t = %g },' % ((n,) + tuple(F['gore%d' % n])))
out.append('    gore_pix = %g, gore_fall = %g,' % (F['pix'], F['fall']))
# his two still frames: at = the point on the floor under his hips, eye, neck = where they are from there (pixels of your pictures; neck also how far his head is bowed), stain = the
# four stains of blood (place, angle, how long and how high), veil = the three pieces of the cloth before his face: bake_frame.py
for k in ('run', 'hurt'):
    q = os.path.join(TEX, k + '.json')
    if not os.path.exists(q): Image.new('RGBA', (40, 40)).save(os.path.join(TEX, k + '.png')); json.dump(dict(w=40, h=40, at=[20, 38], px=.4167, eye=[40, 110], neck=[30, 100, 0], stain=[[0, 60, 0, 1, 1]] * 4, veil=[[40, 110, 0, 1, 1]] * 3), open(q, 'w'))
    F = json.load(open(q)); out.append('    %s = { %d, %d, at = { %g, %g }, px = %g, eye = { %g, %g }, neck = { %g, %g, %g }, stain = { %s }, veil = { %s } },' % ((k, F['w'], F['h']) + tuple(F['at']) + (F['px'],) + tuple(F['eye']) + tuple(F['neck']) + tuple(', '.join('{ %g, %g, %g, %g, %g }' % tuple(v) for v in F[w]) for w in ('stain', 'veil'))))
# the blood all over him as he lies on the ground (at = the point on the floor where he stood; px: as above): draw_fallen.py
q = os.path.join(TEX, 'gored.json')
if not os.path.exists(q): os.system('"%s" -I "%s" "%s"' % (sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'draw_fallen.py'), TEX))
F = json.load(open(q)); out.append('    gored = { %d, %d, at = { %g, %g }, px = %g },' % ((F['w'], F['h']) + tuple(F['at']) + (F['px'],)))
for k in COPIES: out.append('    %s = { %d, %d, at = { %g, %g }, px = %g },' % ((k,) + tuple(C[k])))
open(LUA, 'w').write('\n'.join(out) + '\n}\n')
print('\n'.join(out[1:]))
