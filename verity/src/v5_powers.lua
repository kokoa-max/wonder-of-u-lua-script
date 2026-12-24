---------------------------------------------------------------------
-- 11. ITS LIFE: damage comes from its colliders (and from the body it is inside). 200 health; at 0 it
--     collapses, and after REVIVE_TIME it gets back up (REVIVE_TIME 0: it stays dead).
---------------------------------------------------------------------
function K.hurtSelf(dmg, x, y, k)
    if S.down then return end
    dmg = dmg * CONFIG.DAMAGE_TAKEN * ((k == "head") and CONFIG.HEAD_MULT or 1)
    if dmg <= 0 then return end
    S.hp = max(0, S.hp - dmg)
    S.taken = S.taken + dmg
    S.hurtT, S.lastHurtT = S.t, S.t
    if x then K.bleed(x, y, clamp(floor(dmg / 12) + 1, 1, 4)) end
    if dmg >= CONFIG.STAGGER_DMG then S.flinchT = S.t end
    if S.t - (S.hurtSndT or -9) > 0.45 then S.hurtSndT = S.t; playCues(CONFIG.CUE_HURT) end
    if S.t - (S.hurtLogT or -9) > 1 then
        S.hurtLogT = S.t
        log(string.format("[Verity] hurt in the %s: -%d (health %d/%d)", tostring(k), floor(dmg + 0.5), floor(S.hp + 0.5), CONFIG.HEALTH))
    end
    if S.hp <= 0 then K.die() end
end
function K.die()
    if S.down then return end
    if S.form == "possess" then K.unpossess("its health ran out") end
    S.down, S.downT = true, S.t
    S.deaths = S.deaths + 1
    if S.act and S.act.kind == "enter" then K.enterReset() end
    S.act = nil
    S.reach.F, S.reach.B = nil, nil
    S.leanAdd, S.headAdd = 0, 0
    playCues(CONFIG.CUE_DIE)
    K.shake(0.07, 0.3)
    log("[Verity] its health is gone: it collapses" .. ((CONFIG.REVIVE_TIME > 0) and (" (it gets back up in " .. CONFIG.REVIVE_TIME .. " s)") or ""))
end
function K.healthStep()
    -- colliders: half of them are read each tick
    if S.form == "verity" and not S.down then
        local half = S.frame % 2
        for i = 1, seqLen(CONFIG.HITBOX) do
            local H = S.hb[i]
            if H and (i % 2 == half) and isValid(H.e) then
                local lost = K.blockHp(H.e, H.hp)
                if lost > 0 then K.hurtSelf(lost, H.x, H.y, H.k) end
            end
        end
    elseif S.form == "possess" and S.poss and S.frame % 2 == 0 then
        -- inside a body: hits on that body's trunk hurt Verity
        local Q = S.poss
        for i = 1, seqLen(Q.watch) do
            local w = Q.watch[i]
            if isValid(w.p) then
                local lost = K.blockHp(w.p, w.B)
                if lost > 0 then local x, y = partPos(w.p); K.hurtSelf(lost, x, y, "the body it wears") end
            end
        end
    end
    -- falling down and getting back up
    local want = 0
    if S.down then
        want = 88
        if CONFIG.REVIVE_TIME > 0 and S.t - S.downT >= CONFIG.REVIVE_TIME then
            S.down = false
            S.hp = CONFIG.HEALTH
            S.revives = S.revives + 1
            S.lastHurtT = S.t
            playCues({ "groan" })
            log("[Verity] it gets back up (health " .. floor(S.hp) .. ")")
        end
    end
    local k = perTick(S.down and 0.12 or 0.1, S.dt)
    local was = S.tilt
    S.tilt = S.tilt + (want - S.tilt) * k
    if abs(S.tilt - want) < 0.3 then S.tilt = want end
    S.lie = sin(S.tilt * D2R) * 28
    if was < 70 and S.tilt >= 70 and S.A.x then K.dustAt(S.A.x + S.fs * 1.0, S.A.y, 4, 1.0); playCues({ "thud" }) end
    if not S.down and CONFIG.REGEN > 0 and S.hp < CONFIG.HEALTH and S.t - S.lastHurtT > 4 then
        S.hp = min(CONFIG.HEALTH, S.hp + CONFIG.REGEN * S.dt)
    end
end

---------------------------------------------------------------------
-- 12. MOVING: the walker gets the speed; the walk cycle follows the ground it covers (no sliding feet)
---------------------------------------------------------------------
function K.moveStep()
    local Wk = S.walker
    if S.poss and (S.poss.rise or 1) < 1 then S.wantVx = 0 end      -- the body is still getting up
    local want = S.wantVx or 0
    if S.down or (S.act and S.act.still) then want = 0 end
    K.walkerDrive(want)
    if S.wantFace and S.wantFace ~= S.face and S.t - S.turnT > 0.3 and not S.down then S.face, S.turnT = S.wantFace, S.t end
    local rate = S.dt * 2 / CONFIG.TURN_TIME
    if S.fs < S.face then S.fs = min(S.face, S.fs + rate) elseif S.fs > S.face then S.fs = max(S.face, S.fs - rate) end
    local x = S.A.x
    if x and S.lastAX then
        local d = (x - S.lastAX) * S.face
        if abs(d) < 1 then
            local stride = lerp(CONFIG.STRIDE[1], CONFIG.STRIDE[2], S.run) * (S.strideK or 1) * CONFIG.PX * S.grow
            S.phase = S.phase + d / stride
            local ps = CONFIG.POSSESS_STRIDE * (1 + 0.6 * (S.prun or 0))
            S.pphase = (S.pphase or 0) + d / ps
        end
    end
    S.lastAX = x
    local v = abs(Wk and Wk.vx or 0)
    -- full steps from a slow walk on; slower = shorter steps (the stride and the cycle always match)
    S.amp = S.amp + (clamp(v / 0.45, 0, 1) - S.amp) * perTick(0.2, S.dt)
    S.strideK = clamp(0.45 + 0.55 * v / CONFIG.WALK_SPEED, 0.45, 1)
    S.run = S.run + (clamp((v - CONFIG.WALK_SPEED * 1.2) / (CONFIG.RUN_SPEED * 0.7 - CONFIG.WALK_SPEED), 0, 1) - S.run) * perTick(0.12, S.dt)
    S.prun = clamp((v - CONFIG.POSSESS_WALK) / (CONFIG.POSSESS_RUN - CONFIG.POSSESS_WALK), 0, 1)
end

---------------------------------------------------------------------
-- 13. BODIES: a living's parts by name (Head, UpperBody, MiddleBody...), read once per body
---------------------------------------------------------------------
function K.byName(R)
    if R.by then return R.by end
    local by = {}
    for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do
        local p = R.parts[i]
        local nm = tostring(call(p, "getName") or "")
        if nm ~= "" and not by[nm] then by[nm] = p end
    end
    R.by = by
    return by
end
function K.belly(R)
    local by = K.byName(R)
    return by.MiddleBody or by.LowerBody or by.UpperBody or R.core
end
function K.trunk(R)
    local by = K.byName(R)
    return by.UpperBody or by.MiddleBody or R.core
end

---------------------------------------------------------------------
-- 15. STAB: the arm winds back, shoots forward (stretching) into the living's belly, digs and twists
--     inside it, and rips back out
---------------------------------------------------------------------
function K.startStab(R)
    S.act = { kind = "stab", R = R, t0 = S.t, still = true, rechase = 0 }
    S.cd.stab = S.t + CONFIG.STAB_COOLDOWN
    if R then
        K.stabAim(S.act)
        local x = S.act.ax
        if x then
            S.wantFace = (x >= S.A.x) and 1 or -1; S.face = S.wantFace
            -- too far for its arm: it rushes in first, tracking the living, then stabs
            if abs(x - S.A.x) > CONFIG.STAB_CLOSE + 0.3 then S.act.chase, S.act.still = true, false end
        end
    end
end
-- the nearest living to go for: in front first, then behind (it turns round)
function K.findTarget(range)
    local best, bd, back, bk = nil, range, nil, range
    for _, R in pairs(S.life.roots) do
        if R.x and not R.dead and not R.brainless and abs(R.y - S.A.y - 1.0) < 2.6 then
            local dx = (R.x - S.A.x) * S.face
            if dx > -0.4 then if dx < bd then best, bd = R, dx end
            elseif -dx < bk then back, bk = R, -dx end
        end
    end
    return best or back
end
-- where it aims, read every tick: the living's belly, or (if it has none) the part of it nearest to
-- Verity's shoulder. If that living is gone or dead, it picks the next nearest one.
function K.stabAim(A)
    local R = A.R
    if R and (R.dead or R.brainless or not (R.core and isValid(R.core))) then R = nil end
    if not R and not A.hit then
        R = K.findTarget(CONFIG.STAB_SEEK)
        if R then A.R, A.p, A.retarget = R, nil, (A.retarget or 0) + 1 end
    end
    if not R then A.R, A.ax, A.ay = nil, nil, nil; return end
    if not (A.p and isValid(A.p)) then
        local by = K.byName(R)
        A.p = by.MiddleBody or by.LowerBody or by.UpperBody
        if not A.p then
            -- an unusual living: its part nearest to the shoulder
            local sx, sy = S.A.x + S.face * 0.2, S.A.y + 1.4
            local bd
            for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do
                local q = R.parts[i]
                local x, y = partPos(q)
                if x then
                    local d = (x - sx) ^ 2 + (y - sy) ^ 2
                    if not bd or d < bd then bd, A.p = d, q end
                end
            end
            A.p = A.p or R.core
        end
    end
    local x, y = partPos(A.p)
    if x then A.ax, A.ay = x, y end
end
-- how far the aim point is from its shoulder (m)
function K.stabDist(A)
    if not A.ax then return 99 end
    local sx, sy = S.A.x + S.face * 0.15, S.A.y + 1.45
    return sqrt((A.ax - sx) ^ 2 + (A.ay - sy) ^ 2)
