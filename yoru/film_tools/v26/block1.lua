    local LEFT = { n = 0, all = 0 }                         -- (what was deleted just now: is it really gone? See sweep. all: how many things he has deleted since the start)
    -- SOMEBODY OR SOMETHING IS GONE FOR GOOD: every part is deleted, one by one, then what is left of it. Nothing that is his own ever is. (apart: each part is a thing of its own, the pictures
    -- of another creature)
    local function deleteOne(e)
        local id = e and e._id
        if not id or S.own[id] then return end
        BUD.n, LEFT.all = BUD.n + 1, LEFT.all + 1
        S.gone[id] = true
        ecall(e, "delete")
    end
    local function deleteAll(rid, parts, apart)
        LEFT.n = LEFT.n + 1; LEFT[LEFT.n] = { id = rid, parts = parts, t = S.t + 0.12, tries = 0 }
        for i = seqLen(parts), 1, -1 do
            local p = parts[i]
            local r = apart and p and rootIdOf(p._id) or nil
            deleteOne(p)
            if r and r ~= p._id and not S.gone[r] then deleteOne(ent(r)) end
        end
        local e = ent(rid)
        if e and isValid(e) then deleteOne(e) end
        S.life.cls[rid] = "never"
        S.n.erased = (S.n.erased or 0) + 1
    end
    function K.erase(R)
        if not R or R.gone then return false end
        K.letGo(R)
        R.gone, R.eaten = true, true
        deleteAll(R.rid, R.parts)
        return true
    end
    -- a moment later: whatever is still there although it was deleted is deleted once more (the game may keep what somebody holds in the hand until that hand is gone, too). And if even that does
    -- not help, it is hidden, can touch nothing any more, and is taken far away
    local function putAway(e)
        BUD.n = BUD.n + 5
        ecall(e, "setVisible", 0); ecall(e, "setCollisionEnabled", 0); ecall(e, "setGravityScale", 0); ecall(e, "freeze", 1)
        local x = getPos(e)
        ecall(e, "setPosition", x or 0, (S.A.y or 0) + CONFIG.PARK_Y + 30)
    end
    local function sweep()
        local n0 = BUD.n
        for i = LEFT.n, 1, -1 do
            if BUD.n - n0 > 24 or over() then return end
            local q = LEFT[i]
            if S.t >= q.t then
                local still, whole = false, ent(q.id)
                for k = 1, seqLen(q.parts) + 1 do
                    local p = q.parts[k] or whole
                    if p and not S.own[p._id] and (k == 1 or p ~= q.parts[1]) and isValid(p) then
                        still = true
                        if q.tries < 1 then BUD.n = BUD.n + 1; ecall(p, "delete") else putAway(p) end
                    end
                end
                if still and q.tries < 1 then
                    q.tries, q.t = 1, S.t + 0.15
                    if spawn and type(spawn.destroy) == "function" and not S.own[q.id] then BUD.n = BUD.n + 1; pcall(spawn.destroy, q.id) end
                else
                    LEFT[i] = LEFT[LEFT.n]; LEFT[LEFT.n] = nil; LEFT.n = LEFT.n - 1
                end
            end
        end
    end
    -- WHAT IS IN ITS WAY: V[1] .. V[V.n], from him outwards, WHATEVER IT IS: livings, weapons, houses, machines, chips, other creatures made from saves. Only he himself with everything that
    -- is his, the ground, and the floor he stands on stay. Each one: its parts, whether it is a living (R) or a thing, whether nobody could see it (hidden), whether it belongs to another
    -- creature (crew), whether it goes without flames of its own (quiet), and how all its parts looked before they were made black. V.ball: not along the cut, but everything so near all
    -- round him (his last attack, 39).
    -- V.seen: the bodies that were looked at, V.have: each single part of them
    local V = { n = 0, x = 0, y = 0, feet = 0, till = 0, pieces = 0, seen = {}, have = {} }
    local MAP = { i = 0, round = 1 }                        -- (the list of everything on the map; a few of them are looked at in each picture)
    local function inWay(x, y)
        if V.ball then return (x - V.x) ^ 2 + (y - V.y) ^ 2 < (V.ball + 0.5) ^ 2 end
        local H = CONFIG.WHITE_HIGH
        return abs(x - V.x) < CONFIG.WHITE_FAR and y - V.y > H[1] and y - V.y < H[2]
    end
    -- A THING COUNTS WITH ALL ITS SIZE: a house is in the way although its middle is high above the cut. (The game tells the middle and the size of the box round it; should it tell
    -- two corners, that is understood as well. A part that has no size at all is only the bag the others are in, and that may have stayed behind where the thing was spawned: it does not count)
    function V.extent(parts, spread)                  -- (it asks six of the parts: the first ones, or, spread, some from everywhere)
        local x0, x1, y0, y1 = 1e9, -1e9, 1e9, -1e9
        local all = seqLen(parts)
        local n = min(all, 6)
        local bx, by
        for j = 1, n do
            local i = (spread and n > 1) and 1 + floor((j - 1) * (all - 1) / (n - 1) + 0.5) or j
            local x, y = getPos(parts[i])
            if x then
                local a, b, c, d = call(parts[i], "getBounds")
                local hw, hh = 0.25, 0.25
                if fin(a) and fin(b) and fin(c) and fin(d) then
                    if abs(x - a) + abs(y - b) <= abs(x - (a + c) / 2) + abs(y - (b + d) / 2) then x, y, hw, hh = a, b, abs(c) / 2, abs(d) / 2
                    else x, y, hw, hh = (a + c) / 2, (b + d) / 2, abs(c - a) / 2, abs(d - b) / 2 end
                else
                    a, b = call(parts[i], "getSize")
                    if fin(a) and fin(b) then
                        local t = call(parts[i], "getAngle")
                        t = fin(t) and t * D2R or 0
                        hw, hh = (abs(a * cos(t)) + abs(b * sin(t))) / 2, (abs(a * sin(t)) + abs(b * cos(t))) / 2
                    end
                end
                if hw < 0.004 and hh < 0.004 then bx, by = bx or x, by or y
                else x0, x1, y0, y1 = min(x0, x - hw), max(x1, x + hw), min(y0, y - hh), max(y1, y + hh) end
            end
        end
        if x1 < x0 and bx then return bx - 0.25, bx + 0.25, by - 0.25, by + 0.25 end
        return x0, x1, y0, y1
    end
    -- Never taken: the floor he stands on, what lies deeper than his feet, and what is as big as the map. (But a loose piece of a body, and any loose thing that is not a floor and not right
    -- under him, may lie as deep as a living can stand: he may be standing on a box, and the weapons lie on the ground)
    local function thingInWay(parts, piece)
        local x0, x1, y0, y1 = V.extent(parts)
        local wide, C = x1 - x0, CONFIG
        if wide < 0 or max(wide, y1 - y0) > C.WHITE_HUGE then return false end
        if y1 < V.feet + (wide > 4 and 0.35 or wide > 2.5 and 0.08 or 0.02) then
            if y1 < V.y + C.WHITE_HIGH[1] then return false end
            if not piece and (wide > 2.5 or x0 < V.x + 0.4 and x1 > V.x - 0.4 or truthy(call(parts[1], "isFrozen"))) then return false end
        end
        if V.ball then return (V.x - clamp(V.x, x0, x1)) ^ 2 + (V.y - clamp(V.y, y0, y1)) ^ 2 < V.ball ^ 2 end
        return x1 > V.x - C.WHITE_FAR and x0 < V.x + C.WHITE_FAR and y0 < V.y + C.WHITE_HIGH[2]
    end
    local function addOne(rid, R, parts, x, y, hidden, piece)
        if piece then
            if V.pieces >= CONFIG.WHITE_PIECES then return end
            V.pieces = V.pieces + 1
        elseif V.n - V.pieces >= CONFIG.WHITE_MOST then return end
        V.n = V.n + 1
        local q = { rid = rid, R = R, parts = parts, x = x, y = y, d = V.ball and sqrt((x - V.x) ^ 2 + (y - V.y) ^ 2) or abs(x - V.x), hidden = hidden, quiet = hidden, piece = piece, look = {}, k = 0 }
        V[V.n] = q
        for i = 1, seqLen(parts) do V.have[parts[i]._id] = true end
        if R then K.hold(R, V.till - S.t) end               -- (nobody gets away)
        return q
    end
    -- from him outwards, all of them (safeSort takes no more than 64)
    function V.sort()
        local gap, again = V.n, true
        while gap > 1 or again do
            gap, again = max(1, floor(gap / 1.3)), false
            for i = 1, V.n - gap do
                local p, q = V[i], V[i + gap]
                if q.d < p.d then V[i], V[i + gap] = q, p; again = true end
            end
        end
        V.dk = 1
    end
    -- a piece of a body by itself: that part and whatever hangs on it
    function V.limb(id)
        local parts, i = { ent(id) }, 1
        while parts[i] and i <= CONFIG.MAX_PARTS do
            local l = call(parts[i], "getChildren")
            for k = 1, min(seqLen(l), 16) do
                local c = idOf(l[k])
                if c and c ~= 0 and not V.have[c] and not S.own[c] then V.have[c] = true; parts[seqLen(parts) + 1] = ent(c) end
            end
            i = i + 1
        end
        return parts
    end
    -- NOBODY CAN SEE IT: a block through which another creature is hurt, a sensor. (What was never painted is transparent and black in the game's files, 0, 0, 0, 0, although it can be seen as
    -- well as anything, a gun for example. So only a real colour that was made transparent counts)
    function V.unseen(parts)
        for i = 1, min(seqLen(parts), 4) do
            local see = call(parts[i], "isVisible")
            if see ~= 0 and see ~= false then
                local r, g, b, a = call(parts[i], "getColor")
                if not (fin(a) and a < 0.05 and fin(r) and fin(g) and fin(b) and r + g + b > 0.05) then return false end
            end
        end
        return parts[1] ~= nil
    end
    -- OTHER CREATURES MADE FROM SAVES (Verity, the Headless Horsemen, a second Yoru ...) GO AS A WHOLE: as soon as anything of them that can be seen is in the way, all their pictures go, wherever
    -- they are waiting, and then the chip that moves them, with the sounds, sensors and buttons that lie round it.
    -- Mine write down which pictures are theirs (shared.<name>_claims, with a key for each creature). Which table is it, which key, and how does the name begin?
    function V.owner(id)
        for k, t in pairs(shared) do
            if type(t) == "table" and type(k) == "string" then
                local p = string.find(k, "_claims", 1, true)
                local c = nil
                if p then c = t[id] end
                if c ~= nil then
                    if type(c) == "table" then c = c.key end
                    return t, c or 0, string.sub(k, 1, min(p - 1, 5))
                end
            end
        end
        return nil
    end
    function V.crewOf(id)
        if type(shared) ~= "table" then return nil end
        local ok, t, key, word = pcall(V.owner, id)
        if ok then return t, key, word end
        return nil
    end
    -- V.crews: such creatures, and where they are; V.crewN: for so many of them the chip has been looked for; V.out: those that are not in the way; V.odd: pictures in the way that are nobody's I
    -- know (somebody else's creature); V.outN: how many of those are not in the way; V.gear: machines and hidden things in the way (or round a chip); V.gearOf: their numbers; V.chips: all chips
    -- that are not his; V.off: chips he has switched off
    function V.fresh()
        V.crews, V.crewN, V.out, V.outN, V.odd, V.gear, V.gearOf, V.chips, V.off, V.dk = {}, 0, {}, 0, { n = 0, x = 0, y = 0 }, {}, {}, {}, {}, 1
        -- (what the things are called that his own pictures are painted on: so are those of others)
        V.paint = S.allCar[1] and lowName(S.allCar[1].e) or nil
        -- (his own devices are known by their wires. One of them may not be named by the game just now: then nothing is touched that is called like it)
        V.unsure = K.ownDevices()
    end
    function V.takeCrew(t, key, word, x, y)
        local parts, n, all = nil, 0, 0
        local function add()
            local q = parts and addOne(parts[1]._id, nil, parts, x, y, false, false)
            if q then q.crew, q.apart, q.quiet = true, true, n > 0; n = n + 1 end
            parts = nil
        end
        for id, c in pairs(t) do
            if type(c) == "table" then c = c.key end
            if (c or 0) == key and not S.own[id] and not V.have[id] and all < 600 then
                all = all + 1
                parts = parts or {}
                parts[seqLen(parts) + 1] = ent(id)
                V.have[id] = true
                if seqLen(parts) >= 20 then add() end
            end
        end
        add()
        V.out[key] = nil
        if all >= 8 then V.crews[seqLen(V.crews) + 1] = { x = x, y = y, word = word } end
    end
    -- A MACHINE: a chip ("chip"), or something a chip works with ("gear"): a trigger, a sound, a sensor, a panel with buttons
    function V.machine(id, nm)
        BUD.n = BUD.n + 2
        if type(chip) == "table" and type(chip.has) == "function" then
            local ok, v = pcall(chip.has, id)
            if ok and truthy(v) then return "chip" end
        end
        if containsAny(nm or lowName(ent(id)), CONFIG.WHITE_GEAR) then return "gear" end
        if uicontrol and uicontrol.getElements then
            local ok, v = pcall(uicontrol.getElements, id)
            if ok and type(v) == "table" and v[1] ~= nil then return "gear" end
        end
        return nil
    end
    function V.aside(id, parts, x, y, hidden)               -- (it is in the way, but does it belong to a creature that is not? See decide)
        if V.gearOf[id] then return end
        local g = { id = id, parts = parts, x = x, y = y, hidden = hidden, way = parts ~= nil }
        V.gear[seqLen(V.gear) + 1] = g; V.gearOf[id] = g
    end
    -- the third time through the list: which chips are there, and what lies round them?
    function V.gearLook(id, e)
        if S.gone[id] or rootIdOf(id) ~= id or V.crewOf(id) then return 1 end
        local x, y = getPos(e)
        if not x then return 1 end
        local kind = V.machine(id, nil)
        if kind == "chip" then
            local title = ""
            if type(chip.getName) == "function" then
                BUD.n = BUD.n + 1
                local ok, v = pcall(chip.getName, id)
                if ok and type(v) == "string" then title = string.lower(v) end
            end
            V.chips[seqLen(V.chips) + 1] = { id = id, x = x, y = y, title = title }
        elseif not V.gearOf[id] and seqLen(V.crews) > 0 then
            V.one = V.one or {}
            V.one[1] = e
            if kind or V.unseen(V.one) then V.aside(id, nil, x, y, not kind) end
        end
        return 4
    end
    function V.goes(g, c, isChip)
        if g.done then return end
        g.done = true
        local parts = g.parts
        if not parts then local _, p = collectParts(ent(g.id), CONFIG.MAX_PARTS); parts = p end
        for i = 1, seqLen(parts) do if S.own[parts[i]._id] then return end end
        local q = addOne(g.id, nil, parts, c and c.x or g.x, c and c.y or g.y, g.hidden, false)
        if not q then return end
        q.crew, q.quiet = true, c ~= nil or g.hidden
        if isChip then
            q.d = q.d - 0.01                                -- (the chip goes first: then nothing asks for the pictures any more. And from now on it does nothing)
            if CONFIG.WHITE_DELETE and type(chip) == "table" and type(chip.setActivation) == "function" then
                V.off[seqLen(V.off) + 1] = g.id
                BUD.n = BUD.n + 1; pcall(chip.setActivation, g.id, 0)
            end
        end
    end
    -- WHOSE CHIP IS WHOSE? The game does not tell. It is the one that has the creature's name, or else the nearest one. Its machines go with it. The other machines in the way go, too, unless they
    -- may belong to a creature that is somewhere else: that one would only freeze where it is
    function V.decide()
        local far, H, G = CONFIG.WHITE_GEAR_AT, V.chips, V.gear
        for i = V.crewN + 1, seqLen(V.crews) do
            local c, best, bd = V.crews[i], nil, 1e9
            for k = 1, seqLen(H) do
                local h = H[k]
                if not h.of then
                    local d = abs(h.x - c.x) + abs(h.y - c.y)
                    if c.word and c.word ~= "" and string.find(h.title, c.word, 1, true) then d = d - 1e6 end
                    if d < bd then best, bd = h, d end
                end
            end
            if best then best.of = c end
        end
        V.crewN = seqLen(V.crews)
        local others = V.outN >= 4 and V.odd.n < 4
        for _ in pairs(V.out) do others = true end
        for k = 1, seqLen(H) do
            local h = H[k]
            local g = V.gearOf[h.id]
            if g then g.isChip = true end
            if not h.of and g and g.way and not others then h.of = g end
            if h.of then
                g = g or h
                V.goes(g, h.of ~= g and h.of or nil, true)
            end
        end
        for i = 1, seqLen(G) do
            local g, best, bd = G[i], nil, far
            if not g.isChip and not g.done then
                for k = 1, seqLen(H) do
                    local h = H[k]
                    local d = sqrt((h.x - g.x) ^ 2 + (h.y - g.y) ^ 2)
                    if d < bd or best and best.of == nil and h.of and d < far then best, bd = h, d end
                end
                local with = best and best.of or nil
                for k = 1, seqLen(V.crews) do local c = V.crews[k]; if abs(c.x - g.x) < 3 and abs(c.y - g.y) < 3 then with = with or c end end
                if with then V.goes(g, with ~= g and with or nil) elseif g.way and not best then V.goes(g) end
            end
        end
    end
    -- the whole map is to be looked through (once more). What was cut off since then is something of its own now
    function V.lookAnew()
        for i = 1, seqLen(V.gear) do local g = V.gear[i]; if not g.done then V.seen[g.id] = nil; for k = 1, seqLen(g.parts) do V.have[g.parts[k]._id] = nil end end end
        V.gear, V.gearOf, V.chips = {}, {}, {}
        K.rootsAnew()
        MAP.list, MAP.i, MAP.round, MAP.all = K.mapList(), 0, 1, nil
    end
    -- THE LIST IS THROUGH. Second round: what his trigger has noticed, should the list have left something out. Third round: the list again, for the chips, if there is a creature or a machine in the way
    function V.nextRound()
        if MAP.round == 1 then
            MAP.round, MAP.all = 2, MAP.list
            local t, n = {}, 0
            for id, O in pairs(S.life.objs) do if not O.gone and not V.seen[id] and not V.have[id] then n = n + 1; t[n] = id end end
            if n > 0 then MAP.list, MAP.i = t, 0; return true end
        end
        if MAP.round == 2 then
            MAP.round = 3
            local o = V.odd
            if o.n >= 4 and not o.told then o.told = true; V.crews[seqLen(V.crews) + 1] = { x = o.x / o.n, y = o.y / o.n } end
            if seqLen(V.crews) > V.crewN or seqLen(V.gear) > 0 then MAP.list, MAP.i = MAP.all, 0; return true end
            return false
        end
        V.decide()
        return false
    end
    -- one thing of the list. It gives back how much work that was
    function V.look1(id, e)
        local C, x, y = CONFIG, getPos(e)
        if not x then return 1 end
        local t, key, word = V.crewOf(id)
        if t then
            if key == S.key then return 1 end               -- (his own, whatever happened to it)
            local see = C.WHITE_THINGS and inWay(x, y) and call(e, "isVisible")
            if see and see ~= 0 or see == nil then V.takeCrew(t, key, word, x, y) else V.out[key] = true end
            return 2
        end
        local far, high = (V.ball or C.WHITE_FAR) + C.WHITE_HUGE / 2, C.WHITE_HUGE / 2 + 3
        local near = abs(x - V.x) < far and abs(y - V.y) < high
        if not near then                                    -- (is it only the empty bag that has stayed so far away?)
            local l = call(e, "getChildren")
            local k = type(l) == "table" and l[1] ~= nil and idOf(l[1])
            local cx, cy
            if k then cx, cy = getPos(ent(k)) end
            near = cx and abs(cx - V.x) < far and abs(cy - V.y) < high
            if not near then
                if V.paint and lowName(e) == V.paint and truthy(call(e, "isFrozen")) then V.outN = V.outN + 1 end
                return 2
            end
        end
        local rid = rootIdOf(id)
        if not rid or S.own[rid] then return 1 end
        local work = 1
        if not V.seen[rid] and (rid == id or getPos(ent(rid))) then
            work = 5                                        -- (a look at a whole body is a dozen calls)
            local what, parts, _, nm = K.classify(rid, false, true)
            for i = 1, seqLen(parts) do V.have[parts[i]._id] = true end
            if what == "living" then
                local cx, cy = getPos(parts[2] or parts[1])
                if cx then x, y = cx, cy end
                -- (one that is not in the way may still come into it: newcomers in 39)
                if inWay(x, y) then V.seen[rid] = what; addOne(rid, { rid = rid, parts = parts, core = parts[2] or parts[1], x = x, y = y }, parts, x, y) end
            else
                V.seen[rid] = what
                if what == "obj" and C.WHITE_THINGS and parts[1] and not containsAny(nm, C.WHITE_SPARE) and not containsAny(nm, V.unsure) then
                    local piece = containsAny(nm, C.BODY_WORDS)
                    local odd = nm == V.paint and seqLen(parts) <= 3 and truthy(call(parts[1], "isFrozen"))
                    if thingInWay(parts, piece) then
                        local hidden = V.unseen(parts)
                        if hidden or V.machine(rid, nm) then V.aside(rid, parts, x, y, hidden)
                        else
                            addOne(rid, nil, parts, x, y, false, piece)
                            if odd then local o = V.odd; o.n, o.x, o.y = o.n + 1, o.x + x, o.y + y end
                        end
                    elseif odd then V.outN = V.outN + 1 end
                end
            end
        end
        -- (a part that has come off, but still tells the name of the body it belonged to, or one of the many parts of something very big: it is taken by itself)
        if rid ~= id and not V.have[id] and V.seen[rid] ~= "never" and C.WHITE_THINGS then
            local piece = K.nameHas(id, C.BODY_WORDS)
            if piece or V.seen[rid] then
                V.have[id] = true
                local parts = V.limb(id)
                if thingInWay(parts, piece) then addOne(id, nil, parts, x, y, false, piece) end
                work = work + 2
            end
        end
        return work
    end
    local function lookAtMap()
        local l = MAP.list
        if not l then return end
        local asked, C = 0, CONFIG
        for _ = 1, 60 do                                    -- (most of the list are his own pictures: they cost nothing)
            if asked >= C.WHITE_LOOK or over() then return end
            local v = l[MAP.i + 1]
            if v == nil then
                if not V.nextRound() then MAP.list, MAP.all = nil, nil end
                return
            end
            MAP.i = MAP.i + 1
            local id = idOf(v)
            if id and id ~= 0 and not S.own[id] then
                if MAP.round == 3 then asked = asked + V.gearLook(id, toEntity(v))
                elseif not V.have[id] then asked = asked + V.look1(id, toEntity(v)) end
            end
        end
    end
    -- all of them are made black, a few parts in each picture (nobody sees it: his face fills the screen), and are taken to the front. When the world turns white they are what is seen
    -- (in his last attack they keep their colours: they stand in the light of the cuts). V.dk: all before this one are done
    local FRONT = 7920
    local function darken()
        local n = 0
        for i = V.dk or 1, V.n do
            local q = V[i]
            while not q.hidden and not q.done and q.k < seqLen(q.parts) do
                if n >= CONFIG.WHITE_LOOK or over() then return end
                q.k, n = q.k + 1, n + 1
                local p, j, w = q.parts[q.k], (q.k - 1) * 6, q.look
                w[j + 1], w[j + 2] = call(p, "getSortingLayer")
                if not V.ball then
                    local r, g, b, a = call(p, "getColor")
                    if fin(r) and fin(g) and fin(b) and fin(a) and a < 0.05 and r + g + b < 0.05 then r, g, b, a = 1, 1, 1, 1 end          -- (never painted, see unseen)
                    w[j + 3], w[j + 4], w[j + 5], w[j + 6] = r, g, b, a
                end
                if fin(w[j + 3]) then call(p, "setColor", 0, 0, 0, fin(w[j + 6]) and w[j + 6] or 1) end
                if fin(w[j + 2]) then call(p, "setSortingLayer", "Default", FRONT + clamp(w[j + 2], -8, 8)) end
            end
            if i == (V.dk or 1) then V.dk = i + 1 end
        end
    end
    -- they look as they did before (it was interrupted, or nobody is to be deleted)
    local function undarken(q)
        for k = 1, q.k do
            local p, j, w = q.parts[k], (k - 1) * 6, q.look
            if p and not S.gone[p._id] then
                if fin(w[j + 3]) then call(p, "setColor", w[j + 3], w[j + 4], w[j + 5], fin(w[j + 6]) and w[j + 6] or 1) end
                if fin(w[j + 2]) then call(p, "setSortingLayer", w[j + 1] or "Default", w[j + 2]) end
            end
        end
        q.k = 0
    end
    -- (it was interrupted: the chips he had switched off go on)
    function V.wakeUp()
        for i = 1, seqLen(V.off) do if not S.gone[V.off[i]] then BUD.n = BUD.n + 1; pcall(chip.setActivation, V.off[i], 1) end end
        V.off = {}
    end
    -- THIS ONE GOES NOW: its kind is not to come back (40), and every part of it is deleted
    function V.away(v)
        V.forbid(v)
        if v.R then K.erase(v.R)
        else
            local O = S.life.objs[v.rid]
            if O then O.gone = true end
            deleteAll(v.rid, v.parts, v.apart)
        end
    end
