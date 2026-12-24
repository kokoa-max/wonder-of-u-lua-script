import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep, S
rep('8_moves.lua', [
 ('''    -- further it opens (less than 0: it closes)
    local balls = 0
    function K.ball(x, y, r, life, C, al, grow)
''', '''    -- further it opens (less than 0: it closes); front: how strong the ones before him are (less than 1: he can still be seen in there)
    local balls = 0
    function K.ball(x, y, r, life, C, al, grow, front)
'''),
 ('''        local q = big((balls % 2 == 0) and "ball1" or "ball2", life)
''', '''        local before = balls % 2 == 1
        local q = big(before and "ball2" or "ball1", life)
'''),
 ('''(rand(0, 1) < 0.5) and -1 or 1, al or 1, grow or 0.07 end
''', '''(rand(0, 1) < 0.5) and -1 or 1, (al or 1) * (before and front or 1), grow or 0.07 end
'''),
])
rep('8c_second_moves.lua', [
 ('''lerp(1.5, C.SIT_NEAR + 0.7, much) * rand(0.86, 1.08), 0.13, C.SIT_COLOR)
''', '''lerp(1.5, C.SIT_NEAR + 0.7, much) * rand(0.86, 1.08), 0.13, C.SIT_COLOR, 1, nil, C.SIT_FRONT)
'''),
])
rep('1_config.lua', [
 ('''    SIT_COLOR       = { 0.80, 0.94, 1 },
''', '''    SIT_COLOR       = { 0.80, 0.94, 1 },
    SIT_FRONT       = 0.5,              -- ...and so strong are the ones in front of him (1 = he is hardly seen in there)
'''),
])
print('ok')
