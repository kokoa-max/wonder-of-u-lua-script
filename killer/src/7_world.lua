---------------------------------------------------------------------
-- 12. WHAT IS AROUND HIM: livings and things, each grouped by body. Never his own pictures, devices,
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
            DEVPINS = { "living_trigger", "all_trigger", CONFIG.WALKER_INPUT, CONFIG.SPARE_INPUT, CONFIG.CHIP_INPUT, CONFIG.LAMP_INPUT }
            for i = 1, seqLen(CONFIG.PAD_INPUTS) do DEVPINS[seqLen(DEVPINS) + 1] = CONFIG.PAD_INPUTS[i] end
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
    -- hidden pictures that another chip (Verity, the Headless Horsemen ...) has claimed are never touched
    local function claimed(id)
        for k, v in pairs(shared) do
            if type(v) == "table" and type(k) == "string" and k ~= "outis_claims" and string.find(k, "_claims", 1, true) then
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
    -- what is this body? "living", "obj" (a thing he may cut), "never", or a time to ask again
    function K.nameHas(rid, words) return containsAny(lowName(ent(rid)), words) end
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
            log("[Outis] he senses a living (" .. way .. "); he knows of " .. L.n .. " now")
        end
    end
    -- THE WHOLE MAP, looked through a few things a tick: now and then while he knows of no living, and at once when a
    -- power that needs one found nobody. Any whole body built like a living is taken into the list.
    function K.mapList()                                    -- (everything there is on the map, or nil)
        BUD.n = BUD.n + 1
        local ok, l = false, nil
        if entity and entity.findAll then ok, l = pcall(entity.findAll) end
        if (not ok or type(l) ~= "table") and entity and entity.all_id then ok, l = pcall(entity.all_id) end
        return (ok and type(l) == "table") and l or nil
    end
    local function mapStep()
        local L = S.life
        local M = L.map
        if not M then
            -- (not before all of his own pictures are his, see LATE_FROM: he would look at every single one of them)
            if S.t < (L.mapMin or 1) or not S.cscan.all or not (L.mapAsk or (L.n == 0 and S.t >= (L.mapT or 0))) or over() then return end
            L.mapAsk = nil
            L.mapMin, L.mapT = S.t + 0.5, S.t + CONFIG.MAP_EVERY
            local l = K.mapList()
            if not l then L.mapMin = S.t + 60; return end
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

---------------------------------------------------------------------
-- 13. DAMAGE AND KNOCK-BACK
---------------------------------------------------------------------
-- (some mods have millions of health: that is a number like any other)
local function health(p)
    local h = call(p, "getHealth")
    if type(h) == "number" and h == h and h > -1e15 and h < 1e15 then return h end
end
local function hurt(p, dmg, light)
    local h = health(p)
    -- (the game can report 0 for a part that is perfectly well: a light cut then leaves its health alone and lets the
    -- real blade do its work, a heavy blow is the end of it)
    if h and (h > 0 or not light) then BUD.n = BUD.n + 1; ecall(p, "setHealth", max(0, h - dmg)) end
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
-- (tilt: its head and chest fly off quicker than its legs, so it turns over in the air)
local function pushBody(R, vx, vy, tilt)
    R.mineT = S.t
    local n = min(seqLen(R.parts), 8)
    for i = 1, n do setVel(R.parts[i], vx * (1.15 + (tilt or 0) * (1 - 2 * (i - 1) / max(1, n - 1))), vy * 1.15) end
end
-- the three parts of its trunk (what he freezes when it has to stand still)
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
-- a thing: its health (if it has any) goes down; it is thrown
function K.hurtObj(O, dmg)
    for i = 1, min(seqLen(O.parts), 2) do
        local h = health(O.parts[i])
        if h and h > 0 then BUD.n = BUD.n + 1; ecall(O.parts[i], "setHealth", max(0, h - dmg)) end
    end
    S.hits = S.hits + 1
end
function K.pushObj(O, vx, vy)
    O.mineT = S.t
    for i = 1, min(seqLen(O.parts), 4) do
        if not S.gone[O.parts[i]._id] then setVel(O.parts[i], vx, vy) end
    end
end

---------------------------------------------------------------------
-- 14. EFFECTS: one hidden picture each, taken from a small pool and given back: blood, dust, sparks, the shine of the
--     sword, cuts, and his afterimages. Only while the picture's call budget lasts (he himself always comes first).
---------------------------------------------------------------------
local FXN = 0
-- an effect's optional settings: X() fills one shared table just before fx() reads it, so nothing new
-- is made for each drop (the game warns about chips that make garbage quickly: MEMORY OVERLOAD)
local XT = {}
local function X(col, a0, spin, flip, drag)
    XT.col, XT.a0, XT.spin, XT.flip, XT.drag = col, a0, spin, flip, drag
    return XT
end
local WHITE = { 1, 1, 1 }                                   -- (your pictures are shown in exactly the colours you painted)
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
    px = px.ref or px                                       -- (a picture drawn bigger than the first one is shown bigger: ref = the size w and h are meant for)
    sprScale(c, (q.flip or 1) * w / (px[1] * TEXEL), h / (px[2] * TEXEL))
    sprMove(c, x, y, q.a)
    if q.col then sprColor(c, q.col[1], q.col[2], q.col[3], q.a0 or 1) else sprAlpha(c, q.a0 or 1) end
    sprShow(c)
    return q
end
local function drop(list, i, n)
    local q = list[i]
    give(q.c)
    if q.c2 then give(q.c2); q.c2 = nil end             -- (the same one of his clone)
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
            if not busy and (every <= 1 or (q.n + S.pic) % every == 0) then
                local k = age / q.life
                sprMove(q.c, q.x, q.y, q.a + (q.spin or 0) * age)
                q.turn = q.turn + 1
                if q.turn % 2 == 1 then
                    if grow and grow ~= 0 then
                        local s = 1 + grow * k
                        local px = CONFIG.TEX_PX[q.c.kind]
                        px = px.ref or px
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
K.dropFx = drop

-- DROPS that fall and lie on the ground for a moment: blood, or (col = K.INK) the black liquid of his weapons
K.RED, K.INK = { 0.78, 0.07, 0.09 }, { 0.10, 0.11, 0.18 }
function K.bleed(x, y, n, dirx, up, size, col)
    if not (fin(x) and fin(y)) then return end
    for _ = 1, n do
        local w = (size or CONFIG.BLOOD_SIZE) * rand(0.6, 1.2)
        local d = dirx or ((math.random() < 0.5) and -1 or 1)
        if seqLen(S.pool.blood) == 0 then recycleOldest(S.drops) end
        fx(S.drops, "blood", x + rand(-0.08, 0.08), y + rand(-0.06, 0.06), rand(0, 360), w, w,
           rand(0.9, 1.4), d * rand(0.5, 2.5), rand(-0.3, 1.8) + (up or 0), X(col or K.RED))
    end
