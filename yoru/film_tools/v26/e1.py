import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
P = '/home/user/yoru/src/8c_second_moves.lua'; s = open(P, encoding='utf-8').read()
a = s.index("    local LEFT = { n = 0, all = 0 }"); b = s.index("    -- HIS FACE: the picture is where his head really is, and as big.")
assert s.count("    local LEFT = { n = 0, all = 0 }") == 1 and s.count("    -- HIS FACE: the picture is where his head really is, and as big.") == 1
B = open('/tmp/claude-0/s/411227670288/scratchpad/yoru/v26/block1.lua', encoding='utf-8').read()
def one(x, y):
    global B
    assert B.count(x) == 1, (B.count(x), x[:80]); B = B.replace(x, y)
one("                    if d < bd or best and best.of == nil and h.of and d < far then best, bd = h, d end\n", "                    if d < bd then best, bd = h, d end\n")
one("q.crew, q.apart, q.quiet = true, true, n > 0; n = n + 1", "q.crew, q.apart, q.quiet = true, true, n % 2 == 1; n = n + 1")
one("""        if S.gone[id] or rootIdOf(id) ~= id or V.crewOf(id) then return 1 end
""", """        if S.gone[id] or V.crewOf(id) then return 0 end
        if rootIdOf(id) ~= id then return 1 end
""")
one("        elseif not V.gearOf[id] and seqLen(V.crews) > 0 then\n", "        elseif not V.gearOf[id] then\n")
one("        V.gear, V.gearOf, V.chips = {}, {}, {}\n", "        V.gear, V.gearOf, V.chips, V.out, V.outN = {}, {}, {}, {}, 0\n")
one("            if key == S.key then return 1 end               -- (his own, whatever happened to it)\n",
    "            -- (his own, whatever happened to it. Just after his chip was started again they still have the old key)\n            if key == S.key or word == \"yoru\" and (S.nCar or 0) < TOTAL_CAR then return 0 end\n")
