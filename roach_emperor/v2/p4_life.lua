
---------------------------------------------------------------------
-- 7. LIVING THINGS: found a few at a time in the background, never the emperor himself
---------------------------------------------------------------------
-- other Roach chips on the map register their melon here, so they never eat each other
local function emperors()
    if type(shared) ~= "table" then return {} end
    if type(shared.roach_emperors) ~= "table" then shared.roach_emperors = {} end
    return shared.roach_emperors
end
local function registerEmperor()
    if S.t < (S.regT or 0) then return end
    S.regT = S.t + 0.5
    local E = emperors()
    if S.melon then E[S.key] = { rid = S.melon.rootId, t = S.t, form = S.form } else E[S.key] = nil end
end
local function isOwnRoot(rid)
    if S.own[rid] or (S.melon and S.melon.rootId == rid) then return true end
    if S.staff and S.staff.rid == rid then return true end
    for k, v in pairs(emperors()) do
        if k ~= S.key and type(v) == "table" and v.rid == rid and S.t - (v.t or -99) < 5 then return true end
    end
    return false
end
local function isDevice(id)
    if mechanic and mechanic.has then
        local ok, r = pcall(mechanic.has, id)
        if ok and (r == true or r == 1) then return true end
    end
    local UI = uicontrol or UIControl
    if type(UI) == "table" and UI.hasUIControl then
        local ok, r = pcall(UI.hasUIControl, id)
        if ok and (r == true or r == 1) then return true end
    end
    return false
end
local function wiredSet()
    if S.t < (S.wiredT or -1) and S.wired then return S.wired end
    S.wiredT, S.wired = S.t + 2, {}
    if type(inputs) == "table" and type(inputs.entity) == "table" then
        for _, v in pairs(inputs.entity) do
            local i = idOf(v)
            if i then S.wired[i] = true; S.wired[rootIdOf(i)] = true end
        end
    end
    return S.wired
end
local function sizeOf(e)
    local w, h = call(e, "getBaseSize")
    if fin(w) and fin(h) and w > 0 and h > 0 then
        local sx, sy = call(e, "getScale")
        sx = fin(sx) and abs(sx) or 1; sy = fin(sy) and abs(sy) or sx
        return w * sx, h * sy
    end
    return nil
end
-- what a thing is: "living", "prop" (a small loose object the roaches may eat) or false (left alone)
local function classify(rid, forceLiving)
    local e = ent(rid)
    if not isValid(e) or isOwnRoot(rid) or claims()[rid] or wiredSet()[rid] or isDevice(rid) then return false end
    local vis = call(e, "isVisible")
    if vis == false or vis == 0 then return false end
    local o = ord(e)
    if o and o >= 20000 then return false end                  -- a sprite carrier from some save
    local _, parts = collectParts(e, CONFIG.MAX_PARTS)
    local seen, hits, head = {}, 0, nil
    for i = 1, #parts do
        local n = string.gsub(lowName(parts[i]), "[^%a]", "")
        if not head and string.find(n, "head", 1, true) then head = parts[i] end
        for k = 1, #CONFIG.BODY_WORDS do
            local w = CONFIG.BODY_WORDS[k]
            if not seen[w] and string.find(n, w, 1, true) then seen[w] = true; hits = hits + 1 end
        end
    end
    local nm = lowName(e)
    if containsAny(nm, CONFIG.NEVER_PREY) then return false end   -- the game's roaches are on his side
    head = head or parts[1]                                    -- no part called "head": its main body counts
    -- the game's own Living trigger saw it: it is alive, whatever its parts are called
    local living = forceLiving or hits >= CONFIG.LIVING_MIN_PARTS
    if not living and #parts > 1 and containsAny(nm, CONFIG.LIVING_KEYWORDS) and not containsAny(nm, CONFIG.NOT_LIVING_KEYWORDS) then
        living = true
    end
    if living then return "living", parts, head end
    if not CONFIG.DISSOLVE_PROPS or #parts ~= 1 then return false end
    local dr = call(e, "isDraggable")
    if dr == false or dr == 0 then return false end
    local w, h = sizeOf(e)
    if not w or w > CONFIG.PROP_MAX_SIZE or h > CONFIG.PROP_MAX_SIZE then return false end
    return "prop", parts, nil
