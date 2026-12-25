---------------------------------------------------------------------
-- 35. THE CUTS THAT FLY OFF, only in his second phase: at the end of SLASH and of DASH a crescent leaves his sword and flies on along the ground, through everybody
--     and everything in its way, as far as FLY_FAR. They fly on whatever he does meanwhile
---------------------------------------------------------------------
do
    local FLY, last = { {}, {}, {}, {} }, 0
    -- from (x, y) on the ground towards dir, `far` metres; ang = the way it cuts (0 = level, 90 = up); look: the ink cut of SLASH (CONFIG.SLASH_LOOK) instead of the crescent of DASH
    function K.fly(x, y, dir, far, size, dmg, push, ang, look)
        if not (fin(x) and fin(y)) then return end
        last = last + 1
        local w = FLY[last % seqLen(FLY) + 1]
        w.on, w.x, w.x0, w.y, w.dir, w.far, w.d, w.size, w.dmg, w.push, w.ang, w.id, w.n, w.mist = true, x, x, y, dir, far, 0, size, dmg, push, ang, last, 0, 1.6
        if look then K.sweep(look, x, y, dir, size / CONFIG.FLY_SIZE, far / CONFIG.FLY_SPEED * 0.55, far / CONFIG.FLY_SPEED, 0, dir * CONFIG.FLY_SPEED)
        else K.shine(x, y + 0.95, dir, -30, 172, 0.02, far / CONFIG.FLY_SPEED, size, 1, 0, 0, 0, dir * CONFIG.FLY_SPEED) end
        playCues(CONFIG.CUE_FLY)
        S.n.flies = (S.n.flies or 0) + 1
    end
    function K.flyStep()
        local way = CONFIG.FLY_SPEED * S.dt
        for i = 1, seqLen(FLY) do
            local w = FLY[i]
            if w.on then
                w.x, w.d = w.x + w.dir * way, w.d + way
                for _, R in pairs(S.life.roots) do
                    if R.x and not (R.gone or R.piece) and (R.flyW or 0) < w.id and (w.x + w.dir * 0.4 - R.x) * w.dir >= 0 and (R.x - w.x0) * w.dir > -0.4
                        and abs(R.y - w.y - 1) < 1 + 0.6 * w.size then
                        R.flyW, w.n = w.id, w.n + 1
                        K.cutLiving(R, R.x, R.y, w.dir, w.dmg, (w.dir > 0) and w.ang or 180 - w.ang, w.push, w.n <= 4, w.n <= 3)
                        playCues(CONFIG.CUE_BITE)
                    end
                end
                if w.d >= w.mist then
                    -- (every few metres: the things there, and what it tears off the ground)
                    w.mist = w.mist + 3.6
                    local objs, no = objsIn(w.x - w.dir * 1.6, w.y + 0.9, 1.8, 1.1, 3)
                    for j = 1, no do K.cutThing(objs[j], w.dir, w.dmg, w.push) end
                    K.smoke(w.x, w.y + 0.4, 2.8, 0.6, w.dir * 5); K.sparkAt(w.x, w.y + 0.05, 0.6)
                end
                if w.d >= w.far then w.on = false end
            end
        end
    end
    K.COPIES = { "c_dash", "c_cutB", "c_cutA" }             -- (the afterimages that cut along with him, in turns)
end

---------------------------------------------------------------------
-- 36. RAMPAGE, his DRAW of the second phase: out of a low crouch he raises the sword over his head, a flat glint goes across the whole picture. Then he races back and
--     forth through everybody near him, RAMPAGE_CUTS times, and at every pass there is a huge ring of light in another tilt. He stands still at one end, low,
--     the sword far behind him; and then one cut goes through everybody, across the whole picture. They stand still in its light for a moment. Then they fly
---------------------------------------------------------------------
do
    local IN = { n = 0 }                                    -- everybody near him, the nearest one first (the same list each time)
    -- the ring of each pass: { how high for its width, its tilt }
    local TILT = { { 0.30, 14 }, { 0.40, -32 }, { 0.20, 4 }, { 0.62, 56 }, { 0.26, -12 }, { 0.48, 36 }, { 0.34, -50 } }
    -- how he stands after a pass, in turns: { legs, how low, how far forward, his arm, how far out his hand is, the blade }
    local POSE = { { 54, -58, 26, 34, 84, 69, 118 }, { 46, -54, 20, 16, 146, 68, 200 }, { 56, -60, 36, 40, -34, 66, -62 } }
    function K.rampageOff()                                 -- (it is over, or it was interrupted: nobody stays behind frozen)
        for i = seqLen(IN), 1, -1 do local R = IN[i]; if R then K.letGo(R) end; IN[i] = nil end
        IN.n = 0
    end
    function K.startRampage(R)
        local x0, dir = S.A.x, S.face
        if not S.auto and abs(S.wantVx or 0) > 0.05 then dir = (S.wantVx > 0) and 1 or -1
        elseif R and R.x and abs(R.x - x0) > 0.3 then dir = (R.x > x0) and 1 or -1 end
        K.turnNow(dir)
        K.rampageOff()
        -- who is near, on both sides? He goes from past the last one on the left to past the last one on the right
        local n, xl, xr = 0, nil, nil
        for _, R1 in pairs(S.life.roots) do
            if R1.x and not (R1.gone or R1.piece) and n < 20 and abs(R1.x - x0) < CONFIG.RAMPAGE_FAR and abs(R1.y - S.A.y - 1) < 2.4 then n = n + 1; R1.ramK = abs(R1.x - x0); IN[n] = R1 end
        end
        safeSort(IN, "ramK")
        for i = n, CONFIG.RAMPAGE_MOST + 1, -1 do IN[i] = nil end
        IN.n = min(n, CONFIG.RAMPAGE_MOST)
        for i = 1, IN.n do local x = IN[i].x; xl, xr = min(xl or x, x), max(xr or x, x) end
        local past, C = CONFIG.RAMPAGE_PAST, CONFIG
        S.act = { kind = "rampage", t0 = S.t, still = true, faces = true, dir = dir, phase = "rise", i = 0, held = 0, w = 0, j = 0, xl = (xl or x0 - 2.2) - past, xr = (xr or x0 + 2.2) + past }
        local all = C.RAMPAGE_RISE + C.RAMPAGE_CUTS * C.RAMPAGE_PASS + C.RAMPAGE_WAIT + C.RAMPAGE_FREEZE
        S.act.all = all
        S.cd.draw = S.t + C.RAMPAGE_COOLDOWN + all + 0.5
        if not S.sword then K.swordOut(true); playCues(C.CUE_DRAWN) end
        K.night(0.85, all + 0.8); K.glitch(1.5); K.fire(1.3, 0.8)
        K.smoke(x0, S.A.y + 0.3, 4.2, 0.8, -dir * 1.5, nil, 0.7, 0.6)
        playCues(C.CUE_RISE)
        S.n.rampages = (S.n.rampages or 0) + 1
        log("[Yoru] rampage: " .. ((IN.n > 0) and (IN.n .. " living(s) in his way") or "nobody near, he cuts the air"))
    end
    -- ONE PASS: he is at the other end
    local function pass(A)
        A.i, A.next, A.w = A.i + 1, S.t + CONFIG.RAMPAGE_PASS, 0
        local n, x0, y = A.i, S.A.x, S.A.y
        local d = (n % 2 == 1) and A.dir or -A.dir
        local x1 = K.freeSpot((d > 0) and A.xr or A.xl, d)
        local mx, wide, O = lerp(x0, x1, 0.5), abs(x1 - x0), TILT[(n - 1) % seqLen(TILT) + 1]
        A.d = d
        K.turnNow(d)
        K.copyAt(K.COPIES[n % 3 + 1], x0, y, d, 0.44, CONFIG.COPY_ALPHA, 0, d * 4, 0)
        K.copyAt(K.COPIES[(n + 1) % 3 + 1], mx, y, d, 0.30, CONFIG.COPY_ALPHA * 0.8, 0, d * 14, 0)
        K.rushTo(x1, 0.05)
        -- the light: a flat streak along his way, a ring, a crescent
        K.cutLine(mx, y + rand(0.6, 1.7), d * rand(-7, 7), max(8, wide * 1.6), 0.22, 0, 2.6 / max(8, wide * 1.6))
        K.ring(mx + rand(-0.5, 0.5), y + 1.15, clamp(wide * 1.1, 6, 9) * rand(0.95, 1.12), O[1], O[2] * d, d, 0.06, 0.24, O[1] < 0.28)
        if n % 2 == 0 then K.shine(mx - d * 0.4, y + 1.0, d, -70, 128, 0.05, 0.24, 2.7, 1, 0, 0.05) else K.shine(mx + d * 0.4, y + 1.1, d, 205, 12, 0.05, 0.24, 2.5, 1, 0, 0.30) end
        K.smoke(x0 + d * 0.3, y + 0.55, 4.4, 0.8, -d * 1.5)
        if n % 3 == 2 then K.shardsAt(mx, y + 1.1, 6.5, 0.45) end
        if n % 2 == 1 then K.scrape(x1, -d, 1.2) end
        K.glitch(1.1); K.kick(d * 0.20, rand(-0.07, 0.07)); K.shake(0.05 + 0.012 * n, 0.12)
        playCues(CONFIG.CUE_PASS)
    end
    function K.rampageStep(A)
        local q = S.t - A.t0
        if A.phase == "rise" then
            -- HE RISES out of a low crouch, the sword goes up over his head; whoever is near cannot move any more
            local k, y = easeIO((q - 0.10) / 0.17), S.A.y
            T.quick = 2.6
            K.stance(lerp(30, 26, k), lerp(-50, -34, k), lerp(42, 3, k), lerp(36, -6, k))
            T.a1, T.r1, T.b, T.gk = lerp(-52, 178, k), lerp(62, 69, k), lerp(-92, 186, k), 1
            T.a2, T.r2, T.gs, T.head = lerp(30, -26, k), 62, 0, lerp(-8, -4, k)
            for _ = 1, 2 do if A.held < IN.n then A.held = A.held + 1; local R = IN[A.held]; if R and not R.gone then K.hold(R, A.all + 0.6) end end end
            if not A.glint and q > 0.15 then A.glint = true; local gx, gy = K.lightAt("guard"); K.flare(gx, gy, 17, CONFIG.RAMPAGE_RISE - q, "guard"); K.blue(0.55, 1.1); K.glitch(1.2) end
            if q < CONFIG.RAMPAGE_RISE then return end
            A.phase = "cuts"
            K.shine(nil, nil, A.dir, 215, 34, 0.05, 0.24, 2.5, 1)
            pass(A)
            return
        end
        if A.phase == "cuts" then
            local O = POSE[(A.i - 1) % 3 + 1]
            T.quick, T.snap = 3, true
            K.stance(O[1], O[2], O[3], O[4], 1)
            T.a1, T.r1, T.b, T.gk, T.a2, T.r2, T.gs, T.head = O[5], O[6], O[7], 1, -70, 64, 0, -8
            S.long = S.rush and CONFIG.SWING_LONG or 0
            -- whoever he went through is cut, two in a picture
            for _ = 1, 2 do
                if A.w < IN.n then
                    A.w = A.w + 1
                    local R = IN[A.w]
                    if R and R.x and not R.gone then
                        local ang = TILT[(A.i - 1) % seqLen(TILT) + 1][2] + rand(-8, 8)
                        K.cutLiving(R, R.x, R.y, A.d, CONFIG.RAMPAGE_DAMAGE, (A.d > 0) and ang or 180 + ang, nil, A.i % 3 == 1 and A.w == 1, A.w <= 2)
                        A.hit = true
                        if A.w <= 2 then playCues(CONFIG.CUE_BITE) end
                    end
                end
            end
            if S.t < A.next then return end
            if A.i < CONFIG.RAMPAGE_CUTS then pass(A); return end
            -- HE STANDS STILL at one end, turned back to them, low, the sword far behind him
            A.phase, A.p0, A.d = "hush", S.t, -A.d
            K.turnNow(A.d); K.glitch(0.8)
            K.night(1, CONFIG.RAMPAGE_WAIT + CONFIG.RAMPAGE_FREEZE + 0.8)
            K.hushSound(CONFIG.RAMPAGE_WAIT)
            S.long = 0
            return
        end
        q = S.t - A.p0
        local d = A.d
        if A.phase == "hush" then
            T.quick = 2.8
            K.stance(30, -52, 38, 36)
            T.a1, T.r1, T.b, T.gk, T.a2, T.r2, T.gs, T.head = -56, 64, -96, 1, 34, 58, 0, -10
            if not A.glint2 and q > CONFIG.RAMPAGE_WAIT * 0.3 then A.glint2 = true; local x, y = K.tip(); K.flare(x, y, 9, CONFIG.RAMPAGE_WAIT - q, "tip"); K.blue(0.50, 1.05) end
            if q < CONFIG.RAMPAGE_WAIT then return end
            -- ONE CUT THROUGH EVERYBODY
            local x0, y = S.A.x, S.A.y
            local x1 = K.freeSpot((d > 0) and A.xr or A.xl, d)
            local mx, wide, still = lerp(x0, x1, 0.5), abs(x1 - x0), CONFIG.RAMPAGE_FREEZE
            A.phase, A.p0, A.mx, A.wide = "through", S.t, mx, wide
            K.flash(1); K.night(1, still + 0.7)
            K.beam(x0 - d * 6, x1 + d * 6, y + 1.05, 2.6, still, 0.60, true)
            K.copyAt("c_cutB", x0, y, d, CONFIG.FADE * 1.2, CONFIG.COPY_ALPHA); K.copyAt("c_dash", mx, y, d, CONFIG.FADE, 0.5, 0, d * 6, 0)
            K.rushTo(x1, 0.06)
            P.a1, P.r1, P.b, P.gk = 80, 69, 116, 1
            K.smoke(x0, y + 0.5, 5.0, 1.1, -d * 2.4); K.smoke(mx, y + 0.5, 5.6, 1.2, d * 2)
            K.glitch(1.6); K.shake(0.22, 0.45); K.kick(d * 0.50, 0.08)
            playCues(CONFIG.CUE_RAMPAGE)
            return
        end
        if A.phase == "through" then
            -- he is behind them all, the sword stretched out; everything stands still in the light
            T.quick, T.snap = 2.8, q < 0.1
            S.long = S.rush and CONFIG.SWING_LONG or 0
            K.throughPose(clamp((q - 0.10) / 0.3, 0, 1) * 0.3)
            if not A.web and q > 0.045 then
                A.web = true
                local still = CONFIG.RAMPAGE_FREEZE - q
                K.web(A.mx, S.A.y + 1.5, max(CONFIG.WEB, A.wide * 1.3), still, rand(-7, 7))
                K.ring(S.A.x - d * 0.2, S.A.y + 0.92, 6.4, 0.25, d * -4, d, still, 0.24, true); K.ring(A.mx, S.A.y + 1.2, max(7, A.wide), 0.42, d * 24, d, still * 0.6, 0.30, false, 0.03)
                K.shardsAt(A.mx, S.A.y + 1.2, max(8, A.wide), 1.0)
            end
            if q < CONFIG.RAMPAGE_FREEZE then return end
            -- and now they know it: three in a picture; then all stands still once more, and they fly
            for _ = 1, 3 do
                if A.j < IN.n then
                    A.j = A.j + 1
                    local R = IN[A.j]
                    if R and R.x and not R.gone then
                        K.cutLiving(R, R.x, R.y, d, CONFIG.RAMPAGE_LAST, (d > 0) and rand(-14, 22) or 180 - rand(-14, 22), CONFIG.RAMPAGE_PUSH, true, A.j <= 3)
                        if A.j <= 3 then K.cutLine(R.x, R.y, rand(-30, 30), 5.0, 0.4) end
                    end
                end
            end
            if A.j < IN.n then return end
            A.phase, A.p0 = "after", S.t
            local objs, no = objsIn(A.mx, S.A.y + 1.2, A.wide / 2, 2.0, 6)
            for i = 1, no do K.cutThing(objs[i], d, CONFIG.RAMPAGE_LAST, CONFIG.RAMPAGE_PUSH) end
            for i = seqLen(IN), 1, -1 do IN[i] = nil end
            if IN.n > 0 then playCues(CONFIG.CUE_CUTS); playCues(CONFIG.CUE_SLAM); K.hitStop(0.16); K.shake(0.18, 0.35) end
            IN.n = 0
            K.night(0)
            return
        end
        T.quick = 2.4
        K.throughPose(0.3 + 0.7 * clamp(q / 0.25, 0, 1))
        A.free = q > 0.06
        if q < 0.16 then return end
        K.flick(A, (q - 0.16) / 0.22)
        if q > 0.38 then K.endAct() end
    end