end
function K.stabStep(A)
    local T = CONFIG.STAB_TIMES
    local sh = S.P and S.P.shoulderF
    if not sh then S.act = nil; return end
    K.stabAim(A)
    -- it keeps turning to face the living until the claw is on its way
    local k0 = S.t - A.t0
    if A.ax and not A.chase and k0 < T[1] then
        local want = (A.ax >= S.A.x) and 1 or -1
        if want ~= S.face then S.wantFace = want; S.face = want end
    end
    if A.chase then
        -- rushing in: it keeps turning toward the living and runs until its arm can reach
        local dx = A.ax and (A.ax - S.A.x)
        if not dx or S.t - A.t0 > CONFIG.STAB_CHASE or abs(dx) <= CONFIG.STAB_CLOSE then
            A.chase, A.still, A.t0 = false, true, S.t
            S.wantVx = 0
            if dx then S.wantFace = (dx >= 0) and 1 or -1; S.face = S.wantFace end
        else
            S.wantFace = (dx >= 0) and 1 or -1
            S.wantVx = S.wantFace * CONFIG.RUN_SPEED * 0.75
            S.reach.F = { x = sh[1] + 30, y = sh[2] - 50, wrist = -20 }
            return
        end
    end
    -- winding up and the living stepped out of reach: it rushes in again
    if k0 < T[1] and A.ax and abs(A.ax - S.A.x) > CONFIG.STAB_CLOSE + 0.9 and A.rechase < CONFIG.STAB_RECHASE then
        A.rechase = A.rechase + 1
        S.crouch = 0
        A.chase, A.still, A.t0 = true, false, S.t
        return
    end
    local k = S.t - A.t0
    -- it bends to the living: crouches and leans down to a low one, rises and leans back for a high one.
    -- the bend grows in the wind-up, holds while the claw is in, and eases off as the claw comes out
    local T4 = T[1] + T[2] + T[3]
    local bendK = (k < T[1]) and easeIO(k / T[1]) or ((k < T4) and 1 or (1 - easeIO(clamp((k - T4) / T[4], 0, 1))))
    if A.ax then
        local low = clamp(((S.A.y + 1.45) - A.ay) / 0.8, -1, 1) * CONFIG.STAB_BEND      -- >0: below its chest
        A.low = lerp(A.low or low, low, 0.25)
    end
    local lw = (A.low or 0) * bendK
    S.crouch = 3 * math.max(0, lw)
    local bendLean = 30 * math.max(0, lw) - 8 * math.max(0, -lw)
    local back = { sh[1] - 34, sh[2] - 26 }
    -- where it aims: the tracked point on the living (read this tick), or straight ahead as far as it reaches
    local tx, ty
    if A.ax then tx, ty = toLocal(A.ax, A.ay) end
    if not tx then tx, ty = sh[1] + CONFIG.STAB_RANGE / CONFIG.PX, sh[2] - 10 end
    local far = sqrt((tx - sh[1]) ^ 2 + (ty - sh[2]) ^ 2)
    local reachPx = (CONFIG.STAB_RANGE + 0.4) / CONFIG.PX
    if far > reachPx then tx, ty = sh[1] + (tx - sh[1]) * reachPx / far, sh[2] + (ty - sh[2]) * reachPx / far end
    if k < T[1] then
        local q = easeIO(k / T[1])
        S.reach.F = { x = lerp(sh[1] + 20, back[1], q), y = lerp(sh[2] - 80, back[2], q), wrist = -20 }
        S.leanAdd = -5 * q + bendLean
    elseif k < T[1] + T[2] then
        local q = (k - T[1]) / T[2]
        if not A.sent then A.sent = true; playCues(CONFIG.CUE_STAB) end
        S.reach.F = { x = lerp(back[1], tx, q * q), y = lerp(back[2], ty, q * q), wrist = 0, stretch = true }
        S.leanAdd = lerp(-5, 12, q) + bendLean
        -- the claw homes in on the living; whatever part of it the tip touches is stabbed (or anyone in the way)
        local tip = S.G and S.G.tipF
        if not A.touch and tip and q > 0.2 then
            local hits, n = partsIn(tip[1], tip[2], 0.45, 0.55, 4)
            local h
            for i = 1, n do
                if hits[i].R == A.R then h = hits[i]; break end
                if not h and not hits[i].R.brainless then h = hits[i] end
            end
            if h then
                A.touch = true
                if h.R ~= A.R then A.R = h.R end
                A.p, A.ax, A.ay = h.p, h.x, h.y
                tx, ty = toLocal(h.x, h.y)
            elseif A.ax and sqrt((tip[1] - A.ax) ^ 2 + (tip[2] - A.ay) ^ 2) <= CONFIG.STAB_TOUCH then
                A.touch = true
            end
        end
    elseif k < T[1] + T[2] + T[3] then
        if not A.hitDone then
            A.hitDone = true
            local x, y = A.ax, A.ay
            if x and A.p and isValid(A.p) and (A.touch or far <= reachPx + 0.3 / CONFIG.PX) then
                A.hit = true
                S.stabs = S.stabs + 1
                hurt(A.p, CONFIG.STAB_DAMAGE)
                local SX, SY = W(sh[1], sh[2])
                K.bladeFire(CONFIG.BLADE_STAB, SX, SY, x, y)
                K.bleed(x, y, 3, -S.face, 0.5)
                playCues({ "squelch" })
                K.shake(0.03, 0.12)
                log("[Verity] its arm shoots into the living")
            elseif A.R and A.rechase < CONFIG.STAB_RECHASE and A.ax then
                -- the living is still out of reach: it rushes in again and stabs again
                A.rechase = A.rechase + 1
                A.chase, A.still, A.t0, A.sent, A.hitDone, A.touch = true, false, S.t, nil, nil, nil
                S.crouch = 0
                return
            else
                A.t0 = A.t0 - T[3]           -- nothing there: straight to pulling back
                return
            end
        end
        -- inside: the claw digs and twists
        local q = (k - T[1] - T[2]) / T[3]
        S.reach.F = { x = tx + sin(q * 30) * 5, y = ty + cos(q * 23) * 4, wrist = 30 * sin(q * pi), stretch = true }
        S.leanAdd = 12 + bendLean
        if S.frame % 4 == 0 and A.ax then K.bleed(A.ax, A.ay, 1, -S.face) end
    elseif k < T[1] + T[2] + T[3] + T[4] then
        if A.hit and not A.torn then
            -- it rips the claw back out
            A.torn = true
            local x, y = partPos(A.p)
            hurt(A.p, 10)
            if x then K.bleed(x, y, 5, -S.face, 1) end
            playCues(CONFIG.CUE_TEAR)
            K.shake(0.05, 0.2)
            pushBody(A.R, -S.face * 3, 1.5)
            log("[Verity] it rips its claw back out of the living")
        end
        local q = easeIO((k - T[1] - T[2] - T[3]) / T[4])
        S.reach.F = { x = lerp(tx, sh[1] + 42, q), y = lerp(ty, sh[2] - 78, q), wrist = lerp(30, 35, q), stretch = true }
        S.leanAdd = lerp(12, 0, q) + bendLean
    else
        S.act, S.leanAdd, S.crouch = nil, 0, 0
        S.reach.F = nil
    end
end

---------------------------------------------------------------------
-- 16b. BARRAGE: it rushes at the living, grabs it (bending down for it if it is low, reaching up if it
--      is high), holds it up in the air and pounds it with a storm of punches from both fists (with
--      fading after-images, a heavy blow every few punches), then one huge punch throws it away
---------------------------------------------------------------------
function K.startBarrage(R)
    S.act = { kind = "barrage", R = R, t0 = S.t, still = false, hitIdx = -1, phase = "chase", ghostT = 0 }
    S.cd.barrage = S.t + CONFIG.BARRAGE_COOLDOWN
    if R and R.x then S.wantFace = (R.x >= S.A.x) and 1 or -1; S.face = S.wantFace end
    playCues({ "whoosh" })
    log("[Verity] barrage" .. (R and ": it rushes at the living" or ": nobody near, it punches the air"))
end
-- grabbing: its trunk is held, its arms, legs and head take the punches (the fists go right through it)
function K.barrageCatch(A)
    local R = A.R
    if not (R and R.parts) then return false end
    local by = K.byName(R)
    local trunk, limbs = {}, {}
    for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do
        local p = R.parts[i]
        local nm = tostring(call(p, "getName") or "")
        if nm == "UpperBody" or nm == "MiddleBody" or nm == "LowerBody" or nm == "Body" or nm == "Torso" then trunk[seqLen(trunk) + 1] = p
        else limbs[seqLen(limbs) + 1] = p end
    end
    if seqLen(trunk) == 0 then trunk[1] = R.core end
    if seqLen(limbs) == 0 then limbs = trunk end
    A.trunk, A.limbs, A.hold = trunk, limbs, by.MiddleBody or by.UpperBody or R.core
    local x, y = partPos(A.hold)
    if not x then return false end
    A.grabX, A.grabY = x, y
    A.still = true
    local dy = y - (S.A.y + CONFIG.BARRAGE_HOLD_Y)
    log("[Verity] barrage: it " .. ((dy < -0.3) and "bends down and grabs" or ((dy > 0.4) and "reaches up and grabs" or "grabs"))
        .. " the living and holds it still in the air")
    return true
end
-- REAL BLADES: a pool of the game's own spears and swords, spawned hidden and parked far up. When a
-- stab or a punch lands, one is put just before the part, aimed at it, and driven through it fast, so
-- the game's own blade damage happens (piercing, sticking in, bleeding). Then it is deleted and a fresh
-- one is spawned to take its place.
function K.bladesInit()
    if S.blades then return end
    S.blades = { ready = {}, live = {}, asked = {} }
end
function K.bladeAsk(alias)
    if not (spawn and spawn.create) or not S.A.x then return end
    local B = S.blades
    B.asked[alias] = (B.asked[alias] or 0) + 1
    local ok, id = pcall(spawn.create, alias, S.A.x, S.A.y + CONFIG.PARK_Y + 6)
    if ok then S.req[seqLen(S.req) + 1] = { kind = "blade", id = id, alias = alias }
    else B.asked[alias] = B.asked[alias] - 1; B.failed = (B.failed or 0) + 1 end
end
function K.bladeTake(alias, e)
    local B = S.blades
    if not B then return end
    B.asked[alias] = math.max(0, (B.asked[alias] or 1) - 1)
    S.own[e._id] = true
    BUD.n = BUD.n + 5
    pcall(e.freeze, e, 1)
    pcall(e.setCollisionEnabled, e, 0)
    pcall(e.setGravityScale, e, 0)
    pcall(e.setDraggable, e, 0)
    if not CONFIG.BLADE_VISIBLE then pcall(e.setVisible, e, 0) end
    B.ready[alias] = B.ready[alias] or {}
    local L = B.ready[alias]
    L[seqLen(L) + 1] = e
    if not B.said then B.said = true; log("[Verity] real blades ready (the game's own " .. CONFIG.BLADE_STAB .. " and " .. CONFIG.BLADE_PUNCH .. ")") end
