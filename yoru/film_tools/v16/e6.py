import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep, S
# ================= 1. A HIT STOPS HIM
rep('1_config.lua', [
 ('''    HURT_LEAST      = 3,                -- a hit weaker than this does not show them
''', '''    HURT_LEAST      = 3,                -- a hit weaker than this does not show them
    HURT_STOP       = 0.38,             -- ...and his body stops on the spot for so long (seconds; 0 = he walks on). A dash or an attack is possible all the time
    HURT_STOP_AGAIN = 0.35,             -- under constant fire he can move for so long before he is stopped again
'''),
 ('''is himself again. He can always walk on, and an attack he has begun goes on.''', '''is himself again. Meanwhile his body stops where it is; an attack he has begun goes on.'''),
 ('''hand on the wound (HURT_FRAMES, HURT_1, HURT_2). You can walk on meanwhile, and his attacks go on.''', '''hand on the wound (HURT_FRAMES, HURT_1, HURT_2). His body stops on the spot meanwhile (HURT_STOP); DASH and attacks work all the time.'''),
])
rep('3_core.lua', [('lastHurtT = -99, painT = -99, painSide = 1,', 'lastHurtT = -99, painT = -99, stopT = -99, painSide = 1,')])
rep('8_moves.lua', [
 ('''        if dmg >= CONFIG.HURT_LEAST and S.hp > 0 then K.flinch(x) end
''', '''        if dmg >= CONFIG.HURT_LEAST and S.hp > 0 then
            K.flinch(x)
            -- (his body stops; under constant fire he can take a step between two stops)
            if S.t - S.stopT > CONFIG.HURT_STOP + CONFIG.HURT_STOP_AGAIN then S.stopT = S.t end
        end
'''),
 ('''    if A and A.drive and not S.down then want = A.drive end
    if not rushCheck() then K.walkerDrive(want) end
''', '''    if A and A.drive and not S.down then want = A.drive end
    -- A HIT THAT HURTS STOPS HIM on the spot: he does not walk on, and nothing pushes him along (what he is doing with his sword goes on, and he can dash away)
    local stopped = S.t - S.stopT < CONFIG.HURT_STOP and not S.down and not (A and A.kind ~= "sheathe")
    if stopped then want = 0 end
    if not rushCheck() then
        if stopped then if abs(Wk.vx) > 0.03 then setVel(Wk.e, 0, Wk.vy); Wk.vx = 0 end
        else K.walkerDrive(want) end
    end
'''),
 # (nothing gets through the ball of cuts to him)
 ('''        if S.act and S.act.kind == "white" and S.act.phase == "near" then return end        -- (nothing can stop the white cut any more)
''', '''        if S.act and (S.act.kind == "last" or S.act.kind == "white" and S.act.phase == "near") then return end        -- (nothing can stop the white cut any more, and nothing gets through his last attack)
'''),
 ('''    if A and A.kind == "white" then K.whiteOff(A) end
''', '''    if A and A.kind == "white" then K.whiteOff(A) end
    if A and A.kind == "last" then K.lastOff(A) end
'''),
 ('''    if more > 0 and k ~= "wake" and k ~= "sit" and k ~= "rampage" and k ~= "white" then
''', '''    if more > 0 and k ~= "wake" and k ~= "sit" and k ~= "rampage" and k ~= "white" and k ~= "last" then
'''),
 ('''    elseif k == "white" then K.whiteStep(A)
''', '''    elseif k == "white" then K.whiteStep(A)
    elseif k == "last" then K.lastStep(A)
'''),
 # the thin white cut in any direction
 ('''    function K.white(x, y, len, thick, hold, after)
''', '''    function K.white(x, y, len, thick, hold, after, ang)
'''),
 ('''        if q then q.x, q.y, q.len, q.thick, q.hold, q.flip = x, y, len, thick, hold, S.face end
''', '''        if q then q.x, q.y, q.len, q.thick, q.hold, q.flip, q.ang = x, y, len, thick, hold, S.face, ang or 0 end
'''),
 ('''        sprMove(q.c, q.x, q.y, 0)
    end
    -- A WHOLE BALL OF CUTS''', '''        sprMove(q.c, q.x, q.y, q.ang)
    end
    -- A WHOLE BALL OF CUTS'''),
])
rep('5_body.lua', [
 ('''        if A.kind == "sit" or A.kind == "white" or A.kind == "wake" then return end
''', '''        if A.kind == "sit" or A.kind == "white" or A.kind == "wake" or A.kind == "last" then return end
'''),
 ('''    -- walking he only flinches from the hips up: his legs go on
    local still = S.air and 0 or 1 - S.walk.w
''', '''    -- (his body stops, so his legs stop with it; should he walk on all the same, he only flinches from the hips up)
    local still = S.air and 0 or (S.t - S.stopT < CONFIG.HURT_STOP) and 1 or 1 - S.walk.w
'''),
])
rep('9_main.lua', [('''        if S.act and S.act.kind == "white" then pcall(K.endAct) end       -- (what he has made black gets its colours back)
''', '''        if S.act and (S.act.kind == "white" or S.act.kind == "last") then pcall(K.endAct) end       -- (what he has made black gets its colours back)
''')])
# ================= 2. AIR CUTS close round him, and many more of them
rep('1_config.lua', [
 ('''    SIT_FAR         = 13,               -- they cut whoever is so near (metres, on both sides)
''', '''    SIT_FAR         = 13,               -- the cuts that fly on and the last one reach so far (metres, on both sides)...
    SIT_NEAR        = 2.6,              -- ...all the others are a storm right round him: so far from him (metres)
'''),
 ('''    SIT_CUTS        = 64,               -- so many single cuts, each by an afterimage of its own...
''', '''    SIT_CUTS        = 160,              -- so many single cuts, each by an afterimage of its own...
'''),
 ('''    SIT_SIZE        = { 1.0, 1.7 },     -- how big these cuts are, in the beginning and at the end (1 = as big as those of his own sword)
    SIT_DAMAGE      = 13,               -- each
''', '''    SIT_BALL        = { 0.10, 0.055 },  -- ...and whole balls of cuts round him, one so often (seconds; in the beginning and at the end), in this colour
    SIT_COLOR       = { 0.66, 0.90, 1 },
    SIT_SIZE        = { 0.9, 1.35 },    -- how big the single cuts are, in the beginning and at the end (1 = as big as those of his own sword)
    SIT_DAMAGE      = 11,               -- each
'''),
])
rep('8c_second_moves.lua', [
 ('''--     again he jumps aside as a torn picture. HIS AFTERIMAGES DO ALL THE WORK: one after the other, quicker and quicker, an afterimage is there, beside somebody, behind somebody, above
--     somebody, for one single cut of its own, and is gone again. Some of these cuts fly on over the ground. Then silence, and then a whole row of afterimages on both sides cuts
--     at once, from him outwards, and everybody is thrown away
''', '''--     again he jumps aside as a torn picture. HIS AFTERIMAGES DO ALL THE WORK: one after the other, quicker and quicker, an afterimage is there, right beside him, behind him, above him,
--     for one single cut of its own, and is gone again; whole balls of cuts flash up round him; whoever is near is cut where he stands. Some of these cuts fly on over the ground and
--     reach those who are further away. Then silence, and then a row of afterimages on both sides cuts at once, from him outwards, and everybody is thrown away
'''),
 ('''    -- how an afterimage cuts'''.replace('how an afterimage cuts', 'HOW AN AFTERIMAGE CUTS, eight ways in turns'), '''    -- HOW AN AFTERIMAGE CUTS, eight ways in turns'''),
])
p = S + '8c_second_moves.lua'; s = open(p, encoding='utf-8').read()
a = s.index('    -- ONE CUT, by an afterimage of its own\n    local function cutOne(A)'); b = s.index('    -- the last one: the next two of the row, one on each side\n')
new = '''    -- ONE CUT, by an afterimage of its own. They are all right round him; every second one goes to somebody who is near (or, now and then, to somebody further away)
    local function cutOne(A)
        A.i = A.i + 1
        local C, n, x, y = CONFIG, A.i, S.A.x, S.A.y
        local much = n / C.SIT_CUTS
        local D = HOW[(n - 1) % seqLen(HOW) + 1]
        local s, near = lerp(C.SIT_SIZE[1], C.SIT_SIZE[2], much), C.SIT_NEAR
        if n % 10 == 1 then look() end
        local R = nil
        if n % 2 == 0 and D[2] ~= "fly" then
            for _ = 1, IN.n do
                A.who = (A.who or 0) % IN.n + 1
                local q = IN[A.who]
                if q and q.x and not q.gone and (abs(q.x - x) < near + 2.2 or n % 6 == 0) then R = q; break end
            end
        end
        local cx, cy, px, py, f
        if R then
            px, py = R.x + rand(-0.12, 0.12), R.y + rand(-0.15, 0.25)
            -- from which side? In turns; but never so that the afterimage would stand in him
            f = (floor(n / 4) % 2 == 0) and 1 or -1
            if abs(px - f * D.off - x) < 0.6 then f = -f end
            cx, cy = px - f * D.off, y + D.up
        else
            -- nobody: it cuts the air beside him, now on this side, now on that side, some of them turned towards him
            A.side = -(A.side or 1)
            f = (n % 3 == 0 and D[2] ~= "fly") and -A.side or A.side
            cx, cy = x + A.side * lerp(0.55, near, rand(0, 1) ^ 1.3), y + ((D.up > 0) and D.up or (n % 5 == 0) and rand(0.3, 1.1) or 0)
            px, py = cx + f * D.off * 0.6, y + rand(0.35, 2.3)
        end
        K.copyAt(D[1], cx, cy, f, 0.17, C.COPY_ALPHA, D.up * 15, f * 6, -D.up * 4)
        local ang = D.ang + rand(-14, 14)
        if D[2] == "arc" then K.shine(cx - f * 0.1, cy + 1.36, f, D[3], D[4], 0.03, 0.15, s, 1, 0, 0.02)
        elseif D[2] == "line" then K.cutLine(px, py + 0.1, ang * f, 4.4 * s, 0.19)
        elseif D[2] == "beam" then K.beam(px - f * 2.6 * s, px + f * 2.6 * s, py + rand(-0.1, 0.25), 0.50 * s, 0.04, 0.12)
        elseif D[2] == "ring" then local O = RINGS[floor(n / 8) % seqLen(RINGS) + 1]; K.ring(R and px or x + rand(-0.3, 0.3), R and py + 0.1 or y + rand(0.7, 1.4), 4.0 * s, O[1], O[2] * f, f, 0.04, 0.16, O[1] < 0.3)
        else
            K.shine(cx, y + 0.95, f, D[3], D[4], 0.02, C.SIT_FAR / C.SIT_SPEED, 0.95 * s, 1, 0.01, 0.04, 0, f * C.SIT_SPEED)
            local w = WAVES[floor(n / 8) % seqLen(WAVES) + 1]
            w.on, w.x, w.x0, w.d, w.dir, w.id = true, cx, x, 0, f, n
        end
        if R then
            K.hold(R, 1.2)                                  -- (it cannot get out of the way, and it does not fall)
            K.cutLiving(R, px, py, f, C.SIT_DAMAGE, (f > 0) and ang or 180 - ang, nil, false, true)
            A.hit = true
            if S.t > (A.biteT or 0) then A.biteT = S.t + 0.07; playCues(C.CUE_BITE) end
        end
        if n % 17 == 3 then
            local objs, no = objsIn(x, y + 0.8, C.SIT_FAR, 1.0, 5)
            for i = 1, no do K.cutThing(objs[i], (objs[i].x >= x) and 1 or -1, C.SIT_DAMAGE * 2, C.SLASH_PUSH[1]) end
        end
        if n % 12 == 5 then K.shardsAt(x, y + 1.2, 3.4 * s, 0.34) elseif n % 9 == 4 then K.smoke(cx, y + 0.42, 2.8, 0.6, f * 5) end
        -- (more cuts than ears can tell apart: a sound every 0.05 seconds)
        if S.t > (A.sndT or 0) then
            A.sndT, A.snd = S.t + 0.05, (A.snd or 0) + 1
            playCues((A.snd % 2 == 0) and C.CUE_CUT1 or C.CUE_CUT2, 0.85)
            if A.snd % 3 == 0 then playCues(C.CUE_ECHO, 0.8) end
        end
        K.kick(f * 0.05, sin(ang * D2R) * 0.05); K.shake(0.02 + 0.05 * much, 0.09)
    end
    -- A WHOLE BALL OF CUTS round him, bigger and bigger (its pictures: see K.ball)
    local function ballStep(A)
        if S.t < (A.ballT or 0) then return end
        local C, much = CONFIG, A.i / CONFIG.SIT_CUTS
        A.ballT = S.t + lerp(C.SIT_BALL[1], C.SIT_BALL[2], much)
        K.ball(S.A.x + rand(-0.2, 0.2), S.A.y + 0.95 + rand(-0.1, 0.2), lerp(1.5, C.SIT_NEAR + 0.7, much) * rand(0.86, 1.08), 0.13, C.SIT_COLOR)
    end
'''
s = s[:a] + new + s[b:]
for u, v in ((''' { { 1.5, "c_dash", "arc" }, { 4.0, "c_cutA", "line" }, { 6.6, "c_cutB", "arc" }, { 9.4, "c_run", "beam" } }''', ''' { { 1.2, "c_dash", "arc" }, { 2.6, "c_cutA", "line" }, { 4.0, "c_cutB", "arc" }, { 5.6, "c_run", "beam" } }'''),
             ('''            flicker(A, 0.3 + 0.7 * A.i / N)
            if A.i < N then
''', '''            flicker(A, 0.3 + 0.7 * A.i / N)
            if A.i < N then
                ballStep(A)
'''),
             ('''            K.night(1, 1.0); K.flash(1); K.fire(1.2, 1.0)
            K.ring(x, y + 0.16, far * 2.1''', '''            K.night(1, 1.0); K.flash(1); K.fire(1.2, 1.0)
            K.ball(x, y + 0.95, 4.2, 0.42, CONFIG.SIT_COLOR); K.ball(x, y + 0.95, 5.2, 0.55, CONFIG.SIT_COLOR)
            K.ring(x, y + 0.16, far * 2.1''')):
    assert s.count(u) == 1, (s.count(u), u[:90]); s = s.replace(u, v)
open(p, 'w', encoding='utf-8').write(s)
print('ok')