end
-- BLOOD BURSTS OUT where his weapon goes through: a fan of flat streaks, like the game's own. Each streak flies its own way, falls, gets thinner and darker. tools/draw_blood.py drew the whole
-- fan at four moments (three of them are used, gore2 .. gore4; without its fall, that is the same for all of it). In between, the picture gets bigger just as the fan opens; a new one takes over while the old one
-- fades. So one fan needs one or two holders at a time, and several of them can fly at once. If two of them need the same picture, the older one is over a little sooner
do
    local PART, NAME, B = {}, { "gore2", "gore3", "gore4" }, {}
    for i = 1, 3 do PART[i] = EFFECT[NAME[i]] end
    for i = 1, 6 do B[i] = { on = false, age = 0, n = 0, c = false, c0 = false, n0 = 0, t0 = 0 } end
    local function stop(q)
        q.on = false
        if q.c then give(q.c); q.c = false end
        if q.c0 then give(q.c0); q.c0 = false end
    end
    -- ang: which way it flies (degrees, 0 = to the right, 90 = up); size: 1 = as big as in the game; late: it comes so many seconds later, and only if not many others fly just then
    function K.gore(x, y, size, ang, late)
        if not (fin(x) and fin(y)) or CONFIG.BLOOD_FAN <= 0 then return end
        local q, n = nil, 0
        for i = 1, 6 do if B[i].on then n = n + 1 elseif not q then q = B[i] end end
        if late and n > 2 then return end
        if not q then q = B[1]; for i = 2, 6 do if B[i].age > q.age then q = B[i] end end end
        stop(q)
        ang = ((ang or rand(0, 360)) + rand(-7, 7)) % 360
        q.dir = (ang > 90 and ang < 270) and -1 or 1        -- (to the left the picture is mirrored)
        q.rot = (q.dir < 0) and ang - 180 or (ang > 180 and ang - 360 or ang)
        q.co, q.si = cos(q.rot * D2R), sin(q.rot * D2R)
        q.on, q.x, q.y, q.big, q.age, q.n = true, x, y, size * CONFIG.BLOOD_FAN * rand(0.92, 1.08), -(late or 0), 0
    end
    local function draw(q, c, n, al)
        local E = PART[n]
        local m = q.big * q.age / E.t * EFFECT.gore_pix
        local ox, oy = (E[1] / 2 - E.at[1]) * m * q.dir, (E.at[2] - E[2] / 2) * m
        K.fine(c, q.x + ox * q.co - oy * q.si, q.y + ox * q.si + oy * q.co - 0.5 * EFFECT.gore_fall * q.age * q.age, q.rot, m / TEXEL * q.dir, m / TEXEL, 1, 1, 1, al)
    end
    -- can the fan q have picture n? It may just be fading out on another fan; or (old) an older fan has it: that one is over then
    local function free(q, n, old)
        if seqLen(S.pool[NAME[n]]) > 0 then return true end
        for i = 1, 6 do
            local p = B[i]
            if p.on and p ~= q then
                if p.c0 and p.n0 == n then give(p.c0); p.c0 = false; return true end
                if old and p.c and p.n == n and p.age > q.age + 0.015 then stop(p); return true end
            end
        end
        return false
    end
    function K.goreStep(dt)
        for i = 1, 6 do
            local q = B[i]
            if q.on then
                q.age = q.age + dt
                local t = q.age
                if t >= CONFIG.BLOOD_LIFE then stop(q)
                elseif t > 0.006 then
                    -- the picture whose moment is the nearest one. Never one that is much too early: its streaks would be blown up to thick bars
                    local has = q.c and q.n or 0
                    local best, near, want, least = 0, 99, 3, 99
                    for n = 1, 3 do
                        local r = t / PART[n].t
                        if r < 1.55 then
                            if r < 1 then r = 1 / r end
                            if n == has then r = r - 0.05 end
                            if r < least then want, least = n, r end
                            if r < near and (n == has or free(q, n)) then best, near = n, r end
                        end
                    end
                    if best == 0 and free(q, want, true) then best = want end
                    if best ~= has and best > 0 then
                        if q.c0 then give(q.c0) end
                        q.c0, q.n0, q.t0 = q.c, q.n, t
                        q.c, q.n = take(NAME[best]) or false, best
                    end
                    if best == 0 or not q.c then stop(q) end
                    local al = clamp((CONFIG.BLOOD_LIFE - t) / 0.12, 0, 1)
                    if q.c0 then
                        local k = 1 - (t - q.t0) / 0.05
                        if k <= 0.05 then give(q.c0); q.c0 = false else draw(q, q.c0, q.n0, k * al) end
                    end
                    if q.c then draw(q, q.c, q.n, al) end
                end
            end
        end
    end
    K.fans = B                                              -- (only for the test world)
end
-- DUST is smoke in the colour of the ground (col: another colour)
local DUSTY = { 0.74, 0.70, 0.68 }
function K.dustAt(x, y, n, size, col)
    for i = 1, min(n, 2) do K.smoke(x + rand(-0.3, 0.3), y + 0.16 * size, 1.15 * size, rand(0.4, 0.6), rand(-1.4, 1.4) - S.face * 0.6, col or DUSTY, 0.75) end