end
-- drive one blade from (x0, y0) through (x1, y1); false if none is ready
function K.bladeFire(alias, x0, y0, x1, y1)
    local B = S.blades
    if not (CONFIG.REAL_BLADES and B) then return false end
    local L = B.ready[alias]
    local e
    while L and seqLen(L) > 0 and not e do
        local c = L[seqLen(L)]; L[seqLen(L)] = nil
        if isValid(c) then e = c end
    end
    if not e then return false end
    local dx, dy = x1 - x0, y1 - y0
    local d = sqrt(dx * dx + dy * dy)
    if d < 1e-3 then dx, dy, d = S.face, 0, 1 end
    local ux, uy = dx / d, dy / d
    local sx, sy = x1 - ux * CONFIG.BLADE_BACK, y1 - uy * CONFIG.BLADE_BACK
    local a = math.deg(atan2(-ux, uy)) + CONFIG.BLADE_TIP          -- its picture points up: turn the tip to the target
    BUD.n = BUD.n + 5
    pcall(e.setPosition, e, sx, sy)
    pcall(e.setAngle, e, a)
    pcall(e.setCollisionEnabled, e, 1)
    pcall(e.freeze, e, 0)
    setVel(e, ux * CONFIG.BLADE_SPEED, uy * CONFIG.BLADE_SPEED)
    B.live[seqLen(B.live) + 1] = { e = e, t0 = S.t }
    B.fired = (B.fired or 0) + 1
    return true
end
function K.bladesStep()
    if not CONFIG.REAL_BLADES then return end
    K.bladesInit()
    local B = S.blades
    -- spent blades are taken away
    for i = seqLen(B.live), 1, -1 do
        local Lv = B.live[i]
        if S.t - Lv.t0 >= CONFIG.BLADE_LIFE or not isValid(Lv.e) then
            if isValid(Lv.e) then BUD.n = BUD.n + 1; pcall(Lv.e.delete, Lv.e) end
            removeAt(B.live, i)
        end
    end
    -- the pools are topped up, one new blade a tick at most
    if (B.failed or 0) > 6 or S.frame % 2 ~= 0 then return end
    for _, alias in ipairs({ CONFIG.BLADE_STAB, CONFIG.BLADE_PUNCH }) do
        local n = seqLen(B.ready[alias] or {}) + (B.asked[alias] or 0)
        local want = (alias == CONFIG.BLADE_PUNCH) and CONFIG.BLADE_POOL or 2
        if n < want then K.bladeAsk(alias); return end
    end
end
function K.barrageHit(x, y, w, h, cap, dmg, push, lift)
    local hits, n = partsIn(x, y, w, h, cap)
    for i = 1, n do
        local hh = hits[i]
        hurt(hh.p, dmg)
        local ox, oy = getVel(hh.p)
        setVel(hh.p, (ox or 0) * 0.3 + S.face * push, (oy or 0) * 0.3 + lift)
    end
    return n, hits
end
-- the caught living: its trunk pulled to one spot every tick (set, not added, so no punch can carry it
-- away); punched limbs lose speed fast, so each hit is a sharp snap
function K.barrageHold(A, hx, hy)
    local H = A.hold
    if not (H and isValid(H)) then return false end
    local x, y = partPos(H)
    if not x then return false end
    A.recoil = (A.recoil or 0) * 0.8
    hx = hx or (S.A.x + S.face * (CONFIG.BARRAGE_HOLD + A.recoil))
    hy = hy or (S.A.y + CONFIG.BARRAGE_HOLD_Y)
    local vx, vy = (hx - x) * CONFIG.HOLD_PULL, (hy - y) * CONFIG.HOLD_PULL
    local m = sqrt(vx * vx + vy * vy)
    if m > CONFIG.HOLD_MAX then vx, vy = vx * CONFIG.HOLD_MAX / m, vy * CONFIG.HOLD_MAX / m end
    local T, keep = A.trunk, CONFIG.HOLD_KEEP
    for i = 1, seqLen(T) do
        local p = T[i]
        if isValid(p) then
            local ox, oy = getVel(p)
            setVel(p, vx + (fin(ox) and ox * keep or 0), vy + (fin(oy) and oy * keep or 0))
        end
    end
    if A.snapped then
        local d = 1 - CONFIG.LIMB_DAMP
        local any = false
        for p, till in pairs(A.snapped) do
            if S.t > till or not isValid(p) then A.snapped[p] = nil
            else
                any = true
                local ox, oy = getVel(p)
                if fin(ox) then setVel(p, ox * d, oy * d) end
            end
        end
        if not any then A.snapped = nil end
    end
    return true
end
-- one punch into the caught living: mostly an arm, leg or the head, sometimes the trunk
function K.barragePound(A, heavy, blade, fx, fy)
    local onLimb = math.random() < CONFIG.LIMB_SHARE
    local list = onLimb and A.limbs or A.trunk
    local np = seqLen(list)
    if np == 0 then return 0 end
    local p = list[math.random(1, np)]
    if not (p and isValid(p)) then return 0 end
    local x, y = partPos(p)
    if not x then return 0 end
    hurt(p, heavy and CONFIG.BARRAGE_HEAVY or CONFIG.BARRAGE_DAMAGE)
    if blade then K.bladeFire(CONFIG.BLADE_PUNCH, fx, fy, x, y) end
    if onLimb then
        push(p, S.face * (heavy and rand(8, 12) or rand(4, 7)), rand(-2, 3))
        A.snapped = A.snapped or {}
        A.snapped[p] = S.t + 0.12
    end
    A.recoil = heavy and 0.32 or 0.1             -- a heavy blow knocks the whole body back, then it is pulled in again
    if heavy then
        K.bleed(x, y, 2, S.face, 1.2)
        K.dustAt(x, y, 1, 0.5)
        K.shake(0.045, 0.1)
    elseif math.random() < 0.45 then K.bleed(x, y, 1, S.face) end
    return 1, x, y
end
-- fist after-images: copies of the punching hand left behind, fading out fast
function K.ghost(side)
    S.ghosts = S.ghosts or {}
    local h = K.SHOWN["hand" .. side]
    if not (h and h.px and h.sx) or seqLen(S.ghosts) >= 12 then return end
    local c = take("ghost")
    if not c then return end
    local j = 0.05
    local g = { c = c, t0 = S.t, x = h.px + rand(-j, j), y = h.py + rand(-j, j), a = (h.pa or 0) + rand(-8, 8) }
    sprScale(c, h.sx, h.sy)
    sprMove(c, g.x, g.y, g.a)
    sprColor(c, 1, 0.92, 0.55, CONFIG.GHOST_ALPHA)
    sprShow(c)
    S.ghosts[seqLen(S.ghosts) + 1] = g
end
function K.ghostsStep()
    local L = S.ghosts
    if not L then return end
    for i = seqLen(L), 1, -1 do
        local g = L[i]
        local age = S.t - g.t0
        if age >= CONFIG.GHOST_LIFE then give(g.c); removeAt(L, i)
        elseif S.frame % 2 == 0 then sprColor(g.c, 1, 0.92, 0.55, CONFIG.GHOST_ALPHA * (1 - age / CONFIG.GHOST_LIFE)) end
    end
