---------------------------------------------------------------------
-- 11. SMALL THINGS THAT FLY AND FADE: rocks, clouds of stone pixels, dust, the flash in an eye
---------------------------------------------------------------------
do
    local FX, nFX = {}, 0
    local function add(kind, x, y, q)
        local c = take(kind)
        if not c then return end
        q.c, q.x, q.y, q.t0 = c, x, y, S.t
        nFX = nFX + 1; FX[nFX] = q
    end
    function K.fxStep()
        local dt, i = S.dt, 1
        while i <= nFX do
            local q = FX[i]
            local k = (S.t - q.t0) / q.life
            if k >= 1 then give(q.c); FX[i] = FX[nFX]; FX[nFX] = nil; nFX = nFX - 1
            else
                local s, al = q.s0 + (q.s1 - q.s0) * k, 1
                if q.on then q.x, q.y, s = q.on.x, q.on.y, q.s1 * max(0.05, sin(min(1, k * 1.15) * pi) ^ 0.7)      -- (a flash rides on an eye)
                else
                    q.vy = q.vy - (q.g or 0) * dt
                    q.x, q.y = q.x + q.vx * dt, q.y + q.vy * dt
                    if q.floor and q.y < q.floor and q.vy < 0 then                                                      -- (rocks bounce, and roll out)
                        q.y = q.floor
                        q.vy = q.vy < -1 and -q.vy * 0.32 or 0
                        q.vx, q.va = q.vx * 0.55, q.vx * -160
                        if abs(q.vx) < 0.05 then q.vx, q.va = 0, 0 end
                    end
                    if q.fade then al = q.fade * (1 - k) elseif k > 0.93 then s = s * (1 - (k - 0.93) * 13) end
                end
                q.a = (q.a or 0) + (q.va or 0) * dt
                draw(q.c, q.x, q.y, q.a, s * (q.m or 1), s, al)
                i = i + 1
            end
        end
    end
    function K.fxOff() for i = 1, nFX do give(FX[i].c); FX[i] = nil end nFX = 0 end
    function K.flash(on, size) add("glint", on.x, on.y, { on = on, s0 = size, s1 = size, life = 0.42, va = 70, a = rand(0, 45) }) end
    function K.dust(x, y, size, vx) add("dust", x, y, { vx = vx or rand(-0.25, 0.25), vy = vx and 0.12 or 0.35, s0 = 0.55 * size, s1 = 1.3 * size, life = rand(0.7, 0.95), fade = 0.6, va = rand(-25, 25), a = rand(0, 360) }) end
    function K.cloud(x, y, size, vx, vy) add("grit", x, y, { vx = vx or 0, vy = vy or 0, g = 3, s0 = 0.7 * size, s1 = 1.5 * size, life = 0.65, fade = 1, m = math.random() < 0.5 and -1 or 1, va = rand(-60, 60) }) end
    local ROCKS = { "rock1", "rock2", "rock3", "rock4" }
    function K.rocks(n, x, y, w, h, vx, vy, floorY, size)
        for i = 1, n do                                 -- (big ones and small ones; they lie there for a while)
            local s = size * rand(1.0, 1.75)
            add(ROCKS[(i - 1) % 4 + 1], x + rand(-w, w), y + rand(-h, h), { vx = vx * rand(0.08, 0.30) + rand(-1.5, 1.5), vy = vy * 0.2 + rand(0.4, 3.0), g = 9.8, floor = floorY + 0.045 * s,
                a = rand(0, 360), va = rand(-360, 360), s0 = s, s1 = s, life = rand(4.5, 6.5) })
        end
    end
end

