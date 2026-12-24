import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep, S
rep('8c_second_moves.lua', [
 ('''and rand(0.55, 0.80) or rand(0.92, 1.03)), 0.11) end
''', '''and rand(0.55, 0.80) or rand(0.92, 1.03)), 0.11, nil, 1, nil, C.LAST_FRONT) end
'''),
])
rep('1_config.lua', [
 ('''    LAST_BALL       = 0.05,             -- ...and so often there is a new ball of cuts
''', '''    LAST_BALL       = 0.05,             -- ...and so often there is a new ball of cuts
    LAST_FRONT      = 0.55,             -- so strong are the cuts of the ball that are in front of him (1 = he is hardly seen in there)
'''),
])
print('ok')