end
function K.barrageStep(A)
    local P = S.P
    if not (P and P.shoulderF) then S.act = nil; return end
    local R = A.R
    if R and not (R.core and isValid(R.core)) then R = nil; A.R = nil end
    local tp = R and K.trunk(R)
    local wx, wy = nil, nil
    if tp and isValid(tp) then wx, wy = partPos(tp) end
    local f = S.face
    local sh, sb = P.shoulderF, P.shoulderB
    S.wantVx = 0
    -- 1. THE RUSH: it runs at the living, fists up, until it is close enough to grab it
    if A.phase == "chase" then
        local dx = wx and (wx - S.A.x)
        if dx and abs(dx) > CONFIG.BARRAGE_CATCH and S.t - A.t0 < CONFIG.BARRAGE_CHASE then
            S.wantFace = (dx >= 0) and 1 or -1
            S.wantVx = S.wantFace * CONFIG.RUN_SPEED * 0.8
            S.reach.F = { x = sh[1] + 30, y = sh[2] - 30, wrist = -10 }
            S.reach.B = { x = sb[1] + 25, y = sb[2] - 35, wrist = -10 }
            return
        end
        if dx and abs(dx) <= CONFIG.BARRAGE_CATCH + 0.5 then
            S.wantFace = (dx >= 0) and 1 or -1; S.face = S.wantFace; f = S.face
            if K.barrageCatch(A) then A.phase, A.g0 = "grab", S.t; return end
        end
        A.phase, A.p0 = "punch", S.t                  -- nobody in reach: it punches the air ahead
        A.still = true
    end
    -- 2. THE GRAB: it bends down (or reaches up) to the living, takes it in both claws and lifts it into place
    if A.phase == "grab" then
        local q = clamp((S.t - A.g0) / CONFIG.BARRAGE_GRAB, 0, 1)
        local e = easeIO(q)
        local hx = S.A.x + f * CONFIG.BARRAGE_HOLD
        local hy = S.A.y + CONFIG.BARRAGE_HOLD_Y
        local gx, gy = lerp(A.grabX, hx, e), lerp(A.grabY, hy, e)
        if not K.barrageHold(A, gx, gy) then A.hold = nil; A.phase, A.p0 = "punch", S.t; return end
        local low = clamp((hy - A.grabY) / 0.6, -1, 1)           -- >0: it is low (bend down), <0: high (reach up)
        local bend = (1 - e) * low
        S.crouch = 3 * math.max(0, bend)
        S.leanAdd = 32 * math.max(0, bend) - 8 * math.max(0, -bend)
        local tx, ty = toLocal(gx, gy)
        S.reach.F = { x = tx + 8, y = ty + 6, wrist = 60, stretch = true }
        S.reach.B = { x = tx - 6, y = ty - 6, wrist = 70, stretch = true }
        if q >= 1 then A.phase, A.p0 = "punch", S.t; S.crouch = 0; playCues({ "whoosh" }) end
        return
    end
    -- 3. THE STORM OF PUNCHES
    if A.hold and A.phase == "punch" and S.t - A.p0 < CONFIG.BARRAGE_TIME and not K.barrageHold(A) then A.hold = nil end
    local k = S.t - (A.p0 or S.t)
    local reachPx = CONFIG.BARRAGE_RANGE / CONFIG.PX
    local function aim(s0, jx, jy)
        local tx, ty
        if A.hold then
            -- the fists go right through the held body and out the other side
            tx, ty = toLocal(S.A.x + f * (CONFIG.BARRAGE_HOLD + 0.45), S.A.y + CONFIG.BARRAGE_HOLD_Y + 0.25)
        elseif wx then tx, ty = toLocal(wx, wy) else tx, ty = s0[1] + 150, s0[2] - 25 end
        tx, ty = tx + jx, ty + jy
        local d = sqrt((tx - s0[1]) ^ 2 + (ty - s0[2]) ^ 2)
        if d > reachPx then tx, ty = s0[1] + (tx - s0[1]) * reachPx / d, s0[2] + (ty - s0[2]) * reachPx / d end
        return tx, ty
    end
    local T = CONFIG.BARRAGE_TIME
    if k < T then
        local per = 1 / CONFIG.BARRAGE_RATE
        local idx = floor(k / per)
        local s = (k / per) - idx
        local side = (idx % 2 == 0) and "F" or "B"
        local other = (side == "F") and "B" or "F"
        local s1, so = P["shoulder" .. side], P["shoulder" .. other]
        local jx, jy = ((idx * 53) % 3 - 1) * 9, ((idx * 37) % 5 - 2) * 13
        local tx, ty = aim(s1, jx, jy)
        local cx, cy = s1[1] + 22, s1[2] - 48
        local q = (s < 0.5) and (s / 0.5) or (1 - (s - 0.5) / 0.5)
        S.reach[side] = { x = lerp(cx, tx, q ^ 0.7), y = lerp(cy, ty, q ^ 0.7), wrist = -5, stretch = true }
        S.reach[other] = { x = so[1] + 22, y = so[2] - 48, wrist = 40 }
        S.leanAdd = 10 + sin(k * 37) * 3
        S.headAdd = -6
        -- after-images of the fists
        A.ghostT = A.ghostT + S.dt * CONFIG.GHOSTS_PER_SEC
        if A.ghostT >= 1 then A.ghostT = A.ghostT - 1; K.ghost(side) end
        if s >= 0.45 and A.hitIdx < idx then
            A.hitIdx = idx
            local heavy = (idx % CONFIG.BARRAGE_HEAVY_EVERY) == CONFIG.BARRAGE_HEAVY_EVERY - 1
            local X, Y = W(tx, ty)
            local SX, SY = W(s1[1], s1[2])
            local n = 0
            local blade = heavy or (idx % CONFIG.BLADE_EVERY == 0)
            if A.hold then n = K.barragePound(A, heavy, blade, SX, SY)
            else
                local hits
                n, hits = K.barrageHit((SX + X) / 2, (SY + Y) / 2, abs(X - SX) / 2 + 0.3, abs(Y - SY) / 2 + 0.45, 2,
                                       heavy and CONFIG.BARRAGE_HEAVY or CONFIG.BARRAGE_DAMAGE, CONFIG.BARRAGE_PUSH, 0.8)
                if n > 0 and blade then K.bladeFire(CONFIG.BLADE_PUNCH, SX, SY, hits[1].x, hits[1].y) end
            end
            -- every punch has its own sound: a heavy one, then light ones
            if heavy then playCues(CONFIG.CUE_PUNCH) else playCues(CONFIG.CUE_JAB) end
            if n > 0 then
                S.barrageHits = (S.barrageHits or 0) + n
                if heavy and not A.hold then K.bleed(X, Y, 2, f); K.shake(0.04, 0.1) end
            end
        end
        return
    end
    -- 4. THE LAST PUNCH: wind back, then all its weight behind the front fist
    local fk = k - T
    if A.hold and not CONFIG.BARRAGE_THROW and not K.barrageHold(A) then A.hold = nil end
    local tx, ty = aim(sh, 0, 0)
    S.reach.B = { x = sb[1] + 15, y = sb[2] - 60, wrist = 40 }
    if fk < 0.16 then
        local q = easeIO(fk / 0.16)
        S.reach.F = { x = lerp(sh[1] + 22, sh[1] - 45, q), y = lerp(sh[2] - 48, sh[2] - 20, q), wrist = 30 }
        S.leanAdd = lerp(10, -12, q)
    elseif fk < 0.26 then
        local q = (fk - 0.16) / 0.1
        S.reach.F = { x = lerp(sh[1] - 45, tx, q * q), y = lerp(sh[2] - 20, ty, q * q), wrist = -5, stretch = true }
        S.leanAdd = lerp(-12, 20, q)
    end
    -- the blow lands once the fist is nearly out (whatever the tick timing)
    if fk >= 0.23 and not A.finished then
        do
            A.finished = true
            local X, Y = W(tx, ty)
            local SX, SY = W(sh[1], sh[2])
            local n = 0
            if A.hold and not CONFIG.BARRAGE_THROW then
                -- still held: the last punch goes deep into its trunk, and it stays where it is
                local tp = A.trunk[1]
                if tp and isValid(tp) then
                    local x, y = partPos(tp)
                    hurt(tp, CONFIG.BARRAGE_FINISH)
                    if x then K.bladeFire(CONFIG.BLADE_PUNCH, SX, SY, x, y); K.bleed(x, y, 5, f, 1.5) end
                    A.recoil = 0.45
                    n = 1
                end
            else
                A.hold = nil                               -- let go: the punch throws it
                local hits
                n, hits = K.barrageHit((SX + X) / 2, (SY + Y) / 2, abs(X - SX) / 2 + 0.4, abs(Y - SY) / 2 + 0.6, 6,
                                       CONFIG.BARRAGE_FINISH, CONFIG.BARRAGE_FORCE, 6)
                if n > 0 then
                    K.bladeFire(CONFIG.BLADE_PUNCH, SX, SY, hits[1].x, hits[1].y)
                    pushBody(hits[1].R, f * CONFIG.BARRAGE_FORCE, 6); K.bleed(X, Y, 5, f, 1.5)
                end
            end
            playCues(CONFIG.CUE_PUNCH)
            K.shake(0.12, 0.35)
            K.dustAt(X, Y, 3, 1.0)
            S.barrages = (S.barrages or 0) + 1
            log("[Verity] the last punch of the barrage" .. ((n == 0) and " hits nothing"
                or (A.hold and ", the living still held" or " sends the living flying")))
        end
    end
    if fk < 0.26 then return
    elseif fk < 0.46 then
        local q = easeIO((fk - 0.26) / 0.2)
        S.reach.F = { x = lerp(tx, sh[1] + 20, q), y = lerp(ty, sh[2] - 80, q), wrist = 10 }
        S.leanAdd = lerp(20, 0, q)
    else
        if A.hold and A.trunk then
            for i = 1, seqLen(A.trunk) do
                local p = A.trunk[i]
                if isValid(p) then setVel(p, 0, 0) end
            end
            log("[Verity] the barrage is over: it drops the living")
        end
        A.hold = nil
        S.act, S.leanAdd, S.headAdd, S.wantVx, S.crouch = nil, 0, 0, 0, 0
        S.reach.F, S.reach.B = nil, nil
    end
end

---------------------------------------------------------------------
-- 17. BRAIN: one claw grabs the head and lifts it up, the other claws it open three times, then the
--     brain pops out (it flies, lands and lies on the floor). The living dies.
---------------------------------------------------------------------
function K.startBrain(R)
    local by = K.byName(R)
    local head = by.Head
    if not (head and isValid(head)) then log("[Verity] brain: that living has no head"); return false end
    K.measureRest(R)
    S.act = { kind = "brain", R = R, head = head, t0 = S.t, still = true, strikes = 0 }
    S.cd.brain = S.t + 1
    if R.x then S.wantFace = (R.x >= S.A.x) and 1 or -1; S.face = S.wantFace end
    log("[Verity] it grabs the living by the head")
    return true
end
function K.brainStep(A)
    local T = CONFIG.BRAIN_TIMES
    local k = S.t - A.t0
    local P = S.P
    local sh, shB = P and P.shoulderF, P and P.shoulderB
    if not (sh and isValid(A.head)) then S.act, S.reach.F, S.reach.B = nil, nil, nil; return end
    local x, y = partPos(A.head)
    if not x then return end
    local lx, ly = toLocal(x, y)
    local holdX, holdY = W(sh[1] + 70, sh[2] - 15)
    local c1, c2, c3, c4 = T[1], T[1] + T[2], T[1] + T[2] + T[3], T[1] + T[2] + T[3] + T[4]
    if k < c1 then
        local q = easeIO(k / T[1])
        S.reach.F = { x = lerp(sh[1] + 30, lx, q), y = lerp(sh[2] - 60, ly, q), wrist = 40, stretch = true }
        S.leanAdd = 6 * q
        if q > 0.6 then setVel(A.head, clamp((holdX - x) * 8, -12, 12), clamp((holdY - y) * 8, -12, 12)) end
    elseif k < c2 then
        -- held up in front of its face; the other claw tears at the skull
        setVel(A.head, clamp((holdX - x) * 10, -12, 12), clamp((holdY - y) * 10 + 0.3, -12, 12))
        S.reach.F = { x = lx - 6, y = ly - 6, wrist = 40, stretch = true }
        local s = ((k - c1) / (T[2] / 3)) % 1
        local up = { lx + 12, ly + 48 }
        if s < 0.55 then
            local q = easeIO(s / 0.55)
            S.reach.B = { x = lerp(shB[1] + 20, up[1], q), y = lerp(shB[2] - 40, up[2], q), wrist = 70 }
        else
            local q = (s - 0.55) / 0.45
            S.reach.B = { x = lerp(up[1], lx + 4, q), y = lerp(up[2], ly + 2, q), wrist = 70 }
            local strike = floor((k - c1) / (T[2] / 3)) + 1
            if q > 0.4 and A.strikes < strike and A.strikes < 3 then
                A.strikes = A.strikes + 1
                hurt(A.head, CONFIG.BRAIN_CLAW_DMG)
                K.bleed(x, y + 0.1, 2, nil, 1)
                playCues(CONFIG.CUE_CLAW)
                K.shake(0.025, 0.1)
            end
        end
        S.headAdd = -8
    elseif k < c3 then
        -- THE LAST SLASH: the back claw rips the skull open and the brain pops out (the head stays on, whole)
        local u = k - c2
        local ub = K.byName(A.R).UpperBody
        if ub and not isValid(ub) then ub = nil end
        setVel(A.head, clamp((holdX - x) * 10, -12, 12), clamp((holdY - y) * 10 + 0.3, -12, 12))
        S.reach.F = { x = lx - 8, y = ly - 14, wrist = 40, stretch = true }
        if u < CONFIG.CUT_SLASH then
            local q = easeIO(u / CONFIG.CUT_SLASH)
            -- it slices sideways through the top of the skull
            S.reach.B = { x = lerp(lx + 70, lx - 60, q), y = ly + 6, wrist = 10, stretch = true }
            S.leanAdd = 4 * q
            if q > 0.5 and not A.cut then
                A.cut = true
                K.bleed(x, y, 6, nil, 2.2)
                playCues(CONFIG.CUE_TEAR)
                K.shake(0.07, 0.3)
                -- the open skull spurts blood
                S.stumps = S.stumps or {}
                S.stumps[seqLen(S.stumps) + 1] = { p = A.head, off = 0.02, t0 = S.t, dripT = 0 }
                if seqLen(S.stumps) > 3 then removeAt(S.stumps, 1) end
                S.headsCut = (S.headsCut or 0) + 1
                log("[Verity] it slashes the living's skull open")
                -- and the brain, between the halves
                A.popped = true
                K.popBrain(x, y + 0.04)
                local R = A.R
                hurt(A.head, 1000)
                if ub then hurt(ub, 1000) end
                R.brainless, R.dead = true, true
                K.addCorpse(R)
                S.brainsPopped = S.brainsPopped + 1
                playCues(CONFIG.CUE_POP)
                log("[Verity] it pops the living's brain out (" .. S.brainsPopped .. " so far)")
            end
        else
            S.reach.B = { x = lx - 60, y = ly + 10, wrist = 10 }
        end
    elseif k < c4 then
        local q = easeIO((k - c3) / T[4])
        S.reach.F = { x = lerp(lx, sh[1] + 20, q), y = lerp(ly, sh[2] - 80, q), wrist = 30 }
        S.reach.B = nil
        S.headAdd, S.leanAdd = -8 * (1 - q), 6 * (1 - q)
    else
        S.act, S.headAdd, S.leanAdd = nil, 0, 0
        S.reach.F, S.reach.B = nil, nil
    end
