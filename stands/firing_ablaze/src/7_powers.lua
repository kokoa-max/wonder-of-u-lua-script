---------------------------------------------------------------------
-- FIRING ABLAZE'S POWERS
--   FIRE SLASH     its punch is a burning slash: the arm sweeps and a slash of fire flies forward,
--                  cutting, burning and setting alight whatever it passes through
--   SLASH BARRAGE  a storm of fire slashes in front of it, every slash hitting on its own,
--                  then one huge slash that launches what is left
--   FIRE WALL      a wall of fire rises in front of it: living things in it burn and are thrown back,
--                  things flying at it are knocked away
--   FLIGHT         its wings spread and it flies: the stick moves it in every direction.
--                  Press again to land.
--   TURN           it faces the other way
-- Walking: the MOVE stick. Its wing (your texture) folds while it walks and flaps while it flies.
---------------------------------------------------------------------
do
    local K = {
        -- FIRE SLASH
        SLASH_COOLDOWN  = 0.45,
        SLASH_SIZE      = { 0.85, 3.1 },   -- metres (your slash picture)
        FIRE_TRAIL      = true,            -- flames pour off every slash
        FLAME_MAX       = 36,              -- most slash flames at once (the rest of the 52 are kept for the fire wall)
        FLAME_SIZE      = { 0.35, 0.65 },  -- metres tall
        SLASH_SPEED     = 9,               -- m/s it flies forward
        SLASH_LIFE      = 0.32,            -- seconds
        SLASH_DAMAGE    = 28,              -- to the part it cuts
        SLASH_SPLASH    = 5,               -- to the rest of that body
        SLASH_PUSH      = 7,
        IGNITE_CHANCE   = 0.5,             -- chance a cut part catches fire
        CUE_SLASH       = { "whoosh", "erupt" },
        CUE_SLASH_HIT   = { "crack", "strike" },
        -- SLASH BARRAGE
        SB_TIME         = 2.2,             -- seconds of slashing
        SB_EVERY        = 0.05,            -- a new slash this often
        SB_SIZE         = { 0.35, 1.25 },
        SB_DAMAGE       = 7,
        SB_REACH        = 1.4,             -- slashes appear this far in front of it
        SB_FINAL_SIZE   = 1.7,             -- the last slash, times the normal size
        SB_FINAL_DAMAGE = 45,
        SB_FINAL_PUSH   = 15,
        SB_COOLDOWN     = 4,
        CUE_SB          = { "whoosh" },
        CUE_SB_FINAL    = { "boom", "erupt", "smash" },
        -- FIRE WALL
        WALL_TIME       = 5,               -- seconds it burns
        WALL_COOLDOWN   = 6,
        WALL_DIST       = 1.5,             -- metres in front of it
        WALL_HEIGHT     = 3.0,
        WALL_WIDTH      = 0.9,
        WALL_FLAMES     = 12,              -- flame sprites in the wall
        WALL_DAMAGE     = 6,               -- to every part inside, every WALL_EVERY seconds
        WALL_EVERY      = 0.2,
        WALL_PUSH       = 8,
        CUE_WALL        = { "erupt", "riftOpen", "boom" },
        CUE_WALL_END    = { "riftClose" },
        -- FLIGHT
        FLY_SPEED       = 5,               -- m/s with the stick pushed all the way
        FLY_LIFT        = 3,               -- m/s straight up when it takes off
        FLY_LIFT_TIME   = 0.45,
        FLAP_FLY        = { 22, 9 },       -- degrees and speed of the wing beat while flying
        FLAP_REST       = { 4, 2 },        -- ...while standing or walking
        CUE_FLY_UP      = { "veilRise", "whoosh" },
        CUE_FLY_DOWN    = { "thud" },
        -- WING (your texture): where it joins the chest, and its size
        WING_SIZE       = { 1.10, 1.86 },
        WING_PIVOT      = { -0.18, 0.12 }, -- from the chest centre (facing right)
        WING_CENTRE     = { -0.49, -0.58 },-- from the pivot to the middle of the picture
        WING_REST       = 6,               -- degrees raised while folded
        -- EMBERS around its body
        EMBER_EVERY     = 0.09,
        FIRE_COL        = { 1.0, 0.55, 0.15 },
        FIRE_COL2       = { 1.0, 0.85, 0.35 },
    }
    local FIRE, FIRE2 = K.FIRE_COL, K.FIRE_COL2

    -----------------------------------------------------------------
    -- shared: a flying slash of fire (your slash texture), hitting each body once
    -----------------------------------------------------------------
    local function hitBody(h, dmg, splash, f, push, up)
        hurt(h.p, dmg)
        if splash > 0 and h.R then
            for i = 1, min(seqLen(h.R.parts), CONFIG.MAX_PARTS) do
                local q = h.R.parts[i]
                if q ~= h.p then hurt(q, splash) end
            end
        end
        if math.random() < K.IGNITE_CHANCE then call(h.p, "ignite") end
        if h.R then pushBody(h.R, f * push, up) else push(h.p, f * push, up) end
        bleed(h.x, h.y, 2, f)
        sparkAt(h.x, h.y, 0.9)
        orbAt(h.x, h.y, rand(0.12, 0.2), 0.4, FIRE, f * 1.2, 1.5)
    end
    -- one flame licking up off a slash (or a burning victim)
    -- (kept in K: this chunk is at the game Lua limit of 200 local names)
    function K.slashFlame(x, y, size, drift)
        if not K.FIRE_TRAIL or seqLen(S.slashFire) >= K.FLAME_MAX then return end
        local h = rand(K.FLAME_SIZE[1], K.FLAME_SIZE[2]) * size
        fx(S.slashFire, "flame", x, y, rand(-14, 14), h * 0.5, h, rand(0.3, 0.5), drift * rand(0.3, 1.1), rand(0.6, 1.5))
    end
    function K.flameBurst(x, y, n, size)
        for _ = 1, n do K.slashFlame(x + rand(-0.25, 0.25), y + rand(-0.3, 0.3), size, rand(-1, 1)) end
    end
    local function spawnSlash(x, y, a, scale, dmg, vx, life, final)
        local c = take("slash")
        if not c then return nil end
        local q = { c = c, x = x, y = y, a = a, s = scale, dmg = dmg, vx = vx, t0 = S.t, life = life,
                    f = (vx >= 0) and 1 or -1, hit = {}, final = final, n = 0 }
        S.slashes[seqLen(S.slashes) + 1] = q
        return q
    end
    local function slashesTick()
        local dt = S.dt
        local i = 1
        while i <= seqLen(S.slashes) do
            local q = S.slashes[i]
            local age = S.t - q.t0
            if age >= q.life or not isValid(q.c.e) then
                give(q.c); S.slashes[i] = S.slashes[seqLen(S.slashes)]; S.slashes[seqLen(S.slashes)] = nil
            else
                q.x = q.x + q.vx * dt
                local k = age / q.life
                local grow = 1 + 0.3 * k
                local w, h = K.SLASH_SIZE[1] * q.s * grow, K.SLASH_SIZE[2] * q.s * grow
                local al = (k < 0.7) and 1 or (1 - (k - 0.7) / 0.3)
                sprDraw(q.c, q.x, q.y, q.a, q.f * w, h, al)
                -- what it cuts: every body once (a part of it inside the slash)
                local H, n = partsIn(q.x, q.y, w * 0.5, h * 0.42, 10)
                for j = 1, n do
                    local hh = H[j]
                    local key = hh.R or hh.p
                    if not q.hit[key] then
                        q.hit[key] = true
                        q.n = q.n + 1
                        if q.final then
                            hitBody(hh, q.dmg, 10, q.f, K.SB_FINAL_PUSH, 6)
                            K.flameBurst(hh.x, hh.y, 6, 1.6)
                            if hh.R then for m = 1, min(seqLen(hh.R.parts), CONFIG.MAX_PARTS) do call(hh.R.parts[m], "ignite") end end
                            kanjiAt(hh.x, hh.y + 0.4, 1.8, q.f)
                        else
                            hitBody(hh, q.dmg, (q.s >= 1) and K.SLASH_SPLASH or 0, q.f, (q.s >= 1) and K.SLASH_PUSH or 1.2, (q.s >= 1) and 2 or 0.6)
                            K.flameBurst(hh.x, hh.y, (q.s >= 1) and 3 or 1, (q.s >= 1) and 1.1 or 0.7)
                            if q.s >= 1 then kanjiAt(hh.x, hh.y + 0.3, 1.0, q.f) end
                        end
                        playCues(K.CUE_SLASH_HIT)
                        S.hitsLanded = (S.hitsLanded or 0) + 1
                    end
                end
                -- objects in its way are knocked away and set alight
                for j = 1, seqLen(S.near) do
                    local o = S.near[j]
                    if o and o.e and not q.hit[o.id] and abs(o.x - q.x) < w * 0.5 and abs(o.y - q.y) < h * 0.42 then
                        q.hit[o.id] = true
                        push(o.e, q.f * K.SLASH_PUSH, 2)
                        call(o.e, "ignite")
                        sparkAt(o.x, o.y, 0.8)
                    end
                end
                -- flames pour off the slash as it flies (big slashes burn hardest)
                local big = q.final and 2 or ((q.s >= 1) and 1 or 0)
                if big > 0 or math.random() < 0.3 then
                    for _ = 1, big + 1 do
                        K.slashFlame(q.x + rand(-w * 0.3, w * 0.3), q.y + rand(-h * 0.42, h * 0.42),
                            (q.final and 1.8) or ((q.s >= 1) and 1.15 or 0.6), -q.f)
                    end
                end
                if S.frame % 2 == 0 then
                    orbAt(q.x + rand(-0.3, 0.3), q.y + rand(-h * 0.4, h * 0.4), rand(0.1, 0.2) * max(1, q.s), 0.35, FIRE, q.f * 0.5, 0.8)
                end
                i = i + 1
            end
        end
        fxStep(S.slashFire, S.dt, -2.5, 0.5, true)   -- the flames rise, swell and fade
    end
    local function slashesStop(hard)
        if not hard then return end
        for i = 1, seqLen(S.slashFire) do give(S.slashFire[i].c) end
        S.slashFire = {}
        for i = 1, seqLen(S.slashes) do give(S.slashes[i].c) end
        S.slashes = {}
    end

    -----------------------------------------------------------------
    -- FIRE SLASH: the arm is raised, then sweeps down and a slash of fire flies out
    -----------------------------------------------------------------
    local function startSlash()
        if S.act then return busy("busy") end
        if S.t < (S.cd.fslash or 0) then return busy("cooling down") end
        S.act = { kind = "fslash", t0 = S.t, out = false }
        S.why = "fire slash"
        return true
    end
    local function stepSlash(A)
        local age = S.t - A.t0
        local Q, f = S.P.pose, S.face
        if age < 0.12 then
            local k = age / 0.12
            armSet(Q.armF, 40 + 120 * k, 30); armSet(Q.armB, 20, 60)
            Q.lean = -6 * k
        elseif age < 0.24 then
            local k = (age - 0.12) / 0.12
            armSet(Q.armF, 160 - 190 * k, 20); armSet(Q.armB, 20 + 30 * k, 60)
            Q.lean = -6 + 18 * k
            legSet(Q.legF, 26, -30); legSet(Q.legB, -12, -20)
            if not A.out and k >= 0.35 then
                A.out = true
                local hx, hy = fistPos(S.P, true)
                if not fin(hx) then hx, hy = S.A.x + f * 0.6, S.A.y end
                spawnSlash(S.A.x + f * 0.85, S.A.y + 0.05, f * 8, 1, K.SLASH_DAMAGE, f * K.SLASH_SPEED, K.SLASH_LIFE, false)
                flashAt(hx, hy, 0.9, FIRE2)
                playCues(K.CUE_SLASH)
                shake(CONFIG.SHAKE_HIT)
                log("[Stand] fire slash")
            end
        elseif age < 0.44 then
            armSet(Q.armF, -30, 20); Q.lean = 12
        else
            S.act = nil; S.cd.fslash = S.t + K.SLASH_COOLDOWN
        end
    end
    POWER{ id = "slash", label = "FIRE SLASH", start = startSlash, act = "fslash", step = stepSlash,
           tick = slashesTick, stop = slashesStop }

    -----------------------------------------------------------------
    -- SLASH BARRAGE: slashes of fire all over the space in front of it, then a huge last one
    -----------------------------------------------------------------
    local function startSB()
        if S.act then return busy("busy") end
        if S.t < (S.cd.sbarrage or 0) then return busy("cooling down") end
        S.act = { kind = "sbarrage", t0 = S.t, nextT = S.t, final = false, n = 0 }
        S.why = "slash barrage"
        log("[Stand] slash barrage")
        return true
    end
    local function stepSB(A)
        local age = S.t - A.t0
        local Q, f = S.P.pose, S.face
        if age < K.SB_TIME then
            -- both arms slash in turn, very fast
            local ph = age * 34
            armSet(Q.armF, 70 + 75 * sin(ph), 25 + 20 * cos(ph))
            armSet(Q.armB, 70 - 75 * sin(ph), 25 - 20 * cos(ph))
            legSet(Q.legF, 30, -34); legSet(Q.legB, -16, -20)
            Q.lean = 14 + 3 * sin(ph * 0.5)
            S.P.jitter = 0.012
            while S.t >= A.nextT and A.n < 200 do
                A.nextT = A.nextT + K.SB_EVERY
                A.n = A.n + 1
                local s = rand(K.SB_SIZE[1], K.SB_SIZE[2]) * 0.75
                local x = S.A.x + f * rand(0.7, K.SB_REACH)
                local y = S.A.y + rand(-0.6, 0.55)
                spawnSlash(x, y, rand(-50, 50), s, K.SB_DAMAGE, f * rand(1.5, 4), 0.24, false)
                if A.n % 2 == 0 then playCues(K.CUE_SB) end
            end
            -- what it is slashing stays in front of it
            local H, n = partsIn(S.A.x + f * 1.2, S.A.y - 0.2, 0.9, 1.3, 14)
            for j = 1, n do
                local vx, vy = getVel(H[j].p)
                if fin(vx) then setVel(H[j].p, vx * 0.5 + f * 0.6, max(vy * 0.5, 0.4)) end
            end
        elseif not A.final then
            A.final = true
            S.P.jitter = 0
            armSet(Q.armF, -40, 15); armSet(Q.armB, 120, 40)
            Q.lean = 22
            spawnSlash(S.A.x + f * 1.1, S.A.y + 0.1, f * 10, K.SB_FINAL_SIZE, K.SB_FINAL_DAMAGE, f * 7, 0.45, true)
            ringAt(S.A.x + f * 1.2, S.A.y, 0.4, 3.2, FIRE)
            flashAt(S.A.x + f * 1.2, S.A.y, 2.4, FIRE2)
            motesAt(S.A.x + f * 1.2, S.A.y, 10, FIRE, 1.2, 3)
            playCues(K.CUE_SB_FINAL)
            shake(CONFIG.SHAKE_HIT * 4)
            log("[Stand] slash barrage: the last slash")
        elseif age < K.SB_TIME + 0.45 then
            armSet(Q.armF, -40, 15); Q.lean = 18
        else
            S.act = nil; S.cd.sbarrage = S.t + K.SB_COOLDOWN
        end
    end
    POWER{ id = "slashbarrage", label = "SLASH BARRAGE", start = startSB, act = "sbarrage", step = stepSB }

    -----------------------------------------------------------------
    -- FIRE WALL: it stamps, and a wall of fire rises in front of it and burns for a few seconds
    -----------------------------------------------------------------
    local function wallEnd()
        local Wl = S.fwall
        if not Wl then return end
        S.fwall = nil
        for i = 1, seqLen(Wl.fl) do give(Wl.fl[i].c) end
        motesAt(Wl.x, Wl.y, 8, FIRE, 0.8, 2)
        playCues(K.CUE_WALL_END)
        log("[Stand] the fire wall burns out (" .. (Wl.hits or 0) .. " burns)")
    end
    local function startWall()
        if S.act then return busy("busy") end
        if S.t < (S.cd.fwall or 0) then return busy("cooling down") end
        S.act = { kind = "fwall", t0 = S.t, up = false }
        S.why = "fire wall"
        return true
    end
    local function raiseWall()
        if S.fwall then wallEnd() end
        local f = S.face
        local x = S.A.x + f * K.WALL_DIST
        local feetY = S.A.y - footDrop(S.P)
        local Wl = { x = x, y = feetY + K.WALL_HEIGHT * 0.5, foot = feetY, f = f, t0 = S.t, endT = S.t + K.WALL_TIME,
                     fl = {}, hitT = 0, hits = 0 }
        for i = 1, K.WALL_FLAMES do
            local c = take("flame")
            if c then
                Wl.fl[seqLen(Wl.fl) + 1] = { c = c, ox = rand(-0.5, 0.5) * K.WALL_WIDTH,
                                             oy = (i - 0.5) / K.WALL_FLAMES, ph = rand(0, 6.3), s = rand(0.8, 1.2) }
            end
        end
        S.fwall = Wl
        ringAt(x, feetY + 0.2, 0.4, 2.2, FIRE)
        dustAt(x, feetY + 0.1, 5)
        flashAt(x, Wl.y, 2.2, FIRE2)
        playCues(K.CUE_WALL)
        shake(CONFIG.SHAKE_HIT * 3)
        log("[Stand] fire wall")
    end
    local function stepWall(A)
        local age = S.t - A.t0
        local Q = S.P.pose
        if age < 0.18 then
            local k = age / 0.18
            armSet(Q.armF, 20 + 140 * k, 20); armSet(Q.armB, 20 + 120 * k, 30)
            legSet(Q.legF, 10, -15); Q.lean = -8 * k
        elseif age < 0.34 then
            local k = (age - 0.18) / 0.16
            armSet(Q.armF, 160 - 120 * k, 20); armSet(Q.armB, 140 - 100 * k, 30)
            legSet(Q.legF, 30, -45); Q.lean = -8 + 16 * k
            if not A.up and k >= 0.5 then A.up = true; raiseWall() end
        elseif age < 0.55 then
            armSet(Q.armF, 40, 20); armSet(Q.armB, 40, 30)
        else
            S.act = nil; S.cd.fwall = S.t + K.WALL_COOLDOWN
        end
    end
    local function wallTick()
        local Wl = S.fwall
        if not Wl then return end
        if S.t >= Wl.endT or S.dead then wallEnd(); return end
        local age, left = S.t - Wl.t0, Wl.endT - S.t
        local rise = clamp(age / 0.35, 0, 1) * clamp(left / 0.5, 0, 1)
        -- the flames flicker
        for i = 1, seqLen(Wl.fl) do
            local q = Wl.fl[i]
            local fl = 0.85 + 0.15 * sin(S.t * 13 + q.ph) + 0.1 * sin(S.t * 29 + q.ph * 2)
            local h = 0.9 * q.s * fl * (0.4 + 0.6 * rise)
            local y = Wl.foot + q.oy * K.WALL_HEIGHT * rise
            sprDraw(q.c, Wl.x + q.ox + 0.05 * sin(S.t * 7 + q.ph), y + h * 0.35, 4 * sin(S.t * 5 + q.ph), 0.45 * q.s, h,
                    0.75 + 0.25 * fl * rise)
        end
        if S.frame % 2 == 0 then
            orbAt(Wl.x + rand(-0.5, 0.5) * K.WALL_WIDTH, Wl.foot + rand(0, K.WALL_HEIGHT) * rise, rand(0.07, 0.15), 0.6,
                  (math.random() < 0.5) and FIRE or FIRE2, rand(-0.2, 0.2), rand(1.2, 2.4))
        end
        if rise < 0.5 then return end
        local hw, hh = K.WALL_WIDTH * 0.5 + 0.15, K.WALL_HEIGHT * 0.5
        -- things flying at it are knocked back the moment they reach it (checked every tick, so fast ones
        -- are caught too: anything that will cross the wall within the next 0.15 s counts)
        Wl.knock = Wl.knock or {}
        for j = 1, seqLen(S.near) do
            local o = S.near[j]
            if o and o.e and S.t >= (Wl.knock[o.id] or 0) and isValid(o.e) then
                local x, y = getPos(o.e)
                if x and abs(y - Wl.y) < hh then
                    local vx, vy = getVel(o.e)
                    vx, vy = vx or 0, vy or 0
                    local inside = abs(x - Wl.x) < hw
                    local crossing = (x - Wl.x) * (x + vx * 0.15 - Wl.x) < 0
                    if inside or crossing then
                        Wl.knock[o.id] = S.t + 0.3
                        local side = ((x - S.A.x) * Wl.f >= 0) and Wl.f or -Wl.f
                        if crossing and not inside then side = (vx > 0) and -1 or 1 end      -- back the way it came
                        setVel(o.e, side * max(K.WALL_PUSH, abs(vx) * 0.6), abs(vy) * 0.3 + 2)
                        call(o.e, "ignite")
                        sparkAt(x, y, 1)
                        Wl.knocked = (Wl.knocked or 0) + 1
                    end
                end
            end
        end
        if S.t < Wl.hitT then return end
        Wl.hitT = S.t + K.WALL_EVERY
        -- living things inside burn and are thrown back (away from Firing Ablaze)
        local H, n = partsIn(Wl.x, Wl.y, hw, hh, 20)
        local done = {}
        for j = 1, n do
            local h = H[j]
            hurt(h.p, K.WALL_DAMAGE)
            if math.random() < 0.3 then call(h.p, "ignite") end
            local key = h.R or h.p
            if not done[key] then
                done[key] = true
                local side = ((h.x - S.A.x) * Wl.f >= 0) and Wl.f or -Wl.f
                if h.R then pushBody(h.R, side * K.WALL_PUSH, 3) else push(h.p, side * K.WALL_PUSH, 3) end
                sparkAt(h.x, h.y, 0.8)
                Wl.hits = Wl.hits + 1
            end
        end
    end
    POWER{ id = "firewall", label = "FIRE WALL", start = startWall, act = "fwall", step = stepWall,
           tick = wallTick, stop = function(hard) if hard then wallEnd() end end }

    -----------------------------------------------------------------
    -- FLIGHT: wings spread, it rises, the stick flies it anywhere; press again to land
    -----------------------------------------------------------------
    local function setGravity(on)
        local W = S.walker
        if W and isValid(W.e) then pcall(W.e.setGravityScale, W.e, on and 1 or 0) end
    end
    local function flightEnd(quiet)
        if not S.fly then return end
        S.fly = nil
        setGravity(true)
        S.landing = S.t
        if not quiet then playCues(K.CUE_FLY_DOWN); log("[Stand] landing") end
    end
    local function flight()
        if S.fly then flightEnd(false); return true end
        S.fly = { t0 = S.t }
        setGravity(false)
        local feetY = S.A.y - footDrop(S.P)
        dustAt(S.A.x, feetY + 0.1, 6)
        ringAt(S.A.x, feetY + 0.15, 0.35, 2.4, FIRE)
        playCues(K.CUE_FLY_UP)
        log("[Stand] flight: the stick flies it anywhere")
        S.why = "flight"
        return true
    end
    local function flightTick()
        local W = S.walker
        if not S.fly then
            -- landing: dust when it touches down
            if S.landing and W and abs(W.vy or 0) < 0.3 and S.t - S.landing > 0.2 then
                S.landing = nil
                dustAt(S.A.x, S.A.y - footDrop(S.P) + 0.1, 5)
            end
            return
        end
        if not (W and isValid(W.e)) or S.dead then flightEnd(true); return end
        local age = S.t - S.fly.t0
        local vx = (S.joyX or 0) * K.FLY_SPEED
        local vy = (S.joyY or 0) * K.FLY_SPEED + 0.25 * sin(S.t * 3)
        if age < K.FLY_LIFT_TIME then vy = max(vy, K.FLY_LIFT) end
        if S.act then vx = vx * 0.3 end                                   -- it holds still to attack
        if abs(vx) > 0.2 and not S.act then S.face = (vx > 0) and 1 or -1 end
        setVel(W.e, vx, vy)
        W.vx, W.vy = vx, vy
        -- fire falling from its wings
        if S.frame % 3 == 0 then
            orbAt(S.A.x - S.face * rand(0.3, 0.9), S.A.y + rand(-0.6, 0.5), rand(0.08, 0.15), 0.6, FIRE, -vx * 0.2, -1.2)
        end
    end
    -- flying pose: legs hang and trail, arms loose, leaning into the flight
    local function flightAnim(P, t)
        if not S.fly then return false end
        local Q = P.pose
        local sp = clamp(abs(S.joyX or 0), 0, 1)
        legSet(Q.legF, -8 - 18 * sp + 4 * sin(t * 2), -22 - 10 * sp)
        legSet(Q.legB, -18 - 18 * sp + 4 * sin(t * 2 + 1), -30 - 10 * sp)
        armSet(Q.armF, 25 + 10 * sin(t * 2.4), 40); armSet(Q.armB, 15 + 8 * sin(t * 2.4 + 1), 50)
        Q.lean = 6 + 18 * sp
        return true
    end
    POWER{ id = "flight", label = "FLIGHT", start = flight, tick = flightTick, anim = flightAnim, safe = true,
           stop = function(hard) if hard then flightEnd(true) end end }

    -----------------------------------------------------------------
    -- TURN
    -----------------------------------------------------------------
    POWER{ id = "turn", label = "TURN", start = function() S.face = -S.face; S.why = "turned"; return true end, safe = true }

    -----------------------------------------------------------------
    -- THE WING (your texture) on its back: folded and swaying on the ground, beating in the air;
    -- and embers rising off its body
    -----------------------------------------------------------------
    local emberT = 0
    POWER{ id = "wing", tick = function()
        local P = S.P
        if not P or not fin(S.A.x) then return end
        if not S.wingC then S.wingC = take("wing") end
        local c = S.wingC
        if not c then return end
        if P.hidden or not S.on then sprHide(c); return end
        local f = S.face
        local cb = P.body and P.body.chest
        local cx, cy, ca = S.A.x, S.A.y, f * (P.pose.lean or 0)
        if cb and fin(cb.px) and fin(cb.pa) then cx, cy, ca = cb.px, cb.py, cb.pa end
        local F = S.fly and K.FLAP_FLY or K.FLAP_REST
        local beat = K.WING_REST + F[1] * sin(S.t * F[2])
        if S.act and S.act.kind == "sbarrage" then beat = 18 + 6 * sin(S.t * 20) end
        local px, py = rot(f * K.WING_PIVOT[1], K.WING_PIVOT[2], ca)
        px, py = cx + px, cy + py
        local a = ca - f * beat
        local ox, oy = rot(f * K.WING_CENTRE[1], K.WING_CENTRE[2], a)
        sprDraw(c, px + ox, py + oy, a, f * K.WING_SIZE[1], K.WING_SIZE[2], P.alpha or 1)
        if S.t >= emberT then
            emberT = S.t + K.EMBER_EVERY
            orbAt(S.A.x + rand(-0.4, 0.4), S.A.y + rand(-1.2, 0.6), rand(0.05, 0.11), 0.7,
                  (math.random() < 0.6) and FIRE or FIRE2, rand(-0.15, 0.15), rand(0.6, 1.2))
        end
    end, stop = function(hard) if hard and S.wingC then sprHide(S.wingC) end end }
end
