---------------------------------------------------------------------
-- READY-MADE POWERS LIBRARY: hop, parallel copy, phase guard, golden veil.
-- Nothing here runs unless 7_powers.lua registers it with POWER{ ... }.
---------------------------------------------------------------------
local LIB = {}     -- the ready-made powers live in one table (the game allows only 200 top-level locals)
function LIB.startHop(mode)
    if S.act and S.act.kind == "hop" then return busy("already between worlds") end
    if S.act and mode ~= "escape" then return busy("busy") end
    if S.t < S.cd.hop then return busy("cooling down") end
    local W = S.walker
    if not (W and fin(S.A.x)) then return busy("no body yet") end
    S.act, S.queue, S.queueHeavy = nil, 0, false
    local f = S.face
    local L = S.life
    local dx, dy, R, swap
    if mode ~= "escape" and S.echo and S.echo.P and fin(S.echo.P.A.x) and S.echo.state == "fight" then
        -- with its copy out: the two of them swap places through the rifts
        swap = S.echo
        dx, dy = swap.P.A.x, W.y + (swap.P.A.y - S.A.y)
    elseif mode ~= "escape" and L.near and L.nearD and L.nearD <= CONFIG.HOP_RANGE and L.near.x then
        R = L.near
        local side = (R.x >= S.A.x) and 1 or -1
        dx, dy = R.x + side * CONFIG.HOP_BEHIND, R.y + 0.4
    elseif mode == "escape" then
        local away = S.threat and ((S.threat.x >= S.A.x) and -1 or 1) or -f
        dx, dy = S.A.x + away * CONFIG.HOP_DIST * 0.6, W.y + 0.3
    else
        dx, dy = S.A.x + f * CONFIG.HOP_DIST, W.y + 0.3
    end
    S.act = { kind = "hop", safe = true, t0 = S.t, dx = dx, dy = dy, ox = S.A.x, oy = S.A.y, phase = 0, R = R, swap = swap, mode = mode }
    riftAt(S.A.x + f * 0.05, S.A.y - 0.15, CONFIG.HOP_OPEN + 0.4, 2.5)
    motesAt(S.A.x, S.A.y - 0.2, 6, CONFIG.PURPLE, 0.9, 0.8)
    playCues(CONFIG.CUE_HOP_OUT)
    S.why = "dimension hop" .. (swap and " (swapping with its copy)" or R and " behind its target" or mode == "escape" and " away from danger" or "")
    return true
end
function LIB.stepHop(A)
    local P, W = S.P, S.walker
    local age = S.t - A.t0
    local O, G, E = CONFIG.HOP_OPEN, CONFIG.HOP_GONE, CONFIG.HOP_EMERGE
    local Pu = CONFIG.PURPLE
    if A.phase == 0 then
        local k = clamp(age / O, 0, 1)
        animCrouch(P, k)
        P.alpha = CONFIG.STAND_ALPHA * (1 - k)
        P.jitter = 0.05 * k
        P.tint = { 1 + (Pu[1] - 1) * k, 1 + (Pu[2] - 1) * k, 1 + (Pu[3] - 1) * k }
        if S.frame % 3 == 0 then motesAt(S.A.x, S.A.y - 0.2, 1, Pu, 0.7, 0.6) end
        if age >= O then
            A.phase = 1
            P.hidden = true
            flashAt(A.ox, A.oy - 0.1, 1.2, CONFIG.PINK)
            if W and isValid(W.e) then walkerPlace(W.e, A.dx, A.dy); W.x, W.y, W.vx, W.vy = A.dx, A.dy, 0, 0 end
            S.A.x = nil
            if S.user then S.followAt = { x = A.dx, y = A.dy + 0.95, t = S.t + G + E + CONFIG.HOP_HOLD } end
            riftAt(A.dx, A.dy - 0.05, G + E + 0.35, 2.5)
            if A.swap then
                local EP = A.swap.P
                EP.A.x, EP.A.y = A.ox, A.oy
                riftAt(A.ox, A.oy - 0.1, 0.7, 2.5)
                flashAt(A.ox, A.oy, 1.0, CONFIG.PINK)
            end
            S.hops = S.hops + 1
        end
    elseif A.phase == 1 then
        if age >= O + G then
            A.phase = 2
            P.hidden = false
            if A.R and A.R.x and fin(S.A.x) then S.face = (A.R.x >= S.A.x) and 1 or -1 end
            local x, y = S.A.x or A.dx, S.A.y or A.dy
            flashAt(x, y, 1.4, CONFIG.PINK)
            ringAt(x, y - 0.2, 0.35, 2.4, Pu)
            motesAt(x, y - 0.2, 8, CONFIG.PINK, 0.6, 2.2)
            playCues(CONFIG.CUE_HOP_IN)
        end
    else
        local k = clamp((age - O - G) / E, 0, 1)
        animIdle(P, S.t)
        P.alpha = CONFIG.STAND_ALPHA * k
        P.jitter = 0.05 * (1 - k)
        P.tint = { Pu[1] + (1 - Pu[1]) * k, Pu[2] + (1 - Pu[2]) * k, Pu[3] + (1 - Pu[3]) * k }
        if age >= O + G + E then
            S.act = nil
            S.cd.hop = S.t + CONFIG.HOP_COOLDOWN
            log("[Stand] came out of the rift at x " .. string.format("%.1f", S.A.x or A.dx))
        end
    end
