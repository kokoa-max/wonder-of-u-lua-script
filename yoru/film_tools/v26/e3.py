import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
P = '/home/user/yoru/src/8c_second_moves.lua'; s = open(P, encoding='utf-8').read()
a = s.index("    -- a moment later: whatever is still there although it was deleted is deleted once more"); b = s.index("    -- WHAT IS IN ITS WAY: V[1] .. V[V.n], from him outwards, WHATEVER IT IS")
s = s[:a] + '''    -- a moment later: whatever is still there although it was deleted is deleted once more, and again as soon as nobody is left who may hold it (the game may keep what somebody has in the hand).
    -- And if even that does not help, it is hidden, can touch nothing any more, is taken far away, and is deleted a last time up there
    function V.putAway(e, y)
        BUD.n = BUD.n + 5
        ecall(e, "setVisible", 0); ecall(e, "setCollisionEnabled", 0); ecall(e, "setGravityScale", 0); ecall(e, "freeze", 1)
        local x = getPos(e)
        ecall(e, "setPosition", x or 0, y)
    end
    local function sweep()
        local n0, A = BUD.n, S.act
        local wait = A and (A.kind == "white" or A.kind == "last") and A.phase ~= "back" and ((A.kind == "last") and A.e or A.kind == "white" and A.j or 0) < V.n
        for i = LEFT.n, 1, -1 do
            if BUD.n - n0 > 24 or over() then return end
            local q = LEFT[i]
            if S.t >= q.t and not (wait and q.tries > 0) then
                local still, whole = false, ent(q.id)
                if q.tries == 2 then q.y = (S.A.y or 0) + CONFIG.PARK_Y + 30 end
                for k = 1, seqLen(q.parts) + 1 do
                    local p = q.parts[k] or whole
                    if p and not S.own[p._id] and (k == 1 or p ~= q.parts[1]) and isValid(p) then
                        still = true
                        local _, y = nil, nil
                        if q.tries == 3 then _, y = getPos(p) end
                        if q.tries == 2 then V.putAway(p, q.y)
                        elseif q.tries < 2 or y and abs(y - q.y) < 2 then BUD.n = BUD.n + 1; ecall(p, "delete") end         -- (is it really the one that was taken up there?)
                    end
                end
                if still and q.tries < 3 then
                    if q.tries == 0 and spawn and type(spawn.destroy) == "function" and not S.own[q.id] then BUD.n = BUD.n + 1; pcall(spawn.destroy, q.id) end
                    q.tries = q.tries + 1
                    q.t = S.t + ((q.tries == 3) and 1.5 or 0.15)
                else
                    LEFT[i] = LEFT[LEFT.n]; LEFT[LEFT.n] = nil; LEFT.n = LEFT.n - 1
                end
            end
        end
    end
''' + s[b:]
open(P, 'w', encoding='utf-8').write(s)
rep('8c_second_moves.lua', [
 ("""        local x0, x1, y0, y1 = 1e9, -1e9, 1e9, -1e9
        local all = seqLen(parts)
        local n = min(all, 6)
        local bx, by
""", """        local x0, x1, y0, y1 = 1e9, -1e9, 1e9, -1e9
        local all = seqLen(parts)
        local n = min(all, 6)
        local bx, by
        local known = false                                 -- (has the game told any size?)
"""),
 ("""                local hw, hh = 0.25, 0.25
                if fin(a) and fin(b) and fin(c) and fin(d) then
                    if abs(x - a)""", """                local hw, hh = 0.25, 0.25
                if fin(a) and fin(b) and fin(c) and fin(d) then
                    known = true
                    if abs(x - a)"""),
 ("""                    a, b = call(parts[i], "getSize")
                    if fin(a) and fin(b) then
                        local t = call(parts[i], "getAngle")
                        t = fin(t) and t * D2R or 0
""", """                    a, b = call(parts[i], "getSize")
                    if fin(a) and fin(b) then
                        known = true
                        local t = call(parts[i], "getAngle")
                        t = fin(t) and t * D2R or 0
"""),
 ("""        if x1 < x0 and bx then return bx - 0.25, bx + 0.25, by - 0.25, by + 0.25 end
        return x0, x1, y0, y1
    end
    -- Never taken: the floor he stands on, what lies deeper than his feet, and what is as big as the map. (But""", """        if x1 < x0 and bx then return bx - 0.25, bx + 0.25, by - 0.25, by + 0.25, known end
        return x0, x1, y0, y1, known
    end
    -- Never taken: the floor he stands on, what lies deeper than his feet, what is as big as the map, and what has no size at all and cannot be dragged: that is a part of the map. (But"""),
 ("""        local x0, x1, y0, y1 = V.extent(parts)
        local wide, C = x1 - x0, CONFIG
        if wide < 0 or max(wide, y1 - y0) > C.WHITE_HUGE then return false end
""", """        local x0, x1, y0, y1, known = V.extent(parts)
        local wide, C = x1 - x0, CONFIG
        if wide < 0 or max(wide, y1 - y0) > C.WHITE_HUGE then return false end
        if not known then
            local dr = call(parts[1], "isDraggable")
            if dr == 0 or dr == false then return false end
        end
"""),
 ("""        if containsAny(nm or lowName(ent(id)), CONFIG.WHITE_GEAR) then return "gear" end
""", """        nm = nm or lowName(ent(id))
        if string.find(nm, "chip", 1, true) or string.find(nm, "lua", 1, true) then return "chip" end
        if containsAny(nm, CONFIG.WHITE_GEAR) then return "gear" end
"""),
 ("""                if A.hit then V.lookAnew() end
            end
            lookAtMap()
""", """                if A.hit then V.lookAnew() end
            end
            lookAtMap()
            if LEFT.n > 0 then sweep() end
"""),
])
rep('1_config.lua', [
 ("""    WHITE_NEVER     = { "ground", "terrain", "map" },   -- the ground: things with such names stay...
""", """    -- the ground and whatever else belongs to the map: things with such names stay (none of the game's own items is called like that)...
    WHITE_NEVER     = { "ground", "terrain", "map", "floor", "border", "boundary", "barrier", "collider", "platform", "landscape", "environment", "background" },
"""),
 ("""    WHITE_GEAR      = { "chip", "trigger", "synth", "controller", "sensor" },""", """    WHITE_GEAR      = { "trigger", "synth", "controller", "sensor" },"""),
])
print('ok')