end

---------------------------------------------------------------------
-- 37. AIR CUTS, his STORM of the second phase. He sits down on his heels, the sword level before him, and from then on he does not move at all: he only flickers, and again and
--     again he jumps aside as a torn picture. HIS AFTERIMAGES DO ALL THE WORK: one after the other, quicker and quicker, an afterimage is there, right beside him, behind him, above him,
--     for one single cut of its own, and is gone again; whole balls of cuts flash up round him; whoever is near is cut where he stands. Some of these cuts fly on over the ground and
--     reach those who are further away. Then silence, and then a row of afterimages on both sides cuts at once, from him outwards, and everybody is thrown away
---------------------------------------------------------------------
do
    local IN = { n = 0 }                                    -- everybody on both sides, from the nearest one on (the same list each time)
    local WAVES = { {}, {}, {}, {} }                        -- the cuts that fly on: whoever they come past is cut
    -- HOW AN AFTERIMAGE CUTS, eight ways in turns: which picture of him, what is seen of the cut (arc = a crescent from the blade's angle b0 to b1, fly = one that flies on,
    -- line = a straight one, beam = a long level one, ring = all the way round), the way it goes (0 = level ahead, 90 = up), how far away the afterimage stands, how high
    local HOW = {
        { "c_cutA", "arc", -30, 172, ang = 54, off = 1.15, up = 0 },
        { "c_dash", "beam", ang = 3, off = 1.7, up = 0 },
        { "c_cutB", "arc", 246, 62, ang = -48, off = 1.10, up = 0 },
        { "c_run", "fly", -30, 172, ang = 30, off = 0.9, up = 0 },
        { "c_dash", "line", ang = -62, off = 1.0, up = 1.7 },
        { "c_cutB", "arc", 246, 62, ang = -40, off = 1.0, up = 1.1 },
        { "c_cutA", "ring", ang = 20, off = 0.7, up = 0 },
        { "c_run", "line", ang = 38, off = 1.2, up = 0 },
    }
    local RINGS = { { 0.26, -14 }, { 0.55, 32 }, { 0.40, -48 }, { 0.80, 70 } }        -- { how high for its width, its tilt }
    -- on his heels, both knees on the ground (k = how far he is down). A foot has to be sent to where its ankle comes to (ax, ay) with the pitch p (see solve in 8)
    local function heels(k, lean)
        K.stance(0, 0, 88, lean or 3, k)
        local p = -170
        local c, s = cos(p * D2R), sin(p * D2R)
        local fx, fy = TOE[1] * c - TOE[2] * s - TOE[1], TOE[1] * s + TOE[2] * c - 1
        T.f1x, T.f1y, T.f1p = -19 + fx, 7 + fy, p
        T.f2x, T.f2y, T.f2p = -25 + fx, 7 + fy, p
        T.a2, T.r2, T.gs = lerp(T.a2, 34, k), lerp(T.r2, 50, k), 0         -- (his far hand on his knee)
    end
    local function look()
        local n, x0, y0 = 0, S.A.x, S.A.y
        for _, R in pairs(S.life.roots) do
            if R.x and not (R.gone or R.piece) and n < 20 then
                local d, h = abs(R.x - x0), R.y - y0
                if d < CONFIG.SIT_FAR + 0.8 and h > -1.5 and h < 3.8 then n = n + 1; R.sitK = d; IN[n] = R end
            end
        end
        for i = seqLen(IN), n + 1, -1 do IN[i] = nil end
        safeSort(IN, "sitK")
        for i = n, CONFIG.SIT_MOST + 1, -1 do IN[i] = nil end
        IN.n = min(n, CONFIG.SIT_MOST)
    end
    function K.sitOff()                                     -- (it is over: nobody stays behind frozen)
        for i = 1, seqLen(WAVES) do WAVES[i].on = false end
        for i = seqLen(IN), 1, -1 do local R = IN[i]; if R then K.letGo(R) end; IN[i] = nil end
        IN.n = 0
        S.body = 1
        K.fire((S.phase == 2 and not S.down) and 1 or 0)
    end
    function K.startSit(R)
        local dir, x, y, C = S.face, S.A.x, S.A.y, CONFIG
        if not S.auto and abs(S.wantVx or 0) > 0.05 then dir = (S.wantVx > 0) and 1 or -1
        elseif R and R.x and abs(R.x - x) > 0.3 then dir = (R.x > x) and 1 or -1 end
        K.turnNow(dir)
        S.act = { kind = "sit", t0 = S.t, still = true, faces = true, phase = "down", i = 0, g = 0 }
        S.cd.storm = S.t + C.SIT_COOLDOWN + C.SIT_DOWN + C.SIT_STILL + C.SIT_TIME + C.SIT_HUSH + 1.2
        if not S.sword then K.swordOut(true); playCues(C.CUE_DRAWN) end
        K.copyAt("c_dash", x, y, 1, 0.45, C.COPY_ALPHA, 0, 15, 0); K.copyAt("c_dash", x, y, -1, 0.45, C.COPY_ALPHA, 0, -15, 0)
        K.glitch(1.2); K.night(0.75, C.SIT_DOWN + C.SIT_STILL + 0.4)
        playCues(C.CUE_SIT)
        S.n.sits = (S.n.sits or 0) + 1
        log("[Yoru] he sits down")
    end
    -- HE ONLY FLICKERS: he is torn, and a picture of him that sits as he does jumps out of him, to this side, to that side, sometimes far; for a moment he himself is
    -- hardly there. much = 0..1
    local function flicker(A, much)
        if S.t < (A.gT or 0) then return end
        local G, n = CONFIG.SIT_GLITCH, A.g + 1
        A.g, A.gT = n, S.t + G[1] * rand(0.7, 1.3)
        if CONFIG.GLITCH <= 0 then return end
        K.glitch(lerp(1.1, 2.3, much))
        local d = ((n % 2 == 0) and 1 or -1) * ((n % 5 == 0) and rand(0.6, 1) or rand(0.10, 0.42)) * G[2] * lerp(0.6, 1, much)
        K.copyAt("c_sit", S.A.x + d, S.A.y + ((n % 7 == 3) and rand(0.05, 0.22) or 0), S.face, 0.075, 0.95)
        local gone = n % 6 == 4
        if gone or S.body < 1 then S.body = gone and 0.34 or 1 end
        if n % 4 == 0 then playCues(CONFIG.CUE_GLITCH, 0.8) end
    end
    -- the flying cuts go on: whoever one of them has just come past is cut (with many of them each cut takes every second or third one: enough for the game to do)
    local function wavesStep(A)
        local way, g = CONFIG.SIT_SPEED * S.dt, max(1, math.ceil(IN.n / 3))
        for i = 1, seqLen(WAVES) do
            local w = WAVES[i]
            if w.on then
                w.x, w.d = w.x + w.dir * way, w.d + way
                for j = 1, IN.n do
                    local R = IN[j]
                    if R and R.x and not R.gone and (R.sitW or 0) < w.id and (w.x - R.x) * w.dir >= 0 and (R.x - w.x0) * w.dir > 0.6 then
                        R.sitW = w.id
                        if (j + w.id) % g == 0 then
                            K.hold(R, 1.2)
                            K.cutLiving(R, R.x, R.y, w.dir, CONFIG.SIT_DAMAGE, (w.dir > 0) and 24 or 156, nil, false, true)
                            A.hit = true
                        end
                    end
                end
                if w.d > CONFIG.SIT_FAR then w.on = false end
            end
        end
    end
    -- ONE CUT, by an afterimage of its own. They are all right round him; every second one goes to somebody who is near (or, now and then, to somebody further away)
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
            playCues((A.snd % 5 == 0) and C.CUE_CUT2 or (A.snd % 3 == 0) and C.CUE_QUICK3 or (A.snd % 3 == 1) and C.CUE_QUICK1 or C.CUE_QUICK2)
        end
        K.kick(f * 0.05, sin(ang * D2R) * 0.05); K.shake(0.02 + 0.05 * much, 0.09)
    end
    -- A WHOLE BALL OF CUTS round him, bigger and bigger (its pictures: see K.ball)
    local function ballStep(A)
        if S.t < (A.ballT or 0) then return end
        local C, much = CONFIG, A.i / CONFIG.SIT_CUTS
        A.ballT = S.t + lerp(C.SIT_BALL[1], C.SIT_BALL[2], much)
        K.ball(S.A.x + rand(-0.2, 0.2), S.A.y + 0.95 + rand(-0.1, 0.2), lerp(1.5, C.SIT_NEAR + 0.7, much) * rand(0.86, 1.08), 0.13, C.SIT_COLOR, 1, nil, C.SIT_FRONT)
    end
    -- the last one: the next two of the row, one on each side
    local ROW = { { 1.2, "c_dash", "arc" }, { 2.6, "c_cutA", "line" }, { 4.0, "c_cutB", "arc" }, { 5.6, "c_run", "beam" } }
    local function rowStep(A)
        A.row = A.row + 1
        local D, x, y, far = ROW[A.row], S.A.x, S.A.y, CONFIG.SIT_FAR
        if not D then return end
        for f = -1, 1, 2 do
            local px = x + f * D[1]
            K.copyAt(D[2], px, y, f, 0.5, CONFIG.COPY_ALPHA, 0, f * 14, 0)
            if D[3] == "arc" then K.shine(px + f * 0.2, y + 1.2, f, -40, 170, 0.03, 0.34, 1.9, 1, 0.02 * A.row, 0, 0, f * 9)
            elseif D[3] == "line" then K.cutLine(px + f * 1.2, y + 1.7, 90 - f * 14, 8.5, 0.50, 0.02, 1.2)
            else K.beam(px, x + f * (far + 4), y + 0.95, 1.5, 0.20, 0.55) end
        end
    end
    function K.sitStep(A)
        local q = S.t - A.t0
        if A.phase ~= "last" then
            -- HE SITS AND DOES NOT MOVE: the sword level before him, his head a little lowered
            heels(easeIO(q / CONFIG.SIT_DOWN))
            T.quick = 2.0
            T.a1, T.r1, T.b, T.gk, T.head = 50, 50, 93, 1, 9
            wavesStep(A)
        end
        if A.phase == "down" then
            if q < CONFIG.SIT_DOWN then return end
            A.phase, A.p0 = "still", S.t
            playCues(CONFIG.CUE_LAND); K.dustAt(S.A.x, S.A.y, 2, 0.9)
            K.fire(1.3)
            local x, y = K.W(J.hx1 + 40, J.hy1)
            K.flare(x, y, 10, CONFIG.SIT_STILL); K.blue(0.60, 1.1)
            return
        end
        if A.phase == "still" then
            q = S.t - A.p0
            flicker(A, 0.3 * q / CONFIG.SIT_STILL)
            if q > (A.mistT or 0) then A.mistT = q + 0.16; K.smoke(S.A.x + rand(-2, 2), S.A.y + 0.2, 2.8, 0.7, rand(-1, 1), nil, 0.45, 0.45, 0.2) end
            if q < CONFIG.SIT_STILL then return end
            A.phase, A.p0 = "cuts", S.t
            K.night(0.9, CONFIG.SIT_TIME + CONFIG.SIT_HUSH + 1.4)
            return
        end
        if A.phase == "cuts" then
            local z, N = S.t - A.p0, CONFIG.SIT_CUTS
            flicker(A, 0.3 + 0.7 * A.i / N)
            if A.i < N then
                ballStep(A)
                if z >= CONFIG.SIT_TIME * (1 - (1 - A.i / N) ^ 1.4) then cutOne(A) end
                return
            end
            if z < CONFIG.SIT_TIME + 0.12 then return end
            A.phase, A.p0 = "hush", S.t
            S.body = 1
            K.night(1, CONFIG.SIT_HUSH + 1.4)
            K.hushSound(CONFIG.SIT_HUSH)
            look()
            for i = 1, IN.n do if IN[i] and not IN[i].gone then K.hold(IN[i], CONFIG.SIT_HUSH + 1.0) end end
            K.fire(1.5)
            return
        end
        if A.phase == "hush" then
            -- NOTHING MOVES, not even the flicker: only a light on his sword
            q = S.t - A.p0
            if not A.glint and q > CONFIG.SIT_HUSH * 0.35 then A.glint = true; local x, y = K.tip(); K.flare(x, y, 8, CONFIG.SIT_HUSH - q, "tip"); K.blue(0.62, 1.1) end
            if q < CONFIG.SIT_HUSH then return end
            -- ALL AT ONCE
            A.phase, A.p0, A.j, A.row = "last", S.t, 0, 0
            local f, x, y, far = S.face, S.A.x, S.A.y, CONFIG.SIT_FAR
            K.night(1, 1.0); K.flash(1); K.fire(1.2, 1.0)
            K.ball(x, y + 0.95, 4.2, 0.42, CONFIG.SIT_COLOR); K.ball(x, y + 0.95, 5.2, 0.55, CONFIG.SIT_COLOR)
            K.ring(x, y + 0.16, far * 2.1, 0.06, 0, f, 0.22, 0.60, false, 0, 0.10); K.ring(x, y + 0.9, 5.0, 0.24, f * -5, f, 0.10, 0.34, false, 0, 0.08)
            K.shardsAt(x, y + 1.5, far * 1.3, 1.1)
            K.smoke(x + 3, y + 0.6, 6.5, 1.3, 8); K.smoke(x - 3, y + 0.6, 6.5, 1.3, -8)
            K.glitch(2); K.shake(0.24, 0.50); K.kick(0, -0.30)
            playCues(CONFIG.CUE_SITLAST); playCues(CONFIG.CUE_SLAM)
            return
        end
        -- he still sits as before. The row runs outwards, one on each side in every picture; everybody is hit, from him outwards, three in a picture; then all stands still,
        -- and then they fly
        q = S.t - A.p0
        T.quick = 2.4
        local up = easeIO((q - 0.60) / 0.26)                -- (then he gets up)
        local a2, r2 = T.a2, T.r2
        heels(1 - up, 3 * (1 - up))
        T.a1, T.r1, T.b, T.gk = lerp(50, 76, up), lerp(50, 70, up), 93 + 6 * up, 1
        T.a2, T.r2, T.head = lerp(34, a2, up), lerp(50, r2, up), 9 * (1 - up)
        if A.row < seqLen(ROW) then rowStep(A) end
        if q >= 0.03 and not A.done then
            for _ = 1, 3 do
                if A.j < IN.n then
                    A.j = A.j + 1
                    local R = IN[A.j]
                    if R and R.x and not R.gone then
                        local d = (R.x >= S.A.x) and 1 or -1
                        K.cutLiving(R, R.x, R.y, d, CONFIG.SIT_LAST, (d > 0) and rand(-10, 26) or 180 - rand(-10, 26), CONFIG.SIT_PUSH, true, A.j <= 3)
                        A.hit = true
                    end
                end
            end
            if A.j >= IN.n and A.row >= seqLen(ROW) then
                A.done = true
                local objs, no = objsIn(S.A.x, S.A.y + 1.2, CONFIG.SIT_FAR, 2.0, 6)
                for i = 1, no do K.cutThing(objs[i], (objs[i].x >= S.A.x) and 1 or -1, CONFIG.SIT_LAST, CONFIG.SIT_PUSH) end
                if IN.n > 0 then playCues(CONFIG.CUE_CUTS) end
                for i = seqLen(IN), 1, -1 do IN[i] = nil end
                IN.n = 0
                K.hitStop(0.17)
            end
            return
        end
        if q < 0.60 then return end
        if not A.light then A.light = true; K.night(0) end
        if A.up0 or (up >= 1 and P.drop < 16) then A.up0 = A.up0 or S.t; K.flick(A, (S.t - A.up0) / 0.20) end
        A.free = A.up0 ~= nil
        if A.up0 and S.t - A.up0 > 0.24 then K.endAct() end
    end