end
-- one step of the background look around the map (a handful of entries per tick)
-- the two hidden triggers: kept on, hidden, sized, and carried with him twice a second
local TRIGS = { { pin = "living_trigger", size = "TRIG_LIVING" }, { pin = "all_trigger", size = "TRIG_ALL" } }
local function trigStep()
    local L = S.life
    if S.t < L.trigT then return end
    L.trigT = S.t + 0.5
    for i = 1, #TRIGS do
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
            if S.melon and fin(V.ax) then call(ent(id), "setPosition", V.ax, V.ay) end
        end
    end
end
local function trigArray(name)
    if type(inputs) ~= "table" or type(inputs.array_entity) ~= "table" then return nil end
    local a = inputs.array_entity[name]
    if type(a) ~= "table" then return nil end
    return a
end
-- one list from both triggers (living first), at most TRIG_LIST_MAX entries
local function trigList()
    local a, b = trigArray("living"), trigArray("inside")
    if not a and not b then return nil end
    local out, n = {}, 0
    S.life.nLiving = 0
    for k = 1, 2 do
        local src = (k == 1) and a or b
        if src then
            local m = seqLen(src)
            for i = 1, m do
                if n >= CONFIG.TRIG_LIST_MAX then break end
                n = n + 1; out[n] = src[i]
            end
        end
        if k == 1 then S.life.nLiving = n end
    end
    return out
end
local function lifeStep()
    local L = S.life
    trigStep()
    if not L.list then
        if S.t < L.nextT then return end
        L.nextT = S.t + CONFIG.SCAN_EVERY
        local l = trigList()
        if not l then
            L.nLiving = 0
            -- no triggers wired: the slow whole-map list, rarely
            if S.t < L.findT then return end
            L.findT = S.t + CONFIG.FINDALL_EVERY
            local ok = false
            if entity and entity.findAll then ok, l = pcall(entity.findAll) end
            if (not ok or type(l) ~= "table") and entity and entity.all_id then ok, l = pcall(entity.all_id) end
            if not ok or type(l) ~= "table" then return end
        end
        L.list, L.i, L.pass = l, 0, L.pass + 1
        if L.nRootOf > 1500 then L.rootOf, L.nRootOf = {}, 0 end
    end
    local cl = claims()
    local newOnes = 0
    for _ = 1, CONFIG.SCAN_PER_TICK do
        local v = L.list[L.i + 1]
        if v == nil then break end
        local id = idOf(v)
        local rid = nil
        if id and not cl[id] and not S.own[id] then
            rid = L.rootOf[id]
            if rid == nil then
                rid = rootIdOf(id)
                if rid then L.rootOf[id] = rid; L.nRootOf = L.nRootOf + 1 end
            end
        end
        local fromLiving = (L.i + 1) <= (L.nLiving or 0)
        if rid and L.seen[rid] ~= L.pass then
            -- seen by the Living trigger but filed as not alive (or as an object): look again
            if fromLiving and L.cls[rid] ~= nil and L.cls[rid] ~= "living" then
                local R0 = L.roots[rid]
                if R0 then L.roots[rid] = nil; L.n = L.n - 1; L.nk[R0.kind] = (L.nk[R0.kind] or 1) - 1 end
                L.cls[rid] = nil
            end
            if L.cls[rid] == nil then
                if newOnes >= 1 then break end              -- one new thing looked at closely per tick
                newOnes = newOnes + 1
                local kind, parts, head = classify(rid, fromLiving)
                L.cls[rid] = kind or false
                local cap = (kind == "prop") and CONFIG.MAX_PROPS or CONFIG.MAX_ROOTS
                if kind and (L.nk[kind] or 0) < cap then
                    L.nk[kind] = (L.nk[kind] or 0) + 1
                    local x, y = getPos(ent(rid))
                    L.roots[rid] = { rid = rid, kind = kind, parts = parts, head = head, x = x or 0, y = y or 0,
                                     alive = (kind == "living"), pass = L.pass }
                    L.n = L.n + 1
                end
            end
            L.seen[rid] = L.pass
            local R = L.roots[rid]
            if R then R.pass = L.pass end
        end
        L.i = L.i + 1
    end
    if L.list[L.i + 1] == nil then
        -- pass finished: forget what is no longer on the map
        L.list = nil
        for rid, R in pairs(L.roots) do
            if R.pass ~= L.pass then L.roots[rid] = nil; L.n = L.n - 1; L.nk[R.kind] = (L.nk[R.kind] or 1) - 1 end
        end
        for rid in pairs(L.cls) do if L.seen[rid] ~= L.pass then L.cls[rid] = nil; L.seen[rid] = nil end end
    end