---------------------------------------------------------------------
-- 12. WHO IS THERE. The game is asked a few times a second how many things there are. When that number changes (somebody has been spawned), and every two seconds anyway, the list of
--     all things is looked through. A living is known by its parts, wherever in its chain they hang. Nothing is given up for ever: what did not look like a living is looked at again
--     later (a living that has just been made may still be growing its parts). Big things are remembered too: they can stand between his eyes and theirs
---------------------------------------------------------------------
local LIV, WALLS = { n = 0 }, { n = 0 }                 -- lists: LIV[1..n] = livings, WALLS[1..n] = big things near him
do
    local SEEN, NEXT, TRY, nSEEN, NEXTW = {}, {}, {}, 0, { n = 0 }                         -- SEEN[id] = what a thing turned out to be; NEXT[id] = when to look at it again
    local M = { t = 0, i = 0, askT = 0, devT = 0, soon = 1e9 }
    local WORDS = { "head", "body", "arm", "leg", "hand", "foot", "torso", "neck" }
    local DEVICE = { "chip", "trigger", "synth", "controller", "sensor", "lamp" }
    local function has(t, words)
        for i = 1, seqLen(words) do if string.find(t, words[i], 1, true) then return true end end
        return false
    end
    local function foreign(id)                          -- the hidden pictures of my other creatures are never touched
        for k, v in pairs(shared) do
            if type(v) == "table" and type(k) == "string" and k ~= "gorgon_claims" and string.find(k, "_claims", 1, true) and v[id] ~= nil then return true end
        end
        return false
    end
    local function nameOf(e) return string.lower(tostring(call(e, "getName") or "") .. " " .. tostring(call(e, "getLocalizedName") or "")) end
    -- everything he is wired to is his own
    local function ownDevices()
        for i = 1, seqLen(CONFIG.SYNTH_INPUTS) + 2 do
            local id = devId(i == 1 and CONFIG.CHIP_INPUT or i == 2 and CONFIG.PAD_INPUT or CONFIG.SYNTH_INPUTS[i - 2])
            if id and not S.own[id] then S.own[id] = true; local r = idOf(call(ent(id), "getRoot")); if r then S.own[r] = true end end
        end
    end
    -- a thing is looked at: a living, something big, or nothing of interest. (Small things without parts are done after two questions)
    local function classify(id)
        local e, w, h = ent(id), nil, nil
        local parts = seqLen(call(e, "getChildren")) >= 1
        if not parts then
            w, h = call(e, "getSize")
            if not (fin(w) and fin(h)) or max(w, h) < CONFIG.WALL_MIN then return "small" end
        end
        local ok, f = pcall(foreign, id)
        if ok and f then return "no" end
        local name = nameOf(e)
        if has(name, DEVICE) then return "no" end
        if parts then
            local R = { id = id, root = e, size = 1, face = 1, name = name, seen = 0, speed = 0, up = 0, nextT = 0 }
            K.learnParts(R)
            local alive = R.n >= 6 and R.e[4] ~= nil    -- (a body that has lost its head cannot look at anybody)
            if R.n == 0 then                            -- (another kind of creature: are its parts called like parts of a body?)
                local hits = 0
                for i = 1, min(R.nAll, 16) do if has(string.lower(tostring(call(R.all[i], "getName") or "")), WORDS) then hits = hits + 1 end end
                alive = hits >= 3
            end
            if alive then
                if LIV.n >= CONFIG.MAX_LIVINGS then return "full" end
                R.whole = R.n == 14
                R.core = R.e[1] or R.all[min(2, R.nAll)]
                LIV.n = LIV.n + 1; LIV[LIV.n] = R
                if not S.toldL or S.t - S.toldL > 10 then S.toldL = S.t; log("[Gorgon] he knows of " .. LIV.n .. (LIV.n == 1 and " living: " or " livings, the last one: ") .. name) end
                return "living"
            end
        end
        if not w then w, h = call(e, "getSize") end
        if fin(w) and fin(h) and max(w, h) >= CONFIG.WALL_MIN and max(w, h) < 60 and yes(call(e, "isVisible")) then
            local d = call(e, "isDraggable")            -- (what nobody can drag belongs to the map: its background protects nobody)
            if d == nil or yes(d) then return { e = e, w = abs(w) / 2, h = abs(h) / 2 } end
        end
        return "no"
    end
    local function waitFor(id)                          -- when is it looked at again?
        local n = (TRY[id] or 0) + 1
        TRY[id] = n
        local wait = CONFIG.ASK_AGAIN[min(n, seqLen(CONFIG.ASK_AGAIN))] or 40
        NEXT[id] = S.t + wait
        if n <= 2 then M.soon = min(M.soon, S.t + wait) end
    end
    local function consider(v)                          -- returns how much work it was
        local id = idOf(v)
        if not id or S.own[id] then return 0 end
        local q = SEEN[id]
        if q == "no" then
            if S.t < (NEXT[id] or 0) then return 1 end
            if seqLen(call(ent(id), "getChildren")) == 0 then waitFor(id); return 4 end           -- (it still has no parts: no living)
            if M.again then return 1 end                -- (one real second look for each picture)
            M.again = true
        end
        if q == nil or q == "no" then
            local r = idOf(call(ent(id), "getRoot"))
            if r and r ~= id then                       -- (only the root counts: the list names roots, so this is something that hangs on another thing now)
                SEEN[id], NEXT[id] = "no", S.t + 10
                if S.own[r] or SEEN[r] ~= nil then return 3 end
                id = r
            end
            local ok, c = pcall(classify, id)
            if q == nil then nSEEN = nSEEN + 1 end
            if not ok then
                if not S.toldE then S.toldE = true; log("[Gorgon] a thing could not be looked at: " .. tostring(c)) end
                c = "no"
            end
            SEEN[id] = (c == "full" or c == "small") and "no" or c
            if SEEN[id] == "no" then waitFor(id) end
            return c == "small" and 10 or 40
        end
        if type(q) == "table" and CONFIG.WALLS_PROTECT then                                        -- something big: is it near him?
            local x, y = getPos(q.e)
            if x and abs(x - (EYES.x or 0)) < CONFIG.RANGE + 4 and NEXTW.n < CONFIG.MAX_WALLS then
                q.x, q.y, q.at = x, y, S.t
                local a = call(q.e, "getAngle")
                q.a = fin(a) and a or 0
                NEXTW.n = NEXTW.n + 1; NEXTW[NEXTW.n] = q
            end
            return 8
        end
        return 1
    end
    local function howMany()
        if not (env and env.entityCount) then return nil end
        BUD.n = BUD.n + 1
        local ok, v = pcall(env.entityCount)
        return ok and fin(v) and v or nil
    end
    function K.scan()
        if not (SCAN.done and S.ready) then return end
        if S.t >= M.devT then M.devT = S.t + 2; ownDevices() end
        M.again = false
        if not M.list then
            if S.t >= M.askT then
                M.askT = S.t + CONFIG.COUNT_EVERY
                local n = howMany()
                if n ~= M.count then M.count = n; M.t = min(M.t, S.t) end
            end
            if S.t < min(M.t, M.soon) or S.t < (M.restT or 0) then return end
            M.t, M.soon, M.restT = S.t + CONFIG.SCAN_EVERY, 1e9, S.t + 0.25
            M.list, M.i = K.allThings(), 0
            if nSEEN > 1500 then                        -- (numbers of things that are long gone are thrown away)
                SEEN, NEXT, TRY, nSEEN = {}, {}, {}, 0
                for i = 1, LIV.n do SEEN[LIV[i].id] = "living" end
                for id in pairs(S.stoneOf) do SEEN[id] = "stone" end
            end
            if not M.list then return end
        end
        local left = 90                                 -- so much work for one picture
        while left > 0 do
            local v = M.list[M.i + 1]
            if v == nil then
                M.list = nil
                WALLS, NEXTW = NEXTW, WALLS             -- (the new list of big things is complete)
                for i = 1, NEXTW.n do NEXTW[i] = nil end
                NEXTW.n = 0
                break
            end
            M.i = M.i + 1
            left = left - consider(v)
        end
    end
    -- where each living is, how it stands and which way it looks. One of them for each picture: the one that has waited longest beyond its time
    local function watch(R)
        local x, y = getPos(R.core)
        if not x then
            R.miss = (R.miss or 0) + 1
            if R.miss >= 3 then R.gone = true end
            return
        end
        R.miss, R.look = 0, (R.look or 0) + 1
        local dt = S.t - (R.t or 0)
        if R.x and dt > 0.001 then R.speed = R.speed * 0.4 + 0.6 * min(sqrt((x - R.x) ^ 2 + (y - R.y) ^ 2) / dt, 50) end
        R.x, R.y, R.t = x, y, S.t
        local near = abs(x - EYES.x) < CONFIG.RANGE + 1 and abs(y - EYES.y) < CONFIG.RANGE_UP + 1
        R.nextT = S.t + (near and (S.off > 0.5 or R == S.target) and CONFIG.LOOK_NEAR or CONFIG.LOOK_FAR) * (1 + 0.7 * S.easy)
        local cx, cy = getPos(R.e[3])
        local hx, hy = getPos(R.e[4])
        if cx and R.e[1] then R.up = (cy - y) / (0.352 * R.size) else R.up = 1 end
        R.head = hx ~= nil or R.n == 0
        R.hx, R.hy = hx or x, hy or y + 0.4
        if R.e[1] and R.e[3] then
            if near and R.look % 3 == 1 then K.facing(R) end
            if R.look <= 3 or R.look % 40 == 0 then K.measure(R) end
        else R.face = (EYES.x >= x) and 1 or -1 end     -- (nobody knows where the front of such a creature is)
        if near and R.look % 6 == 1 then
            local hp = call(R.e[3] or R.core, "getHealth")
            if fin(hp) then if hp > 0 then R.hp, R.dead = hp, false elseif R.hp then R.dead = true end end
        end
    end
    function K.watchAll()
        if not S.ready then return end
        local most, md = nil, 0
        for i = 1, LIV.n do
            local R = LIV[i]
            local d = S.t - R.nextT
            if d > md and not S.own[R.id] then most, md = R, d end
        end
        if most then watch(most) end
        for i = LIV.n, 1, -1 do                         -- (whoever has left the map is forgotten; whoever is stone is in another list)
            local R = LIV[i]
            if R.gone or R.stone or S.own[R.id] then
                SEEN[R.id], TRY[R.id], NEXT[R.id] = R.stone and "stone" or nil, nil, nil
                LIV[i] = LIV[LIV.n]; LIV[LIV.n] = nil; LIV.n = LIV.n - 1
            end
        end
    end
    function K.unsee(id) SEEN[id], TRY[id], NEXT[id] = nil, nil, nil end
    -- another Gorgon: they do not hurt each other
    function K.kin(id)
        local w = common("gorgon_wearers")[tostring(id)]
        return type(w) == "table" and S.t - (w.t or -99) < 5
    end
    -- is something big between two eyes? Only what holds neither of the two eyes counts (nobody is protected by the house he is in)
    function K.blocked(x1, y1, x2, y2)
        if not CONFIG.WALLS_PROTECT then return false end
        for i = 1, WALLS.n do
            local q = WALLS[i]
            local r = sqrt(q.w * q.w + q.h * q.h)
            if q.x + r > min(x1, x2) and q.x - r < max(x1, x2) and q.y + r > min(y1, y2) and q.y - r < max(y1, y2) then
                if S.t - q.at > 0.15 then
                    local x, y = getPos(q.e)
                    if x then local a = call(q.e, "getAngle"); q.x, q.y, q.a, q.at = x, y, fin(a) and a or 0, S.t else q.x = 1e6 end
                end
                local c, s = cos(-q.a * D2R), sin(-q.a * D2R)
                local ax, ay, bx, by = x1 - q.x, y1 - q.y, x2 - q.x, y2 - q.y
                ax, ay = ax * c - ay * s, ax * s + ay * c
                bx, by = bx * c - by * s, bx * s + by * c
                local w, h = q.w, q.h
                if not (abs(ax) < w and abs(ay) < h) and not (abs(bx) < w and abs(by) < h) then
                    -- (the part of the line that is between its left and right side, and between its top and bottom)
                    local dx, dy = bx - ax, by - ay
                    local t0, t1 = 0, 1
                    if abs(dx) < 1e-6 then if abs(ax) > w then t1 = -1 end
                    else local u, v = (-w - ax) / dx, (w - ax) / dx; if u > v then u, v = v, u end t0, t1 = max(t0, u), min(t1, v) end
                    if abs(dy) < 1e-6 then if abs(ay) > h then t1 = -1 end
                    else local u, v = (-h - ay) / dy, (h - ay) / dy; if u > v then u, v = v, u end t0, t1 = max(t0, u), min(t1, v) end
                    if t0 <= t1 then return true end
                end
            end
        end
        return false
    end
