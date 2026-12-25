import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('6_cloth.lua', [
('''    if S.fell then B.vx = B.vx + B.face * S.fell.v; pull = pull + B.face * (S.fell.jolt or 0); S.fell.jolt = nil end
''',
'''    if S.fell then B.wx = B.wx - B.face * S.fell.v; pull = pull + B.face * (S.fell.jolt or 0); S.fell.jolt = nil end
'''),
('''    B.felt = S.rush and S.rush.dir * S.rush.wind or B.vx                                         -- (what his sleeves feel of his way)
''',
'''    B.felt = S.rush and S.rush.dir * S.rush.wind or B.vx + (S.fell and B.face * S.fell.v * 0.6 or 0)       -- (what his sleeves feel of his way)
'''),
])