end

---------------------------------------------------------------------
-- 14. PARALLEL COPY: a copy of the stand from another world fights beside it, or the same object
--     from another world is thrown at the original and both crumble away when they touch
---------------------------------------------------------------------
function LIB.destroyEnt(e)
    if not e or S.own[e._id] or isDeviceId(e._id) then return false end
    BUD.n = BUD.n + 1
    if e.delete and pcall(e.delete, e) then return true end
    if spawn and spawn.destroy and pcall(spawn.destroy, e._id) then return true end
    return false
end
function LIB.summonEcho(R)
    local EP = S.EP
    if not EP then return busy("its copy has no sprites") end
    local side = (R.x >= S.A.x) and 1 or -1            -- it comes out on the far side: the target is caught between
    EP.A.x = R.x + side * 1.6
    EP.A.y = (abs(R.y - S.A.y) < 1.5) and S.A.y or R.y
    EP.face = -side
    EP.hidden, EP.alpha, EP.tint, EP.jitter = false, 0, CONFIG.ECHO_TINT, 0.02
    EP.pose = newPose()
    S.echo = { P = EP, R = R, t0 = S.t, endT = S.t + CONFIG.ECHO_TIME, hitT = S.t + 0.6, state = "in", punchT = -9, arm = false }
    riftAt(EP.A.x, EP.A.y - 0.15, 0.9, 2.5)
    motesAt(EP.A.x, EP.A.y - 0.2, 8, CONFIG.PINK, 0.8, 1.5)
    playCues(CONFIG.CUE_COPY)
    S.cd.copy = S.t + CONFIG.COPY_COOLDOWN
    S.why = "parallel copy: a copy of the stand came from another world"
    return true
end
function LIB.echoGo()
    local E = S.echo
    if not E or E.state == "out" then return end
    E.state, E.outT = "out", S.t
    riftAt(E.P.A.x, E.P.A.y - 0.15, 0.8, 2.5)
    playCues({ "riftClose" })
