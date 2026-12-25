---------------------------------------------------------------------
-- 5. THE BODIES OF LIVINGS: their fourteen parts are found by name, in the order of ROLES
---------------------------------------------------------------------
local WANT = {}
for i = 1, 14 do WANT[string.lower(ROLES[i])] = i end
-- reads the parts of a living from its root down: R.e[1..14], R.n = how many of the fourteen there are, R.all = everything that hangs on it
function K.learnParts(R)
    local list, seen, n, i = { R.root }, { [R.id] = true }, 1, 1
    R.e, R.n = R.e or {}, 0
    while i <= n and i <= 40 do
        local p = list[i]
        local nm = string.lower(tostring(call(p, "getName") or ""))
        local k = WANT[nm]
        if k and not R.e[k] then R.e[k] = p end
        local ch = call(p, "getChildren")
        for q = 1, min(seqLen(ch), 16) do
            local id = idOf(ch[q])
            if id and not seen[id] and n < 40 then seen[id] = true; n = n + 1; list[n] = ent(id) end
        end
        i = i + 1
    end
    for k = 1, 14 do if R.e[k] then R.n = R.n + 1 end end
    R.all, R.nAll = list, n
end
-- how big it is (1 = the usual size): hips to belly and belly to chest. A bent body looks a little smaller than it is, so the biggest look is kept
function K.measure(R)
    local x1, y1 = getPos(R.e[1]); local x2, y2 = getPos(R.e[2]); local x3, y3 = getPos(R.e[3])
    if not (x1 and x2 and x3) then return end
    local a, b = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) / 0.176, sqrt((x3 - x2) ^ 2 + (y3 - y2) ^ 2) / 0.176
    if b > a then a, b = b, a end
    if b > 0.4 and a < 2.5 and a - b < 0.08 and (not R.sized or a > R.size) then R.size, R.sized = clamp(a, 0.5, 2.2), true end
end
-- which way it looks (1 = right, -1 = left): a mirrored living has a negative size. If the game shows no such thing its toes tell: a foot sticks out to the front of its shin
function K.facing(R)
    local a, b = call(R.root, "getScale"), call(R.e[1], "getScale")
    local am, bm = fin(a) and a < 0, fin(b) and b < 0
    if am ~= bm or (am and R.e[1] and R.e[1]._id == R.root._id) then R.face = -1; return end
    for i = 1, 2 do
        local shin, foot = R.e[i == 1 and 6 or 9], R.e[i == 1 and 7 or 10]
        local x1, y1 = getPos(shin); local x2, y2 = getPos(foot)
        local t = x1 and x2 and call(shin, "getAngle")
        if fin(t) then
            local dx, dy = x2 - x1, y2 - y1
            if dx * dx + dy * dy < 0.12 * R.size * R.size then R.toes = clamp((R.toes or 0) * 0.8 + (sin(t * D2R) * dy + cos(t * D2R) * dx) / R.size, -0.12, 0.12) end
        end
    end
    if R.toes and abs(R.toes) > 0.015 then R.face = sign(R.toes) end
end

---------------------------------------------------------------------
-- 6. HIS OWN MELON: made once and learnt; its own look is hidden, his skin is drawn over it
---------------------------------------------------------------------
local function adopt(e, sure)
    local r = idOf(call(e, "getRoot")) or idOf(e)
    if not r then return false end
    local R = { id = r, root = ent(r), size = 1, face = 1, t0 = S.t, gone = {} }
    K.learnParts(R)
    if sure and R.n < 6 then return false end           -- (some other thing has its number now)
    S.melon = R
    S.own[r] = true
    for i = 1, R.nAll do S.own[R.all[i]._id] = true end
    log("[Gorgon] his melon is there")
    return true
end
-- a script that is started again by the game takes its own melon back instead of making a second one
local function takeBack()
    local list, wait = common("gorgon_wearers"), false
    for k, q in pairs(list) do
        if type(q) == "table" and q.key ~= S.key then
            local age = S.t - (q.t or -99)
            if age >= 0 and age <= 1.5 and not q.free then wait = true
            else
                list[k] = nil
                local e = ent(tonumber(k) or 0)
                if isValid(e) and adopt(e, true) then return true, wait end
            end
        end
    end
    return false, wait
