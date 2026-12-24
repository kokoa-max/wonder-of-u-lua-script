import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep, S
rep('8c_second_moves.lua', [
 ('''K.ball(x, y + 1, size * 1.05, 0.70, nil, 1, 0.10); K.ball(x, y + 1, size * 1.10, 0.90, nil, 1, 0.14)
''', '''K.ball(x, y + 1, size * 1.05, 0.46, nil, 1, 0.10); K.ball(x, y + 1, size * 1.10, 0.54, nil, 1, 0.14)      -- (gone before the camera is back)
'''),
])
p = '/tmp/claude-0/s/411227670288/scratchpad/yoru/film_sim.py'; s = open(p).read(); a = '[crate_at(x) for x in (5.3, 5.9, -4.4)]'
assert s.count(a) == 1; open(p, 'w').write(s.replace(a, '[crate_at(x) for x in (1.7, 3.5, 5.3, -1.9, -4.4)]'))
print('ok')