end
function LIB.echoStep()
    local E = S.echo
    if not E then return end
    local P = E.P
    local age = S.t - E.t0
    -- its target: the same one while it lives, else the nearest
    local R = E.R
    if not R or R.dead or not S.life.roots[R.rid] then
        R = S.life.near
        if R and R.d and R.d > CONFIG.COPY_RANGE + 4 then R = nil end
        E.R = R
    end
    if (not R or S.t >= E.endT) and E.state ~= "out" then LIB.echoGo() end
    if E.state == "out" then
        local k = (S.t - E.outT) / 0.45
        P.alpha = CONFIG.ECHO_ALPHA * max(0, 1 - k)
        animCrouch(P, min(1, k))
        posePuppet(P)
        if k >= 1 then puppetHide(P); P.hidden = true; S.echo = nil end
        return
    end
    if E.state == "in" and age >= 0.4 then E.state = "fight" end
    P.alpha = CONFIG.ECHO_ALPHA * min(1, age / 0.4) * (0.85 + 0.15 * sin(S.t * 17))
    P.tint = CONFIG.ECHO_TINT
    local moving = 0
    if R and R.x then
        local side = (P.A.x >= R.x) and 1 or -1
        local want = R.x + side * CONFIG.ATTACK_DIST
        local d = want - P.A.x
        local step = CONFIG.ECHO_SPEED * S.dt
        if abs(d) > 0.08 then
            P.A.x = P.A.x + clamp(d, -step, step)
            moving = clamp(d / S.dt, -CONFIG.ECHO_SPEED, CONFIG.ECHO_SPEED)
        end
        local wy = (abs(R.y - S.A.y) < 1.5 and fin(S.A.y)) and S.A.y or R.y
        P.A.y = P.A.y + (wy - P.A.y) * perTick(0.2, S.dt)
        P.face = (R.x >= P.A.x) and 1 or -1
        lookAt(P, R.x, R.y)
    end
    -- punching: one arm then the other
    local pk = (S.t - E.punchT) / 0.22
    if pk < 1 then
        local e = sin(pi * pk)
        local arm = E.arm and P.pose.armF or P.pose.armB
        armSet(arm, 30 + 62 * e, 110 * (1 - e))
        P.pose.lean = -10
    elseif abs(moving) > 0.3 then
        animWalk(P, moving)
    else
        animIdle(P, S.t + 1.3)
    end
    if E.state == "fight" and R and R.x and abs(moving) < 0.3 and S.t >= E.hitT then
        E.hitT = S.t + CONFIG.ECHO_EVERY
        E.punchT, E.arm = S.t, not E.arm
        local fx0, fy0 = fistPos(P, E.arm)
        local H, n = partsIn(fx0 + P.face * 0.3, fy0, 0.75, 0.95, 3)
        -- prefer a part that still has health left
        local h
        for i = 1, n do
            local hh = call(H[i].p, "getHealth")
            if not fin(hh) or hh > 0 then h = H[i]; break end
        end
        if h then
            hurt(h.p, CONFIG.ECHO_DAMAGE)
            push(h.p, P.face * CONFIG.ECHO_PUSH * 2, 1.2)
            pushBody(h.R, P.face * CONFIG.ECHO_PUSH * 0.4, 0.3)
            flashAt(h.x, h.y, 0.6, CONFIG.PINK)
            kanjiAt(h.x, h.y, 0.8, P.face)
            if math.random() < 0.4 then bleed(h.x, h.y, 1, P.face) end
            playCues(CONFIG.CUE_PUNCH2)
            S.echoHits = S.echoHits + 1
        end
    end
    posePuppet(P)
end
-- can this object be copied (never anything alive, a device, the floor or something huge)?
function LIB.copyable(id)
    if S.own[id] or isDeviceId(id) then return nil end
    local rid = rootIdOf(id) or id
    if S.own[rid] or S.life.roots[rid] or isDeviceId(rid) then return nil end
    local e = ent(rid)
    if not (e and isValid(e)) then return nil end
    if containsAny(lowName(e), CONFIG.NEVER_COPY) then return nil end
    local w, h = call(e, "getSize")
    if not (fin(w) and fin(h)) or w > CONFIG.OBJ_MAX_SIZE or h > CONFIG.OBJ_MAX_SIZE then return nil end
    local _, parts = collectParts(e, CONFIG.OBJ_MAX_PARTS + 1)
    if seqLen(parts) > CONFIG.OBJ_MAX_PARTS then return nil end
    for i = 1, seqLen(parts) do
        local hp = call(parts[i], "getHealth")
        if S.life.roots[parts[i]._id] then return nil end
    end
    return e