end
---------------------------------------------------------------------
-- 14b. THE CAMERA. A hit makes it tremble for `time` seconds, and a big one also pushes it along the way of the cut: it shoots off and swings back. What that adds is taken off
--      again in the next picture, so you can still move the camera yourself meanwhile. (While it follows something it cannot be moved: then nothing trembles.) For the
--      last cut of his golden form he takes it: K.camTake, then K.camTo in every picture; K.camBack brings it back to where you had it. A skill of many attacks can carry
--      him far away: then your camera goes along with him
---------------------------------------------------------------------
do
    local C = { ox = 0, oy = 0, p = 0, till = -9, kx = 0, ky = 0, kT = -9, askT = -9, zT = -9, big = 1, fol = false, on = false, go = false, aT = -9, ax = 0, ay = 0, az = 2.5, px = 0, py = 0, vx = 0, vy = 0, dev = 0 }
    S.cam = C
    local function ask(name)
        local f = camera and camera[name]
        if not f then return nil end
        BUD.n = BUD.n + 1
        local ok, a, b = pcall(f)
        if not ok then return nil end
        if type(a) == "table" then a, b = a.x or a[1], a.y or a[2] end
        return a, b
    end
    -- is that place on your screen? (you may be looking at something else: then he leaves your camera alone)
    local function seen(x, y)
        if C.go then return true end
        local cx, cy, z
        if C.on then cx, cy, z = C.x0, C.y0, C.z0 else cx, cy = ask("getPosition"); z = ask("getZoom") end
        if not (fin(cx) and fin(cy) and fin(z)) then return true end
        return abs(x - cx) < 2.6 * z and abs(y - cy) < 1.7 * z
    end
    -- does the game itself follow somebody? (isFollowing answers with the number 1 or 0, and in Lua 0 counts as true: so it is compared)
    local function follows() local f = ask("isFollowing"); return f == 1 or f == true end
    -- can it tremble?
    local function trembles()
        if not CONFIG.SHAKE_ON or not (camera and camera.getPosition and camera.setPosition) then return false end
        if C.on then return true end
        if S.real > C.askT or S.real < C.askT - 1 then C.askT = S.real + 0.4; C.fol = follows() or not seen(S.A.x, S.A.y + 1) end
        return not C.fol
    end
    function K.shake(power, time)
        if trembles() then C.p, C.till = max(power, (S.real < C.till) and C.p or 0), max(C.till, S.real + time) end
    end
    function K.kick(dx, dy)                                 -- (metres)
        if trembles() then C.kx, C.ky, C.kT = dx * CONFIG.KICK, dy * CONFIG.KICK, S.real end
    end
    -- he takes it, for `most` seconds at most. Back comes where it is now: x, y, and z = half the height of what it shows (metres)
    function K.camTake(most)
        if not CONFIG.CAMERA or not (camera and camera.setPosition and camera.setZoom) then return nil end
        local x, y = ask("getPosition")
        local z = ask("getZoom")
        if not (fin(x) and fin(y) and fin(z)) or z < 0.05 then return nil end
        x, y = x - C.ox, y - C.oy
        C.pT, C.pS, C.gT = nil, nil, nil
        if not C.on then C.on, C.x0, C.y0, C.z0 = true, x, y, z end     -- (it was still on its way back: then it goes back to the same old place)
        C.x, C.y, C.z, C.ox, C.oy, C.back, C.limit = x, y, z, 0, 0, nil, S.real + most
        return { x = x, y = y, z = z }
    end
    -- A HIT PUNCHES THE CAMERA NEARER: at once so many times as near (f), towards the place (hx, hy) where it hit; there it stays for `stay` seconds and glides back. However many hits come one
    -- after the other: it always goes back to where you had it
    function K.punch(hx, hy, f, stay)
        f = 1 + (f - 1) * CONFIG.PUNCH
        if f < 1.02 or S.ride or not (fin(hx) and fin(hy)) or (C.on and not C.pT) then return end     -- (in the last cut the camera has other things to do)
        if not C.pT then
            if not seen(hx, hy) or not K.camTake(3) then return end
            C.pk, C.still, C.hx, C.hy, C.pf = 0, follows(), hx, hy, f         -- (still: the game itself follows somebody; then only the zoom changes)
        end
        C.pT, C.stay, C.toX, C.toY, C.toF, C.limit = S.real, stay, hx, hy, f, S.real + 3
    end
    local function punchStep(t)
        local dt = clamp(t - (C.pS or t), 0, 0.05)
        C.pS = t
        local on = t - C.pT < 0.05 + C.stay
        C.pk = clamp(C.pk + (on and dt / 0.045 or -dt / CONFIG.PUNCH_BACK), 0, 1)
        local q = min(1, dt / 0.05)
        C.hx, C.hy, C.pf = lerp(C.hx, C.toX, q), lerp(C.hy, C.toY, q), lerp(C.pf, C.toF, q)
        local k = 1 + (C.pf - 1) * (on and C.pk or easeIO(C.pk))
        C.z = C.z0 / k
        if not C.still then C.x, C.y = C.hx + (C.x0 - C.hx) / k, C.hy + (C.y0 - C.hy) / k end
        if not on and C.pk <= 0 then C.pT, C.pS, C.on, C.x, C.y, C.z = nil, nil, false, C.x0, C.y0, C.z0 end
    end
    function K.camTo(x, y, z) if C.on and not C.back and fin(x) and fin(y) and fin(z) then C.gT = nil; C.x, C.y, C.z = x, y, clamp(z, 0.05, 60) end end
    -- it goes there on its own within T seconds, quickly at first (soft: it also starts slowly)
    function K.camGlide(x, y, z, T, soft)
        if not C.on or C.back or C.pT or not (fin(x) and fin(y) and fin(z)) then return end
        C.gT, C.gL, C.gS, C.gx, C.gy, C.gz, C.x2, C.y2, C.z2 = S.real, max(0.01, T), soft or false, C.x, C.y, C.z, x, y, clamp(z, 0.05, 60)
    end
    function K.camBack(time)
        if not C.on or C.back or C.pT then return end
        C.back, C.bT, C.x1, C.y1, C.z1 = S.real, max(0.01, time), C.x, C.y, C.z
        if S.act and S.act.eye == 0 then return end         -- (you have moved it yourself: exactly there it goes back to)
        -- (he has fought his way out of what you saw: then it comes to rest where he is, as near as you had it)
        if S.A.x and abs(S.A.x - C.x0) > 1.3 * C.z0 then C.x0 = S.A.x end
        if S.A.y and abs(S.A.y + 1 - C.y0) > 0.9 * C.z0 then C.y0 = S.A.y + 0.6 * C.z0 end
    end
    -- what it really shows now (perhaps the game does not let it go everywhere): the middle, and half the height
    function K.camSee()
        local x, y = ask("getPosition")
        local z = ask("getZoom")
        if fin(x) and fin(y) then return x, y, (fin(z) and z > 0.05) and z or 3.5 end
        return nil
    end
    -- where the script takes it in this very picture (nil: the script leaves it alone)
    function K.camGoal() if C.on then return C.x, C.y, C.z end end
    function K.camNow()                                     -- (the chip stops: at once)
        if C.on then
            C.on, C.pT, C.pS = false, nil, nil
            pcall(camera.setZoom, C.z0); pcall(camera.setPosition, C.x0, C.y0)
        elseif C.ox ~= 0 or C.oy ~= 0 then
            local x, y = ask("getPosition")
            if fin(x) and fin(y) then pcall(camera.setPosition, x - C.ox, y - C.oy) end
        end
        C.ox, C.oy = 0, 0
    end
    -- IT GOES ALONG WITH HIM. x -> to like something heavy on a spring that never swings over (T: about how long it takes); v: how fast it is
    local function spring(x, to, v, T, dt)
        local w = 2 / T
        local q = w * dt
        local e = 1 / (1 + q + 0.48 * q * q + 0.235 * q * q * q)
        local m = (v + w * (x - to)) * dt
        return to + (x - to + m) * e, (v - w * m) * e
    end
    -- how far it goes in this picture (sideways, up). While a hit punches it nearer it is the place it comes back to that goes along. A.eye: 1 = it goes along, 0 = it is yours
    local function along(t)
        local A, lim = S.act, CONFIG.CAMERA_ALONG
        local Rd = CONFIG.BIKE_CAMERA and S.ride or nil                                 -- (on his motorcycle it goes along all the time, a little ahead of him)
        if Rd and lim > 0 then A = Rd; if Rd.eye == 0 and t > (Rd.eyeT or 0) then Rd.eye = nil end end
        if not (A or C.go) or lim <= 0 or not CONFIG.CAMERA or C.back or (C.on and not C.pT) or not (S.A.x and camera and camera.getPosition and camera.setPosition) then C.go = false; return 0, 0 end
        if A and (A.eye == 0 or (A.eye and S.stop)) then return 0, 0 end                -- (in the hit stop everything stands still)
        local new = A and not A.eye
        if not (new or C.go or C.on) and t - C.aT < 0.08 then return 0, 0 end              -- (he is in the middle of it: a look now and then is enough)
        if A then C.px, C.py = S.A.x, S.A.y end                                         -- (after his last attack it still glides to where that ended)
        if Rd then C.px = C.px + clamp((S.vx or 0) * 0.17, -0.55 * (C.az or 2), 0.55 * (C.az or 2)) + (S.vx or 0) * 0.13; Rd.eyeT = t + 1.5 end
        local dt = clamp(t - C.aT, 0, 0.034)
        local x, y = C.x0, C.y0
        if not C.on then
            x, y = ask("getPosition")
            if new or not C.go then C.az = ask("getZoom") end
            if not (fin(x) and fin(y) and fin(C.az)) then if A then A.eye = 0 end; C.go = false; return 0, 0 end
            x, y = x - C.ox, y - C.oy
        end
        C.aT = t
        local z = C.az
        local dx, dy = C.px - x, C.py + 1 - y
        if new then                                                                     -- a new skill: are you watching him?
            if C.go then A.eye = 1
            else
                A.eye = (abs(dx) > 2.4 * z or abs(dy) > 1.6 * z or follows()) and 0 or 1
                C.ax, C.ay, C.dev = x, y, 0
                return 0, 0
            end
        end
        if not C.on then
            C.dev = C.dev * 0.9 + abs(x - C.ax) + abs(y - C.ay)
            if C.dev > 0.10 * z then if A then A.eye = 0 end; C.go = false; return 0, 0 end           -- (you have moved it yourself: it is yours)
        end
        if not C.go and (abs(dx) > (Rd and 0.2 or lim) * z or abs(dy) > lim * z) then C.go, C.vx, C.vy = true, 0, 0 end
        local nx, ny = x, y
        if C.go then
            -- (it does not go quite as far as he does, so it stays calm while he jumps from one side of them to the other)
            local h = Rd and 0.12 * z or 0.45 * lim * z
            local tx, ty = (abs(dx) > h) and C.px - (dx > 0 and h or -h) or x, (abs(dy) > h) and C.py + 1 - (dy > 0 and h or -h) or y
            nx, C.vx = spring(x, tx, C.vx, 0.13, dt)
            ny, C.vy = spring(y, ty, C.vy, 0.13, dt)
            if abs(tx - nx) + abs(ty - ny) < 0.02 and abs(C.vx) + abs(C.vy) < 0.1 then C.go = false end
        end
        C.ax, C.ay = nx, ny
        if C.on then C.x0, C.y0 = nx, ny; return 0, 0 end
        return nx - x, ny - y
    end
    function K.shakeStep()
        local t = S.real
        local mx, my = along(t)
        local age = t - C.kT
        local on = t < C.till or (age >= 0 and age < 0.45)
        if not (on or C.on or C.ox ~= 0 or C.oy ~= 0 or mx ~= 0 or my ~= 0) then return end
        local nx, ny = 0, 0
        if on then
            -- (when you look from far away it has to move further: what you see is the same)
            if t > C.zT or t < C.zT - 1 then C.zT = t + 0.3; local z = ask("getZoom"); C.big = fin(z) and clamp(z / 2.25, 0.4, 3.2) or 1 end
            local p = (t < C.till) and C.p * CONFIG.SHAKE * clamp((C.till - t) * 5, 0, 1) or 0
            local k = (age >= 0 and age < 0.45) and min(1, age / 0.03) * 2.718 ^ (-age * 9) * cos(age * 21) or 0
            nx, ny = (C.kx * k + rand(-p, p)) * C.big, (C.ky * k + rand(-p, p)) * C.big
        end
        if C.on then
            if C.pT then
                punchStep(t)
                BUD.n = BUD.n + 2
                if not C.still then pcall(camera.setPosition, C.x + (C.on and nx or 0), C.y + (C.on and ny or 0)) end
                pcall(camera.setZoom, C.z)
                C.ox, C.oy = 0, 0
                return
            end
            if t > C.limit then K.camBack(0.35) end         -- (he forgot it)
            if C.gT and not C.back then
                local k = clamp((t - C.gT) / C.gL, 0, 1)
                k = C.gS and easeIO(k) or 1 - (1 - k) ^ 3
                C.x, C.y, C.z = lerp(C.gx, C.x2, k), lerp(C.gy, C.y2, k), C.gz * (C.z2 / C.gz) ^ k
                if t - C.gT >= C.gL then C.gT = nil end
            end
            if C.back then
                local k = easeIO((t - C.back) / C.bT)
                C.x, C.y, C.z = lerp(C.x1, C.x0, k), lerp(C.y1, C.y0, k), C.z1 * (C.z0 / C.z1) ^ k
                if t - C.back >= C.bT then C.on, C.x, C.y, C.z, nx, ny = false, C.x0, C.y0, C.z0, 0, 0 end
            end
            BUD.n = BUD.n + 2
            pcall(camera.setPosition, C.x + nx, C.y + ny); pcall(camera.setZoom, C.z)
            C.ox, C.oy = 0, 0
            if not C.on then C.back = nil end
            return
        end
        local x, y = ask("getPosition")
        if not (fin(x) and fin(y)) then C.ox, C.oy = 0, 0; return end
        BUD.n = BUD.n + 1
        pcall(camera.setPosition, x - C.ox + mx + nx, y - C.oy + my + ny)
        C.ox, C.oy = nx, ny
    end
