---------------------------------------------------------------------
-- 6. WHO AND WHAT IS AROUND ITS USER: livings and things, each grouped by body. Never its user, its own pieces, devices,
--    the ground, or the hidden pictures of other chips.
--    Livings come from the game's Living trigger and, when that shows nobody, from a look over the whole map; a living once
--    found is followed for as long as it exists. Things come from a plain trigger round its user.
---------------------------------------------------------------------
do
    local TRIGS = { { pin = "living_trigger", size = "TRIG_LIVING" }, { pin = "all_trigger", size = "TRIG_ALL" } }
    -- the triggers ride with its user: one of the two each tick, always a few centimetres back or forth, also while it
    -- stands still (such a trigger notices who has come in as it is moved)
    -- the middle of its world: its user (or itself, while it has none)
    function K.mid()
        local u = S.user
        if u and u.x then return u.x, u.y end
        return S.A.x, S.A.y
    end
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
        local ux, uy = K.mid()
        if fin(ux) and fin(uy) then
            local w = (floor(S.frame / 2) % 2 == 0) and CONFIG.TRIG_WIGGLE or -CONFIG.TRIG_WIGGLE
            call(ent(id), "setPosition", ux + w, uy + (CONFIG[T.size][3] or 0))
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
            DEVPINS = { "living_trigger", "all_trigger", CONFIG.CHIP_INPUT, CONFIG.PAD_INPUT }
            for i = 1, seqLen(CONFIG.SYNTH_INPUTS) do DEVPINS[seqLen(DEVPINS) + 1] = CONFIG.SYNTH_INPUTS[i] end
        end
        for i = 1, seqLen(DEVPINS) do
            if devId(DEVPINS[i]) == id then return true end
        end
        return false
    end
    -- hidden pictures that another chip (The Gold, Verity, the Horsemen ...) has claimed are never touched
    local function claimed(id)
        for k, v in pairs(shared) do
            if type(v) == "table" and type(k) == "string" and k ~= "dustdevil_claims" and string.find(k, "_claims", 1, true) then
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
    -- what is this body? "living", "obj" (a loose thing), "never", or a time to ask again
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
            local mx = K.mid()
            local c0 = (x and mx and abs(x - mx) or 99) + (piece and 50 or 0)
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
            log("[Dust Devil] it senses a living (" .. way .. "); it knows of " .. L.n .. " now")
        end
    end
    -- THE WHOLE MAP, looked through a few things a tick: now and then while it knows of no living, and at once when a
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
                    read = read + 1                         -- (its own pictures do not count)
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
                            -- (things it does not know yet)
                            if k == 2 and L.nFresh < 8 and (c ~= "never" or L.big[rid] and bigs < 3) then
                                if c == "never" then bigs = bigs + 1 end
                                L.nFresh = L.nFresh + 1; L.fresh[L.nFresh] = rid
                            end
                            if c == nil then L.ncls = (L.ncls or 0) + 1 end
                            -- (a body in the living list is a living, whatever it looked like before)
                            if type(c) == "number" and S.t >= c or c == "obj" and (k == 1 or (L.nObj or 0) < CONFIG.MAX_OBJS) then c = nil end
                            -- (in the middle of a move nobody new is looked at closely, unless it knows of nobody)
                            if (c == nil or c == "living") and checks < CONFIG.CLASSIFY_PER_SCAN and not (S.act and L.n > 0) then
                                checks = checks + 1
                                if c == nil then c, parts, size = K.classify(rid, k == 1); cls[rid] = c
                                else parts = nil; local _; _, parts = collectParts(ent(rid), CONFIG.MAX_PARTS) end
                                if c == "living" and parts then
                                    L.objs[rid] = nil
                                    addLiving(rid, parts, (k == 1) and "the living trigger" or "the trigger near its user")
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
    -- same part has shown more than 0 before. (And dead never stops a power: it only prefers the others.)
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
                    if x and (X.d or 99) < CONFIG.THREAT_RANGE + 1 then K.flying(X, x, y) end
                    if X.living then
                        X.look = (X.look or 0) + 1
                        if X.look % 3 == 1 then vital(X) end
                    end
                end
            end
        end
        local ux, uy = K.mid()                              -- (d: how far each is from its user)
        if not (fin(ux) and fin(uy)) then return end
        for _, R in pairs(L.roots) do
            if R.x and not R.gone then R.d = sqrt((R.x - ux) ^ 2 + (R.y - uy) ^ 2) end
        end
        for _, O in pairs(L.objs) do
            if O.x then O.d = sqrt((O.x - ux) ^ 2 + (O.y - uy) ^ 2) end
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
-- 7. DAMAGE, HOLDING, THROWING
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
    if not light then R.mineT = S.t end                      -- (its own doing)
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
---------------------------------------------------------------------
-- 8. EFFECTS: one picture each, taken from a small pool and given back. The game hears about each one in turns: its size one
--    time, its colour the next; and only while the tick's call budget lasts (the stand itself always comes first).
---------------------------------------------------------------------
local FXN = 0
-- an effect's optional settings: X() fills one shared table just before fx() reads it, so nothing new
-- is made for each of them (the game warns about chips that make garbage quickly: MEMORY OVERLOAD)
local XT = {}
local function X(col, a0, spin, flip, drag)
    XT.col, XT.a0, XT.spin, XT.flip, XT.drag = col, a0, spin, flip, drag
    return XT
