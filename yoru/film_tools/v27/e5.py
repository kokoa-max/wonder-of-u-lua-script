import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('8_moves.lua', [
('''            D.v = (z < 0) and 5.5 * u * u or -3.2 * min(1, z / 0.12)                                  -- (then their own weight pulls them down on him and on the ground)
''',
'''            D.v = (z < 0) and 5.5 * u * u or lerp(-3.2 * min(1, z / 0.12), -0.6, clamp((z - 0.45) / 0.6, 0, 1))     -- (then his clothes come down on him by their own weight)
'''),
])
