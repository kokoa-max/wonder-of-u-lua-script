---------------------------------------------------------------------
-- THE DIRT'S POWERS
--   PUNCH        a fast punch: it flies to its target, punches, and floats back
--   HEAVY PUNCH  it pulls its arm back, then one huge blow that launches the target
--   BARRAGE      it catches the target and buries it under punches, then one last big punch
--   KNIVES       a fan of thrown knives that stick into what they hit
--   TIME STOP    everything but its user and itself freezes; knives hang in the air until time moves again
--   GUARD        it floats in front of its user with both arms up: blows are blocked and pushed away.
--                It also guards by itself the moment its user is attacked.
--   TURN         it faces the other way
-- Every power only works inside LEASH metres (3 m) around its user: it can't float any further out.
-- While the stand is out, its user is wrapped in a golden aura with kanji floating up around it.
---------------------------------------------------------------------
do
    local K = {
        PUNCH_COOLDOWN = 0.35,
        -- GUARD
        GUARD_MAX      = 6,        -- seconds it can hold the guard from the button
        GUARD_RECOVER  = 3,        -- seconds before it can guard again after holding it that long
        GUARD_AUTO     = 1.4,      -- how long it guards by itself when its user is attacked
        GUARD_FRONT    = 0.85,     -- how far in front of its user it floats
        SHIELD_SIZE    = { 1.1, 2.0 },
        DEFLECT_RANGE  = 1.2,      -- living things this close to the shield are pushed away
        DEFLECT_PUSH   = 7,
        DEFLECT_EVERY  = 0.25,
        AUTO_GUARD     = true,     -- false: it only guards when you press GUARD
        RUSH_DIST      = 2.2,      -- something rushing at its user from this close makes it guard
        RUSH_SPEED     = 4,        -- m/s toward its user
        CUE_GUARD_UP   = { "phase", "thud" },
        CUE_GUARD_DOWN = { "riftClose" },
        CUE_DEFLECT    = { "slap", "crack" },
        -- TURN
        TURN_HOLD      = 4,        -- seconds it keeps facing the way you turned it
        NO_AUTO_AFTER  = 1.2,      -- after you lower the guard, it waits this long before guarding by itself
        -- USER AURA KANJI
        AURA_KANJI       = true,
        AURA_KANJI_EVERY = 0.35,   -- seconds between kanji
        AURA_KANJI_SIZE  = { 0.7, 1.05 },
    }

    -----------------------------------------------------------------
    -- PUNCH, HEAVY PUNCH, BARRAGE: the base moves, flown in by SYS.request
    -----------------------------------------------------------------
    local function punch()
        if S.t < (S.cd.jab or 0) then return busy("cooling down") end
        return SYS.request("punch", function()
            local ok = startJab()
            if ok then S.cd.jab = S.t + K.PUNCH_COOLDOWN; S.why = "punch" end
            return ok
        end, CONFIG.JAB_REACH)
    end
    local function heavy()
        if S.t < S.cd.punch then return busy("cooling down") end
        return SYS.request("heavy punch", startPunch, CONFIG.HEAVY_RANGE * 0.7)
    end
    local function barrage()
        if S.t < S.cd.barrage then return busy("cooling down") end
        return SYS.request("barrage", startBarrage, CONFIG.BARRAGE_CATCH * 0.6)
    end
    POWER{ id = "punch", label = "PUNCH", start = punch, act = "jab", step = stepJab }
    POWER{ id = "heavy", label = "HEAVY PUNCH", start = heavy, act = "punch", step = stepPunch }
    POWER{ id = "barrage", label = "BARRAGE", start = barrage, act = "barrage", step = stepBarrage }

    -----------------------------------------------------------------
    -- KNIVES: a fan of knives thrown at the nearest living thing (or straight ahead)
    -----------------------------------------------------------------
    local function startKnives()
        if S.act then return busy("busy") end
        if S.t < (S.cd.knives or 0) then return busy("cooling down") end
        S.act = { kind = "knives", t0 = S.t, thrown = false }
        S.why = "knives"
        return true
    end
    local function throwKnives()
        local f = S.face
        local hx, hy = fistPos(S.P, true)
        if not fin(hx) then return end
        local aim = (f > 0) and 0 or 180
        local R = S.life.near
        if R and R.x and S.life.nearD and S.life.nearD < 30 and (R.x - hx) * f > 0 then
            aim = math.deg(atan2(R.y - hy, R.x - hx))
        end
        local N, thrown = CONFIG.KNIFE_COUNT, 0
        for i = 1, N do
            local a = aim + (N > 1 and ((i - 1) / (N - 1) - 0.5) * CONFIG.KNIFE_SPREAD or 0) + rand(-2, 2)
            local r = math.rad(a)
            local sp = CONFIG.KNIFE_SPEED * rand(0.92, 1.08)
            local q = fx(S.knives, "knife", hx, hy, a, CONFIG.KNIFE_SIZE[1], CONFIG.KNIFE_SIZE[2], 99,
                         cos(r) * sp, sin(r) * sp, { flown = 0 })
            if q then thrown = thrown + 1 end
        end
        playSound(CONFIG.SND_KNIFE)
        log("[Stand] knives thrown: " .. thrown)
    end
    local function stepKnives(A)
        local age = S.t - A.t0
        local Q = S.P.pose
        if age < 0.18 then armSet(Q.armF, 150 * (age / 0.18), 40)          -- the arm raised over the shoulder
        elseif age < 0.3 then
            armSet(Q.armF, 150 - 70 * ((age - 0.18) / 0.12), 10)
            if not A.thrown then A.thrown = true; throwKnives() end
        elseif age < 0.5 then armSet(Q.armF, 80, 10)
        else S.act = nil; S.cd.knives = S.t + CONFIG.KNIVES_COOLDOWN end
    end
    -- flying, sticking and fading knives (every tick, even while time is stopped)
    local function knivesTick()
        local dt = S.dt
        local i = 1
        while i <= seqLen(S.knives) do
            local q = S.knives[i]
            local gone = not isValid(q.c.e)
            if not gone then
                if q.stuck then
                    local px, py = getPos(q.stuck)
                    local pa = getAngle(q.stuck)
                    if px and fin(pa) then
                        local ox, oy = rot(q.ox, q.oy, pa - q.pa0)
                        q.x, q.y, q.a = px + ox, py + oy, q.a0 + (pa - q.pa0)
                    end
                    gone = S.t - q.stickT > CONFIG.KNIFE_STICK or not px
                else
                    local frozen = S.ts and q.flown >= CONFIG.KNIFE_TS_DIST
                    if not frozen then
                        local nx, ny = q.x + q.vx * dt, q.y + q.vy * dt
                        q.flown = q.flown + sqrt((nx - q.x) ^ 2 + (ny - q.y) ^ 2)
                        q.x, q.y = nx, ny
                        q.fly = (q.fly or 0) + dt
                        -- the tip touches a part of a living thing (its user is never hit)
                        local r = math.rad(q.a)
                        local tx, ty = q.x + cos(r) * CONFIG.KNIFE_SIZE[1] * 0.45, q.y + sin(r) * CONFIG.KNIFE_SIZE[1] * 0.45
                        local H, n = partsIn(tx, ty, 0.3, 0.3, 1)
                        if n > 0 then
                            local h = H[1]
                            hurt(h.p, CONFIG.KNIFE_DAMAGE)
                            push(h.p, q.vx * 0.12, q.vy * 0.12)
                            bleed(tx, ty, 2, (q.vx >= 0) and 1 or -1)
                            playSound(CONFIG.SND_KNIFE_HIT)
                            local px, py = getPos(h.p)
                            q.stuck, q.stickT = h.p, S.t
                            q.pa0, q.a0 = getAngle(h.p) or 0, q.a
                            q.ox, q.oy = q.x - (px or q.x), q.y - (py or q.y)
                        end
                        gone = q.fly > CONFIG.KNIFE_LIFE
                    end
                end
            end
            if gone then
                give(q.c); S.knives[i] = S.knives[seqLen(S.knives)]; S.knives[seqLen(S.knives)] = nil
            else
                sprDraw(q.c, q.x, q.y, q.a, CONFIG.KNIFE_SIZE[1], CONFIG.KNIFE_SIZE[2], 1)
                i = i + 1
            end
        end
    end
    local function knivesStop(hard)
        if not hard then return end
        for i = 1, seqLen(S.knives) do give(S.knives[i].c) end
        S.knives = {}
    end
    POWER{ id = "knives", label = "KNIVES", start = startKnives, act = "knives", step = stepKnives,
           tick = knivesTick, stop = knivesStop,
           ai = { extra = true }, ready = function() return S.t >= (S.cd.knives or 0) end }

    -----------------------------------------------------------------
    -- TIME STOP: everything but its user and itself freezes, and is let go exactly as it was
    -----------------------------------------------------------------
    local function tint(on, alpha)
        local c = S.tintC
        if not c then
            c = take("tint"); S.tintC = c
            if not c then return end
        end
        if not on then sprHide(c); return end
        local cx, cy = camPos()
        local C = CONFIG.TS_TINT
        sprScale(c, 260 / (CONFIG.TEX_PX.tint[1] * TEXEL), 160 / (CONFIG.TEX_PX.tint[2] * TEXEL))
        sprMove(c, cx, cy, 0)
        if c.al == nil or abs((alpha or C[4]) - c.al) > 0.02 then
            c.al = alpha or C[4]; setColor(c.e, C[1], C[2], C[3], c.al)
        end
        sprShow(c)
    end
    local function freezeOne(v)
        local id = idOf(v)
        if not id or S.own[id] or S.ts.frozen[id] ~= nil or isDeviceId(id) then return end
        local e = ent(id)
        if not e then return end
        if truthy(call(e, "isFrozen")) then S.ts.frozen[id] = false; return end   -- frozen already: not ours to free
        if containsAny(lowName(e), CONFIG.NEVER_FREEZE) then S.ts.frozen[id] = false; return end
        local vx, vy = getVel(e)
        local w = call(e, "getAngularVelocity")
        BUD.n = BUD.n + 1
        if pcall(e.freeze, e, 1) then
            S.ts.frozen[id] = { e = e, vx = fin(vx) and vx or 0, vy = fin(vy) and vy or 0, w = fin(w) and w or 0 }
            S.ts.n = S.ts.n + 1
        end
    end
    local function endTimeStop()
        local T = S.ts
        if not T then return end
        S.ts = nil
        local n = 0
        for id, q in pairs(T.frozen) do
            if q and isValid(q.e) then
                BUD.n = BUD.n + 1
                pcall(q.e.freeze, q.e, 0)
                local p = S.tsPush[id]
                setVel(q.e, q.vx + (p and p.vx or 0), q.vy + (p and p.vy or 0))
                if q.w ~= 0 then call(q.e, "setAngularVelocity", q.w) end
                n = n + 1
            end
        end
        -- blows on things that were not frozen land now too
        for id, p in pairs(S.tsPush) do
            if not T.frozen[id] and isValid(p.e) then local ox, oy = getVel(p.e); setVel(p.e, (ox or 0) + p.vx, (oy or 0) + p.vy) end
        end
        S.tsPush = {}
        S.cd.timestop = S.t + CONFIG.TS_COOLDOWN
        playSound(CONFIG.SND_TS_END)
        tint(false)
        log("[Stand] time moves again (" .. n .. " things let go)")
    end
    local function startTimeStop()
        if S.ts then return busy("time is already stopped") end
        if S.t < (S.cd.timestop or 0) then return busy("cooling down") end
        S.ts = { t0 = S.t, endT = S.t + CONFIG.TS_TIME, frozen = {}, n = 0, list = nil, i = 0, scanT = 0, tickT = 0, tock = false }
        S.tsPush = {}
        playSound(CONFIG.SND_TS_START)
        if fin(S.A.x) then ringAt(S.A.x, S.A.y, 0.7, 40, CONFIG.GOLD) end
        shake(CONFIG.SHAKE_HIT * 3)
        log("[Stand] time stop")
        S.why = "time stop"
        return true
    end
    local function timeStopTick()
        local T = S.ts
        if not T then return end
        if not S.on or S.dead then endTimeStop(); return end
        local age = S.t - T.t0
        local C = CONFIG.TS_TINT
        tint(true, C[4] * min(1, age / 0.5) * min(1, (T.endT - S.t) / 0.4 + 0.15))
        -- freezing, a few at a time; newcomers are frozen too
        if not T.list and S.t >= T.scanT then
            T.scanT = S.t + CONFIG.TS_RESCAN
            local L = {}
            for _, name in ipairs({ "living", "inside" }) do
                local a = trigArray(name)
                if a then for i = 1, min(seqLen(a), CONFIG.TRIG_LIST_MAX) do L[seqLen(L) + 1] = a[i] end end
            end
            for _, R in pairs(S.life.roots) do
                for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do L[seqLen(L) + 1] = R.parts[i]._id end
            end
            T.list, T.i = L, 0
        end
        if T.list then
            for _ = 1, CONFIG.TS_PER_TICK do
                T.i = T.i + 1
                local v = T.list[T.i]
                if v == nil then T.list = nil; break end
                pcall(freezeOne, v)
            end
        end
        if S.t >= T.tickT then
            T.tickT = S.t + 0.5; T.tock = not T.tock
            playSound(T.tock and CONFIG.SND_TOCK or CONFIG.SND_TICK)
        end
        if S.t >= T.endT then endTimeStop() end
    end
    POWER{ id = "timestop", label = "TIME STOP", start = startTimeStop, tick = timeStopTick,
           stop = function() endTimeStop() end,
           ai = { surrounded = true }, ready = function() return not S.ts and S.t >= (S.cd.timestop or 0) end }

    -----------------------------------------------------------------
    -- GUARD: it floats in front of its user, arms crossed up, a shield glowing ahead.
    -- Blows on its user are mostly given back (GUARD_TAKEN), and anything pressing on the shield is pushed away.
    -----------------------------------------------------------------
    local function wardEnd(tired)
        local G = S.ward
        if not G then return end
        S.ward = nil
        if G.shield then give(G.shield) end
        S.engage, S.returning = nil, true
        S.cd.ward = S.t + (tired and K.GUARD_RECOVER or 0.3)
        playCues(K.CUE_GUARD_DOWN)
        log("[Stand] guard " .. (tired and "worn out: it needs " .. K.GUARD_RECOVER .. " s to recover" or "lowered")
            .. ((G.hitN or 0) > 0 and (" (" .. G.hitN .. " blows blocked)") or ""))
    end
    local function wardStart(ai, why)
        S.ward = { t0 = S.t, endT = S.t + (ai and K.GUARD_AUTO or K.GUARD_MAX), ai = ai, hitN = 0,
                   shield = take("aura"), pushT = 0 }
        S.pending, S.returning = nil, nil
        playCues(K.CUE_GUARD_UP)
        if fin(S.A.x) then ringAt(S.A.x + S.face * 0.4, S.A.y, 0.3, 1.8, CONFIG.GUARD_COL) end
        S.why = why or "guard"
        if ai then log("[Stand] " .. S.why) end
        return true
    end
    local function guard(role)
        if S.ward and not S.ward.ai then wardEnd(false); S.noAutoT = S.t + K.NO_AUTO_AFTER; return true end
        if S.ward then S.ward.ai, S.ward.endT = false, S.t + K.GUARD_MAX; return true end   -- holds an auto guard
        if S.act or (S.queue or 0) > 0 or S.queueHeavy then return busy("busy with a move") end
        if S.t < (S.cd.ward or 0) then return busy("still recovering from its last guard") end
        if role ~= "button" and S.t < (S.noAutoT or 0) then return busy("you just lowered the guard") end
        return wardStart(role ~= "button")
    end
    -- the danger to its user: what was thrown at it, or a living thing rushing in
    local function dangerX(u)
        if S.threat and fin(S.threat.x) then return S.threat.x end
        local best, bd
        for _, R in pairs(S.life.roots) do
            if R.x and not R.dead then
                local d = abs(R.x - u.x)
                if d < K.RUSH_DIST and abs(R.y - u.y) < 1.8 and (not bd or d < bd) then best, bd = R, d end
            end
        end
        if not best then return nil end
        local vx = 0
        local p = best.core or (best.parts and best.parts[1])
        if p then vx = getVel(p) or 0 end
        local toward = ((u.x - best.x) >= 0) and vx or -vx
        return best.x, toward
    end
    -- it guards by itself the moment its user is hurt or something rushes at it
    local function autoGuard()
        if not K.AUTO_GUARD or S.ward or S.dead or not S.on or S.summon then return end
        local u = S.user
        if not (u and fin(u.x)) then return end
        if S.act or (S.queue or 0) > 0 or S.queueHeavy or S.t < (S.cd.ward or 0) or S.t < (S.noAutoT or 0) then return end
        local hurtNow = S.userHurtT and S.t - S.userHurtT < 0.2
        local dx, toward = dangerX(u)
        local rushing = (S.threat ~= nil) or (dx and toward and toward > K.RUSH_SPEED)
        if hurtNow or rushing then
            wardStart(true, hurtNow and "its user was attacked: it guards" or "something rushes at its user: it guards")
            S.userHurtT = nil
        end
    end
    local function wardTick()
        autoGuard()
        local G = S.ward
        if not G then return end
        if S.t >= G.endT then wardEnd(not G.ai); return end
        local u = S.user
        if u and fin(u.x) then
            local tx = dangerX(u) or SYS.target()
            local face = tx and ((tx >= u.x) and 1 or -1) or u.face
            S.face = face
            S.engage = { x = u.x + face * K.GUARD_FRONT, y = u.y + 0.25 }
            if G.ai and (S.userHurtT and S.t - S.userHurtT < 0.3) then G.endT = max(G.endT, S.t + 0.6) end  -- still attacked
        end
        local c = G.shield
        if c and fin(S.A.x) then
            local pulse = 0.5 + 0.5 * sin(S.t * 7)
            local col = CONFIG.GUARD_COL
            sprDraw(c, S.A.x + S.face * 0.55, S.A.y - 0.1, 0, K.SHIELD_SIZE[1] * (0.9 + 0.1 * pulse), K.SHIELD_SIZE[2], nil)
            sprColor(c, col[1], col[2], col[3], 0.35 + 0.15 * pulse)
        end
        -- deflect: whatever presses on the shield is pushed away
        if fin(S.A.x) and S.t >= (G.pushT or 0) then
            G.pushT = S.t + K.DEFLECT_EVERY
            local sx = S.A.x + S.face * 0.6
            local H, n = partsIn(sx + S.face * K.DEFLECT_RANGE * 0.5, S.A.y - 0.2, K.DEFLECT_RANGE * 0.5 + 0.3, 1.2, 6)
            if n > 0 then
                local done = {}
                for i = 1, n do
                    local h = H[i]
                    if h.R and not done[h.R] then
                        done[h.R] = true
                        pushBody(h.R, S.face * K.DEFLECT_PUSH, 1.5)
                        sparkAt(h.x, h.y, 0.8)
                        G.hitN = (G.hitN or 0) + 1
                    end
                end
                ringAt(sx, S.A.y, 0.2, 1.2, CONFIG.GUARD_COL)
                playCues(K.CUE_DEFLECT)
            end
        end
        if S.frame % 4 == 0 and fin(S.A.x) then
            orbAt(S.A.x + S.face * 0.6, S.A.y + rand(-0.9, 0.6), rand(0.08, 0.14), 0.35, CONFIG.GUARD_COL, S.face * 0.4, 0.3)
        end
    end
    local function wardAnim(P, t)
        if not S.ward then return false end
        local Q = P.pose
        local b = sin(t * 8) * 3
        armSet(Q.armF, 105 + b, 115); armSet(Q.armB, 95 - b, 125)
        legSet(Q.legF, 20, -30); legSet(Q.legB, -8, -22)
        Q.lean = 8
        return true
    end
    POWER{ id = "guard", label = "GUARD", start = guard, tick = wardTick, anim = wardAnim,
           stop = function() wardEnd(false) end, shield = function() return S.ward ~= nil end,
           ai = { defend = true }, ready = function() return S.t >= (S.cd.ward or 0) and not S.act end }

    -----------------------------------------------------------------
    -- TURN: it faces the other way for a few seconds
    -----------------------------------------------------------------
    POWER{ id = "turn", label = "TURN", start = function()
        S.face = -S.face
        S.faceHold = { f = S.face, t = S.t + K.TURN_HOLD }
        S.why = "turned"
        return true
    end, safe = true }

    -----------------------------------------------------------------
    -- THE USER'S AURA KANJI: while the stand is out, kanji float up around its user
    -----------------------------------------------------------------
    local kanjiT = 0
    POWER{ id = "userkanji", tick = function()
        if not K.AURA_KANJI or not S.on or S.dead or S.summon then return end
        local u = S.user
        if not (u and fin(u.x)) or S.t < kanjiT then return end
        kanjiT = S.t + K.AURA_KANJI_EVERY * rand(0.8, 1.25)
        local side = (math.random() < 0.5) and -1 or 1
        kanjiAt(u.x + side * rand(0.45, 1.15), u.y + rand(-0.4, 0.9), rand(K.AURA_KANJI_SIZE[1], K.AURA_KANJI_SIZE[2]), side)
    end }
end