end

---------------------------------------------------------------------
-- 13. TURNING TO STONE. The living itself becomes the statue: it is held still, thrown into a pose of fright, its skin turns dark from the head to the feet, and right behind
--     that the stone pixels appear on it, one on each pixel of its body
---------------------------------------------------------------------
local STONES = { n = 0 }
do
    local PART = {}                                     -- PART[id of a part] = its statue
    local UPPER = { 2, 3, 4, 11, 12, 13, 14 }           -- (belly, chest, head and arms)
    local FEEL = { 4, 3, 12, 14, 2, 1, 5, 6, 8, 9 }     -- (the parts that feel a hit)
    local BREAK, nBREAK = {}, 0
    local function book() return common("gorgon_statues") end
    local function tintOf(name)
        for i = 1, seqLen(CONFIG.STONE_TINTS) do
            local q = CONFIG.STONE_TINTS[i]
            if q[1] == "" or string.find(name or "", q[1], 1, true) then return q end
        end
        return { "", 0.40, 0.38, 0.55 }
    end
    -- takes the colours out of one part: first out of its skin; once the stone lies on it only what sticks out is still to be seen, and that has its own numbers
    local function dye(T, e, covered)
        local q, o = T.tint, covered and 3 or 0
        call(e, "setColor", q[2 + o] or q[2], q[3 + o] or q[3], q[4 + o] or q[4], 1)
    end
    -- two free pictures of the same pose (a different pose each time)
    local function overlays(T, pose)
        for i = 0, 2 do
            local p = pose or (S.n.stones + i) % 3 + 1
            local a, b = take("stone" .. p .. "_top"), take("stone" .. p .. "_low")
            if a and b then T.pose, T.top, T.low = p, a, b; return true end
            if a then a.used = false end
            if b then b.used = false end
            if pose then break end
        end
        return false
    end
    S.stoneOf = {}
    local function list(T) STONES.n = STONES.n + 1; STONES[STONES.n] = T; S.stoneOf[T.id] = T end
    -- a living that cannot be a statue with pixels: it only turns dark where it stands
    local function plain(T)
        if T.top then give(T.top); give(T.low); T.top, T.low = nil, nil end
        T.plain = true
    end
    function K.petrify(R)
        local T = { R = R, id = R.id, t0 = S.t, i = 0, x = {}, y = {}, a = {}, dark = {}, z = R.size, face = (EYES.x >= R.x) and 1 or -1, tint = tintOf(R.name), eye = { x = R.hx, y = R.hy }, ex = {}, nex = 0 }
        R.stone = T
        if not (R.whole and overlays(T)) then plain(T) end
        for i = 1, R.nAll do call(R.all[i], "freeze", 1); PART[R.all[i]._id] = T end
        list(T)
        S.n.stones = S.n.stones + 1
        K.play(CONFIG.CUE_CAUGHT)
        K.flash(EYES, 0.55); K.flash(T.eye, 0.6)
        for i = 1, seqLen(S.snakes) do local s = S.snakes[i]; if s.bite and s ~= S.carrier and (s == S.gold or math.random() < 0.6) then s.biteT, s.lungeT = S.t + rand(0.4, 0.8), S.t + rand(0, 0.12) end end
        if not S.told or S.t - S.told > 8 then S.told = S.t; log("[Gorgon] a living looked into his eyes: stone number " .. S.n.stones) end
    end
    local function goal(T, i)                           -- where a part is in the pose
        local p = POSE[T.pose].p[i]
        return T.gx + T.face * T.z * p[1], T.gy + T.z * p[2], T.face * p[3]
    end
    local function backOut(k) k = clamp(k, 0, 1) - 1; return 1 + 2.1 * k * k * k + 1.1 * k * k end
    -- reads where all its parts are (five for each picture)
    local function readParts(T)
        local R = T.R
        for _ = 1, 5 do
            T.i = T.i + 1
            local e = R.e[T.i]
            if T.i > 14 then break end
            if e then
                local x, y = getPos(e)
                local a = call(e, "getAngle")
                T.x[T.i], T.y[T.i], T.a[T.i] = x or R.x, y or R.y, fin(a) and a or 0
            end
        end
        if T.i < 14 then return end
        local low = 1e9
        for i = 1, 14 do if T.y[i] and T.y[i] < low then low = T.y[i] end end
        T.gy = low - 0.0294 * T.z
        T.gx = (T.x[1] or R.x) - (T.pose and T.face * T.z * POSE[T.pose].p[1][1] or 0)
        -- (whatever else hangs on it goes along with the part that it is nearest to)
        for i = 1, R.nAll do
            local e, known = R.all[i], R.all[i]._id == R.id
            for j = 1, 14 do if R.e[j] == e then known = true end end
            if not known and T.nex < 6 then
                local x, y = getPos(e)
                local best, bd = nil, 9
                for j = 1, 14 do if x and T.x[j] then local d = abs(x - T.x[j]) + abs(y - T.y[j]); if d < bd then best, bd = j, d end end end
                if best then
                    local a = call(e, "getAngle")
                    local c, s = cos(-T.a[best] * D2R), sin(-T.a[best] * D2R)
                    local dx, dy = x - T.x[best], y - T.y[best]
                    T.nex = T.nex + 1
                    T.ex[T.nex] = { e = e, j = best, x = dx * c - dy * s, y = dx * s + dy * c, a = (fin(a) and a or 0) - T.a[best] }
                end
            end
        end
    end
    -- THE WAY INTO THE POSE: every part turns in its joint (arms swing round the shoulder, shins round the knee), so nothing is pulled apart on the way.
    -- JOINT[part] = the part that holds it, the joint seen from the middle of that one (up), and seen from its own middle (forward, up); metres
    local JOINT = { false, { 1, 0.088, 0, -0.088 }, { 2, 0.088, 0, -0.088 }, { 3, 0.094, 0, -0.104 }, { 1, -0.072, 0, 0.13 }, { 5, -0.13, 0, 0.13 }, { 6, -0.13, -0.03, 0.03 },
        { 1, -0.072, 0, 0.13 }, { 8, -0.13, 0, 0.13 }, { 9, -0.13, -0.03, 0.03 }, { 3, 0.046, 0, 0.126 }, { 11, -0.129, 0, 0.129 }, { 3, 0.046, 0, 0.126 }, { 13, -0.129, 0, 0.129 } }
    local PX, PY, PA = {}, {}, {}                       -- where the parts are on their way (one set for all statues)
    local function chain(T, k)
        local P, f, z = POSE[T.pose].p, T.face, T.z
        local side = T.R.face + (f - T.R.face) * clamp(k, 0, 1)
        for i = 1, 14 do
            local J = JOINT[i]
            if not J then
                local x, y, a = goal(T, i)
                PX[i], PY[i], PA[i] = T.x[i] + (x - T.x[i]) * k, T.y[i] + (y - T.y[i]) * k, T.a[i] + near180(a - T.a[i]) * k
            else
                local h = J[1]
                local r = near180(T.a[i] - T.a[h])      -- (how far it is bent in its joint now, and how far it will be)
                local d = f * (P[i][3] - P[h][3]) - r
                if i > 10 and h == 3 then d = near180(d) end                                       -- (only a shoulder turns all the way round: it takes the shorter way)
                local a, u = PA[h] + r + d * k, PA[h] * D2R
                local jx, jy = PX[h] - sin(u) * J[2] * z, PY[h] + cos(u) * J[2] * z
                local c, s, ox, oy = cos(a * D2R), sin(a * D2R), J[3] * side * z, J[4] * z
                PX[i], PY[i], PA[i] = jx - ox * c + oy * s, jy - ox * s - oy * c, a
            end
        end
    end
    local function onTheWay(T, k)
        if not T.off then                               -- (its joints may be a little different from these: it starts exactly where it is and ends exactly in its pose)
            local o = {}
            chain(T, 0); for i = 1, 14 do o[i], o[i + 14] = T.x[i] - PX[i], T.y[i] - PY[i] end
            chain(T, 1); for i = 1, 14 do local x, y = goal(T, i); o[i + 28], o[i + 42] = x - PX[i], y - PY[i] end
            T.off = o
        end
        chain(T, k)
        local o, u = T.off, clamp(k, 0, 1)
        for i = 1, 14 do PX[i], PY[i] = PX[i] + o[i] + (o[i + 28] - o[i]) * u, PY[i] + o[i + 14] + (o[i + 42] - o[i + 14]) * u end
    end
    local function placePart(T, i, way)
        local R, x, y, a = T.R, goal(T, i)
        if way then x, y, a = PX[i], PY[i], PA[i] end
        if R.e[i] then call(R.e[i], "setPosition", x, y); call(R.e[i], "setAngle", a) end
        if i == 4 then T.eye.x, T.eye.y = x + T.face * 0.05 * T.z, y + 0.02 * T.z end
        for j = 1, T.nex do
            local q = T.ex[j]
            if q.j == i then
                local c, s = cos(a * D2R), sin(a * D2R)
                call(q.e, "setPosition", x + q.x * c - q.y * s, y + q.x * s + q.y * c); call(q.e, "setAngle", a + q.a)
            end
        end
    end
    -- the game must really have put it into the pose; if not, no pixels are laid over it
    local function inPose(T)
        local sum, n = 0, 0
        for _, i in ipairs({ 1, 3, 4, 7, 12 }) do
            local x, y = getPos(T.R.e[i])
            if x then local gx, gy = goal(T, i); sum = sum + sqrt((x - gx) ^ 2 + (y - gy) ^ 2); n = n + 1 end
        end
        return n >= 3 and sum / n < 0.08 * T.z
    end
    local function drawStone(T, up, low)
        local P, f, z = POSE[T.pose], T.face, T.z
        if T.top and up > 0 then draw(T.top, T.gx + f * z * P.top[1], T.gy + z * P.top[2], 0, f * z, z, up) end
        if T.low and low > 0 then draw(T.low, T.gx + f * z * P.low[1], T.gy + z * P.low[2], 0, f * z, z, low) end
    end
    local function note(T)
        book()[tostring(T.id)] = { key = S.key, t = S.t, pose = T.pose, face = T.face, x = T.gx, y = T.gy, z = T.z, plain = T.plain, half = T.half }
    end
    local function turning(T)
        local R, k = T.R, (S.t - T.t0) / CONFIG.TURN_TO_STONE
        if T.i < 14 then readParts(T); return end
        -- the fright: it is thrown back into its pose. All parts at once, and always the one that holds before the one that is held: whether the game takes the held one along or not,
        -- each of them ends up in its own place. In its place it is set twice more, so nothing can be left behind
        if not T.plain and not T.posed then
            local u = clamp((k - 0.13) / 0.30, 0, 1)
            if u > 0 and (S.t >= (T.moveT or 0) or u >= 1) then
                T.moveT = S.t + 0.015
                local way = u < 1
                if way then onTheWay(T, backOut(u)) end
                for i = 1, 14 do if R.e[CHAIN[i]] then placePart(T, CHAIN[i], way) end end
                if u >= 1 then T.set = (T.set or 0) + 1; T.posed = T.set >= 3 end
            end
        end
        if T.posed and not T.sure and k >= 0.48 then
            T.sure = true
            if not inPose(T) then
                if not S.poseTold then S.poseTold = true; log("[Gorgon] the game keeps this living in its own pose: it gets no stone pixels, only their colour") end
                plain(T)
            end
        end
        -- its skin turns dark, from the head down
        for i = 1, 14 do
            if not T.dark[i] then
                local y = T.plain and ((T.y[i] or T.gy) - T.gy) / T.z or POSE[T.pose].p[i][2]
                if k >= 0.42 + 0.36 * clamp(1 - y / 1.25, 0, 1) then
                    T.dark[i] = true
                    if R.e[i] then dye(T, R.e[i], false) end
                end
            end
        end
        -- loose pixels run down over it, and behind them the stone stays
        if k >= 0.38 and k < 0.98 then
            if T.grit == nil then T.grit = take("grit") or false end
            if T.grit then
                local u = (k - 0.38) / 0.60
                local m = floor(S.t * 14) % 2 == 0 and 1 or -1
                draw(T.grit, T.gx + 0.05 * T.face * T.z + rand(-0.015, 0.015), T.gy + T.z * (1.22 - 1.16 * u), 0, m * T.z, T.z * (0.85 + 0.15 * m), min(1, u * 8, (1 - u) * 6))
            end
        elseif T.grit then give(T.grit); T.grit = nil end
        if not T.plain then
            drawStone(T, clamp((k - 0.52) / 0.20, 0, 1), clamp((k - 0.68) / 0.22, 0, 1))
            if k >= 0.72 and not T.covered then T.covered = true; for i = 1, 7 do local e = R.e[UPPER[i]]; if e then dye(T, e, true) end end end      -- (its leaf or stem)
        end
        if k >= 0.74 and not T.dusted then T.dusted = true; K.dust(T.gx - 0.12 * T.z, T.gy + 0.05 * T.z, 0.8 * T.z, -0.45); K.dust(T.gx + 0.12 * T.z, T.gy + 0.05 * T.z, 0.8 * T.z, 0.45) end
        if k >= 1 then
            if T.grit then give(T.grit); T.grit = nil end
            T.done, T.doneT, T.sub = true, S.t, 0
            for i = 1, R.nAll do call(R.all[i], "setVelocity", 0, 0); dye(T, R.all[i], not T.plain) end
            if T.plain then S.n.plain = S.n.plain + 1 end
            note(T)
        end
    end
    -- A STATUE IS HIT: by something fast and heavy enough it breaks
    local function hit(T, other)
        if not CONFIG.BREAKABLE or T.broken or not T.done or S.t - T.doneT < CONFIG.BREAK_GRACE then return end
        local id = idOf(other)
        if not id or PART[id] == T or nBREAK >= 6 or (T.hitN == S.pic) then return end
        T.hitN = S.pic                                  -- (one hit for each picture is enough)
        local e = ent(id)
        local vx, vy = call(e, "getVelocity")
        if not (fin(vx) and fin(vy)) then return end
        local sp, m = sqrt(vx * vx + vy * vy), call(e, "getMass")
        if not fin(m) or m <= 0 then m = 1 end
        if sp < CONFIG.BREAK_SPEED or sp * m < CONFIG.BREAK_IMPULSE then return end
        local w = CONFIG.BREAK_WHOLE
        nBREAK = nBREAK + 1
        BREAK[nBREAK] = { T = T, whole = sp >= CONFIG.BREAK_SPEED * w and sp * m >= CONFIG.BREAK_IMPULSE * w, vx = clamp(vx, -14, 14), vy = clamp(vy, -10, 10) }
    end
    local function forget(T)                            -- the statue is not there any more
        T.broken = true
        if T.top then give(T.top); T.top = nil end
        if T.low then give(T.low); T.low = nil end
        if T.grit then give(T.grit); T.grit = nil end
        book()[tostring(T.id)] = nil
        for i = 1, T.R.nAll do PART[T.R.all[i]._id] = nil end
        S.stoneOf[T.id] = nil
        K.unsee(T.id)
    end
    function K.smash(T, whole, vx, vy)
        if T.broken then return end
        local R, z = T.R, T.z
        K.play(CONFIG.CUE_BREAK)
        if not whole and not T.half and not T.plain then
            T.half = true
            for i = 1, 7 do local e = R.e[UPPER[i]]; if e then call(e, "setVisible", 0); call(e, "setCollisionEnabled", 0) end end
            give(T.top); T.top = nil
            local x, y = T.gx + T.face * z * POSE[T.pose].top[1], T.gy + z * 0.95
            K.rocks(8, x, y, 0.14 * z, 0.22 * z, vx, vy, T.gy, z)
            K.cloud(x, y, z, vx * 0.2, 1); K.dust(x, y, z * 1.1); K.dust(T.gx, T.gy + 0.6 * z, z * 0.8)
            S.n.halves = S.n.halves + 1
            note(T)
            return
        end
        local x, y = T.gx, T.gy + z * (T.half and 0.35 or 0.65)
        K.rocks(12, x, y, 0.16 * z, (T.half and 0.25 or 0.5) * z, vx, vy, T.gy, z)
        K.cloud(x, y + 0.2 * z, z * 1.2, vx * 0.2, 1); K.cloud(x, y - 0.2 * z, z * 1.1, vx * 0.2, 0.6)
        for i = 1, 3 do K.dust(x + rand(-0.15, 0.15), T.gy + 0.25 * i * z, z * 1.2) end
        for i = 1, R.nAll do call(R.all[i], "setVisible", 0); call(R.all[i], "delete") end
        S.n.broken = S.n.broken + 1
        forget(T)
    end
    -- one part of one finished statue is looked after in each picture: it stays frozen and dark; if its health has dropped at once (an explosion), it breaks
    local function care(T)
        local R = T.R
        if T.sub < 10 then                              -- (its parts begin to feel hits, two for each picture)
            for _ = 1, 2 do
                T.sub = T.sub + 1
                local e = R.e[FEEL[T.sub]]
                if e and CONFIG.BREAKABLE and type(e.subscribeCollisionEnter) == "function" then BUD.n = BUD.n + 1; pcall(e.subscribeCollisionEnter, e, function(other) pcall(hit, T, other) end) end
            end
            return
        end
        T.c = (T.c or 0) % R.nAll + 1
        local e = R.all[T.c]
        if not isValid(e) then
            T.lost = (T.lost or 0) + 1
            if T.lost >= 3 or R.e[1] == e or R.e[3] == e then
                if isValid(R.e[1]) or isValid(R.e[5]) then K.smash(T, true, 0, 0) else forget(T) end      -- (parts of it are gone: it crumbles; all of it is gone: you have deleted it)
            end
            return
        end
        call(e, "freeze", 1)
        T.lap = (T.lap or 0) + 1
        if T.lap % 3 == 0 then call(e, "setVelocity", 0, 0); dye(T, e, not T.plain) elseif T.lap % 3 == 1 then call(e, "extinguish") end
        if T.lap % 5 == 0 and CONFIG.BREAKABLE and R.e[3] then
            local hp = call(R.e[3], "getHealth")
            if fin(hp) then
                T.hpMax = max(T.hpMax or hp, hp)
                if T.hp and T.hpMax > 0 and T.hp - hp > CONFIG.BREAK_HEALTH * T.hpMax and S.t - T.doneT > CONFIG.BREAK_GRACE then nBREAK = nBREAK + 1; BREAK[nBREAK] = { T = T, whole = false, vx = 0, vy = 1 } end
                T.hp = hp
            end
        end
    end
    -- a script that is started again finds the statues of the one before it
    local function oldStatues()
        for k, q in pairs(book()) do
            if type(q) == "table" and q.key ~= S.key and S.t - (q.t or -99) > 1.5 then
                local id = tonumber(k)
                local e = id and ent(id)
                if e and isValid(e) then
                    local R = nil
                    for i = 1, LIV.n do if LIV[i].id == id then R = LIV[i] end end
                    if R and not R.stone then
                        local T = { R = R, id = id, t0 = S.t - 99, i = 14, x = {}, y = {}, a = {}, dark = {}, z = q.z or 1, face = q.face or 1, tint = tintOf(R.name),
                            eye = { x = 0, y = 0 }, ex = {}, nex = 0, gx = q.x, gy = q.y, posed = true, sure = true, dusted = true, half = q.half, done = true, doneT = S.t, sub = 0 }
                        if q.plain or not (R.whole and fin(T.gx) and overlays(T, q.pose)) then plain(T) end
                        if T.half and T.top then give(T.top); T.top = nil end
                        R.stone = T
                        for i = 1, R.nAll do PART[R.all[i]._id] = T end
                        list(T); drawStone(T, 1, 1); note(T)
                    end
                else book()[k] = nil end
            end
        end
    end
    function K.stones()
        if S.t >= (S.oldT or 0) and SCAN.done then S.oldT = S.t + (S.t - (S.firstT or S.t) < 8 and 1 or 1e9); S.firstT = S.firstT or S.t; oldStatues() end
        for i = 1, nBREAK do local b = BREAK[i]; BREAK[i] = nil; K.smash(b.T, b.whole, b.vx, b.vy) end
        nBREAK = 0
        S.turning = 0
        for i = 1, STONES.n do
            local T = STONES[i]
            if not T.done and not T.broken then
                S.turning = S.turning + 1
                if T.i >= 14 and not isValid(T.R.core) then forget(T) else turning(T) end
            end
        end
        if STONES.n > 0 and S.t >= (STONES.careT or 0) then
            STONES.careT = S.t + 0.04
            STONES.i = (STONES.i or 0) % STONES.n + 1
            local T = STONES[STONES.i]
            if T.done and not T.broken then
                care(T)
                if S.t >= (T.noteT or 0) then T.noteT = S.t + 1; local q = book()[tostring(T.id)]; if q then q.t, q.key = S.t, S.key end; if not T.broken and not T.plain then drawStone(T, 1, 1) end end
            end
        end
        for i = STONES.n, 1, -1 do if STONES[i].broken then STONES[i] = STONES[STONES.n]; STONES[STONES.n] = nil; STONES.n = STONES.n - 1 end end
    end
    -- the curse ends with the chip: whoever is still whole comes back to life
    function K.alive()
        for i = 1, STONES.n do
            local T = STONES[i]
            local R = T.R
            if T.half then for j = 1, R.nAll do call(R.all[j], "delete") end
            else
                for j = 1, R.nAll do call(R.all[j], "setColor", 1, 1, 1, 1) end
                for j = 1, R.nAll do call(R.all[j], "freeze", 0) end
            end
            book()[tostring(T.id)] = nil
        end
    end