end
function LIB.startCopy()
    if S.act then return busy("busy") end
    if S.t < S.cd.copy then return busy("cooling down") end
    local L = S.life
    if L.near and L.nearD and L.nearD <= CONFIG.COPY_RANGE and not S.echo then return LIB.summonEcho(L.near) end
    -- the nearest object it can copy
    local a = trigArray("inside")
    local best, bestD, seen = nil, nil, {}
    if a then
        for i = 1, min(seqLen(a), 80) do
            local id = idOf(a[i])
            if id and not seen[id] and not S.own[id] then
                seen[id] = true
                local e = ent(id)
                local x, y = getPos(e)
                if x then
                    local d = sqrt((x - S.A.x) ^ 2 + (y - S.A.y) ^ 2)
                    if d <= CONFIG.COPY_RANGE and (not bestD or d < bestD) then
                        local o = LIB.copyable(id)
                        if o then best, bestD = o, d end
                    end
                end
            end
        end
    end
    if not best then return busy(S.echo and "its copy is already out, and there is no object to copy" or "nothing to copy nearby") end
    if not spawn then return busy("the game cannot copy things") end
    local f = S.face
    local x, y = S.A.x + f * 0.5, S.A.y + 1.3
    local ok, req = false, nil
    if spawn.clone then ok, req = pcall(spawn.clone, best._id, x, y) end
    if (not ok or req == nil) and spawn.cloneTemp then ok, req = pcall(spawn.cloneTemp, best._id, x, y) end
    if not ok or req == nil then return busy("the game would not copy " .. tostring(lowName(best))) end
    S.copyReq[tostring(req)] = { orig = best, t = S.t }
    S.act = { kind = "copy", t0 = S.t, orig = best, x = x, y = y }
    riftAt(x, y, 0.9, 1.2)
    motesAt(x, y, 6, CONFIG.PURPLE, 0.5, 1.0)
    playCues(CONFIG.CUE_COPY)
    S.cd.copy = S.t + CONFIG.COPY_COOLDOWN
    S.why = "parallel copy of " .. tostring(lowName(best))
    return true
end
-- the copy arrived from the game: tinted violet; the stand throws it at the original
function LIB.copyArrived(req, e)
    local q = S.copyReq[tostring(req)]
    if not q then return false end
    S.copyReq[tostring(req)] = nil
    if not (e and isValid(e)) then return true end
    local C = CONFIG.OBJ_TINT
    setColor(e, C[1], C[2], C[3], C[4])
    local c = { e = e, orig = q.orig, t0 = S.t, thrown = false }
    S.copies[seqLen(S.copies) + 1] = c
    if S.act and S.act.kind == "copy" then S.act.copy = c end
    log("[Stand] the copy arrived from the other world")
    return true
end
function LIB.stepCopy(A)
    local P, f = S.P, S.face
    local age = S.t - A.t0
    if not A.thrown then
        armSet(P.pose.armF, 160, 30); armSet(P.pose.armB, 40, 90); P.pose.lean = 10
        local c = A.copy
        if c and isValid(c.e) and age > 0.3 then
            local ox, oy = getPos(c.orig)
            local cx, cy = getPos(c.e)
            if ox and cx then
                local dx, dy = ox - cx, oy - cy
                local d = max(0.1, sqrt(dx * dx + dy * dy))
                local t = d / CONFIG.OBJ_SPEED
                setVel(c.e, dx / t, dy / t + 4.9 * t)            -- aimed so it falls onto the original
                c.thrown, A.thrown, A.throwT = true, true, S.t
                playCues({ "whoosh" })
            end
        elseif age > 1.6 then
            S.act = nil; log("[Stand] parallel copy: the game did not send the copy")
        end
    else
        local k = clamp((S.t - A.throwT) / 0.25, 0, 1)
        armSet(P.pose.armF, 160 - 90 * k, 30 + 20 * k); P.pose.lean = 10 - 20 * k
        if k >= 1 then S.act = nil end
    end