end

---------------------------------------------------------------------
-- 15. WHERE HE CAN BE HIT: two hidden solid blocks (head and trunk, legs), always placed on the drawing. Each is watched by one of
--     the game's own Damage Sensors, and its own health is read too.
---------------------------------------------------------------------
function K.hbInit()
    if S.hbReady then return end
    S.hbI = S.hbI or 0
    S.hbN = S.hbN or 0
    for _ = 1, 3 do
        S.hbI = S.hbI + 1
        local i = S.hbI
        if i > seqLen(CONFIG.HITBOX) then
            S.hbReady = true
            log("[Outis] colliders ready: " .. S.hbN .. "/" .. seqLen(CONFIG.HITBOX))
            return
        end
        local id = devId("hb" .. i)
        local e = id and ent(id)
        if e and isValid(e) then K.hbTake(i, e); S.hbN = S.hbN + 1 end
    end
end
function K.hbTake(i, e)
    local Hb = CONFIG.HITBOX[i]
    S.own[e._id] = true
    S.hbHad[i] = true
    ecall(e, "setVisible", 0); ecall(e, "setColor", 1, 1, 1, 0); ecall(e, "setDraggable", 0)
    ecall(e, "setGravityScale", 0); ecall(e, "freeze", 1); ecall(e, "setCollisionEnabled", 1)
    S.hb[i] = { e = e, k = Hb.k, w = Hb.w, len = nil, solid = true, x = nil, y = nil, a = nil, ownT = 0, hotT = -9, tapT = -9,
                -- what it has lost: the sensor's last totals (dm, hits), the last value of its own health; and in the hit
                -- going on now: by the sensor (sa), by its health (sb), and how much of that he has been hurt with (used)
                dm = nil, hits = nil, base = nil, last = nil, sa = 0, sb = 0, used = 0, wT = -9,
                -- a hit is often told twice, by the game and as a blow he felt himself (15c): when and how much each was last
                bT = -9, bD = 0, gT = -9, gD = 0 }
    -- (a new block in place of a broken one: its sensor is told to watch this one)
    if S.hbReady then mset(devId(K.SENSOR[i]), "entity", e._id) end
end
-- where his trunk and his legs are now (the blocks lie on these lines). THE BLOCK OVER HIS LEGS ENDS ABOVE THE BLOCK HE STANDS ON: two solid blocks
-- that lie in each other push each other apart for ever. He would slide on when the joystick is let go, and hardly turn
function K.segStep()
    local G = S.G
    if not G then G = { seg = { upper = { 0, 0, 0, 0 }, legs = { 0, 0, 0, 0 } } }; S.G = G end
    if not (J.hx and S.A.x) then return end
    local u, l = G.seg.upper, G.seg.legs
    u[1], u[2] = K.W(J.hx, J.hy + 2)
    u[3], u[4] = K.W(J.nx + (J.nx - J.hx) * 0.34, J.ny + (J.ny - J.hy) * 0.34)
    l[1], l[2] = K.W(J.hx, J.hy - 2)
    l[3], l[4] = K.W((J.ax1 + J.ax2) * 0.5, min(J.ay1, J.ay2) - 2)
    local W = S.walker
    if not (W and W.y) then return end
    local dx, dy = l[3] - l[1], l[2] - l[4]
    local corner = CONFIG.HITBOX[2].w * 0.5 * abs(dx) / max(0.05, sqrt(dx * dx + dy * dy))      -- (a leaning block reaches lower with its corner)
    local low = max(W.y + W.h * 0.5, S.A.y + W.h) + CONFIG.HB_FLOOR_GAP + corner
    if l[4] < low then
        local k = (dy > 0.01) and clamp((l[2] - low) / dy, 0, 1) or 0
        l[3], l[4] = l[1] + dx * k, l[2] - dy * k
    end
end
function K.hbStep()
    K.hbInit()
    K.segStep()
    if not (S.hbReady and S.G) then return end
    local hide = S.down or S.hidden or S.rush ~= nil            -- (in a dash nothing can touch him)
    for i = 1, seqLen(CONFIG.HITBOX) do
        local Hb = S.hb[i]
        if not Hb and S.hbHad[i] and S.frame % 30 == i then K.blockAsk("hb", i) end       -- (a lost one, until it is there again)
        if Hb then
            local gone = false
            if S.t >= (Hb.okT or 0) then Hb.okT = S.t + 1; gone = not isValid(Hb.e) end
            if gone then
                S.hb[i] = nil
                K.blockAsk("hb", i)
                log("[Outis] collider " .. CONFIG.HITBOX[i].k .. " broke: making a new one")
            else
                local g = S.G.seg[Hb.k]
                local x1, y1, x2, y2 = g[1], g[2], g[3], g[4]
                local L = max(0.1, sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2))
                if not Hb.len or abs(L - Hb.len) > 0.06 then
                    if K.sizeBlock(Hb.e, Hb.w, L) then Hb.len = L end
                end
                -- (it is placed thirty times a second, so a little ahead of the drawing when he runs)
                local cx, cy = (x1 + x2) / 2 + (S.walker and S.walker.vx or 0) * 0.016, (y1 + y2) / 2
                local a = boneAngle(x1, y1, x2, y2)
                if not Hb.x or abs(cx - Hb.x) + abs(cy - Hb.y) > CONFIG.HB_SEND_POS then
                    Hb.x, Hb.y = cx, cy; call(Hb.e, "setPosition", cx, cy)
                end
                if not Hb.a or abs(a - Hb.a) > CONFIG.HB_SEND_ANG then Hb.a = a; call(Hb.e, "setAngle", a) end
                -- (while he shoots up in a jump the block he stands on comes nearer between two looks: then it is not solid either)
                local solid = not hide and (Hb.k ~= "legs" or (L >= CONFIG.HB_LEAST and S.walker ~= nil and S.walker.vy < CONFIG.HB_RISING))
                if solid ~= Hb.solid then Hb.solid = solid; call(Hb.e, "setCollisionEnabled", solid and 1 or 0) end
            end
        end
    end
