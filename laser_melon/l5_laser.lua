---------------------------------------------------------------------
-- 10. THE MELON: an ordinary living melon the chip spawns once; your texture is drawn on its head
---------------------------------------------------------------------
local function camPos()
    if camera and camera.getPosition then
        local ok, a, b = pcall(camera.getPosition)
        if ok then
            if type(a) == "table" then a, b = a.x or a[1], a.y or a[2] end
            if fin(a) and fin(b) then return a, b end
        end
    end
    return 0, 0
end
local function wrapDeg(a) return (a + 180) % 360 - 180 end
local function melonShared()
    if type(shared) ~= "table" then return {} end
    if type(shared.laser_melons) ~= "table" then shared.laser_melons = {} end
    return shared.laser_melons
end
local function bindMelon(e, why)
    if not (e and isValid(e)) then return false end
    local rid, parts = collectParts(e, CONFIG.MAX_PARTS)
    if not rid or seqLen(parts) == 0 then return false end
    local head = nil
    for i = 1, seqLen(parts) do
        if lowName(parts[i]) == "head" then head = parts[i]; break end
    end
    if not head then
        for i = 1, seqLen(parts) do
            if string.find(lowName(parts[i]), "head", 1, true) then head = parts[i]; break end
        end
    end
    head = head or parts[1]
    for i = 1, seqLen(parts) do S.own[parts[i]._id] = true end
    S.own[rid] = true
    local w, h = call(head, "getSize")
    local size = (fin(w) and fin(h) and max(w, h) > 0.05) and max(w, h) or 0.55
    local sx = call(head, "getScale")
    S.face = (fin(sx) and sx < 0) and -1 or 1
    S.aim = (S.face > 0) and 0 or pi
    S.melon = { rid = rid, parts = parts, head = head, size = size, hidden = false, beatT = 0 }
    S.melonReq = nil
    if CONFIG.HIDE_REAL_HEAD then
        BUD.n = BUD.n + 1
        if pcall(head.setVisible, head, 0) then S.melon.hidden = true end
    end
    log("[Laser] " .. (why or "its melon is ready") .. ": " .. seqLen(parts) .. " parts, head "
        .. string.format("%.2f", size) .. " m")
    return true
end
local function melonEnsure()
    local m = S.melon
    if m and not isValid(m.head) then
        log("[Laser] its melon is gone: press RESET for a new one")
        S.melon = nil
        melonShared()[tostring(m.rid)] = nil
        return
    end
    if m then
        if S.t >= m.beatT then              -- a heartbeat, so a chip the game restarts can take its melon back
            m.beatT = S.t + 1
            local T, k = melonShared(), tostring(m.rid)
            local q = T[k]
            if type(q) ~= "table" then q = {}; T[k] = q end
            q.beat, q.key = (q.beat or 0) + 1, S.key
        end
        return
    end
    if S.gaveUp then return end
    local T = melonShared()
    if not S.adoptSeen then
        S.adoptSeen, S.adoptT = {}, S.t + 3
        for k, q in pairs(T) do if type(q) == "table" then S.adoptSeen[k] = q.beat end end
    end
    if S.t < S.adoptT then return end
    if not S.adoptDone then
        S.adoptDone = true
        for k, q in pairs(T) do
            if type(q) == "table" and q.key ~= S.key and S.adoptSeen[k] ~= nil and S.adoptSeen[k] == q.beat then
                T[k] = nil
                local id = tonumber(k)
                if id and bindMelon(ent(id), "restarted: took its melon back") then return end
            end
        end
    end
    if not (spawn and spawn.create) then S.gaveUp = true; log("[Laser] this game has no spawn.create"); return end
    if S.melonReq and S.t - S.melonReqT < CONFIG.SPAWN_RETRY then return end
    if (S.tries or 0) >= CONFIG.SPAWN_TRIES then
        S.gaveUp = true
        log("[Laser] the game did not give it a melon: press RESET to try again")
        return
    end
    S.tries = (S.tries or 0) + 1
    local x, y = camPos()
    local ok, req = pcall(spawn.create, CONFIG.MELON_ALIAS, x + CONFIG.SPAWN_AT[1], y + CONFIG.SPAWN_AT[2])
    if ok then S.melonReq, S.melonReqT = tostring(req), S.t
    else log("[Laser] spawn.create failed: " .. tostring(req)) end