end
-- the brain flies out, spinning, and lands on the floor
function K.popBrain(x, y)
    if seqLen(S.brains) >= 3 then local o = S.brains[1]; give(o.c); removeAt(S.brains, 1) end
    local c = take("brain")
    K.bleed(x, y, 6, nil, 2.5)
    if not c then return end
    S.brains[seqLen(S.brains) + 1] = { c = c, x = x, y = y, vx = S.face * rand(1.2, 2.6), vy = rand(4.5, 6.0),
                                       a = 0, spin = rand(-500, 500), t0 = S.t, floor = (S.A.y or y - 1.5) + 0.06 }
end
function K.stumpsStep()
    local L = S.stumps
    if not L then return end
    for i = seqLen(L), 1, -1 do
        local St = L[i]
        local age = S.t - St.t0
        if age > CONFIG.STUMP_TIME or not (St.p and isValid(St.p)) then removeAt(L, i)
        elseif S.t >= St.dripT then
            St.dripT = S.t + lerp(0.08, 0.3, age / CONFIG.STUMP_TIME)
            local x, y = partPos(St.p)
            if x then
                local a = (call(St.p, "getAngle") or 0) * D2R
                local o = St.off or 0.17
                K.bleed(x - sin(a) * o, y + cos(a) * o, 1, nil, 2.6 * (1 - age / CONFIG.STUMP_TIME) + 0.3)
            end
        end
    end
end
function K.brainsStep()
    K.stumpsStep()
    local i = 1
    local bw = CONFIG.BRAIN_SIZE
    local bh = bw * CONFIG.TEX.brain[2] / CONFIG.TEX.brain[1]
    while i <= seqLen(S.brains) do
        local B = S.brains[i]
        local age = S.t - B.t0
        if age > CONFIG.BRAIN_LIE or not isValid(B.c.e) then
            give(B.c); removeAt(S.brains, i)
        else
            if not B.rest then
                B.vy = B.vy - 9.8 * S.dt
                B.x, B.y = B.x + B.vx * S.dt, B.y + B.vy * S.dt
                B.a = B.a + B.spin * S.dt
                if B.y <= B.floor then
                    B.y = B.floor
                    if B.vy < -3 then
                        B.vy, B.vx, B.spin = -B.vy * 0.3, B.vx * 0.5, B.spin * 0.4
                        playCues({ "squelch" })
                        K.bleed(B.x, B.y, 1)
                    else B.rest = true; B.a = 0; B.drawn = false end
                end
            end
            local al = clamp((CONFIG.BRAIN_LIE - age) / 1.5, 0, 1)
            if not B.rest or al < 1 or not B.drawn then
                B.drawn = true
                sprDraw(B.c, B.x, B.y, B.a, bw, bh, al)
            end
            i = i + 1
        end
    end
end

---------------------------------------------------------------------
-- 18. ENTER: it shrinks into a body whose brain it popped and walks it like a puppet. The body's parts
--     are held still by the chip and placed every tick on a walking skeleton made from that body's own
--     standing shape (learned while it was still standing, or from a melon made once far above the map).
---------------------------------------------------------------------
local POSE_NAMES = { "Head", "UpperBody", "MiddleBody", "LowerBody", "ArmF", "HandF", "ArmB", "HandB",
                     "LegF", "LowerLegF", "FootF", "LegB", "LowerLegB", "FootB" }
-- a body's standing shape: every part's place and angle from its UpperBody, as if it faces right
function K.layoutOf(list)
    local ub = list.UpperBody
    if not ub then return nil end
    local r = -(ub.a or 0) * D2R
    local c, s = cos(r), sin(r)
    local L = {}
    for nm, v in pairs(list) do
        local dx, dy = v.x - ub.x, v.y - ub.y
        L[nm] = { x = dx * c - dy * s, y = dx * s + dy * c, a = (v.a or 0) - (ub.a or 0) }
    end
    -- upright? (head above, feet below)
    if not (L.Head and L.LowerBody and L.FootF and L.FootB and L.LegF and L.LowerLegF and L.LegB and L.LowerLegB) then return nil end
    if not (L.Head.y > 0.02 and L.LowerBody.y < -0.08 and L.FootF.y < L.LowerBody.y - 0.2) then return nil end
    -- which way it faces: the feet point forward from the shins
    local f = (L.FootF.x + L.FootB.x - L.LowerLegF.x - L.LowerLegB.x >= 0) and 1 or -1
    if f < 0 then for _, v in pairs(L) do v.x, v.a = -v.x, -v.a end end
    return { L = L, face = f }
end
-- reads a living's standing shape while it still stands (just before its brain is popped)
function K.measureRest(R)
    local by = K.byName(R)
    local list = {}
    for i = 1, seqLen(POSE_NAMES) do
        local p = by[POSE_NAMES[i]]
        if p then
            local x, y = getPos(p)
            if x then list[POSE_NAMES[i]] = { x = x, y = y, a = getAngle(p) or 0 } end
        end
    end
    R.rest = K.layoutOf(list)
end
function K.addCorpse(R)
    S.corpses = S.corpses or {}
    S.corpses[R.rid] = { rid = R.rid, parts = R.parts, by = R.by, rest = R.rest, core = R.core, t = S.t, headless = R.headless }
end
-- a melon made once, far above the map, teaches it a living's standing shape; then it is removed
function K.calibrate()
    if S.calibAsked or not CONFIG.CALIBRATE or not (spawn and spawn.create) or not S.A.x then return end
    S.calibAsked = true
    local ok, id = pcall(spawn.create, CONFIG.CALIB_ALIAS, S.A.x, S.A.y + CONFIG.PARK_Y)
    if ok then S.req[seqLen(S.req) + 1] = { kind = "calib", id = id }
    else log("[Verity] could not make a melon to learn its shape: a built-in shape is used") end
end
function K.arrived(requestId, first)
    local q = S.req
    local k = nil
    for i = 1, seqLen(q) do if q[i].id ~= nil and q[i].id == requestId then k = i; break end end
    k = k or 1
    local Rq = q[k]
    if not Rq then return end
    removeAt(q, k)
    if Rq.kind == "hb" then K.hbTake(Rq.slot, first); return end
    if Rq.kind == "blade" then K.bladeTake(Rq.alias, first); return end
    if Rq.kind ~= "calib" then return end
    local _, parts = collectParts(first, CONFIG.MAX_PARTS)
    local list = {}
    for i = 1, seqLen(parts) do
        local p = parts[i]
        S.own[p._id] = true
        local nm = tostring(call(p, "getName") or "")
        local x, y = getPos(p)
        if x and nm ~= "" then list[nm] = { x = x, y = y, a = getAngle(p) or 0 } end
    end
    S.rest = K.layoutOf(list)
    for i = 1, seqLen(parts) do local p = parts[i]; BUD.n = BUD.n + 1; pcall(p.delete, p) end
    log("[Verity] it learned a living's standing shape" .. (S.rest and "" or " (could not read it: the built-in shape is used)"))
end
function K.defaultRest()
    local L = {}
    for nm, v in pairs(CONFIG.REST) do L[nm] = { x = v[1], y = v[2], a = 0 } end
    return { L = L, face = 1 }
end
-- the nearest body in front of it whose brain is gone
function K.corpseInFront(range)
    local best, bd = nil, range
    for rid, C in pairs(S.corpses or {}) do
        local p = C.by and C.by.UpperBody or C.core
        if not (p and isValid(p)) or S.t - C.t > 180 then S.corpses[rid] = nil
        else
            local x, y = partPos(p)
            if x then
                local d = abs(x - S.A.x)
                if d < bd and abs(y - S.A.y) < 2.5 then best, bd = C, d end
            end
        end
    end
    return best
end
-- where it gets in: the open skull, or the neck stump of a body whose head it tore off
function K.openingOf(C)
    local by = C.by or {}
    if not C.headless and by.Head and isValid(by.Head) then return partPos(by.Head) end
    local ub = by.UpperBody
    if not (ub and isValid(ub)) then return nil end
    local x, y = partPos(ub)
    if not x then return nil end
    local a = (call(ub, "getAngle") or 0) * D2R
    return x - sin(a) * 0.18, y + cos(a) * 0.18
end
function K.enterReset()
    S.legGo, S.clip = nil, nil
    S.grow, S.alpha, S.tilt, S.offX, S.offY, S.crouch = 1, 1, 0, 0, 0, 0
    S.leanAdd, S.headAdd = 0, 0
    S.reach.F, S.reach.B = nil, nil
end
function K.startEnter(C)
    local ox, oy = K.openingOf(C)
    if not ox then log("[Verity] enter: it cannot find a way into that body"); return end
    S.act = { kind = "enter", C = C, t0 = S.t, still = true, ox = ox, oy = oy, read = 0, start = {}, fxT = 0 }
    S.wantFace = (ox >= S.A.x) and 1 or -1; S.face = S.wantFace
    playCues(CONFIG.CUE_ENTER)
    log("[Verity] it pries the body open and squeezes itself inside")