end
---------------------------------------------------------------------
-- 15b. HOW HARD WAS HE HIT? The game tells it in two ways: the Damage Sensor on a block counts up (all the damage, and the
--      number of hits), and the block's own health goes down. Some weapons show in one, some in the other, many in both: so
--      a hit counts once, as the bigger of the two. What he does himself is no hit: his own sabers and what he runs into.
---------------------------------------------------------------------
do
    local DMG, HITS = {}, {}
    K.SENSOR = {}
    for i = 1, seqLen(CONFIG.HITBOX) do DMG[i], HITS[i], K.SENSOR[i] = "dmg" .. i, "hits" .. i, "cnt" .. i end
    local function pinRead(name) return inputs.num[name] end
    local function pin(name)
        BUD.n = BUD.n + 1
        local ok, v = pcall(pinRead, name)
        if ok and fin(v) then return v end
        return nil
    end
    -- the first look at a block: its health is filled up far beyond what any weapon takes, so it never breaks. (The game counts
    -- the health of some blocks from 0 to 1 and of others to 100 or more: "unit" makes both the same damage)
    local function firstLook(B, hp)
        local U = S.hpUnit
        if not U then
            local whole = (hp > 0) and hp or 100
            U = { unit = (whole < 20) and 100 / whole or 1, full = (whole < 20) and whole * 1000 or 100000 }
            S.hpUnit = U
            log(string.format("[Outis] his blocks have %.4g health each in this game: a hit of %.3g there costs him %.3g", hp, whole / 4, whole / 4 * U.unit))
        end
        BUD.n = BUD.n + 1
        ecall(B.e, "setHealth", U.full)
        local h2 = call(B.e, "getHealth")
        B.base = (fin(h2) and h2 > hp) and h2 or hp          -- (as far as the game lets it be filled up)
        B.last = fin(h2) and h2 or hp
    end
    -- how far (x, y) is from the surface of block i (less than 0: inside it)
    function K.gapTo(i, x, y)
        local Hb = CONFIG.HITBOX[i]
        local g = Hb and S.G and S.G.seg[Hb.k]
        if not g then return 99 end
        local ax, ay = g[3] - g[1], g[4] - g[2]
        local k = clamp(((x - g[1]) * ax + (y - g[2]) * ay) / max(0.01, ax * ax + ay * ay), 0, 1)
        return sqrt((x - g[1] - ax * k) ^ 2 + (y - g[2] - ay * k) ^ 2) - Hb.w / 2
    end
    -- is a living or a thing right next to block i?
    local function touched(i, B)
        if not B.x then return false end
        for _, R in pairs(S.life.roots) do
            if R.x and not R.gone and abs(R.x - B.x) < 2.5 and K.gapTo(i, R.x, clamp(B.y, R.y - 0.75, R.y + 0.55)) < 0.55 then return true end      -- (an arm's length)
        end
        for _, O in pairs(S.life.objs) do
            if O.x and not O.gone and K.gapTo(i, O.x, O.y) < min(O.r or 0.3, 1) + 0.15 then return true end
        end
        return false
    end
    -- ...and is it a saw, or something like it?
    local function toolAt(i)
        for _, O in pairs(S.life.objs) do
            if O.x and not O.gone and K.gapTo(i, O.x, O.y) < min(O.r or 0.3, 1) + 0.15 and containsAny(K.nameOf(O.core), CONFIG.BLUNT_TOOLS) then return true end
        end
        return false
    end
    -- what block i has been hurt with since the last look
    function K.readHit(i, B)
        local t = S.t
        local grow, taps, lost = 0, 0, 0
        local a, h = pin(DMG[i]), pin(HITS[i])
        if a then if B.dm and a > B.dm then grow = a - B.dm end; B.dm = a end
        if h then if B.hits and h > B.hits then taps = h - B.hits end; B.hits = h end
        local hp = call(B.e, "getHealth")
        if fin(hp) then
            if B.last == nil then firstLook(B, hp)
            elseif hp < B.last - 0.002 / S.hpUnit.unit then
                lost = (B.last - hp) * S.hpUnit.unit
                BUD.n = BUD.n + 1
                ecall(B.e, "setHealth", B.base)
                local h2 = call(B.e, "getHealth")            -- (what it really is now: the next look counts from there)
                B.last = fin(h2) and h2 or hp
            else B.last = hp end
        end
        if grow > 0 or lost > 0 or taps > 0 then B.wT = t
        elseif t - B.wT > 0.7 then B.sa, B.sb, B.used = 0, 0, 0; return 0 end
        B.sa, B.sb = B.sa + grow, B.sb + lost
        local dmg = max(B.sa, B.sb) - B.used
        if dmg <= 0 and taps <= 0 then return 0 end
        -- (a burn, not a hit? asked right now, so not even the first lick of a flame counts)
        if dmg <= CONFIG.FIRE_PROOF and t - B.hotT >= 1 and K.isHot(B.e) then B.hotT = t; K.onFire(B.e, "one of his blocks") end
        local fast = S.walker and abs(S.walker.vx) > 3.5
        local per = dmg / max(1, taps)                       -- (a body that rubs against him makes many small hits: each one counts)
        local least = fast and CONFIG.HIT_TOUCH or 0
        -- something slow next to him only leans on him: its little bumps are no hits. (But if something struck him just now, or
        -- came at him fast, or it is a saw, then every bit counts)
        local struck = t - S.blowT < 0.4 or t - S.fastT < 0.4
        if not struck and per < CONFIG.HIT_RUN and touched(i, B) and not toolAt(i) then least = fast and CONFIG.HIT_RUN or CONFIG.HIT_TOUCH end
        local ram = t - S.ramT + 0.2                         -- (since he shot along somewhere)
        if t < S.hitFrom or t < B.ownT or ram < CONFIG.DASH_SAFE or (ram < 0.5 and per < CONFIG.HIT_RUN) or per < least or (dmg <= CONFIG.FIRE_PROOF and t - B.hotT < 1) then
            B.used = max(B.sa, B.sb)                         -- (his own doing, or only a touch: not counted)
            return 0
        end
        if dmg >= CONFIG.HIT_IGNORE then
            B.used = B.used + dmg
            S.realHit = true
            return dmg
        end
        -- hits, but the game gives no damage for them: they count a little, until it has shown once that it does give damage
        -- (a blow he felt himself has already been counted: 15c)
        if taps > 0 and (not S.realHit or t - S.fastT < 0.4) and t - S.blowT > 0.5 and t - B.tapT > 0.4 then
            B.tapT = t
            B.used = B.used + CONFIG.HIT_LEAST
            return CONFIG.HIT_LEAST
        end
        return 0
    end
    -- one sensor a second: if somebody switched it off, it is switched on again
    function K.sensorCare()
        local n = seqLen(CONFIG.HITBOX)
        local id = devId(K.SENSOR[floor(S.frame / 30) % n + 1])
        if id and mechanic and mechanic.getActivation then
            BUD.n = BUD.n + 1
            local ok, v = pcall(mechanic.getActivation, id)
            if ok and (v == 0 or v == false) then mact(id, true) end
        end
    end
    -- one of his own sabers flies from (x, y) along (ux, uy), so far: the blocks it passes near do not count what it does
    function K.ownBlade(x, y, ux, uy, far, half)
        S.bladeT = S.t
        for i = 1, seqLen(CONFIG.HITBOX) do
            local B = S.hb[i]
            if B and B.x then
                local k = clamp((B.x - x) * ux + (B.y - y) * uy, 0, far)
                local dx, dy = B.x - x - ux * k, B.y - y - uy * k
                if sqrt(dx * dx + dy * dy) < half + (B.len or 1) * 0.5 then B.ownT = S.t + CONFIG.BLADE_LIFE + 0.2 end
            end
        end
    end
end
---------------------------------------------------------------------
-- 15c. BLUNT BLOWS: fists, kicks, bats, hammers, things that are thrown or fall on him, a car. The game wears a block down
--      when a bullet hits it, but gives little or nothing for something blunt. So he feels those himself, the way working
--      creature saves do: the game tells him what bumped into one of his blocks, and how fast that thing came AT him and how
--      heavy it is says how hard it was. (What hits him stops dead in that very moment, so whatever is near him is watched all
--      the time, and the speed it had just before is what counts.) Leaning on him, walking into him and being pushed along
--      are too slow to be a blow; and what he himself has just cut, thrown or holds still does not hurt him when it bumps into him.
---------------------------------------------------------------------
do
    local Q, nQ = {}, 0                                      -- what bumped into him since the last tick
    for i = 1, 8 do Q[i] = { id = 0, i = 1, vx = 0, vy = 0 } end
    local W, nW, AT = {}, 0, {}                              -- what is watched (id -> its record)
    local POOL, nPOOL = {}, 0                                -- (records that are free again: no new ones are made all the time)
    local pass, lastScan, nearI, farI = 0, nil, 0, 0
    local LAST, HARD, nLAST = {}, {}, 0                      -- when each body last struck him, and how hard
    local FELT = {}                                          -- the blocks that feel already
    local LIMBS = { "handf", "handb", "footf", "footb", "head" }
    -- called by the game itself: only noted here, judged in the next tick
    local function bump(other, i, real)
        if real then S.bumped = true end
        if nQ >= 8 then return end
        local id = idOf(other)
        if not id or id == 0 or S.own[id] then return end
        local vx, vy = getVel(toEntity(other))               -- (what it has left of its speed)
        if not real and vx == 0 and vy == 0 and not AT[id] then return end       -- (the ground under his walking block)
        nQ = nQ + 1
        local q = Q[nQ]
        q.id, q.i, q.vx, q.vy = id, i, vx, vy
    end
    local function feel(e, i, real)
        local id = e and e._id
        if not id or FELT[id] then return end
        FELT[id] = true
        BUD.n = BUD.n + 1
        local ok = pcall(function() e:subscribeCollisionEnter(function(other) pcall(bump, other, i, real) end) end)
        if not S.feelTold then
            S.feelTold = true
            log("[Outis] he feels what bumps into him: " .. (ok and "on" or "not in this version of the game (he watches it instead)"))
        end
    end
    local function watch(e, R, r, near)
        local id = e and e._id
        if not id then return end
        local w = AT[id]
        if not w then
            if nW >= 24 then return end
            if nPOOL > 0 then w = POOL[nPOOL]; POOL[nPOOL] = nil; nPOOL = nPOOL - 1 else w = {} end
            w.id, w.t, w.ap, w.apT, w.hot = id, -9, 0, -9, false
            nW = nW + 1; W[nW] = w; AT[id] = w
        end
        w.e, w.R, w.r, w.near, w.pass = e, R, r, near, pass
    end
    -- what is near enough to be watched: the trunk, hands, feet and head of livings; things; further off only whole bodies
    local function relist()
        pass = pass + 1
        local L, D = S.life, CONFIG.BLUNT_LOOK
        for rid, R in pairs(L.roots) do
            local d = R.d or 99
            if d < D[2] and not R.gone and not S.trance[rid] then
                watch(K.trunk(R), R, 0.16, d < D[1])
                if d < D[1] then
                    for j = 1, 5 do watch(K.partNamed(R, LIMBS[j]), R, 0.1, true) end
                end
            end
        end
        for _, O in pairs(L.objs) do
            local d = O.d or 99
            if d < D[2] and not O.gone then watch(O.core, O, min(O.r or 0.3, 0.35), d < D[1]) end
        end
        -- what has just come in and has not been looked at yet (a thing flying at him has no time for that)
        for j = 1, L.nFresh or 0 do
            local rid = L.fresh[j]
            if not L.roots[rid] and not L.objs[rid] then watch(ent(rid), nil, 0.3, not L.big[rid]) end
        end
        local i = 1
        while i <= nW do
            local w = W[i]
            if w.pass ~= pass then
                AT[w.id] = nil
                W[i] = W[nW]; W[nW] = nil; nW = nW - 1
                w.e, w.R = nil, nil
                nPOOL = nPOOL + 1; POOL[nPOOL] = w
            else i = i + 1 end
        end
    end
    -- how fast does it come AT him? (its best in the last quarter of a second is kept)
    local function look(w)
        local vx, vy = getVel(w.e)
        local R, x, y = w.R, nil, nil
        if R then x, y = R.x, R.y elseif vx ~= 0 or vy ~= 0 then x, y = getPos(w.e) end
        local dx, dy = S.A.x - (x or S.A.x), S.A.y + 0.9 - (y or S.A.y)
        local d, v = sqrt(dx * dx + dy * dy), sqrt(vx * vx + vy * vy)
        local ap = (d > 0.3) and (vx * dx + vy * dy) / d or v
        if ap > 0.3 * v then ap = max(ap, 0.8 * v) end       -- (a bat is swung in an arc: it never flies straight at his middle)
        w.t, w.hot = S.t, ap > CONFIG.BLUNT_SLOW
        if ap >= w.ap or S.t - w.apT > 0.25 then w.ap, w.apT = ap, S.t end
        if ap > CONFIG.BLUNT_SPEED and d < CONFIG.BLUNT_LOOK[1] and S.t - (R and R.mineT or -9) > CONFIG.BLUNT_MINE then S.fastT = S.t end
    end
    -- which of his blocks is within r of (x, y)?
    local function blockAt(x, y, r)
        for i = 1, seqLen(CONFIG.HITBOX) do
            if S.hb[i] and K.gapTo(i, x, y) < r then return i end
        end
        return nil
    end
    -- a thing (id) bumped into block i with (vx, vy) left of its speed: was it a blow, and how hard? (guess: the game has not told
    -- him so, he only sees it at his block: then it must be a good deal faster)
    local function judge(id, i, vx, vy, guess)
        local rid, L = rootIdOf(id), S.life
        if not rid or S.own[rid] or S.trance[rid] then return end
        local R = L.roots[rid] or L.objs[rid]
        if R and S.t - (R.mineT or -9) < CONFIG.BLUNT_MINE then return end
        if not R and S.t - S.bladeT < 1 then return end      -- (a piece his own sabers have just cut off)
        local v, w = 0, AT[id] or AT[rid]
        if w and S.t - w.apT < 0.3 then v = w.ap end
        if R and R.living then
            w = K.trunk(R); w = w and AT[w._id]              -- (a whole body thrown at him: its trunk is watched from further off)
            if w and S.t - w.apT < 0.3 then v = max(v, w.ap) end
        end
        -- he moves himself: what goes the same way may only be pushed along by him
        local Wk = S.walker
        local wx, wy = Wk and Wk.vx or 0, Wk and Wk.vy or 0
        local ws = sqrt(wx * wx + wy * wy)
        -- (what it has left of its speed says less: a body that is squeezed against him twitches. So that must be a good deal more)
        local rest = sqrt(vx * vx + vy * vy)
        if rest > 1.5 * CONFIG.BLUNT_SPEED and (ws < 0.7 or vx * wx + vy * wy < 0) then v = max(v, rest) end
        local e = ent(id)
        -- it was not even near him half a second ago: it came fast. (If it hardly moves, it is the ground, a wall, or it has just been
        -- put there; and livings are known from far off, so one he does not know has just been put there, too. Right after a charge
        -- everything around him is new to him)
        if v < CONFIG.BLUNT_SUDDEN and not (R and R.living) and ws < 0.7 and rest > 1 and L.seen and S.t - (L.fullT or -9) > 1 and S.t - S.ramT > 1 then
            local sn = L.seen[rid]
            if (sn == nil or L.scanN - sn >= 2) and not containsAny(K.nameOf(e), CONFIG.BODY_WORDS) then v = CONFIG.BLUNT_SUDDEN end
        end
        if v < CONFIG.BLUNT_SLOW + 0.5 * ws then return end
        local m = call(e, "getMass")
        if not (fin(m) and m > 0) then m = 1 end
        local least = CONFIG.BLUNT_SPEED
        if R and R.living then m = clamp(m, 1, 3)            -- (a fist has an arm behind it)
        elseif m > 1 then least = max(CONFIG.BLUNT_SLOW, least / m ^ 0.4) end
        if v < least * (guess and 1.4 or 1) + 0.5 * ws then return end
        local nm = K.nameOf(e)
        if containsAny(nm, CONFIG.BLUNT_NOT) then return end
        local dmg = CONFIG.BLUNT_DAMAGE * min(v, CONFIG.BLUNT_FAST) * min(m, CONFIG.BLUNT_HEAVY[2]) ^ CONFIG.BLUNT_HEAVY[1]
        -- the same blow still? Then only what it is harder than before
        local t0, more = LAST[rid], dmg
        if t0 and S.t - t0 < CONFIG.BLUNT_GAP then
            more = dmg - HARD[rid]
            if more <= 0 then return end
        else
            if not t0 then
                if nLAST >= 40 then LAST, HARD, nLAST = {}, {}, 0 end
                nLAST = nLAST + 1
            end
            LAST[rid] = S.t
        end
        HARD[rid] = dmg
        -- (if the game has just told of this hit as well, it counts once: as the bigger of the two)
        local B = S.hb[i]
        if B then
            if B.gD > 0 and S.t - B.gT < 0.35 then
                local k = min(more, B.gD)
                more = more - k; B.gD = B.gD - k
            end
            if S.t - B.bT > 0.4 then B.bD = 0 end
            B.bT, B.bD = S.t, B.bD + more
        end
        S.blowT = S.t
        if more < 0.5 then return end
        if S.t - (S.blowLogT or -9) > 0.8 then
            S.blowLogT = S.t
            log(string.format("[Outis] a blow: %s, %.0f metres a second, weight %.1f", nm, v, m))
        end
        K.hurtSelf(more, i, (getPos(e)))
    end
    function K.blowStep()
        if not CONFIG.HURT_BLUNT then nQ = 0; return end
        if S.frame % 15 == 3 then                            -- (new blocks get their feeling, too)
            for i = 1, seqLen(CONFIG.HITBOX) do
                if S.hb[i] and S.hbReady then feel(S.hb[i].e, i, true) end
            end
            if S.walker then feel(S.walker.e, 1, false) end
        end
        if S.down or S.hidden or S.hitFrom == 0 or S.t < S.hitFrom or not S.A.x then nQ = 0; return end
        if S.life.scanN ~= lastScan then lastScan = S.life.scanN; relist() end
        if S.t - S.ramT >= 0.3 then                          -- (what he runs into himself is no blow)
            for k = 1, nQ do
                local q = Q[k]
                judge(q.id, q.i, q.vx, q.vy)
                if S.down then break end
            end
        end
        nQ = 0
        if nW == 0 or S.down or over() then return end
        -- the looks of this tick: what comes fast is looked at every time, the rest in turn (near things often, far ones seldom)
        local left = CONFIG.BLUNT_LOOKS
        for i = 1, nW do
            local w = W[i]
            if w.hot and left > 1 then
                look(w); left = left - 1
                -- (as long as the game has not told him of a single bump, he checks for himself whether it has reached him)
                if not S.bumped and w.ap >= CONFIG.BLUNT_SLOW and S.t - w.apT < 0.1 and S.t - S.ramT >= 0.3 then
                    local x, y = getPos(w.e)
                    local at = x and blockAt(x, y, w.r + 0.1 + min(w.ap, 20) * S.dt * 0.5)
                    if at then
                        judge(w.id, at, 0, 0, true)
                        if S.down then return end
                    end
                end
            end
        end
        local far = false
        for _ = 1, nW do
            nearI = nearI % nW + 1
            local w = W[nearI]
            if w.near and w.t ~= S.t then
                look(w); left = left - 1
                if left <= 0 then break end
            elseif not w.near then far = true end
        end
        if far then
            for _ = 1, nW do
                farI = farI % nW + 1
                local w = W[farI]
                if not w.near and w.t ~= S.t then look(w); break end
            end
        end
    end
end


---------------------------------------------------------------------
-- 16. TARGETS: a living's parts by name (Head, UpperBody ...), read once per part
---------------------------------------------------------------------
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
function K.trunk(R)
    return K.partNamed(R, "upperbody") or K.partNamed(R, "middlebody") or K.partNamed(R, "torso") or K.partNamed(R, "body") or R.core
end
function K.headOf(R) return K.partNamed(R, "head") or R.core end
-- the living to go for: the nearest in front, then behind (it turns round). A loose piece of a body only if there
-- is no whole one, and one that is surely dead only if there is nobody else (alive: never a dead one)
function K.findTarget(range, alive)
    local best, bc = nil, 1e9
    for _, R in pairs(S.life.roots) do
        if R.x and not R.gone and not R.eaten and not (alive and R.dead) and abs(R.y - S.A.y - 1.0) < 3.5 then
            local dx = (R.x - S.A.x) * S.face
            local c = abs(dx)
            if c < range then
                c = c + ((dx > -0.5) and 0 or 100) + (R.piece and 300 or 0) + (R.dead and 1000 or 0)
                if c < bc then best, bc = R, c end
            end
        end
    end
    return best
end
-- where a living is now (its trunk), asked from the game at most once a tick
function K.aimAt(R)
    if not R then return nil end
    local P = K.trunk(R)
    local x, y = partPos(P)
    if x then R.x, R.y = x, y end
    return x, y, P
end
function K.faceTo(x)
    if x and S.A.x and abs(x - S.A.x) > 0.2 then S.wantFace = (x >= S.A.x) and 1 or -1 end
end

---------------------------------------------------------------------
-- 17. REAL BLADES: the game's own swords (for his light cuts) and Energy Sabers (for the heavy ones), spawned hidden and parked high above, then driven
--     through what he hits: real wounds, real bleeding, and the game's own loud sound of it. Only a few of them exist at a time (BLADE_POOL)
---------------------------------------------------------------------
function K.bladesInit()
    if S.blades then return end
    S.blades = { ready = {}, live = {}, asked = {} }
end
function K.bladeAsk(alias)
    if not (spawn and spawn.create) or not S.A.x then return end
    local B = S.blades
    B.asked[alias] = (B.asked[alias] or 0) + 1
    BUD.n = BUD.n + 1
    local ok, id = pcall(spawn.create, alias, S.A.x, S.A.y + CONFIG.PARK_Y + 6)
    if ok then S.req[seqLen(S.req) + 1] = { kind = "blade", id = id, alias = alias, t0 = S.t }
    else B.asked[alias] = B.asked[alias] - 1; B.failed = (B.failed or 0) + 1 end
end
function K.bladeTake(alias, e)
    local B = S.blades
    if not B then return end
    B.asked[alias] = max(0, (B.asked[alias] or 1) - 1)
    S.own[e._id] = true
    BUD.n = BUD.n + 5
    ecall(e, "freeze", 1)
    ecall(e, "setCollisionEnabled", 0)
    ecall(e, "setGravityScale", 0)
    ecall(e, "setDraggable", 0)
    ecall(e, "setVisible", 0)
    if CONFIG.SABER_SWITCH and string.find(alias, "saber") then BUD.n = BUD.n + 1; ecall(e, "activate", 0) end
    B.ready[alias] = B.ready[alias] or {}
    local L = B.ready[alias]
    L[seqLen(L) + 1] = e
    if not B.said then
        B.said = true
        log("[Outis] real blades ready (the game's own " .. CONFIG.BLADE .. " and " .. CONFIG.BLADE_LIGHT .. ")")
    end
end
-- a real blade from (x0, y0) through (x1, y1): tip first (a thrust), or with sweep edge first across
-- the line (a cut, as a slash passes). alias: which of the two (without it: the heavy one)
function K.bladeFire(x0, y0, x1, y1, sweep, alias)
    alias = alias or CONFIG.BLADE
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
    local back, speed = CONFIG.SABER_BACK, CONFIG.SABER_SPEED
    local sx, sy = x1 - ux * back, y1 - uy * back
    -- its picture points up: the tip turned to the target, or the blade across the way it moves
    local a = math.deg(atan2(-ux, uy)) + CONFIG.BLADE_TIP + (sweep and 90 or 0)
    BUD.n = BUD.n + 5
    ecall(e, "setPosition", sx, sy)
    ecall(e, "setAngle", a)
    ecall(e, "setCollisionEnabled", 1)
    ecall(e, "freeze", 0)
    if CONFIG.SABER_SWITCH and string.find(alias, "saber") then BUD.n = BUD.n + 1; ecall(e, "activate", 1) end
    setVel(e, ux * speed, uy * speed)
    K.ownBlade(sx, sy, ux, uy, speed * CONFIG.BLADE_LIFE, 0.8)          -- (what it does to his own blocks is no hit)
    B.live[seqLen(B.live) + 1] = { e = e, t0 = S.t }
    B.fired = (B.fired or 0) + 1
    return true
end
function K.bladesStep()
    if not CONFIG.REAL_BLADES then return end
    if not S.blades and not (S.act or S.life.n > 0) then return end       -- (the first ones: as soon as somebody is there)
    K.bladesInit()
    local B = S.blades
    for i = seqLen(B.live), 1, -1 do
        local Lv = B.live[i]
        if S.t - Lv.t0 >= CONFIG.BLADE_LIFE then
            BUD.n, S.n.mine = BUD.n + 1, (S.n.mine or 0) - 1; ecall(Lv.e, "delete")
            removeAt(B.live, i)
        end
    end
    if (B.failed or 0) > 6 or S.t < (B.askT or 0) or over() then return end
    -- (the kind of which more are missing is asked for)
    local a, b = CONFIG.BLADE, CONFIG.BLADE_LIGHT
    local na = CONFIG.BLADE_POOL[1] - seqLen(B.ready[a]) - (B.asked[a] or 0)
    local nb = (b == a) and 0 or CONFIG.BLADE_POOL[2] - seqLen(B.ready[b]) - (B.asked[b] or 0)
    if na <= 0 and nb <= 0 then return end
    B.askT = S.t + CONFIG.BLADE_GAP
    K.bladeAsk((na >= nb) and a or b)
end
-- something the chip asked the game to make has arrived (first = nil: the game could not make it)
function K.arrived(requestId, first)
    local q = S.req
    local k = nil
    for i = 1, seqLen(q) do if q[i].id ~= nil and q[i].id == requestId then k = i; break end end
    if not first then
        if not k then return end
        local Rq, B = q[k], S.blades
        removeAt(q, k)
        if Rq.kind == "blade" and B then
            B.asked[Rq.alias] = max(0, (B.asked[Rq.alias] or 1) - 1); B.failed = (B.failed or 0) + 1
        end
        return
    end
    if not k then
        -- (the game gave it another number: it is what was asked for, if only one kind of thing was)
        k = 1
        for i = 2, seqLen(q) do if q[i].kind ~= q[1].kind or q[i].slot ~= q[1].slot then k = 0 end end
    end
    local Rq = q[k]
    if not Rq then
        -- nobody asked for it (an old request): it is put away
        if first then BUD.n = BUD.n + 1; ecall(first, "delete") end
        return
    end
    removeAt(q, k)
    S.n.mine, S.n.mineT = (S.n.mine or 0) + 1, S.t          -- (one more thing on the map that is his; one less when he throws a blade away)
    if Rq.kind == "hb" or Rq.kind == "spare" then
        local have = S.spare
        if Rq.kind == "hb" then have = S.hb[Rq.slot] and S.hb[Rq.slot].e end
        if have and isValid(have) then BUD.n, S.n.mine = BUD.n + 1, S.n.mine - 1; ecall(first, "delete")       -- (there is one already)
        else
            S.made[first._id] = first
            if Rq.kind == "hb" then K.hbTake(Rq.slot, first) else K.spareSet(first) end
        end
        return
    end
    if Rq.kind == "blade" then K.bladeTake(Rq.alias, first); return end
end

---------------------------------------------------------------------
-- 18. YOUR PANEL: the joystick and the buttons (read through the game's UI controller). It is made of four: the biggest one in a save that is known to run has twelve things on it
---------------------------------------------------------------------
-- els: name of a thing -> its id; at: its id -> on which of the panels it is; got: this panel has been read
local PAD = { els = {}, at = {}, got = {}, err = {}, t = -99, tries = 0, n = 0, bad = 0, all = false, mute = false, joy = nil }
-- he switches every part of it on by himself, a few times in the first seconds (a save with several panels may come up with only the first one open), and later whenever one says that it is off
do
    local n, at = 0, -99
    function K.padWake()
        local W, N = CONFIG.PAD_ON, seqLen(CONFIG.PAD_INPUTS)
        local first = n < W[2] * N
        local gap = first and W[1] / N or W[3]
        if S.real >= at and S.real - at < gap then return end
        n, at = n + 1, S.real
        local id = devId(CONFIG.PAD_INPUTS[(n - 1) % N + 1])
        if not id then return end
        if not first then
            if not (mechanic and mechanic.getActivation) then return end
            BUD.n = BUD.n + 1
            local ok, v = pcall(mechanic.getActivation, id)
            if not ok or not (v == 0 or v == false) then return end
        end
        mact(id, true)
        call(ent(id), "activate", 1)
    end
end
function K.padElements()
    if PAD.all or S.t - PAD.t < (PAD.tries < 20 and 0.25 or 3) then return end
    PAD.t, PAD.tries = S.t, PAD.tries + 1
    local UI = uicontrol or UIControl
    if type(UI) ~= "table" or type(UI.getElements) ~= "function" then return end
    -- (one of them at a time, so that not everything falls into one step: the next one follows with the next step)
    local missing, read = 0, false
    for p = 1, seqLen(CONFIG.PAD_INPUTS) do
        if not PAD.got[p] and read then missing = missing + 1
        elseif not PAD.got[p] then
            local id, ok, list = devId(CONFIG.PAD_INPUTS[p]), false, nil
            if id then ok, list = pcall(UI.getElements, id) end
            local n = (ok and type(list) == "table") and min(seqLen(list), 64) or 0
            for i = 1, n do
                local v = list[i]
                if type(v) == "string" then
                    local nm, typ, eid = string.match(v, "^([^|]*)|([^|]*)|([^|]*)")
                    if nm then
                        local key = (eid and eid ~= "") and eid or nm
                        PAD.els[string.upper(nm)], PAD.at[key] = key, p
                        local tl = string.lower((typ or "") .. " " .. nm)
                        if string.upper(nm) == CONFIG.JOY_NAME then PAD.joy = key
                        elseif string.find(tl, "joy", 1, true) or string.find(tl, "stick", 1, true) then PAD.joy = PAD.joy or key end
                    end
                end
            end
            if n > 0 then PAD.got[p], PAD.n, read = true, PAD.n + n, true else missing = missing + 1 end
        end
    end
    PAD.all = missing == 0
    if read and not PAD.all then PAD.t = -99; return end
    if PAD.all or PAD.tries == 20 then log("[Outis] your panel: " .. PAD.n .. " controls found" .. (PAD.all and "" or ", " .. missing .. " of its parts are missing")) end
end
function K.padValue(el, gate)
    local UI = uicontrol or UIControl
    local p = el and PAD.at[el]
    local id = p and (PAD.err[p] or 0) < 5 and devId(CONFIG.PAD_INPUTS[p])
    if not id or type(UI) ~= "table" or type(UI.getValue) ~= "function" then return nil end
    BUD.n = BUD.n + 1
    local ok, a, b = pcall(UI.getValue, id, el, gate)
    if not ok then
        PAD.err[p] = (PAD.err[p] or 0) + 1
        if PAD.err[p] == 5 then log("[Outis] part " .. p .. " of your panel cannot be read: its buttons are off") end
        return nil
    end
    if PAD.err[p] then PAD.err[p] = nil end
    return a, b
end
-- the script writes something on one of its things: a text, a colour, whether it is shown. (If the game doesn't take it five times it is left alone from then on)
-- can this thing be written to? (the part of your panel it is on has been read, and the game has not refused it)
function K.padHas(name) return PAD.els[CONFIG.BUTTON_NAMES[name]] ~= nil and not PAD.mute end
function K.padMute() return PAD.mute and true or false end
function K.padSet(name, gate, v)
    local UI = uicontrol or UIControl
    local el = PAD.els[CONFIG.BUTTON_NAMES[name]]
    local id = el and not PAD.mute and devId(CONFIG.PAD_INPUTS[PAD.at[el]])
    if not id or type(UI) ~= "table" or type(UI.setValue) ~= "function" then return false end
    BUD.n = BUD.n + 1
    local ok, why = pcall(UI.setValue, id, el, gate, v)
    if ok and why ~= 0 and why ~= false then PAD.bad = 0; return true end          -- (0: the game says no)
    PAD.bad = PAD.bad + 1
    if PAD.bad == 1 then log("[Outis] the panel does not take \"" .. gate .. "\": " .. tostring(why)) end
    PAD.mute = PAD.bad >= 5
    return false
end
-- HOW WIDE THE GAME WRITES A TEXT, in sizes of its letters. (Measured in the real game: all of its letters are broad and equally wide, only I, 1, the stroke and the dot are narrow)
function K.wide(text)
    local n = -0.15
    for i = 1, string.len(text) do
        local c = string.byte(text, i)
        n = n + ((c == 73 or c == 49 or c == 47 or c == 46) and 0.53 or c == 32 and 0.48 or 0.84)
    end
    return n
end
-- the size with which it fits into so much room (units of the screen), at most this one
function K.fit(text, most, room) return clamp(floor(2 * room / max(0.1, K.wide(text))) / 2, 6, most) end
function K.pressed(name)
    local v = K.padValue(PAD.els[CONFIG.BUTTON_NAMES[name]], "Button is down")
    local down = (fin(v) and v > 0.5) or v == true
    local was = S.buttons[name] == true
    S.buttons[name] = down
    return down and not was
end
local function stickValue()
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
-- IS YOUR THUMB ON IT? When you let go, the stick on the screen jumps back to the middle, but the game goes on telling the last direction (seen in the real game: he walked on for
-- eight seconds). So it only counts while (1) the stick itself says that it is held, and (2) a finger is down that came down on a stick or a button. Each of the two is only believed
-- once it has been seen working; if neither can be had, (3) the very same value for JOY_STALE seconds means that it was let go
do
    local Th = { x = 0, y = 0, same = 0, seen = false, off = false, lies = 0, good = 0, bad = 0, on = false }
    S.thumb = Th
    local function held(v) return v == true or (fin(v) and v > 0.5) end
    local function finger()                                 -- true: there is such a finger, false: there is none, nil: the game does not tell
        local I = input
        if type(I) ~= "table" or type(I.touchCount) ~= "function" then return nil end
        BUD.n = BUD.n + 1
        local ok, n = pcall(I.touchCount)
        if not ok or not fin(n) then return nil end
        if n < 1 then                                       -- (a mouse is no finger)
            if type(I.pointerDown) ~= "function" then return nil end
            BUD.n = BUD.n + 1
            local ok2, d = pcall(I.pointerDown)
            return ok2 and held(d)
        end
        if type(I.touchStartedOverUI) ~= "function" then return true end
        for i = 1, min(n, 5) do
            BUD.n = BUD.n + 1
            local ok2, u = pcall(I.touchStartedOverUI, i)
            if not ok2 or held(u) then return true end
        end
        return false
    end
    function K.stick()
        local x, y = stickValue()
        if x == 0 and y == 0 then
            Th.x, Th.y, Th.same, Th.on = 0, 0, 0, false
            if not Th.off and S.frame % 40 == 9 then local a = K.padValue(PAD.joy, "Joystick Activation"); Th.off = fin(a) and a < 0.5 or a == false end
            return 0, 0
        end
        local moves = abs(x - Th.x) + abs(y - Th.y) > 0.002
        Th.x, Th.y = x, y
        Th.same = moves and 0 or Th.same + S.dt
        Th.on = false
        local a, on = K.padValue(PAD.joy, "Joystick Activation"), false
        if held(a) then on, Th.seen, Th.lies = true, true, 0
        else
            if fin(a) or a == false then Th.off = true end
            if Th.seen then
                if moves then Th.lies = Th.lies + 1 end     -- (it moves and says that nobody holds it: that is not to be believed)
                if Th.lies < 8 then return 0, 0 end
            end
        end
        local f = finger()
        if moves and f ~= nil then if f then Th.good = min(Th.good + 1, 200) else Th.bad = min(Th.bad + 1, 200) end end
        local sure = Th.good > 5 and Th.bad * 8 < Th.good
        if f == false and sure then return 0, 0 end
        if Th.same > CONFIG.JOY_STALE and not (on and Th.off) and not (f and sure) then return 0, 0 end
        Th.on = true
        return x, y
    end
end