s = s[:a] + B + s[b:]
open(P, 'w', encoding='utf-8').write(s)
rep('8c_second_moves.lua', [
 # the white cut
 ("""        V.x, V.y, V.feet, V.till, V.seen, V.have, V.n, V.pieces, V.ball = x, y + C.WHITE_AT, y, S.t + all + 0.4, {}, {}, 0, 0, nil
""", """        V.x, V.y, V.feet, V.till, V.seen, V.have, V.n, V.pieces, V.ball = x, y + C.WHITE_AT, y, S.t + all + 0.4, {}, {}, 0, 0, nil
        V.fresh()
"""),
 ("""            if not A.again and q > C.WHITE_WHITE * 0.4 then A.again = true; V.lookAnew() end
""", """            if not A.again and q > C.WHITE_WHITE * 0.4 then A.again = true; V.lookAnew()
            elseif A.again and not A.third and not MAP.list and A.j >= V.n and S.t > (A.goneT or 0) + 0.05 then
                A.third = true                              -- (and a last time, when all of them are gone: what somebody held in the hand lies there only now)
                if A.hit then V.lookAnew() end
            end
"""),
 ("""                    if v.hidden then local O = S.life.objs[v.rid]; if O and not O.gone then K.hurtObj(O, C.WHITE_LAST) end        -- (another creature: it is only hurt, but badly)
                    elseif C.WHITE_DELETE then
                        V.forbid(v)
                        if R then K.erase(R) else local O = S.life.objs[v.rid]; if O then O.gone = true end; deleteAll(v.rid, v.parts) end
                        V.burn(vx, vy, d, R and 1 or 0.6)
                    else
""", """                    if C.WHITE_DELETE then
                        V.away(v); A.goneT = S.t
                        if not v.quiet then V.burn(vx, vy, d, (R or v.crew) and 1 or 0.6) end
                    elseif v.hidden then local O = S.life.objs[v.rid]; if O and not O.gone then K.hurtObj(O, C.WHITE_LAST) end        -- (another creature: it is only hurt, but badly)
                    else
"""),
 ("""            if q < C.WHITE_WHITE or A.j < V.n or (MAP.list and q < C.WHITE_WHITE + 0.3) then return end
""", """            if q < C.WHITE_WHITE or A.j < V.n or (MAP.list or A.hit and not A.third) and q < C.WHITE_WHITE + 0.3 then return end
"""),
 ("""            V[i] = nil
        end
        V.n, V.pieces, V.seen, V.have, MAP.list = 0, 0, {}, {}, nil
""", """            V[i] = nil
        end
        V.wakeUp()
        V.n, V.pieces, V.seen, V.have, V.gear, MAP.list, MAP.all = 0, 0, {}, {}, {}, nil, nil
"""),
 # the last attack
 ("""        V.n, V.pieces, V.seen, V.have, V.ball, MAP.list, S.allWhite, S.negative = 0, 0, {}, {}, nil, nil, nil, nil
""", """        V.wakeUp()
        V.n, V.pieces, V.seen, V.have, V.gear, V.ball, MAP.list, MAP.all, S.allWhite, S.negative = 0, 0, {}, {}, {}, nil, nil, nil, nil, nil
"""),
 ("""        V.x, V.y, V.feet, V.till, V.seen, V.have, V.ball = x, y + 1.0, y, S.t + all + 0.6, {}, {}, C.LAST_SIZE
""", """        if not V.crews then V.fresh() end
        V.x, V.y, V.feet, V.till, V.seen, V.have, V.ball, V.dk = x, y + 1.0, y, S.t + all + 0.6, {}, {}, C.LAST_SIZE, 1
"""),
 ("""        if v.hidden then if O and not O.gone then K.hurtObj(O, C.WHITE_LAST) end
        elseif C.WHITE_DELETE then
            V.forbid(v)
            if R then K.erase(R) else if O then O.gone = true end; deleteAll(v.rid, v.parts) end
        else
""", """        if C.WHITE_DELETE then V.away(v)
        elseif v.hidden then if O and not O.gone then K.hurtObj(O, C.WHITE_LAST) end
        else
"""),
 ("""        v.done = true
        K.cutLine(vx, vy + 0.2, rand(-80, 80), 6.0, 0.22, 0, 0.6, WHITE)
""", """        v.done = true
        if v.quiet then return end
        K.cutLine(vx, vy + 0.2, rand(-80, 80), 6.0, 0.22, 0, 0.6, WHITE)
"""),
 ("""                if v and q > 0.02 and gone < 30 and (i == 1 or not over()) then A.e = A.e + 1; if not v.done then gone = gone + seqLen(v.parts); V.goneIn(v) end end
            end
            if q < 0.34 or A.e < V.n or (MAP.list and q < 0.6) then return end
""", """                if v and q > 0.02 and gone < 30 and (i == 1 or not over()) then A.e = A.e + 1; if not v.done then gone = gone + seqLen(v.parts); V.goneIn(v); A.goneT = S.t end end
            end
            -- (and once more, when all of them are gone: what somebody held in the hand lies there only now)
            if not A.third and A.e >= V.n and not MAP.list and S.t > (A.goneT or 0) + 0.05 then A.third = true; V.lookAnew() end
            if q < 0.34 or A.e < V.n or (MAP.list or not A.third) and q < 0.7 then return end
"""),
 # the ban
 ("""        if not (C.BAN and B.ready) or q.hidden then return end
        B.dead[q.rid] = S.t
""", """        if not (C.BAN and B.ready) or q.hidden or q.crew then return end
        B.dead[q.rid] = S.t
"""),
 ("""    -- THIS ONE IS BEING DELETED: its kind is not to come back. (Never forbidden: loose limbs, what weapons fire, and what nobody could see)
""", """    -- THIS ONE IS BEING DELETED: its kind is not to come back. (Never forbidden: loose limbs, what weapons fire, what nobody could see, and machines and whatever else other creatures are made
    -- of: otherwise no save with a chip could be spawned any more)
"""),
 ("""            B.body[kind] = max(B.body[kind] or 0, n)
""", """            B.body[kind] = max(B.body[kind] or 0, n)
            -- (what it held in its hand may have become a part of it: that has a mechanism of its own, which no limb has)
            for i = 2, (mechanic and type(mechanic.has) == "function") and seqLen(q.parts) or 0 do
                local nm = lowName(q.parts[i])
                if nm ~= "" and not containsAny(nm, C.BODY_WORDS) then
                    BUD.n = BUD.n + 1
                    local ok, v = pcall(mechanic.has, q.parts[i]._id)
                    local k2 = ok and truthy(v) and V.name(q.parts[i])
                    if k2 and k2 ~= "|" and k2 ~= B.mine and not containsAny(k2, C.BAN_NOT) and not B.thing[k2] then B.thing[k2] = true; log("[Yoru] erased for good, it cannot come back: " .. k2) end
                end
            end
"""),
 ("""            -- (what cannot be seen belongs to another creature)
            local seen = call(parts[1], "isVisible")
            local _, _, _, al = call(parts[1], "getColor")
            if seen == 0 or seen == false or fin(al) and al < 0.05 then return nil end
""", """            -- (what cannot be seen belongs to another creature, and so does what one of mine has marked as its own)
            if K.otherChips(id) or V.unseen(parts) then return nil end
"""),
 ("""        if not B.on or act and (act.kind == "white" or act.kind == "last") then return end
        local l, known, n0 = B.list, B.known, BUD.n
        if LEFT.n > 0 and S.t > B.goneT + 0.15 then sweep() end
""", """        if act and (act.kind == "white" or act.kind == "last") then return end
        local l, known, n0 = B.list, B.known, BUD.n
        if LEFT.n > 0 and S.t > B.goneT + 0.15 then sweep() end
        if not B.on then return end
"""),
])
rep('7_world.lua', [
 ("""    -- hidden pictures that another chip (Verity, the Headless Horsemen ...) has claimed are never touched
""", """    -- BEFORE THE WHITE CUT, which deletes whatever is in its way: everything he is wired to is marked as his own, together with the thing it is a part of. Is there a device the game does not name
    -- at the moment, back comes how such a device is called: then nothing with that name is touched, it could be his
    local CALLED = { [CONFIG.CHIP_INPUT] = { "chip", "lua" }, [CONFIG.PAD_INPUT] = { "controller", "panel", "joystick", "button" }, [CONFIG.LAMP_INPUT] = { "lamp" }, living_trigger = { "trigger" }, all_trigger = { "trigger" } }
    function K.ownDevices()
        isDeviceId(0)
        local unsure, n = {}, 0
        for i = 1, seqLen(DEVPINS) do
            local pin = DEVPINS[i]
            local id = devId(pin)
            if id and id ~= 0 then S.own[id] = true; S.own[rootIdOf(id)] = true
            else
                local W = CALLED[pin] or string.find(pin, "synth", 1, true) and { "synth" } or string.find(pin, "cnt", 1, true) and { "sensor" }
                for k = 1, seqLen(W or nil) do n = n + 1; unsure[n] = W[k] end
            end
        end
        return unsure
    end
    -- hidden pictures that another chip (Verity, the Headless Horsemen ...) has claimed are never touched (only the white cut takes such a creature, and then all of it)
"""),
 ("""        if isDeviceId(rid) or K.otherChips(rid) then return "never" end
""", """        if isDeviceId(rid) or not all and K.otherChips(rid) then return "never" end
"""),
])
rep('1_config.lua', [
 ("gets up again: 1000 new health (HEALTH2), golden fire", "gets up again: 3000 new health (HEALTH2), golden fire"),
 ("    HEALTH2         = 1000,             -- his health in it\n", "    HEALTH2         = 3000,             -- his health in it\n"),
 ("With 20 every 3 seconds his 1000 last for two and a half minutes", "With 20 every 3 seconds his 3000 last for seven and a half minutes"),
 ("""whole picture. The cut gets thin, and every living, every thing and every loose piece in its way is gone for good
                         (WHITE_DELETE = false: it is only hurt). After every third one""", """whole picture. The cut gets thin, and ANYTHING in its way is gone for good: livings, loose pieces, houses, weapons, machines, and
                         other creatures made from saves with everything that belongs to them. Only he himself and the ground stay
                         (WHITE_DELETE = false: they are only hurt). After every third one"""),
 ("""    WHITE_SPARE     = { "camera", "panel", "button", "joystick", "sensor", "screen", "lever", "switch", "spawn" },      -- machines with such names stay...
    WHITE_NEVER     = { "ground", "terrain", "map", "chip", "lua", "trigger", "synth", "controller" },                  -- ...and these
""", """    WHITE_NEVER     = { "ground", "terrain", "map" },   -- the ground: things with such names stay...
    WHITE_SPARE     = {},               -- ...and these. Nothing at first, he deletes anything. If something is to stay, write a part of its name here, for example { "camera", "lamp" }
    WHITE_GEAR      = { "chip", "trigger", "synth", "controller", "sensor" },           -- (what the chip of another creature works with: it goes together with that chip...
    WHITE_GEAR_AT   = 9,                -- ...if it lies so near to it, in metres)
"""),
 ("""    WHITE_THINGS    = true,             -- things too (houses, boxes, weapons, vehicles), not only livings
    WHITE_MOST      = 60,               -- so many livings and things at most...
""", """    WHITE_THINGS    = true,             -- things too (houses, boxes, weapons, vehicles, machines, other creatures made from saves), not only livings
    WHITE_MOST      = 300,              -- so many livings and things at most...
"""),
])
print('ok')
