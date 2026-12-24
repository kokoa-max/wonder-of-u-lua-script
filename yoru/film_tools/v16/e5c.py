import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
# ---- 1. THE GOLDEN AURA BURNS
rep('8b_second.lua', [
 ('''-- 34. THE GOLDEN LIGHT that flows up behind him, the red light his eye leaves behind, the blood on his clothes
''', '''-- 34. THE GOLDEN FIRE that burns behind him, the red light his eye leaves behind, the blood on his clothes
'''),
 ('''    -- picture number m (0..13; from 7 on they are mirrored), e =''', '''    -- picture number m (0..11; from 6 on they are mirrored), e ='''),
 ('''        -- how far it has flowed
''', '''        -- how far it has burnt upwards
'''),
])
rep('/home/user/yoru/tools/draw_effects.py', [("'flow6', 'flow7', ", "'flow6', "), ("'wcut", "'wcut")][:1])
# ---- 2. THE DARK PICTURE fills the screen, however far out you look; the ground picture (it never could be seen in the game) is gone
rep('8_moves.lua', [
 ('''    -- (col: "black" or "white" instead of dark blue: v is exactly how much of it, and the ground is black then; it comes in inT seconds, and goes in outT)
    local Nt = { v = 0, a = 0, till = -9, c = nil, f = 0, ft = -9, up = 0.16, down = 0.34 }
''', '''    -- (col: "black" or "white" instead of dark blue: v is exactly how much of it; it comes in inT seconds, and goes in outT)
    local Nt = { v = 0, a = 0, till = -9, c = nil, f = 0, ft = -9, up = 0.16, down = 0.34, z = 1, lookT = -9 }
'''),
 ('''            if Nt.c then give(Nt.c); Nt.c = nil end
            if Nt.g then give(Nt.g); Nt.g = nil end
            Nt.a = 0
''', '''            if Nt.c then give(Nt.c); Nt.c = nil end
            Nt.a = 0
'''),
 ('''        local c, z = Nt.c, CONFIG.NIGHT_SIZE
        sprScale(c, z, z)
        if not c.vis or abs(S.A.x - (c.px or 0)) > 1.5 or abs(S.A.y + 2.5 - (c.py or 0)) > 1.5 then sprMove(c, S.A.x, S.A.y + 2.5, 0) end
''', '''        -- it lies in the middle of what your camera shows, and it grows until it fills the screen, however far out you look (a few times a second it asks; the picture is solid 3.13 metres to
        -- each side and 1.56 up and down, times its size). Without a camera it lies round him
        local c = Nt.c
        if not c.vis or S.t >= Nt.lookT or S.t < Nt.lookT - 1 then
            Nt.lookT = S.t + ((S.cam and S.cam.on) and 0.03 or 0.12)
            local x, y, h = K.camSee()
            if not c.vis then Nt.z = CONFIG.NIGHT_SIZE end
            if x then Nt.z = max(Nt.z, (2.4 * h + 3) / 3.13, (h + 2) / 1.56) else x, y = S.A.x, S.A.y + 2.5 end
            sprScale(c, Nt.z, Nt.z)
            if not c.vis or abs(x - (c.px or 0)) > 1.2 or abs(y - (c.py or 0)) > 1.0 then sprMove(c, x, y, 0) end
        end
'''),
 ('''        sprShow(c)
        -- (THE GROUND is drawn in front of all his pictures. In the black and in the white world a black picture lies over it; it is taken to the front layer once)
        local g = Nt.g
        if not Nt.col then if g then give(g); Nt.g = nil end; return end
        if not g then
            g = take("floor"); Nt.g = g
            if not g then return end
            if not g.front then g.front = true; call(g.e, "setSortingLayer", CONFIG.FRONT_LAYER, g.ord) end
        end
        local E = EFFECT.floor
        sprScale(g, 60 / (E[1] * TEXEL), 14 / (E[2] * TEXEL))
        sprMove(g, S.A.x, S.A.y - 6.985, 0)
        sprColor(g, 0, 0, 0, Nt.a)
        sprShow(g)
    end
''', '''        sprShow(c)
    end
'''),
 # ---- 3. A WHOLE BALL OF CUTS
 ('''    function K.shardsAt(x, y, size, life, wait)
''', '''    -- A WHOLE BALL OF CUTS round (x, y), r metres in every direction: the two pictures of tools/draw_balls.py in turns, one behind him, one before him, and every time turned and
    -- mirrored another way. It is there at once and goes out within `life` seconds while it opens a little further. C: its colour (nil = white, as drawn)
    local balls = 0
    function K.ball(x, y, r, life, C)
        if not (fin(x) and fin(y) and fin(r)) then return end
        balls = balls + 1
        local q = big((balls % 2 == 0) and "ball1" or "ball2", life)
        if q then q.x, q.y, q.r, q.C, q.a, q.flip = x, y, r / (238 * TEXEL), C or PLAIN, rand(0, 360), (rand(0, 1) < 0.5) and -1 or 1 end
    end
    function STEP.ball1(q, age)
        local k = age / q.life
        local s, C = q.r * (0.97 + 0.07 * k), q.C
        sprColor(q.c, C[1], C[2], C[3], 1 - k * k)
        sprScale(q.c, s * q.flip, s)
        sprMove(q.c, q.x, q.y, q.a + 5 * k * q.flip)
    end
    STEP.ball2 = STEP.ball1
    function K.shardsAt(x, y, size, life, wait)
'''),
 # everything he cuts is white and stays white for a while (his last attack)
 ('''    local function light(c, age, al)
        if age >= LIGHT or (S.stop or 0) > 0 then return true end
''', '''    local function light(c, age, al)
        if age >= LIGHT or (S.stop or 0) > 0 or S.allWhite then return true end
'''),
 ('''    local function cold(k)
        if k <= 0 then return 1, 1, 1 end
''', '''    local function cold(k)
        if k <= 0 or S.allWhite then return 1, 1, 1 end     -- (his last attack: every cut stays white)
'''),
])
print('ok')