end
-- 1) it crouches over the body and pries the opening wide with both claws; 2) it dives in head first,
-- arms leading, its whole body thinning and sliding into the opening while the body jerks and bleeds;
-- 3) the body is its own: it gets up off the floor
function K.enterStep(A)
    local T1, T2 = CONFIG.ENTER_TIMES[1], CONFIG.ENTER_TIMES[2]
    local k = S.t - A.t0
    local C = A.C
    local by = C.by or {}
    -- where each part of the body lies, read a few per tick (it gets up from there)
    for _ = 1, 3 do
        A.read = A.read + 1
        local nm = POSE_NAMES[A.read]
        if nm then
            local p = by[nm]
            if p and isValid(p) then
                local x, y = getPos(p)
                if x then A.start[nm] = { x = x, y = y, a = call(p, "getAngle") or 0 } end
            end
        end
    end
    if S.frame % 6 == 0 then local ox, oy = K.openingOf(C); if ox then A.ox, A.oy = ox, oy end end
    if not (by.UpperBody and isValid(by.UpperBody)) then K.enterReset(); S.act = nil; return end
    local lx, ly = toLocal(A.ox, A.oy)
    local ub = by.UpperBody
    if k < T1 then
        -- prying it open
        local q = easeIO(k / T1)
        S.crouch = 3 * q
        S.leanAdd = 38 * q
        S.headAdd = -10 * q
        S.reach.F = { x = lx + 4 + sin(k * 31) * 7, y = ly + 6 + cos(k * 23) * 4, wrist = 55, stretch = true }
        S.reach.B = { x = lx - 8 + cos(k * 27) * 7, y = ly + 2 + sin(k * 19) * 4, wrist = 65, stretch = true }
        if S.t >= A.fxT then
            A.fxT = S.t + 0.14
            K.bleed(A.ox, A.oy, 1, nil, 1.2)
            playCues({ "squelch" })
            setVel(ub, rand(-1, 1), rand(0.3, 1.5))
        end
        return
    end
    local T3, T4 = CONFIG.ENTER_TIMES[3], CONFIG.ENTER_TIMES[4]
    local face = S.face
    S.crouch, S.headAdd = 0, -10
    S.reach.F, S.reach.B = nil, nil
    -- it stands with the opening just in front of it
    local wantX = A.ox - face * 0.28 - S.A.x
    S.offX = (S.offX or 0) + (wantX - (S.offX or 0)) * 0.25
    S.clip = S.clip or {}
    S.clip.y = A.oy
    S.legGo = S.legGo or {}
    -- one leg: lifted high over the opening, stamped down into it, pushed in deep
    local function stepIn(side, u)
        local lift, depth = CONFIG.ENTER_LIFT, CONFIG.ENTER_DEPTH
        local tx, ty
        if u < 0.45 then
            local q = easeIO(u / 0.45)
            tx, ty = A.ox - face * 0.25 * (1 - q), A.oy + lift * q + 0.05
        elseif u < 0.7 then
            local q = easeIO((u - 0.45) / 0.25)
            tx, ty = A.ox, A.oy + lerp(lift + 0.05, 0, q)
        else
            local q = easeIO((u - 0.7) / 0.3)
            tx, ty = A.ox, A.oy - depth * q
            S.clip[side] = true
            if not A["in" .. side] then
                A["in" .. side] = true
                K.bleed(A.ox, A.oy, 4, nil, 2.0)
                playCues({ "squelch" })
                K.shake(0.03, 0.12)
                setVel(ub, rand(-1.5, 1.5), rand(1, 2.5))
            end
        end
        local lxx, lyy = toLocal(tx, ty)
        S.legGo[side] = { lxx, lyy, (u < 0.12) and (u / 0.12) or 1 }
    end
    if k < T1 + T2 then
        -- the first leg goes in
        local u = (k - T1) / T2
        stepIn("F", u)
        S.leanAdd = 10 * sin(u * pi)
        S.reach.B = { x = -30, y = 150, wrist = 20 }                -- balancing on one leg
        if A.fxT <= S.t and u > 0.7 then A.fxT = S.t + 0.12; K.bleed(A.ox, A.oy, 1, nil, 1.2) end
        return
    end
    if k < T1 + T2 + T3 then
        -- the second leg follows; the first stays inside, the hips sink a little
        local u = (k - T1 - T2) / T3
        local lxx, lyy = toLocal(A.ox, A.oy - CONFIG.ENTER_DEPTH)
        S.legGo.F = { lxx, lyy, 1 }
        S.clip.F = true
        stepIn("B", u)
        S.offY = lerp(0, -0.25, easeIO(u))
        S.leanAdd = 8
        if A.fxT <= S.t and u > 0.7 then A.fxT = S.t + 0.12; K.bleed(A.ox, A.oy, 1, nil, 1.2) end
        return
    end
    -- the rest of it: it sinks down into the body, hips, belly, chest, arms, and its head last
    local q = clamp((k - T1 - T2 - T3) / T4, 0, 1)
    local e = easeIO(q)
    S.clip.F, S.clip.B, S.clip.body = true, true, true
    local lxx, lyy = toLocal(A.ox, A.oy - CONFIG.ENTER_DEPTH)
    S.legGo.F = { lxx, lyy, 1 }; S.legGo.B = { lxx, lyy, 1 }
    S.offX = (S.offX or 0) + ((A.ox - S.A.x) - (S.offX or 0)) * 0.2      -- straight down the hole
    S.offY = lerp(-0.25, -(2.3 + A.oy - S.A.y), e)
    S.grow = lerp(1, 0.8, e)
    S.leanAdd = 8 * (1 - e)
    -- its claws grip the rim of the opening as it lowers itself in
    local rx1, ry1 = toLocal(A.ox + face * 0.12, A.oy + 0.04)
    local rx2, ry2 = toLocal(A.ox - face * 0.12, A.oy + 0.04)
    S.reach.F = { x = rx1, y = ry1, wrist = 80 }
    S.reach.B = { x = rx2, y = ry2, wrist = 80 }
    S.alpha = (q < 0.9) and 1 or lerp(1, 0, (q - 0.9) / 0.1)
    if S.t >= A.fxT then
        A.fxT = S.t + 0.1
        K.bleed(A.ox, A.oy, 2, nil, 1.6)
        playCues({ "squelch" })
        setVel(ub, rand(-2, 2), rand(0.5, 2.5))             -- the body jerks as it forces its way in
        if q > 0.3 then K.shake(0.015, 0.08) end
    end
    if q < 1 then return end
    S.act = nil
    local ok = K.possess(C, A.start)
    K.enterReset()
    if not ok then return end
end
local function mid(a, b) return { (a[1] + b[1]) * 0.5, (a[2] + b[2]) * 0.5 } end
local function ext(a, b) return { 2 * a[1] - b[1], 2 * a[2] - b[2] } end
local function dist(a, b) return sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) end
local function bAngP(a, b) return math.deg(atan2(b[1] - a[1], -(b[2] - a[2]))) end
function K.possess(C, start)
    local RS = C.rest or S.rest or K.defaultRest()
    local L = RS.L
    local by = C.by or {}
    local function pt(n) local v = L[n]; return v and { v.x, v.y } end
    local need = { "UpperBody", "LegF", "LowerLegF", "FootF", "LegB", "LowerLegB", "FootB" }
    for i = 1, seqLen(need) do
        if not (pt(need[i]) and by[need[i]] and isValid(by[need[i]])) then log("[Verity] enter: that body is missing its " .. need[i]); return false end
    end
    -- the joints of its standing shape
    local Q = { C = C, L = L, by = by, parts = {}, watch = {}, face = RS.face, t0 = S.t }
    for _, sd in ipairs({ "F", "B" }) do
        local leg, low, foot = pt("Leg" .. sd), pt("LowerLeg" .. sd), pt("Foot" .. sd)
        local knee = mid(leg, low)
        local hip, ank = ext(leg, knee), ext(low, knee)
        Q["hip" .. sd], Q["knee" .. sd], Q["ank" .. sd] = hip, knee, ank
        Q["lt" .. sd], Q["ls" .. sd] = dist(hip, knee), dist(knee, ank)
        Q["tr" .. sd], Q["sr" .. sd] = bAngP(hip, knee), bAngP(knee, ank)
        Q["foot" .. sd] = { foot[1] - ank[1], foot[2] - ank[2] }
        local arm, hand = pt("Arm" .. sd), pt("Hand" .. sd)
        if arm and hand then
            local elb = mid(arm, hand)
            local shd = ext(arm, elb)
            local wr = ext(hand, elb)
            Q["sh" .. sd] = shd
            Q["lu" .. sd], Q["lf" .. sd] = dist(shd, elb), dist(elb, wr)
            Q["ur" .. sd], Q["fr" .. sd] = bAngP(shd, elb), bAngP(elb, wr)
        end
    end
    Q.hip = mid(Q.hipF, Q.hipB)
    Q.floor = min(pt("FootF")[2], pt("FootB")[2]) - 0.06
    Q.hipH = Q.hip[2] - Q.floor
    Q.ankH = (Q.ankF[2] + Q.ankB[2]) * 0.5 - Q.floor
    -- its parts: held still by the chip (feet and shins do not collide, so they never fight the walker)
    for i = 1, seqLen(POSE_NAMES) do
        local nm = POSE_NAMES[i]
        local p = by[nm]
        if p and isValid(p) and L[nm] and not (nm == "Head" and C.headless) then
            S.own[p._id] = true
            Q.parts[seqLen(Q.parts) + 1] = { p = p, nm = nm, r = L[nm] }
            pcall(p.freeze, p, 1)
            local low = (nm == "FootF" or nm == "FootB" or nm == "LowerLegF" or nm == "LowerLegB")
            pcall(p.setCollisionEnabled, p, low and 0 or 1)
            if nm == "UpperBody" or nm == "MiddleBody" or nm == "LowerBody" then Q.watch[seqLen(Q.watch) + 1] = { p = p, B = {} } end
        end
    end
    S.own[C.rid] = true
    Q.flipped = false
    -- the walker moves to the body; Verity is now inside it
    local ux, uy = partPos(by.UpperBody)
    local Wk = S.walker
    if ux and Wk then
        local fy = uy - (Q.hip[2] - Q.floor) - 0.1
        pcall(Wk.e.setPosition, Wk.e, ux, max(fy, (S.A.y or fy)) + Wk.h * 0.5 + 0.02); pcall(Wk.e.setVelocity, Wk.e, 0, 0)
        S.A.x = nil
    end
    Q.startF = S.frame
    Q.start, Q.riseT0, Q.rise, Q.headless = start or {}, S.t, 0, C.headless
    S.poss = Q
    S.form = "possess"
    S.enters = S.enters + 1
    S.corpses[C.rid] = nil
    K.hideSkin()
    playCues(CONFIG.CUE_ENTER)
    log("[Verity] it is inside the body: walk it with the joystick (ENTER again to burst out)")
    return true
