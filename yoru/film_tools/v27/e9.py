import sys, json; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
F = json.load(open('/home/user/yoru/textures/gored.json'))
line = '    gored = { %d, %d, at = { %g, %g }, px = %g },\n' % ((F['w'], F['h']) + tuple(F['at']) + (F['px'],))
s = open('/home/user/yoru/src/2_effects.lua').read()
if 'gored =' not in s: rep('2_effects.lua', [('    c_dash = {', line + '    c_dash = {')])
