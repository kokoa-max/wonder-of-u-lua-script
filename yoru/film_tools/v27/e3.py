import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('8_moves.lua', [
('''            D.v = (z < 0) and 5.5 * u * u or 0
''',
'''            D.v = (z < 0) and 5.5 * u * u or -3.2 * min(1, z / 0.12)                                  -- (then their own weight pulls them down on him and on the ground)
'''),
('''            D.jolt, D.v = 2.6, 0
''',
'''            D.jolt, D.v = 0.9, 0
'''),
('''        if z > 1.2 and not D.still then D.still = true end                                        -- (his clothes lie still)
''',
'''        if not w and z > 1.2 and Q.tw < 0.02 then D.still = true end                              -- (from now on nothing of him moves)
'''),
])