end

---------------------------------------------------------------------
-- 14. HIS GAZE: whoever stands near him, looks at him and has nothing between his eyes and theirs
---------------------------------------------------------------------
do
    local function wants(R, range, up)
        if R.stone or R.gone or not R.hx or S.own[R.id] or S.t < (R.kin or 0) then return nil end
        local dx, dy = R.hx - EYES.x, R.hy - EYES.y
        if abs(dx) > range or abs(dy) > up then return nil end
        return sqrt(dx * dx + dy * dy)
    end
    function K.gaze()
        if not (S.ready and EYES.ok) then S.target = nil; return end
        local bare = S.open >= 1
        -- WHO HAS HE IN MIND? The nearest one; he does not change his mind for every step somebody makes
        local range = bare and CONFIG.RANGE or CONFIG.NOTICE
        local best, bd = nil, 1e9
        for i = 1, LIV.n do
            local R = LIV[i]
            local d = wants(R, range, CONFIG.RANGE_UP)
            if d and not R.dead then
                if R.wall and S.t < R.wall then d = d + 6 end
                if R == S.target then d = d - 1.2 end
                if d < bd then best, bd = R, d end
            end
        end
        local T = S.target and S.target.stone           -- (he looks at his last work for a moment, longer when nobody else is there)
        if T and not T.broken and S.t - T.t0 < (best and 0.5 or 1.6) then best = S.target end
        S.target = best
        if not bare then for i = 1, LIV.n do LIV[i].seen = 0 end return end
        -- WHO LOOKS INTO HIS EYES, and for how long already?
        local first, fd = nil, 1e9
        for i = 1, LIV.n do
            local R = LIV[i]
            local d = wants(R, CONFIG.RANGE, CONFIG.RANGE_UP)
            if d and R.head and not R.dead and R.up >= CONFIG.UPRIGHT and R.speed <= CONFIG.MAX_SPEED and S.t >= (R.wall or 0) then
                R.seen = R.seen + S.dt
                local to = EYES.x >= R.hx and 1 or -1
                local need = (to == R.face or abs(EYES.x - R.hx) < 0.15) and CONFIG.GAZE_TIME or (CONFIG.TURN_ROUND and CONFIG.TURN_TIME or 1e9)
                if R.seen >= need and d < fd then first, fd = R, d end
            else R.seen = max(0, R.seen - 2 * S.dt) end
        end
        if not first or (S.turning or 0) >= CONFIG.AT_ONCE or S.t - (S.caughtT or -9) < 0.22 then return end
        if K.kin(first.id) then first.kin = S.t + 5; return end
        if K.blocked(EYES.x, EYES.y, first.hx, first.hy) then first.wall, first.seen = S.t + 0.3, 0; return end
        S.caughtT = S.t
        S.target = first
        K.petrify(first)
    end
end

