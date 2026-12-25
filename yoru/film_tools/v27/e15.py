import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('8_moves.lua', [
('''            fan(x, y, 0.62 - 0.10 * Q.cough, 22); K.bleed(x, y, 1, f, 0.3, 0.07)
''', '''            fan(x + f * 0.05, y + 0.04, 1.02 - 0.14 * Q.cough, 52); fan(x + f * 0.05, y + 0.02, 0.70 - 0.10 * Q.cough, 24, 0.05); K.bleed(x, y, 1, f, 1.3, 0.09)
'''),
])