end
-- your texture and the emitter on its head; where the beam starts; which way the melon faces
local function headStep()
    local m = S.melon
    if not m then
        if S.headC then sprHide(S.headC) end
        if S.emitC then sprHide(S.emitC) end
        S.A.x, S.eyeX = nil, nil
        return
    end
    local hx, hy = getPos(m.head)
    if not hx then return end
    local a = getAngle(m.head)
    -- the melon walking turns it that way (unless the stick is in use)
    if S.joyX == 0 and S.joyY == 0 then
        local vx = getVel(m.parts[1])
        if fin(vx) and abs(vx) > CONFIG.FACE_FROM_WALK then S.face = (vx > 0) and 1 or -1 end
    end
    S.headA = (S.headA or a) + wrapDeg(a - (S.headA or a)) * perTick(0.25, S.dt)
    local W = m.size * CONFIG.HEAD_SCALE
    local H = W * CONFIG.TEX_PX.head[2] / CONFIG.TEX_PX.head[1]
    if not S.headC then S.headC = take("head") end
    if S.headC then sprDraw(S.headC, hx, hy, a, S.face * W, H, 1) end
    local r = math.rad(a)
    local ex, ey = S.face * CONFIG.EYE_AT[1] * W, CONFIG.EYE_AT[2] * H
    S.A.x, S.A.y = hx, hy
    S.eyeX, S.eyeY = hx + ex * cos(r) - ey * sin(r), hy + ex * sin(r) + ey * cos(r)
    -- the emitter sits on its face and points where the beam goes
    if not S.emitC then S.emitC = take("emitter") end
    if S.emitC then
        local E = CONFIG.EMITTER_SIZE * CONFIG.HEAD_SCALE * m.size / 0.55
        local ca = cos(S.aim)
        sprDraw(S.emitC, S.eyeX, S.eyeY, math.deg(S.aim) + ((ca < 0) and 180 or 0), ((ca < 0) and -1 or 1) * E, E, 1)
    end
end

---------------------------------------------------------------------
-- 11. THE LASER: on/off. While on, the beam fires without stopping. The nearest thing in its path
--     stops it and burns: it glows, jolts, sparks, smokes and sheds debris, then bursts and is deleted.
---------------------------------------------------------------------
local OBJC = {}                       -- id -> { ok = can it be hit, r = its radius, s = its size }
local INFO = { n = 0, frame = -1 }     -- new look-ups per frame are capped (each costs 3 game calls)
local function info(id, e)
    local c = OBJC[id]
    if c then return c end
    if INFO.frame ~= S.frame then INFO.frame, INFO.n = S.frame, 0 end
    if INFO.n >= 8 then return nil end
    INFO.n = INFO.n + 1
    c = { ok = false, r = 0.3, s = 1 }
    if not (S.own[id] or isDeviceId(id)) then
        local nm = lowName(e)
        local v = call(e, "isVisible")
        local w, h = call(e, "getSize")
        if not containsAny(nm, CONFIG.NEVER_DELETE) and not (v ~= nil and not truthy(v))
           and fin(w) and fin(h) and w <= CONFIG.MAX_SIZE and h <= CONFIG.MAX_SIZE then
            c.ok, c.r, c.s = true, clamp(max(w, h) / 2, 0.05, 3), sqrt(max(0.01, w * h))
        end
    end
    OBJC[id] = c
    return c
end
-- everything the two triggers see, in one list the beam works through a slice at a time
local function snapStep()
    if S.t < S.snapT then return end
    S.snapT = S.t + CONFIG.SCAN_EVERY
    local seen, n = {}, 0
    local livingSet = {}
    for pass = 1, 2 do
        local a = trigArray(pass == 1 and "living" or "inside")
        if a then
            for i = 1, min(seqLen(a), CONFIG.TRIG_LIST_MAX) do
                local id = idOf(a[i])
                if id and not seen[id] and not S.own[id] and not S.gone[id] and not S.dying[id] then
                    seen[id] = true
                    if pass == 1 then livingSet[id] = true end
                    n = n + 1
                    S.snap[n] = id
                    if n >= CONFIG.LIST_MAX then break end
                end
            end
        end
        if n >= CONFIG.LIST_MAX then break end
    end
    for i = n + 1, S.snapN do S.snap[i] = nil end
    S.snapN = n
    S.livingSet = livingSet
    if S.snapI > n then S.snapI = 0 end
