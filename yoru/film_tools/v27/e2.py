import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('1_config.lua', [
('''    CUE_DOWN     = { "weight2", "hack", "thud", "tail" }, CUE_FADE = { "fade" }, CUE_BACK = { "back", "shing" },
''',
'''    CUE_DOWN     = { "weight", "rip", "crack", "spray", "heart2" },                      -- at 0 health: the last hit; he spits blood; he hits the ground; the sword falls out of his hand
    CUE_SPIT     = { "spray", "rip" }, CUE_FALL = { "weight2", "weight", "hack", "thud", "rip", "tail" }, CUE_CLACK = { "steel3", "click2" },
    CUE_BACK     = { "back", "shing" },
'''),
])
