
---------------------------------------------------------------------
-- 8. LIVINGS: whatever the game's Living trigger sees, grouped by body (never Verity itself)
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
    local pins = { "living_trigger", "all_trigger", "probe" }
    for i = 1, seqLen(CONFIG.SYNTH_INPUTS) do pins[seqLen(pins) + 1] = CONFIG.SYNTH_INPUTS[i] end
    for _, pin in ipairs(pins) do
        if devId(pin) == id then return true end
    end
    return false
end
-- a body is alive if at least LIVING_MIN_PARTS of its parts are named like body parts (head, body,
-- arm, leg, hand, foot ...): that is how a melon or any other living is built in the game
function K.looksAlive(parts)
    local np = seqLen(parts)
    if np < 3 then return false end
    local hits, seenW = 0, {}
    for i = 1, min(np, CONFIG.MAX_PARTS) do
        local nm = string.gsub(lowName(parts[i]), "[^%a]", "")
        for j = 1, seqLen(CONFIG.BODY_WORDS) do
            local w = CONFIG.BODY_WORDS[j]
            if not seenW[w] and string.find(nm, w, 1, true) then seenW[w] = true; hits = hits + 1 end
        end
    end
    return hits >= CONFIG.LIVING_MIN_PARTS
end
local function enemyStep()
    local L = S.life
    if S.t < L.scanT then return end
    L.scanT = S.t + CONFIG.SCAN_EVERY
    local seen = {}
    local n, read, newChecks = 0, 0, 0
    L.cls = L.cls or {}
    L.fromLiving, L.fromAll = 0, 0
    -- two lists: the game's Living trigger (everything in it is alive), then the plain trigger that lists
    -- everything near it (the backup: a body counts there only if its parts are named like a living's)
    for k = 1, 2 do
        local a = trigArray((k == 1) and "living" or "inside")
        if a then
            for i = 1, seqLen(a) do
                if read >= CONFIG.TRIG_LIST_MAX or n >= CONFIG.MAX_ROOTS then break end
                read = read + 1
                local id = idOf(a[i])
                if id and not S.own[id] then
                    local rid = rootIdOf(id)
                    if rid and not S.own[rid] and not seen[rid] then
                        seen[rid] = true
                        local R = L.roots[rid]
                        if not R then
                            local e = ent(rid)
                            local ok = not containsAny(lowName(e), CONFIG.NOT_LIVING_KEYWORDS)
                            local parts
                            if ok and k == 2 then
                                -- the backup list: is it alive? (asked once per body, again after 5 s if not)
                                local c = L.cls[rid]
                                if c and (c == true or S.t < c) then ok = (c == true)
                                elseif newChecks < CONFIG.CLASSIFY_PER_SCAN then
                                    newChecks = newChecks + 1
                                    local _
                                    _, parts = collectParts(e, CONFIG.MAX_PARTS)
                                    ok = K.looksAlive(parts)
                                    L.cls[rid] = ok or (S.t + 5)
                                else ok = false end
                            end
                            if ok then
                                if not parts then local _; _, parts = collectParts(e, CONFIG.MAX_PARTS) end
                                R = { rid = rid, parts = parts, core = parts[2] or parts[1], refT = S.t }
                                L.roots[rid] = R
                            end
                        elseif S.t - R.refT > 4 then
                            local _, parts = collectParts(ent(rid), CONFIG.MAX_PARTS)
                            R.parts, R.core, R.refT = parts, parts[2] or parts[1], S.t
                        end
                        if R then
                            n = n + 1; R.seenT = S.t
                            if k == 1 then L.fromLiving = L.fromLiving + 1 else L.fromAll = L.fromAll + 1 end
                        end
                    end
                end
            end
        end
    end
    -- a living the trigger misses for a moment is kept for 2 s (its list can flicker with only one living in it)
    for rid, R in pairs(L.roots) do
        if not seen[rid] and (S.t - (R.seenT or 0) > 2 or not (R.core and isValid(R.core))) then L.roots[rid] = nil end
    end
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
                R.hp = fin(hp) and hp or R.hp
                R.dead = (fin(hp) and hp <= 0) or R.ripped == true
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


---------------------------------------------------------------------
-- 10. EFFECTS: dust at its steps, blood where it is hit or where it tears, camera shake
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
            q.vy = q.vy - (grav or 0) * dt
            q.x, q.y = q.x + q.vx * dt, q.y + q.vy * dt
            if S.A.y and q.y < S.A.y + 0.02 and grav and grav > 0 then q.y, q.vx, q.vy = S.A.y + 0.02, q.vx * 0.3, 0 end
            local k = age / q.life
            local s = 1 + (grow or 0) * k
            local px = CONFIG.TEX_PX[q.c.kind]
            local f = q.flip or 1
            sprScale(q.c, f * q.w * s / (px[1] * TEXEL), q.h * s / (px[2] * TEXEL))
            sprMove(q.c, q.x, q.y, q.a + (q.spin or 0) * age)
            local al = fade and (1 - k * k) or 1
            if q.col then sprColor(q.c, q.col[1], q.col[2], q.col[3], al) else sprAlpha(q.c, al) end
            sprShow(q.c)
            i = i + 1
        end
    end
end
local DUST_COL = { 0.55, 0.52, 0.5 }
function K.stepFx(x, y, run)
    local n = (run > 0.5) and 2 or 1
    for _ = 1, n do
        fx(S.dust, "dust", x + rand(-0.15, 0.15), y + 0.05, rand(-20, 20), 0.35 + 0.25 * run, 0.3 + 0.2 * run,
           rand(0.4, 0.7), rand(-1.2, 1.2), rand(0.3, 1.0), { col = DUST_COL })
    end
    if run > 0.5 then playCues(CONFIG.CUE_STEP) end
end
function K.dustAt(x, y, n, size)
    for _ = 1, n do
        fx(S.dust, "dust", x + rand(-0.5, 0.5), y + rand(0, 0.25), rand(-20, 20), 0.7 * (size or 1), 0.58 * (size or 1),
           rand(0.5, 0.9), rand(-2.5, 2.5), rand(0.5, 2.2), { col = DUST_COL })
    end
end
local BLOOD_KINDS = { "blood1", "blood2", "blood3", "blood4" }
function K.bleed(x, y, n, dirx, up)
    if not (fin(x) and fin(y)) then return end
    local V = CONFIG.BLOOD_SPEED
    for _ = 1, n do
        local k0 = math.random(1, 4)
        for j = 0, 3 do
            local k = BLOOD_KINDS[(k0 + j - 1) % 4 + 1]
            if seqLen(S.pool[k]) > 0 then
                local px = CONFIG.TEX_PX[k]
                local w = CONFIG.BLOOD_SIZE * rand(0.6, 1.2)
                local d = dirx or ((math.random() < 0.5) and -1 or 1)
                fx(S.blood, k, x + rand(-0.1, 0.1), y + rand(-0.1, 0.1), rand(0, 360), w, w * px[2] / px[1],
                   CONFIG.BLOOD_LIFE * rand(0.8, 1.3), d * rand(V[1], V[2]), rand(-0.3, 1.5) + (up or 0))
                break
            end
        end
    end
end
-- the camera shakes (only when it is not following something), and is always put back
function K.shake(power, time)
    if not CONFIG.SHAKE_ON or not (camera and camera.getPosition and camera.setPosition) then return end
    if camera.isFollowing then
        local ok, fol = pcall(camera.isFollowing)
        if ok and fol then return end
    end
    if not S.shk then
        local x, y = camPos()
        S.shk = { x = x, y = y }
    end
    S.shk.p, S.shk.until_ = max(power, S.shk.p or 0), S.t + time
end
function K.shakeStep()
    local Q = S.shk
    if not Q then return end
    if S.t >= Q.until_ then
        pcall(camera.setPosition, Q.x, Q.y); S.shk = nil; return
    end
    local p = Q.p * clamp((Q.until_ - S.t) * 4, 0, 1)
    pcall(camera.setPosition, Q.x + rand(-p, p), Q.y + rand(-p, p))
end
function K.effectsStep()
    local dt = S.dt
    fxStep(S.dust, dt, -0.8, 1.3, true)
    fxStep(S.blood, dt, 6, 0.5, true)
    K.shakeStep()
end