end
local function deleteEnt(e, id)
    local ok = pcall(function() if e.delete then e:delete() else error("no delete") end end)
    if not ok and spawn and spawn.destroy then ok = pcall(spawn.destroy, id) end
    return ok
end
local function dyingStep()
    local n = 0
    for id, d in pairs(S.dying) do
        if S.t >= d.at then
            if n >= CONFIG.DELETE_PER_TICK then break end
            n = n + 1
            if d.e and isValid(d.e) then
                if deleteEnt(d.e, id) then
                    S.deleted = S.deleted + 1
                    if d.living then S.deletedLiving = S.deletedLiving + 1 end
                end
            end
            S.dying[id] = nil
            S.nDying = S.nDying - 1
            S.gone[id] = true
            OBJC[id] = nil
        end
    end
end
-- the effects (all capped by the work limit, so they never lag)
local function smokeAt(x, y, size)
    local C = CONFIG.SMOKE_COL
    fx(S.smokes, "smoke", x + rand(-0.15, 0.15), y, rand(-30, 30), 0.6 * size, 0.5 * size, rand(0.9, 1.4),
       rand(-0.4, 0.4), rand(0.8, 1.6), { col = C, al = 0.8 })
end
local function burstAt(x, y, size)
    fx(S.bursts, "burst", x, y, rand(0, 360), 0.6 * size, 0.6 * size, 0.32)
    fx(S.bursts, "burst", x, y, rand(0, 360), 0.3 * size, 0.3 * size, 0.22)
    ringAt(x, y, 0.35, 1.6 * size, CONFIG.GLOW_COL)
    shardsAt(x, y, 6, CONFIG.EMBER_COL, 1.1 * size)
    shardsAt(x, y, 3, { 0.3, 0.28, 0.26 }, size)
    smokeAt(x, y, 1.4 * size); smokeAt(x, y + 0.2, 1.1 * size)
end
local function moteAlong(L, dx, dy)
    local d = rand(0.3, max(0.4, L.len - 0.2))
    local side = rand(-0.5, 0.5) * CONFIG.LASER_WIDTH
    local x, y = L.ox + dx * d - dy * side, L.oy + dy * d + dx * side
    local sp = rand(4, 9)
    local s = rand(0.10, 0.22)
    local C = (math.random() < 0.5) and CONFIG.GLOW_COL or { 1, 0.6, 0.15 }
    fx(S.motes, "mote", x, y, 0, s, s, rand(0.18, 0.35), dx * sp + rand(-0.5, 0.5), dy * sp + rand(-0.5, 0.5), { col = C })
end
-- a thing burnt through: it bursts and is deleted (its whole body too, if DELETE_WHOLE_BODY)
local function destroyHot(h, id)
    local x, y = h.x, h.y
    burstAt(x, y, clamp(h.info.s, 0.6, 2.2))
    playCues(CONFIG.CUE_DESTROY)
    S.dying[id] = { e = h.e, at = S.t + CONFIG.DELETE_DELAY, living = h.living }
    S.nDying = S.nDying + 1
    S.burnt = S.burnt + 1
    S.hot[id] = nil; S.nHot = S.nHot - 1
    if h.living and CONFIG.DELETE_WHOLE_BODY then
        local rid = rootIdOf(id)
        if rid and not S.own[rid] then
            local _, parts = collectParts(ent(rid), CONFIG.MAX_PARTS)
            for i = 1, seqLen(parts) do
                local p = parts[i]
                local pid = p._id
                if not S.own[pid] and not S.dying[pid] and not S.gone[pid] then
                    S.dying[pid] = { e = p, at = S.t + CONFIG.DELETE_DELAY + 0.03 * i, living = true }
                    S.nDying = S.nDying + 1
                    if S.hot[pid] then S.hot[pid] = nil; S.nHot = S.nHot - 1 end
                end
            end
        end
    end
end
-- where a thing is along the beam (along) and how far from its line (side); nil if not in its path
local function inBeam(L, x, y, r)
    local dx, dy = cos(S.aim), sin(S.aim)
    local rx, ry = x - L.ox, y - L.oy
    local along = rx * dx + ry * dy
    local side = abs(rx * dy - ry * dx)
    if along >= -0.2 and along <= CONFIG.LASER_RANGE + r and side <= CONFIG.LASER_WIDTH / 2 + r * 0.8 then
        return along
    end
    return nil
