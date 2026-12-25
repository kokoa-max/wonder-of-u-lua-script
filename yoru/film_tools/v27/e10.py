import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('8_moves.lua', [
('''lerp(-3.2 * min(1, z / 0.12), -1.15, clamp((z - 0.45) / 0.6, 0, 1))''', '''lerp(-3.0 * min(1, z / 0.08), -1.15, clamp((z - 0.12) / 0.25, 0, 1))'''),
('''        if z > 0.08 then local k = clamp((z - 0.08) / max(0.01, CONFIG.DIE_SOAK), 0, 1); soaked(k * (2 - k)) end
''', '''        if z > 0.45 then local k = clamp((z - 0.45) / max(0.01, CONFIG.DIE_SOAK), 0, 1); soaked(k * k * (3 - 2 * k)) end     -- (as soon as his coat has come down on him)
'''),
])
