import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('5_body.lua', [
('''        local I = two and CONFIG.P2.FLICKER or CONFIG.GLITCH_IDLE
''', '''        local I = two and CONFIG.P2.FLICKER or CONFIG.GLITCH_IDLE
        if type(I) ~= "table" then return end                   -- (a single number there: he never flickers by himself)
'''),
])
