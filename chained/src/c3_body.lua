
---------------------------------------------------------------------
-- 5. ITS BODY: a real melon from the game, wearing your textures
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
local function wraiths()
    if type(shared) ~= "table" then return nil end
    if type(shared.chained_wraiths) ~= "table" then shared.chained_wraiths = {} end
    return shared.chained_wraiths
end
local function setMelonVisible(on)
    local m = S.melon
    if not m or m.shown == on then return end
    m.shown = on
    for i = 1, seqLen(m.parts) do pcall(m.parts[i].setVisible, m.parts[i], on and 1 or 0) end
end
local function bindMelon(e)
    local rootId, parts, set = collectParts(e, CONFIG.MAX_PARTS)
    local core, bm = parts[1], -1
    local byName = {}
    for i = 1, seqLen(parts) do
        local p = parts[i]
        local m = call(p, "getMass")
        if fin(m) and m > bm then core, bm = p, m end
        S.own[p._id] = true
        local h = call(p, "getHealth")
        if fin(h) then S.hpSeen[p._id] = h end
        byName[tostring(call(p, "getName") or "")] = p
    end
    S.own[rootId] = true
    S.melon = { rootId = rootId, parts = parts, set = set, core = byName.UpperBody or core, byName = byName, shown = true }
    S.everBound, S.dead, S.deadT = true, false, nil
    local m = S.melon
    pcall(m.core.freezeRotation, m.core, 1); pcall(m.core.setAngle, m.core, 0)
    if CONFIG.HIDE_MELON then setMelonVisible(false) end
    local x, y = getPos(m.core)
    S.home = x
    S.A.x, S.A.y = x, y
    local W = wraiths()
    if W then W[S.key] = { rid = rootId, t = S.t } end
    log("[Wraith] its body is ready: " .. seqLen(parts) .. " parts" .. (byName.Head and "" or " (no head found!)"))
end
local function spawnArrived(first)
    if S.spawnPending <= 0 or not first then return end
    S.spawnPending = S.spawnPending - 1
    if S.melon then
        local r = ent(rootIdOf(first._id))          -- a late second melon: remove it
        pcall(r.delete, r)
        return
    end
    bindMelon(first)
end
-- the melon is there, or is being made; returns true once it can be used
local function ensureMelon()
    local m = S.melon
    if m then
        if S.t < (S.melonOkT or -1) then return true end
        local alive = false
        for i = 1, seqLen(m.parts) do if isValid(m.parts[i]) then alive = true; break end end
        if alive then
            S.melonOkT = S.t + 0.5
            local W = wraiths()
            if W then W[S.key] = { rid = m.rootId, t = S.t, dead = S.dead } end
            return true
        end
        log("[Wraith] its body is gone")
        S.melon = nil
        for i = 1, seqLen(S.allCar) do sprHide(S.allCar[i]) end
        return false
    end
    if S.everBound then return false end           -- destroyed: it stays destroyed (spawn the save again)
    -- the game restarted this chip (after an overload): take back the body it was using
    local W = wraiths()
    if W then
        S.bootT = S.bootT or S.t
        local waiting = false
        for k, v in pairs(W) do
            if k ~= S.key and type(v) == "table" and fin(v.t) and v.rid then
                local e = ent(v.rid)
                if not isValid(e) then W[k] = nil
                elseif abs(S.t - v.t) > 2.5 then
                    W[k] = nil
                    bindMelon(e)
                    if v.dead then S.dead, S.deadT = true, S.t - 99 end
                    log("[Wraith] restarted: took back its body")
                    return true
                else waiting = true end
            end
        end
        if waiting and S.t - S.bootT < 4 then return false end
    end
    if spawn and spawn.create and S.spawnTries < CONFIG.SPAWN_TRIES and S.t - S.spawnAt >= CONFIG.SPAWN_RETRY then
        S.spawnTries, S.spawnAt = S.spawnTries + 1, S.t
        local x, y = camPos()
        local ok = pcall(spawn.create, CONFIG.MELON_ALIAS, x + CONFIG.SPAWN_OFFSET[1], y + CONFIG.SPAWN_OFFSET[2])
        if ok then S.spawnPending = S.spawnPending + 1 else log("[Wraith] spawn.create failed") end
    end
    return false
end

