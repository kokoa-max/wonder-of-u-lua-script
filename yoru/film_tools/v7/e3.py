import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('7_world.lua', [('function K.gore(x, y, size, ang)\n', 'function K.gore(x, y, size, ang, life)\n'), ('y + si * w * 0.34, ang, w, h, 0.42, c * 1.9,', 'y + si * w * 0.34, ang, w, h, life or 0.42, c * 1.9,')])
rep('8_moves.lua', [('            K.gore(x, y, lerp(0.9, 2.0, big), (d > 0) and rand(-15, 45) or rand(135, 195))\n', '            K.gore(x, y, lerp(0.9, 2.0, big), (d > 0) and rand(-15, 45) or rand(135, 195), 0.23)\n')])
