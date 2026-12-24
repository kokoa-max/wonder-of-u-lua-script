import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('8b_second.lua', [
('''        local al = CONFIG.SWIRL * (1 - rise(g, 0.30, 1)) * min(1, Fi.now)
''', '''        local al = min(1, CONFIG.SWIRL * (1.45 - 0.45 * rise(a, 0.12, 0.40))) * (1 - rise(g, 0.30, 1)) * min(1, Fi.now)       -- (brightest while it opens, like a cut)
'''),
])
