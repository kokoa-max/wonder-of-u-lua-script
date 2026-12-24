import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('1_config.lua', [
('''    ARM_SWING       = { 5, 4 },         -- how far his arms swing
''', '''    ARM_SWING       = { 13, 10 },       -- how far his arms swing to the front and to the back (degrees)...
    ARM_FRONT       = { 2.4, 1.8 },     -- ...an arm that swings to the front bends a little more at the elbow (pixels shorter)...
    ARM_BLADE       = 0.45,             -- ...and the drawn sword goes along with so much of it (his wrist is loose)
'''),
('''    NIGHT_SIZE      = 5.6,              -- the darkness is this many times as big as its picture (10 metres)
''', '''    NIGHT_SIZE      = 5.6,              -- the darkness is this many times as big as its picture (10 metres). Looking from far away it grows until it fills the screen
'''),
])
rep('5_body.lua', [
('''    T.a1, T.r1 = ARM0[1] + back + s1 * k, ARM0[2] - bend
    T.a2, T.r2 = ARM0[1] + back * r - s1 * k, ARM0[2] - bend
''', '''    local front = lerp(CONFIG.ARM_FRONT[1], CONFIG.ARM_FRONT[2], r) * w
    T.a1, T.r1 = ARM0[1] + back + s1 * k, ARM0[2] - bend - front * max(0, s1)
    T.a2, T.r2 = ARM0[1] + back * r - s1 * k, ARM0[2] - bend - front * max(0, -s1)
'''),
('''        T.a1, T.r1 = R[1] + back * 0.5 + br * 0.5 + s1 * k * 0.7, R[2]
        T.b = R[3] + br * 0.9 + 2.5 * w * sin(2 * pi * (ph - 0.12))
''', '''        T.a1, T.r1 = R[1] + back * 0.5 + br * 0.5 + s1 * k * 0.8, R[2] - front * 0.6 * max(0, s1)
        T.b = R[3] + br * 0.9 + k * CONFIG.ARM_BLADE * sin(2 * pi * (ph - 0.33))
'''),
])
