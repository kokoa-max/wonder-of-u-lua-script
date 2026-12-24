---------------------------------------------------------------------
-- 7. WHAT IS AROUND IT: livings and things, each grouped by body. Never the horse's own pieces, devices, the
--    ground, or the hidden pictures of other chips.
--    Livings come from the game's Living trigger and, when that shows nobody, from a look over the whole map;
--    a living once found is followed for as long as it exists. Things come from a plain trigger near the horse.
---------------------------------------------------------------------
-- a part's name in small letters only ("LowerLegF (1)" -> "lowerlegf"), asked once per part
local NAMES, nNAMES = {}, 0
function K.nameOf(p)
    local n = NAMES[p._id]
    if n then return n end
    n = string.gsub(lowName(p), "[^%a]", "")
    if nNAMES > 1500 then NAMES, nNAMES = {}, 0 end
    NAMES[p._id] = n; nNAMES = nNAMES + 1
    return n
end
function K.partNamed(R, word)
    R.byw = R.byw or {}
    local c = R.byw[word]
    if c ~= nil then return c or nil end
    local found = false
    for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do
        local p = R.parts[i]
        if string.find(K.nameOf(p), word, 1, true) then found = p; break end
    end
    R.byw[word] = found
    return found or nil
end
local function isRider(rid) return S.rider ~= nil and S.rider.rid == rid end
function K.trunk(R)
    return K.partNamed(R, "upperbody") or K.partNamed(R, "middlebody") or K.partNamed(R, "torso") or K.partNamed(R, "body") or R.core
