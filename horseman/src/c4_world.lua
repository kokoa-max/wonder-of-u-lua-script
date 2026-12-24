---------------------------------------------------------------------
-- 11. WHAT IS AROUND HIM: livings and things, each grouped by body. Never the Horseman's own pieces, devices,
--     the ground, or the hidden sprites of other chips.
--     Livings come from the game's Living trigger and, when that shows nobody, from a look over the whole map;
--     a living once found is followed for as long as it exists. Things come from a plain trigger near him.
---------------------------------------------------------------------
do
    local TRIGS = { { pin = "living_trigger", size = "TRIG_LIVING" }, { pin = "all_trigger", size = "TRIG_ALL" } }
    -- the triggers ride with him: one of the two each tick, always a few centimetres back or forth, also while he
    -- stands still (such a trigger notices who has come in as it is moved)
    function K.trigStep()
        local L = S.life
        local T = TRIGS[S.frame % 2 + 1]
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
            local w = (floor(S.frame / 2) % 2 == 0) and CONFIG.TRIG_WIGGLE or -CONFIG.TRIG_WIGGLE
            call(ent(id), "setPosition", ux + w, uy + (CONFIG[T.size][3] or 1))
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
            DEVPINS = { "living_trigger", "all_trigger", CONFIG.WALKER_INPUT, CONFIG.SPARE_INPUT, CONFIG.CHIP_INPUT, CONFIG.PAD_INPUT, CONFIG.LAMP_INPUT }
            for i = 1, seqLen(CONFIG.SYNTH_INPUTS) do DEVPINS[seqLen(DEVPINS) + 1] = CONFIG.SYNTH_INPUTS[i] end
            for i = 1, seqLen(CONFIG.HITBOX) do
                DEVPINS[seqLen(DEVPINS) + 1] = "hb" .. i
                DEVPINS[seqLen(DEVPINS) + 1] = "cnt" .. i
            end
        end
        for i = 1, seqLen(DEVPINS) do
            if devId(DEVPINS[i]) == id then return true end
        end
        return false
    end
    -- hidden sprites that another chip (Verity, the Roach Emperor ...) has claimed are never touched
    local function claimed(id)
        for k, v in pairs(shared) do
            if type(v) == "table" and type(k) == "string" and k ~= "horseman_claims" and string.find(k, "_claims", 1, true) then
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
            local nm = string.gsub(lowName(parts[i]), "[^%a]", "")
            for j = 1, seqLen(CONFIG.BODY_WORDS) do
                local w = CONFIG.BODY_WORDS[j]
                if not seenW[w] and string.find(nm, w, 1, true) then seenW[w] = true; hits = hits + 1 end
            end
        end
        return hits >= CONFIG.LIVING_MIN_PARTS
    end
    -- what is this body? "living", "obj" (something it may burn, ram and eat), "never", or a time to ask again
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
        if fin(w) and fin(h) and max(w, h) > CONFIG.OBJ_MAX_SIZE then S.life.big[rid] = true; return "never" end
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
            if not worst then return end
            L.roots[worst] = nil; L.n = L.n - 1
        end
        local R = { rid = rid, parts = parts, core = parts[2] or parts[1], refT = S.t, seenT = S.t, okT = 0, living = true, piece = piece }
        R.core = K.trunk(R) or R.core
        L.roots[rid] = R; L.n = L.n + 1
        if not L.told or S.t - L.told > 20 then
            L.told = S.t
            log("[Horsemen] he senses a living (" .. way .. "); he knows of " .. L.n .. " now")
        end
    end
    -- THE WHOLE MAP, looked through a few things a tick: now and then while he knows of no living, and at once when a
    -- power that needs one found nobody. Any whole body built like a living is taken into the list.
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
    -- a power that needs a living: the best one, and if there is none (or only a dead one) the map is looked through
    function K.seek(range)
        local R = K.findTarget(range)
        if not R or R.dead then S.life.mapAsk = true end
        return R
    end
    function K.scanStep()
        local L = S.life
        L.cls, L.seen, L.fresh, L.big = L.cls or {}, L.seen or {}, L.fresh or {}, L.big or {}
        mapStep()
        if S.t < L.scanT then return end
        L.scanT = S.t + CONFIG.SCAN_EVERY
        -- the memory of what each id turned out to be is forgotten when it grows big (ids come and go)
        if (L.ncls or 0) > 800 then L.cls, L.ncls, L.mapNo, L.big = {}, 0, {}, {} end
        -- "seen this scan" is a number per body (the scan's count), so the table is never made again
        L.scanN = (L.scanN or 0) + 1
        if L.scanN > 100000 then L.seen, L.scanN = {}, 1 end
        local seen, cls, sn = L.seen, L.cls, L.scanN
        local read, checks, nO, bigs = 0, 0, 0, 0
        L.nFresh = 0
        for k = 1, 2 do
            local a = trigArray((k == 1) and "living" or "inside")
            for i = 1, seqLen(a) do
                if read >= CONFIG.TRIG_LIST_MAX then L.fullT = S.t; break end
                local id = idOf(a[i])
                if id and id ~= 0 and not S.own[id] then
                    read = read + 1                         -- (his own pictures do not count)
                    local rid = rootIdOf(id)
                    if rid and not S.own[rid] and seen[rid] ~= sn then
                        seen[rid] = sn
                        local R, O = L.roots[rid], L.objs[rid]
                        if R then
                            R.seenT = S.t
                            if S.t - R.refT > 8 and not R.bi then
                                local _, parts = collectParts(ent(rid), CONFIG.MAX_PARTS)
                                R.parts, R.refT, R.byw, R.tr = parts, S.t, nil, nil
                                R.core = parts[2] or parts[1]
                                R.core = K.trunk(R) or R.core
                            end
                        elseif O and k == 2 then O.seenT = S.t; nO = nO + 1
                        else
                            local c, parts, size = cls[rid], nil, nil
                            -- (things he does not know yet, or has no room for, and very big ones: how fast they come is watched all
                            -- the same, see 10c)
                            if k == 2 and L.nFresh < 8 and (c ~= "never" or L.big[rid] and bigs < 3) then
                                if c == "never" then bigs = bigs + 1 end
                                L.nFresh = L.nFresh + 1; L.fresh[L.nFresh] = rid
                            end
                            if c == nil then L.ncls = (L.ncls or 0) + 1 end
                            -- (a body in the living list is a living, whatever it looked like before)
                            if type(c) == "number" and S.t >= c or c == "obj" and (k == 1 or (L.nObj or 0) < CONFIG.MAX_OBJS) then c = nil end
                            if (c == nil or c == "living") and checks < CONFIG.CLASSIFY_PER_SCAN then
                                checks = checks + 1
                                if c == nil then c, parts, size = K.classify(rid, k == 1); cls[rid] = c
                                else parts = nil; local _; _, parts = collectParts(ent(rid), CONFIG.MAX_PARTS) end
                                if c == "living" and parts then
                                    L.objs[rid] = nil
                                    addLiving(rid, parts, (k == 1) and "the living trigger" or "the trigger near him")
                                elseif c == "obj" and nO < CONFIG.MAX_OBJS and parts then
                                    L.objs[rid] = { rid = rid, parts = parts, core = parts[1], refT = S.t, seenT = S.t, r = size or 0.4, obj = true }
                                    nO = nO + 1
                                end
                            end
                        end
                    end
                end
            end
        end
        -- a living stays in the list for as long as it exists (the trigger's list can flicker, or miss it)
        local n = 0
        for rid, R in pairs(L.roots) do
            local keep = not R.eaten
            if keep and seen[rid] ~= sn and S.t - R.seenT > 1 and S.t >= R.okT then
                R.okT = S.t + 0.8
                keep = (R.d or 0) < CONFIG.KEEP_FAR and isValid(R.core)
            end
            if keep then n = n + 1 else L.roots[rid] = nil end
        end
        -- a thing the trigger misses for a moment is kept for 2 s
        for rid, O in pairs(L.objs) do
            if (seen[rid] ~= sn and S.t - (O.seenT or 0) > 2) or O.eaten then L.objs[rid] = nil end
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
    -- same part has shown more than 0 before. (And dead never stops a power: he only prefers the others.)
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
    -- where everything is: two or three bodies asked each tick, in turn, and how far each living is
    function K.trackStep()
        local L = S.life
        local list = L.list
        local n = list and seqLen(list) or 0
        if n > 0 then
            local per = min(n, 2 + floor(n / 8))
            for _ = 1, per do
                L.ti = (L.ti or 0) % n + 1
                local X = list[L.ti]
                if X and not X.gone then
                    local x, y = getPos(X.core)
                    if x then X.x, X.y, X.posT = x, y, S.t
                    elseif S.t - (X.posT or S.t) > 1 then X.gone = true end
                    if X.living then
                        X.look = (X.look or 0) + 1
                        if X.look % 3 == 1 then vital(X) end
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
-- a part's position, asked from the game at most once per tick (everything that aims shares it)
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
-- livings whose body touches a box (centre cx, cy; half sizes hw, hh), nearest first, at most `cap`: each
-- with its trunk (p) and where it is. It asks the game nothing: it uses where each living was at the
-- last look (several times a second) and how big a body is.
local HITS = {}
local function bodiesIn(cx, cy, hw, hh, cap)
    local n = 0
    for _, R in pairs(S.life.roots) do
        local rx, ry = R.x, R.y
        if rx and not R.gone and abs(rx - cx) <= hw + 0.45 and abs(ry - cy) <= hh + 0.8 then     -- half a body: 0.45 x 0.8
            n = n + 1
            local h = HITS[n]
            if not h then h = {}; HITS[n] = h end
            h.p, h.R, h.x, h.y, h.d = K.trunk(R), R, rx, ry, abs(rx - cx) + abs(ry - cy)
            if n >= cap then break end
        end
    end
    for i = n + 1, seqLen(HITS) do HITS[i] = nil end
    safeSort(HITS, "d")
    return HITS, n
end
-- things (not livings) whose middle is inside a box (their size counts), at most `cap`
local OHITS = {}
local function objsIn(cx, cy, hw, hh, cap)
    local n = 0
    for _, O in pairs(S.life.objs) do
        if O.x and not O.gone and not O.eaten and abs(O.x - cx) <= hw + O.r and abs(O.y - cy) <= hh + O.r then
            n = n + 1
            OHITS[n] = O
            if n >= cap then break end
        end
    end
    for i = n + 1, seqLen(OHITS) do OHITS[i] = nil end
    return OHITS, n
end
K.partPos, K.bodiesIn, K.objsIn = partPos, bodiesIn, objsIn

---------------------------------------------------------------------
-- 12. DAMAGE, KNOCK-BACK, FIRE
---------------------------------------------------------------------
local function hurt(p, dmg, light)
    local h = call(p, "getHealth")
    -- (the game can report 0 for a part that is perfectly well: a light cut then leaves its health alone and lets the
    -- real blade do its work, a heavy blow is the end of it)
    if fin(h) and (h > 0 or not light) then BUD.n = BUD.n + 1; ecall(p, "setHealth", max(0, h - dmg)) end
    S.hits = S.hits + 1
end
-- a living is cut: its trunk takes the damage, its head half of it
function K.hurtBody(R, dmg, light)
    if not light then R.mineT = S.t end                      -- (his own doing: when it bumps into him now, that is no blow)
    local tr, hd = K.trunk(R), K.headOf(R)
    if tr then hurt(tr, dmg, light) end
    if hd and hd ~= tr then hurt(hd, dmg * 0.5, light) end
end
-- a living is thrown: its first parts (trunk, head, the tops of the limbs) get the speed and, being tied
-- together, take the rest of the body with them
local function pushBody(R, vx, vy)
    R.mineT = S.t
    for i = 1, min(seqLen(R.parts), 8) do setVel(R.parts[i], vx * 1.15, vy * 1.15) end
end
-- a living is held at a spot: every part of its trunk gets the speed that takes the trunk from where it is (x, y)
-- to (hx, hy), so it hangs there while its head and limbs dangle (sent every tick; k: how hard, vmax: m/s)
local TRUNK3 = { "upperbody", "middlebody", "lowerbody" }
function K.trunk3(R)
    local T = R.tr
    if T then return T end
    T = {}
    for i = 1, 3 do local p = K.partNamed(R, TRUNK3[i]); if p then T[seqLen(T) + 1] = p end end
    if not T[1] then T[1] = K.trunk(R) end
    R.tr = T
    return T
end
function K.holdBody(R, x, y, hx, hy, k, vmax)
    R.mineT = S.t
    local vx, vy = clamp((hx - x) * k, -vmax, vmax), clamp((hy - y) * k, -vmax, vmax) + 0.3     -- (0.3: against its weight)
    local T = K.trunk3(R)
    for i = 1, seqLen(T) do setVel(T[i], vx, vy) end
end
-- a thing: its health (if it has any) goes down; it is thrown
function K.hurtObj(O, dmg)
    for i = 1, min(seqLen(O.parts), 2) do
        local h = call(O.parts[i], "getHealth")
        if fin(h) and h > 0 then BUD.n = BUD.n + 1; ecall(O.parts[i], "setHealth", max(0, h - dmg)) end
    end
    S.hits = S.hits + 1
end
function K.pushObj(O, vx, vy)
    O.mineT = S.t
    for i = 1, min(seqLen(O.parts), 4) do
        if not S.gone[O.parts[i]._id] then setVel(O.parts[i], vx, vy) end
    end
end
-- sets something alight (the game's own fire); each thing at most once every 3 s
function K.ignite(e)
    if not (CONFIG.FIRE_IGNITE and e and e._id) or S.own[e._id] or S.gone[e._id] then return false end
    local B = S.burnT
    if not B then B = {}; S.burnT = B; S.nBurn = 0 end
    if S.t - (B[e._id] or -99) < 3 then return false end
    if S.nBurn > 500 then B = {}; S.burnT = B; S.nBurn = 0 end
    B[e._id] = S.t; S.nBurn = S.nBurn + 1
    BUD.n = BUD.n + 1
    local ok = ecall(e, "ignite")
    if ok then S.ignited = S.ignited + 1 end
    return ok
end
-- everything near a point catches fire
function K.igniteAt(x, y, r)
    if not CONFIG.FIRE_IGNITE then return 0 end
    local n = 0
    local hits, nh = bodiesIn(x, y, r * 0.6, r * 0.6, 2)
    for i = 1, nh do if K.ignite(hits[i].p) then n = n + 1 end end
    local objs, no = objsIn(x, y, r, r, 2)
    for i = 1, no do if K.ignite(objs[i].core) then n = n + 1 end end
    return n
end

---------------------------------------------------------------------
-- 13. EFFECTS: one sprite each, taken from a small pool and given back. Fire, blood, red smoke, dust,
--     rings, sparks. The game hears about each one in turns: a quick one (a spark, a drop) every tick
--     or two, slow smoke every third tick; its size one time, its colour the next; and only while the
--     tick's call budget lasts (the horse and its rider always come first).
---------------------------------------------------------------------
local FXN = 0
-- an effect's optional settings: X() fills one shared table just before fx() reads it, so nothing new
-- is made for each flame (MEMORY OVERLOAD: the game warns about chips that make garbage quickly)
local XT = {}
local function X(col, a0, spin, flip, drag)
    XT.col, XT.a0, XT.spin, XT.flip, XT.drag = col, a0, spin, flip, drag
    return XT
end
local WHITE, FAR_COL = { 1, 1, 1 }, { 0.78, 0.78, 0.78 }
local RING_COL, SPARK_COL = { 1, 0.25, 0.15 }, { 1, 0.7, 0.3 }
local function fx(list, kind, x, y, a, w, h, life, vx, vy, extra)
    if over() or not (fin(x) and fin(y)) then return nil end
    local c = take(kind)
    if not c then return nil end
    FXN = FXN + 1
    -- every sprite keeps one record and reuses it for each effect it shows
    local q = c.q
    if not q then q = {}; c.q = q end
    q.c, q.x, q.y, q.a, q.w, q.h, q.t0, q.life, q.vx, q.vy, q.n = c, x, y, a or 0, w, h, S.t, life, vx or 0, vy or 0, FXN
    q.landed, q.turn = nil, 0
    if extra then q.col, q.a0, q.spin, q.flip, q.drag = extra.col, extra.a0, extra.spin, extra.flip, extra.drag
    else q.col, q.a0, q.spin, q.flip, q.drag = nil, nil, nil, nil, nil end
    list[seqLen(list) + 1] = q
    local px = CONFIG.TEX_PX[kind]
    sprScale(c, (q.flip or 1) * w / (px[1] * TEXEL), h / (px[2] * TEXEL))
    sprMove(c, x, y, q.a)
    if q.col then sprColor(c, q.col[1], q.col[2], q.col[3], q.a0 or 1) else sprAlpha(c, q.a0 or 1) end
    sprShow(c)
    return q
end
local function drop(list, i, n)
    local q = list[i]
    give(q.c)
    n = n or seqLen(list)
    list[i] = list[n]; list[n] = nil
end
-- the oldest effect of a list is given back early (so a new one can be made when the pool is empty)
local function recycleOldest(list)
    local n = seqLen(list)
    if n == 0 then return end
    local bi, bt = 1, list[1].t0
    for i = 2, n do if list[i].t0 < bt then bi, bt = i, list[i].t0 end end
    drop(list, bi)
end
-- moves a list of effects: grav pulls down (negative: rises), grow = how much bigger by the end,
-- fade = fades out, every = the game is told every so many ticks
local function fxStep(list, dt, grav, grow, fade, every, floorStop)
    local i, n = 1, seqLen(list)
    local busy = over()
    while i <= n do
        local q = list[i]
        local age = S.t - q.t0
        if age >= q.life then drop(list, i, n); n = n - 1
        else
            q.vy = q.vy - (grav or 0) * dt
            if q.drag then q.vx, q.vy = q.vx * (1 - q.drag * dt), q.vy * (1 - q.drag * dt) end
            q.x, q.y = q.x + q.vx * dt, q.y + q.vy * dt
            if floorStop and S.A.y and q.y < S.A.y + 0.03 then
                q.y, q.vx, q.vy = S.A.y + 0.03, 0, 0
                if not q.landed and q.spin then q.a = q.a + q.spin * age; q.spin = 0 end
                q.landed = true
            end
            if not busy and (every <= 1 or (q.n + S.frame) % every == 0) then
                local k = age / q.life
                sprMove(q.c, q.x, q.y, q.a + (q.spin or 0) * age)
                q.turn = q.turn + 1
                if q.turn % 2 == 1 then
                    if grow and grow ~= 0 then
                        local s = 1 + grow * k
                        local px = CONFIG.TEX_PX[q.c.kind]
                        sprScale(q.c, (q.flip or 1) * q.w * s / (px[1] * TEXEL), q.h * s / (px[2] * TEXEL))
                    end
                elseif fade then
                    local al = (q.a0 or 1) * (1 - k * k)
                    if q.col then sprColor(q.c, q.col[1], q.col[2], q.col[3], al) else sprAlpha(q.c, al) end
                end
                busy = over()
            end
            i = i + 1
        end
    end
end
K.fx, K.fxStep, K.dropFx, K.recycleOldest, K.X = fx, fxStep, drop, recycleOldest, X
K.WHITE = WHITE

-- FIRE: little flames from the burning head and hand; they rise, shrink, go from yellow to red, and are
-- left behind as a trail. The trail sets alight whatever it touches.
-- one tongue of fire: one of the two flame pictures (at random, sometimes mirrored), about 1.6 x size
-- long, turned to stream the way the air pushes it: straight up at a stand, back along the trail as he
-- rides. windX is the sideways air it feels (by default the wind of the ride); lift moves it that much of its own length
-- along its way (0.4 = it grows out of the point instead of lying across it).
function K.flame(x, y, size, vx, vy, windX, lift)
    size = size * rand(0.55, 1.15)                 -- no two tongues the same size
    local kind = (math.random() < 0.5) and "fire" or "fire2"
    if seqLen(S.pool[kind]) == 0 then kind = (kind == "fire") and "fire2" or "fire" end
    local px = CONFIG.TEX_PX[kind]
    local len = size * 1.6
    local wind = windX or -((S.walker and S.walker.vx) or 0) * 0.5
    local dir = math.deg(atan2(CONFIG.FIRE_RISE, wind)) + rand(-12, 12)
    local flip = (math.random() < 0.5) and -1 or 1
    local pic = CONFIG.FLAME_DIR[kind] or 90
    if flip < 0 then pic = 180 - pic end            -- a mirrored picture points the other way
    if lift then x, y = x + cos(dir * D2R) * len * lift, y + sin(dir * D2R) * len * lift end
    return fx(S.fire, kind, x + rand(-0.05, 0.05), y + rand(-0.03, 0.05), dir - pic, len, len * px[2] / px[1],
              CONFIG.FIRE_LIFE * rand(0.75, 1.15), vx, vy, X(WHITE, nil, nil, flip))
end
function K.fireStep()
    local G = S.G
    if not (G and S.walker) then return end
    local vx = S.walker.vx
    local w = clamp(abs(vx) / CONFIG.GALLOP_SPEED, 0, 1)
    local lvl = (S.down and 0.2 or 1) * (1 + 1.6 * (S.flareK or 0)) * (1 - 0.5 * S.sun.k)     -- (its horse burns too: they share)
    local size = lerp(CONFIG.FIRE_SIZE[1], CONFIG.FIRE_SIZE[2], w) * (1 + 0.4 * (S.flareK or 0))
    S.fireAcc = (S.fireAcc or 0) + lerp(CONFIG.FIRE_HEAD_RATE[1], CONFIG.FIRE_HEAD_RATE[2], w) * S.dt * lvl
    S.handAcc = (S.handAcc or 0) + lerp(CONFIG.FIRE_HAND_RATE[1], CONFIG.FIRE_HAND_RATE[2], w) * S.dt * lvl
    local rise = CONFIG.FIRE_RISE
    for _ = 1, 3 do
        if S.fireAcc < 1 then break end
        S.fireAcc = S.fireAcc - 1
        local u = sqrt(math.random())                                    -- (mostly from its tail)
        if not K.flame(lerp(G.flameTop[1], G.flameEnd[1], u), lerp(G.flameTop[2], G.flameEnd[2], u), size * CONFIG.FIRE_HEAD_SIZE,
            vx * 0.25 - S.face * rand(0.1, 0.6), rise * rand(0.6, 1.1), -vx * 0.5 - S.face * 0.6, 0.4) then S.fireAcc = 0 end
    end
    for _ = 1, 2 do
        if S.handAcc < 1 then break end
        S.handAcc = S.handAcc - 1
        if not K.flame(G.hand[1], G.hand[2], size * 0.75, vx * 0.25 - S.face * rand(0, 0.4), rise * rand(0.5, 0.9)) then S.handAcc = 0 end
    end
    S.fireAcc, S.handAcc = min(S.fireAcc, 3), min(S.handAcc, 2)
    -- the trail: where the head and the hand were in the last second (what they pass through burns)
    if S.t >= S.trailT then
        S.trailT = S.t + 0.12
        local T = S.trail
        local F = S.trailFree
        if not F then F = {}; S.trailFree = F end
        for k = 1, 2 do
            local p = F[seqLen(F)]
            if p then F[seqLen(F)] = nil else p = {} end
            p.x, p.y, p.t = (k == 1) and G.head[1] or G.hand[1], (k == 1) and G.head[2] or G.hand[2], S.t
            T[seqLen(T) + 1] = p
        end
        while seqLen(T) > 0 and S.t - T[1].t > 1.0 do
            if seqLen(F) < 40 then F[seqLen(F) + 1] = T[1] end
            removeAt(T, 1)
        end
        -- every other time: is anything in the fire?
        S.burnTurn = ((S.burnTurn or 0) + 1) % 3
        if CONFIG.FIRE_IGNITE and S.burnTurn == 0 and not over() then
            local n = seqLen(T)
            local r = CONFIG.FIRE_IGNITE_R * (1 + 0.5 * w)
            for i = max(1, n - 3), n do K.igniteAt(T[i].x, T[i].y, r) end
        end
    end
end
local function fireFx(dt)
    local list = S.fire
    local i, n = 1, seqLen(list)
    local busy = over()
    while i <= n do
        local q = list[i]
        local age = S.t - q.t0
        if age >= q.life then drop(list, i, n); n = n - 1
        else
            q.vy = q.vy + 0.9 * dt
            q.vx = q.vx * (1 - 1.8 * dt)
            q.x, q.y = q.x + q.vx * dt, q.y + q.vy * dt
            if not busy and (q.n + S.frame) % 2 == 0 then
                local k = age / q.life
                sprMove(q.c, q.x, q.y, q.a)
                q.turn = q.turn + 1
                if q.turn % 2 == 1 then
                    local s = 1 - 0.55 * k
                    local px = CONFIG.TEX_PX[q.c.kind]
                    sprScale(q.c, (q.flip or 1) * q.w * s / (px[1] * TEXEL), q.h * s / (px[2] * TEXEL))
                else
                    -- its own colours, warming to orange and a dull red as it dies
                    sprColor(q.c, 1, clamp(1 - 0.75 * k, 0.3, 1), clamp(1 - 1.2 * k, 0.15, 1), 1 - k * k)
                end
                busy = over()
            end
            i = i + 1
        end
    end
end

-- BLOOD: drops fall off the horse; its hooves leave red prints that fade
local BLOOD_COL = { 0.62, 0.02, 0.03 }
function K.bleed(x, y, n, dirx, up, size)
    if not (fin(x) and fin(y)) then return end
    for _ = 1, n do
        local w = (size or CONFIG.BLOOD_SIZE) * rand(0.6, 1.2)
        local d = dirx or ((math.random() < 0.5) and -1 or 1)
        if seqLen(S.pool.blood) == 0 then recycleOldest(S.drops) end
        fx(S.drops, "blood", x + rand(-0.08, 0.08), y + rand(-0.06, 0.06), rand(0, 360), w, w,
           rand(0.9, 1.4), d * rand(0.5, 2.5), rand(-0.3, 1.8) + (up or 0), X(BLOOD_COL))
    end
end
-- a cloud of blood (your two pictures, in turn) bursting out where he is hit
function K.gore(x, y, size)
    if not (fin(x) and fin(y)) then return end
    S.goreN = (S.goreN or 0) + 1
    local kind = (S.goreN % 2 == 0) and "gore2" or "gore1"
    if seqLen(S.pool[kind]) == 0 then
        kind = (kind == "gore1") and "gore2" or "gore1"
        if seqLen(S.pool[kind]) == 0 then recycleOldest(S.gore); kind = (seqLen(S.pool.gore1) > 0) and "gore1" or "gore2" end
    end
    local px = CONFIG.TEX_PX[kind]
    fx(S.gore, kind, x, y, rand(0, 360), size * 0.6, size * 0.6 * px[2] / px[1], 0.55, rand(-0.8, 0.8), rand(0.3, 1.1),
       X(WHITE, 1, nil, (math.random() < 0.5) and -1 or 1))
end
function K.printAt(x, y, far)
    if not CONFIG.BLOOD_TRAIL or S.t - (S.printT or -9) < CONFIG.PRINT_GAP then return end
    S.printT = S.t
    if seqLen(S.pool.pool) == 0 then recycleOldest(S.prints) end
    -- a smear of blood along the ground (the picture's own red; the far hooves' a little darker)
    local w = rand(0.38, 0.52)
    local px = CONFIG.TEX_PX.pool
    local h = w * px[2] / px[1]
    fx(S.prints, "pool", x + rand(-0.04, 0.04), y + 0.02 + h * 0.2, 0, w, h, CONFIG.PRINT_LIFE, 0, 0,
       X(far and FAR_COL or WHITE, 0.95, nil, (math.random() < 0.5) and -1 or 1))
end
local function printsFx()
    if S.frame % 4 ~= 0 then return end
    local list = S.prints
    local i, n = 1, seqLen(list)
    while i <= n do
        local q = list[i]
        local age = S.t - q.t0
        if age >= q.life then drop(list, i, n); n = n - 1
        else
            local k = clamp((q.life - age) / (q.life * 0.4), 0, 1)
            if k < 1 and not over() then sprColor(q.c, q.col[1], q.col[2], q.col[3], q.a0 * k) end
            i = i + 1
        end
    end
end
-- RED SMOKE: rolls off the horse as it goes; a big low cloud behind it when it gallops
-- (four shades of the smoke colour, made once)
local SMOKE_SHADES = {}
for i = 1, 4 do
    local v, c = 0.85 + 0.05 * (i - 1), CONFIG.SMOKE_COL
    SMOKE_SHADES[i] = { c[1] * v, c[2] * v, c[3] * v }
end
function K.smokeStep()
    local G, Wk = S.G, S.walker
    if not (G and Wk and S.A.x) then return end
    local sp = abs(Wk.vx)
    local w = clamp(sp / CONFIG.GALLOP_SPEED, 0, 1)
    local moving = sp > 0.3
    local rate = moving and lerp(CONFIG.SMOKE_RATE[1], CONFIG.SMOKE_RATE[2], w) or CONFIG.SMOKE_RATE[1] * 0.4
    S.smokeAcc = (S.smokeAcc or 0) + rate * S.dt * (S.down and 0.3 or 1)
    if S.smokeAcc < 1 then return end
    S.smokeAcc = min(S.smokeAcc - 1, 2)
    local size = lerp(CONFIG.SMOKE_SIZE[1], CONFIG.SMOKE_SIZE[2], w) * rand(0.8, 1.15)
    local x, y
    if w > 0.5 and math.random() < 0.7 then
        -- the cloud kicked up behind the hind legs, low on the ground
        x, y = G.rump[1] - S.face * rand(0.1, 0.6), S.A.y + rand(0.2, 0.6)
    else
        -- rolling off its body and legs
        x, y = S.A.x + S.face * rand(-1.0, 0.8), S.A.y + rand(0.4, 1.3)
    end
    -- one of the two smoke pictures (the other if that one has none free)
    local kind = (math.random() < 0.5) and "smoke" or "smoke2"
    if seqLen(S.pool[kind]) == 0 then kind = (kind == "smoke") and "smoke2" or "smoke" end
    if seqLen(S.pool[kind]) == 0 then
        if w < 0.5 then return end
        recycleOldest(S.smoke)
        kind = (seqLen(S.pool.smoke) > 0) and "smoke" or "smoke2"
    end
    local px = CONFIG.TEX_PX[kind]
    fx(S.smoke, kind, x, y, rand(0, 360), size * 0.6, size * 0.6 * px[2] / px[1],
       lerp(CONFIG.SMOKE_LIFE[1], CONFIG.SMOKE_LIFE[2], w) * rand(0.85, 1.1), Wk.vx * 0.15 - S.face * rand(0.1, 0.6), rand(0.15, 0.55),
       X(SMOKE_SHADES[math.random(1, 4)], CONFIG.SMOKE_ALPHA, rand(-40, 40), (math.random() < 0.5) and -1 or 1, 0.6))
end
-- DUST
local DUST_COL = { 0.5, 0.42, 0.38 }
function K.dustAt(x, y, n, size)
    for _ = 1, n do
        fx(S.dust, "dust", x + rand(-0.5, 0.5), y + rand(0, 0.25), rand(-20, 20), 0.7 * (size or 1), 0.58 * (size or 1),
           rand(0.5, 0.9), rand(-2.5, 2.5), rand(0.5, 2.2), X(DUST_COL))
    end
end
-- RINGS and SPARKS
function K.ringAt(x, y, size, life, col, grow)
    if seqLen(S.pool.ring) == 0 then recycleOldest(S.rings) end
    return fx(S.rings, "ring", x, y, rand(0, 360), size, size, life, 0, 0, X(col or RING_COL, 0.9))
end
function K.sparkAt(x, y, size, col)
    if seqLen(S.pool.spark) == 0 then recycleOldest(S.sparks) end
    return fx(S.sparks, "spark", x, y, rand(0, 360), size or 0.6, size or 0.6, 0.22, 0, 0, X(col or SPARK_COL))
end
-- BLOOD DRIPPING from the horse, as it goes
function K.dripStep()
    if not CONFIG.BLOOD_TRAIL or not (S.A.x and S.walker) then return end
    local w = clamp(abs(S.walker.vx) / CONFIG.GALLOP_SPEED, 0, 1)
    -- (the less health is left, the more he bleeds; the burning horse bleeds only from what he was hit with)
    local worse = clamp(1 - S.hp / CONFIG.HEALTH, 0, 1)
    local rate = (S.sun.k < 0.5) and lerp(CONFIG.DRIP_RATE[1], CONFIG.DRIP_RATE[2], w) or 0
    rate = rate + CONFIG.DRIP_RATE[1] * (CONFIG.HURT_DRIP - 1) * worse
    S.dripAcc = (S.dripAcc or 0) + rate * (S.down and 0.4 or 1) * S.dt
    if S.dripAcc < 1 then return end
    S.dripAcc = min(S.dripAcc - 1, 2)
    local x, y = K.HW(rand(-30, 34), rand(42, 52))
    if worse > 0.35 and math.random() < 0.4 and S.G then            -- (and the rider bleeds too)
        local g = S.G.seg.rider
        local k = rand(0, 0.9)
        x, y = lerp(g[1], g[3], k), lerp(g[2], g[4], k)
    end
    if seqLen(S.pool.blood) == 0 then return end
    fx(S.drops, "blood", x, y, rand(0, 360), CONFIG.BLOOD_SIZE * rand(0.5, 0.9), CONFIG.BLOOD_SIZE * rand(0.7, 1.1),
       rand(1.0, 1.6), S.walker.vx * 0.6, rand(-0.5, 0.2), X(BLOOD_COL))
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
    BUD.n = BUD.n + 1
    pcall(camera.setPosition, Q.x + rand(-p, p), Q.y + rand(-p, p))
end
---------------------------------------------------------------------
-- 13b. THE FIRE TRAIL of the sun form: your three streaks of fire, lying level on the ground. The horse lays a new
--     one under its hooves every metre or two as it goes. They flicker, burn down, go from yellow to red and are used
--     again (the oldest first). An instant charge leaves ONE GREAT LINE of fire instead, in the air at the horse's
--     height, which sinks into burning ground. Whoever and whatever stands in the fire catches fire.
---------------------------------------------------------------------
do
    local STREAKS = { "streak1", "streak2", "streak3" }
    local LOW = CONFIG.STREAK_LOW
    local last, turnI, burnT = 1, 0, 0
    -- a streak from (x, floor) on: dir = the way he went (its bright head points there), len = metres
    function K.streak(x, floorY, dir, len, life)
        local kind = nil
        for i = 1, 3 do                                         -- the next picture that is free (never twice the same in a row)
            local k = STREAKS[(last + i - 1) % 3 + 1]
            if seqLen(S.pool[k]) > 0 then kind = k; last = (last + i - 1) % 3 + 1; break end
        end
        if not kind then K.recycleOldest(S.streaks) end
        for i = 1, 3 do if not kind and seqLen(S.pool[STREAKS[i]]) > 0 then kind = STREAKS[i]; last = i end end
        if not kind then return nil end
        local px = CONFIG.TEX_PX[kind]
        local h = len * px[2] / px[1] * CONFIG.SUN_TRAIL_HIGH
        local q = K.fx(S.streaks, kind, x + dir * len * 0.45 / 2, floorY + h * LOW[kind] - 0.03, 0, len * 0.45, h, life, 0, 0, K.X(WHITE, 1, nil, dir))
        if q then q.x0, q.dir, q.len, q.high, q.floorY = x, dir, len, h, floorY end
        return q
    end
    -- the horse goes: a new streak under its hooves every so many metres (not while it is in the air)
    function K.sunTrail()
        local N, Wk = S.sun, S.walker
        if not (N.on and Wk and S.A.x) or S.air or S.down then N.trailX = nil; return end
        if not N.trailX then N.trailX = S.A.x end
        -- (where the great line of his last charge burns there is no trail besides: it goes on from its end)
        local L = N.line
        if L and L.a and S.t - L.t0 < L.life * 0.6 and (S.A.x - L.xa) * (S.A.x - L.xb) < 0 then N.trailX = S.A.x; return end
        local sp = abs(Wk.vx)
        if sp < 0.3 then return end
        local w = clamp((sp - 1) / (CONFIG.GALLOP_SPEED - 1), 0, 1)
        local gap = lerp(CONFIG.SUN_TRAIL_GAP[1], CONFIG.SUN_TRAIL_GAP[2], w)
        if abs(S.A.x - N.trailX) < gap then return end
        N.trailX = S.A.x
        local dir = (Wk.vx > 0) and 1 or -1
        local len = lerp(CONFIG.SUN_TRAIL_LEN[1], CONFIG.SUN_TRAIL_LEN[2], w) * rand(0.9, 1.15)
        -- (six pictures: each burns down just before it is needed again)
        local life = min(CONFIG.SUN_TRAIL_LIFE, 5.6 * gap / max(sp, 0.5))
        K.streak(S.A.x + dir * (lerp(0.45, 1.1, w) - len), S.A.y, dir, len, life)
        if math.random() < 0.5 then playCues(CONFIG.CUE_CRACKLE) end
    end
    local function burnt(cx, hw, floorY)                        -- who and what is in the fire here?
        local hits, n = bodiesIn(cx, floorY + 0.4, hw, 0.35, 3)
        for i = 1, n do
            local R = hits[i].R
            if S.t - (R.sunT or -9) > 0.5 then
                R.sunT = S.t
                S.sun.burned = S.sun.burned + 1
                K.ignite(hits[i].p)
                K.hurtBody(R, CONFIG.SUN_TRAIL_DAMAGE, true)
            end
        end
        local objs, no = objsIn(cx, floorY + 0.3, hw, 0.3, 2)
        for i = 1, no do K.ignite(objs[i].core) end
    end
    -- THE GREAT LINE: your picture from end to end, its bright head at the end he came out of. (In one piece, 512 pixels wide:
    -- the widest that a picture holder carries in saves that work)
    local LINES, lineT, third = { {}, {} }, 0, 0               -- (two: the last one may still be going out)
    local function lineDraw(q, age, both)
        local px = CONFIG.TEX_PX.line
        local fall = easeIO(age / CONFIG.SUN_LINE_FALL)
        local k = clamp((age / q.life - 0.5) / 0.5, 0, 1)                               -- how far it has burnt down
        q.turn = q.turn + 1
        if both or q.turn % 2 == 1 then
            -- it flares up in its first moment, flickers a little, sinks, burns down
            local h = lerp(q.high, q.low, fall) * min(1, 0.6 + age * 5) * (1 + 0.07 * sin(S.t * 13) + 0.04 * sin(S.t * 27)) * (1 - 0.6 * k)
            local y = q.floorY + lerp(CONFIG.SUN_LINE_UP, h * CONFIG.LINE_LOW - 0.03, fall)
            sprScale(q.a, q.dir * q.len / (px[1] * TEXEL), h / (px[2] * TEXEL)); sprMove(q.a, q.mid, y, 0)
        end
        if both or q.turn % 2 == 0 then
            local w = 0.5 + 0.5 * sin(S.t * 11)                                         -- your colours, a faint flicker in them; red as it dies
            local g, b, al = (0.94 + 0.06 * w) * (1 - 0.5 * k), (0.84 + 0.16 * w) * (1 - 0.8 * k), 1 - k * k
            if both then g, b = 1, 1 end
            sprColor(q.a, 1, g, b, al)
        end
    end
    -- he went from x0 to x1: the line is there at once
    function K.fireLine(x0, x1, floorY, dir)
        local list, N = S.lines, S.sun
        -- one line, not many: the last one and the little streaks of his trail go out now
        for i = 1, seqLen(list) do list[i].life = min(list[i].life, S.t - list[i].t0 + 0.2) end
        local xa, xb = x0 - dir * CONFIG.SUN_LINE_PAST[1], x1 + dir * CONFIG.SUN_LINE_PAST[2]
        for i = 1, seqLen(S.streaks) do
            local q = S.streaks[i]
            local c = q.x0 + q.dir * q.len / 2
            if CONFIG.SUN_LINE_ALONE or (c - xa) * (c - xb) < 0 then q.life = min(q.life, S.t - q.t0 + 0.25) end
        end
        local q = LINES[1]
        if q.a then q = LINES[2] end
        if q.a then return nil end                              -- (never: he cannot charge that often)
        local a = take("line")
        if not a then                                           -- (its picture is missing in this save: one of the streaks, as long as that)
            return K.streak(x0, floorY, dir, abs(x1 - x0), CONFIG.SUN_LINE_LIFE)
        end
        local len = abs(xb - xa)
        local h = len * CONFIG.LINE_SHAPE                       -- as high as it is in your picture
        q.a, q.t0, q.life, q.turn = a, S.t, CONFIG.SUN_LINE_LIFE, 0
        q.dir, q.len, q.mid, q.floorY = dir, len, (xa + xb) / 2, floorY
        q.high, q.low = max(h * CONFIG.SUN_LINE_HIGH[1], CONFIG.SUN_LINE_LEAST), h * CONFIG.SUN_LINE_HIGH[2]
        q.x0, q.x1, q.xa, q.xb = x0, x1, xa, xb
        list[seqLen(list) + 1] = q
        N.line = q
        lineDraw(q, 0, true)
        sprShow(a)
        return q
    end
    function K.linesStep()
        local list = S.lines
        local i, n = 1, seqLen(list)
        if n == 0 then return end
        while i <= n do
            local q = list[i]
            local age = S.t - q.t0
            if age >= q.life then
                give(q.a); q.a = nil
                list[i] = list[n]; list[n] = nil; n = n - 1
            else
                if (age < 0.6 or S.frame % 3 == 0) and not over() then lineDraw(q, age) end
                i = i + 1
            end
        end
        -- who stands in it burns (a third of it is looked at every few ticks, in turn)
        local q = S.sun.line
        if q and q.a and S.t >= lineT and S.t - q.t0 < q.life * 0.85 and not over() then
            lineT = S.t + 0.1
            third = third % 3 + 1
            local d = (q.x1 - q.x0) / 3
            burnt(q.x0 + d * (third - 0.5), abs(d) * 0.5, q.floorY)
        end
    end
    function K.streaksStep()
        local list = S.streaks
        local i, n = 1, seqLen(list)
        if n == 0 then return end
        local busy = over()
        while i <= n do
            local q = list[i]
            local age = S.t - q.t0
            if age >= q.life then drop(list, i, n); n = n - 1
            else
                if not busy and (age < 0.17 or (q.n + S.frame) % 3 == 0) then
                    q.turn = q.turn + 1
                    local k = clamp((age / q.life - 0.5) / 0.5, 0, 1)                   -- how far it has burnt down
                    if q.turn % 2 == 1 or age < 0.17 then
                        -- its size: it shoots out along the ground, flickers, sinks, burns down
                        local px = CONFIG.TEX_PX[q.c.kind]
                        local len = q.len * (0.45 + 0.55 * min(1, age / 0.15))
                        local h = q.high * (1 + 0.2 * sin(S.t * 13 + q.n) + 0.1 * sin(S.t * 27 + q.n * 2)) * (1 - 0.6 * k)
                        sprScale(q.c, q.dir * len / (px[1] * TEXEL), h / (px[2] * TEXEL))
                        sprMove(q.c, q.x0 + q.dir * len / 2, q.floorY + h * LOW[q.c.kind] - 0.03, 0)
                    else
                        local w = 0.5 + 0.5 * sin(S.t * 11 + q.n * 1.7)                 -- your colours, a faint flicker in them; red as it dies
                        sprColor(q.c, 1, (0.94 + 0.06 * w) * (1 - 0.5 * k), (0.84 + 0.16 * w) * (1 - 0.8 * k), 1 - k * k)
                    end
                    busy = over()
                end
                i = i + 1
            end
        end
        -- one streak is looked at every few ticks, in turn
        if n > 0 and S.t >= burnT and not over() then
            burnT = S.t + 0.1
            turnI = turnI % n + 1
            local q = list[turnI]
            if q and S.t - q.t0 < q.life * 0.85 then burnt(q.x0 + q.dir * q.len / 2, q.len * 0.42, q.floorY) end
        end
    end
    -- flames off the burning horse itself: its mane, its back, its tail
    function K.sunFlames()
        local N = S.sun
        if N.k < 0.3 or not S.walker then return end
        local vx = S.walker.vx
        local w = clamp(abs(vx) / CONFIG.GALLOP_SPEED, 0, 1)
        N.flameAcc = (N.flameAcc or 0) + lerp(CONFIG.SUN_FLAMES[1], CONFIG.SUN_FLAMES[2], w) * S.dt * N.k
        if N.flameAcc < 1 then return end
        N.flameAcc = min(N.flameAcc - 1, 1)
        local r = math.random()
        local x, y
        if r < 0.35 then x, y = K.HW(rand(22, 52), rand(84, 98))                        -- the mane
        elseif r < 0.65 then x, y = K.HW(rand(-36, -8), rand(68, 78))                   -- its croup
        elseif r < 0.85 then x, y = K.HW(rand(-52, -42), rand(34, 56))                  -- the tail
        else x, y = K.HW(rand(-34, 34), rand(16, 40)) end                               -- the legs
        K.flame(x, y, lerp(CONFIG.FIRE_SIZE[1], CONFIG.FIRE_SIZE[2], w) * 1.1, vx * 0.3, CONFIG.FIRE_RISE * rand(0.5, 1))
    end
end

function K.effectsStep()
    local dt = S.dt
    K.fireStep()
    K.sunTrail()
    K.sunFlames()
    if S.sun.k < 0.5 then K.smokeStep() end                 -- (the burning horse's smoke is burnt away)
    K.dripStep()
    K.streaksStep()
    K.linesStep()
    fireFx(dt)
    fxStep(S.drops, dt, 7, 0, false, 2, true)
    fxStep(S.gore, dt, 2.2, 1.0, true, 1)
    printsFx()
    fxStep(S.smoke, dt, -0.15, 1.4, true, 3)
    fxStep(S.dust, dt, -0.8, 1.3, true, 2)
    fxStep(S.rings, dt, 0, 3, true, 1)
    fxStep(S.sparks, dt, 0, 0.6, true, 1)
    K.shakeStep()
end