end
local WHITE = { 1, 1, 1 }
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
-- moves a list of effects: grav pulls down (negative: it rises), grow = how much bigger by the end,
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

-- the pictures of its powers: the star of a blow, a ring, dust, splinters, blood, and your kanji
local TINT_WIND, TINT_TEAL, TINT_HOT, TINT_COPPER = { 1, 0.95, 0.85 }, { 0.45, 1, 0.92 }, { 1, 0.75, 0.5 }, { 1, 0.62, 0.34 }
K.TINT_WIND, K.TINT_TEAL, K.TINT_HOT, K.TINT_COPPER = TINT_WIND, TINT_TEAL, TINT_HOT, TINT_COPPER
function K.star(x, y, size)
    if seqLen(S.pool.star) == 0 then recycleOldest(S.stars) end
    return fx(S.stars, "star", x, y, rand(0, 360), size, size, rand(0.12, 0.18), 0, 0, X(nil, 1))
end
function K.ring(x, y, w, col, life, flat)
    if seqLen(S.pool.ring) == 0 then recycleOldest(S.rings) end
    return fx(S.rings, "ring", x, y, 0, w, w * (flat or 1), life or 0.35, 0, 0, X(col or TINT_WIND, 0.9))
end
function K.dustAt(x, y, n, size, spread, dir)
    for _ = 1, n do
        local w = size * rand(0.7, 1.25)
        if not fx(S.dust, "dust", x + rand(-0.2, 0.2), y + rand(-0.05, 0.12), rand(0, 360), w, w * 0.83, rand(0.4, 0.75),
                  (dir or 0) * rand(0.5, 2) + rand(-1, 1) * (spread or 1), rand(0.2, 1.1), X(TINT_WIND, 0.75, rand(-90, 90), nil, 2)) then return end
    end
end
function K.shardsAt(x, y, n, col, speed)
    for _ = 1, n do
        local w = rand(0.09, 0.2)
        if not fx(S.shards, "shard", x, y, rand(0, 360), w, w, rand(0.35, 0.65), rand(-1, 1) * (speed or 4), rand(0.5, 1) * (speed or 4),
                  X(col or TINT_COPPER, 1, rand(-700, 700))) then return end
    end
end
local BLOODS, KANJIS = { "blood1", "blood2", "blood3", "blood4" }, { "kanji1", "kanji2", "kanji3", "kanji4", "kanji5" }
function K.bleed(x, y, n, dir, size)
    if not CONFIG.BLOOD_ON then return end
    for _ = 1, n do
        local kind = BLOODS[math.random(1, 4)]
        local w = CONFIG.BLOOD_SIZE * (size or 1) * rand(0.6, 1.2)
        fx(S.drops, kind, x + rand(-0.1, 0.1), y + rand(-0.1, 0.1), rand(0, 360), w, w, CONFIG.BLOOD_LIFE * rand(0.7, 1.2),
           (dir or 0) * rand(0.6, 2.6), rand(-0.3, 1.4), X(nil, 1))
    end
