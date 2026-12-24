import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep, S
rep('8_moves.lua', [
 ('''    -- mirrored another way. It is there at once and goes out within `life` seconds while it opens a little further. C: its colour (nil = white, as drawn)
    local balls = 0
    function K.ball(x, y, r, life, C)
''', '''    -- mirrored another way. It is there at once and goes out within `life` seconds while it opens a little further. C: its colour (nil = white, as drawn); al: how strong; grow: how much
    -- further it opens (less than 0: it closes)
    local balls = 0
    function K.ball(x, y, r, life, C, al, grow)
'''),
 ('''        if q then q.x, q.y, q.r, q.C, q.a, q.flip = x, y, r / (238 * TEXEL), C or PLAIN, rand(0, 360), (rand(0, 1) < 0.5) and -1 or 1 end
''', '''        if q then q.x, q.y, q.r, q.C, q.a, q.flip, q.al, q.grow = x, y, r / (238 * TEXEL), C or PLAIN, rand(0, 360), (rand(0, 1) < 0.5) and -1 or 1, al or 1, grow or 0.07 end
'''),
 ('''        local s, C = q.r * (0.97 + 0.07 * k), S.negative or q.C
        sprColor(q.c, C[1], C[2], C[3], 1 - k * k)
''', '''        local s, C = q.r * (1 + q.grow * (k - 0.5)), S.negative or q.C
        sprColor(q.c, C[1], C[2], C[3], q.al * (1 - k * k))
'''),
])
rep('8c_second_moves.lua', [
 ('''    -- ONE CUT OF HIS OWN: he is in the next pose at once, the crescent goes from where the blade was to where it is now, and one long cut goes right through the ball
''', '''    -- ONE CUT OF HIS OWN: he is in the next pose at once, afterimages of him are beside him, and one long thin cut goes right through the ball and far beyond it. Everything here is white
'''),
 ('''        local O, O1 = V.POSE[(n - 1) % N + 1], V.POSE[(n - 2) % N + 1]
        A.pose = O
        K.shine(nil, nil, f, O1[5], O[5], 0.02, 0.15, rand(1.3, 0.34 * r + 0.6), 1)
''', '''        A.pose = V.POSE[(n - 1) % N + 1]
'''),
 ('''        K.cutLine(x + rand(-0.45, 0.45) * r, y + 1 + rand(-0.05, 0.55) * r, rand(-85, 85), rand(1.1, 1.7) * r, 0.17, 0, 0.45, WHITE)
        if n % 3 == 1 then K.ring(x + rand(-0.4, 0.4), y + 1.1, r * rand(1.2, 1.9), rand(0.16, 0.75), rand(-70, 70), f, 0.04, 0.16, false) end
        if n % 4 == 2 then K.white(x + rand(-1, 1), y + rand(0.8, 3), 40, 0.05, 0.05, 0.12, rand(-60, 60)) end
        if n % 7 == 3 then K.shardsAt(x, y + 1.4, r * 1.2, 0.4) end
        if n % 6 == 4 then K.smoke(''', '''        if n % 2 == 0 then K.white(x + rand(-0.4, 0.4) * r, y + 1 + rand(-0.02, 0.5) * r, rand(3.0, 5.5) * r, 0.03 + 0.008 * r, 0.05, 0.10, rand(-75, 75))
        else K.cutLine(x + rand(-0.45, 0.45) * r, y + 1 + rand(-0.05, 0.55) * r, rand(-85, 85), rand(1.1, 1.7) * r, 0.15, 0, 0.35, WHITE) end
        if n % 6 == 4 then K.smoke('''),
 ('''            if S.t >= (A.ballT or 0) then A.ballT = S.t + C.LAST_BALL; K.ball(x, y + 1, A.r * rand(0.90, 1.03), 0.11) end
''', '''            if S.t >= (A.ballT or 0) then A.ballT, A.ball = S.t + C.LAST_BALL, (A.ball or 0) + 1; K.ball(x, y + 1, A.r * ((A.ball % 4 == 1) and rand(0.55, 0.80) or rand(0.92, 1.03)), 0.11) end
'''),
 ('''            -- HE GATHERS HIMSELF: low, the sword far behind him; a thin ring runs out to where the ball will reach
''', '''            -- HE GATHERS HIMSELF: low, the sword far behind him; pale balls of cuts, as big as his will be, close round him
'''),
 ('''            if not A.ring then A.ring = true; K.ring(x, y + 1, size * 2, 1, 0, A.dir, C.LAST_RISE * 0.8, 0.25, false, 0, 0.25) end
''', '''            if q > (A.inT or 0.05) and q < C.LAST_RISE - 0.12 then
                A.inT = q + 0.075
                local z = q / C.LAST_RISE
                K.ball(x, y + 1, size * (1 - z) ^ 1.3 + 1.0, 0.16, nil, 0.16 + 0.36 * z, -0.45)
            end
'''),
 ('''            K.ball(x, y + 1, size * 1.04, 0.62); K.ball(x, y + 1, size * 1.10, 0.80)
            K.white(x, y + 1.1, max(46, (A.zz or 6) * 5), 0.14, 0.24, 0.34)
            K.ring(x, y + 0.9, size * 2.2, 0.20, 0, A.dir, 0.10, 0.45, false, 0, 0.3); K.ring(x, y + 1, size * 2, 1, 0, A.dir, 0.14, 0.50, false, 0, 0.12)
            K.shardsAt(x, y + 1.5, size * 1.7, 1.1)
''', '''            K.ball(x, y + 1, size * 1.05, 0.70, nil, 1, 0.10); K.ball(x, y + 1, size * 1.10, 0.90, nil, 1, 0.14)
            K.white(x, y + 1.1, max(46, (A.zz or 6) * 5), 0.14, 0.24, 0.34)
            K.smoke(x + 3.5, y + 0.7, 7, 1.3, 9, WHITE, 0.6); K.smoke(x - 3.5, y + 0.7, 7, 1.3, -9, WHITE, 0.6)
'''),
])
print('ok')