end
-- looks at the next slice of the list: what is in the beam's path is followed in S.hot
local function beamScan(L)
    if S.snapN == 0 or S.nHot >= CONFIG.HOT_MAX then return end
    local looked = 0
    while looked < min(CONFIG.CHECK_PER_TICK, S.snapN) do
        looked = looked + 1
        S.snapI = S.snapI + 1
        if S.snapI > S.snapN then S.snapI = 1 end
        local id = S.snap[S.snapI]
        if id and not S.own[id] and not S.dying[id] and not S.gone[id] and not S.hot[id] then
            local living = S.livingSet and S.livingSet[id]
            if (living and CONFIG.DELETE_LIVING) or (not living and CONFIG.DELETE_OBJECTS) then
                local e = ent(id)
                local x, y = getPos(e)
                if x then
                    local I = info(id, e)
                    local along = I and I.ok and inBeam(L, x, y, I.r)
                    if along then
                        local need = living and CONFIG.BURN_LIVING
                                     or CONFIG.BURN_TIME * clamp(I.s, CONFIG.BURN_SIZE_MIN, CONFIG.BURN_SIZE_MAX)
                        S.hot[id] = { e = e, info = I, living = living, heat = 0, need = need, x = x, y = y,
                                      along = along, fxT = 0, smT = 0, shT = 0 }
                        S.nHot = S.nHot + 1
                        if S.nHot >= CONFIG.HOT_MAX then return end
                    end
                end
            end
        end
    end
end
-- while it charges: learn what the things around it are, so the beam knows them when it fires
local function prewarm()
    snapStep()
    for _ = 1, 8 do
        S.preI = (S.preI or 0) + 1
        if S.preI > S.snapN then S.preI = 1 end
        local id = S.snap[S.preI]
        if not id then break end
        if not OBJC[id] and not info(id, ent(id)) then break end
    end
end
-- the things in the path: the nearest stops the beam and burns (all of them with PIERCE)
local function burnStep(L)
    local dt = S.dt
    local nearest, nd = nil, nil
    for id, h in pairs(S.hot) do
        if not isValid(h.e) or S.gone[id] or S.dying[id] then
            S.hot[id] = nil; S.nHot = S.nHot - 1
        else
            local x, y = h.x, h.y
            if h.near or (S.frame + id) % 3 == 0 then x, y = getPos(h.e) end
            local along = x and inBeam(L, x, y, h.info.r)
            if not along then
                S.hot[id] = nil; S.nHot = S.nHot - 1
                if h.heat > 0.05 then pcall(setColor, h.e, 1, 1, 1, 1) end      -- out of the beam: it cools
            else
                h.x, h.y, h.along = x, y, along
                if not nd or along < nd then nearest, nd = id, along end
            end
        end
    end
    for id, h in pairs(S.hot) do h.near = (id == nearest) end
    L.len = CONFIG.LASER_RANGE * clamp((S.t - (L.tFire or S.t)) / CONFIG.LASER_GROW, 0, 1)
    L.hit = nil
    if nearest and not CONFIG.PIERCE then
        L.len = min(L.len, max(0.2, nd))
    end
    for id, h in pairs(S.hot) do
        if CONFIG.PIERCE or id == nearest then
            if h.along <= L.len + h.info.r then
                L.hit = L.hit or h
                h.heat = h.heat + dt / h.need
                local k = clamp(h.heat, 0, 1)
                -- it glows: white, then orange, then dark red hot
                if abs(k - (h.tk or -1)) > 0.06 then h.tk = k; pcall(setColor, h.e, 1, 1 - 0.55 * k, 1 - 0.85 * k, 1) end
                if h.living then
                    h.dmgT = (h.dmgT or 0) + dt
                    if h.dmgT >= 0.1 then hurt(h.e, CONFIG.LIVING_DPS * h.dmgT); h.dmgT = 0 end
                end
                -- it reacts: a jolt, debris, smoke, sparks where the beam touches it
                if S.t >= h.shT then
                    h.shT = S.t + 0.12
                    if not h.living then
                        local ox, oy = getVel(h.e)
                        local sh = CONFIG.SHAKE * (0.5 + k)
                        setVel(h.e, (ox or 0) + rand(-sh, sh) + cos(S.aim) * sh * 0.5, (oy or 0) + rand(0, sh))
                    end
                end
                if S.t >= h.fxT then
                    h.fxT = S.t + CONFIG.DEBRIS_EVERY
                    shardsAt(h.x, h.y, 1 + floor(k * 2), CONFIG.EMBER_COL, 0.8)
                end
                if S.t >= h.smT and k > 0.25 then
                    h.smT = S.t + CONFIG.SMOKE_EVERY
                    smokeAt(h.x, h.y + 0.1, 0.7 + 0.6 * k)
                end
                if h.heat >= 1 then destroyHot(h, id) end
            end
        end
    end