end
function K.askMelon()                                   -- (a new one is made, with its bandage as at the start)
    S.melon, S.tries, S.askT, S.lost = nil, 0, -99, nil
    S.want = CONFIG.START_BANDAGED and 0 or 1
    S.off, S.open, S.f = S.want, S.want, 1
end
local function goneNow(why)                             -- his melon is gone: his pictures go too (the statues and what flies about stay)
    S.melon, S.lost, S.shown, S.ready, S.target = nil, true, false, false, nil
    for _, P in pairs(PIC) do for i = 1, seqLen(P) do if not P[i].used then hide(P[i]) end end end
    log("[Gorgon] " .. why .. ": the button makes a new one")
end
function K.melon()
    local R = S.melon
    if not R then
        if S.lost then return end
        if not S.adopted then
            S.bornT = S.bornT or S.t
            local found, wait = takeBack()
            if found then S.adopted = true; return end
            if (wait and S.t - S.bornT < 2) or S.t - S.bornT < 0.3 then return end
            S.adopted = true
        end
        if S.t - S.askT < CONFIG.MELON_RETRY or S.tries >= CONFIG.MELON_TRIES or not (spawn and spawn.create) then return end
        S.askT, S.tries = S.t, S.tries + 1
        local x, y = camPos()
        BUD.n = BUD.n + 1
        local ok, id = pcall(spawn.create, CONFIG.MELON_ALIAS, (x or 0) + CONFIG.MELON_AT[1], (y or 0) + CONFIG.MELON_AT[2])
        if ok and id and id ~= 0 then S.req = id else log("[Gorgon] the game did not make a melon: " .. tostring(id)) end
        return
    end
    if R.n < 14 and S.t - R.t0 < 6 and S.t >= (R.moreT or 0) then                         -- (a melon that was just made can still be growing its parts)
        R.moreT = S.t + 0.25; K.learnParts(R)
        for i = 1, R.nAll do S.own[R.all[i]._id] = true end
    end
    if not (R.e[1] and R.e[3]) then
        if S.t - R.t0 > 8 then goneNow("this is no melon he can use") end
        return
    end
    -- its own look is hidden, a few parts for each picture, and again now and then (once his skin is there to be seen instead)
    if S.shown and (R.hid or 0) < 14 then
        for _ = 1, 3 do
            R.hid = (R.hid or 0) + 1
            if R.hid <= 14 and R.e[R.hid] then call(R.e[R.hid], "setVisible", 0) end
        end
        if R.hid >= 14 then R.hid, R.hidT = 14, S.t + 3 end
    elseif R.hidT and S.t >= R.hidT then R.hid, R.hidT = 0, nil end
    if S.t >= (R.lookT or 0) then
        R.lookT = S.t + 0.4
        if not isValid(R.e[1]) and not isValid(R.e[3]) and not isValid(R.e[4]) then
            R.miss = (R.miss or 0) + 1
            if R.miss >= 3 then goneNow("his melon is gone"); return end
        else R.miss = 0 end
        K.facing(R)
        if S.t - R.t0 < 4 then K.measure(R) end
        -- dead or alive: the game can say 0 for a melon that is perfectly well, so 0 only counts once the same part has shown more
        local hp = call(R.e[3], "getHealth")
        if fin(hp) then if hp > 0 then R.hpWas, R.dead = hp, false elseif R.hpWas then R.dead = true end end
        local w, k = common("gorgon_wearers"), tostring(R.id)
        local q = w[k]
        if type(q) ~= "table" then q = {}; w[k] = q end
        q.key, q.t, q.free = S.key, S.t, nil
    end
end

