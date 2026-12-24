import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
s = open('/home/user/yoru/src/1_config.lua').read(); i = s.index('    HURT_RED        = '); print(s[i:i + 260])
line = s[i:s.index('\n', i) + 1]
rep('1_config.lua', [(line, line + '''
    -- BEING HURT: two frames, one after the other, whenever he really loses health. In the first the hit throws him back, his head and his arms fly up; in the
    -- second he doubles over with a hand on the wound. Then he is himself again. He can always walk on, and an attack he has begun goes on.
    HURT_FRAMES     = { 0.13, 0.25 },   -- so long he is held in the first and in the second one (seconds; { 0, 0 } = without them)
    HURT_LEAST      = 3,                -- a hit weaker than this does not show them
    HURT_IN_MOVE    = 0.45,             -- in the middle of an attack only his body and his head jerk, this strongly (0 = not at all)
    -- his body (+ = leaning forward), how much lower he is, his hips, his head (+ = bowed), near arm and far arm (angle, how far the hand is from the
    -- shoulder), near foot and far foot (place, + = toes up). sword = his arms and the blade when he has the sword in his hand
    HURT_1          = { lean = -20, drop = 9, hx = -6, head = -17, a1 = 66, r1 = 61, a2 = 44, r2 = 60, f1x = 38, f1p = 17, f2x = -30, f2p = 0,
                        sword = { a1 = -48, r1 = 65, b = -86, a2 = 64, r2 = 60 } },
    HURT_2          = { lean = 29, drop = 21, hx = -9, head = 17, a1 = 25, r1 = 33, a2 = -16, r2 = 64, f1x = 27, f1p = 0, f2x = -46, f2p = -10,
                        sword = { a1 = 8, r1 = 66, b = 38, a2 = 27, r2 = 34 } },
''')])
rep('3_core.lua', [('hurtT = -99, lastHurtT = -99, hitFrom = 0,', 'hurtT = -99, lastHurtT = -99, painT = -99, painSide = 1, hitFrom = 0,')])
rep('5_body.lua', [('-- his near hand on the handle of the sword in the scabbard (k = how far it is there, 0..1)\nfunction K.handToHilt(k)\n', '''-- BEING HURT: two frames, held like the frames of an animation (HURT_1, HURT_2). He is in each of them at once and goes back to himself softly
function K.flinch(x)                                    -- x = where the hit came from (nil: he looks where the nearest living is)
    if S.t - S.painT < CONFIG.HURT_FRAMES[1] then return end                 -- (many bullets at once are one hit)
    if not x then local R = K.findTarget(30, true); x = R and R.x end
    S.painT = S.t
    S.painSide = (x and (x - S.A.x) * S.face < -0.2) and -1 or 1
end
function K.hurtPose()
    local F, q = CONFIG.HURT_FRAMES, S.t - S.painT
    if q < 0 or q >= F[1] + F[2] or S.down or S.hidden then return end
    local two = q >= F[1]
    local H = two and CONFIG.HURT_2 or CONFIG.HURT_1
    local side = (not two and S.painSide < 0) and -1 or 1                    -- (hit from behind it throws him forward)
    local A = S.act
    if A then
        if A.kind == "sit" or A.kind == "white" or A.kind == "wake" then return end
        local k = CONFIG.HURT_IN_MOVE
        T.lean, T.head, T.quick = T.lean + H.lean * side * k, T.head + H.head * k, max(T.quick or 1, 4)
        return
    end
    -- walking he only flinches from the hips up: his legs go on
    local still = S.air and 0 or 1 - S.walk.w
    local W = S.sword and H.sword or H
    T.quick = 9
    T.lean, T.head, T.hx = H.lean * side, H.head, H.hx * side * still
    T.drop = T.drop + H.drop * still
    T.a1, T.r1, T.a2, T.r2 = W.a1 * side, W.r1, W.a2 * side, W.r2
    T.gs = 0
    if S.sword then T.b, T.gk = W.b * side, 1 else T.gk = 0 end
    if not S.air then
        T.st = still
        T.f1x, T.f1y, T.f1p, T.f2x, T.f2y, T.f2p = H.f1x, 0, H.f1p, H.f2x, 0, H.f2p
    end
end
-- his near hand on the handle of the sword in the scabbard (k = how far it is there, 0..1)
function K.handToHilt(k)
''')])
rep('9_main.lua', [('    run("action", K.actStep)\n', '    run("action", K.actStep)\n    run("hurt", K.hurtPose)\n')])
rep('8_moves.lua', [('    function K.hurtSelf(dmg, i)\n', '    function K.hurtSelf(dmg, i, x)                          -- (x = where it came from, when he knows)\n'),
                    ('        S.hurtT, S.lastHurtT = S.t, S.t\n', '        S.hurtT, S.lastHurtT = S.t, S.t\n        if dmg >= CONFIG.HURT_LEAST and S.hp > 0 then K.flinch(x) end\n')])
rep('7_world.lua', [('        K.hurtSelf(more, i)\n    end\n    function K.blowStep()\n', '        K.hurtSelf(more, i, (getPos(e)))\n    end\n    function K.blowStep()\n')])