---------------------------------------------------------------------
-- 6. THE FLOOR: a small hidden block slides along the floor under the wraith, so it knows how high to float
---------------------------------------------------------------------
local function probeStep()
    local P = S.probe
    local ax, ay = S.A.x, S.A.y
    if not (fin(ax) and fin(ay)) then return end
    if not P then
        local id = devId(CONFIG.PROBE_INPUT)
        local e = id and ent(id)
        if not (e and isValid(e)) then return end
        S.own[e._id] = true
        local sx, sy = call(e, "getScale")
        local w, h = call(e, "getSize")
        if fin(sx) and fin(sy) and fin(w) and w > 0.01 and fin(h) and h > 0.01 then
            setScale(e, sx * CONFIG.PROBE_SIZE[1] / w, sy * CONFIG.PROBE_SIZE[2] / h)
        end
        pcall(e.setVisible, e, 0); pcall(e.setColor, e, 1, 1, 1, 0); pcall(e.setDraggable, e, 0)
        if e.freezeRotation then pcall(e.freezeRotation, e, 1) end
        P = { e = e, h = CONFIG.PROBE_SIZE[2], still = 0 }
        S.probe = P
        P.wake = function()
            pcall(e.freeze, e, 0); pcall(e.setGravityScale, e, 1); pcall(e.setCollisionEnabled, e, 1)
            pcall(e.setPosition, e, S.A.x, S.A.y - 0.2); pcall(e.setVelocity, e, 0, 0); pcall(e.setAngle, e, 0)
            BUD.n = BUD.n + 6
            P.wakeT, P.still = S.t, 0
        end
        P.wake()
        log("[Wraith] the floor finder is ready")
    end
    if not isValid(P.e) then S.probe = nil; return end
    local x, y = getPos(P.e)
    if not (fin(x) and fin(y)) or abs(x - ax) > 12 or y < ay - 40 or y > ay + 3 then P.wake(); return end
    local vx, vy = getVel(P.e)
    if abs(vy) < 0.3 and P.lastY and abs(y - P.lastY) < 0.01 and S.t - P.wakeT > 0.5 then P.still = P.still + 1
    else P.still = 0 end
    P.lastY = y
    if P.still >= 3 then
        local f = y - P.h / 2
        if not S.floor or abs(f - S.floor) > 0.03 then S.floor = f end
    end
    local want = clamp((ax - x) * 4, -25, 25)
    if abs(want - vx) > 0.3 then setVel(P.e, want, vy) end
end

---------------------------------------------------------------------
-- 7. DRAWING YOUR TEXTURES: each one rides on its own body part, so a torn-off part keeps its texture
---------------------------------------------------------------------
local D2R = pi / 180
-- draws carrier c so that texture pixel (pinX, pinY) sits on (x, y), turned a degrees, k times its size
local function drawPinned(c, x, y, a, pinX, pinY, k, r, g, b, al)
    local sz = CONFIG.TEX_PX[c.kind]
    local W, H = sz[1] * CONFIG.PX * k, sz[2] * CONFIG.PX * k
    local f = S.face
    local pu = (pinX - sz[1] / 2) * CONFIG.PX * k * f
    local pv = (sz[2] / 2 - pinY) * CONFIG.PX * k
    local ca, sa = cos(a * D2R), sin(a * D2R)
    local cx = x - (pu * ca - pv * sa)
    local cy = y - (pu * sa + pv * ca)
    sprScale(c, f * W / (sz[1] * TEXEL), H / (sz[2] * TEXEL))
    sprMove(c, cx, cy, a)
    sprColor(c, r, g, b, al)
    sprShow(c)
end
-- the colour of the wraith now: a red flash when hurt, grey once dead
local function tint()
    if S.dead then
        local k = clamp((S.t - (S.deadT or S.t)) / CONFIG.DEATH_FADE, 0, 1)
        return 1 - 0.45 * k, 1 - 0.45 * k, 1 - 0.4 * k, 1
    end
    local h = clamp(1 - (S.t - S.hurtT) / CONFIG.HURT_FLASH, 0, 1)
    return 1, 1 - 0.6 * h, 1 - 0.6 * h, 1
end
local function drawBody()
    local m = S.melon
    if not m then return end
    local r, g, b, al = tint()
    for i = 1, seqLen(CONFIG.SKIN) do
        local d = CONFIG.SKIN[i]
        local c = S.skin and S.skin[d.kind]
        if c then
            local p = m.byName[d.part]
            local x, y
            if p then x, y = getPos(p) end
            if x then
                local a = CONFIG.SKIN_TURN and getAngle(p) or 0
                if a > 180 then a = a - 360 end
                drawPinned(c, x, y, a, d.pin[1], d.pin[2], 1, r, g, b, al)
            else
                sprHide(c)              -- that part is gone
            end
        end
    end
end