---------------------------------------------------------------------
-- 7. WHERE HIS BODY IS, SMOOTHLY. The phone draws about 60 pictures a second, but the game moves bodies only 40 times a second. Seen from my pictures a walking melon jumps,
--    jumps, stands still, jumps ... So the script keeps the last two places of every part and draws him on the way between them, one step of the body behind. Nobody can see
--    that he is 25 thousandths of a second late, because his real body is hidden
---------------------------------------------------------------------
local D = { x = {}, y = {}, a = {}, ok = {} }           -- where each part is drawn in this picture
do
    local A, B = { x = {}, y = {}, a = {}, t = 0 }, { x = {}, y = {}, a = {}, t = 0 }      -- the step before the last one, and the last one
    local C = { H = CONFIG.BODY_STEP, ph = 0, k = nil, askT = 0, still = 0, n = 0 }         -- the steps come at ph + a whole number x H
    local function readAll(R, t)
        A, B = B, A
        for i = 1, 14 do
            local e = R.e[i]
            local x, y = nil, nil
            if e and not R.gone[i] then x, y = getPos(e) end
            if x then
                local a = call(e, "getAngle")
                B.x[i], B.y[i], B.a[i] = x, y, fin(a) and a or (A.a[i] or 0)
                R.missing[i] = nil
            else
                B.x[i] = nil
                if e and not R.gone[i] then
                    R.missing[i] = (R.missing[i] or 0) + 1
                    if R.missing[i] >= 4 then R.gone[i] = true end                              -- (this part has been destroyed)
                end
            end
        end
        B.t = t
    end
    -- how long is a step of the body in this game? The game says it; and the mean of 24 steps in a row shows it
    local function stepLength(t, moved)
        if t >= C.askT and not C.learnt then
            C.askT = t + 2
            local ok, v = false, nil
            if env and env.fixedDeltaTime then ok, v = pcall(env.fixedDeltaTime) end
            if ok and fin(v) and v > 0.004 and v < 0.05 and abs(v - C.H) > 1e-5 then C.H, C.k = v, nil end
        end
        if not moved then return end
        if C.from and t - C.lastT < 0.07 then C.n = C.n + 1 else C.from, C.n = t, 0 end
        C.lastT = t
        if C.n >= 24 then
            local mean = (t - C.from) / C.n
            if abs(mean - C.H) > 0.1 * C.H and mean > S.dt * 1.15 then C.H, C.k, C.learnt = clamp(mean, 0.004, 0.05), nil, true end
            C.from, C.n = t, 0
        end
    end
    function K.body()
        local R = S.melon
        if not R or not (R.e[1] and R.e[3]) then return end
        local t = S.t
        local fresh = R.id ~= C.id
        if fresh then C.id = R.id; R.missing = {} end
        -- has the body made a step since the last picture? Two parts tell it, and all the others in turn
        local moved = fresh
        C.turn = (C.turn or 0) % 14 + 1
        for q = 1, 3 do
            local i = q == 1 and 1 or q == 2 and 4 or C.turn
            if not moved and R.e[i] and not R.gone[i] then
                local x, y = getPos(R.e[i])
                if not x then moved = true
                elseif B.x[i] == nil or abs(x - B.x[i]) + abs(y - B.y[i]) > (q < 3 and 0.0002 or 0.002) then moved = true end
            end
        end
        stepLength(t, moved)
        local k = floor((t - C.ph) / C.H + 1e-6)
        if C.k == nil then C.k = k - 1 end
        if moved then
            if k <= C.k then C.ph = t - (C.k + 1) * C.H; k = C.k + 1 end                    -- (it came earlier than expected: the clock of the steps is put right)
            C.k, C.still = k, 0
            readAll(R, C.ph + k * C.H)
            if fresh then for i = 1, 14 do A.x[i], A.y[i], A.a[i] = B.x[i], B.y[i], B.a[i] end end
            if B.t - A.t > C.H * 3 or B.t <= A.t then A.t = B.t - C.H end                  -- (after a rest it comes from where it has rested)
        elseif k > C.k then
            C.still = C.still + 1
            if C.still <= 2 then C.ph = t - k * C.H + 0.0004 else C.k = k end               -- (it is due but not there yet: it comes later than expected; or he rests)
        end
        local tr = t - C.H
        local u = (B.t and A.t and B.t > A.t) and clamp((tr - A.t) / (B.t - A.t), 0, 1) or 1
        for i = 1, 14 do
            local x1, x2 = A.x[i], B.x[i]
            if x2 then
                if x1 and abs(x2 - x1) + abs(B.y[i] - A.y[i]) < 1.5 then
                    D.x[i], D.y[i] = x1 + (x2 - x1) * u, A.y[i] + (B.y[i] - A.y[i]) * u
                    D.a[i] = A.a[i] + near180(B.a[i] - A.a[i]) * u
                else D.x[i], D.y[i], D.a[i] = x2, B.y[i], B.a[i] end
                D.ok[i] = true
            else D.ok[i] = false end
        end
        -- the ground under him (the lowest sole), how upright he is, and whether he lies there or is dead
        local lo = 1e9
        for i = 1, 14 do if D.ok[i] and D.y[i] < lo then lo = D.y[i] end end
        S.floor = lo - 0.035 * R.size
        local up = D.ok[1] and D.ok[3] and (D.y[3] - D.y[1]) / (0.352 * R.size) or 0
        S.limp = R.dead or false
        S.lying = up < 0.4
        if D.ok[1] then S.parkY = D.y[1] + CONFIG.PARK_UP end
        S.ready = true
    end
