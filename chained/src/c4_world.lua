
---------------------------------------------------------------------
-- 8. LIVINGS: whatever the game's Living trigger sees, grouped by body (never the wraith itself)
---------------------------------------------------------------------
local TRIGS = { { pin = "living_trigger", size = "TRIG_LIVING" } }
local function trigStep()
    local L = S.life
    if S.t < L.trigT then return end
    L.trigT = S.t + 0.5
    local ux, uy = S.A.x, S.A.y
    for i = 1, seqLen(TRIGS) do
        local id = devId(TRIGS[i].pin)
        if id then
            if not L.trigSet[id] and mechanic and mechanic.setValue then
                L.trigSet[id] = true
                local sz = CONFIG[TRIGS[i].size]
                pcall(mechanic.setValue, id, "sizeX", sz[1]); pcall(mechanic.setValue, id, "sizeY", sz[2])
                pcall(mechanic.setValue, id, "hide", 1)
                if mechanic.setActivation then pcall(mechanic.setActivation, id, true) end
                BUD.n = BUD.n + 4
            end
            if fin(ux) and fin(uy) then call(ent(id), "setPosition", ux, uy) end
        end
    end
end
local function trigArray(name)
    if type(inputs) ~= "table" or type(inputs.array_entity) ~= "table" then return nil end
    local a = inputs.array_entity[name]
    if type(a) ~= "table" then return nil end
    return a
end
local function isDeviceId(id)
    local pins = { "living_trigger", "probe" }
    for i = 1, seqLen(CONFIG.SYNTH_INPUTS) do pins[seqLen(pins) + 1] = CONFIG.SYNTH_INPUTS[i] end
    for _, pin in ipairs(pins) do
        if devId(pin) == id then return true end
    end
    return false
end
local function enemyStep()
    local L = S.life
    if S.t < L.scanT then return end
    L.scanT = S.t + CONFIG.SCAN_EVERY
    local a = trigArray("living")
    local seen = {}
    local n = 0
    if a then
        for i = 1, min(seqLen(a), CONFIG.TRIG_LIST_MAX) do
            local id = idOf(a[i])
            if id and not S.own[id] then
                local rid = rootIdOf(id)
                if rid and not S.own[rid] and not seen[rid] then
                    seen[rid] = true
                    local R = L.roots[rid]
                    if not R then
                        if n >= CONFIG.MAX_ROOTS then break end
                        local e = ent(rid)
                        if not containsAny(lowName(e), CONFIG.NOT_LIVING_KEYWORDS) then
                            local _, parts = collectParts(e, CONFIG.MAX_PARTS)
                            R = { rid = rid, parts = parts, core = parts[2] or parts[1], refT = S.t }
                            L.roots[rid] = R
                        end
                    elseif S.t - R.refT > 4 then
                        local _, parts = collectParts(ent(rid), CONFIG.MAX_PARTS)
                        R.parts, R.core, R.refT = parts, parts[2] or parts[1], S.t
                    end
                    if R then n = n + 1 end
                end
            end
        end
    end
    for rid in pairs(L.roots) do if not seen[rid] then L.roots[rid] = nil end end
    L.n = n
    -- the nearest one (and how many are close)
    local ux, uy = S.A.x, S.A.y
    L.near, L.nearD, L.close = nil, nil, 0
    if fin(ux) and fin(uy) then
        for _, R in pairs(L.roots) do
            local x, y = getPos(R.core)
            if x then
                R.x, R.y = x, y
                local d = sqrt((x - ux) ^ 2 + (y - uy) ^ 2)
                R.d = d
                local hp = call(R.core, "getHealth")
                R.dead = fin(hp) and hp <= 0
                if d < 3 and not R.dead then L.close = L.close + 1 end
                if not R.dead and (not L.nearD or d < L.nearD) then L.near, L.nearD = R, d end
            end
        end
    end
end
-- an enemy part's position, asked from the game at most once per tick (the knives and fists share it)
local PC, nPC = {}, 0
local function partPos(p)
    local c = PC[p._id]
    if c and c[1] == S.frame then return c[2], c[3] end
    local x, y = getPos(p)
    if not x then return nil end
    if not c then
        if nPC > 600 then PC, nPC = {}, 0 end
        c = {}; PC[p._id] = c; nPC = nPC + 1
    end
    c[1], c[2], c[3] = S.frame, x, y
    return x, y
end
-- parts of enemies inside a box (centre cx, cy; half sizes hw, hh), nearest first, at most `cap`
local HITS = {}
local function partsIn(cx, cy, hw, hh, cap)
    local n = 0
    for _, R in pairs(S.life.roots) do
        local rx, ry = R.x, R.y
        if rx and abs(rx - cx) < hw + 2.5 and abs(ry - cy) < hh + 2.5 then
            for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do
                local p = R.parts[i]
                local x, y = partPos(p)
                if x and abs(x - cx) <= hw and abs(y - cy) <= hh then
                    n = n + 1
                    local h = HITS[n]
                    if not h then h = {}; HITS[n] = h end
                    h.p, h.R, h.x, h.y, h.d = p, R, x, y, abs(x - cx) + abs(y - cy)
                    if n >= cap then break end
                end
            end
        end
        if n >= cap then break end
    end
    for i = n + 1, seqLen(HITS) do HITS[i] = nil end
    safeSort(HITS, "d")
    return HITS, n
end

---------------------------------------------------------------------
-- 9. DAMAGE AND KNOCK-BACK
---------------------------------------------------------------------
local function hurt(p, dmg)
    local h = call(p, "getHealth")
    if fin(h) then BUD.n = BUD.n + 1; pcall(p.setHealth, p, max(0, h - dmg)) end
    S.hits = S.hits + 1
end
local function push(p, vx, vy)
    local ox, oy = getVel(p)
    setVel(p, ox * 0.3 + vx, oy * 0.3 + vy)
end
local function pushBody(R, vx, vy)
    for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do push(R.parts[i], vx, vy) end
end