end
local lastKanji = 0
function K.kanjiAt(x, y, size, life, rise)
    if not CONFIG.KANJI_ON then return end
    local k = math.random(1, 5)
    if k == lastKanji then k = k % 5 + 1 end
    lastKanji = k
    local kind = KANJIS[k]
    local px = CONFIG.TEX_PX[kind]
    fx(S.kanji, kind, x, y, rand(-14, 14), size, size * px[2] / px[1], life or CONFIG.KANJI_LIFE, 0, rise or 0.55, X(nil, 1))
end
function K.effectsStep()
    local dt = S.dt
    fxStep(S.stars, dt, 0, 0.7, true, 1)
    fxStep(S.rings, dt, 0, 2.2, true, 1)
    fxStep(S.drops, dt, 7, 0.6, true, 2)
    fxStep(S.shards, dt, 13, 0, false, 1)
    fxStep(S.dust, dt, -0.4, 1.1, true, 2)
    fxStep(S.kanji, dt, 0, 0.18, true, 2)
    fxStep(S.orbs, dt, -0.8, -0.4, true, 3)
end
-- the screen shakes for a moment (never while the camera follows something), and is always put back exactly
function K.shake(power, time)
    if not CONFIG.SHAKE_ON or not (camera and camera.getPosition and camera.setPosition) then return end
    if camera.isFollowing then
        local ok, fol = pcall(camera.isFollowing)
        if ok and fol then return end
    end
    local Q = S.shk
    if not Q then
        Q = S.shkT or {}
        S.shkT, S.shk = Q, Q
        Q.x, Q.y = camPos(); Q.p = 0
    end
    Q.p, Q.till = max(power, Q.p), S.t + time
end
function K.shakeStep()
    local Q = S.shk
    if not Q then return end
    BUD.n = BUD.n + 1
    if S.t >= Q.till then pcall(camera.setPosition, Q.x, Q.y); S.shk = nil; return end
    local p = Q.p * clamp((Q.till - S.t) * 5, 0, 1)
    pcall(camera.setPosition, Q.x + rand(-p, p), Q.y + rand(-p, p))
end

---------------------------------------------------------------------
-- 9. PARTS OF A BODY, AND WHOM IT GOES FOR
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
    local B = R.byw
    if not B then B = {}; R.byw = B end
    local c = B[word]
    if c ~= nil then return c or nil end
    local found = false
    for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do
        local p = R.parts[i]
        if string.find(K.nameOf(p), word, 1, true) then found = p; break end
    end
    B[word] = found
    return found or nil
end
function K.trunk(R)
    return K.partNamed(R, "upperbody") or K.partNamed(R, "middlebody") or K.partNamed(R, "torso") or K.partNamed(R, "body") or R.core
end
function K.headOf(R) return K.partNamed(R, "head") or R.core end
-- the living to go for: the nearest to its user within `range`; one on the side it faces first, a loose piece of a body
-- only if there is no whole one, a surely dead one only if there is nobody else
function K.findTarget(range, alive)
    local best, bc = nil, 1e9
    local ux = K.mid()
    for _, R in pairs(S.life.roots) do
        if R.x and R.d and not R.gone and R.d <= range and not (alive and R.dead) then
            local c = R.d + (((R.x - ux) * S.face > -0.4) and 0 or 1.5) + (R.piece and 300 or 0) + (R.dead and 1000 or 0)
            if c < bc then best, bc = R, c end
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

-- 9a. DANGER: something near its user is asked how fast it moves; what comes at its user fast is a threat (for the guard)
local TH = {}
function K.flying(X, x, y)
    local ux, uy = K.mid()
    if not ux or S.t - (X.mineT or -99) < 1.2 then return end
    local vx, vy = getVel(X.core)
    local dx, dy = x - ux, y - uy
    local d = sqrt(dx * dx + dy * dy)
    if d < 0.05 then return end
    local close = -(vx * dx + vy * dy) / d
    local fast = X.living and CONFIG.RUSH_SPEED or CONFIG.THREAT_SPEED
    if close > fast and d < (X.living and CONFIG.RUSH_DIST or CONFIG.THREAT_RANGE) then
        TH.x, TH.y, TH.speed, TH.X, TH.t = x, y, close, X, S.t
        S.threat = TH
    end
end

