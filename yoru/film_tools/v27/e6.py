import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('8_moves.lua', [
('''lerp(-3.2 * min(1, z / 0.12), -0.6, clamp((z - 0.45) / 0.6, 0, 1))''', '''lerp(-3.2 * min(1, z / 0.12), -1.15, clamp((z - 0.45) / 0.6, 0, 1))'''),
('''            if S.bare or S.fell then                                                                 -- ...and he stands there, as he was at the start, with the cloth before his face
                S.fell, S.lost, S.freshCloth = nil, nil, true
''',
'''            if S.bare or S.fell then                                                                 -- ...and he stands there, as he was at the start, with the cloth before his face
                S.fell, S.lost, S.freshCloth = nil, nil, true
                K.headUp(false)
'''),
('''        if u > 0 or z >= 0 then
            S.fell = D
''',
'''        if u > 0 or z >= 0 then
            if not S.fell then K.headUp(S.bare) end                                                  -- (his head lies on his sleeve, not under it)
            S.fell = D
'''),
])
rep('5_body.lua', [
('''-- the sword is taken in his hand, or it is back in the scabbard''',
'''-- as he lies there his head is drawn in front of his near arm
function K.headUp(on)
    local c = PIECE.head2.c
    if c and (c.up or false) ~= (on or false) then c.up = on or false; call(c.e, "setSortingLayer", "Default", on and CONFIG.HEAD_FRONT or c.ord) end
end
-- the sword is taken in his hand, or it is back in the scabbard'''),
])
rep('1_config.lua', [
('''    FIST_FRONT      = 8722, ''', '''    HEAD_FRONT      = 8907,             -- lying on the ground his head is drawn in front of his near arm
    FIST_FRONT      = 8722, '''),
])
