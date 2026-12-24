import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep, S
rep('1_config.lua', [
 ('''    WHITE_COOLDOWN  = 5,
''', '''    WHITE_COOLDOWN  = 5,
    -- THE LAST ATTACK: he has done LAST_AFTER white cuts, and he does not stop there. By himself he goes on: he stands in one place, and a great ball of white cuts goes through everything round him
    LAST_AFTER      = 3,                -- after so many white cuts (0 = never)
    LAST_SIZE       = 8,                -- the ball reaches so far from him (metres, in every direction)
    LAST_RISE       = 0.50,             -- he gathers himself, the ball opens
    LAST_TIME       = 3.4,              -- so long he cuts (seconds)
    LAST_BEAT       = 0.07,             -- he himself is in the next cut so often...
    LAST_BALL       = 0.05,             -- ...and so often there is a new ball of cuts
    LAST_DAMAGE     = 45,               -- each cut that hits a living; a moment later it is gone (WHITE_DELETE, WHITE_THINGS, WHITE_SPARE and WHITE_NEVER count here, too)
    LAST_HUSH       = 0.38,             -- then silence, and at last the whole ball at once
    LAST_BACK       = 0.60,             -- light, colours and camera come back
    LAST_DARK       = 0.90,             -- how dark the world is meanwhile (0..1)
    LAST_ZOOM       = 0.72,             -- so far out the camera goes: half the height of the picture, as a part of LAST_SIZE (WHITE_CAMERA = false: it stays where it is)
'''),
 ('''    CUE_WHITE    = {''', '''    CUE_LASTCUT  = { "tear", "swish2", "white2", "edge" }, CUE_LASTEND = { "slam", "huge", "huge", "huge2", "white", "white2", "roar", "tail" },
    CUE_WHITE    = {'''),
])
rep('8c_second_moves.lua', [
 # how far something is away: along the cut, or in the ball from its middle
 ('''        V[V.n] = { rid = rid, R = R, parts = parts, x = x, y = y, d = abs(x - V.x), hidden = hidden, look = {}, k = 0 }
''', '''        V[V.n] = { rid = rid, R = R, parts = parts, x = x, y = y, d = V.ball and sqrt((x - V.x) ^ 2 + (y - V.y) ^ 2) or abs(x - V.x), hidden = hidden, look = {}, k = 0 }
'''),
 ('''    -- all of them are made black, a few parts in each picture (nobody sees it: the screen is black), and are taken to the front of it. When the screen turns white they are what is seen
''', '''    -- all of them are made black, a few parts in each picture (nobody sees it: the screen is black), and are taken to the front of it. When the screen turns white they are what is seen
    -- (in his last attack they keep their colours: they stand in the light of the cuts)
'''),
 ('''                w[j + 3], w[j + 4], w[j + 5], w[j + 6] = call(p, "getColor")
                if fin(w[j + 3]) then call''', '''                if not V.ball then w[j + 3], w[j + 4], w[j + 5], w[j + 6] = call(p, "getColor") end
                if fin(w[j + 3]) then call'''),
 # the white line is as long as the screen, however far out you look
 ('''C.WHITE_LINE[1], C.WHITE_LINE[2], C.WHITE_BLACK + C.WHITE_WHITE - 0.06, 0.16)''', '''max(C.WHITE_LINE[1], A.zz * 5), C.WHITE_LINE[2], C.WHITE_BLACK + C.WHITE_WHITE - 0.06, 0.16)'''),
 ('''            log("[Yoru] the white cut: " .. ((V.n == 0) and "nothing was in its way" or V.n .. (C.WHITE_DELETE and " in its way are gone" or " in its way were hit")))
''', '''            S.whites = (S.whites or 0) + 1
            log("[Yoru] the white cut: " .. ((V.n == 0) and "nothing was in its way" or V.n .. (C.WHITE_DELETE and " in its way are gone" or " in its way were hit"))
                .. ((C.LAST_AFTER > 0) and " (" .. S.whites .. " of " .. C.LAST_AFTER .. ")" or ""))
            -- THE LAST OF THEM: he does not stop there (39)
            if C.LAST_AFTER > 0 and S.whites >= C.LAST_AFTER then K.endAct(); K.startLast(); return end
'''),
])
p = S + '8c_second_moves.lua'; s = open(p, encoding='utf-8').read()
end = '''        A.free = true
        K.flick(A, (q - C.WHITE_BACK) / 0.24)
        if q > C.WHITE_BACK + 0.26 then K.endAct() end
    end
end'''
assert s.count(end) == 1 and s.rstrip().endswith(end), s[-200:]
new = '''        A.free = true
        K.flick(A, (q - C.WHITE_BACK) / 0.24)
        if q > C.WHITE_BACK + 0.26 then K.endAct() end
    end

---------------------------------------------------------------------
-- 39. THE LAST ATTACK, right after the third WHITE CUT, by itself: the white world falls back into darkness, and he does not put the sword down. He stands in one place, low, and whatever
--     is round him cannot move any more. Then he cuts, in every direction, so quickly that only the ends of his cuts can be seen: A GREAT BALL OF WHITE CUTS opens round him, wider and wider,
--     and everything it reaches is cut to pieces and gone, livings and things. Silence. And then the whole ball at once. Nothing can hurt him meanwhile
---------------------------------------------------------------------
    -- how he stands at each cut, in turns: { how low, how far forward, his arm, how far out his hand is, the blade, his far arm, his head }. His feet stay where they are
    V.POSE = { { 14, -6, 178, 69, 236, -26, -6 }, { 30, 28, 40, 68, 30, -58, 2 }, { 36, 40, -34, 66, -62, -70, -8 }, { 20, 16, 146, 68, 200, -60, -4 },
               { 34, 36, -70, 66, -104, 30, -8 }, { 28, 24, 92, 69, 91, -66, -8 }, { 22, 20, 112, 69, 150, -64, -6 }, { 32, 34, -48, 66, -84, -50, -8 } }
    function K.lastOff()                                    -- (it is over, or it was interrupted: whoever is still there can move again, and is where he was)
        for i = V.n, 1, -1 do
            local q = V[i]
            if q.k > 0 and not q.done then undarken(q) end
            if q.R then K.letGo(q.R) end
            V[i] = nil
        end
        V.n, V.pieces, V.seen, V.ball, MAP.list, S.allWhite, S.negative = 0, 0, {}, nil, nil, nil, nil
        K.night(0, 0, nil, 0.4); K.camBack(0.45)
        K.fire((S.phase == 2 and not S.down) and 1 or 0)
    end
    local function newcomers()                              -- (who is in the ball, or has come into it)
        for _, R1 in pairs(S.life.roots) do
            if R1.x and not R1.gone and not V.seen[R1.rid] and inWay(R1.x, R1.y) then V.seen[R1.rid] = true; addOne(R1.rid, R1, R1.parts, R1.x, R1.y, false, R1.piece) end
        end
    end
    function K.startLast()
        local C, x, y = CONFIG, S.A.x, S.A.y
        local all = C.LAST_RISE + C.LAST_TIME + C.LAST_HUSH + 0.6
        local A = { kind = "last", t0 = S.t, still = true, faces = true, dir = S.face, phase = "rise", x = x, y = y, i = 0, j = 0, e = 0, r = 1 }
        S.act, S.whites, S.allWhite = A, 0, true
        S.cd.white = S.t + all + C.LAST_BACK + C.WHITE_COOLDOWN
        if not S.sword then K.swordOut(true) end
        K.night(C.LAST_DARK, all + 1, "black", 0.001)
        K.glitch(1.6); K.fire(1.5, 1.0); K.blue(all, 1.15)
        K.hushSound(0); playCues(C.CUE_RISE); playCues(C.CUE_BEAT)
        V.x, V.y, V.feet, V.till, V.seen, V.n, V.pieces, V.ball = x, y + 1.0, y, S.t + all + 0.6, {}, 0, 0, C.LAST_SIZE
        newcomers()
        MAP.list, MAP.i = K.mapList(), 0
        A.cam = K.camTake(all + C.LAST_BACK + 1)
        S.n.lasts = (S.n.lasts or 0) + 1
        log("[Yoru] his last attack: everything within " .. C.LAST_SIZE .. " metres")
    end
    -- somebody or something in the ball is gone, a white cut right through it
    local function goneIn(v)
        local C, R, vx, vy = CONFIG, v.R, v.x, v.y
        if R then vx, vy = R.x or vx, R.y or vy end
        local d = (vx >= V.x) and 1 or -1
        local O = not R and S.life.objs[v.rid]
        if v.hidden then if O and not O.gone then K.hurtObj(O, C.WHITE_LAST) end
        elseif C.WHITE_DELETE then
            if R then K.erase(R) else if O then O.gone = true end; deleteAll(v.rid, v.parts) end
        else
            undarken(v)
            if R then K.cutLiving(R, vx, vy, d, C.WHITE_LAST, (d > 0) and 30 or 150, C.WHITE_PUSH, true, true) elseif O then K.cutThing(O, d, C.WHITE_LAST, C.WHITE_PUSH) end
        end
        v.done = true
        K.cutLine(vx, vy + 0.2, rand(-80, 80), 6.0, 0.22, 0, 0.6, WHITE)
        if S.t > (V.goneT or -9) then V.goneT = S.t + 0.16; playCues(CONFIG.CUE_BITE); K.smoke(vx, vy, 2.0, 0.5, 0, WHITE, 0.6, 0.9, 0.8) end
    end
    -- ONE CUT OF HIS OWN: he is in the next pose at once, the crescent goes from where the blade was to where it is now, and one long cut goes right through the ball
    local function lastCut(A)
        A.i = A.i + 1
        local n, x, y, r = A.i, S.A.x, S.A.y, A.r
        if n % 5 == 0 then A.dir = -A.dir; K.turnNow(A.dir) end
        local f, N = A.dir, seqLen(V.POSE)
        local O, O1 = V.POSE[(n - 1) % N + 1], V.POSE[(n - 2) % N + 1]
        A.pose = O
        K.shine(nil, nil, f, O1[5], O[5], 0.02, 0.15, rand(1.3, 0.34 * r + 0.6), 1)
        K.copyAt(K.COPIES[n % 3 + 1], x + ((n % 2 == 0) and 1 or -1) * rand(0.25, 0.9), y, (n % 4 < 2) and f or -f, 0.13, CONFIG.COPY_ALPHA)
        K.cutLine(x + rand(-0.45, 0.45) * r, y + 1 + rand(-0.05, 0.55) * r, rand(-85, 85), rand(1.1, 1.7) * r, 0.17, 0, 0.45, WHITE)
        if n % 3 == 1 then K.ring(x + rand(-0.4, 0.4), y + 1.1, r * rand(1.2, 1.9), rand(0.16, 0.75), rand(-70, 70), f, 0.04, 0.16, false) end
        if n % 4 == 2 then K.white(x + rand(-1, 1), y + rand(0.8, 3), 40, 0.05, 0.05, 0.12, rand(-60, 60)) end
        if n % 7 == 3 then K.shardsAt(x, y + 1.4, r * 1.2, 0.4) end
        if n % 6 == 4 then K.smoke(x + rand(-1, 1) * r * 0.5, y + 0.5, 4.5, 0.8, f * 3, nil, 0.5) end
        -- whoever is still there is cut again and again
        for _ = 1, V.n do
            A.who = (A.who or 0) % V.n + 1
            local v = V[A.who]
            if v and v.R and not v.done and v.cutT and v.R.x and not v.R.gone then
                local d = (v.R.x >= x) and 1 or -1
                K.cutLiving(v.R, v.R.x, v.R.y, d, CONFIG.LAST_DAMAGE, (d > 0) and rand(-60, 60) or 180 - rand(-60, 60), nil, false, true)
                break
            end
        end
        K.glitch(1.1); K.kick(rand(-0.14, 0.14), rand(-0.12, 0.12)); K.shake(0.07 + 0.05 * r / CONFIG.LAST_SIZE, 0.12)
        playCues((n % 3 == 0) and CONFIG.CUE_LASTCUT or (n % 3 == 1) and CONFIG.CUE_CUT2 or CONFIG.CUE_CUT1)
        if n % 6 == 0 then playCues(CONFIG.CUE_SLAM, 0.8) end
    end
    function K.lastStep(A)
        local C, q, x, y = CONFIG, S.t - A.t0, A.x, A.y
        local size = C.LAST_SIZE
        if q > 0.15 then sweep() end
        if A.phase == "rise" or A.phase == "cuts" then
            lookAtMap(); darken()
            if S.t > (A.newT or 0) then A.newT = S.t + 0.25; newcomers() end
        end
        -- the camera: the whole ball fits in, and it goes out a little further all the time
        if A.cam and A.phase ~= "back" then
            A.zz = max(size * C.LAST_ZOOM, A.cam.z)
            local k = 1 - (1 - clamp(q / (C.LAST_RISE * 0.9), 0, 1)) ^ 3
            glide(k, A.cam.x, A.cam.y, A.cam.z, x, y + size * 0.46, A.zz * (1 + 0.022 * q))
        end
        if A.phase == "rise" then
            -- HE GATHERS HIMSELF: low, the sword far behind him; a thin ring runs out to where the ball will reach
            T.quick = 2.8
            K.stance(52, -56, 38, 36)
            T.a1, T.r1, T.b, T.gk, T.a2, T.r2, T.gs, T.head = -56, 64, -96, 1, 34, 58, 0, -10
            if not A.ring then A.ring = true; K.ring(x, y + 1, size * 2, 1, 0, A.dir, C.LAST_RISE * 0.8, 0.25, false, 0, 0.25) end
            if not A.glint and q > C.LAST_RISE * 0.35 then A.glint = true; local gx, gy = K.tip(); K.flare(gx, gy, 11, C.LAST_RISE * 0.6, "tip") end
            if q < C.LAST_RISE then return end
            A.phase, A.p0 = "cuts", S.t
            K.hushSound(0); playCues(C.CUE_WHITE); K.shake(0.24, 0.35)
            q = C.LAST_RISE
        end
        if A.phase == "cuts" then
            q = S.t - A.p0
            A.r = lerp(2.0, size, 1 - (1 - clamp(q / (C.LAST_TIME * 0.6), 0, 1)) ^ 1.7)
            if S.t >= (A.next or 0) then A.next = S.t + C.LAST_BEAT * rand(0.85, 1.15); lastCut(A) end
            if S.t >= (A.ballT or 0) then A.ballT = S.t + C.LAST_BALL; K.ball(x, y + 1, A.r * rand(0.90, 1.03), 0.11) end
            local O = A.pose
            T.quick, T.snap = 3, true
            K.stance(52, -56, O[1], O[2], 1)
            T.a1, T.r1, T.b, T.gk, T.a2, T.r2, T.gs, T.head = O[3], O[4], O[5], 1, O[6], 64, 0, O[7]
            S.long = 0
            -- WHAT THE BALL REACHES is cut; a moment later it is gone. From him outwards, spread over the whole time
            if not MAP.list and not A.sorted then A.sorted = true; safeSort(V, "d") end
            if A.sorted then
                local due = (V.n + 1) * clamp((q - 0.15) / (C.LAST_TIME * 0.80), 0, 1)
                for _ = 1, 2 do
                    local v = V[A.j + 1]
                    if v and A.j + 1 <= due and v.d < A.r + 1.5 then
                        A.j, v.cutT = A.j + 1, S.t
                        if v.R and v.R.x and not v.R.gone then
                            local d = (v.R.x >= x) and 1 or -1
                            K.cutLiving(v.R, v.R.x, v.R.y, d, C.LAST_DAMAGE, (d > 0) and 24 or 156, nil, true, true)
                            K.cutLine(v.R.x, v.R.y, rand(-60, 60), 5.0, 0.20, 0, 0.6, WHITE)
                        end
                    end
                    v = V[A.e + 1]
                    if v and v.cutT and S.t - v.cutT > ((v.R and not v.R.piece) and 0.40 or 0.04) then A.e = A.e + 1; goneIn(v) end
                end
            end
            if q < C.LAST_TIME then return end
            -- SILENCE: he stands there, upright, the sword held low; nothing moves
            A.phase, A.p0 = "hush", S.t
            K.night(1, C.LAST_HUSH + 1.2, "black", 0.05); K.hushSound(C.LAST_HUSH)
            newcomers()
            return
        end
        q = S.t - A.p0
        T.quick, T.snap = 2.6, false
        K.stance(26, -30, 6, 2)
        T.a1, T.r1, T.b, T.gk, T.a2, T.r2, T.gs, T.head = 34, 69, 62, 1, -14, 66, 0, 9
        if A.phase == "hush" then
            if not A.glint2 and q > C.LAST_HUSH * 0.4 then A.glint2 = true; local gx, gy = K.tip(); K.flare(gx, gy, 9, C.LAST_HUSH * 0.6, "tip") end
            if q < C.LAST_HUSH then return end
            -- THE WHOLE BALL AT ONCE: for a moment the world is white and the cuts are black, then it is over
            A.phase, A.p0 = "end", S.t
            K.hushSound(0); playCues(C.CUE_LASTEND)
            K.ball(x, y + 1, size * 1.04, 0.62); K.ball(x, y + 1, size * 1.10, 0.80)
            K.white(x, y + 1.1, max(46, (A.zz or 6) * 5), 0.14, 0.24, 0.34)
            K.ring(x, y + 0.9, size * 2.2, 0.20, 0, A.dir, 0.10, 0.45, false, 0, 0.3); K.ring(x, y + 1, size * 2, 1, 0, A.dir, 0.14, 0.50, false, 0, 0.12)
            K.shardsAt(x, y + 1.5, size * 1.7, 1.1)
            K.glitch(2); K.shake(0.40, 0.65); K.kick(0, -0.55); K.fire(1.4, 1.0)
            K.night(1, 0.6, "white", 0.001); S.negative = true
            return
        end
        if A.phase == "end" then
            if S.negative and q > 0.13 then S.negative = nil; K.night(1, 1, "black", 0.001) end
            for _ = 1, 3 do
                local v = V[A.e + 1]
                if v and q > 0.02 then A.e = A.e + 1; if not v.done then goneIn(v) end end
            end
            if q < 0.34 or A.e < V.n then return end
            log("[Yoru] his last attack: " .. V.n .. (C.WHITE_DELETE and " are gone" or " were hit"))
            A.phase, A.p0 = "back", S.t
            S.allWhite = nil
            K.night(0, 0, nil, C.LAST_BACK * 0.9); K.camBack(C.LAST_BACK)
            K.fire(1); playCues(C.CUE_WHITEBACK)
            return
        end
        if q < C.LAST_BACK * 0.6 then return end
        A.free = true
        K.flick(A, (q - C.LAST_BACK * 0.6) / 0.24)
        if q > C.LAST_BACK * 0.6 + 0.28 then K.endAct() end
    end
end'''
s = s.replace(end, new)
open(p, 'w', encoding='utf-8').write(s)
# the balls are black for the moment in which the world is white; the count of white cuts begins again with a new second phase
rep('8_moves.lua', [('''        local s, C = q.r * (0.97 + 0.07 * k), q.C
''', '''        local s, C = q.r * (0.97 + 0.07 * k), S.negative and SCREEN.black or q.C
''')])
rep('8b_second.lua', [('''        S.phase, S.bare = n, two
''', '''        S.phase, S.bare, S.whites = n, two, 0
''')])
print('ok')
