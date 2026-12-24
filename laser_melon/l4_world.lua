
---------------------------------------------------------------------
-- 7. ENEMIES: whatever the game's Living trigger sees, grouped by body (never the dragon itself)
---------------------------------------------------------------------
local TRIGS = { { pin = "living_trigger", size = "TRIG_LIVING" }, { pin = "all_trigger", size = "TRIG_ALL" } }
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
    local pins = { "pad", "living_trigger", "all_trigger", "pad" }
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
-- 8. DAMAGE AND KNOCK-BACK (knock-backs dealt in stopped time all land when time starts again)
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

---------------------------------------------------------------------
-- 9. EFFECTS: fist after-images, dust, sparks, blood, rings (sprite carriers from the save)
---------------------------------------------------------------------
local function fx(list, kind, x, y, a, w, h, life, vx, vy, extra)
    if over() then return nil end
    local c = take(kind)
    if not c then return nil end
    local q = { c = c, x = x, y = y, a = a or 0, w = w, h = h, t0 = S.t, life = life, vx = vx or 0, vy = vy or 0 }
    if extra then for k, v in pairs(extra) do q[k] = v end end
    list[seqLen(list) + 1] = q
    sprDraw(c, x, y, q.a, w, h, 1)
    return q
end
local function fxStep(list, dt, grav, grow, fade)
    local i = 1
    while i <= seqLen(list) do
        local q = list[i]
        local age = S.t - q.t0
        if age >= q.life or not isValid(q.c.e) then
            give(q.c); list[i] = list[seqLen(list)]; list[seqLen(list)] = nil
        else
            do
                q.vy = q.vy - (grav or 0) * dt
                q.x, q.y = q.x + q.vx * dt, q.y + q.vy * dt
                if q.floor and q.y < q.floor then q.y, q.vx, q.vy = q.floor, 0, 0 end
            end
            local k = age / q.life
            local s = 1 + (grow or 0) * k
            local al = fade and (1 - k) or 1
            if CONFIG.FX_HALF and (i + S.frame) % 2 == 1 then
                -- this one is drawn next frame
            elseif q.col then
                local C = q.col
                local px = CONFIG.TEX_PX[q.c.kind]
                sprScale(q.c, q.w * s / (px[1] * TEXEL), q.h * s / (px[2] * TEXEL))
                sprMove(q.c, q.x, q.y, q.a + (q.spin or 0) * age)
                sprColor(q.c, C[1], C[2], C[3], al * (q.al or 1))
                sprShow(q.c)
            else
                sprDraw(q.c, q.x, q.y, q.a, q.w * s, q.h * (q.flat and (1 - 0.6 * k) or s), al)
            end
            i = i + 1
        end
    end
end
local function dustAt(x, y, n)
    for _ = 1, n do
        fx(S.dust, "dust", x + rand(-0.4, 0.4), y + rand(0, 0.3), rand(-20, 20), 0.7, 0.58, rand(0.5, 0.9),
           rand(-2.5, 2.5), rand(0.5, 2.2))
    end
end
local function sparkAt(x, y, size)
    fx(S.sparks, "spark", x, y, rand(0, 90), size, size, 0.16)
end
local BLOOD_KINDS = { "blood1", "blood2", "blood3", "blood4" }
-- a splash of blood: one of your three sprites, at a random size and angle, thrown away from the hit
local function bleed(x, y, n, dir)
    if not CONFIG.BLOOD_ON then return end
    local V = CONFIG.BLOOD_SPEED
    for _ = 1, n do
        local nk = seqLen(BLOOD_KINDS)
        local k0 = math.random(1, nk)
        for j = 0, nk - 1 do                          -- that picture's splashes all in use: take another one
            local k = BLOOD_KINDS[(k0 + j - 1) % nk + 1]
            if seqLen(S.pool[k]) > 0 then
                local px = CONFIG.TEX_PX[k]
                local w = CONFIG.BLOOD_SIZE * rand(0.7, 1.2)
                fx(S.blood, k, x + rand(-0.1, 0.1), y + rand(-0.1, 0.1), rand(0, 360), w, w * px[2] / px[1],
                   CONFIG.BLOOD_LIFE * rand(0.8, 1.2), dir * rand(V[1], V[2]), rand(-0.4, 1.2), { stops = true })
                break
            end
        end
    end
end
local function ringAt(x, y, life, size, col)
    return fx(S.rings, "ring", x, y, 0, 0.3, 0.3, life, 0, 0, { grow0 = size, col = col })
end
-- a soft glowing dot (purple motes, pink flashes, gold sparkles)
local function orbAt(x, y, size, life, col, vx, vy)
    return fx(S.orbs, "orb", x, y, 0, size, size, life, vx or 0, vy or 0, { col = col })
end
local function motesAt(x, y, n, col, spread, speed)
    for _ = 1, n do
        local a = rand(0, 2 * pi)
        local r = rand(0.1, spread or 0.8)
        orbAt(x + cos(a) * r, y + sin(a) * r * 1.4, rand(0.08, 0.2), rand(0.35, 0.7), col,
              cos(a) * rand(0.2, speed or 1.5), sin(a) * rand(0.2, speed or 1.5))
    end
end
local function flashAt(x, y, size, col)
    fx(S.sparks, "spark", x, y, rand(0, 90), size, size, 0.2, 0, 0, { col = col or CONFIG.BOLT_COL })
end
-- a broken-off cube (what is left when something crumbles away)
local function shardsAt(x, y, n, col, size)
    for _ = 1, n do
        local s0 = rand(0.07, 0.16) * (size or 1)
        fx(S.shards, "shard", x + rand(-0.3, 0.3) * (size or 1), y + rand(-0.3, 0.3) * (size or 1), rand(0, 90), s0, s0,
           rand(0.6, 1.1), rand(-3, 3), rand(0.5, 4), { col = col, spin = rand(-400, 400) })
    end
end
local function ringStep()
    local i = 1
    while i <= seqLen(S.rings) do
        local q = S.rings[i]
        local k = (S.t - q.t0) / q.life
        if k >= 1 or not isValid(q.c.e) then give(q.c); S.rings[i] = S.rings[seqLen(S.rings)]; S.rings[seqLen(S.rings)] = nil
        else
            local s = 0.3 + q.grow0 * (1 - (1 - k) ^ 2)
            if q.col then
                local px = CONFIG.TEX_PX.ring
                sprScale(q.c, s / (px[1] * TEXEL), s / (px[2] * TEXEL)); sprMove(q.c, q.x, q.y, 0)
                sprColor(q.c, q.col[1], q.col[2], q.col[3], 1 - k * k); sprShow(q.c)
            else
                sprDraw(q.c, q.x, q.y, 0, s, s, 1 - k * k)
            end
            i = i + 1
        end
    end
end
local function effectsStep()
    local dt = S.dt
    fxStep(S.smokes, dt, -0.6, 1.6, true)
    fxStep(S.motes, dt, 0, -0.5, true)
    fxStep(S.bursts, dt, 0, 3.0, true)
    fxStep(S.dust, dt, -1.0, 1.4, true)
    fxStep(S.sparks, dt, 0, 1.2, true)
    fxStep(S.blood, dt, 3, CONFIG.BLOOD_GROW, true)
    fxStep(S.orbs, dt, 0, -0.3, true)
    fxStep(S.shards, dt, 9, 0, true)
    fxStep(S.glows, dt, 0, 0.8, true)
    fxStep(S.scorches, dt, 0, 0, true)
    ringStep()
end
