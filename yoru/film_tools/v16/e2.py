import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('1_config.lua', [
('''    WHITE_HIGH      = { -1.9, 2.1 },    -- ...when it is not lower or higher than this below or above the cut (things: only what is over the ground he stands on)
    WHITE_SPARE     = { "camera", "panel", "button", "joystick", "sensor", "screen", "lever", "switch", "spawn" },      -- machines with such names stay (and every chip)
''', '''    WHITE_HIGH      = { -1.9, 2.1 },    -- ...when it is not lower or higher than this below or above the cut. Of a thing any part of it counts: a whole house is gone, too
    WHITE_HUGE      = 32,               -- (what is bigger than this many metres is a part of the map and stays; so does a floor under his feet)
    WHITE_SPARE     = { "camera", "panel", "button", "joystick", "sensor", "screen", "lever", "switch", "spawn" },      -- machines with such names stay...
    WHITE_NEVER     = { "ground", "terrain", "map", "chip", "lua", "trigger", "synth", "controller" },                  -- ...and these
'''),
('''    WHITE_THINGS    = true,             -- things too (boxes, weapons, vehicles), not only livings
    WHITE_MOST      = 24,               -- so many of them at most
''', '''    WHITE_THINGS    = true,             -- things too (houses, boxes, weapons, vehicles), not only livings
    WHITE_MOST      = 60,               -- so many livings and things at most...
    WHITE_PIECES    = 40,               -- ...and so many loose pieces of bodies that lie about
'''),
])
rep('7_world.lua', [
('''    function K.classify(rid, fromLiving)
''', '''    -- all: for the white cut, which takes everything, however big it is and also what is called a wall or a floor. Then it also tells the name
    function K.classify(rid, fromLiving, all)
'''),
('''        if containsAny(nm, CONFIG.NEVER_TOUCH) then return "never" end
''', '''        if containsAny(nm, all and CONFIG.WHITE_NEVER or CONFIG.NEVER_TOUCH) then return "never" end
        if all then return "obj", parts, 1, nm end
'''),
])
rep('8c_second_moves.lua', [
('''    local WHITE, BLACK = { 1, 1, 1 }, { 0, 0, 0 }
    -- SOMEBODY IS GONE FOR GOOD: every part of the body is deleted, one by one, then what is left of it
    local function deleteAll(rid, parts)
''', '''    local WHITE, BLACK = { 1, 1, 1 }, { 0, 0, 0 }
    local LEFT = { n = 0 }                                  -- (what was deleted just now: is it really gone? See sweep)
    -- SOMEBODY OR SOMETHING IS GONE FOR GOOD: every part is deleted, one by one, then what is left of it
    local function deleteAll(rid, parts)
        LEFT.n = LEFT.n + 1; LEFT[LEFT.n] = rid
'''),
('''    -- WHAT IS IN ITS WAY: V[1] .. V[V.n], from him outwards. Each one: its parts, whether it is a living (R), a thing, or something hidden (the block of another creature: that is only
    -- hurt), and how all its parts looked before they were made black
    local V = { n = 0, x = 0, y = 0, till = 0, seen = {} }
    local MAP = { i = 0 }                                   -- (the list of everything on the map; a few of them are looked at in each picture)
    -- (a thing has to be over the ground he stands on: a piece of the floor is never taken)
    local function inWay(x, y, thing)
        local H = CONFIG.WHITE_HIGH
        return abs(x - V.x) < CONFIG.WHITE_FAR and y - V.y > (thing and max(H[1], 0.03 - CONFIG.WHITE_AT) or H[1]) and y - V.y < H[2]
    end
    local function addOne(rid, R, parts, x, y, hidden)
        if V.n >= CONFIG.WHITE_MOST then return end
        V.n = V.n + 1
        V[V.n] = { rid = rid, R = R, parts = parts, x = x, y = y, d = abs(x - V.x), hidden = hidden, look = {}, k = 0 }
        if R then K.hold(R, V.till - S.t) end               -- (nobody gets away)
    end
''', '''    -- a moment later: whatever is still there although it was deleted is taken away in another way
    local function sweep()
        for _ = 1, 3 do
            local n = LEFT.n
            if n < 1 then return end
            local id = LEFT[n]
            LEFT[n], LEFT.n = nil, n - 1
            local e = ent(id)
            if e and isValid(e) then
                BUD.n = BUD.n + 4
                if spawn and type(spawn.destroy) == "function" then pcall(spawn.destroy, id) end
                ecall(e, "setCollisionEnabled", 0); ecall(e, "setVisible", 0); ecall(e, "setHealth", 0)
            end
        end
    end
    -- WHAT IS IN ITS WAY: V[1] .. V[V.n], from him outwards. Each one: its parts, whether it is a living (R), a thing, or something hidden (the block of another creature: that is only
    -- hurt), and how all its parts looked before they were made black. V.ball: not along the cut, but everything so near all round him (his last attack, 39)
    local V = { n = 0, x = 0, y = 0, feet = 0, till = 0, pieces = 0, seen = {} }
    local MAP = { i = 0 }                                   -- (the list of everything on the map; a few of them are looked at in each picture)
    local function inWay(x, y)
        if V.ball then return (x - V.x) ^ 2 + (y - V.y) ^ 2 < (V.ball + 0.5) ^ 2 end
        local H = CONFIG.WHITE_HIGH
        return abs(x - V.x) < CONFIG.WHITE_FAR and y - V.y > H[1] and y - V.y < H[2]
    end
    -- A THING COUNTS WITH ALL ITS SIZE: a house is in the way although its middle is high above the cut. (The game tells the middle and the size of the box round it; should it tell
    -- two corners, that is understood as well.) Never taken: the floor he stands on, what lies deeper than his feet, and what is as big as the map
    local function thingInWay(parts)
        local x0, x1, y0, y1 = 1e9, -1e9, 1e9, -1e9
        for i = 1, min(seqLen(parts), 6) do
            local x, y = getPos(parts[i])
            if x then
                local a, b, c, d = call(parts[i], "getBounds")
                local hw, hh = 0.25, 0.25
                if fin(a) and fin(b) and fin(c) and fin(d) then
                    if abs(x - a) + abs(y - b) <= abs(x - (a + c) / 2) + abs(y - (b + d) / 2) then x, y, hw, hh = a, b, abs(c) / 2, abs(d) / 2
                    else x, y, hw, hh = (a + c) / 2, (b + d) / 2, abs(c - a) / 2, abs(d - b) / 2 end
                else
                    a, b = call(parts[i], "getSize")
                    if fin(a) and fin(b) then hw = max(abs(a), abs(b)) / 2; hh = hw end
                end
                x0, x1, y0, y1 = min(x0, x - hw), max(x1, x + hw), min(y0, y - hh), max(y1, y + hh)
            end
        end
        local wide = x1 - x0
        if wide < 0 or max(wide, y1 - y0) > CONFIG.WHITE_HUGE or y1 < V.feet + 0.08 or (wide > 4 and y1 < V.feet + 0.35) then return false end
        if V.ball then return (V.x - clamp(V.x, x0, x1)) ^ 2 + (V.y - clamp(V.y, y0, y1)) ^ 2 < V.ball ^ 2 end
        return x1 > V.x - CONFIG.WHITE_FAR and x0 < V.x + CONFIG.WHITE_FAR and y0 < V.y + CONFIG.WHITE_HIGH[2]
    end
    local function addOne(rid, R, parts, x, y, hidden, piece)
        if piece then
            if V.pieces >= CONFIG.WHITE_PIECES then return end
            V.pieces = V.pieces + 1
        elseif V.n - V.pieces >= CONFIG.WHITE_MOST then return end
        V.n = V.n + 1
        V[V.n] = { rid = rid, R = R, parts = parts, x = x, y = y, d = abs(x - V.x), hidden = hidden, look = {}, k = 0 }
        if R then K.hold(R, V.till - S.t) end               -- (nobody gets away)
    end
'''),
('''        local asked = 0
        for _ = 1, 60 do                                    -- (most of the list are his own pictures: they cost nothing)
            if asked >= CONFIG.WHITE_LOOK or V.n >= CONFIG.WHITE_MOST or over() then return end
''', '''        local asked, C = 0, CONFIG
        local far, high = (V.ball or C.WHITE_FAR) + C.WHITE_HUGE / 2, C.WHITE_HUGE / 2 + 3
        for _ = 1, 60 do                                    -- (most of the list are his own pictures: they cost nothing)
            if asked >= C.WHITE_LOOK or over() then return end
'''),
('''                local rid = x and inWay(x, y) and rootIdOf(id)
                if rid and not S.own[rid] and not V.seen[rid] then
                    V.seen[rid] = true
                    asked = asked + 4                       -- (a look at a whole body is a dozen calls)
                    local what, parts = nil, nil
                    if S.life.cls[rid] ~= "never" then what, parts = K.classify(rid) end
                    if what == "living" then
                        addOne(rid, { rid = rid, parts = parts, core = parts[2] or parts[1], x = x, y = y }, parts, x, y)
                    elseif what == "obj" and CONFIG.WHITE_THINGS and parts and parts[1] and inWay(x, y, true) and not K.nameHas(rid, CONFIG.WHITE_SPARE) then
                        local seen = call(parts[1], "isVisible")
                        local _, _, _, al = call(parts[1], "getColor")
                        addOne(rid, nil, parts, x, y, seen == 0 or seen == false or (fin(al) and al < 0.05))
                    end
                end
''', '''                local rid = x and abs(x - V.x) < far and abs(y - V.y) < high and rootIdOf(id)
                if rid and not S.own[rid] and not V.seen[rid] then
                    V.seen[rid] = true
                    asked = asked + 4                       -- (a look at a whole body is a dozen calls)
                    local what, parts, _, nm = K.classify(rid, false, true)
                    if what == "living" then
                        if inWay(x, y) then addOne(rid, { rid = rid, parts = parts, core = parts[2] or parts[1], x = x, y = y }, parts, x, y) end
                    elseif what == "obj" and C.WHITE_THINGS and parts and parts[1] and not containsAny(nm, C.WHITE_SPARE) and thingInWay(parts) then
                        local seen = call(parts[1], "isVisible")
                        local _, _, _, al = call(parts[1], "getColor")
                        addOne(rid, nil, parts, x, y, seen == 0 or seen == false or (fin(al) and al < 0.05), containsAny(nm, C.BODY_WORDS))
                    end
                end
'''),
('''        V.n, V.seen, MAP.list = 0, {}, nil
        K.night(0, 0, nil, 0.3); K.camBack(0.35)
''', '''        V.n, V.pieces, V.seen, MAP.list = 0, 0, {}, nil
        K.night(0, 0, nil, 0.3); K.camBack(0.35)
'''),
('''        V.x, V.y, V.till, V.seen, V.n = x, y + C.WHITE_AT, S.t + all + 0.4, {}, 0
        for _, R1 in pairs(S.life.roots) do
            if R1.x and not R1.gone and inWay(R1.x, R1.y) then V.seen[R1.rid] = true; addOne(R1.rid, R1, R1.parts, R1.x, R1.y) end
        end
''', '''        V.x, V.y, V.feet, V.till, V.seen, V.n, V.pieces, V.ball = x, y + C.WHITE_AT, y, S.t + all + 0.4, {}, 0, 0, nil
        for _, R1 in pairs(S.life.roots) do
            if R1.x and not R1.gone and inWay(R1.x, R1.y) then V.seen[R1.rid] = true; addOne(R1.rid, R1, R1.parts, R1.x, R1.y, false, R1.piece) end
        end
'''),
('''            for _ = 1, 2 do
                if A.j < V.n and A.j < want then
''', '''            for _ = 1, (V.n > 30) and 3 or 2 do
                if A.j < V.n and A.j < want then
'''),
('''        S.shade = clamp(q / (C.WHITE_BACK * 0.7), 0, 1)
''', '''        if q > 0.12 then sweep() end
        S.shade = clamp(q / (C.WHITE_BACK * 0.7), 0, 1)
'''),
])