end
function K.headOf(R) return K.partNamed(R, "head") or R.core end
do
    local TRIGS = { { pin = "living_trigger", size = "TRIG_LIVING" }, { pin = "all_trigger", size = "TRIG_ALL" } }
    -- the triggers go with the horse: one of the two every other tick, always a few centimetres back or forth, also while
    -- it stands still (such a trigger notices who has come in as it is moved)
    function K.trigStep()
        local L = S.life
        if S.frame % 2 ~= 0 then return end
        local T = TRIGS[floor(S.frame / 2) % 2 + 1]
        local id = devId(T.pin)
        if not id then return end
        if not L.trigSet[id] and mechanic and mechanic.setValue then
            L.trigSet[id] = true
            local sz = CONFIG[T.size]
            pcall(mechanic.setValue, id, "sizeX", sz[1]); pcall(mechanic.setValue, id, "sizeY", sz[2])
            pcall(mechanic.setValue, id, "hide", 1)
            if mechanic.setActivation then pcall(mechanic.setActivation, id, true) end
            BUD.n = BUD.n + 4
        end
        local ux, uy = S.A.x, S.A.y
        if fin(ux) and fin(uy) then
            local w = (floor(S.frame / 4) % 2 == 0) and CONFIG.TRIG_WIGGLE or -CONFIG.TRIG_WIGGLE
            call(ent(id), "setPosition", ux + w, uy + 1)
        end
    end
    local function trigArray(name)
        if type(inputs) ~= "table" or type(inputs.array_entity) ~= "table" then return nil end
        local a = inputs.array_entity[name]
        if type(a) ~= "table" then return nil end
        return a
    end
    local DEVPINS = nil
    local function isDeviceId(id)
        if not DEVPINS then
            DEVPINS = { "living_trigger", "all_trigger", CONFIG.WALKER_INPUT, CONFIG.HULL_INPUT, CONFIG.HULL_SENSOR, CONFIG.PAD_INPUT, CONFIG.SPARE_INPUT, CONFIG.CHIP_INPUT }
            for i = 1, seqLen(CONFIG.SYNTH_INPUTS) do DEVPINS[seqLen(DEVPINS) + 1] = CONFIG.SYNTH_INPUTS[i] end
        end
        for i = 1, seqLen(DEVPINS) do
            if devId(DEVPINS[i]) == id then return true end
        end
        return false
    end
    K.isDeviceId = isDeviceId
    -- hidden pictures that belong to another chip are never touched
    local function claimed(id)
        for k, v in pairs(shared) do
            if type(v) == "table" and type(k) == "string" and string.find(k, "_claims", 1, true) then
                if v[id] ~= nil then return true end
            end
        end
        return false
    end
    function K.otherChips(id)
        if type(shared) ~= "table" then return false end
        local ok, yes = pcall(claimed, id)
        return ok and yes
    end
    -- a body is alive if at least LIVING_MIN_PARTS of its parts are named like body parts (head, body,
    -- arm, leg, hand, foot ...): that is how a melon or any other living is built in the game
    function K.looksAlive(parts)
        local np = seqLen(parts)
        if np < 3 then return false end
        local hits, seenW = 0, {}
        for i = 1, min(np, CONFIG.MAX_PARTS) do
            local nm = K.nameOf(parts[i])
            for j = 1, seqLen(CONFIG.BODY_WORDS) do
                local w = CONFIG.BODY_WORDS[j]
                if not seenW[w] and string.find(nm, w, 1, true) then seenW[w] = true; hits = hits + 1 end
            end
        end
        return hits >= CONFIG.LIVING_MIN_PARTS
    end
    -- what is this body? "living", "obj" (a thing it can knock away), "never", or a time to ask again
    function K.classify(rid, fromLiving)
        local e = ent(rid)
        if not e then return S.t + 5 end
        if isDeviceId(rid) or K.otherChips(rid) then return "never" end
        local nm = lowName(e)
        local _, parts = collectParts(e, CONFIG.MAX_PARTS)
        for i = 1, seqLen(parts) do
            if S.own[parts[i]._id] then return "never" end
        end
        if fromLiving then
            if containsAny(nm, CONFIG.NOT_LIVING_KEYWORDS) then return "never" end
            return "living", parts
        end
        if K.looksAlive(parts) and not containsAny(nm, CONFIG.NOT_LIVING_KEYWORDS) then return "living", parts end
        if containsAny(nm, CONFIG.NEVER_TOUCH) then return "never" end
        -- things too big to be a thing (the ground, a wall, a building) are never touched
        local w, h = call(e, "getSize")
        if fin(w) and fin(h) and max(w, h) > CONFIG.OBJ_MAX_SIZE then return "never" end
        return "obj", parts, (fin(w) and fin(h)) and max(0.15, max(w, h) * 0.5) or 0.4
    end
    -- a living is taken into the list. When the list is full, the one that matters least makes room: surely dead,
    -- a loose piece of a body, or far away.
    local function addLiving(rid, parts, way)
        local L = S.life
        local piece = seqLen(parts) < CONFIG.WHOLE_PARTS
        if L.n >= CONFIG.MAX_ROOTS then
            local x = getPos(parts[2] or parts[1])
            local c0 = (x and S.A.x and abs(x - S.A.x) or 99) + (piece and 50 or 0)
            local worst, wc = nil, c0
            for id, R in pairs(L.roots) do
                local c = (R.d or 0) + (R.dead and 100 or 0) + (R.piece and 50 or 0)
                if c > wc then worst, wc = id, c end
            end
            -- (one that finds no room is not looked at again for a while; what was known of its health is kept)
            if not worst then L.wait[rid] = S.t + 1.5; return end
            local W = L.roots[worst]
            if W.hpH or W.hpT then L.vit[worst] = { W.hpH, W.hpT, W.deadH, W.deadT, W.dead } end
            L.wait[worst] = S.t + 1.5
            L.roots[worst] = nil; L.n = L.n - 1
        end
        local R = { rid = rid, parts = parts, core = parts[2] or parts[1], refT = S.t, seenT = S.t, okT = 0, living = true, piece = piece }
        R.core = K.trunk(R) or R.core
        local V = L.vit[rid]
        if V then R.hpH, R.hpT, R.deadH, R.deadT, R.dead = V[1], V[2], V[3], V[4], V[5]; L.vit[rid] = nil end
        L.roots[rid] = R; L.n = L.n + 1
        if not L.told or S.t - L.told > 20 then
            L.told = S.t
            log("[Horse] it senses a living (" .. way .. "); it knows of " .. L.n .. " now")
        end
    end
    function K.addLiving(rid, parts, way)
        if not (rid and parts) then return nil end
        if not S.life.roots[rid] then addLiving(rid, parts, way); if S.life.cls then S.life.cls[rid] = "living" end end
        return S.life.roots[rid]
    end
    -- THE WHOLE MAP, looked through a few things a tick: now and then while it knows of no living, and at once when MOUNT
    -- found nobody. Any whole body built like a living is taken into the list.
    local function mapStep()
        local L = S.life
        local M = L.map
        if not M then
            if S.t < (L.mapMin or 1) or not (L.mapAsk or (L.n == 0 and S.t >= (L.mapT or 0))) or over() then return end
            L.mapAsk = nil
            L.mapMin, L.mapT = S.t + 0.5, S.t + CONFIG.MAP_EVERY
            BUD.n = BUD.n + 1
            local ok, l = false, nil
            if entity and entity.findAll then ok, l = pcall(entity.findAll) end
            if (not ok or type(l) ~= "table") and entity and entity.all_id then ok, l = pcall(entity.all_id) end
            if not ok or type(l) ~= "table" then L.mapMin = S.t + 60; return end
            L.map = { list = l, i = 0 }
            L.mapNo = L.mapNo or {}
            return
        end
        local asked, looked = 0, 0
        while looked < 60 and asked < 8 and not over() do
            local v = M.list[M.i + 1]
            if v == nil then L.map = nil; return end
            M.i = M.i + 1; looked = looked + 1
            local id = idOf(v)
            if id and id ~= 0 and not S.own[id] then
                if ROOT[id] == nil then asked = asked + 1 end
                local rid = rootIdOf(id)
                if rid and not S.own[rid] and not L.roots[rid] and not L.objs[rid] and L.cls[rid] ~= "never" and S.t >= (L.mapNo[rid] or 0) then
                    asked = asked + 8                       -- a look at a body is a dozen calls or two: one a tick
                    local _, parts = collectParts(ent(rid), CONFIG.MAX_PARTS)
                    local c = nil
                    if seqLen(parts) >= CONFIG.WHOLE_PARTS then
                        c, parts = K.classify(rid, false)
                        if c == "living" then L.cls[rid] = c; addLiving(rid, parts, "looked for on the whole map") end
                    end
                    if c ~= "living" then L.mapNo[rid] = S.t + 30 end
                end
            end
        end
    end
    -- NEW BODIES are looked at one a tick (each look is about two dozen calls), livings first; so are the body parts of the
    -- known ones, every 8 seconds
    local TODO = {}
    local function askFor(rid, fromLiving, again)
        local n = seqLen(TODO)
        for i = 1, n do
            if TODO[i].rid == rid then TODO[i].living = TODO[i].living or fromLiving; return end
        end
        if n < 32 then TODO[n + 1] = { rid = rid, living = fromLiving, again = again } end
    end
    local function learnStep()
        local n = seqLen(TODO)
        if n == 0 or (S.act and S.frame % 3 ~= 0) then return end
        local at = 1
        for i = 1, n do if TODO[i].living and not TODO[i].again then at = i; break end end
        local J = TODO[at]
        removeAt(TODO, at)
        local L = S.life
        local rid, R = J.rid, L.roots[J.rid]
        if J.again then
            if not R or R.gone or isRider(rid) then return end
            local _, parts = collectParts(ent(rid), CONFIG.MAX_PARTS)
            R.parts, R.refT, R.byw = parts, S.t, nil
            R.core = parts[2] or parts[1]
            R.core = K.trunk(R) or R.core
            return
        end
        if R or L.objs[rid] and not J.living then return end
        local c, parts, size = L.cls[rid], nil, nil
        if c == "living" then local _; _, parts = collectParts(ent(rid), CONFIG.MAX_PARTS)
        else
            if c == nil then L.ncls = (L.ncls or 0) + 1 end
            c, parts, size = K.classify(rid, J.living); L.cls[rid] = c
        end
        if c == "living" and parts then
            L.objs[rid] = nil
            addLiving(rid, parts, J.living and "the living trigger" or "the trigger near it")
        elseif c == "obj" and parts and (L.nObj or 0) < CONFIG.MAX_OBJS then
            L.objs[rid] = { rid = rid, parts = parts, core = parts[1], refT = S.t, seenT = S.t, r = size or 0.4, obj = true }
            L.nObj = (L.nObj or 0) + 1
        end
    end
    function K.scanStep()
        local L = S.life
        L.cls, L.seen = L.cls or {}, L.seen or {}
        mapStep()
        learnStep()
        if S.t < L.scanT then return end
        L.scanT = S.t + CONFIG.SCAN_EVERY
        -- the memory of what each id turned out to be is forgotten when it grows big (ids come and go)
        if (L.ncls or 0) > 800 then L.cls, L.ncls, L.mapNo, L.wait, L.vit = {}, 0, {}, {}, {} end
        -- "seen this scan" is a number per body (the scan's count), so the table is never made again
        L.scanN = (L.scanN or 0) + 1
        if L.scanN > 100000 then L.seen, L.scanN = {}, 1 end
        local seen, cls, sn = L.seen, L.cls, L.scanN
        local read, asked, nO = 0, 0, 0
        for k = 1, 2 do
            local a = trigArray((k == 1) and "living" or "inside")
            for i = 1, seqLen(a) do
                if read >= CONFIG.TRIG_LIST_MAX then break end
                local id = idOf(a[i])
                -- (whose part an unknown id is: asked for every fifth one, at most 16 a scan. The others are learned with
                -- the body they belong to, or in the next scans)
                if id and id ~= 0 and not S.own[id] and (ROOT[id] ~= nil or asked < 16 and (i + sn) % 5 == 0) then
                    read = read + 1                         -- (its own pictures do not count)
                    if ROOT[id] == nil then asked = asked + 1 end
                    local rid = rootIdOf(id)
                    if rid and not S.own[rid] and seen[rid] ~= sn then
                        seen[rid] = sn
                        local R, O = L.roots[rid], L.objs[rid]
                        if R then
                            R.seenT = S.t
                            if S.t - R.refT > 8 and not isRider(rid) then askFor(rid, k == 1, true) end
                        elseif O and k == 2 then O.seenT = S.t; nO = nO + 1
                        else
                            local c = cls[rid]
                            -- (a body in the living list is a living, whatever it looked like before)
                            if type(c) == "number" and S.t >= c or c == "obj" and (k == 1 or (L.nObj or 0) < CONFIG.MAX_OBJS) then c = nil end
                            if (c == nil or c == "living") and S.t >= (L.wait[rid] or 0) then askFor(rid, k == 1, false) end
                        end
                    end
                end
            end
        end
        -- a living stays in the list for as long as it exists (the trigger's list can flicker, or miss it)
        local n = 0
        for rid, R in pairs(L.roots) do
            local keep = true
            if keep and seen[rid] ~= sn and S.t - R.seenT > 1 and S.t >= R.okT then
                R.okT = S.t + 0.8
                keep = (R.d or 0) < CONFIG.KEEP_FAR and isValid(R.core)
            end
            if keep then n = n + 1 else L.roots[rid] = nil end
        end
        -- a thing the trigger misses for a moment is kept for 2 s
        for rid, O in pairs(L.objs) do
            if seen[rid] ~= sn and S.t - (O.seenT or 0) > 2 then L.objs[rid] = nil end
        end
        L.n, L.nObj = n, nO
        -- one list of everything tracked, refreshed a few at a time every tick (the same table, refilled)
        local list = L.list
        if type(list) ~= "table" then list = {}; L.list = list end
        local nl, old = 0, seqLen(list)
        for _, R in pairs(L.roots) do nl = nl + 1; list[nl] = R end
        for _, O in pairs(L.objs) do nl = nl + 1; list[nl] = O end
        for k = old, nl + 1, -1 do list[k] = nil end
    end
    -- DEAD OR ALIVE: the game can report 0 health for a living that is perfectly well. So 0 only means dead once the
    -- same part has shown more than 0 before. (That is why nothing could ride before: healthy melons read 0 and were
    -- taken for dead. And dead never stops MOUNT: it only prefers the others.)
    local function vital(R)
        local head = R.look % 6 == 1
        local p = head and K.headOf(R) or K.trunk(R)
        if not p or S.gone[p._id] then return end
        local hp = call(p, "getHealth")
        if not fin(hp) then return end
        if head then
            if hp > 0 then R.hpH, R.deadH = hp, false else R.deadH = R.hpH ~= nil end
        elseif hp > 0 then R.hpT, R.deadT = hp, false else R.deadT = R.hpT ~= nil end
        R.dead = R.deadH or R.deadT or false
    end
    -- the same for one living right now, its head and its trunk (before it is chosen to ride)
    function K.vitalNow(R)
        for i = 1, 2 do
            R.look = (i == 1) and 1 or 2
            vital(R)
        end
        return not R.dead
    end
    -- where everything is: one to three bodies asked each tick, in turn, and how far each living is
    function K.trackStep()
        local L = S.life
        local list = L.list
        local n = list and seqLen(list) or 0
        if n > 0 then
            local per = min(n, 1 + floor(n / 8))
            for _ = 1, per do
                L.ti = (L.ti or 0) % n + 1
                local X = list[L.ti]
                if X and not X.gone then
                    local x, y = getPos(X.core)
                    if x then X.x, X.y, X.posT = x, y, S.t
                    elseif S.t - (X.posT or S.t) > 1 then X.gone = true end
                    if X.living then
                        X.look = (X.look or 0) + 1
                        if X.look % 4 == 1 then vital(X) end
                    end
                end
            end
        end
        local ux, uy = S.A.x, S.A.y
        if not (fin(ux) and fin(uy)) then return end
        for _, R in pairs(L.roots) do
            if R.x and not R.gone then R.d = sqrt((R.x - ux) ^ 2 + (R.y - uy - 1) ^ 2) end
        end
        for _, O in pairs(L.objs) do
            if O.x then O.d = sqrt((O.x - ux) ^ 2 + (O.y - uy - 1) ^ 2) end
        end
    end
end
-- a part's position, asked from the game at most once per tick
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
K.partPos = partPos
K.isRider = isRider
-- livings whose body touches a box (centre cx, cy; half sizes hw, hh), nearest first, at most `cap` (never the rider).
-- It asks the game nothing: it uses where each living was at the last look and how big a body is.
local HITS = {}
function K.bodiesIn(cx, cy, hw, hh, cap)
    local n = 0
    for rid, R in pairs(S.life.roots) do
        local rx, ry = R.x, R.y
        if rx and not R.gone and not isRider(rid) and abs(rx - cx) <= hw + 0.35 and abs(ry - cy) <= hh + 0.75 then
            n = n + 1
            local h = HITS[n]
            if not h then h = {}; HITS[n] = h end
            h.R, h.x, h.y, h.d = R, rx, ry, abs(rx - cx) + abs(ry - cy)
            if n >= cap then break end
        end
    end
    for i = n + 1, seqLen(HITS) do HITS[i] = nil end
    safeSort(HITS, "d")
    return HITS, n
end
-- things (not livings) that touch a box, at most `cap`
local OHITS = {}
function K.objsIn(cx, cy, hw, hh, cap)
    local n = 0
    for _, O in pairs(S.life.objs) do
        if O.x and not O.gone and abs(O.x - cx) <= hw + O.r and abs(O.y - cy) <= hh + O.r then
            n = n + 1
            OHITS[n] = O
            if n >= cap then break end
        end
    end
    for i = n + 1, seqLen(OHITS) do OHITS[i] = nil end
    return OHITS, n
end

---------------------------------------------------------------------
-- 8. DAMAGE AND KNOCK-BACK
---------------------------------------------------------------------
local function hurt(p, dmg, light)
    local h = call(p, "getHealth")
    -- (the game can report 0 for a part that is perfectly well: a light knock then leaves its health alone and lets
    -- the fall do its work)
    if fin(h) and (h > 0 or not light) then BUD.n = BUD.n + 1; ecall(p, "setHealth", max(0, h - dmg)) end
    S.hits = S.hits + 1
end
-- a living is hit: its trunk takes the damage, its head half of it
function K.hurtBody(R, dmg, light)
    local tr, hd = K.trunk(R), K.headOf(R)
    if tr then hurt(tr, dmg, light) end
    if hd and hd ~= tr then hurt(hd, dmg * 0.5, light) end
end
-- a living is thrown: its first parts (trunk, head, the tops of the limbs) get the speed and, being tied
-- together, take the rest of the body with them
function K.pushBody(R, vx, vy)
    for i = 1, min(seqLen(R.parts), 8) do setVel(R.parts[i], vx * 1.15, vy * 1.15) end
end
function K.pushObj(O, vx, vy)
    for i = 1, min(seqLen(O.parts), 4) do setVel(O.parts[i], vx, vy) end
end

---------------------------------------------------------------------
-- 9. EFFECTS: dust, sparks, blood, rings: one picture each, taken from a small pool and given back. The game
--    hears about each one every second tick, its size one time and its colour the next, and only while the tick's
--    call budget lasts (the horse and its rider always come first).
---------------------------------------------------------------------
local FXN = 0
local function fx(list, kind, x, y, a, w, h, life, vx, vy, col)
    if over() or not (fin(x) and fin(y)) then return nil end
    local c = take(kind)
    if not c then return nil end
    FXN = FXN + 1
    -- every picture keeps one record and reuses it for each effect it shows
    local q = c.q
    if not q then q = {}; c.q = q end
    q.c, q.x, q.y, q.a, q.w, q.h, q.t0, q.life, q.vx, q.vy, q.n = c, x, y, a or 0, w, h, S.t, life, vx or 0, vy or 0, FXN
    q.col, q.turn, q.grow0 = col, 0, nil
    list[seqLen(list) + 1] = q
    local px = CONFIG.TEX_PX[kind]
    sprScale(c, w / (px[1] * TEXEL), h / (px[2] * TEXEL))
    sprMove(c, x, y, q.a)
    if col then sprColor(c, col[1], col[2], col[3], 1) else sprAlpha(c, 1) end
    sprShow(c)
    return q
end
local function drop(list, i, n)
    local q = list[i]
    give(q.c)
    n = n or seqLen(list)
    list[i] = list[n]; list[n] = nil
end
-- moves a list of effects: grav pulls down (negative: rises), grow = how much bigger by the end; they fade out
local function fxStep(list, dt, grav, grow)
    local i, n = 1, seqLen(list)
    local busy = over()
    while i <= n do
        local q = list[i]
        local age = S.t - q.t0
        if age >= q.life then drop(list, i, n); n = n - 1
        else
            q.vy = q.vy - grav * dt
            q.x, q.y = q.x + q.vx * dt, q.y + q.vy * dt
            if not busy and (q.n + S.frame) % 2 == 0 then
                local k = age / q.life
                sprMove(q.c, q.x, q.y, q.a)
                q.turn = q.turn + 1
                if q.turn % 2 == 1 then
                    local s = 1 + grow * k
                    local px = CONFIG.TEX_PX[q.c.kind]
                    sprScale(q.c, q.w * s / (px[1] * TEXEL), q.h * s / (px[2] * TEXEL))
                elseif q.col then sprColor(q.c, q.col[1], q.col[2], q.col[3], 1 - k)
                else sprAlpha(q.c, 1 - k) end
                busy = over()
            end
            i = i + 1
        end
    end
end
function K.dustAt(x, y, n)
    for _ = 1, n do
        fx(S.dust, "dust", x + rand(-0.4, 0.4), y + rand(0, 0.3), rand(-20, 20), 0.7, 0.58, rand(0.5, 0.9),
           rand(-2.5, 2.5), rand(0.5, 2.2))
    end
end
function K.sparkAt(x, y, size) fx(S.sparks, "spark", x, y, rand(0, 90), size, size, 0.16) end
local BLOOD_KINDS = { "blood1", "blood2", "blood3", "blood4" }
-- a splash of blood: one of the four pictures, at a random size and angle, thrown away from the hit
function K.bleed(x, y, n, dir)
    if not CONFIG.BLOOD_ON then return end
    local V = CONFIG.BLOOD_SPEED
    for _ = 1, n do
        local k0 = math.random(1, 4)
        for j = 0, 3 do                               -- that picture's splashes all in use: take another one
            local k = BLOOD_KINDS[(k0 + j - 1) % 4 + 1]
            if seqLen(S.pool[k]) > 0 then
                local px = CONFIG.TEX_PX[k]
                local w = CONFIG.BLOOD_SIZE * rand(0.7, 1.2)
                fx(S.blood, k, x + rand(-0.1, 0.1), y + rand(-0.1, 0.1), rand(0, 360), w, w * px[2] / px[1],
                   CONFIG.BLOOD_LIFE * rand(0.8, 1.2), dir * rand(V[1], V[2]), rand(-0.4, 1.2))
                break
            end
        end
    end
end
function K.ringAt(x, y, life, size, col)
    local q = fx(S.rings, "ring", x, y, 0, 0.3, 0.3, life, 0, 0, col)
    if q then q.grow0 = size end
end
local function ringStep()
    local i, n = 1, seqLen(S.rings)
    while i <= n do
        local q = S.rings[i]
        local k = (S.t - q.t0) / q.life
        if k >= 1 then drop(S.rings, i, n); n = n - 1
        else
            local s = 0.3 + (q.grow0 or 1) * (1 - (1 - k) ^ 2)
            local px = CONFIG.TEX_PX.ring
            sprScale(q.c, s / (px[1] * TEXEL), s / (px[2] * TEXEL))
            if q.col then sprColor(q.c, q.col[1], q.col[2], q.col[3], 1 - k * k) else sprAlpha(q.c, 1 - k * k) end
            i = i + 1
        end
    end
end
function K.effectsStep()
    local dt = S.dt
    fxStep(S.dust, dt, -1.0, 1.4)
    fxStep(S.sparks, dt, 0, 1.2)
    fxStep(S.blood, dt, 3, CONFIG.BLOOD_GROW)
    ringStep()
end