end
-- two of the same thing from different worlds: when they touch, both crumble away
function LIB.crumble(e, col)
    local x, y = getPos(e)
    if x then
        shardsAt(x, y, 7, col, 1.2)
        motesAt(x, y, 4, CONFIG.PURPLE, 0.5, 1.5)
        ringAt(x, y, 0.3, 1.6, CONFIG.PINK)
    end
    LIB.destroyEnt(e)
end
function LIB.copiesStep()
    local i = 1
    while i <= seqLen(S.copies) do
        local c = S.copies[i]
        local done = false
        if not isValid(c.e) then done = true
        elseif not isValid(c.orig) then LIB.crumble(c.e, CONFIG.PURPLE); done = true
        else
            local cx, cy = getPos(c.e)
            local ox, oy = getPos(c.orig)
            if cx and ox then
                if S.frame % 4 == 0 then orbAt(cx + rand(-0.2, 0.2), cy + rand(-0.2, 0.2), 0.14, 0.4, CONFIG.PURPLE) end
                local d = sqrt((cx - ox) ^ 2 + (cy - oy) ^ 2)
                if c.thrown and d < CONFIG.CRUMBLE_DIST then
                    LIB.crumble(c.e, CONFIG.PURPLE)
                    LIB.crumble(c.orig, { 0.9, 0.85, 1.0 })
                    playCues(CONFIG.CUE_CRUMBLE)
                    shake(CONFIG.SHAKE_HIT)
                    S.crumbled = S.crumbled + 1
                    log("[Stand] the two touched: both crumbled away")
                    done = true
                end
            end
            if not done and S.t - c.t0 > CONFIG.OBJ_TIMEOUT then
                LIB.crumble(c.e, CONFIG.PURPLE); done = true
                log("[Stand] the copy missed and crumbled on its own")
            end
        end
        if done then removeAt(S.copies, i) else i = i + 1 end
    end
end

---------------------------------------------------------------------
-- 15. PHASE GUARD: it slips half out of this world; whatever comes close is thrown back
---------------------------------------------------------------------
function LIB.startGuard()
    if S.guard then return busy("already guarding") end
    if S.t < S.cd.guard then return busy("cooling down") end
    S.guard = { t0 = S.t, endT = S.t + CONFIG.GUARD_TIME, ringT = 0, sndT = 0 }
    playCues(CONFIG.CUE_GUARD)
    ringAt(S.A.x, S.A.y - 0.2, 0.4, CONFIG.GUARD_RADIUS * 2, CONFIG.PURPLE)
    S.why = "phase guard"
    return true
end
function LIB.guardStep()
    local G = S.guard
    if not G then return end
    if S.t >= G.endT then
        S.guard = nil
        S.cd.guard = S.t + CONFIG.GUARD_COOLDOWN
        flashAt(S.A.x, S.A.y, 1.0, CONFIG.PURPLE)
        return
    end
    if S.frame % 3 == 0 then
        local n = repel(S.A.x, S.A.y - 0.2, CONFIG.GUARD_RADIUS, CONFIG.GUARD_PUSH)
        if n > 0 and S.t >= G.sndT then
            G.sndT = S.t + 0.25
            flashAt(S.A.x + S.face * 0.4, S.A.y, 0.9, CONFIG.PINK)
            playCues(CONFIG.CUE_REPEL)
        end
        motesAt(S.A.x, S.A.y - 0.2, 1, CONFIG.PURPLE, 0.9, 0.5)
    end
    if S.t >= G.ringT then
        G.ringT = S.t + 0.45
        ringAt(S.A.x, S.A.y - 0.2, 0.45, CONFIG.GUARD_RADIUS * 2, CONFIG.PURPLE)
    end
end

---------------------------------------------------------------------
-- 16. GOLDEN VEIL: a golden barrier; harm bounces off, enemies inside burn, punches hit twice as hard
---------------------------------------------------------------------
function LIB.endVeil()
    local V = S.veil
    if not V then return end
    for i = 1, seqLen(V.orbs) do give(V.orbs[i]) end
    S.veil = nil
    S.cd.veil = S.t + CONFIG.VEIL_COOLDOWN
    if fin(S.A.x) then flashAt(S.A.x, S.A.y, 1.6, CONFIG.GOLD) end
    playCues(CONFIG.CUE_VEIL_END)
    log("[Stand] golden veil ended")