end
local function startLaser()
    if S.laser and S.laser.phase ~= "end" then
        S.laser.phase, S.laser.tEnd = "end", S.t
        S.why = "laser OFF"; return
    end
    if S.laser then S.why = "the laser is still powering down"; return end
    if not S.melon then S.why = "its melon is gone: press RESET"; return end
    S.laser = { t0 = S.t, phase = "charge", len = 0, wk = 0, humT = 0, impT = 0, spT = 0, moteAcc = 0,
                ox = S.eyeX, oy = S.eyeY, cars = {}, flares = {} }
    S.shots = S.shots + 1
    playCues(CONFIG.CUE_CHARGE)
    S.why = "laser ON: charging"
end
local function laserOff(L)
    for i = 1, seqLen(L.cars) do give(L.cars[i]) end
    for i = 1, seqLen(L.flares) do give(L.flares[i]) end
    for id, h in pairs(S.hot) do if isValid(h.e) then pcall(setColor, h.e, 1, 1, 1, 1) end end
    S.hot, S.nHot = {}, 0
    S.laser = nil
    log("[Laser] laser off: " .. S.burnt .. " things burnt through so far")
end
local function laserStep()
    local L = S.laser
    if not L then return end
    if not S.melon or not S.eyeX then
        if L.phase ~= "end" then L.phase, L.tEnd = "end", S.t end
    end
    if S.eyeX then L.ox, L.oy = S.eyeX, S.eyeY end
    local t = S.t - L.t0
    if seqLen(L.cars) == 0 then
        for i = 1, CONFIG.N_BEAM do local c = take("beam"); if c then L.cars[seqLen(L.cars) + 1] = c end end
        for i = 1, CONFIG.N_FLARE do local c = take("flare"); if c then L.flares[seqLen(L.flares) + 1] = c end end
    end
    local F = L.flares
    if L.phase == "charge" then
        -- charging: the emitter glows brighter and brighter, sparks gather at it
        local k = clamp(t / CONFIG.LASER_CHARGE, 0, 1)
        prewarm()
        if F[1] then sprDraw(F[1], L.ox, L.oy, S.t * 300, 0.2 + 1.0 * k, 0.2 + 1.0 * k, 0.4 + 0.6 * k) end
        if S.frame % 3 == 0 then
            local a = rand(0, 2 * pi)
            fx(S.motes, "mote", L.ox + cos(a) * 0.9, L.oy + sin(a) * 0.9, 0, 0.14, 0.14, 0.2, -cos(a) * 4, -sin(a) * 4, { col = CONFIG.GLOW_COL })
        end
        if t >= CONFIG.LASER_CHARGE then
            L.phase, L.tFire = "fire", S.t
            playCues(CONFIG.CUE_FIRE)
            ringAt(L.ox, L.oy, 0.35, 2.0, CONFIG.GLOW_COL)
            log("[Laser] FIRING")
        end
    elseif L.phase == "fire" then
        L.wk = 1
        if S.t >= L.humT then L.humT = S.t + CONFIG.HUM_EVERY; playCues(CONFIG.CUE_HUM) end
        if S.laser then snapStep(); beamScan(L) end
        burnStep(L)
    end
    if L.phase == "end" then
        local k = clamp((S.t - L.tEnd) / 0.25, 0, 1)
        if not L.ended then L.ended = true; playCues(CONFIG.CUE_END) end
        L.wk = 1 - k
        if k >= 1 then laserOff(L); return end
    end
    -- the beam: a wide yellow glow, the beam (red core, yellow and orange around it), a bright red core
    if L.len > 0.05 and L.wk > 0 then
        local dx, dy = cos(S.aim), sin(S.aim)
        local cx, cy = L.ox + dx * L.len / 2, L.oy + dy * L.len / 2
        local ang = math.deg(S.aim)
        local fl = 1 + 0.08 * sin(S.t * 47) + 0.05 * sin(S.t * 83)
        local widths = { CONFIG.LASER_GLOW, CONFIG.LASER_WIDTH, CONFIG.LASER_WIDTH * 0.4 }
        for i = 1, seqLen(L.cars) do
            local c = L.cars[i]
            sprDraw(c, cx, cy, ang, L.len, widths[i] * L.wk * ((i == 1) and fl or 1))
            if i == 1 then local G = CONFIG.GLOW_COL; sprColor(c, G[1], G[2], G[3], 0.4 * L.wk)
            elseif i == 3 then local C = CONFIG.LASER_COL; sprColor(c, C[1], C[2], C[3], L.wk)
            else sprAlpha(c, L.wk) end
        end
        -- glows at the emitter and at the end of the beam
        local ex, ey = L.ox + dx * L.len, L.oy + dy * L.len
        local hitK = L.hit and (0.7 + 0.5 * clamp(L.hit.heat, 0, 1)) or 0.55
        if F[1] then sprDraw(F[1], L.ox, L.oy, S.t * 400, 1.3 * L.wk * fl, 1.3 * L.wk * fl, 1) end
        if F[2] then sprDraw(F[2], L.ox, L.oy, -S.t * 300, 0.7 * L.wk * fl, 0.7 * L.wk * fl, 1) end
        if F[3] then sprDraw(F[3], ex, ey, S.t * 350, 1.6 * hitK * L.wk * fl, 1.6 * hitK * L.wk * fl, 1) end
        if F[4] then sprDraw(F[4], ex, ey, -S.t * 500, 0.8 * hitK * L.wk * fl, 0.8 * hitK * L.wk * fl, 1) end
        -- energy running along the beam
        if L.phase == "fire" then
            L.moteAcc = L.moteAcc + CONFIG.MOTES_PER_SEC * S.dt
            while L.moteAcc >= 1 do L.moteAcc = L.moteAcc - 1; moteAlong(L, dx, dy) end
            -- sparks and flashes where it touches something
            if L.hit and S.t >= L.spT then
                L.spT = S.t + CONFIG.SPARK_EVERY
                sparkAt(ex + rand(-0.1, 0.1), ey + rand(-0.1, 0.1), rand(0.5, 1.0))
                if math.random() < 0.35 then flashAt(ex, ey, 1.3, CONFIG.GLOW_COL) end
                local a = S.aim + pi + rand(-1.0, 1.0)
                fx(S.motes, "mote", ex, ey, 0, 0.12, 0.12, 0.3, cos(a) * rand(3, 7), sin(a) * rand(3, 7) + 1, { col = CONFIG.EMBER_COL })
            end
            if L.hit and S.t >= L.impT then L.impT = S.t + CONFIG.IMPACT_EVERY; playCues(CONFIG.CUE_IMPACT) end
        end
    end