end
-- places one of the body's parts (local metres x forward, y up from the floor; angle in its own frame)
function K.putPart(Q, nm, x, y, a)
    local E = Q.byNm and Q.byNm[nm]
    if not E then
        Q.byNm = {}
        for i = 1, seqLen(Q.parts) do Q.byNm[Q.parts[i].nm] = Q.parts[i] end
        E = Q.byNm[nm]
        if not E then return end
    end
    local f = S.face
    local X, Y, A = S.A.x + f * x, S.A.y + y, f * a
    -- getting up: each part goes from where it lay to its place in the stride, twitching as it comes alive
    local r = Q.rise or 1
    local st = Q.start and Q.start[nm]
    if r < 1 and st then
        local e = r * r * (3 - 2 * r)
        local d = ((A - st.a + 180) % 360) - 180
        X, Y = lerp(st.x, X, e), lerp(st.y, Y, e)
        A = st.a + d * e + sin(S.t * 41 + #nm) * 14 * (1 - e)
    end
    if not (fin(X) and fin(Y) and fin(A)) then return end
    if not E.x or abs(X - E.x) + abs(Y - E.y) > 0.004 then E.x, E.y = X, Y; call(E.p, "setPosition", X, Y) end
    if not E.a or abs(A - E.a) > 0.6 then E.a = A; call(E.p, "setAngle", A) end
end
function K.puppetStep()
    local Q = S.poss
    if not Q or not S.A.x or S.frame <= Q.startF then return end
    Q.rise = clamp((S.t - (Q.riseT0 or 0)) / CONFIG.POSSESS_RISE, 0, 1)
    if Q.rise < 1 and not Q.roseLog and Q.rise > 0.95 then Q.roseLog = true; log("[Verity] the body gets up") end
    -- a beheaded body drips from the neck as it walks
    if Q.headless and S.t >= (Q.dripT or 0) then
        Q.dripT = S.t + 0.35
        local ub = Q.by.UpperBody
        local x, y; if ub then x, y = partPos(ub) end
        if x then K.bleed(x, y + 0.18, 1, nil, 0.8) end
    end
    -- the body was destroyed: Verity bursts out
    if S.frame % 15 == 0 and not isValid(Q.by.UpperBody) then K.unpossess("the body it wore was destroyed"); return end
    -- turning round: every part's picture is mirrored
    local want = (S.face * Q.face < 0)
    if want ~= Q.flipped then
        Q.flipped = want
        for i = 1, seqLen(Q.parts) do
            local E = Q.parts[i]
            if not E.sx then E.sx, E.sy = call(E.p, "getScale"); E.sx = fin(E.sx) and abs(E.sx) * Q.face or nil end
            if fin(E.sx) and fin(E.sy) then setScale(E.p, want and -E.sx or E.sx, E.sy) end
        end
        return
    end
    local amp, run = S.amp, S.prun or 0
    local ph = S.pphase or 0
    local stride = CONFIG.POSSESS_STRIDE * (1 + 0.6 * run)
    local st = lerp(0.6, 0.38, run)
    local legL = Q.ltF + Q.lsF
    local lift, kick = legL * lerp(0.10, 0.28, run), legL * lerp(0.12, 0.45, run)
    local bc = cos(4 * pi * (ph - st * 0.5))
    local bob = lerp(0.03, -0.04, run) * bc * amp
    local air = S.air
    local hipY = Q.hipH * 0.985 + bob - 0.05 * run * amp - 0.12 * (S.land or 0) - 0.08 * air
    local hipX = 0.03 * amp
    local lean = (6 + 12 * run) * amp * D2R          -- leans forward when it walks fast
    local lc, ls = cos(-lean), sin(-lean)
    local function body(px, py)                       -- a point of its trunk, leaned about the hips
        local dx, dy = px - Q.hip[1], py - Q.hip[2]
        return hipX + dx * lc - dy * ls, hipY + dx * ls + dy * lc
    end
    -- trunk and head
    for _, nm in ipairs({ "Head", "UpperBody", "MiddleBody", "LowerBody" }) do
        local r = Q.L[nm]
        if r then local x, y = body(r.x, r.y); K.putPart(Q, nm, x, y, r.a - math.deg(lean)) end
    end
    -- legs: planted steps with the same gait as Verity's own
    for j = 1, 2 do
        local sd = (j == 1) and "F" or "B"
        local p = frac(ph + ((j == 1) and 0 or 0.5))
        local gx, gy, pitch = K.gait(p, stride, st, lift, kick, 0.06)
        local hx, hy = body(Q["hip" .. sd][1], Q["hip" .. sd][2])
        local ax, ay = Q["ank" .. sd][1] - Q.hip[1] + amp * gx, Q.ankH + amp * gy
        pitch = pitch * amp
        if air > 0 then ax, ay = lerp(ax, (j == 1) and 0.12 or -0.1, air), lerp(ay, hy - Q.ltF * 1.4, air) end
        local Lt, Ls = Q["lt" .. sd], Q["ls" .. sd]
        local kx, ky = K.solve2(ax - hx, ay - hy, Lt, Ls, 1)
        local knee = { hx + kx, hy + ky }
        local ta, sa = bAngP({ hx, hy }, knee), bAngP(knee, { ax, ay })
        local rl, rs, rf = Q.L["Leg" .. sd], Q.L["LowerLeg" .. sd], Q.L["Foot" .. sd]
        K.putPart(Q, "Leg" .. sd, (hx + knee[1]) * 0.5, (hy + knee[2]) * 0.5, rl.a + (ta - Q["tr" .. sd]))
        K.putPart(Q, "LowerLeg" .. sd, (knee[1] + ax) * 0.5, (knee[2] + ay) * 0.5, rs.a + (sa - Q["sr" .. sd]))
        local fo = Q["foot" .. sd]
        local pr = pitch * D2R
        K.putPart(Q, "Foot" .. sd, ax + fo[1] * cos(pr) - fo[2] * sin(pr), ay + fo[1] * sin(pr) + fo[2] * cos(pr), rf.a + pitch)
        -- arms swing opposite the legs
        local shd = Q["sh" .. sd]
        if shd and Q.L["Arm" .. sd] and Q.L["Hand" .. sd] then
            local sx, sy = body(shd[1], shd[2])
            local sw = lerp(18, 45, run) * amp * cos(2 * pi * ph) * ((j == 1) and -1 or 1)
            local ua = Q["ur" .. sd] + sw - math.deg(lean) * 0.3
            local ex, ey = K.hang(sx, sy, ua, Q["lu" .. sd])
            local fa = Q["fr" .. sd] + sw + 8 + 60 * run * amp
            local wx, wy = K.hang(ex, ey, fa, Q["lf" .. sd])
            K.putPart(Q, "Arm" .. sd, (sx + ex) * 0.5, (sy + ey) * 0.5, Q.L["Arm" .. sd].a + (ua - Q["ur" .. sd]))
            K.putPart(Q, "Hand" .. sd, (ex + wx) * 0.5, (ey + wy) * 0.5, Q.L["Hand" .. sd].a + (fa - Q["fr" .. sd]))
        end
    end
end
-- Verity bursts back out; the body drops, dead
-- forgets what was last sent for each picture of its body, so the next drawing sends all of it again
-- (shown, place, size, colour); a picture that is gone is taken again from the pool
function K.resyncSkin()
    for kind, c in pairs(K.SHOWN) do
        if not isValid(c.e) then K.SHOWN[kind] = nil; S.skinBound = false
        else c.vis, c.px, c.py, c.pa, c.sx, c.sy, c.al, c.cr, c.tinted = nil, nil, nil, nil, nil, nil, nil, nil, nil end
    end
end
function K.unpossess(why)
    local Q = S.poss
    if not Q then return end
    S.poss = nil
    for i = 1, seqLen(Q.parts) do
        local E = Q.parts[i]
        local p = E.p
        if isValid(p) then
            if Q.flipped and fin(E.sx) then setScale(p, E.sx, E.sy) end
            pcall(p.freeze, p, 0); pcall(p.setCollisionEnabled, p, 1)
            local x = E.x or S.A.x
            setVel(p, (x - S.A.x) * 4 + rand(-2, 2) - S.face * 1.5, rand(2, 5))
        end
    end
    local ub, hd = Q.by.UpperBody, Q.by.Head
    if ub and isValid(ub) then pcall(ub.setHealth, ub, 0) end
    if hd and isValid(hd) then pcall(hd.setHealth, hd, 0) end
    S.form = "verity"
    S.showF = S.frame + 1                 -- its own body is drawn again from the next tick
    K.resyncSkin()
    S.grow, S.growT, S.alpha = 0.25, S.t, 1
    S.lastAX = nil
    if S.A.x then K.bleed(S.A.x, S.A.y + 1.0, 6, nil, 2); K.dustAt(S.A.x, S.A.y, 3, 1) end
    playCues(CONFIG.CUE_ENTER)
    K.shake(0.06, 0.25)
    log("[Verity] it bursts out of the body" .. (why and (" (" .. why .. ")") or ""))
end

---------------------------------------------------------------------
-- 19. THE MIND (AUTO): walks to the nearest living and stabs it, barrages it or pops its brain
---------------------------------------------------------------------
function K.wander(speed)
    if not S.goalX or S.t > S.wanderT or abs(S.goalX - S.A.x) < 0.3 then
        S.goalX = (S.home or S.A.x) + rand(-CONFIG.WANDER_RANGE, CONFIG.WANDER_RANGE)
        S.wanderT = S.t + rand(4, 8)
    end
    local dx = S.goalX - S.A.x
    if abs(dx) < 0.3 then S.wantVx = 0 else S.wantFace = (dx > 0) and 1 or -1; S.wantVx = S.wantFace * speed end
end
function K.actStep(A)
    local fighting = (A.kind == "barrage" and A.phase ~= "chase") or (A.kind == "stab" and not A.chase) or A.kind == "brain"
    S.fightWant = fighting and 1 or 0
    if A.kind == "stab" then K.stabStep(A)
    elseif A.kind == "barrage" then K.barrageStep(A)
    elseif A.kind == "brain" then if not (A.R and isValid(A.head)) then S.act, S.reach.F, S.reach.B = nil, nil, nil else K.brainStep(A) end
    elseif A.kind == "enter" then K.enterStep(A)
    else S.act = nil end
end
function K.aiStep()
    S.home = S.home or S.A.x
    -- growing back after leaving a body
    if S.growT then
        local q = clamp((S.t - S.growT) / 0.5, 0, 1)
        S.grow = lerp(0.25, 1, easeIO(q))
        if q >= 1 then S.growT = nil end
    end
    if S.down then return end
    if S.flinchT and S.t - S.flinchT < 0.25 and not S.act then S.leanAdd = -10 * (1 - (S.t - S.flinchT) / 0.25)
    elseif not S.act then S.leanAdd = 0 end
    if S.act then K.actStep(S.act); return end
    if not S.auto or S.form ~= "verity" then return end
    S.wantVx = 0
    local R = S.life.near
    if not (R and R.x) or (R.d or 99) > CONFIG.SIGHT then S.target = nil; K.wander(CONFIG.WALK_SPEED * 0.6); return end
    S.target = R
    local dx = R.x - S.A.x
    local adx = abs(dx)
    S.wantFace = (dx >= 0) and 1 or -1
    local level = abs(R.y - S.A.y - 1.0) < 2.4
    local facing = S.face == S.wantFace
    -- each attack follows a plan picked once: stab, barrage, or go for the brain
    if not S.plan then
        local r = math.random()
        S.plan = ((r < 0.3) or (R.hp and R.hp <= 50)) and "brain" or ((r < 0.55) and "barrage" or "stab")
    end
    if level and facing then
        if S.plan == "brain" and adx < CONFIG.BRAIN_RANGE and S.t >= S.cd.brain then
            S.plan = nil
            if K.startBrain(R) then return end
        end
        if S.plan == "stab" and adx < CONFIG.STAB_RANGE and S.t >= S.cd.stab then S.plan = nil; K.startStab(R); return end
        if S.plan == "barrage" and adx < CONFIG.BARRAGE_CATCH + 3 and S.t >= (S.cd.barrage or 0) then S.plan = nil; K.startBarrage(R); return end
    end
    local stop = (S.plan == "brain") and CONFIG.BRAIN_RANGE * 0.6 or ((S.plan == "barrage") and CONFIG.BARRAGE_CATCH + 2 or CONFIG.STAB_RANGE * 0.6)
    if adx > stop then S.wantVx = S.wantFace * ((adx > 7) and CONFIG.RUN_SPEED * 0.6 or CONFIG.WALK_SPEED) end
end

---------------------------------------------------------------------
-- 20. HOW IT CARRIES ITSELF: breathing and a slow weight shift when still, its head turning toward the
--     nearest living, now and then a slow tilt of the head or a flex of its claws; in the air its knees
--     come up, and it lands with a dip
---------------------------------------------------------------------
function K.idleStep()
    -- its fighting stance eases in and out
    S.fight = (S.fight or 0) + ((S.act and S.fightWant or 0) - (S.fight or 0)) * perTick(0.15, S.dt)
    local Wk = S.walker
    local inAir = Wk and (abs(Wk.vy or 0) > 1.2 or S.t - S.jumpT < 0.15)
    S.air = S.air + (((inAir and not S.down) and 1 or 0) - S.air) * perTick(0.25, S.dt)
    if S.wasAir and not inAir then
        local fall = S.airFall or 0
        if fall > 3 then
            S.land = clamp(fall / 12, 0.3, 1)
            K.dustAt(S.A.x, S.A.y, 3, 1.0); playCues({ "thud" }); K.shake(0.03 * S.land, 0.12)
        end
    end
    S.airFall = inAir and max(S.airFall or 0, -(Wk.vy or 0)) or 0
    S.wasAir = inAir
    S.land = max(0, S.land - S.dt * 3)
    -- feet a little apart when standing still
    S.stance = 5 * (1 - S.amp)
    -- standing still it sinks into its hunch; walking, running or acting it straightens up
    local hw = (S.act == nil and not S.down and S.form == "verity" and S.air < 0.2) and clamp(1 - S.amp * 2.5, 0, 1) or 0
    S.hunch = (S.hunch or 0) + (hw - (S.hunch or 0)) * perTick(0.25, S.dt)
    -- the head turns toward the nearest living (up or down)
    local R = S.life.near
    local want = 0
    if R and R.x and (R.d or 99) < CONFIG.LOOK_RANGE and S.G and S.G.head then
        local hx, hy = S.G.head[1], S.G.head[2]
        local dx, dy = (R.x - hx) * S.face, R.y - hy
        if dx > -0.5 then want = clamp(math.deg(atan2(dy, max(0.4, abs(dx)))), -28, 22) end
        if not S.auto and not S.act and S.amp < 0.1 and dx < -0.5 and S.t - S.turnT > 1.5 then S.wantFace = -S.face end
    end
    S.look = (S.look or 0) + (want - (S.look or 0)) * perTick(0.12, S.dt)
    local busy = S.act ~= nil or S.down or S.form ~= "verity"
    local I = S.idle
    if busy or S.amp > 0.3 then
        S.idle = nil; I = nil
        S.idleNext = max(S.idleNext, S.t + 1)
    elseif not I and S.t >= S.idleNext then
        local r = math.random()
        if r < 0.55 then I = { kind = "tilt", t0 = S.t, dur = rand(1.4, 2.6), head = rand(-16, 16) }
        else I = { kind = "claws", t0 = S.t, dur = rand(0.8, 1.4) } end
        S.idle = I
    end
    local h, hand, arm = 0, 0, 0
    if I then
        local k = S.t - I.t0
        if k >= I.dur then S.idle = nil; S.idleNext = S.t + rand(2.5, 6)
        elseif I.kind == "tilt" then
            h = I.head * clamp(k * 2.5, 0, 1) * clamp((I.dur - k) * 2.5, 0, 1)
        elseif I.kind == "claws" then
            hand = 25 * sin(k * 14) * clamp((I.dur - k) * 3, 0, 1)
            arm = 4 * sin(k * 7)
        end
    end
    S.idleHead, S.idleHand, S.idleArm = h, hand, arm
    S.idleHip = sin(S.t * 0.8) * 1.2
    S.idleNeck = 0
end

---------------------------------------------------------------------
-- 21. YOUR CONTROLS: the joystick and buttons are read straight from the panel (one wire)
---------------------------------------------------------------------
local PAD = { els = nil, t = -99, dead = false, joy = nil }
function K.padElements()
    if PAD.els and (next(PAD.els) or S.t - PAD.t < 3) then return end
    PAD.t, PAD.els, PAD.joy = S.t, {}, nil
    local UI = uicontrol or UIControl
    local id = devId(CONFIG.PAD_INPUT)
    if not id or type(UI) ~= "table" or type(UI.getElements) ~= "function" then return end
    local ok, list = pcall(UI.getElements, id)
    if not ok or type(list) ~= "table" then return end
    for i = 1, min(seqLen(list), 32) do
        local v = list[i]
        if type(v) == "string" then
            local nm, typ, eid = string.match(v, "^([^|]*)|([^|]*)|([^|]*)")
            if nm then
                local key = (eid and eid ~= "") and eid or nm
                PAD.els[string.upper(nm)] = key
                local tl = string.lower((typ or "") .. " " .. nm)
                if string.upper(nm) == CONFIG.JOY_NAME then PAD.joy = key
                elseif string.find(tl, "joy", 1, true) or string.find(tl, "stick", 1, true) then PAD.joy = PAD.joy or key end
            end
        end
    end
    if not S.padTold then S.padTold = true; log("[Verity] your panel: " .. seqLen(list) .. " controls found") end
end
function K.padValue(el, gate)
    local UI = uicontrol or UIControl
    local id = devId(CONFIG.PAD_INPUT)
    if PAD.dead or not el or not id or type(UI) ~= "table" or type(UI.getValue) ~= "function" then return nil end
    local ok, a, b = pcall(UI.getValue, id, el, gate)
    if not ok then PAD.dead = true; log("[Verity] the panel cannot be read: controls off"); return nil end
    return a, b
end
function K.pressed(name)
    local el = PAD.els and PAD.els[CONFIG.BUTTON_NAMES[name]]
    local v = K.padValue(el, "Button is down")
    local down = (fin(v) and v > 0.5) or v == true
    local was = S.buttons[name] == true
    S.buttons[name] = down
    return down and not was
end
function K.stick()
    local a, b = K.padValue(PAD.joy, "Joystick Direction")
    if fin(a) and fin(b) then return a, b end
    if type(a) == "table" then
        local x, y = a.x or a[1], a.y or a[2]
        if fin(x) and fin(y) then return x, y end
    end
    if type(a) == "string" then
        local x, y = string.match(a, "([%-%d%.eE]+)%s*,%s*([%-%d%.eE]+)")
        x, y = tonumber(x), tonumber(y)
        if fin(x) and fin(y) then return x, y end
    end
    return 0, 0
end
function K.jump()
    local Wk = S.walker
    if not Wk or S.down or S.t - S.jumpT < CONFIG.JUMP_COOLDOWN or (Wk.vy or 0) > 1.0 or (Wk.vy or 0) < -2.5 then return end
    S.jumpT = S.t
    setVel(Wk.e, Wk.vx, CONFIG.JUMP_SPEED); Wk.vy = CONFIG.JUMP_SPEED
    K.dustAt(S.A.x, S.A.y, 2, 0.8); playCues({ "whoosh" })
end
-- the living in front of it, nearest first
function K.inFront(range, deadOk, skip)
    local best, bd = nil, range
    for _, R in pairs(S.life.roots) do
        if R.x and R ~= skip and not R.brainless and (deadOk or not R.dead) then
            local dx = (R.x - S.A.x) * S.face
            if dx > -0.4 and dx < bd and abs(R.y - S.A.y - 1.0) < 2.4 then best, bd = R, dx end
        end
    end
    return best
end
function K.controlStep()
    K.padElements()
    local jx, jy = K.stick()
    local B = {}
    for _, n in ipairs(CONFIG.BUTTONS) do B[n] = K.pressed(n) end
    local moved = abs(jx) > CONFIG.JOY_DEAD or abs(jy) > CONFIG.JOY_DEAD
    if B.auto then
        S.auto = not S.auto
        S.wantVx = 0
        log("[Verity] AUTO " .. (S.auto and "on: it hunts on its own" or "off: you have control"))
    end
    local anyBtn = B.stab or B.brain or B.barrage or B.possess or B.jump
    if S.auto and (moved or anyBtn) and S.form == "verity" then
        S.auto = false; S.wantVx = 0
        log("[Verity] you have control (" .. (moved and "joystick" or "button") .. "). Press AUTO to let it hunt on its own.")
    end
    if B.run then S.running = not S.running; log("[Verity] running " .. (S.running and "on: it sprints" or "off")) end
    if S.auto and S.form == "verity" then return end
    if S.down then S.wantVx = 0; return end
    -- moving: how far the stick is pushed sets the speed; RUN makes it sprint
    local busy = S.act and S.act.still
    S.wantVx = 0
    if abs(jx) > CONFIG.JOY_DEAD and not busy then
        local f = (jx > 0) and 1 or -1
        S.wantFace = f
        local k = clamp(abs(jx) / 0.85, 0.35, 1)
        local sp
        if S.form == "possess" then sp = S.running and CONFIG.POSSESS_RUN or CONFIG.POSSESS_WALK * k
        else sp = S.running and CONFIG.RUN_SPEED * k or CONFIG.WALK_SPEED * k end
        S.wantVx = f * sp
    end
    if jy > CONFIG.JOY_UP and not S.stickUp then K.jump() end
    S.stickUp = jy > CONFIG.JOY_UP
    if B.jump then K.jump() end
    if B.possess then
        if S.form == "possess" then K.unpossess("you pressed ENTER")
        elseif S.act then log("[Verity] enter: busy")
        else
            local C = K.corpseInFront(CONFIG.ENTER_RANGE)
            if C then K.startEnter(C) else log("[Verity] enter: no body without a brain in front of it (pop one with BRAIN first)") end
        end
    end
    if S.form ~= "verity" then
        if B.stab or B.brain or B.barrage then log("[Verity] it is inside a body: press ENTER to burst out first") end
        return
    end
    if S.act then return end
    if B.stab then
        local R = K.findTarget(CONFIG.STAB_SEEK)
        K.startStab(R)
        if not R then log("[Verity] stab: no living near it (it stabs the air)")
        elseif S.act and S.act.chase then log("[Verity] stab: it rushes at the living") end
    elseif B.barrage then
        local R = K.findTarget(CONFIG.BARRAGE_SEEK)
        K.startBarrage(R)
    elseif B.brain then
        local R = K.inFront(CONFIG.BRAIN_RANGE, true)
        if not R then log("[Verity] brain: nobody close enough in front of it")
        else K.startBrain(R) end
    end
end