end
function LIB.startVeil()
    if S.veil then LIB.endVeil(); return true end
    if S.t < S.cd.veil then return busy("cooling down") end
    local V = { t0 = S.t, endT = S.t + CONFIG.VEIL_TIME, orbs = {}, ringT = 0, burnT = 0 }
    for _ = 1, CONFIG.VEIL_ORBS do
        local c = take("orb")
        if c then V.orbs[seqLen(V.orbs) + 1] = c end
    end
    S.veil = V
    playCues(CONFIG.CUE_VEIL)
    flashAt(S.A.x, S.A.y, 2.0, CONFIG.GOLD)
    ringAt(S.A.x, S.A.y - 0.2, 0.6, CONFIG.VEIL_RADIUS * 2.4, CONFIG.GOLD)
    shake(CONFIG.SHAKE_HIT)
    S.why = "golden veil"
    return true
end
function LIB.veilStep()
    local V = S.veil
    if not V then return end
    if S.t >= V.endT or not fin(S.A.x) then LIB.endVeil(); return end
    local Rr, G = CONFIG.VEIL_RADIUS, CONFIG.GOLD
    local cx, cy = S.A.x, S.A.y - 0.2
    -- golden lights circling the barrier
    local n = seqLen(V.orbs)
    for i = 1, n do
        local c = V.orbs[i]
        local a = S.t * 1.6 + i * 2 * pi / n
        local r = Rr * (0.82 + 0.1 * sin(S.t * 3 + i))
        local s0 = 0.26 + 0.08 * sin(S.t * 5 + i * 1.7)
        local px = CONFIG.TEX_PX.orb
        sprScale(c, s0 / (px[1] * TEXEL), s0 / (px[2] * TEXEL))
        sprMove(c, cx + cos(a) * r, cy + sin(a) * r * 0.85, 0)
        sprColor(c, G[1], G[2], G[3], 0.85)
        sprShow(c)
    end
    if S.t >= V.ringT then
        V.ringT = S.t + 0.5
        ringAt(cx, cy, 1.0, Rr * 2, G)
    end
    if S.frame % 3 == 0 then
        local a = rand(0, 2 * pi)
        orbAt(cx + cos(a) * Rr * rand(0.3, 0.9), cy + sin(a) * Rr * rand(0.3, 0.9), rand(0.08, 0.16), 0.6, G, 0, 0.8)
        -- harm bounces off: objects, and anything alive that rushes in
        for i = 1, seqLen(S.near) do
            local q = S.near[i]
            if q.d < Rr and isValid(q.e) then
                local dx, dy = q.x - cx, q.y - cy
                local d = max(0.05, sqrt(dx * dx + dy * dy))
                local close = -(q.vx * dx + q.vy * dy) / d
                local alive = S.life.roots[rootIdOf(q.id) or q.id] ~= nil
                if d < Rr and (not alive or close > 4) then
                    setVel(q.e, dx / d * CONFIG.VEIL_PUSH, dy / d * CONFIG.VEIL_PUSH * 0.6 + 2)
                    S.repelled = S.repelled + 1
                end
            end
        end
    end
    -- enemies inside the barrier burn
    if S.t >= V.burnT then
        V.burnT = S.t + 0.2
        for _, R in pairs(S.life.roots) do
            if R.x and not R.dead and R.d and R.d < Rr + 1 then
                local burnt = false
                for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do
                    local p = R.parts[i]
                    local x, y = partPos(p)
                    if x and (x - cx) ^ 2 + (y - cy) ^ 2 < Rr * Rr then
                        hurt(p, CONFIG.VEIL_DAMAGE * 0.2 / CONFIG.VEIL_POWER)
                        if not burnt then burnt = true; flashAt(x, y, 0.5, G) end
                    end
                end
            end
        end
    end
end

---------------------------------------------------------------------
-- 17. THE BODY'S LOOK: normal, half out of the world (guard), golden (veil)
---------------------------------------------------------------------