---------------------------------------------------------------------
-- 10. REAL BLADES: hidden real spears of the game wait far above. One is driven through what a drill, a screw or a hard fist
--     hits, so the game itself makes the wound; a moment later it is taken away, and a new one is asked for.
---------------------------------------------------------------------
S.blades = { ready = {}, live = {}, asked = 0, failed = 0, fired = 0, askT = 0 }
function K.bladeTake(e)
    local B = S.blades
    B.asked = max(0, B.asked - 1)
    S.own[e._id] = true
    BUD.n = BUD.n + 5
    ecall(e, "freeze", 1); ecall(e, "setCollisionEnabled", 0); ecall(e, "setGravityScale", 0)
    ecall(e, "setDraggable", 0); ecall(e, "setVisible", 0)
    B.ready[seqLen(B.ready) + 1] = e
    if not B.said then B.said = true; log("[Dust Devil] real blades ready (the game's own " .. CONFIG.BLADE .. ")") end
end
-- from (x0, y0) through (x1, y1), tip first; never where its own user stands
function K.bladeFire(x0, y0, x1, y1)
    local B = S.blades
    if not CONFIG.REAL_BLADES or over() then return false end
    local dx, dy = x1 - x0, y1 - y0
    local d = sqrt(dx * dx + dy * dy)
    if d < 1e-3 then dx, dy, d = S.face, 0, 1 end
    local ux, uy = dx / d, dy / d
    local u = S.user
    if u and u.x then
        local ax, ay = u.x - x1, u.y - y1
        local along, off = ax * ux + ay * uy, abs(ay * ux - ax * uy)
        if along > -0.9 and along < CONFIG.BLADE_SPEED * CONFIG.BLADE_LIFE + 1 and off < 1.1 then return false end
    end
    local L, e = B.ready, nil
    while seqLen(L) > 0 and not e do
        local n = seqLen(L)
        local c = L[n]; L[n] = nil
        if isValid(c) then e = c end
    end
    if not e then return false end
    BUD.n = BUD.n + 4
    ecall(e, "setPosition", x1 - ux * CONFIG.BLADE_BACK, y1 - uy * CONFIG.BLADE_BACK)
    ecall(e, "setAngle", math.deg(atan2(-ux, uy)) + CONFIG.BLADE_TIP)         -- (its picture points up)
    ecall(e, "setCollisionEnabled", 1); ecall(e, "freeze", 0)
    setVel(e, ux * CONFIG.BLADE_SPEED, uy * CONFIG.BLADE_SPEED)
    B.live[seqLen(B.live) + 1] = { e = e, t0 = S.t }
    B.fired = B.fired + 1
    return true
end
function K.bladesStep()
    if not CONFIG.REAL_BLADES then return end
    local B = S.blades
    for i = seqLen(B.live), 1, -1 do
        if S.t - B.live[i].t0 >= CONFIG.BLADE_LIFE then
            BUD.n = BUD.n + 1; ecall(B.live[i].e, "delete"); removeAt(B.live, i)
        end
    end
    if not S.on or B.failed > 6 or S.t < B.askT or over() or not (spawn and spawn.create) then return end
    if seqLen(B.ready) + B.asked >= CONFIG.BLADE_POOL then return end
    B.askT = S.t + CONFIG.BLADE_GAP
    BUD.n = BUD.n + 1
    local ok, id = pcall(spawn.create, CONFIG.BLADE, S.A.x, S.A.y + CONFIG.PARK_Y)
    if ok and id and id ~= 0 then S.req[seqLen(S.req) + 1] = { kind = "blade", id = id, t = S.t }; B.asked = B.asked + 1
    else B.failed = B.failed + 1 end
end
-- something the chip asked the game to make has arrived (first = nil: the game could not make it)
function K.arrived(requestId, first)
    local q, k = S.req, nil
    for i = 1, seqLen(q) do if q[i].id == requestId or tostring(q[i].id) == tostring(requestId) then k = i; break end end
    if not k and first then                                  -- (another number: it is what was asked for, if only one kind was)
        k = 1
        for i = 2, seqLen(q) do if q[i].kind ~= q[1].kind then k = nil; break end end
    end
    local Rq = k and q[k]
    if not Rq then return end
    removeAt(q, k)
    if Rq.kind == "blade" then
        if first then K.bladeTake(first) else S.blades.asked = max(0, S.blades.asked - 1); S.blades.failed = S.blades.failed + 1 end
    elseif Rq.kind == "user" then
        if first and not S.user then K.userBind(first) end
    end
end