end
-- keeps each tracked thing's position and health up to date, four of them per tick
local function lifeUpdate()
    local L = S.life
    local rid = L.rr
    if rid ~= nil and L.roots[rid] == nil then rid = nil end     -- never continue from a removed key
    for _ = 1, 2 do
        local R
        rid, R = next(L.roots, rid)
        if rid == nil then rid, R = next(L.roots) end
        if rid == nil then break end
        local e = ent(rid)
        local x, y = getPos(e)
        if isOwnRoot(rid) then x = nil
        elseif not x or S.gone[rid] then
            -- the root is gone: the first part left standing takes over as its centre
            x = nil
            for i = 1, #R.parts do
                local p = R.parts[i]
                if not S.gone[p._id] then x, y = getPos(p); if x then break end end
            end
        end
        if not x then L.roots[rid] = nil; L.n = L.n - 1; L.nk[R.kind] = (L.nk[R.kind] or 1) - 1
        else
            R.x, R.y = x, y
            if R.kind == "living" and R.alive then
                local h = R.head
                if not h or S.gone[h._id] then R.alive = false
                else
                    local hp = call(h, "getHealth")
                    if fin(hp) and hp <= 0 then R.alive = false end
                    if not isValid(h) then R.alive = false end
                end
            end
        end
        if L.roots[rid] == nil then rid = nil end
    end
    L.rr = rid
end
-- the parts of a thing that are still there (tips of the limbs last)
local function partsLeft(R)
    local ps, out = R.parts, {}
    for i = 1, #ps do if not S.gone[ps[i]._id] then out[#out + 1] = ps[i] end end
    return out
end
-- the nearest living thing to him: record, horizontal distance
local function nearestLiving()
    local best, bd = nil, 1e9
    for _, R in pairs(S.life.roots) do
        if R.alive then
            local d = abs(R.x - V.ax)
            if d < bd then best, bd = R, d end
        end
    end
    return best, bd
end

---------------------------------------------------------------------
-- 8. ROT AND DISSOLVING: bitten limbs darken, then vanish (hidden, never deleted)
---------------------------------------------------------------------
local function rotPart(p, amount, living)
    local id = p._id
    if S.gone[id] then return true end
    local R = S.rot[id]
    if not R then
        local r, g, b = call(p, "getColor")
        R = { k = 0, col = fin(r) and { r, fin(g) and g or r, fin(b) and b or r } or { 1, 1, 1 } }
        S.rot[id] = R
    end
    R.k = min(1, R.k + amount)
    local T, c = CONFIG.ROT_TINT, R.col
    local k = R.k
    setColor(p, c[1] + (T[1] - c[1]) * k, c[2] + (T[2] - c[2]) * k, c[3] + (T[3] - c[3]) * k, 1)
    if living then
        local hp = call(p, "getHealth")
        if fin(hp) then pcall(p.setHealth, p, max(0, hp - CONFIG.ROACH_DAMAGE)) end
    end
    if R.k >= 1 and S.t >= S.delT then
        S.delT = S.t + CONFIG.DISSOLVE_GAP
        S.gone[id] = true
        S.rot[id] = nil
        pcall(p.setVisible, p, 0)
        pcall(p.setCollisionEnabled, p, 0)
        if living then pcall(p.setHealth, p, 0) else pcall(p.freeze, p, 1) end
        S.melted = S.melted + 1
        playSound(CONFIG.SND_MELT)
        return true
    end
    return false
end
-- a thing with nothing left: every hidden part is frozen so it can never fall through the map
local function finishRoot(R)
    for i = 1, #R.parts do pcall(R.parts[i].freeze, R.parts[i], 1) end
    local L = S.life
    if L.roots[R.rid] then L.roots[R.rid] = nil; L.n = L.n - 1; L.nk[R.kind] = (L.nk[R.kind] or 1) - 1 end
end