end

---------------------------------------------------------------------
-- 8. HIS SKIN: a melon at the top, scales at the bottom, and the coils of the snakes on it
---------------------------------------------------------------------
local ROLE = {}
for i = 1, 14 do ROLE[ROLES[i]] = i end
do
    local SKIN = { { "b_lower", 1 }, { "b_middle", 2 }, { "b_upper", 3 }, { "b_leg_f", 5 }, { "b_shin_f", 6 }, { "b_foot_f", 7 }, { "b_leg_b", 8 }, { "b_shin_b", 9 }, { "b_foot_b", 10 },
        { "b_arm_f", 11 }, { "b_hand_f", 12 }, { "b_arm_b", 13 }, { "b_hand_b", 14 } }
    local function on(kind, i, lx, ly, m, da)           -- a picture that sits on part i, lx forward and ly up from its middle
        local c = PIC[kind] and PIC[kind][1]
        if not c then return end
        if not D.ok[i] then hide(c); return end
        local z, a = S.melon.size, D.a[i]
        local x, y = D.x[i], D.y[i]
        if lx ~= 0 or ly ~= 0 then
            local ca, sa = cos(a * D2R), sin(a * D2R)
            lx, ly = lx * m * z, ly * z
            x, y = x + lx * ca - ly * sa, y + lx * sa + ly * ca
        end
        draw(c, x, y, a + (da or 0), z * m, z)
    end
    function K.skin()
        local R = S.melon
        if not (R and S.ready and SCAN.done) then return end
        local m = R.face
        for i = 1, 13 do on(SKIN[i][1], SKIN[i][2], 0, 0, m) end
        for i = 1, seqLen(CONFIG.COILS) do local q = CONFIG.COILS[i]; on(q[1], ROLE[q[2]], q[3], q[4], m) end
        -- the golden one's tail hangs behind his leg and curls a little
        local q = CONFIG.TAIL_AT
        local i, c = ROLE[q[1]], PIC.g_tail[1]
        if c then
            if D.ok[i] then
                local z, a = R.size, D.a[i]
                local th = q[4] + 7 * sin(S.t * 1.3)
                local ca, sa = cos(a * D2R), sin(a * D2R)
                local lx, ly = (q[2] + cos(th * D2R) * 8.8 * DOT) * m * z, (q[3] + sin(th * D2R) * 8.8 * DOT) * z
                draw(c, D.x[i] + lx * ca - ly * sa, D.y[i] + lx * sa + ly * ca, a + (m > 0 and th or 180 - th), z, z * m)
            else hide(c) end
        end
        S.shown = true                                  -- (now the melon's own look can be hidden)
    end
end