end

---------------------------------------------------------------------
-- 38. THE WHITE CUT, only in his second phase. He raises the sword upright before his face, it gets black round him, and nobody can move any more. YOUR CAMERA goes right up to his
--     face. All colours are gone, only his eye and the blood stay red, and his eye is mirrored in the blade; a light runs up the blade and through his eye; silence. The screen is white, and the camera shoots
--     far out: A WHITE WORLD, and everybody and everything in it is black, he too. ONE HUGE WHITE CUT, the stroke of a brush, comes down across the whole picture; only its thin, torn black edges
--     part it from the white world. The cut gets thinner and thinner, and whatever was in its way burns up in black flames and is gone, one after the other, the loose pieces on the ground too: an
--     empty white world, and he alone in it. Light and colours come back, and the camera is where you had it (the camera itself: 14b in the world's part)
---------------------------------------------------------------------
do
    local WHITE, BLACK = { 1, 1, 1 }, { 0, 0, 0 }
    local V = { n = 0, x = 0, y = 0, feet = 0, till = 0, pieces = 0, seen = {}, have = {} }           -- (what is in its way, see below. Most of the functions of these three parts are kept in it, too)
    local LEFT = { n = 0, all = 0 }                         -- (what was deleted just now: is it really gone? See sweep. all: how many things he has deleted since the start)
    -- SOMEBODY OR SOMETHING IS GONE FOR GOOD: every part is deleted, one by one, then what is left of it. Nothing that is his own ever is. (claims: these are the pictures of another creature,
    -- each of them is a thing of its own, and that is the table in which they are marked. Marks of something that is gone may still be in it, and its number may belong to something new by now)
    function V.del(e)
        local id = e and e._id
        if not id or S.own[id] then return end
        BUD.n, LEFT.all = BUD.n + 1, LEFT.all + 1
        S.gone[id] = true
        ecall(e, "delete")
    end
    function V.picture(e)                                   -- (is it still a picture? It has no body, and it is called like his own ones, or at least it hangs still)
        if seqLen(call(e, "getChildren")) >= 3 then return false end
        if V.paint and lowName(e) == V.paint then return true end
        local still = call(e, "isFrozen")
        return still ~= 0 and still ~= false
    end
    local function deleteAll(rid, parts, claims)
        if claims then
            local l, n = {}, 0
            for i = 1, seqLen(parts) do
                local p = parts[i]
                if V.picture(p) then n = n + 1; l[n] = p; claims[p._id] = nil end
            end
            if n == 0 then return end
            rid, parts = l[1]._id, l
        end
        LEFT.n = LEFT.n + 1; LEFT[LEFT.n] = { id = rid, parts = parts, t = S.t + 0.12, tries = 0 }
        for i = seqLen(parts), 1, -1 do
            local p = parts[i]
            local r = claims and p and rootIdOf(p._id) or nil
            V.del(p)
            if r and r ~= p._id and not S.gone[r] then V.del(ent(r)) end
        end
        local e = ent(rid)
        if e and isValid(e) then V.del(e) end
        S.life.cls[rid] = "never"
        S.n.erased = (S.n.erased or 0) + 1
    end
    function K.erase(R)
        if not R or R.gone then return false end
        K.letGo(R)
        R.gone, R.eaten = true, true
        deleteAll(R.rid, R.parts)
        return true
    end
    -- a moment later: whatever is still there although it was deleted is deleted once more, and again as soon as nobody is left who may hold it (the game may keep what somebody has in the hand).
    -- And if even that does not help, it is hidden, can touch nothing any more, is taken far away, and is deleted a last time up there
    function V.putAway(e, y)
        BUD.n = BUD.n + 5
        ecall(e, "setVisible", 0); ecall(e, "setCollisionEnabled", 0); ecall(e, "setGravityScale", 0); ecall(e, "freeze", 1)
        local x = getPos(e)
        ecall(e, "setPosition", x or 0, y)
    end
    local function sweep()
        local n0, A = BUD.n, S.act
        local wait = A and (A.kind == "white" or A.kind == "last") and A.phase ~= "back" and ((A.kind == "last") and A.e or A.kind == "white" and A.j or 0) < V.n
        for i = LEFT.n, 1, -1 do
            if BUD.n - n0 > 24 or over() then return end
            local q = LEFT[i]
            if S.t >= q.t and not (wait and q.tries > 0) then
                local still, whole = false, ent(q.id)
                if q.tries == 2 then q.y = (S.A.y or 0) + CONFIG.PARK_Y + 30 end
                for k = 1, seqLen(q.parts) + 1 do
                    local p = q.parts[k] or whole
                    if p and not S.own[p._id] and (k == 1 or p ~= q.parts[1]) and isValid(p) then
                        still = true
                        local _, y = nil, nil
                        if q.tries == 3 then _, y = getPos(p) end
                        if q.tries == 2 then V.putAway(p, q.y)
                        elseif q.tries < 2 or y and abs(y - q.y) < 2 then BUD.n = BUD.n + 1; ecall(p, "delete") end         -- (is it really the one that was taken up there?)
                    end
                end
                if still and q.tries < 3 then
                    if q.tries == 0 and spawn and type(spawn.destroy) == "function" and not S.own[q.id] then BUD.n = BUD.n + 1; pcall(spawn.destroy, q.id) end
                    q.tries = q.tries + 1
                    q.t = S.t + ((q.tries == 3) and 1.5 or 0.15)
                else
                    LEFT[i] = LEFT[LEFT.n]; LEFT[LEFT.n] = nil; LEFT.n = LEFT.n - 1
                end
            end
        end
    end
    -- WHAT IS IN ITS WAY: V[1] .. V[V.n], from him outwards, WHATEVER IT IS: livings, weapons, houses, machines, chips, other creatures made from saves. Only he himself with everything that
    -- is his, the ground, and the floor he stands on stay. Each one: its parts, whether it is a living (R) or a thing, whether nobody could see it (hidden), whether it belongs to another
    -- creature (crew), whether it goes without flames of its own (quiet), and how all its parts looked before they were made black. V.ball: not along the cut, but everything so near all
    -- round him (his last attack, 39).
    -- V.seen: the bodies that were looked at, V.have: each single part of them
    local MAP = { i = 0, round = 1 }                        -- (the list of everything on the map; a few of them are looked at in each picture)
    local function inWay(x, y)
        if V.ball then return (x - V.x) ^ 2 + (y - V.y) ^ 2 < (V.ball + 0.5) ^ 2 end
        local H = CONFIG.WHITE_HIGH
        return abs(x - V.x) < CONFIG.WHITE_FAR and y - V.y > H[1] and y - V.y < H[2]
    end
    -- A THING COUNTS WITH ALL ITS SIZE: a house is in the way although its middle is high above the cut. (The game tells the middle and the size of the box round it; should it tell
    -- two corners, that is understood as well. A part that has no size at all is only the bag the others are in, and that may have stayed behind where the thing was spawned: it does not count)
    function V.extent(parts, spread)                  -- (it asks six of the parts: the first ones, or, spread, some from everywhere)
        local x0, x1, y0, y1 = 1e9, -1e9, 1e9, -1e9
        local all = seqLen(parts)
        local n = min(all, 6)
        local bx, by
        local known = false                                 -- (has the game told any size?)
        for j = 1, n do
            local i = (spread and n > 1) and 1 + floor((j - 1) * (all - 1) / (n - 1) + 0.5) or j
            local x, y = getPos(parts[i])
            if x then
                local a, b, c, d = call(parts[i], "getBounds")
                local hw, hh = 0.25, 0.25
                if fin(a) and fin(b) and fin(c) and fin(d) then
                    known = true
                    if abs(x - a) + abs(y - b) <= abs(x - (a + c) / 2) + abs(y - (b + d) / 2) then x, y, hw, hh = a, b, abs(c) / 2, abs(d) / 2
                    else x, y, hw, hh = (a + c) / 2, (b + d) / 2, abs(c - a) / 2, abs(d - b) / 2 end
                else
                    a, b = call(parts[i], "getSize")
                    if fin(a) and fin(b) then
                        known = true
                        local t = call(parts[i], "getAngle")
                        t = fin(t) and t * D2R or 0
                        hw, hh = (abs(a * cos(t)) + abs(b * sin(t))) / 2, (abs(a * sin(t)) + abs(b * cos(t))) / 2
                    end
                end
                if hw < 0.004 and hh < 0.004 then bx, by = bx or x, by or y
                else x0, x1, y0, y1 = min(x0, x - hw), max(x1, x + hw), min(y0, y - hh), max(y1, y + hh) end
            end
        end
        if x1 < x0 and bx then return bx - 0.25, bx + 0.25, by - 0.25, by + 0.25, known end
        return x0, x1, y0, y1, known
    end
    -- Never taken: the floor he stands on, what lies deeper than his feet, what is as big as the map, and what has no size at all and cannot be dragged: that is a part of the map. (But a loose piece of a body, and any loose thing that is not a floor and not right
    -- under him, may lie as deep as a living can stand: he may be standing on a box, and the weapons lie on the ground)
    local function thingInWay(parts, piece)
        local x0, x1, y0, y1, known = V.extent(parts)
        local wide, C = x1 - x0, CONFIG
        if wide < 0 or max(wide, y1 - y0) > C.WHITE_HUGE then return false end
        if not known then
            local dr = call(parts[1], "isDraggable")
            if dr == 0 or dr == false then return false end
        end
        if y1 < V.feet + (wide > 4 and 0.35 or wide > 2.5 and 0.08 or 0.02) then
            if y1 < V.y + C.WHITE_HIGH[1] then return false end
            if not piece and (wide > 2.5 or x0 < V.x + 0.4 and x1 > V.x - 0.4 or truthy(call(parts[1], "isFrozen"))) then return false end
        end
        if V.ball then return (V.x - clamp(V.x, x0, x1)) ^ 2 + (V.y - clamp(V.y, y0, y1)) ^ 2 < V.ball ^ 2 end
        return x1 > V.x - C.WHITE_FAR and x0 < V.x + C.WHITE_FAR and y0 < V.y + C.WHITE_HIGH[2]
    end
    local function addOne(rid, R, parts, x, y, hidden, piece)
        if piece then
            if V.pieces >= CONFIG.WHITE_PIECES then return end
            V.pieces = V.pieces + 1
        elseif V.n - V.pieces >= CONFIG.WHITE_MOST then return end
        V.n = V.n + 1
        local q = { rid = rid, R = R, parts = parts, x = x, y = y, d = V.ball and sqrt((x - V.x) ^ 2 + (y - V.y) ^ 2) or abs(x - V.x), hidden = hidden, quiet = hidden, piece = piece, look = {}, k = 0 }
        V[V.n] = q
        for i = 1, seqLen(parts) do V.have[parts[i]._id] = true end
        if R then K.hold(R, V.till - S.t) end               -- (nobody gets away)
        return q
    end
    -- from him outwards, all of them (safeSort takes no more than 64)
    function V.sort()
        local gap, again = V.n, true
        while gap > 1 or again do
            gap, again = max(1, floor(gap / 1.3)), false
            for i = 1, V.n - gap do
                local p, q = V[i], V[i + gap]
                if q.d < p.d then V[i], V[i + gap] = q, p; again = true end
            end
        end
        V.dk = 1
    end
    -- a piece of a body by itself: that part and whatever hangs on it
    function V.limb(id)
        local parts, i = { ent(id) }, 1
        while parts[i] and i <= CONFIG.MAX_PARTS do
            local l = call(parts[i], "getChildren")
            for k = 1, min(seqLen(l), 16) do
                local c = idOf(l[k])
                if c and c ~= 0 and not V.have[c] and not S.own[c] then V.have[c] = true; parts[seqLen(parts) + 1] = ent(c) end
            end
            i = i + 1
        end
        return parts
    end
    -- NOBODY CAN SEE IT: a block through which another creature is hurt, a sensor. (What was never painted is transparent and black in the game's files, 0, 0, 0, 0, although it can be seen as
    -- well as anything, a gun for example. So only a real colour that was made transparent counts)
    function V.unseen(parts)
        for i = 1, min(seqLen(parts), 4) do
            local see = call(parts[i], "isVisible")
            if see ~= 0 and see ~= false then
                local r, g, b, a = call(parts[i], "getColor")
                if not (fin(a) and a < 0.05 and fin(r) and fin(g) and fin(b) and r + g + b > 0.05) then return false end
            end
        end
        return parts[1] ~= nil
    end
    -- OTHER CREATURES MADE FROM SAVES (Verity, the Headless Horsemen, a second Yoru ...) GO AS A WHOLE: as soon as anything of them that can be seen is in the way, all their pictures go, wherever
    -- they are waiting, and then the chip that moves them, with the sounds, sensors and buttons that lie round it.
    -- Mine write down which pictures are theirs (shared.<name>_claims, with a key for each creature). Which table is it, which key, and how does the name begin?
    function V.owner(id)
        for k, t in pairs(shared) do
            if type(t) == "table" and type(k) == "string" then
                local p = string.find(k, "_claims", 1, true)
                local c = nil
                if p then c = t[id] end
                if c ~= nil then
                    if type(c) == "table" then c = c.key end
                    return t, c or 0, string.sub(k, 1, min(p - 1, 5))
                end
            end
        end
        return nil
    end
    function V.crewOf(id)
        if type(shared) ~= "table" then return nil end
        local ok, t, key, word = pcall(V.owner, id)
        if ok then return t, key, word end
        return nil
    end
    -- V.crews: such creatures, and where they are; V.crewN: for so many of them the chip has been looked for; V.out: those that are not in the way; V.odd: pictures in the way that are nobody's I
    -- know (somebody else's creature); V.outN: how many of those are not in the way; V.gear: machines and hidden things in the way (or round a chip); V.gearOf: their numbers; V.chips: all chips
    -- that are not his; V.off: chips he has switched off
    function V.fresh()
        V.crews, V.crewN, V.out, V.outN, V.odd, V.gear, V.gearOf, V.chips, V.off, V.dk = {}, 0, {}, 0, { n = 0, x = 0, y = 0 }, {}, {}, {}, {}, 1
        -- (what the things are called that his own pictures are painted on: so are those of others)
        V.paint = S.allCar[1] and lowName(S.allCar[1].e) or nil
        -- (his own devices are known by their wires. One of them may not be named by the game just now: then nothing is touched that is called like it)
        V.unsure = K.ownDevices()
    end
    function V.takeCrew(t, key, word, x, y)
        local parts, n, all = nil, 0, 0
        local function add()
            local q = parts and addOne(parts[1]._id, nil, parts, x, y, false, false)
            if q then q.crew, q.claims, q.quiet = true, t, n % 2 == 1; n = n + 1 end
            parts = nil
        end
        for id, c in pairs(t) do
            if type(c) == "table" then c = c.key end
            if (c or 0) == key and not S.own[id] and not V.have[id] and all < 600 then
                all = all + 1
                parts = parts or {}
                parts[seqLen(parts) + 1] = ent(id)
                V.have[id] = true
                if seqLen(parts) >= 20 then add() end
            end
        end
        add()
        V.out[key] = nil
        if all >= 8 then V.crews[seqLen(V.crews) + 1] = { x = x, y = y, word = word } end
    end
    -- A MACHINE: a chip ("chip"), or something a chip works with ("gear"): a trigger, a sound, a sensor, a panel with buttons
    function V.machine(id, nm)
        BUD.n = BUD.n + 2
        if type(chip) == "table" and type(chip.has) == "function" then
            local ok, v = pcall(chip.has, id)
            if ok and truthy(v) then return "chip" end
        end
        nm = nm or lowName(ent(id))
        if string.find(nm, "chip", 1, true) or string.find(nm, "lua", 1, true) then return "chip" end
        if containsAny(nm, CONFIG.WHITE_GEAR) then return "gear" end
        if uicontrol and uicontrol.getElements then
            local ok, v = pcall(uicontrol.getElements, id)
            if ok and type(v) == "table" and v[1] ~= nil then return "gear" end
        end
        return nil
    end
    function V.aside(id, parts, x, y, hidden)               -- (it is in the way, but does it belong to a creature that is not? See decide)
        if V.gearOf[id] then return end
        local g = { id = id, parts = parts, x = x, y = y, hidden = hidden, way = parts ~= nil }
        V.gear[seqLen(V.gear) + 1] = g; V.gearOf[id] = g
    end
    -- the third time through the list: which chips are there, and what lies round them?
    function V.gearLook(id, e)
        if S.gone[id] or V.crewOf(id) then return 0 end
        if rootIdOf(id) ~= id then return 1 end
        local x, y = getPos(e)
        if not x then return 1 end
        local kind = V.machine(id, nil)
        if kind == "chip" then
            local title = ""
            if type(chip) == "table" and type(chip.getName) == "function" then
                BUD.n = BUD.n + 1
                local ok, v = pcall(chip.getName, id)
                if ok and type(v) == "string" then title = string.lower(v) end
            end
            V.chips[seqLen(V.chips) + 1] = { id = id, x = x, y = y, title = title }
        elseif not V.gearOf[id] then
            V.one = V.one or {}
            V.one[1] = e
            if kind or V.unseen(V.one) then V.aside(id, nil, x, y, not kind) end
        end
        return 4
    end
    function V.goes(g, c, isChip)
        if g.done then return end
        g.done = true
        local parts = g.parts
        if not parts then local _, p = collectParts(ent(g.id), CONFIG.MAX_PARTS); parts = p end
        for i = 1, seqLen(parts) do if S.own[parts[i]._id] then return end end
        local q = addOne(g.id, nil, parts, c and c.x or g.x, c and c.y or g.y, g.hidden, false)
        if not q then return end
        q.crew, q.quiet = true, c ~= nil or g.hidden
        if isChip then
            q.d = q.d - 0.01                                -- (the chip goes first: then nothing asks for the pictures any more. And from now on it does nothing)
            if CONFIG.WHITE_DELETE and type(chip) == "table" and type(chip.setActivation) == "function" then
                V.off[seqLen(V.off) + 1] = g.id
                BUD.n = BUD.n + 1; pcall(chip.setActivation, g.id, 0)
            end
        end
    end
    -- WHOSE CHIP IS WHOSE? The game does not tell. It is the one that has the creature's name, or else the nearest one. Its machines go with it. The other machines in the way go, too, unless they
    -- may belong to a creature that is somewhere else: that one would only freeze where it is
    function V.decide()
        local far, H, G = CONFIG.WHITE_GEAR_AT, V.chips, V.gear
        for i = V.crewN + 1, seqLen(V.crews) do
            local c, best, bd = V.crews[i], nil, 1e9
            for k = 1, seqLen(H) do
                local h = H[k]
                if not h.of then
                    local d = abs(h.x - c.x) + abs(h.y - c.y)
                    if c.word and c.word ~= "" and string.find(h.title, c.word, 1, true) then d = d - 1e6 end
                    if d < bd then best, bd = h, d end
                end
            end
            if best then best.of = c end
        end
        V.crewN = seqLen(V.crews)
        local others = V.outN >= 4 and V.odd.n < 4
        for _ in pairs(V.out) do others = true end
        for k = 1, seqLen(H) do
            local h = H[k]
            local g = V.gearOf[h.id]
            if g then g.isChip = true end
            if not h.of and g and g.way and not others then h.of = g end
            if h.of then
                g = g or h
                V.goes(g, h.of ~= g and h.of or nil, true)
            end
        end
        for i = 1, seqLen(G) do
            local g, best, bd = G[i], nil, far
            if not g.isChip and not g.done then
                for k = 1, seqLen(H) do
                    local h = H[k]
                    local d = sqrt((h.x - g.x) ^ 2 + (h.y - g.y) ^ 2)
                    if d < bd then best, bd = h, d end
                end
                local with = best and best.of or nil
                for k = 1, seqLen(V.crews) do local c = V.crews[k]; if abs(c.x - g.x) < 3 and abs(c.y - g.y) < 3 then with = with or c end end
                if with then V.goes(g, with ~= g and with or nil) elseif g.way and not best then V.goes(g) end
            end
        end
    end
    -- the whole map is to be looked through (once more). What was cut off since then is something of its own now
    function V.lookAnew()
        for i = 1, seqLen(V.gear) do local g = V.gear[i]; if not g.done then V.seen[g.id] = nil; for k = 1, seqLen(g.parts) do V.have[g.parts[k]._id] = nil end end end
        V.gear, V.gearOf, V.chips, V.out, V.outN = {}, {}, {}, {}, 0
        K.rootsAnew()
        MAP.list, MAP.i, MAP.round, MAP.all = K.mapList(), 0, 1, nil
    end
    -- THE LIST IS THROUGH. Second round: what his trigger has noticed, should the list have left something out. Third round: the list again, for the chips, if there is a creature or a machine in the way
    function V.nextRound()
        if MAP.round == 1 then
            MAP.round, MAP.all = 2, MAP.list
            local t, n = {}, 0
            for id, O in pairs(S.life.objs) do if not O.gone and not V.seen[id] and not V.have[id] then n = n + 1; t[n] = id end end
            if n > 0 then MAP.list, MAP.i = t, 0; return true end
        end
        if MAP.round == 2 then
            MAP.round = 3
            local o = V.odd
            if o.n >= 4 and not o.told then o.told = true; V.crews[seqLen(V.crews) + 1] = { x = o.x / o.n, y = o.y / o.n } end
            if seqLen(V.crews) > V.crewN or seqLen(V.gear) > 0 then MAP.list, MAP.i = MAP.all, 0; return true end
            return false
        end
        V.decide()
        return false
    end
    -- one thing of the list. It gives back how much work that was
    function V.look1(id, e)
        local C, x, y = CONFIG, getPos(e)
        if not x then return 1 end
        local t, key, word = V.crewOf(id)
        if t and key ~= S.key and inWay(x, y) and not V.picture(e) then t = nil end          -- (an old mark: that is something new)
        if t then
            -- (his own, whatever happened to it. Just after his chip was started again they still have the old key)
            if key == S.key or word == "yoru" and (S.nCar or 0) < TOTAL_CAR then return 0 end
            local see = C.WHITE_THINGS and inWay(x, y) and call(e, "isVisible")
            if see and see ~= 0 or see == nil then V.takeCrew(t, key, word, x, y) else V.out[key] = true end
            return 2
        end
        local far, high = (V.ball or C.WHITE_FAR) + C.WHITE_HUGE / 2, C.WHITE_HUGE / 2 + 3
        local near = abs(x - V.x) < far and abs(y - V.y) < high
        if not near then                                    -- (is it only the empty bag that has stayed so far away?)
            local l = call(e, "getChildren")
            local k = type(l) == "table" and l[1] ~= nil and idOf(l[1])
            local cx, cy
            if k then cx, cy = getPos(ent(k)) end
            near = cx and abs(cx - V.x) < far and abs(cy - V.y) < high
            if not near then
                if V.paint and lowName(e) == V.paint and truthy(call(e, "isFrozen")) then V.outN = V.outN + 1 end
                return 2
            end
        end
        local rid = rootIdOf(id)
        if not rid or S.own[rid] then return 1 end
        local work = 1
        if not V.seen[rid] and (rid == id or getPos(ent(rid))) then
            work = 5                                        -- (a look at a whole body is a dozen calls)
            local what, parts, _, nm = K.classify(rid, false, true)
            for i = 1, seqLen(parts) do V.have[parts[i]._id] = true end
            if what == "living" then
                local cx, cy = getPos(parts[2] or parts[1])
                if cx then x, y = cx, cy end
                -- (one that is not in the way may still come into it: newcomers in 39)
                if inWay(x, y) then V.seen[rid] = what; addOne(rid, { rid = rid, parts = parts, core = parts[2] or parts[1], x = x, y = y }, parts, x, y) end
            else
                V.seen[rid] = what
                if what == "obj" and C.WHITE_THINGS and parts[1] and not containsAny(nm, C.WHITE_SPARE) and not containsAny(nm, V.unsure) then
                    local piece = containsAny(nm, C.BODY_WORDS)
                    local odd = nm == V.paint and seqLen(parts) <= 3 and truthy(call(parts[1], "isFrozen"))
                    if thingInWay(parts, piece) then
                        local hidden = V.unseen(parts)
                        if hidden or V.machine(rid, nm) then V.aside(rid, parts, x, y, hidden)
                        else
                            addOne(rid, nil, parts, x, y, false, piece)
                            if odd then local o = V.odd; o.n, o.x, o.y = o.n + 1, o.x + x, o.y + y end
                        end
                    elseif odd then V.outN = V.outN + 1 end
                end
            end
        end
        -- (a part that has come off, but still tells the name of the body it belonged to, or one of the many parts of something very big: it is taken by itself)
        if rid ~= id and not V.have[id] and V.seen[rid] ~= "never" and C.WHITE_THINGS then
            local piece = K.nameHas(id, C.BODY_WORDS)
            if piece or V.seen[rid] then
                V.have[id] = true
                local parts = V.limb(id)
                if thingInWay(parts, piece) then addOne(id, nil, parts, x, y, false, piece) end
                work = work + 2
            end
        end
        return work
    end
    local function lookAtMap()
        local l = MAP.list
        if not l then return end
        local asked, C = 0, CONFIG
        for _ = 1, 60 do                                    -- (most of the list are his own pictures: they cost nothing)
            if asked >= C.WHITE_LOOK or over() then return end
            local v = l[MAP.i + 1]
            if v == nil then
                if not V.nextRound() then MAP.list, MAP.all = nil, nil end
                return
            end
            MAP.i = MAP.i + 1
            local id = idOf(v)
            if id and id ~= 0 and not S.own[id] then
                if MAP.round == 3 then asked = asked + V.gearLook(id, toEntity(v))
                elseif not V.have[id] then asked = asked + V.look1(id, toEntity(v)) end
            end
        end
    end
    -- all of them are made black, a few parts in each picture (nobody sees it: his face fills the screen), and are taken to the front. When the world turns white they are what is seen
    -- (in his last attack they keep their colours: they stand in the light of the cuts). V.dk: all before this one are done
    local FRONT = 7920
    local function darken()
        local n = 0
        for i = V.dk or 1, V.n do
            local q = V[i]
            while not q.hidden and not q.done and q.k < seqLen(q.parts) do
                if n >= CONFIG.WHITE_LOOK or over() then return end
                q.k, n = q.k + 1, n + 1
                local p, j, w = q.parts[q.k], (q.k - 1) * 6, q.look
                w[j + 1], w[j + 2] = call(p, "getSortingLayer")
                if not V.ball then
                    local r, g, b, a = call(p, "getColor")
                    if fin(r) and fin(g) and fin(b) and fin(a) and a < 0.05 and r + g + b < 0.05 then r, g, b, a = 1, 1, 1, 1 end          -- (never painted, see unseen)
                    w[j + 3], w[j + 4], w[j + 5], w[j + 6] = r, g, b, a
                end
                if fin(w[j + 3]) then call(p, "setColor", 0, 0, 0, fin(w[j + 6]) and w[j + 6] or 1) end
                if fin(w[j + 2]) then call(p, "setSortingLayer", "Default", FRONT + clamp(w[j + 2], -8, 8)) end
            end
            if i == (V.dk or 1) then V.dk = i + 1 end
        end
    end
    -- they look as they did before (it was interrupted, or nobody is to be deleted)
    local function undarken(q)
        for k = 1, q.k do
            local p, j, w = q.parts[k], (k - 1) * 6, q.look
            if p and not S.gone[p._id] then
                if fin(w[j + 3]) then call(p, "setColor", w[j + 3], w[j + 4], w[j + 5], fin(w[j + 6]) and w[j + 6] or 1) end
                if fin(w[j + 2]) then call(p, "setSortingLayer", w[j + 1] or "Default", w[j + 2]) end
            end
        end
        q.k = 0
    end
    -- (it was interrupted: the chips he had switched off go on)
    function V.wakeUp()
        for i = 1, seqLen(V.off) do if not S.gone[V.off[i]] then BUD.n = BUD.n + 1; pcall(chip.setActivation, V.off[i], 1) end end
        V.off = {}
    end
    -- THIS ONE GOES NOW: its kind is not to come back (40), and every part of it is deleted
    function V.away(v)
        V.forbid(v)
        if v.R then K.erase(v.R)
        else
            local O = S.life.objs[v.rid]
            if O then O.gone = true end
            deleteAll(v.rid, v.parts, v.claims)
        end
    end
    -- HIS FACE: the picture is where his head really is, and as big. When the camera cannot get there (the game does not let it so near, it follows something, or you have switched it
    -- off), the picture goes to the middle of the screen and grows until it fills it. g = 0..1
    local Fc = { c = nil, x = 0, y = 0, m = 1 }
    local function faceOff() if Fc.c then give(Fc.c); Fc.c = nil end end
    local function faceAt(A, g, dx, col, zoom)
        if not Fc.c then Fc.c = take("face"); if not Fc.c then return end end
        local E = EFFECT.face
        local cx, cy, z = K.camSee()
        local m0 = E.px * PXM / TEXEL
        local x, y, m = A.fx, A.fy, m0
        if cx then
            local m1 = 2 * z / (E.tall * TEXEL)
            if abs(m1 / m0 - 1) > 0.12 or max(abs(cx - x), abs(cy - y)) > z * 0.25 then m = m0 * (m1 / m0) ^ g; x, y = lerp(x, cx, g), lerp(y, cy, g) end
        end
        m = m * (zoom or 1)
        Fc.x, Fc.y, Fc.m = x, y, m * TEXEL
        sprScale(Fc.c, m * A.dir, m)
        sprMove(Fc.c, x + dx * E.px * PXM * A.dir * (m / m0), y, 0)
        sprColor(Fc.c, col[1], col[2], col[3], 1)
        sprShow(Fc.c)
    end
    local function onFace(A, u, v)                          -- (a pixel of that picture, in the world)
        local E = EFFECT.face
        return Fc.x + A.dir * (u - E[1] / 2) * Fc.m, Fc.y + (E[2] / 2 - v) * Fc.m
    end
    -- the camera on its way from one place to the other: k = 0..1. What it shows grows evenly, and the point it goes to stays where it is in the picture
    local function glide(k, x0, y0, z0, x1, y1, z1)
        k = clamp(k, 0, 1)
        local z = z0 * (z1 / z0) ^ k
        local w = (abs(z0 - z1) < 0.02) and 1 - k or (z - z1) / (z0 - z1)
        K.camTo(x1 + (x0 - x1) * w, y1 + (y0 - y1) * w, z)
    end
    -- THE LOOK OF THE CUT: the world is white, and whatever is in it is black. Only the cut is white, too: what shows it are its thin, torn, black edges. No picture is loaded only for this:
    -- he is hidden meanwhile, so the whirl round his feet and his cuts are free. They are borrowed, made black, and given back. One bundle of light, far behind everything, is the white
    -- world, and the picture of the darkness, drawn out long and narrow, is the edge of the cut.
    -- Each one: the picture, where (metres, in front of him and up), its angle, how wide and how high, how far it goes meanwhile, how much it grows, from when to when
    V.LOOK = {
        -- the way his sword went
        { "whirlF1", 0.5, 0.22, 2, 6.4, 0.9, 0, 0, 0.18, 0.04, 1.22 }, { "whirlB1", 0.2, 0.34, 4, 5.6, 1.1, 0, 0, 0.18, 0.04, 1.16 },
        { "arc", 0.9, 1.5, 38, 2.1, 4.4, 0.2, 0.1, 0.08, 0, 1.26 }, { "arc", -0.9, 0.9, 205, 1.3, 2.7, -0.2, 0, 0.08, 0.08, 1.18 },
        -- flakes in the air
        { "shards", 2.2, 5.0, 24, 4.6, 3.4, 0.4, -0.5, 0.12, 0.30, 1.22 },
    }
    -- a value along the time: { time, value, time, value, ... }, soft in between
    V.WAY = { thick = { 0, 1, 0.10, 0.84, 0.26, 0.55, 0.44, 0.24, 0.60, 0.02, 0.70, 0 }, close = { 0, 1, 1.12, 1, 1.28, 0 }, wipe = { 0, 1, 0.20, 0.72, 0.45, 0.26, 1, 0 } }
    function V.along(t, P)
        for i = 3, 99, 2 do
            local t1 = P[i]
            if not t1 then return P[i - 1] end
            if t < t1 then return lerp(P[i - 1], P[i + 1], easeIO((t - P[i - 2]) / (t1 - P[i - 2]))) end
        end
    end
    V.lk = { burn = 0 }                                     -- (what is borrowed at the moment)
    function V.lend(kind, order)                            -- (order: it lies in another depth as long as it is borrowed)
        local c = take(kind)
        if c and order then c.lent = true; BUD.n = BUD.n + 1; ecall(c.e, "setSortingLayer", "Default", order) end
        return c
    end
    function V.back(c)
        if c.lent then c.lent = nil; BUD.n = BUD.n + 1; ecall(c.e, "setSortingLayer", "Default", c.ord) end
        give(c)
    end
    function V.lookOff(all)                                 -- (all = false: the white world stays, it fades by itself)
        local Lk = V.lk
        for i = 1, seqLen(V.LOOK) do local q = V.LOOK[i]; if q.c then V.back(q.c); q.c = nil end end
        for i = 1, 6 do local q = Lk[i]; if q then V.back(q.c); Lk[i] = nil end end
        if Lk.cut then V.back(Lk.cut); Lk.cut = nil end
        if all and Lk.pale then V.back(Lk.pale); Lk.pale = nil end
    end
    -- the white world fills the screen, behind everything (g = how light, al = how much of it). front: before everything
    function V.pale(A, g, al, front)
        local Lk = V.lk
        local c = Lk.pale
        if not c then
            c = V.lend("beam", front and 9126 or 7890); Lk.pale, Lk.front = c, front
            if not c then return end
        elseif Lk.front ~= front then Lk.front = front; ecall(c.e, "setSortingLayer", "Default", front and 9126 or 7890) end
        local x, y, h = K.camSee()
        local wx, wy = 0, 0
        if x then
            -- (somebody pulls at the camera, or the game does not let it go so far: then it fills both, what is seen now and what is to be seen next)
            local gx, gy, gz = K.camGoal()
            if gx then wx, wy = abs(gx - x) / 2, abs(gy - y) / 2; x, y, h = (gx + x) / 2, (gy + y) / 2, max(h, gz) end
            h = max(h, A.cam and A.zz or 0) * 1.04
        else x, y, h = A.x, A.y + 3, 8 end
        -- (that picture is solid 3.8 metres to each side and 0.46 up and down, times its size; further out there are slits in it)
        if c.px and abs(x - c.px) < 0.5 and abs(y - c.py) < 0.3 then x, y = c.px, c.py end
        K.fine(c, x, y, 0, (2.3 * h + 1.5 + wx) / 3.8, (h + 0.5 + wy) / 0.46, g, g, g * 0.985, al)
    end
    -- somebody is gone: what he was is black ink, and the wind of the cut blows it away. d = which way, m = how big (1 = a melon)
    function V.burn(x, y, d, m)
        local Lk = V.lk
        Lk.burn = Lk.burn % 6 + 1
        local q = Lk[Lk.burn]
        if q and S.t - q.t < 0.20 then return end
        if not q then local c = V.lend("flow" .. Lk.burn); if not c then return end; q = { c = c }; Lk[Lk.burn] = q end
        -- (whoever stands on the ground: the straight lower edge of that picture is hidden in the ground)
        q.low = y - V.feet < 1.3 * m
        q.x, q.y, q.t, q.d, q.m, q.turn = x - d * 0.35 * m, q.low and V.feet - 0.42 * m or y, S.t, d, m, q.low and rand(52, 64) or rand(66, 84)
    end
    -- t: seconds since the cut
    function V.look(A, t)
        local C, x, y, f, B, Lk = CONFIG, A.x, A.y, A.dir, A.big, V.lk
        t = (t < C.WHITE_BLACK) and t * 0.50 / C.WHITE_BLACK or 0.50 + (t - C.WHITE_BLACK) * 0.78 / C.WHITE_WHITE
        V.pale(A, C.WHITE_WORLD, 1, false)
        -- THE CUT: a brush full of light, thinner and thinner, until it closes; and right behind it its black edges. (That picture is solid 3.54 metres up and down, times its size, its middle
        -- 0.166 above the picture's, and 3.13 to each side)
        local L, M, E = C.WHITE_LINE, C.WHITE_MIDDLE, EFFECT.wcut
        local a, cl = -C.WHITE_SLANT * f, V.along(t, V.WAY.close)
        local cx, cy, th = x + f * M[1] * B, y + M[2] * B, lerp(L[3], L[2], V.along(t, V.WAY.thick)) * B * (1 + 0.05 * sin(S.t * 83)) * (0.1 + 0.9 * cl)
        if not Lk.cut then Lk.cut = V.lend("wcut") end
        if Lk.cut then K.fine(Lk.cut, cx, cy, a, f * L[1] * B / (E.long * TEXEL), th / (E.high * TEXEL), 1, 1, 1, (cl > 0.03) and 1 or 0) end
        local s, w = (th * C.WHITE_EDGE[1] + C.WHITE_EDGE[2] * B * (0.2 + 0.8 * cl)) / 3.54, a * D2R
        K.ink(cx + sin(w) * 0.166 * s, cy - cos(w) * 0.166 * s, f * L[1] * 1.25 * B / 6.26, s, min(1, cl * 2), a)
        for i = 1, seqLen(V.LOOK) do
            local q = V.LOOK[i]
            local k = (t - q[10]) / (q[11] - q[10])
            if k >= 0 and k < 1 then
                if not q.c then q.c = V.lend(q[1]) end
                if q.c then
                    local E, o = EFFECT[q[1]], 1 - (1 - k) ^ 2
                    local s1 = B * (1 + q[9] * o)
                    K.fine(q.c, x + f * (q[2] + q[7] * o) * B, y + (q[3] + q[8] * o) * B, q[4] * f, f * q[5] * s1 / (E[1] * TEXEL), q[6] * s1 / (E[2] * TEXEL), 0.03, 0.03, 0.03,
                        clamp((t - q[10]) / 0.05 + (q[10] == 0 and 1 or 0), 0, 1) * (1 - k * k))
                end
            elseif q.c then V.back(q.c); q.c = nil end
        end
        -- those who are blown away
        for i = 1, 6 do
            local q = Lk[i]
            if q then
                local k = (S.t - q.t) / 0.50
                if k >= 1 then V.back(q.c); Lk[i] = nil
                else
                    local E1, o, r = EFFECT.flow1, 1 - (1 - k) ^ 2, q.turn * D2R
                    local long = q.m * lerp(2.6, 5.2, o)            -- (the flames in that picture point up and fill two thirds of it: now they point away from him)
                    local go = q.low and long * 0.5 or long * 0.28 + 0.5 * o
                    K.fine(q.c, q.x + q.d * (go * sin(r) + 0.5 * o), q.y + go * cos(r), -q.d * q.turn, q.m * lerp(4.4, 1.8, o) / (E1[1] * TEXEL), long / (E1[2] * TEXEL), 0.03, 0.03, 0.03, 1 - k * k)
                end
            end
        end
    end
    function K.whiteOff(A)                                  -- (it is over, or it was interrupted: everything is as it was)
        faceOff(); V.lookOff(true)
        if A.fig then A.fig.life = 0; A.fig = nil end
        for i = V.n, 1, -1 do
            local q = V[i]
            if q.k > 0 and not q.done then undarken(q) end
            if q.R then K.letGo(q.R) end
            V[i] = nil
        end
        V.wakeUp()
        V.n, V.pieces, V.seen, V.have, V.gear, MAP.list, MAP.all = 0, 0, {}, {}, {}, nil, nil
        K.night(0, 0, nil, 0.3); K.camBack(0.35)
        for i = 1, seqLen(S.big) do local q = S.big[i]; if q.kind == "wcut" then q.life = min(q.life, S.t - q.t0 + 0.05) end end
        S.shade = 1
        K.fire((S.phase == 2 and not S.down) and 1 or 0)
    end
    function K.askWhite(R)
        if S.phase == 2 then K.startWhite(R)
        else K.glitch(0.7); playCues(CONFIG.CUE_GLITCH); log("[Yoru] WHITE CUT: only in his second phase") end
    end
    function K.startWhite(R)
        local dir, C, x, y = S.face, CONFIG, S.A.x, S.A.y
        if not S.auto and abs(S.wantVx or 0) > 0.05 then dir = (S.wantVx > 0) and 1 or -1
        elseif R and R.x and abs(R.x - x) > 0.3 then dir = (R.x > x) and 1 or -1 end
        K.turnNow(dir)
        local all = C.WHITE_NEAR + C.WHITE_FACE + C.WHITE_FLASH + C.WHITE_BLACK + C.WHITE_WHITE
        V.wipeOff()                                         -- (40: it needs those pictures itself)
        local A = { kind = "white", t0 = S.t, still = true, faces = true, dir = dir, phase = "near", x = x, y = y, j = 0 }
        S.act = A
        S.cd.white = S.t + C.WHITE_COOLDOWN + all + C.WHITE_BACK
        if not S.sword then K.swordOut(true); playCues(C.CUE_DRAWN) end
        K.night(1, all + 1.5, "black", C.WHITE_NEAR * 0.7)
        K.glitch(1.2); K.fire(1.2)
        K.hushSound(0); playCues(C.CUE_WHITENEAR)
        -- everybody it knows cannot move any more; then the rest of the map is looked through
        V.x, V.y, V.feet, V.till, V.seen, V.have, V.n, V.pieces, V.ball = x, y + C.WHITE_AT, y, S.t + all + 0.4, {}, {}, 0, 0, nil
        V.fresh()
        for _, R1 in pairs(S.life.roots) do
            if R1.x and not R1.gone and inWay(R1.x, R1.y) then V.seen[R1.rid] = true; addOne(R1.rid, R1, R1.parts, R1.x, R1.y, false, R1.piece) end
        end
        V.lookAnew(); V.banSeed()
        A.cam = K.camTake(all + C.WHITE_BACK + 1)
        S.n.whites = (S.n.whites or 0) + 1
    end
    function K.whiteStep(A)
        local C, q, E = CONFIG, S.t - A.t0, EFFECT.face
        local x, y, f = A.x, A.y, A.dir
        if A.phase == "near" then
            -- HE RAISES THE SWORD upright before his face; and the camera goes to it
            local k = easeIO(q / (C.WHITE_NEAR * 0.75))
            T.quick = 2.8
            K.stance(26, -34, 12, 6, k)
            local W = C.WHITE_POSE
            T.a1, T.r1, T.b, T.gk, T.head = W[1], W[2], W[3], 1, W[4]
            T.a2, T.r2, T.gs = lerp(T.a2, -22, k), lerp(T.r2, 62, k), 0
            lookAtMap()
            if J.nx then
                -- (where the middle of the close-up is: it is that picture that tells where in it his neck is)
                local nx, ny = K.W(J.nx, J.ny)
                local m = E.px * PXM
                A.fx, A.fy, A.fz = nx + f * (E[1] / 2 - E.neck[1]) * m, ny + (E.neck[2] - E[2] / 2) * m, E.tall * m / 2
                local c0 = A.cam
                if c0 then glide(easeIO(q / C.WHITE_NEAR), c0.x, c0.y, c0.z, A.fx, A.fy, A.fz) end
            end
            if q < C.WHITE_NEAR or not A.fx then return end
            A.phase, A.p0 = "face", S.t                     -- (and in the same picture his face is there)
            S.hidden = true
            playCues(C.CUE_WHITEFACE)
        end
        if A.phase == "face" then
            q = S.t - A.p0
            local F = C.WHITE_FACE
            lookAtMap(); if not MAP.list or q > F * 0.4 then darken() end
            -- it creeps still nearer. In the first moment the picture is torn: red to one side, light blue to the other
            local near = 1 - 0.09 * q / F
            if A.cam then K.camTo(A.fx, A.fy, A.fz * near) end
            local n = floor(q / 0.034)
            if n < 4 and C.GLITCH > 0 then faceAt(A, min(1, q / 0.10), (n % 2 == 0) and -3 or 3, (n % 2 == 0) and C.WHITE_TORN[1] or C.WHITE_TORN[2])
            else faceAt(A, min(1, q / 0.10), 0, WHITE) end
            -- THE LIGHT runs up the blade to where his eye is mirrored in it. Then a thin line of light goes through his eye, from edge to edge
            local L0, L1 = F * 0.26, F * 0.50
            if q >= L0 and q < L1 then
                local k = ((q - L0) / (L1 - L0)) ^ 1.6
                if S.t > (A.glT or 0) then
                    A.glT = S.t + 0.028
                    local gx, gy = onFace(A, lerp(E.blade[1], E.blade[3], k), lerp(E.blade[2], E.blade[4], k))
                    K.cutLine(gx, gy, 0, E[2] * Fc.m * lerp(0.25, 0.55, k), 0.085, 0, 0.30, WHITE)
                end
            elseif q >= L1 and not A.eye then
                A.eye = true
                local gx, gy = onFace(A, E.eye[1], E.eye[2])
                local h = E[2] * Fc.m
                K.white(gx, gy, h * 5, h * 0.011, F * 0.40, 0.07)
                K.cutLine(gx + 0.02 * h, gy, 0, h * 0.9, 0.20, 0, 0.20, WHITE); K.cutLine(gx, gy, 90, h * 0.55, 0.16, 0, 0.20, WHITE)
                playCues(C.CUE_WHITEEYE)
            end
            if not A.quiet and q > F * 0.80 then A.quiet = true; K.hushSound(F * 0.2) end        -- (nothing can be heard)
            if q < F then return end
            -- NOW: the screen is white, for three pictures
            if not A.now then
                A.now = true
                local _, _, h = K.camSee()
                A.zz = max(C.WHITE_ZOOM, A.cam and A.cam.z * 1.15 or 0)
                A.big = A.cam and A.zz / 4.9 or clamp((h or 4.9) / 4.9, 0.7, 2.5)       -- (everything is drawn for a picture that is 4.9 metres high to each side)
                A.zx, A.zy = x + f * 1.8 * A.big, y + C.WHITE_LOOK_AT * A.zz / C.WHITE_ZOOM
                for i = 1, seqLen(S.big) do local b = S.big[i]; if b.kind == "wcut" then b.life = 0 end end
                K.hushSound(0)
                playCues(C.CUE_WHITE)
            end
            V.pale(A, 1, 1, true)
            if q < F + C.WHITE_FLASH then return end
            A.phase, A.p0 = "black", S.t
            faceOff(); K.unmark()
            A.fig = K.copyAt("fig", x, y, f, 60, 1, 0, 0, 0, BLACK)
            K.kick(f * 0.9, 0.25); K.shake(0.30, 0.40)
            V.look(A, 0)
            return
        end
        q = S.t - A.p0
        T.quick, T.snap = 3, true
        local W = C.WHITE_END
        K.stance(W.f1, W.f2, W.drop, W.lean)
        T.a1, T.r1, T.b, T.gk, T.a2, T.r2, T.gs, T.head = W.a1, W.r1, W.b, 1, W.a2, 64, 0, -8
        if A.phase == "black" then
            -- A WHITE WORLD, everybody and everything in it black, and the cut. The camera shoots out, then it goes on a little
            lookAtMap(); darken()
            local k = 1 - (1 - clamp(q / C.WHITE_OUT, 0, 1)) ^ 3
            if A.cam then glide(k, A.fx, A.fy, A.fz * 0.91, A.zx, A.zy, A.zz * (1 + 0.05 * q)) end
            if q < C.WHITE_BLACK then V.look(A, q); return end
            V.sort()
            A.phase, A.p0 = "white", S.t
            S.whites = (S.whites or 0) + 1
            A.last = C.LAST_AFTER > 0 and S.whites >= C.LAST_AFTER
            -- THE LAST OF THEM (LAST_AFTER): they are all still there. All at once the white world is a dark one, and he does not stop here (39)
            if A.last then
                log("[Yoru] the white cut, " .. S.whites .. " of " .. C.LAST_AFTER .. ": he does not stop there")
                V.lookOff(true)
                if A.fig then A.fig.life = 0; A.fig = nil end
                S.hidden, S.body, S.shade = false, 1, 1
                K.startLast()
                return
            end
            V.look(A, C.WHITE_BLACK)
            playCues(C.CUE_GONE)
            return
        end
        if A.phase == "white" then
            -- THE CUT GETS THIN. One after the other is gone, from him outwards, until the white world is empty. Meanwhile the map is looked through once more: what has come off only now
            -- is gone, too
            if A.cam then K.camTo(A.zx, A.zy, A.zz * (1 + 0.05 * (C.WHITE_BLACK + q))) end
            V.look(A, C.WHITE_BLACK + q)
            if not A.again and q > C.WHITE_WHITE * 0.4 then A.again = true; V.lookAnew()
            elseif A.again and not A.third and not MAP.list and A.j >= V.n and S.t > (A.goneT or 0) + 0.05 then
                A.third = true                              -- (and a last time, when all of them are gone: what somebody held in the hand lies there only now)
                if A.hit then V.lookAnew() end
            end
            lookAtMap()
            if LEFT.n > 0 then sweep() end
            local want, gone = floor(q / min(0.05, (C.WHITE_WHITE - 0.30) / max(1, V.n))) + 1, 0       -- (gone: how many parts in this picture)
            for i = 1, 12 do
                if A.j < V.n and A.j < want and gone < 30 and (i == 1 or not over()) then
                    A.j = A.j + 1
                    gone = gone + seqLen(V[A.j].parts)
                    local v = V[A.j]
                    local R, vx, vy, d = v.R, v.x, v.y, (v.x >= x) and 1 or -1
                    if R then vx, vy = R.x or vx, R.y or vy end
                    if C.WHITE_DELETE then
                        V.away(v); A.goneT = S.t
                        if not v.quiet then V.burn(vx, vy, d, (R or v.crew) and 1 or 0.6) end
                    elseif v.hidden then local O = S.life.objs[v.rid]; if O and not O.gone then K.hurtObj(O, C.WHITE_LAST) end        -- (another creature: it is only hurt, but badly)
                    else
                        undarken(v)
                        if R then K.cutLiving(R, vx, vy, d, C.WHITE_LAST, (d > 0) and 4 or 176, C.WHITE_PUSH, true, A.j <= 3)
                        else local O = S.life.objs[v.rid]; if O then K.cutThing(O, d, C.WHITE_LAST, C.WHITE_PUSH) end end
                    end
                    v.done, A.hit = true, true
                end
            end
            if q < C.WHITE_WHITE or A.j < V.n or (MAP.list or A.hit and not A.third) and q < C.WHITE_WHITE + 0.3 then return end
            log("[Yoru] the white cut: " .. ((V.n == 0) and "nothing was in its way" or V.n .. (C.WHITE_DELETE and " in its way are gone" or " in its way were hit"))
                .. ((C.LAST_AFTER > 0) and " (" .. S.whites .. " of " .. C.LAST_AFTER .. ")" or ""))
            -- LIGHT AND COLOURS COME BACK, he stands there with the sword stretched out
            A.phase, A.p0 = "back", S.t
            V.lookOff(false)
            if A.fig then A.fig.life = 0; A.fig = nil end
            S.hidden, S.body, S.shade = false, 1, 1
            K.night(0, 0, nil, 0.05); K.camBack(C.WHITE_BACK)
            K.glitch(1.6); K.fire(1, 1.0)
            playCues(C.CUE_WHITEBACK)
            return
        end
        if q > 0.12 then sweep() end
        if V.lk.pale then
            local al = 1 - q / (C.WHITE_BACK * 0.9)
            if al > 0.02 then V.pale(A, C.WHITE_WORLD, al, false) else V.lookOff(true) end
        end
        T.snap = q < 0.05
        if q < C.WHITE_BACK then return end
        A.free = true
        K.flick(A, (q - C.WHITE_BACK) / 0.24)
        if q > C.WHITE_BACK + 0.26 then K.endAct() end
    end

---------------------------------------------------------------------
-- 39. THE LAST ATTACK: the third WHITE CUT goes over into it by itself. The cut has gone through everything, but nobody is gone yet: the white world turns into a dark one, and he does not
--     put the sword down. He stands in one place, low, and nobody round him can move. Then he cuts, in every direction, so quickly that only the ends of his cuts can be seen: A GREAT BALL OF
--     WHITE CUTS opens round him, wider and wider, and everything it reaches is cut to pieces and gone, livings and things. Silence. And then the whole ball at once, and with it all that
--     was in the way of the white cut. Nothing can hurt him meanwhile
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
        V.wakeUp()
        V.n, V.pieces, V.seen, V.have, V.gear, V.ball, MAP.list, MAP.all, S.allWhite, S.negative = 0, 0, {}, {}, {}, nil, nil, nil, nil, nil
        K.night(0, 0, nil, 0.4); K.camBack(0.45)
        K.fire((S.phase == 2 and not S.down) and 1 or 0)
    end
    function V.newcomers()                                  -- (who is in the ball, or has come into it)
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
        -- whoever stood in the way of the white cut is still there, and still cannot move; now everything else in the ball is looked for, too
        if not V.crews then V.fresh() end
        V.x, V.y, V.feet, V.till, V.seen, V.have, V.ball, V.dk = x, y + 1.0, y, S.t + all + 0.6, {}, {}, C.LAST_SIZE, 1
        for i = 1, V.n do
            local q = V[i]
            V.seen[q.rid] = true
            for k = 1, seqLen(q.parts) do V.have[q.parts[k]._id] = true end
            if q.R then K.hold(q.R, all + 0.6); q.x, q.y = q.R.x or q.x, q.R.y or q.y end
            q.d = sqrt((q.x - V.x) ^ 2 + (q.y - V.y) ^ 2)
        end
        V.newcomers()
        V.lookAnew()
        A.cam = K.camTake(all + C.LAST_BACK + 1)
        S.n.lasts = (S.n.lasts or 0) + 1
        log("[Yoru] his last attack: everything within " .. C.LAST_SIZE .. " metres")
    end
    -- those the white cut had made black get their colours back, a few parts in each picture
    function V.colours()
        local n = 0
        for i = 1, V.n do
            local q = V[i]
            while not q.done and (q.lit or 0) < q.k do
                if n >= CONFIG.WHITE_LOOK or over() then return end
                q.lit, n = (q.lit or 0) + 1, n + 1
                local p, j, w = q.parts[q.lit], (q.lit - 1) * 6, q.look
                if p and fin(w[j + 3]) and not S.gone[p._id] then call(p, "setColor", w[j + 3], w[j + 4], w[j + 5], fin(w[j + 6]) and w[j + 6] or 1) end
            end
        end
    end
    -- somebody or something in the ball is gone, a white cut right through it
    function V.goneIn(v)
        local C, R, vx, vy = CONFIG, v.R, v.x, v.y
        if R then vx, vy = R.x or vx, R.y or vy end
        local d = (vx >= V.x) and 1 or -1
        local O = not R and S.life.objs[v.rid]
        if C.WHITE_DELETE then V.away(v)
        elseif v.hidden then if O and not O.gone then K.hurtObj(O, C.WHITE_LAST) end
        else
            undarken(v)
            if R then K.cutLiving(R, vx, vy, d, C.WHITE_LAST, (d > 0) and 30 or 150, C.WHITE_PUSH, true, true) elseif O then K.cutThing(O, d, C.WHITE_LAST, C.WHITE_PUSH) end
        end
        v.done = true
        if v.quiet then return end
        K.cutLine(vx, vy + 0.2, rand(-80, 80), 6.0, 0.22, 0, 0.6, WHITE)
        if S.t > (V.goneT or -9) then V.goneT = S.t + 0.16; playCues(CONFIG.CUE_BITE); K.smoke(vx, vy, 2.0, 0.5, 0, WHITE, 0.6, 0.9, 0.8) end
    end
    -- ONE CUT OF HIS OWN: he is in the next pose at once, afterimages of him are beside him, and one long thin cut goes right through the ball and far beyond it. Everything here is white
    function V.lastCut(A)
        A.i = A.i + 1
        local n, x, y, r = A.i, S.A.x, S.A.y, A.r
        if n % 5 == 0 then A.dir = -A.dir; K.turnNow(A.dir) end
        local f, N = A.dir, seqLen(V.POSE)
        A.pose = V.POSE[(n - 1) % N + 1]
        K.copyAt(K.COPIES[n % 3 + 1], x + ((n % 2 == 0) and 1 or -1) * rand(0.25, 0.9), y, (n % 4 < 2) and f or -f, 0.13, CONFIG.COPY_ALPHA)
        if n % 2 == 0 then K.white(x + rand(-0.4, 0.4) * r, y + 1 + rand(-0.02, 0.5) * r, rand(3.0, 5.5) * r, 0.03 + 0.008 * r, 0.05, 0.10, rand(-75, 75))
        else K.cutLine(x + rand(-0.45, 0.45) * r, y + 1 + rand(-0.05, 0.55) * r, rand(-85, 85), rand(1.1, 1.7) * r, 0.15, 0, 0.35, WHITE) end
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
        playCues((n % 4 == 0) and CONFIG.CUE_LASTCUT or (n % 4 == 1) and CONFIG.CUE_QUICK1 or (n % 4 == 2) and CONFIG.CUE_QUICK3 or CONFIG.CUE_QUICK2)
        if n % 6 == 0 then playCues(CONFIG.CUE_SLAM, 0.8) end
    end
    function K.lastStep(A)
        local C, q, x, y = CONFIG, S.t - A.t0, A.x, A.y
        local size = C.LAST_SIZE
        if q > 0.15 then sweep() end
        if A.phase == "rise" or A.phase == "cuts" then
            V.colours(); lookAtMap(); darken()
            if S.t > (A.newT or 0) then A.newT = S.t + 0.25; V.newcomers() end
        end
        -- the camera: the whole ball fits in, and it goes out a little further all the time
        if A.cam and A.phase ~= "back" then
            A.zz = max(size * C.LAST_ZOOM, A.cam.z)
            local k = 1 - (1 - clamp(q / (C.LAST_RISE * 0.9), 0, 1)) ^ 3
            glide(k, A.cam.x, A.cam.y, A.cam.z, x, y + size * 0.46, A.zz * (1 + 0.022 * q))
        end
        if A.phase == "rise" then
            -- HE GATHERS HIMSELF: low, the sword far behind him; pale balls of cuts, as big as his will be, close round him
            T.quick = 2.8
            K.stance(52, -56, 38, 36)
            T.a1, T.r1, T.b, T.gk, T.a2, T.r2, T.gs, T.head = -56, 64, -96, 1, 34, 58, 0, -10
            if q > (A.inT or 0.05) and q < C.LAST_RISE - 0.12 then
                A.inT = q + 0.075
                local z = q / C.LAST_RISE
                K.ball(x, y + 1, size * (1 - z) ^ 1.3 + 1.0, 0.16, nil, 0.16 + 0.36 * z, -0.45)
            end
            if not A.glint and q > C.LAST_RISE * 0.35 then A.glint = true; local gx, gy = K.tip(); K.flare(gx, gy, 11, C.LAST_RISE * 0.6, "tip") end
            if q < C.LAST_RISE then return end
            A.phase, A.p0 = "cuts", S.t
            K.hushSound(0); playCues(C.CUE_WHITE); K.shake(0.24, 0.35)
            q = C.LAST_RISE
        end
        if A.phase == "cuts" then
            q = S.t - A.p0
            A.r = lerp(2.0, size, 1 - (1 - clamp(q / (C.LAST_TIME * 0.6), 0, 1)) ^ 1.7)
            if S.t >= (A.next or 0) then A.next = S.t + C.LAST_BEAT * rand(0.85, 1.15); V.lastCut(A) end
            if S.t >= (A.ballT or 0) then A.ballT, A.ball = S.t + C.LAST_BALL, (A.ball or 0) + 1; K.ball(x, y + 1, A.r * ((A.ball % 4 == 1) and rand(0.55, 0.80) or rand(0.92, 1.03)), 0.11, nil, 1, nil, C.LAST_FRONT) end
            local O = A.pose
            T.quick, T.snap = 3, true
            K.stance(52, -56, O[1], O[2], 1)
            T.a1, T.r1, T.b, T.gk, T.a2, T.r2, T.gs, T.head = O[3], O[4], O[5], 1, O[6], 64, 0, O[7]
            S.long = 0
            -- WHAT THE BALL REACHES is cut; a moment later it is gone. From him outwards, spread over the whole time
            if not MAP.list and not A.sorted then A.sorted = true; V.sort() end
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
                    if v and v.cutT and S.t - v.cutT > ((v.R and not v.R.piece) and 0.40 or 0.04) then A.e = A.e + 1; V.goneIn(v) end
                end
            end
            if q < C.LAST_TIME then return end
            -- SILENCE: he stands there, upright, the sword held low; nothing moves
            A.phase, A.p0 = "hush", S.t
            K.night(1, C.LAST_HUSH + 1.2, "black", 0.05); K.hushSound(C.LAST_HUSH)
            V.newcomers(); V.lookAnew()                     -- (and what his cuts have cut off meanwhile)
            return
        end
        q = S.t - A.p0
        T.quick, T.snap = 2.6, false
        K.stance(26, -30, 6, 2)
        T.a1, T.r1, T.b, T.gk, T.a2, T.r2, T.gs, T.head = 34, 69, 62, 1, -14, 66, 0, 9
        if A.phase == "hush" then
            lookAtMap()
            if not A.glint2 and q > C.LAST_HUSH * 0.4 then A.glint2 = true; local gx, gy = K.tip(); K.flare(gx, gy, 9, C.LAST_HUSH * 0.6, "tip") end
            if q < C.LAST_HUSH then return end
            -- THE WHOLE BALL AT ONCE: for a moment the world is white and the cuts are black, then it is over
            A.phase, A.p0 = "end", S.t
            K.hushSound(0); playCues(C.CUE_LASTEND)
            K.ball(x, y + 1, size * 1.05, 0.46, nil, 1, 0.10); K.ball(x, y + 1, size * 1.10, 0.54, nil, 1, 0.14)      -- (gone before the camera is back)
            K.white(x, y + 1.1, max(46, (A.zz or 6) * 5), 0.14, 0.24, 0.34)
            K.smoke(x + 3.5, y + 0.7, 7, 1.3, 9, WHITE, 0.6); K.smoke(x - 3.5, y + 0.7, 7, 1.3, -9, WHITE, 0.6)
            K.glitch(2); K.shake(0.40, 0.65); K.kick(0, -0.55); K.fire(1.4, 1.0)
            K.night(1, 0.6, "white", 0.001); S.negative = BLACK
            return
        end
        if A.phase == "end" then
            if S.negative and q > 0.13 then S.negative = nil; K.night(1, 1, "black", 0.001) end
            lookAtMap()
            local gone = 0                                  -- (how many parts in this picture)
            for i = 1, 12 do
                local v = V[A.e + 1]
                if v and q > 0.02 and gone < 30 and (i == 1 or not over()) then A.e = A.e + 1; if not v.done then gone = gone + seqLen(v.parts); V.goneIn(v); A.goneT = S.t end end
            end
            -- (and once more, when all of them are gone: what somebody held in the hand lies there only now)
            if not A.third and A.e >= V.n and not MAP.list and S.t > (A.goneT or 0) + 0.05 then A.third = true; V.lookAnew() end
            if q < 0.34 or A.e < V.n or (MAP.list or not A.third) and q < 0.7 then return end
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

---------------------------------------------------------------------
-- 40. WHAT HE HAS ERASED CANNOT COME BACK (BAN). No script can take anything out of the game's spawn menu. So he remembers the kind of everything his white cut and his last attack have
--     deleted, and whenever something new of such a kind appears, anywhere on the map, it turns white, the white cut goes through it, and it is gone, too. Whatever was there before the first
--     white cut and was not in its way stays, even if it is of the same kind: only what comes later is not allowed to be. It lasts as long as he is on the map (BAN_ENDS: until he falls)
---------------------------------------------------------------------
    -- thing: things that are forbidden ("box|crate"); body: how a forbidden living is called, and how many parts it had; sort: forbidden sorts of livings, and how many parts, where the game can
    -- tell them apart (tell), any: where it cannot; known: everything he has seen on the map, and in which look through the list last (pass); dueId, dueT: what to look at a second time, and when;
    -- dead: what he has deleted, and when; q: what has to go now; w: the wipe that is going on; of: which living is of which sort
    function V.banNew()
        V.B = { on = false, n = 0, known = {}, nk = 0, pass = 0, dueId = {}, dueT = {}, nd = 0, dead = {}, own = 0, lookT = -9, thing = {}, body = {}, sort = {}, any = {}, of = {}, ofT = -9, q = {}, nq = 0, w = { nextT = -9 }, nextT = 0, fullT = 0, goneT = -9 }
        S.ban = V.B
    end
    V.banNew()
    -- the game's list of everything on the map, or (alias) of all livings of one sort. Its inner function gives bare numbers; the one that is meant for chips makes an object for each of them
    function V.find(alias)
        for k = 1, 2 do
            local f = (k == 1) and rawf("findAll") or k == 2 and entity and entity.findAll
            if f then
                BUD.n = BUD.n + 1
                local ok, l
                if alias then ok, l = pcall(f, alias) else ok, l = pcall(f) end
                if ok and type(l) == "table" and (alias or l[1] ~= nil) then return l end
            end
        end
        if alias then return nil end
        return K.mapList()
    end
    -- WHAT KIND OF THING IT IS: the name the game has for it, and its name in the spawn menu. Everything of one kind has the same two
    function V.name(e)
        local a = lowName(e)
        local p = string.find(a, "(", 1, true)              -- (a copy may be called "box (clone)")
        if p and p > 1 then
            a = string.sub(a, 1, p - 1)
            if string.sub(a, p - 1, p - 1) == " " then a = string.sub(a, 1, p - 2) end
        end
        a = a .. "|" .. string.lower(tostring(call(e, "getLocalizedName") or ""))
        if V.B.blind then                                   -- (a game in which all names are the same: then the size it is made with has to tell)
            local w, h = call(e, "getBaseSize")
            if not (fin(w) and fin(h)) then return "|" end
            a = a .. "|" .. floor(w * 20 + 0.5) .. "x" .. floor(h * 20 + 0.5)
        end
        return a
    end
    -- WHICH LIVING IS OF WHICH SORT: for a chip a melon and a pumpkin may have the same name, but the game has a list of all livings of each sort. all: every sort is asked for, otherwise only
    -- the forbidden ones. (A game that does not know this question answers with everything there is, whatever the sort: then it is not asked again, and the names have to do. That his own
    -- pictures are in one of the lists is all right: what they are painted on may be a melon for the game)
    function V.sorts(all)
        local B, of, L, mine = V.B, {}, CONFIG.LIVING_SORTS, 0
        if B.noSorts then return of end
        for i = 1, seqLen(L) do
            local l, own = (all or B.sort[L[i]]) and V.find(L[i]) or nil, false
            for k = 1, l and 5000 or 0 do
                local id = l[k] ~= nil and idOf(l[k])
                if not id then break end
                if S.own[id] then own = true
                elseif of[id] and of[id] ~= L[i] then B.noSorts = true; return {}
                else of[id] = L[i] end
            end
            if own then mine = mine + 1 end
        end
        if mine > 1 then B.noSorts = true; return {} end
        return of
    end
    function V.sortOf(rid, parts, all)
        local B = V.B
        -- (asked again after a tenth of a second: somebody new may have come. Whoever is being erased was there already: for them one answer lasts for the whole cut)
        local old = S.t - B.ofT
        local good = old <= 0.1 and (B.ofAll or not all) or all and B.ofAll and old < 6 and B.of[rid]
        if not good then B.of, B.ofT, B.ofAll = V.sorts(all), S.t, all end
        local of = B.of
        if of[rid] then return of[rid] end
        for i = 1, seqLen(parts) do local s = of[parts[i]._id]; if s then return s end end          -- (the list may name a part of it instead of the whole)
        return nil
    end
    -- the first white cut begins: everything that is on the map at this moment is old
    function V.banSeed()
        local B = V.B
        if B.on or not CONFIG.BAN then return end
        local l, known, n = MAP.list, {}, 0
        for i = 1, l and 20000 or 0 do
            local v = l[i]
            if v == nil then break end
            local id = idOf(v)
            if id then known[id] = B.pass; n = n + 1 end
        end
        B.known, B.nk, B.ready, B.blind = known, n, n > 0, false
        -- (do the names tell anything? His lamp and the block that carries him are two very different things)
        local a, b = ent(devId(CONFIG.LAMP_INPUT)), ent(devId(CONFIG.WALKER_INPUT))
        if a and b then B.blind = V.name(a) == V.name(b) end
        -- (the hidden things his pictures are painted on: other creatures are made of the same ones, so those are never forbidden)
        B.mine = S.allCar[1] and V.name(S.allCar[1].e)
    end
    -- THIS ONE IS BEING DELETED: its kind is not to come back. (Never forbidden: loose limbs, what weapons fire, what nobody could see, and machines and whatever else other creatures are made
    -- of: otherwise no save with a chip could be spawned any more)
    function V.forbid(q)
        local B, C = V.B, CONFIG
        if not (C.BAN and B.ready) or q.hidden or q.crew then return end
        B.dead[q.rid] = S.t
        local kind, new = V.name(ent(q.rid)), false
        if kind == "|" or q.piece and not containsAny(kind, C.BAN_THINGS) then return end
        if q.R then
            local s, n = V.sortOf(q.rid, q.parts, true), min(seqLen(q.parts), 15)
            if s then new = not B.sort[s]; B.sort[s] = max(B.sort[s] or 0, n); B.tell = true else new = not B.any[kind]; B.any[kind] = true end
            B.body[kind] = max(B.body[kind] or 0, n)
            -- (what it held in its hand may have become a part of it: that has a mechanism of its own, which no limb has)
            for i = 2, (mechanic and type(mechanic.has) == "function") and seqLen(q.parts) or 0 do
                local nm = lowName(q.parts[i])
                if nm ~= "" and not containsAny(nm, C.BODY_WORDS) then
                    BUD.n = BUD.n + 1
                    local ok, v = pcall(mechanic.has, q.parts[i]._id)
                    local k2 = ok and truthy(v) and V.name(q.parts[i])
                    if k2 and k2 ~= "|" and k2 ~= B.mine and not containsAny(k2, C.BAN_NOT) and not B.thing[k2] then B.thing[k2] = true; log("[Yoru] erased for good, it cannot come back: " .. k2) end
                end
            end
        elseif kind ~= B.mine and not containsAny(kind, C.BAN_NOT) then new = not B.thing[kind]; B.thing[kind] = true
        else return end
        B.on = true
        if new then
            B.n = B.n + 1
            if B.n <= 12 then log("[Yoru] erased for good, it cannot come back: " .. kind) end
        end
    end
    -- SOMETHING NEW IS ON THE MAP: is it of a forbidden kind? Then back comes what has to be known to delete it (or nothing and true: he cannot say yet)
    function V.banned(id)
        local B = V.B
        local kind = V.name(ent(id))
        local most, thing = B.body[kind], B.thing[kind]
        local s
        if B.tell and not most and seqLen(call(ent(id), "getChildren")) > 0 then       -- (where the game can tell its livings apart, it does not matter what they are called)
            s = V.sortOf(id, nil)
            most = s and B.sort[s]
        end
        if not most and not thing then return nil end
        local what, parts = K.classify(id, false, true)
        if what == "living" then
            -- (only a whole one: half a body that was cut off somebody who is allowed to be here is nothing new)
            if not most or seqLen(parts) < most * 0.8 then return nil end
            local R = S.life.roots[id]
            if not R or R.gone then R = { rid = id, parts = parts, core = parts[2] or parts[1] }
            elseif seqLen(parts) > seqLen(R.parts) then R.parts = parts end
            if not K.partNamed(R, "head") then return nil end
            if not B.any[kind] then
                s = V.sortOf(id, parts)
                if not (s and B.sort[s]) then return nil end
            end
            return { rid = id, R = R, parts = R.parts, k = 0, t = S.t }
        elseif what == "obj" and thing and parts[1] then
            -- (what cannot be seen belongs to another creature, and so does what one of mine has marked as its own)
            if K.otherChips(id) or V.unseen(parts) then return nil end
            -- (and what appears that high above him was asked for by a chip: his own next blade, most likely. If it ever comes down and is not his, it is seen then)
            local _, y = getPos(parts[1])
            if fin(y) and fin(S.A.y) and y > S.A.y + CONFIG.PARK_Y * 0.5 then return nil, true end
            return { rid = id, parts = parts, k = 0, t = S.t }
        end
        return nil
    end
    -- IT TURNS WHITE. A script can only make things darker, never lighter. So the thing itself is hidden, and in its place stands a picture that is nothing but white: the outline of a
    -- living (wmelon, tools/draw_wipe.py), just as big and turned just like it; for a thing the torn picture of the white cut (night), as big as the thing is, or as a whole house
    function V.hide(q) for k = 1, seqLen(q.parts) do call(q.parts[k], "setVisible", 0); q.k = k end end
    function V.unhide(q)
        for k = 1, q.k do local p = q.parts[k]; if p and not S.gone[p._id] then call(p, "setVisible", 1) end end
        q.k, q.t0 = 0, nil
    end
    function V.figure(r)
        local E = EFFECT.wmelon
        if not r.offT then
            local x, y = getPos(r.low)
            local hx, hy = getPos(r.head)
            if x and hx then
                r.x, r.y, r.a, r.s = x, y, deg(atan2(hy - y, hx - x)) - 90, clamp(sqrt((hx - x) ^ 2 + (hy - y) ^ 2) / E.long, 0.4, 3)
            end
        end
        if not r.x then return end
        local w, k = r.a * D2R, r.offT and clamp((S.t - r.offT) / 0.07, 0, 1) or 0
        local lx, ly = E.low[1] * r.s, E.low[2] * r.s
        K.fine(r.c, r.x - lx * cos(w) + ly * sin(w), r.y - lx * sin(w) - ly * cos(w), r.a, r.s / E.px * (1 - 0.5 * k), r.s / E.px, 1, 1, 1, 1 - k)
    end
    -- (that picture is solid 6.26 metres wide and 3.13 high, times its size; its torn edge comes on top)
    function V.block(r)
        local q = r.who
        if q and not r.offT then
            local x, y = getPos(q.parts[1])
            if x then r.x, r.y = x + r.dx, y + r.dy end
            if r.turned then local a = call(q.parts[1], "getAngle"); if fin(a) then r.a = a end end
        end
        local k = r.offT and clamp((S.t - r.offT) / 0.07, 0, 1) or 0
        K.fine(r.c, r.x, r.y, r.a, (0.80 * r.w + 0.03) / 6.26, (0.75 * r.h + 0.03) / 3.13 * (1 - 0.7 * k), 1, 1, 1, 1 - k)
    end
    -- THE CUT IS THE WHITE CUT'S: the same picture, as long, as slanted, and it gets thin in the same way, only quicker (BAN_CUT)
    function V.cut(r, age)
        local E, L = EFFECT.wcut, CONFIG.BAN_CUT
        local th = L[2] * V.along(age / r.life, V.WAY.wipe) * (1 + 0.05 * sin(S.t * 83))
        K.fine(r.c, r.x, r.y, r.a, r.f * L[1] / (E.long * TEXEL), max(0.004, th / (E.high * TEXEL)), 1, 1, 1, 1)
    end
    function V.shown(step) for i = 1, seqLen(S.big) do local r = S.big[i]; if r.step == step then return r end end end
    function V.whiten(q)
        local R, r = q.R, nil
        if R and seqLen(S.pool.wmelon) > 0 then
            local low, head = K.partNamed(R, "lowerbody") or K.trunk(R), K.headOf(R)
            if low and head and low ~= head then
                r = K.big("wmelon", 3, V.figure)
                if r then r.low, r.head, r.x, r.offT = low, head, nil, nil end
            end
        end
        if not r then
            local x0, x1, y0, y1 = V.extent(q.parts, true)
            if x1 < x0 then return end
            r = V.shown(V.block)
            if r and r.offT then r = nil end
            if r then                                       -- (one more of them: the white grows, if it is not too far away)
                if x0 > r.x1 + 1.5 or x1 < r.x0 - 1.5 or y0 > r.y1 + 1.5 or y1 < r.y0 - 1.5 then return end
                r.x0, r.x1, r.y0, r.y1, r.who, r.turned, r.a = min(r.x0, x0), max(r.x1, x1), min(r.y0, y0), max(r.y1, y1), nil, false, 0
            elseif seqLen(S.pool.night) > 0 then            -- (as long as it is dark, that picture is not free)
                r = K.big("night", 3, V.block)
                if not r then return end
                local p = q.parts[1]
                local x, y = getPos(p)
                r.x0, r.x1, r.y0, r.y1, r.who, r.turned, r.a, r.offT = x0, x1, y0, y1, x and q or nil, false, 0, nil
                r.dx, r.dy = (x0 + x1) / 2 - (x or 0), (y0 + y1) / 2 - (y or 0)
            else return end
            r.x, r.y, r.w, r.h = (r.x0 + r.x1) / 2, (r.y0 + r.y1) / 2, r.x1 - r.x0, r.y1 - r.y0
            -- a single thing that lies askew: as big as it really is, and turned like it (only if that fits into the box round it: the game may count its size in another way)
            if r.who and seqLen(q.parts) == 1 then
                local w, h = call(q.parts[1], "getBaseSize")
                local sx, sy = call(q.parts[1], "getScale")
                local a = call(q.parts[1], "getAngle")
                if fin(w) and fin(h) and fin(sx) and fin(a) then
                    w, h = abs(w * sx), abs(h * (fin(sy) and sy or sx))
                    local c, s = abs(cos(a * D2R)), abs(sin(a * D2R))
                    if abs(w * c + h * s - r.w) < 0.25 * r.w + 0.04 and abs(w * s + h * c - r.h) < 0.25 * r.h + 0.04 then r.w, r.h, r.a, r.turned = w, h, a, true end
                end
            end
        end
        V.hide(q)
    end
    -- the cut comes down: through what is white; through both, if a living and a thing go together
    function V.refuse(x, y)
        local C, P, Q = CONFIG, V.shown(V.figure), V.shown(V.block)
        if P and not P.x then P = nil end
        P, Q = P or Q, P and Q or nil
        if P then x, y = P.x, P.y end
        if x then
            local f = (x >= S.A.x) and 1 or -1
            local a = -C.WHITE_SLANT * f
            if Q and abs(Q.x - x) > 0.5 then
                local b = deg(math.atan((Q.y - y) / (Q.x - x)))
                if abs(b) <= 40 then a, x, y = b, (x + Q.x) / 2, (y + Q.y) / 2 end
            end
            local own = nil
            for i = 1, seqLen(S.big) do local r = S.big[i]; if r.kind == "wcut" and r.step ~= V.cut then own = r end end
            if own then K.cutLine(x, y, a, 12, C.BAN_CUT[3], 0, 0.8, WHITE)      -- (that picture is in use, one of his attacks draws its white line: that line is not taken away)
            else
                local r = K.big("wcut", C.BAN_CUT[3], V.cut)
                if r then r.x, r.y, r.a, r.f = x, y, a, f end
            end
        end
        playCues(C.CUE_BAN); K.glitch(0.6)
    end
    function V.whiteGone(at) for i = 1, seqLen(S.big) do local r = S.big[i]; if (r.step == V.figure or r.step == V.block) and not r.offT then r.offT, r.life = at, at - r.t0 + 0.07 end end end
    -- EVERYTHING FORBIDDEN THAT IS THERE AT THE MOMENT GOES TOGETHER: it turns white, BAN_WAIT later the cut comes down, and it is gone. (The boards of a house are found one after the other: the
    -- white grows with them, and the cut waits for the last one, but not for long.) What comes after the cut has to wait for the next one.
    -- n0: how many calls there were in this picture before. Only a few of them are made in each picture, the others wait for the next one
    function V.wipe(n0)
        local B, W, waiting, left = V.B, V.B.w, seqLen(S.req) > 0, 0
        for i = B.nq, 1, -1 do
            local q, out = B.q[i], false
            if S.own[q.rid] then V.unhide(q); out = true      -- (one of his own blades: the chip itself had asked for it)
            elseif BUD.n - n0 >= 30 then if q.t0 then left = left + 1 end
            elseif not q.t0 then
                -- (he has just asked the game for a blade: perhaps this is it, so wait and see)
                if not W.cutT and S.t >= W.nextT and not (waiting and not q.R and S.t - q.t < 0.6) then
                    q.t0 = S.t; W.t0, W.last = W.t0 or S.t, S.t; left = left + 1
                    V.whiten(q)
                end
            elseif W.cutT then
                if q.R then K.erase(q.R) else local O = S.life.objs[q.rid]; if O then O.gone = true end; deleteAll(q.rid, q.parts) end
                B.goneT, B.dead[q.rid], B.wiped, out = S.t, S.t, (B.wiped or 0) + 1, true
            else left = left + 1 end
            if out then B.q[i] = B.q[B.nq]; B.q[B.nq] = nil; B.nq = B.nq - 1 end
        end
        if left == 0 and W.t0 then V.whiteGone(S.t); W.nextT, W.t0, W.cutT = S.t + 0.10, nil, nil       -- (all of them are gone)
        elseif W.t0 and not W.cutT and S.t >= min(W.last + CONFIG.BAN_WAIT, W.t0 + CONFIG.BAN_WAIT + 0.35) then
            local x, y
            for i = 1, B.nq do local q = B.q[i]; if q.t0 then x, y = getPos(q.R and K.trunk(q.R) or q.parts[1]); break end end
            W.cutT = S.t; V.refuse(x, y)
            local n = V.count()                             -- (counted right before they go: see settle)
            if n then
                V.settle(n)
                if B.count and n > B.count + (S.n.mine or 0) - B.own then B.force = true end
                B.was, B.wasOwn, B.wasAll = n, S.n.mine or 0, LEFT.all
            end
        end
    end
    function V.wipeOff()                                    -- (it is interrupted: whoever is still there can be seen again)
        local B = V.B
        for i = 1, B.nq do V.unhide(B.q[i]) end
        for i = seqLen(S.big), 1, -1 do local r = S.big[i]; if r.step == V.figure or r.step == V.block or r.step == V.cut then K.dropFx(S.big, i) end end
        B.w.t0, B.w.cutT, B.w.nextT = nil, nil, S.t
    end
    -- one look at something. If it may stay, it is looked at once more a little later: it may not have been complete yet
    function V.glance(id, new)
        local B = V.B
        local rid = not S.own[id] and not S.gone[id] and rootIdOf(id)
        if not rid or S.own[rid] or S.gone[rid] then return end
        if new and rid ~= id then                           -- (what counts is the whole of it, not the part that happens to be in the list)
            local was = B.known[rid]
            if was and was >= B.pass - 1 then return end
            B.known[rid] = B.pass
        end
        local q, wait = V.banned(rid)
        if q then B.nq = B.nq + 1; B.q[B.nq] = q
        elseif new or wait then
            local n = B.nd + 1
            B.nd, B.dueId[n], B.dueT[n] = n, id, S.t + (wait and 1 or 0.4)
        end
    end
    -- HAS ANYTHING NEW COME? The game says how many things there are (one number). More of them than at the last look, and not only his own blades: then the list has to be looked through.
    -- (The list itself is a lot of garbage for the game, so he does not ask for it without a reason: now and then all the same, and always in a game that cannot count)
    function V.count()
        if not (env and env.entityCount) then return nil end
        BUD.n = BUD.n + 1
        local ok, v = pcall(env.entityCount)
        return ok and fin(v) and v or nil
    end
    -- What he wipes out himself makes that number smaller, and somebody new could hide behind it. So it is taken right before and a little after: is it anything but what it must be now, he looks
    function V.settle(n)
        local B = V.B
        if B.was and n ~= B.was - (LEFT.all - B.wasAll) + (S.n.mine or 0) - B.wasOwn then B.force = true end
        B.was = nil
    end
    function V.anyNew()
        local B, C, n = V.B, CONFIG, nil
        if B.was and S.t < B.goneT + 0.2 then return false end        -- (they are just going)
        n = V.count()
        if not n then B.count = nil; return true end
        local own, open = S.n.mine or 0, 0
        V.settle(n)
        if B.force then B.count, B.own, B.force = n, own, nil; return true end
        if B.count and S.t < B.fullT then
            local more = n - B.count - (own - B.own)
            if more <= 0 then B.count, B.own = n, own; return false end
            for i = 1, seqLen(S.req) do if S.t - (S.req[i].t or S.req[i].t0 or 0) < 0.6 then open = open + 1 end end
            if more <= open then return false end           -- (his next blade is just being made)
            -- (perhaps one blade counts as several things in this game: while he fights he looks no more than about once a second)
            if (open > 0 or S.t - (S.n.mineT or -9) < 0.5) and S.t < B.lookT + 1.2 then return false end
        end
        B.count, B.own = n, own
        return true
    end
    -- ON WATCH, as long as anything is forbidden: whoever is in the list and was not there the last time is looked at
    function K.banStep()
        local B, C, act = V.B, CONFIG, S.act
        if act and (act.kind == "white" or act.kind == "last") then return end
        local l, known, n0 = B.list, B.known, BUD.n
        if LEFT.n > 0 and S.t > B.goneT + 0.15 then sweep() end
        if not B.on then return end
        if B.nq > 0 then V.wipe(n0) end
        while B.nd > 0 and S.t >= B.dueT[1] and BUD.n - n0 < 30 and not over() do
            local id = B.dueId[1]
            removeAt(B.dueId, 1); removeAt(B.dueT, 1); B.nd = B.nd - 1
            V.glance(id, false)
        end
        if not l then
            if S.t < B.nextT or over() then return end
            B.nextT = S.t + C.BAN_LOOK[1]
            if not V.anyNew() then return end
            l = V.find()
            if not l then B.nextT = S.t + 2; return end
            local much = (type(l[1]) == "number") and 1 or 5            -- (objects instead of bare numbers: a hundred times the garbage, so he asks less often)
            B.list, B.i, B.pass, B.lookT = l, 0, B.pass + 1, S.t
            B.nextT, B.fullT = S.t + (B.count and 0.1 or C.BAN_LOOK[3]) * much, S.t + C.BAN_LOOK[2] * much
        end
        for _ = 1, 800 do
            if BUD.n - n0 > 30 or over() then return end
            local v = l[B.i + 1]
            if v == nil then
                -- (through. What is long gone is forgotten)
                if B.nk > 4000 then
                    known = {}
                    for i = 1, B.i do local id = idOf(l[i]); if id then known[id] = B.pass end end
                    B.known, B.nk, B.dead = known, B.i, {}
                end
                B.list = nil
                return
            end
            B.i = B.i + 1
            local id = idOf(v)
            local was, dead = id and known[id], id and B.dead[id]
            if id then known[id] = B.pass end
            if id and not was then B.nk = B.nk + 1; V.glance(id, true)
            elseif id and (was < B.pass - 1 or dead and S.t > dead + 0.5) and isValid(ent(id)) then       -- (some lists still name what is long gone)
                -- (it was not there the last time, or he himself has deleted it: the game has given the number of something that is long gone to somebody new)
                local L = S.life
                S.gone[id], L.cls[id], B.dead[id] = nil, nil, nil; K.rootsAnew()
                if L.roots[id] and L.roots[id].gone then L.roots[id] = nil end
                if L.objs[id] and L.objs[id].gone then L.objs[id] = nil end
                V.glance(id, true)
            end
        end
    end
    function K.banEnd()                                     -- (everything can come back)
        local B = V.B
        if not B.on then return end
        V.wipeOff()
        V.banNew()
        log("[Yoru] what he had erased can come back now")
    end
end