end
-- the stick aims the beam; without it the beam goes the way the melon faces, tilted with its head
local function aimStep()
    local want
    if sqrt(S.joyX * S.joyX + S.joyY * S.joyY) >= CONFIG.JOY_DEAD then
        want = atan2(S.joyY, S.joyX)
        if abs(S.joyX) > 0.15 then S.face = (S.joyX > 0) and 1 or -1 end
    else
        want = (S.face > 0) and 0 or pi
        if CONFIG.BEAM_FOLLOWS_HEAD and S.headA then
            want = want + math.rad(clamp(wrapDeg(S.headA), -CONFIG.HEAD_TILT_MAX, CONFIG.HEAD_TILT_MAX))
        end
    end
    local d = (want - S.aim + pi) % (2 * pi) - pi
    S.aim = (S.aim + d * min(1, perTick(CONFIG.AIM_SPEED, S.dt) * 1.6) + pi) % (2 * pi) - pi
end
local function turn()
    S.face = -S.face
    S.why = "turned " .. ((S.face > 0) and "right" or "left")
end
local function resetAll()
    if S.laser and S.laser.phase ~= "end" then S.laser.phase, S.laser.tEnd = "end", S.t end
    if not S.melon then
        S.gaveUp, S.tries, S.melonReq = false, 0, nil
        S.adoptDone, S.adoptT = true, S.t
        S.why = "reset: asking the game for a new melon"
    else
        S.why = "reset: laser off"
    end
end
